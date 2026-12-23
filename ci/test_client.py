import base64
from datetime import datetime, timezone
import hashlib
import importlib.util
import io
import json
import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import unittest
from contextlib import redirect_stderr, redirect_stdout
from pathlib import Path
from unittest.mock import MagicMock, patch
import zipfile

from ci import audit, matrix, report, verify_vcredist


SAMPLE_SKIN_DME = """\
#include "../framework/runner.dm"
#include "../framework/client.dm"

/proc/known_failures(id)
    if(id == "client/skin/winget/json" && DM_VERSION == 515 && DM_BUILD == 1637)
        return list("raw expected \\"ok\\" got \\"dup\\"")
    return null

/proc/nt_client_register()
    test("client/skin/round_trip", /proc/test_round_trip)
    test("client/skin/winget", /proc/test_winget_parent)
    test("client/skin/winget/json", /proc/test_winget_json, 2924046)
#if DM_VERSION >= 516
    test("client/skin/future_only", /proc/test_future_only, 2924046)
#else
    unsupported("client/skin/future_only", "requires 516", 2924046)
#endif

/proc/test_round_trip()
    CHECK_EQ(1, 1)

/proc/test_winget_parent()
    CHECK_EQ(2, 2)

/proc/test_winget_json()
    CHECK_EQ("ok", "ok")

/proc/test_future_only()
    CHECK_EQ(3, 3)
"""


def make_client_log(version, entries, checks=None, result=None, system="MS Windows", extra_lines=()):
    lines = [f"naptime  DM {version}  DD {version}  {system}"]
    lines.extend(extra_lines)
    counts = {k: 0 for k in report.STATES}
    check_total = 0
    mismatches = 0
    exceptions = 0
    checks_by_case = checks or {}
    for case_id, status, reason, details in entries:
        for site, cstate in checks_by_case.get(case_id, ()):
            lines.append(f"CHECK {case_id} {site} {cstate}")
            check_total += 1
            if cstate == "FAIL":
                mismatches += 1
            elif cstate == "ERROR":
                exceptions += 1
        counts[status] += 1
        lines.append(f"{status} {case_id}" + (f"  {reason}" if reason else ""))
        for detail in details:
            lines.append(f"  {detail}")
    summary = (
        "{PASS} passed  {FAIL} failed  {ERROR} errors  {XFAIL} known  "
        "{XPASS} unexpected passes  {SKIP} skipped  {UNSUPPORTED} unsupported  "
        "{UNAVAILABLE} unavailable"
    ).format(**counts)
    lines.append(summary)
    if checks is not None:
        lines.append(f"{check_total} checks  {mismatches} mismatches  {exceptions} exceptions")
    if result is None:
        states = {report.STATES[status] for _, status, _, _ in entries}
        result = report.verdict(states)
    lines.append(f"RESULT {result}")
    lines.append("DONE")
    return "\n".join(lines) + "\n"


def setup_fake_client_repo(root: Path, skin_source=SAMPLE_SKIN_DME, reports_extra=()):
    (root / "client").mkdir(parents=True, exist_ok=True)
    (root / "report").mkdir(parents=True, exist_ok=True)
    (root / "client" / "skin.dme").write_text(skin_source, encoding="utf-8")
    report_lines = ["2924046\twinget as json function has an odd return for strings"]
    report_lines.extend(reports_extra)
    (root / "report" / "reports.tsv").write_text("\n".join(report_lines) + "\n", encoding="utf-8")
    (root / "report" / "topics.tsv").write_text("headless/only/case\t#topic\n", encoding="utf-8")


class ClientCatalogTests(unittest.TestCase):
    def test_headless_catalog_invariance(self):
        headless = report.catalog()
        self.assertEqual(len(headless), 1516)
        self.assertFalse(any(case["file"].startswith("client/") for case in headless.values()))

    def test_client_catalog_discovers_and_excludes_interactive(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            setup_fake_client_repo(root)
            (root / "client" / "interactive.dme").write_text(
                '/proc/nt_client_register()\n    test("client/interactive/manual", /proc/manual)\n'
                "/proc/manual()\n    CHECK_EQ(1, 1)\n",
                encoding="utf-8",
            )
            (root / "client" / "browser.dme").write_text(
                '/proc/nt_client_register()\n'
                '    unavailable("client/browser/webview", "requires WebView2", 2924046)\n',
                encoding="utf-8",
            )
            cases = report.client_catalog(root)
            self.assertEqual(
                set(cases),
                {
                    "client/skin/round_trip",
                    "client/skin/winget",
                    "client/skin/winget/json",
                    "client/skin/future_only",
                    "client/browser/webview",
                },
            )
            self.assertNotIn("client/interactive/manual", cases)
            self.assertEqual(cases["client/skin/winget/json"]["suite"], "skin")
            self.assertEqual(cases["client/skin/winget/json"]["bugs"], ["2924046"])
            self.assertTrue(cases["client/skin/winget/json"]["file"].startswith("client/skin.dme#L"))
            self.assertTrue(cases["client/skin/winget"].get("exact"))
            self.assertNotIn("exact", cases["client/skin/winget/json"])
            self.assertEqual(cases["client/browser/webview"]["suite"], "browser")
            self.assertEqual(cases["client/browser/webview"]["bugs"], ["2924046"])
            self.assertEqual(cases["client/browser/webview"]["file"], "client/browser.dme#L2")

    def test_client_catalog_rejects_invalid_registrations_and_links(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            # Missing target proc
            setup_fake_client_repo(
                root,
                '/proc/nt_client_register()\n    test("client/skin/missing", /proc/does_not_exist)\n',
            )
            with self.assertRaisesRegex(ValueError, "Missing test target"):
                report.client_catalog(root)

            # Duplicate test ID
            setup_fake_client_repo(
                root,
                '/proc/nt_client_register()\n'
                '    test("client/skin/dup", /proc/a)\n'
                '    test("client/skin/dup", /proc/b)\n'
                "/proc/a()\n    CHECK_EQ(1, 1)\n"
                "/proc/b()\n    CHECK_EQ(2, 2)\n",
            )
            with self.assertRaisesRegex(ValueError, "Duplicate test"):
                report.client_catalog(root)

            # Missing report title in reports.tsv
            setup_fake_client_repo(
                root,
                '/proc/nt_client_register()\n'
                '    test("client/skin/bad_bug", /proc/a, 9999999)\n'
                "/proc/a()\n    CHECK_EQ(1, 1)\n",
            )
            with self.assertRaisesRegex(ValueError, "Missing report titles"):
                report.client_catalog(root)

            # Unknown topic link in optional client_topics.tsv
            setup_fake_client_repo(root)
            (root / "report" / "client_topics.tsv").write_text("client/skin/stale\t#winset\n", encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "Unknown topic links"):
                report.client_catalog(root)

            # Registration after directive
            (root / "report" / "client_topics.tsv").unlink()
            setup_fake_client_repo(
                root,
                '#endif test("client/skin/bad", /proc/a)\n/proc/a()\n    CHECK_EQ(1, 1)\n',
            )
            with self.assertRaisesRegex(ValueError, "Registration after a directive"):
                report.client_catalog(root)

    def test_report_2924046_registered_in_reports_tsv(self):
        titles = report.lookup("reports.tsv")
        self.assertIn("2924046", titles)
        self.assertIn("winget", titles["2924046"])


class ClientReportTests(unittest.TestCase):
    def test_client_logs_assemble_and_cli_validation(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            setup_fake_client_repo(root)
            cases = report.client_catalog(root)
            log_1637 = make_client_log(
                "515.1637",
                [
                    ("client/skin/round_trip", "PASS", "", ()),
                    ("client/skin/winget", "PASS", "", ()),
                    ("client/skin/winget/json", "XFAIL", "", ('skin.dme:26  raw expected "ok" got "dup"',)),
                    ("client/skin/future_only", "UNSUPPORTED", "requires 516", ()),
                ],
            )
            log_1638 = make_client_log(
                "515.1638",
                [
                    ("client/skin/round_trip", "PASS", "", ()),
                    ("client/skin/winget", "PASS", "", ()),
                    ("client/skin/winget/json", "PASS", "", ()),
                    ("client/skin/future_only", "UNAVAILABLE", "missing runtime", ()),
                ],
            )
            p1 = root / "515.1637-skin.log"
            p2 = root / "515.1638-skin.log"
            p1.write_text(log_1637, encoding="utf-8")
            p2.write_text(log_1638, encoding="utf-8")

            out_html = root / "client.html"
            out_json = root / "client.json"
            with (
                patch("ci.report.client_catalog", return_value=cases),
                patch("ci.report.lookup", return_value={"2924046": "winget as json function has an odd return for strings"}),
                patch.object(sys, "argv", ["ci.report", "logs", "--client", "--wine", str(p1), str(p2), "-o", str(out_html)]),
                redirect_stdout(io.StringIO()),
            ):
                self.assertEqual(report.main(), 0)
            with (
                patch("ci.report.client_catalog", return_value=cases),
                patch("ci.report.lookup", return_value={"2924046": "winget as json function has an odd return for strings"}),
                patch.object(sys, "argv", ["ci.report", "logs", "--client", "--wine", str(p1), str(p2), "-o", str(out_json)]),
                redirect_stdout(io.StringIO()),
            ):
                self.assertEqual(report.main(), 0)

            payload = json.loads(out_json.read_text(encoding="utf-8"))
            self.assertEqual(payload["versions"], ["515.1637", "515.1638"])
            self.assertEqual(list(payload["platforms"]), ["wine"])
            self.assertIn("2924046", payload["reports"])
            html_payload = out_html.read_text(encoding="utf-8").split('type="application/json">')[1].split("</script>")[0]
            self.assertEqual(json.loads(html_payload), payload)

            # Reject --linux in logs --client
            with (
                patch.object(sys, "argv", ["ci.report", "logs", "--client", "--linux", str(p1), "-o", str(out_json)]),
                redirect_stderr(io.StringIO()),
                self.assertRaises(SystemExit) as ctx,
            ):
                report.main()
            self.assertEqual(ctx.exception.code, 2)

            # Reject --client-suite without --client
            with (
                patch.object(sys, "argv", ["ci.report", "logs", "--client-suite", "skin", "--wine", str(p1), "-o", str(out_json)]),
                redirect_stderr(io.StringIO()),
                self.assertRaises(SystemExit) as ctx,
            ):
                report.main()
            self.assertEqual(ctx.exception.code, 2)

            # Reject --platform linux in run --client
            with (
                patch.object(sys, "argv", ["ci.report", "run", "--client", "--platform", "linux", "-o", str(out_json)]),
                redirect_stderr(io.StringIO()),
                self.assertRaises(SystemExit) as ctx,
            ):
                report.main()
            self.assertEqual(ctx.exception.code, 2)

    def test_invalid_client_logs_rejected(self):
        # XFAIL missing details
        bad_xfail = make_client_log("515.1637", [("client/skin/winget/json", "XFAIL", "", ())])
        with self.assertRaisesRegex(ValueError, "Missing failure details"):
            report.parse(bad_xfail, "wine")

        # UNAVAILABLE with unexpected details
        bad_unavail = make_client_log("515.1637", [("client/skin/winget/json", "UNAVAILABLE", "missing", ("extra detail",))])
        with self.assertRaisesRegex(ValueError, "Unexpected failure details"):
            report.parse(bad_unavail, "wine")

        # UNIX log passed as wine
        unix_log = make_client_log("515.1637", [("client/skin/round_trip", "PASS", "", ())], system="UNIX")
        with self.assertRaisesRegex(ValueError, "Wrong platform"):
            report.parse(unix_log, "wine")

        # Unexpected runtime error diagnostic
        diag_log = make_client_log(
            "515.1637",
            [("client/skin/round_trip", "PASS", "", ())],
            extra_lines=("runtime error: bad client state",),
        )
        with self.assertRaisesRegex(ValueError, "Unexpected engine error"):
            report.parse(diag_log, "wine")

        full_log = make_client_log("515.1637", [("client/skin/round_trip", "PASS", "", ())])
        dm_only_log = full_log.replace("naptime  DM 515.1637  DD 515.1637  MS Windows", "naptime  DM 515.1637", 1)
        no_sys_log = full_log.replace("naptime  DM 515.1637  DD 515.1637  MS Windows", "naptime  DM 515.1637  DD 515.1637", 1)
        self.assertEqual(report.parse(dm_only_log, "linux")[0], "515.1637")
        for truncated in (dm_only_log, no_sys_log):
            with self.assertRaisesRegex(ValueError, "Missing daemon or platform header"):
                report.parse(truncated, "wine", require_daemon=True)
            with self.assertRaisesRegex(ValueError, "Missing daemon or platform header"):
                matrix.validate("wine", "515.1637", "skin", truncated, expected_cases={"client/skin/round_trip"}, require_daemon=True)


class ClientMatrixTests(unittest.TestCase):
    def test_client_default_and_full_builds(self):
        default_builds = list(matrix.builds("wine", full=False, client=True))
        expected_prefix = [
            "515.1637",
            "515.1638",
            "515.1645",
            "515.1646",
            "516.1652",
            "516.1653",
            "516.1654",
            "516.1655",
            "516.1656",
            "516.1666",
            "516.1667",
            "516.1677",
            "516.1678",
            "516.1681",
            "516.1682",
        ]
        self.assertEqual(default_builds[: len(expected_prefix)], expected_prefix)
        self.assertEqual(default_builds[-1], matrix.VERSIONS[-1])
        self.assertEqual(len(default_builds), len(set(default_builds)))

        full_builds = list(matrix.builds("wine", full=True, client=True))
        self.assertGreater(len(full_builds), len(default_builds))
        self.assertEqual(full_builds[0], "515.1637")
        self.assertEqual(full_builds[-1], matrix.VERSIONS[-1])

        with self.assertRaisesRegex(ValueError, "only wine"):
            list(matrix.builds("linux", full=False, client=True))

    def test_combine_client_gates_and_outputs(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            setup_fake_client_repo(root)
            cases = report.client_catalog(root)
            builds_list = ["515.1637", "515.1638"]

            def write_logs(entries_by_build):
                log_dir = root / "results" / "client" / "wine"
                log_dir.mkdir(parents=True, exist_ok=True)
                for ver, entries in entries_by_build.items():
                    (log_dir / f"{ver}-skin.log").write_text(make_client_log(ver, entries), encoding="utf-8")

            ok_1637 = [
                ("client/skin/round_trip", "PASS", "", ()),
                ("client/skin/winget", "PASS", "", ()),
                ("client/skin/winget/json", "XFAIL", "", ('skin.dme:26  raw expected "ok" got "dup"',)),
                ("client/skin/future_only", "UNSUPPORTED", "requires 516", ()),
            ]
            ok_1638 = [
                ("client/skin/round_trip", "PASS", "", ()),
                ("client/skin/winget", "PASS", "", ()),
                ("client/skin/winget/json", "PASS", "", ()),
                ("client/skin/future_only", "UNSUPPORTED", "requires 516", ()),
            ]

            prev_cwd = Path.cwd()
            try:
                os.chdir(root)
                write_logs({"515.1637": ok_1637, "515.1638": ok_1638})
                with (
                    patch("ci.report.client_catalog", return_value=cases),
                    patch("ci.report.lookup", return_value={"2924046": "winget as json function has an odd return for strings"}),
                    patch("ci.matrix.builds", return_value=iter(builds_list)),
                ):
                    self.assertEqual(matrix.combine(full=False, client=True), 0)
                self.assertTrue((root / "naptime-client.html").is_file())
                self.assertTrue((root / "naptime-client.json").is_file())
                self.assertTrue((root / "changes-client.tsv").is_file())

                # Wholly unavailable skin suite must NOT pass green
                all_unavail = [(cid, "UNAVAILABLE", "missing display", ()) for cid in sorted(cases)]
                write_logs({"515.1637": all_unavail, "515.1638": ok_1638})
                with (
                    patch("ci.report.client_catalog", return_value=cases),
                    patch("ci.report.lookup", return_value={"2924046": "winget as json function has an odd return for strings"}),
                    patch("ci.matrix.builds", return_value=iter(builds_list)),
                    redirect_stdout(io.StringIO()) as out,
                ):
                    code = matrix.combine(full=False, client=True)
                self.assertEqual(code, 1)
                self.assertIn("wholly unavailable", out.getvalue())

                # Unexpected pass returns hard failure (1) so client.yml neutral handling never swallows it
                xpass_1637 = [
                    ("client/skin/round_trip", "PASS", "", ()),
                    ("client/skin/winget", "PASS", "", ()),
                    ("client/skin/winget/json", "XPASS", "", ()),
                    ("client/skin/future_only", "UNSUPPORTED", "requires 516", ()),
                ]
                write_logs({"515.1637": xpass_1637, "515.1638": ok_1638})
                with (
                    patch("ci.report.client_catalog", return_value=cases),
                    patch("ci.report.lookup", return_value={"2924046": "winget as json function has an odd return for strings"}),
                    patch("ci.matrix.builds", return_value=iter(builds_list)),
                    redirect_stdout(io.StringIO()),
                ):
                    self.assertEqual(matrix.combine(full=False, client=True), 1)

                # Missing log returns incomplete (2)
                (root / "results" / "client" / "wine" / "515.1638-skin.log").unlink()
                write_logs({"515.1637": ok_1637})
                with (
                    patch("ci.report.client_catalog", return_value=cases),
                    patch("ci.report.lookup", return_value={"2924046": "winget as json function has an odd return for strings"}),
                    patch("ci.matrix.builds", return_value=iter(builds_list)),
                    redirect_stdout(io.StringIO()),
                ):
                    self.assertEqual(matrix.combine(full=False, client=True), 2)
            finally:
                os.chdir(prev_cwd)

    def test_run_client_invokes_trace_and_rejects_unavailable_skin_and_xpass(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            expected_cases = {"client/skin/round_trip", "client/skin/winget/json"}
            ok_log = make_client_log(
                "515.1637",
                [
                    ("client/skin/round_trip", "PASS", "", ()),
                    ("client/skin/winget/json", "XFAIL", "", ('skin.dme:26  raw expected "ok" got "dup"',)),
                ],
            )
            unavail_log = make_client_log(
                "515.1637",
                [
                    ("client/skin/round_trip", "UNAVAILABLE", "missing display", ()),
                    ("client/skin/winget/json", "UNAVAILABLE", "missing display", ()),
                ],
            )
            xpass_log = make_client_log(
                "515.1637",
                [
                    ("client/skin/round_trip", "PASS", "", ()),
                    ("client/skin/winget/json", "XPASS", "", ()),
                ],
            )
            seen_cmds = []

            class FakePopen:
                def __init__(self, cmd, stdout, stderr, cwd, **kwargs):
                    seen_cmds.append(cmd)
                    self.returncode = FakePopen.reply.returncode
                    stdout.write(FakePopen.reply.stdout)
                    stdout.flush()
                    self._stderr = FakePopen.reply.stderr

                def communicate(self, timeout=None):
                    return (None, self._stderr)

            with patch("ci.matrix.subprocess.Popen", FakePopen):
                FakePopen.reply = subprocess.CompletedProcess([], 0, ok_log.encode(), b"")
                self.assertTrue(matrix.run_client("515.1637", "skin", root, expected_cases))
                self.assertIn("--client", seen_cmds[-1])
                self.assertIn("--client-suite", seen_cmds[-1])
                self.assertIn("--verbose", seen_cmds[-1])
                self.assertIn("--trace", seen_cmds[-1])

                FakePopen.reply = subprocess.CompletedProcess([], 3, unavail_log.encode(), b"")
                with redirect_stdout(io.StringIO()) as out:
                    self.assertFalse(matrix.run_client("515.1637", "skin", root, expected_cases))
                self.assertIn("wholly unavailable", out.getvalue())

                mixed_unavail = make_client_log(
                    "515.1637",
                    [
                        ("client/skin/round_trip", "UNSUPPORTED", "requires 516", ()),
                        ("client/skin/winget/json", "UNAVAILABLE", "missing display", ()),
                    ],
                )
                FakePopen.reply = subprocess.CompletedProcess([], 3, mixed_unavail.encode(), b"")
                with redirect_stdout(io.StringIO()) as out:
                    self.assertFalse(matrix.run_client("515.1637", "skin", root, expected_cases))
                self.assertIn("wholly unavailable", out.getvalue())

                FakePopen.reply = subprocess.CompletedProcess([], 3, xpass_log.encode(), b"")
                with redirect_stdout(io.StringIO()) as out:
                    self.assertFalse(matrix.run_client("515.1637", "skin", root, expected_cases))
                self.assertIn("unexpected pass", out.getvalue())

    def test_extract_d3dx9_from_byond_cab(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            zip_path = root / "516.1693_byond.zip"
            with zipfile.ZipFile(zip_path, "w") as zf:
                zf.writestr("byond/directx/Jun2010_d3dx9_43_x86.cab", b"FAKECAB")
                zf.writestr("byond/directx/Jun2010_D3DCompiler_43_x86.cab", b"FAKECOMP")

            def fake_cabextract(cmd, check=True):
                out_dir = Path(cmd[cmd.index("-d") + 1])
                (out_dir / "d3dx9_43.dll").write_bytes(b"MZ-D3DX9")
                (out_dir / "D3DCompiler_43.dll").write_bytes(b"MZ-COMP")
                return subprocess.CompletedProcess(cmd, 0)

            dest = root / "system32"
            with (
                patch("ci.matrix.download_archive", return_value=zip_path),
                patch("ci.matrix.subprocess.run", side_effect=fake_cabextract),
            ):
                result = matrix.extract_d3dx9(dest, "516.1693")
            self.assertEqual(result, dest / "d3dx9_43.dll")
            self.assertEqual((dest / "d3dx9_43.dll").read_bytes(), b"MZ-D3DX9")
            self.assertEqual((dest / "d3dcompiler_43.dll").read_bytes(), b"MZ-COMP")

            # Missing D3DCompiler CAB must fail loudly (required for rendering HLSL filters)
            zip_missing_comp = root / "516.1693_no_comp.zip"
            with zipfile.ZipFile(zip_missing_comp, "w") as zf:
                zf.writestr("byond/directx/Jun2010_d3dx9_43_x86.cab", b"FAKECAB")
            with (
                patch("ci.matrix.download_archive", return_value=zip_missing_comp),
                self.assertRaisesRegex(ValueError, "Jun2010_D3DCompiler_43_x86.cab"),
            ):
                matrix.extract_d3dx9(root / "dest_missing_cab", "516.1693")

            # CAB failing to yield d3dcompiler_43.dll must fail loudly
            def fake_cabextract_no_comp(cmd, check=True):
                out_dir = Path(cmd[cmd.index("-d") + 1])
                (out_dir / "d3dx9_43.dll").write_bytes(b"MZ-D3DX9")
                return subprocess.CompletedProcess(cmd, 0)

            with (
                patch("ci.matrix.download_archive", return_value=zip_path),
                patch("ci.matrix.subprocess.run", side_effect=fake_cabextract_no_comp),
                self.assertRaisesRegex(ValueError, "d3dcompiler_43.dll"),
            ):
                matrix.extract_d3dx9(root / "dest_missing_dll", "516.1693")

    def test_milestone2_suite_routing_and_rendering_unavailable_gate(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            setup_fake_client_repo(
                root,
                reports_extra=(
                    "2962320\tCENTER screen_locs are being parsed wrong and messing up display",
                ),
            )
            (root / "client" / "rendering.dme").write_text(
                '#include "../framework/runner.dm"\n'
                '#include "../framework/client.dm"\n'
                '#include "render_helper.dm"\n'
                "/proc/nt_client_register()\n"
                '    test("client/rendering/screen_loc/center_control", /proc/check_center_ctrl, 2962320)\n'
                '    test("client/rendering/screen_loc/center_offset_x", /proc/check_center_x, 2962320)\n'
                "/proc/shared_center_helper()\n"
                "    CHECK_EQ(1, 1)\n"
                "/proc/check_center_ctrl()\n"
                "    shared_center_helper()\n"
                "    helper_check_pixel()\n"
                "    CHECK_EQ(3, 3)\n"
                "/proc/check_center_x()\n"
                "    shared_center_helper()\n"
                "    CHECK_EQ(4, 4)\n",
                encoding="utf-8",
            )
            (root / "client" / "render_helper.dm").write_text(
                "/proc/helper_check_pixel()\n    CHECK_EQ(2, 2)\n",
                encoding="utf-8",
            )
            self.assertEqual(report.select_client_suites("", False, root), ["rendering", "skin"])
            self.assertEqual(
                report.select_client_suites("client/rendering/screen_loc/center_offset_x", True, root),
                ["rendering"],
            )
            self.assertEqual(report.select_client_suites("client/skin/winget", False, root), ["skin"])
            self.assertEqual(report.select_client_suites("client", False, root), ["rendering", "skin"])
            self.assertEqual(report.select_client_suites("client/nonexistent", False, root), [])

            # Audit --client --client-suite rendering picks up shared helper procs + #include render_helper.dm
            cases = report.client_catalog(root)
            sites, reg, dups = audit.read_sources(root, client=True, client_suite="rendering")
            self.assertEqual(reg, {"client/rendering/screen_loc/center_control", "client/rendering/screen_loc/center_offset_x"})
            self.assertEqual(dups, set())
            self.assertIn("client/rendering.dme:8", sites)
            self.assertIn("client/render_helper.dm:2", sites)
            expected_callers = frozenset({
                "client/rendering/screen_loc/center_control",
                "client/rendering/screen_loc/center_offset_x",
            })
            self.assertEqual(sites["client/rendering.dme:8"], expected_callers)
            self.assertEqual(sites["client/render_helper.dm:2"], frozenset({"client/rendering/screen_loc/center_control"}))

            log_path = root / "516.1654-rendering.log"
            log_path.write_text(
                make_client_log(
                    "516.1654",
                    [
                        ("client/rendering/screen_loc/center_control", "PASS", "", ()),
                        ("client/rendering/screen_loc/center_offset_x", "PASS", "", ()),
                    ],
                    checks={
                        "client/rendering/screen_loc/center_control": [
                            ("rendering.dme:8", "PASS"),
                            ("render_helper.dm:2", "PASS"),
                            ("rendering.dme:12", "PASS"),
                        ],
                        "client/rendering/screen_loc/center_offset_x": [
                            ("client\\rendering.dme:8", "PASS"),
                            ("rendering.dme:15", "PASS"),
                        ],
                    },
                ),
                encoding="utf-8",
            )
            with (
                patch("ci.report.ROOT", root),
                patch("ci.report.client_catalog", return_value=cases),
            ):
                out = io.StringIO()
                with redirect_stdout(out):
                    code = audit.audit([log_path], [], False, client=True, client_suite="rendering")
                self.assertEqual(code, 0, out.getvalue())
                self.assertIn("2/2 cases  4/4 static assertion sites", out.getvalue())

            # Negative test (Finding #1): warm-up-only sibling crediting must fail audit!
            (root / "client" / "rendering.dme").write_text(
                '#include "../framework/runner.dm"\n'
                '#include "../framework/client.dm"\n'
                "/proc/nt_client_register()\n"
                '    test("client/rendering/filter/outline_animate_pixel_x", /proc/check_px, 2962320)\n'
                '    test("client/rendering/filter/outline_animate_pixel_y", /proc/check_py, 2962320)\n'
                "/proc/shared_outline_helper()\n"
                "    CHECK_EQ(1, 1)\n"
                "    CHECK_EQ(2, 2)\n"
                "/proc/check_px()\n"
                "    shared_outline_helper()\n"
                "/proc/check_py()\n"
                "    shared_outline_helper()\n",
                encoding="utf-8",
            )
            sibling_cases = report.client_catalog(root)
            warmup_log = root / "516.1654-warmup-only.log"
            warmup_log.write_text(
                make_client_log(
                    "516.1654",
                    [
                        ("client/rendering/filter/outline_animate_pixel_x", "PASS", "", ()),
                        ("client/rendering/filter/outline_animate_pixel_y", "PASS", "", ()),
                    ],
                    checks={
                        "client/rendering/filter/outline_animate_pixel_x": [
                            ("rendering.dme:7", "PASS"),
                            ("rendering.dme:8", "PASS"),
                        ],
                        "client/rendering/filter/outline_animate_pixel_y": [
                            ("rendering.dme:7", "PASS"),
                        ],
                    },
                ),
                encoding="utf-8",
            )
            with (
                patch("ci.report.ROOT", root),
                patch("ci.report.client_catalog", return_value=sibling_cases),
            ):
                out_w = io.StringIO()
                with redirect_stdout(out_w):
                    code_w = audit.audit([warmup_log], [], False, client=True, client_suite="rendering")
                self.assertEqual(code_w, 1, out_w.getvalue())
                self.assertIn("Missing own site  client/rendering/filter/outline_animate_pixel_y", out_w.getvalue())

            # Wholly unavailable rendering suite must never pass green
            unavail_render = make_client_log(
                "516.1653",
                [
                    ("client/rendering/screen_loc/center_control", "UNAVAILABLE", "missing capture", ()),
                    ("client/rendering/screen_loc/center_offset_x", "UNAVAILABLE", "missing capture", ()),
                ],
            )
            class FakePopenUnavail:
                def __init__(self, cmd, stdout, stderr, cwd, **kwargs):
                    self.returncode = 3
                    stdout.write(unavail_render.encode())
                    stdout.flush()

                def communicate(self, timeout=None):
                    return (None, b"")

            with (
                patch("ci.matrix.subprocess.Popen", FakePopenUnavail),
                redirect_stdout(io.StringIO()) as out,
            ):
                self.assertFalse(
                    matrix.run_client(
                        "516.1653",
                        "rendering",
                        root,
                        {"client/rendering/screen_loc/center_control", "client/rendering/screen_loc/center_offset_x"},
                    )
                )
            self.assertIn("wholly unavailable", out.getvalue())


class ClientAuditTests(unittest.TestCase):
    def test_client_audit_passes_with_bare_and_windows_paths(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            setup_fake_client_repo(root)
            cases = report.client_catalog(root)
            sites, _, _ = audit.read_sources(root, client=True)
            # Determine exact CHECK_EQ line numbers in SAMPLE_SKIN_DME
            by_owner = {}
            for site, owners in sites.items():
                for owner in (owners if isinstance(owners, (set, frozenset)) else (owners,)):
                    by_owner.setdefault(owner, []).append(site.split(":", 1)[1])

            log_515 = root / "515.1637-skin.log"
            log_515.write_text(
                make_client_log(
                    "515.1637",
                    [
                        ("client/skin/round_trip", "PASS", "", ()),
                        ("client/skin/winget", "PASS", "", ()),
                        ("client/skin/winget/json", "XFAIL", "", ('skin.dme:26  raw expected "ok" got "dup"',)),
                        ("client/skin/future_only", "UNSUPPORTED", "requires 516", ()),
                    ],
                    checks={
                        "client/skin/round_trip": [(f"skin.dme:{by_owner['client/skin/round_trip'][0]}", "PASS")],
                        "client/skin/winget": [(f"client\\skin.dme:{by_owner['client/skin/winget'][0]}", "PASS")],
                        "client/skin/winget/json": [(f"skin.dme:{by_owner['client/skin/winget/json'][0]}", "FAIL")],
                    },
                ),
                encoding="utf-8",
            )
            log_516 = root / "516.1693-skin.log"
            log_516.write_text(
                make_client_log(
                    "516.1693",
                    [
                        ("client/skin/round_trip", "PASS", "", ()),
                        ("client/skin/winget", "PASS", "", ()),
                        ("client/skin/winget/json", "PASS", "", ()),
                        ("client/skin/future_only", "PASS", "", ()),
                    ],
                    checks={
                        "client/skin/round_trip": [(f"skin.dme:{by_owner['client/skin/round_trip'][0]}", "PASS")],
                        "client/skin/winget": [(f"client\\skin.dme:{by_owner['client/skin/winget'][0]}", "PASS")],
                        "client/skin/winget/json": [(f"skin.dme:{by_owner['client/skin/winget/json'][0]}", "PASS")],
                        "client/skin/future_only": [(f"skin.dme:{by_owner['client/skin/future_only'][0]}", "PASS")],
                    },
                ),
                encoding="utf-8",
            )
            with (
                patch("ci.report.ROOT", root),
                patch("ci.report.client_catalog", return_value=cases),
            ):
                out = io.StringIO()
                with redirect_stdout(out):
                    code = audit.audit([log_515, log_516], [], False, client=True)
                self.assertEqual(code, 0, out.getvalue())
                self.assertIn("4/4 cases  4/4 static assertion sites", out.getvalue())

    def test_client_audit_rejects_bad_traces_and_rules(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            bad_dme = SAMPLE_SKIN_DME.replace(
                'if(id == "client/skin/winget/json"',
                'if(id == "client/skin/unknown_rule"',
            )
            setup_fake_client_repo(root, skin_source=bad_dme)
            cases = report.client_catalog(root)
            sites, _, _ = audit.read_sources(root, client=True)
            by_owner = {}
            for site, owners in sites.items():
                for owner in (owners if isinstance(owners, (set, frozenset)) else (owners,)):
                    by_owner.setdefault(owner, []).append(site.split(":", 1)[1])

            # Wrong site attribution + missing future_only execution
            log_bad = root / "bad.log"
            log_bad.write_text(
                make_client_log(
                    "516.1693",
                    [
                        ("client/skin/round_trip", "PASS", "", ()),
                        ("client/skin/winget", "PASS", "", ()),
                        ("client/skin/winget/json", "PASS", "", ()),
                        ("client/skin/future_only", "UNAVAILABLE", "missing", ()),
                    ],
                    checks={
                        # Wrong owner line!
                        "client/skin/round_trip": [(f"skin.dme:{by_owner['client/skin/winget'][0]}", "PASS")],
                        "client/skin/winget": [(f"skin.dme:{by_owner['client/skin/winget'][0]}", "PASS")],
                        "client/skin/winget/json": [(f"skin.dme:{by_owner['client/skin/winget/json'][0]}", "PASS")],
                    },
                ),
                encoding="utf-8",
            )
            with (
                patch("ci.report.ROOT", root),
                patch("ci.report.client_catalog", return_value=cases),
            ):
                out = io.StringIO()
                with redirect_stdout(out):
                    code = audit.audit([log_bad], [], False, client=True)
                self.assertEqual(code, 1)
                text = out.getvalue()
                self.assertIn("Unknown failure rule  client/skin/unknown_rule", text)
                self.assertIn("Wrong site  client/skin/round_trip", text)
                self.assertIn("Always skipped  client/skin/future_only", text)
                self.assertIn("Unreached  client/skin.dme:", text)

            # Late check after result line
            setup_fake_client_repo(root)
            cases = report.client_catalog(root)
            late_log = root / "late.log"
            late_log.write_text(
                "naptime  DM 516.1693  DD 516.1693  MS Windows\n"
                "PASS client/skin/round_trip\n"
                f"CHECK client/skin/round_trip skin.dme:{by_owner['client/skin/round_trip'][0]} PASS\n"
                "1 passed  0 failed  0 errors  0 known  0 unexpected passes  0 skipped  0 unsupported  0 unavailable\n"
                "1 checks  0 mismatches  0 exceptions\n"
                "RESULT PASS\n"
                "DONE\n",
                encoding="utf-8",
            )
            with (
                patch("ci.report.ROOT", root),
                patch("ci.report.client_catalog", return_value=cases),
            ):
                out = io.StringIO()
                with redirect_stdout(out):
                    code = audit.audit([late_log], [], False, client=True)
                self.assertEqual(code, 1)
                self.assertIn("Late check  client/skin/round_trip", out.getvalue())

            # Client audit rejects logs missing DD or MS Windows in header
            for bad_header in ("naptime  DM 516.1693", "naptime  DM 516.1693  DD 516.1693"):
                trunc_log = root / "trunc.log"
                trunc_log.write_text(
                    f"{bad_header}\n"
                    f"CHECK client/skin/round_trip skin.dme:{by_owner['client/skin/round_trip'][0]} PASS\n"
                    "PASS client/skin/round_trip\n"
                    "1 passed  0 failed  0 errors  0 known  0 unexpected passes  0 skipped  0 unsupported  0 unavailable\n"
                    "1 checks  0 mismatches  0 exceptions\n"
                    "RESULT PASS\n"
                    "DONE\n",
                    encoding="utf-8",
                )
                with (
                    patch("ci.report.ROOT", root),
                    patch("ci.report.client_catalog", return_value=cases),
                ):
                    out = io.StringIO()
                    with redirect_stdout(out):
                        code = audit.audit([trunc_log], [], False, client=True)
                    self.assertEqual(code, 1)
                    self.assertIn("Missing daemon or platform header", out.getvalue())


class ClientWorkflowAndCliTests(unittest.TestCase):
    def test_client_workflow_structure(self):
        workflow_path = report.ROOT / ".github" / "workflows" / "client.yml"
        self.assertTrue(workflow_path.is_file())
        text = workflow_path.read_text(encoding="utf-8")
        test_yml = (report.ROOT / ".github" / "workflows" / "test.yml").read_text(encoding="utf-8")

        # Triggers and path filters
        self.assertIn("pull_request:", text)
        for path_filter in (
            "client/**",
            "framework/client.dm",
            "run.sh",
            "ci/**",
            "report/**",
            ".github/workflows/client.yml",
        ):
            self.assertIn(path_filter, text)
        self.assertIn("workflow_dispatch:", text)
        self.assertIn("full:", text)
        self.assertIn("suite:", text)

        # Read-only permissions and Ubuntu 24.04 Wine stack
        self.assertIn("contents: read", text)
        self.assertIn("persist-credentials: false", text)
        self.assertIn("runs-on: ubuntu-24.04", text)
        for pkg in (
            "wine",
            "wine32:i386",
            "libgl1:i386",
            "libglx-mesa0:i386",
            "libgl1-mesa-dri:i386",
            "libasound2t64:i386",
            "libasound2-plugins:i386",
            "xvfb",
            "xauth",
            "xdotool",
            "imagemagick",
            "cabextract",
            "openssl",
        ):
            self.assertIn(pkg, text)

        # Deterministic VC++ runtime + d3dx9_43 extraction + display & artifact wiring
        self.assertIn("vc_redist.x86.exe", text)
        self.assertIn("python3 -m ci.verify_vcredist \"$redist\" --ca-file ci/microsoft-authenticode-roots.pem", text)
        self.assertNotIn("-CAfile /etc/ssl/certs/ca-certificates.crt", text)

        roots_pem = (report.ROOT / "ci" / "microsoft-authenticode-roots.pem").read_text(encoding="utf-8")
        pem_blocks = re.findall(
            r"-----BEGIN CERTIFICATE-----\s+([A-Za-z0-9+/=\s]+?)\s+-----END CERTIFICATE-----",
            roots_pem,
        )
        root_hashes = {hashlib.sha256(base64.b64decode(block)).hexdigest() for block in pem_blocks}
        self.assertEqual(
            root_hashes,
            {
                # Microsoft Root Certificate Authority 2011
                "847df6a78497943f27fc72eb93f9a637320a02b561d0a91b09e87a7807ed7c61",
                # Microsoft Root Certificate Authority 2010
                "df545bf919a2439c36983b54cdfc903dfa4f37d3996d8d84b4c31eec6f3c163e",
            },
        )
        self.assertIn('"$install_status" != 194', text)
        self.assertNotIn('"$install_status" != 3010', text)
        self.assertIn("Wine builtin DLL", text)
        self.assertIn("Wine placeholder DLL", text)
        self.assertIn('NAPTIME_WINE_DLL_DIR="$RUNNER_TEMP/client-dlls"', text)
        self.assertIn('NAPTIME_WINE_TMPDIR="$RUNNER_TEMP/client-tmp"', text)
        self.assertIn("prepare-d3dx9", text)
        self.assertIn("d3dx9_43.dll", text)
        self.assertIn("d3dcompiler_43.dll", text)
        self.assertIn("mfc140u.dll", text)
        self.assertIn("msvcp140.dll", text)
        self.assertIn("vcruntime140.dll", text)
        self.assertIn("NAPTIME_CLIENT_USE_EXISTING_DISPLAY=1", text)
        self.assertIn("NAPTIME_CLIENT_ARTIFACTS:", text)
        self.assertIn("xvfb-run -a", text)
        self.assertIn("python3 -m ci.matrix", text)
        self.assertIn("python3 -m ci.audit", text)
        self.assertIn("if: always()", text)
        self.assertIn("part: ${{ fromJSON(inputs.full && '[0,1,2,3,4,5]' || '[0,1,2,3,4,5,6,7]') }}", text)
        self.assertIn("PARTS: ${{ inputs.full && 6 || 8 }}", text)
        self.assertIn("CACHE_RANGE: ${{ inputs.full && format('full-{0}', matrix.part) || format('key-8-{0}', matrix.part) }}", text)
        self.assertIn("name: client-logs-${{ matrix.part }}", text)
        self.assertIn("pattern: client-logs-*", text)
        self.assertIn("merge-multiple: true", text)
        self.assertGreaterEqual(matrix.CLIENT_RUN_TIMEOUT, 600)

        lines = text.splitlines()
        in_top_env = False
        in_job_env = False
        for line in lines:
            if line == "env:":
                in_top_env = True
                continue
            if in_top_env:
                if line and not line.startswith(" "):
                    in_top_env = False
                else:
                    self.assertNotIn("runner.", line, f"Invalid workflow-level runner context: {line}")
            if line == "    env:":
                in_job_env = True
                continue
            if in_job_env:
                if line and not line.startswith("      "):
                    in_job_env = False
                else:
                    self.assertNotIn("runner.", line, f"Invalid job-level runner context: {line}")

        # Every action uses pinned commit SHA matching test.yml (no floating @v tags)
        uses = re.findall(r"uses:\s*([^\s]+)", text)
        self.assertTrue(uses)
        for action in uses:
            self.assertRegex(action, r"@([0-9a-f]{40})$", f"Unpinned action: {action}")
            self.assertIn(action, test_yml, f"Action SHA should match test.yml: {action}")

        # Must not reference publish.yml or naptime-site
        self.assertNotIn("publish.yml", text)
        self.assertNotIn("naptime-site", text)

    def test_run_sh_client_argument_validation(self):
        run_sh = report.ROOT / "run.sh"
        cases = [
            (["--client-suite", "skin"], "--client-suite requires --client"),
            (["--client", "--client-suite", "interactive"], "Unknown client suite"),
            (["--client", "--client-suite", "does_not_exist"], "Unknown client suite"),
            (["--client", "--suite", "strings"], "Cannot combine --suite with --client"),
            (["--client", "--seed", "1"], "Only the main suite supports --seed"),
            (["--interactive"], "--interactive requires --client"),
            (["--client", "--interactive", "--client-suite", "skin"], "Cannot combine --interactive with --client-suite"),
            (["--client", "--exact"], "--exact requires --filter"),
        ]
        for argv, expected_err in cases:
            with self.subTest(argv=argv):
                res = subprocess.run(
                    ["bash", str(run_sh), *argv],
                    cwd=report.ROOT,
                    capture_output=True,
                    text=True,
                    timeout=10,
                )
                self.assertEqual(res.returncode, 2, res.stdout + res.stderr)
                self.assertIn(expected_err, res.stderr)

    def test_run_sh_client_rejects_absent_python_and_unexpected_exit(self):
        run_sh = report.ROOT / "run.sh"
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / "client").mkdir()
            (root / "client" / "skin.dme").write_text("// stub\n", encoding="utf-8")
            (root / "client" / "wine_client.py").write_text("# stub\n", encoding="utf-8")
            shutil_copy = root / "run.sh"
            shutil_copy.write_text(run_sh.read_text(encoding="utf-8"), encoding="utf-8")
            shutil_copy.chmod(0o755)

            env_missing = dict(os.environ, PYTHON="missing-naptime-helper-not-installed")
            res = subprocess.run(
                ["bash", str(shutil_copy), "--client", "--client-suite", "skin"],
                cwd=root,
                env=env_missing,
                capture_output=True,
                text=True,
                timeout=10,
            )
            self.assertEqual(res.returncode, 2, res.stdout + res.stderr)
            self.assertIn("Missing Python interpreter", res.stderr)

            bad_helper = root / "bad_python.sh"
            bad_helper.write_text("#!/usr/bin/env bash\nexit 42\n", encoding="utf-8")
            bad_helper.chmod(0o755)
            env_bad = dict(os.environ, PYTHON=str(bad_helper))
            res_bad = subprocess.run(
                ["bash", str(shutil_copy), "--client", "--client-suite", "skin"],
                cwd=root,
                env=env_bad,
                capture_output=True,
                text=True,
                timeout=10,
            )
            self.assertEqual(res_bad.returncode, 2, res_bad.stdout + res_bad.stderr)

    def test_run_sh_client_filter_unmatched_and_catalog_errors(self):
        run_sh = report.ROOT / "run.sh"
        for argv in (
            ["--client", "--filter", "client/rendering/absent"],
            ["--client", "--filter", "client/rendering/absent", "--list"],
            ["--client", "--filter", "client/rendering/absent", "--exact", "--verbose"],
        ):
            with self.subTest(argv=argv):
                res = subprocess.run(
                    ["bash", str(run_sh), *argv],
                    cwd=report.ROOT,
                    capture_output=True,
                    text=True,
                    timeout=10,
                )
                self.assertEqual(res.returncode, 2, res.stdout + res.stderr)
                self.assertIn("ERROR selection  no cases", res.stderr)

        res_cli = subprocess.run(
            [sys.executable, "-m", "ci.report", "client-suites", "--filter", "client/rendering/absent"],
            cwd=report.ROOT,
            capture_output=True,
            text=True,
            timeout=10,
        )
        self.assertEqual(res_cli.returncode, 2, res_cli.stdout + res_cli.stderr)
        self.assertIn("ERROR selection  no cases", res_cli.stderr)

        # Genuine catalog errors during filter routing must surface their real diagnostic
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / "client").mkdir()
            (root / "report").mkdir()
            shutil.copytree(report.ROOT / "ci", root / "ci", ignore=shutil.ignore_patterns("__pycache__"))
            (root / "client" / "wine_client.py").write_text("# stub\n", encoding="utf-8")
            (root / "report" / "reports.tsv").write_text("2924046\tknown title\n", encoding="utf-8")
            (root / "report" / "topics.tsv").write_text("headless/only\t#topic\n", encoding="utf-8")
            (root / "client" / "skin.dme").write_text(
                '/proc/nt_client_register()\n'
                '    test("client/skin/round_trip", /proc/check_rt, list(9999999))\n'
                "/proc/check_rt()\n    CHECK_EQ(1, 1)\n",
                encoding="utf-8",
            )
            run_copy = root / "run.sh"
            run_copy.write_text(run_sh.read_text(encoding="utf-8"), encoding="utf-8")
            run_copy.chmod(0o755)

            res_err = subprocess.run(
                ["bash", str(run_copy), "--client", "--filter", "client/skin/round_trip"],
                cwd=root,
                capture_output=True,
                text=True,
                timeout=10,
            )
            self.assertEqual(res_err.returncode, 2, res_err.stdout + res_err.stderr)
            self.assertIn("Missing report titles", res_err.stderr)
            self.assertNotIn("ERROR selection  no cases", res_err.stderr)

    def test_milestones3_to_6_required_vs_optional_suites_and_interactive(self):
        self.assertEqual(
            matrix.REQUIRED_CLIENT_SUITES,
            frozenset({
                "skin",
                "skin_wave34",
                "rendering",
                "rendering_wave23",
                "rendering_wave45",
                "input",
                "input_wave23",
                "sound",
                "session",
                "session_wave2",
                "sound_wave2",
            }),
        )
        self.assertEqual(audit.REQUIRED_CLIENT_SUITES, matrix.REQUIRED_CLIENT_SUITES)
        self.assertNotIn("browser", matrix.REQUIRED_CLIENT_SUITES)

        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            setup_fake_client_repo(root)
            (root / "client" / "browser.dme").write_text(
                '/proc/nt_client_register()\n'
                '    test("client/browser/transport/echo", /proc/check_browser_echo)\n'
                '    test("client/browser/lifecycle/remove_focused", /proc/check_browser_remove)\n'
                "/proc/check_browser_echo()\n    CHECK_EQ(1, 1)\n"
                "/proc/check_browser_remove()\n    CHECK_EQ(2, 2)\n",
                encoding="utf-8",
            )
            (root / "client" / "sound.dme").write_text(
                '/proc/nt_client_register()\n'
                '    test("client/sound/channel/lifecycle", /proc/check_sound_life)\n'
                "/proc/check_sound_life()\n    CHECK_EQ(1, 1)\n",
                encoding="utf-8",
            )
            (root / "client" / "interactive.dme").write_text(
                '/proc/nt_interactive_register()\n'
                '    test("client/interactive/audio/pan", /proc/manual_audio_pan)\n'
                "/proc/manual_audio_pan()\n    return 1\n",
                encoding="utf-8",
            )

            # interactive.dme stays strictly excluded from client_catalog() and isolated in interactive_catalog()
            auto_cases = report.client_catalog(root)
            manual_cases = report.interactive_catalog(root)
            self.assertNotIn("client/interactive/audio/pan", auto_cases)
            self.assertIn("client/interactive/audio/pan", manual_cases)
            self.assertEqual(manual_cases["client/interactive/audio/pan"]["suite"], "interactive")

            # Manual outcomes summary: strict schema (including fixture_rev), selected/registered cases,
            # expected build/environment, strictly increasing attempts, and one terminal per selected trial.
            def mrec(
                cid,
                tok,
                attempt,
                action,
                run_id="r1",
                build="516.1693",
                environment="MS Windows",
                fixture_rev="66a59b5",
            ):
                rec = {
                    "run": run_id,
                    "build": build,
                    "environment": environment,
                    "case_id": cid,
                    "trial_token": tok,
                    "attempt": attempt,
                    "action": action,
                }
                if fixture_rev is not None:
                    rec["fixture_rev"] = fixture_rev
                return rec

            outcomes = root / "outcomes.jsonl"
            outcomes.write_text(
                json.dumps(mrec("client/interactive/audio/pan", "t1-a1-s1", 1, "Replay")) + "\n"
                + json.dumps(mrec("client/interactive/audio/pan", "t1-a2-s2", 2, "Pass")) + "\n",
                encoding="utf-8",
            )
            summary_ok = report.summarize_manual_outcomes(
                outcomes,
                expected_cases=["client/interactive/audio/pan"],
                expected_build="516.1693",
                expected_environment="MS Windows",
                registered_cases=manual_cases,
            )
            self.assertEqual(summary_ok["exit_code"], 0)
            self.assertEqual(summary_ok["fixture_rev"], "66a59b5")

            # Missing fixture_rev rejected
            outcomes.write_text(
                json.dumps(mrec("client/interactive/audio/pan", "t1-a1-s1", 1, "Pass", fixture_rev=None)) + "\n",
                encoding="utf-8",
            )
            with self.assertRaisesRegex(ValueError, "fixture_rev"):
                report.summarize_manual_outcomes(outcomes, expected_cases=["client/interactive/audio/pan"])

            # Unregistered / unselected case rejected
            outcomes.write_text(
                json.dumps(mrec("client/interactive/audio/unregistered", "t1-a1-s1", 1, "Pass")) + "\n",
                encoding="utf-8",
            )
            with self.assertRaisesRegex(ValueError, "Unregistered manual case"):
                report.summarize_manual_outcomes(outcomes, registered_cases=manual_cases)
            with self.assertRaisesRegex(ValueError, "Unselected manual case"):
                report.summarize_manual_outcomes(outcomes, expected_cases=["client/interactive/audio/pan"])

            # Wrong build / wrong environment rejected
            outcomes.write_text(
                json.dumps(mrec("client/interactive/audio/pan", "t1-a1-s1", 1, "Pass", build="515.1637")) + "\n",
                encoding="utf-8",
            )
            with self.assertRaisesRegex(ValueError, "Unexpected manual build"):
                report.summarize_manual_outcomes(outcomes, expected_build="516.1693")
            outcomes.write_text(
                json.dumps(mrec("client/interactive/audio/pan", "t1-a1-s1", 1, "Pass", environment="UNIX")) + "\n",
                encoding="utf-8",
            )
            with self.assertRaisesRegex(ValueError, "Unexpected manual environment"):
                report.summarize_manual_outcomes(outcomes, expected_environment="MS Windows")

            # Non-increasing attempt rejected (attempt=1 then attempt=1, or skipped attempt=3)
            outcomes.write_text(
                json.dumps(mrec("client/interactive/audio/pan", "t1-a1-s1", 1, "Replay")) + "\n"
                + json.dumps(mrec("client/interactive/audio/pan", "t1-a1-s2", 1, "Pass")) + "\n",
                encoding="utf-8",
            )
            with self.assertRaisesRegex(ValueError, "Non-increasing attempt"):
                report.summarize_manual_outcomes(outcomes)

            # Pass on case 1 + Replay only on case 2 must NOT return PASS -> ERROR (2)
            outcomes.write_text(
                json.dumps(mrec("client/interactive/audio/pan", "t1-a1-s1", 1, "Pass")) + "\n"
                + json.dumps(mrec("client/interactive/audio/echo", "t2-a1-s2", 1, "Replay")) + "\n",
                encoding="utf-8",
            )
            self.assertEqual(report.summarize_manual_outcomes(outcomes)["exit_code"], 2)

            # Fail then Pass on same case must be rejected (duplicate terminal action)
            outcomes.write_text(
                json.dumps(mrec("client/interactive/audio/pan", "t1-a1-s1", 1, "Fail")) + "\n"
                + json.dumps(mrec("client/interactive/audio/pan", "t1-a2-s2", 2, "Pass")) + "\n",
                encoding="utf-8",
            )
            with self.assertRaisesRegex(ValueError, "Duplicate terminal action"):
                report.summarize_manual_outcomes(outcomes)

            # Pass on case 1 + Interrupted on case 2 -> NEUTRAL (3)
            outcomes.write_text(
                json.dumps(mrec("client/interactive/audio/pan", "t1-a1-s1", 1, "Pass")) + "\n"
                + json.dumps(mrec("client/interactive/audio/echo", "t2-a1-s2", 1, "Interrupted")) + "\n",
                encoding="utf-8",
            )
            self.assertEqual(report.summarize_manual_outcomes(outcomes)["exit_code"], 3)

            outcomes.write_text(
                json.dumps(mrec("client/interactive/audio/pan", "t1-a1-s1", 1, "Fail")) + "\n",
                encoding="utf-8",
            )
            self.assertEqual(report.summarize_manual_outcomes(outcomes)["exit_code"], 1)

            # Browser mixed UNSUPPORTED (515) + reviewed safety SKIP (remove_focused on 516.1654) + UNAVAILABLE (516.1693)
            # stays neutral (3), while arbitrary reasoned SKIP on transport/echo on 516.1693 fails BOTH audit & matrix!
            unavail_browser_515 = make_client_log(
                "515.1637",
                [
                    ("client/browser/transport/echo", "UNSUPPORTED", "requires 516", ()),
                    ("client/browser/lifecycle/remove_focused", "UNSUPPORTED", "requires 516", ()),
                ],
                checks={},
            )
            unavail_browser_1654 = make_client_log(
                "516.1654",
                [
                    ("client/browser/transport/echo", "UNAVAILABLE", "WebView2 absent in Wine prefix", ()),
                    ("client/browser/lifecycle/remove_focused", "SKIP", "crashes Dream Seeker before 516.1683", ()),
                ],
                checks={},
            )
            unavail_browser = make_client_log(
                "516.1693",
                [
                    ("client/browser/transport/echo", "UNAVAILABLE", "WebView2 absent in Wine prefix", ()),
                    ("client/browser/lifecycle/remove_focused", "UNAVAILABLE", "WebView2 absent in Wine prefix", ()),
                ],
                checks={},
            )
            bad_skip_browser = make_client_log(
                "516.1693",
                [
                    ("client/browser/transport/echo", "SKIP", "arbitrary reasoned skip on 1693", ()),
                    ("client/browser/lifecycle/remove_focused", "UNAVAILABLE", "WebView2 absent in Wine prefix", ()),
                ],
                checks={},
            )
            unavail_sound = make_client_log(
                "516.1693",
                [("client/sound/channel/lifecycle", "UNAVAILABLE", "missing ALSA null PCM", ())],
                checks={},
            )

            class FakePopenM36:
                def __init__(self, cmd, stdout, stderr, cwd, **kwargs):
                    self.returncode = FakePopenM36.reply.returncode
                    stdout.write(FakePopenM36.reply.stdout)
                    stdout.flush()
                    self._stderr = FakePopenM36.reply.stderr

                def communicate(self, timeout=None):
                    return (None, self._stderr)

            browser_ids = {"client/browser/transport/echo", "client/browser/lifecycle/remove_focused"}
            with patch("ci.matrix.subprocess.Popen", FakePopenM36):
                FakePopenM36.reply = subprocess.CompletedProcess([], 3, unavail_browser.encode(), b"")
                self.assertTrue(matrix.run_client("516.1693", "browser", root, browser_ids))
                FakePopenM36.reply = subprocess.CompletedProcess([], 3, unavail_browser_1654.encode(), b"")
                self.assertTrue(matrix.run_client("516.1654", "browser", root, browser_ids))
                FakePopenM36.reply = subprocess.CompletedProcess([], 3, bad_skip_browser.encode(), b"")
                with redirect_stdout(io.StringIO()):
                    self.assertFalse(matrix.run_client("516.1693", "browser", root, browser_ids))
                FakePopenM36.reply = subprocess.CompletedProcess([], 3, unavail_sound.encode(), b"")
                with redirect_stdout(io.StringIO()):
                    self.assertFalse(matrix.run_client("516.1693", "sound", root, {"client/sound/channel/lifecycle"}))

            b_log_515 = root / "browser-515.log"
            b_log_515.write_text(unavail_browser_515, encoding="utf-8")
            b_log_1654 = root / "browser-1654.log"
            b_log_1654.write_text(unavail_browser_1654, encoding="utf-8")
            b_log = root / "browser.log"
            b_log.write_text(unavail_browser, encoding="utf-8")
            b_bad_skip = root / "browser-bad-skip.log"
            b_bad_skip.write_text(bad_skip_browser, encoding="utf-8")
            s_log = root / "sound.log"
            s_log.write_text(unavail_sound, encoding="utf-8")
            with (
                patch("ci.report.ROOT", root),
                patch("ci.report.client_catalog", return_value=auto_cases),
            ):
                out_b = io.StringIO()
                with redirect_stdout(out_b):
                    code_b = audit.audit([b_log_515, b_log_1654, b_log], [], False, client=True, client_suite="browser")
                self.assertEqual(code_b, 3, out_b.getvalue())
                self.assertIn("Runtime unavailable  client/browser/transport/echo", out_b.getvalue())
                self.assertIn("Runtime unavailable  client/browser/lifecycle/remove_focused", out_b.getvalue())

                # Arbitrary reasoned SKIP on transport/echo on 516.1693 MUST fail audit (1)
                out_bad = io.StringIO()
                with redirect_stdout(out_bad):
                    code_bad = audit.audit([b_log_515, b_log_1654, b_bad_skip], [], False, client=True, client_suite="browser")
                self.assertEqual(code_bad, 1, out_bad.getvalue())
                self.assertIn("Disallowed skip  client/browser/transport/echo", out_bad.getvalue())

                # Arbitrary reasoned SKIP on transport/echo on 516.1693 MUST also fail matrix.combine (1)
                log_dir = root / "results" / "client" / "wine"
                log_dir.mkdir(parents=True, exist_ok=True)
                (log_dir / "515.1637-browser.log").write_text(unavail_browser_515, encoding="utf-8")
                (log_dir / "516.1654-browser.log").write_text(unavail_browser_1654, encoding="utf-8")
                (log_dir / "516.1693-browser.log").write_text(bad_skip_browser, encoding="utf-8")
                prev_cwd = Path.cwd()
                try:
                    os.chdir(root)
                    with (
                        patch("ci.report.lookup", return_value={}),
                        patch("ci.matrix.builds", return_value=iter(["515.1637", "516.1654", "516.1693"])),
                        redirect_stdout(io.StringIO()) as comb_out,
                    ):
                        comb_bad = matrix.combine(full=False, client=True, client_suite="browser")
                    self.assertEqual(comb_bad, 1, comb_out.getvalue())
                    self.assertIn("disallowed skip client/browser/transport/echo", comb_out.getvalue())

                    # Valid reviewed safety skip + unavailable stays neutral (3) in matrix.combine
                    (log_dir / "516.1693-browser.log").write_text(unavail_browser, encoding="utf-8")
                    with (
                        patch("ci.report.lookup", return_value={}),
                        patch("ci.matrix.builds", return_value=iter(["515.1637", "516.1654", "516.1693"])),
                        redirect_stdout(io.StringIO()) as comb_ok_out,
                    ):
                        comb_ok = matrix.combine(full=False, client=True, client_suite="browser")
                    self.assertEqual(comb_ok, 3, comb_ok_out.getvalue())
                finally:
                    os.chdir(prev_cwd)

                out_s = io.StringIO()
                with redirect_stdout(out_s):
                    code_s = audit.audit([s_log], [], False, client=True, client_suite="sound")
                self.assertEqual(code_s, 1, out_s.getvalue())
                self.assertIn("Always skipped  client/sound/channel/lifecycle", out_s.getvalue())

            split_suites = (
                ("rendering_wave23", "client/rendering/wave23/smoke"),
                ("rendering_wave45", "client/rendering/wave45/smoke"),
                ("session_wave2", "client/session/wave2/smoke"),
                ("sound_wave2", "client/sound/wave2/smoke"),
            )
            for suite_name, cid in split_suites:
                (root / "client" / f"{suite_name}.dme").write_text(
                    '/proc/nt_client_register()\n'
                    f'    test("{cid}", /proc/check_{suite_name})\n'
                    f"/proc/check_{suite_name}()\n    CHECK_EQ(1, 1)\n",
                    encoding="utf-8",
                )
            split_cases = report.client_catalog(root)
            log_dir = root / "results" / "client" / "wine"
            log_dir.mkdir(parents=True, exist_ok=True)
            prev_cwd = Path.cwd()
            try:
                os.chdir(root)
                with (
                    patch("ci.report.ROOT", root),
                    patch("ci.report.client_catalog", return_value=split_cases),
                    patch("ci.report.lookup", return_value={}),
                    patch("ci.matrix.builds", side_effect=lambda *a, **kw: iter(["516.1693"])),
                ):
                    for suite_name, cid in split_suites:
                        unavail_text = make_client_log(
                            "516.1693",
                            [(cid, "UNAVAILABLE", "missing runtime", ())],
                            checks={},
                        )
                        FakePopenM36.reply = subprocess.CompletedProcess([], 3, unavail_text.encode(), b"")
                        with (
                            patch("ci.matrix.subprocess.Popen", FakePopenM36),
                            redirect_stdout(io.StringIO()) as run_unavail_out,
                        ):
                            self.assertFalse(matrix.run_client("516.1693", suite_name, root, {cid}))
                        self.assertIn(f"{suite_name} suite is wholly unavailable", run_unavail_out.getvalue())

                        unavail_log = log_dir / f"516.1693-{suite_name}.log"
                        unavail_log.write_text(unavail_text, encoding="utf-8")
                        with redirect_stdout(io.StringIO()) as comb_unavail_out:
                            comb_rc = matrix.combine(full=False, client=True, client_suite=suite_name)
                        self.assertEqual(comb_rc, 1, comb_unavail_out.getvalue())
                        self.assertIn(f"{suite_name} suite is wholly unavailable", comb_unavail_out.getvalue())

                        with redirect_stdout(io.StringIO()) as audit_unavail_out:
                            audit_rc = audit.audit([unavail_log], [], False, client=True, client_suite=suite_name)
                        self.assertEqual(audit_rc, 1, audit_unavail_out.getvalue())
                        self.assertIn(f"Always skipped  {cid}", audit_unavail_out.getvalue())
            finally:
                os.chdir(prev_cwd)

            # Workflow combines client results accepting neutral (3) only because combine() returns 1 on XPASS/unexplained skip
            wf_text = (report.ROOT / ".github" / "workflows" / "client.yml").read_text(encoding="utf-8")
            self.assertIn("combine_status=0", wf_text)
            self.assertIn('"$combine_status" != 3', wf_text)

            # run.sh --interactive requires operator-visible DISPLAY unconditionally (no Xvfb override)
            run_sh = report.ROOT / "run.sh"
            run_text = run_sh.read_text(encoding="utf-8")
            self.assertNotIn("NAPTIME_INTERACTIVE_XVFB", run_text)
            self.assertIn('manual_dir="$artifacts_root/manual/$run_id"', run_text)
            env_no_display = {k: v for k, v in os.environ.items() if k not in ("DISPLAY", "CI", "GITHUB_ACTIONS")}
            env_no_display["NAPTIME_INTERACTIVE_XVFB"] = "1"
            (root / "client" / "wine_client.py").write_text("# stub\n", encoding="utf-8")
            run_copy = root / "run.sh"
            run_copy.write_text(run_text, encoding="utf-8")
            run_copy.chmod(0o755)
            res_nodisp = subprocess.run(
                ["bash", str(run_copy), "--client", "--interactive"],
                cwd=root,
                env=env_no_display,
                capture_output=True,
                text=True,
                timeout=10,
            )
            self.assertEqual(res_nodisp.returncode, 2)
            self.assertIn("operator-visible DISPLAY", res_nodisp.stderr)

    def test_m36_helper_ownership_include_discovery_and_xpass_hard_fail(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / "client").mkdir(parents=True)
            (root / "report").mkdir(parents=True)
            (root / "report" / "reports.tsv").write_text(
                "2924046\twinget as json function has an odd return for strings\n",
                encoding="utf-8",
            )
            (root / "report" / "topics.tsv").write_text("headless/only\t#topic\n", encoding="utf-8")
            (root / "client" / "render_helper.dm").write_text(
                "/proc/helper_a()\n    CHECK_EQ(1, 1)\n"
                "/proc/helper_b()\n    CHECK_EQ(2, 2)\n",
                encoding="utf-8",
            )
            (root / "client" / "unused_helper.dm").write_text(
                "/proc/unused_fn()\n    CHECK_EQ(9, 9)\n",
                encoding="utf-8",
            )
            (root / "client" / "rendering.dme").write_text(
                '#include "render_helper.dm"\n'
                '/proc/nt_client_register()\n'
                '    test("client/rendering/a", /proc/test_a)\n'
                '    test("client/rendering/b", /proc/test_b)\n'
                "/proc/test_a()\n    helper_a()\n    CHECK_EQ(3, 3)\n"
                "/proc/test_b()\n    helper_b()\n    CHECK_EQ(4, 4)\n",
                encoding="utf-8",
            )
            cases = report.client_catalog(root)
            sites, _, _ = audit.read_sources(root, client=True)
            self.assertFalse(any("unused_helper.dm" in s for s in sites))
            self.assertEqual(sites["client/render_helper.dm:2"], frozenset({"client/rendering/a"}))
            self.assertEqual(sites["client/render_helper.dm:4"], frozenset({"client/rendering/b"}))

            # XPASS in client audit must return hard failure (1), never neutral (3)
            xpass_log = root / "xpass.log"
            xpass_log.write_text(
                make_client_log(
                    "516.1693",
                    [
                        ("client/rendering/a", "XPASS", "", ()),
                        ("client/rendering/b", "PASS", "", ()),
                    ],
                    checks={
                        "client/rendering/a": [("render_helper.dm:2", "PASS"), ("rendering.dme:7", "PASS")],
                        "client/rendering/b": [("render_helper.dm:4", "PASS"), ("rendering.dme:10", "PASS")],
                    },
                ),
                encoding="utf-8",
            )
            with (
                patch("ci.report.ROOT", root),
                patch("ci.report.client_catalog", return_value=cases),
            ):
                out = io.StringIO()
                with redirect_stdout(out):
                    code = audit.audit([xpass_log], [], False, client=True)
                self.assertEqual(code, 1)
                self.assertIn("Unexpected pass  client/rendering/a", out.getvalue())

            # matrix.execute preserves partial log on timeout
            partial_log = root / "timeout.log"
            with self.assertRaises(subprocess.TimeoutExpired), redirect_stdout(io.StringIO()):
                matrix.execute(
                    [sys.executable, "-c", "import sys, time; print('M36_PARTIAL', flush=True); time.sleep(30)"],
                    "wine",
                    "516.1693",
                    "rendering",
                    partial_log,
                    expected_cases={"client/rendering/a"},
                    timeout=2.0,
                    require_daemon=True,
                )
            self.assertIn("M36_PARTIAL", partial_log.read_text(encoding="utf-8"))

    def test_m2_helper_ownership_include_discovery_and_timeout_cleanup(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / "client").mkdir(parents=True)
            (root / "report").mkdir(parents=True)
            (root / "report" / "reports.tsv").write_text(
                "2924046\twinget as json function has an odd return for strings\n",
                encoding="utf-8",
            )
            (root / "report" / "topics.tsv").write_text("headless/only\t#topic\n", encoding="utf-8")
            (root / "client" / "render_helper.dm").write_text(
                "/proc/helper_center()\n    CHECK_EQ(1, 1)\n"
                "/proc/helper_color()\n    CHECK_EQ(2, 2)\n",
                encoding="utf-8",
            )
            (root / "client" / "proactive_rendering.dm").write_text(
                '/proc/register_proactive()\n    test("client/rendering/proactive/basic", /proc/test_pro_basic)\n'
                "/proc/test_pro_basic()\n    CHECK_EQ(3, 3)\n",
                encoding="utf-8",
            )
            # Unrelated unincluded DM file must be ignored by catalog and audit
            (root / "client" / "unused_helper.dm").write_text(
                "/proc/unused_fn()\n    CHECK_EQ(9, 9)\n",
                encoding="utf-8",
            )
            (root / "client" / "rendering.dme").write_text(
                '#include "render_helper.dm"\n'
                '#include "proactive_rendering.dm"\n'
                '/proc/nt_client_register()\n'
                '    test("client/rendering/center", /proc/test_center)\n'
                '    test("client/rendering/color", /proc/test_color)\n'
                '    register_proactive()\n'
                "/proc/test_center()\n    helper_center()\n    CHECK_EQ(4, 4)\n"
                "/proc/test_color()\n    helper_color()\n    CHECK_EQ(5, 5)\n",
                encoding="utf-8",
            )
            cases = report.client_catalog(root)
            self.assertEqual(
                set(cases),
                {"client/rendering/center", "client/rendering/color", "client/rendering/proactive/basic"},
            )
            self.assertEqual(report.select_client_suites("client/rendering/proactive", root=root), ["rendering"])
            sites, _, _ = audit.read_sources(root, client=True)
            self.assertFalse(any("unused_helper.dm" in s for s in sites))
            self.assertEqual(sites["client/render_helper.dm:2"], frozenset({"client/rendering/center"}))
            self.assertEqual(sites["client/render_helper.dm:4"], frozenset({"client/rendering/color"}))

            # Cross-attributing color helper to center case must fail audit
            spoof_log = root / "spoof.log"
            spoof_log.write_text(
                make_client_log(
                    "516.1693",
                    [
                        ("client/rendering/center", "PASS", "", ()),
                        ("client/rendering/color", "PASS", "", ()),
                        ("client/rendering/proactive/basic", "PASS", "", ()),
                    ],
                    checks={
                        "client/rendering/center": [
                            ("render_helper.dm:2", "PASS"),
                            ("render_helper.dm:4", "PASS"),
                            ("rendering.dme:9", "PASS"),
                        ],
                        "client/rendering/color": [("render_helper.dm:2", "PASS")],
                        "client/rendering/proactive/basic": [("proactive_rendering.dm:4", "PASS")],
                    },
                ),
                encoding="utf-8",
            )
            with (
                patch("ci.report.ROOT", root),
                patch("ci.report.client_catalog", return_value=cases),
            ):
                out = io.StringIO()
                with redirect_stdout(out):
                    code = audit.audit([spoof_log], [], False, client=True)
                self.assertEqual(code, 1)
                self.assertIn("Wrong site  client/rendering/center  client/render_helper.dm:4", out.getvalue())
                self.assertIn("Missing own site  client/rendering/color", out.getvalue())

            # matrix.execute preserves partial log on timeout and terminates process group
            partial_log = root / "timeout.log"
            with self.assertRaises(subprocess.TimeoutExpired), redirect_stdout(io.StringIO()):
                matrix.execute(
                    [sys.executable, "-c", "import sys, time; print('PARTIAL_LINE', flush=True); time.sleep(30)"],
                    "wine",
                    "516.1693",
                    "rendering",
                    partial_log,
                    expected_cases={"client/rendering/center"},
                    timeout=2.0,
                    require_daemon=True,
                )
            self.assertIn("PARTIAL_LINE", partial_log.read_text(encoding="utf-8"))

            # run.sh preserves real catalog errors instead of masking as no matches
            run_sh = report.ROOT / "run.sh"
            (root / "client" / "wine_client.py").write_text("# stub\n", encoding="utf-8")
            (root / "ci").mkdir()
            for fname in ("__init__.py", "report.py"):
                src = report.ROOT / "ci" / fname
                if src.is_file():
                    (root / "ci" / fname).write_text(src.read_text(encoding="utf-8"), encoding="utf-8")
            (root / "client" / "rendering.dme").write_text(
                '/proc/nt_client_register()\n    test("client/rendering/bad", /proc/missing_proc)\n',
                encoding="utf-8",
            )
            run_copy = root / "run.sh"
            run_copy.write_text(run_sh.read_text(encoding="utf-8"), encoding="utf-8")
            run_copy.chmod(0o755)
            res = subprocess.run(
                ["bash", str(run_copy), "--client", "--filter", "client/rendering"],
                cwd=root,
                capture_output=True,
                text=True,
                timeout=10,
            )
            self.assertEqual(res.returncode, 2)
            self.assertIn("Missing test target", res.stderr)
            self.assertNotIn("ERROR selection  no cases", res.stderr)

    def test_wine_client_evaluate_output_verbose_and_trace_reconciliation(self):
        wc_path = report.ROOT / "client" / "wine_client.py"
        spec = importlib.util.spec_from_file_location("_naptime_test_wine_client_m36", wc_path)
        self.assertIsNotNone(spec)
        wc = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(wc)

        bare_pass = (
            "naptime  DM 516.1693  DD 516.1693  MS Windows\n"
            "4 passed  0 failed  0 errors  0 known  0 unexpected passes  0 skipped  0 unsupported  0 unavailable\n"
            "RESULT PASS\n"
            "DONE\n"
        )
        code, trimmed, err = wc.evaluate_output(bare_pass, "516.1693", list_only=False, verbose=False, trace=False)
        self.assertEqual((code, err), (0, ""))
        self.assertIsNotNone(trimmed)

        good_verbose_trace = (
            "naptime  DM 516.1693  DD 516.1693  MS Windows\n"
            "CHECK client/skin/round_trip skin.dme:132 PASS\n"
            "PASS client/skin/round_trip\n"
            "CHECK client/skin/winget/json skin.dme:161 PASS\n"
            "PASS client/skin/winget/json\n"
            "CHECK client/skin/winget/json_dm skin.dme:171 PASS\n"
            "PASS client/skin/winget/json_dm\n"
            "CHECK client/skin/winset/minimized_maximized skin.dme:187 PASS\n"
            "PASS client/skin/winset/minimized_maximized\n"
            "4 passed  0 failed  0 errors  0 known  0 unexpected passes  0 skipped  0 unsupported  0 unavailable\n"
            "4 checks  0 mismatches  0 exceptions\n"
            "RESULT PASS\n"
            "DONE\n"
        )
        code, trimmed, err = wc.evaluate_output(good_verbose_trace, "516.1693", list_only=False, verbose=True, trace=True)
        self.assertEqual((code, err), (0, ""))
        self.assertIsNotNone(trimmed)

        good_xfail_trace = (
            "naptime  DM 515.1637  DD 515.1637  MS Windows\n"
            "CHECK client/skin/winget/json skin.dme:161 PASS\n"
            "CHECK client/skin/winget/json skin.dme:165 FAIL\n"
            "XFAIL client/skin/winget/json\n"
            '  skin.dme:165  nt_skin_cap_last expected "a" got "b"\n'
            "0 passed  0 failed  0 errors  1 known  0 unexpected passes  0 skipped  0 unsupported  0 unavailable\n"
            "2 checks  1 mismatches  0 exceptions\n"
            "RESULT PASS\n"
            "DONE\n"
        )
        code, _, err = wc.evaluate_output(good_xfail_trace, "515.1637", list_only=False, verbose=True, trace=True)
        self.assertEqual((code, err), (0, ""))

        no_match_bare = (
            "naptime  DM 516.1693  DD 516.1693  MS Windows\n"
            "ERROR selection  no cases\n"
            "0 passed  0 failed  1 errors  0 known  0 unexpected passes  0 skipped  0 unsupported  0 unavailable\n"
            "RESULT ERROR\n"
            "DONE\n"
        )
        code, trimmed, err = wc.evaluate_output(no_match_bare, "516.1693", list_only=False, verbose=False, trace=False)
        self.assertEqual((code, err), (2, ""))
        self.assertTrue(trimmed.endswith("RESULT ERROR\nDONE\n"))

        no_match_verbose = no_match_bare.replace(
            "RESULT ERROR\n",
            "0 checks  0 mismatches  0 exceptions\nRESULT ERROR\n",
        )
        code, trimmed, err = wc.evaluate_output(no_match_verbose, "516.1693", list_only=False, verbose=True, trace=True)
        self.assertEqual((code, err), (2, ""))
        self.assertTrue(trimmed.endswith("RESULT ERROR\nDONE\n"))

        mut_dropped = good_verbose_trace.replace("PASS client/skin/round_trip\n", "").replace(
            "4 checks  0 mismatches  0 exceptions\n", ""
        )
        code, _, err = wc.evaluate_output(mut_dropped, "516.1693", list_only=False, verbose=True, trace=True)
        self.assertEqual(code, 2)
        self.assertIn("check totals", err)

        mut_dropped_row = good_verbose_trace.replace("PASS client/skin/round_trip\n", "")
        code, _, err = wc.evaluate_output(mut_dropped_row, "516.1693", list_only=False, verbose=True, trace=True)
        self.assertEqual(code, 2)
        self.assertIn("PASS rows", err)

        mut_check_fail = good_verbose_trace.replace(
            "CHECK client/skin/round_trip skin.dme:132 PASS",
            "CHECK client/skin/round_trip skin.dme:132 FAIL",
            1,
        )
        code, _, err = wc.evaluate_output(mut_check_fail, "516.1693", list_only=False, verbose=True, trace=True)
        self.assertEqual(code, 2)
        self.assertIn("mismatches", err)

        mut_check_fail_forged = mut_check_fail.replace(
            "4 checks  0 mismatches  0 exceptions",
            "4 checks  1 mismatches  0 exceptions",
        )
        code, _, err = wc.evaluate_output(mut_check_fail_forged, "516.1693", list_only=False, verbose=True, trace=True)
        self.assertEqual(code, 2)
        self.assertIn("despite failing CHECK", err)

        mut_check_err = good_verbose_trace.replace(
            "CHECK client/skin/round_trip skin.dme:132 PASS",
            "CHECK client/skin/round_trip skin.dme:132 ERROR",
            1,
        )
        code, _, err = wc.evaluate_output(mut_check_err, "516.1693", list_only=False, verbose=True, trace=True)
        self.assertEqual(code, 2)
        self.assertTrue(err)

        listing = (
            "naptime  DM 515.1637  DD 515.1637  MS Windows\n"
            "client/skin/round_trip\n"
            "1 cases\n"
            "RESULT PASS\n"
            "DONE\n"
        )
        self.assertEqual(wc.evaluate_output(listing, "515.1637", list_only=True)[0::2], (0, ""))
        code, _, err = wc.evaluate_output(listing, "515.1637", list_only=False)
        self.assertEqual(code, 2)
        self.assertIn("listing summary", err)

    def test_verify_vcredist_cryptographic_pass_and_tamper_rejection(self):
        def der_len(n: int) -> bytes:
            if n < 0x80:
                return bytes([n])
            b = n.to_bytes((n.bit_length() + 7) // 8, "big")
            return bytes([0x80 | len(b)]) + b

        def der_tlv(tag: int, body: bytes) -> bytes:
            return bytes([tag]) + der_len(len(body)) + body

        def der_oid(oid: str) -> bytes:
            parts = [int(x) for x in oid.split(".")]
            out = bytearray([parts[0] * 40 + parts[1]])
            for v in parts[2:]:
                chunks = [v & 0x7F]
                v >>= 7
                while v:
                    chunks.append((v & 0x7F) | 0x80)
                    v >>= 7
                out.extend(reversed(chunks))
            return der_tlv(0x06, bytes(out))

        def inject_authenticode_timestamp(cms_der: bytes, tst_der: bytes) -> bytes:
            _, ci_cs, ci_ce, _ = verify_vcredist._read_tlv(cms_der, 0)
            ci_parts = verify_vcredist._iter_children(cms_der, ci_cs, ci_ce)
            _, sd_cs, sd_ce, _ = verify_vcredist._read_tlv(cms_der, ci_parts[1][1])
            sd_parts = verify_vcredist._iter_children(cms_der, sd_cs, sd_ce)
            eci_parts = verify_vcredist._iter_children(cms_der, sd_parts[2][1], sd_parts[2][2])
            ec_tag, ec_cs, ec_ce, _ = verify_vcredist._read_tlv(cms_der, eci_parts[1][1])
            self.assertEqual(ec_tag, 0x04)
            new_eci = der_tlv(0x30, eci_parts[0][3] + der_tlv(0xA0, der_tlv(0x30, cms_der[ec_cs:ec_ce])))
            si_list = verify_vcredist._iter_children(cms_der, sd_parts[-1][1], sd_parts[-1][2])
            si_body = cms_der[si_list[0][1] : si_list[0][2]]
            attr = der_tlv(0x30, der_oid(verify_vcredist.OID_MS_RFC3161_TIMESTAMP) + der_tlv(0x31, tst_der))
            new_si = der_tlv(0x30, si_body + der_tlv(0xA1, attr))
            new_sd = b"".join(p[3] for p in sd_parts[:2]) + new_eci + b"".join(p[3] for p in sd_parts[3:-1]) + der_tlv(0x31, new_si)
            return der_tlv(0x30, ci_parts[0][3] + der_tlv(0xA0, der_tlv(0x30, new_sd)))

        openssl = verify_vcredist._find_openssl()
        with tempfile.TemporaryDirectory() as folder:
            t = Path(folder)
            for name, subj in (
                ("ca", "/C=US/ST=Washington/L=Redmond/O=Microsoft Corporation/CN=Test Root CA"),
                ("wrong_ca", "/C=US/ST=Washington/L=Redmond/O=Other Corp/CN=Wrong Root CA"),
            ):
                subprocess.run(
                    [
                        openssl, "req", "-x509", "-newkey", "rsa:2048", "-nodes",
                        "-keyout", str(t / f"{name}.key"), "-out", str(t / f"{name}.pem"),
                        "-days", "365", "-subj", subj, "-addext", "basicConstraints=critical,CA:TRUE",
                    ],
                    check=True,
                    capture_output=True,
                )
            for name, subj, eku in (
                ("signer", "/C=US/ST=Washington/L=Redmond/O=Microsoft Corporation/CN=Microsoft Corporation", "codeSigning"),
                ("tsa", "/C=US/ST=Washington/L=Redmond/O=Microsoft Corporation/CN=Microsoft Time-Stamp Service", "timeStamping"),
            ):
                subprocess.run(
                    [
                        openssl, "req", "-newkey", "rsa:2048", "-nodes",
                        "-keyout", str(t / f"{name}.key"), "-out", str(t / f"{name}.csr"),
                        "-subj", subj,
                    ],
                    check=True,
                    capture_output=True,
                )
                extf = t / f"{name}.ext"
                extf.write_text(f"extendedKeyUsage=critical,{eku}\nkeyUsage=critical,digitalSignature\n", encoding="utf-8")
                subprocess.run(
                    [
                        openssl, "x509", "-req", "-in", str(t / f"{name}.csr"),
                        "-CA", str(t / "ca.pem"), "-CAkey", str(t / "ca.key"), "-CAcreateserial",
                        "-out", str(t / f"{name}.pem"), "-days", "30", "-extfile", str(extf),
                    ],
                    check=True,
                    capture_output=True,
                )

            pe = bytearray(0x200)
            pe[0:2] = b"MZ"
            struct.pack_into("<I", pe, 0x3C, 0x40)
            pe[0x40:0x44] = b"PE\x00\x00"
            struct.pack_into("<H", pe, 0x40 + 20, 224)
            opt = 0x40 + 24
            struct.pack_into("<H", pe, opt, 0x10B)
            struct.pack_into("<I", pe, opt + 92, 16)
            pe.extend(b"NAPTIME_TEST_PE_PAYLOAD" * 16)

            checksum_off = opt + 64
            cert_dir_off = opt + 96 + 4 * 8
            pe_sha256 = hashlib.sha256(
                pe[:checksum_off] + pe[checksum_off + 4 : cert_dir_off] + pe[cert_dir_off + 8 :]
            ).digest()

            spc_body = der_tlv(0x30, der_oid("1.3.6.1.4.1.311.2.1.15") + der_tlv(0x05, b"")) + der_tlv(
                0x30, der_tlv(0x30, der_oid(verify_vcredist.OID_SHA256) + der_tlv(0x05, b"")) + der_tlv(0x04, pe_sha256)
            )
            (t / "spc.bin").write_bytes(spc_body)
            subprocess.run(
                [
                    openssl, "cms", "-sign", "-binary", "-nodetach", "-nosmimecap", "-md", "sha256",
                    "-econtent_type", verify_vcredist.OID_SPC_INDIRECT_DATA,
                    "-in", str(t / "spc.bin"), "-signer", str(t / "signer.pem"), "-inkey", str(t / "signer.key"),
                    "-outform", "DER", "-out", str(t / "sig_cms.der"),
                ],
                check=True,
                capture_output=True,
            )
            sig_cms_der = (t / "sig_cms.der").read_bytes()
            _, ci_cs, ci_ce, _ = verify_vcredist._read_tlv(sig_cms_der, 0)
            ci_parts = verify_vcredist._iter_children(sig_cms_der, ci_cs, ci_ce)
            _, sd_cs, sd_ce, _ = verify_vcredist._read_tlv(sig_cms_der, ci_parts[1][1])
            sd_parts = verify_vcredist._iter_children(sig_cms_der, sd_cs, sd_ce)
            si_list = verify_vcredist._iter_children(sig_cms_der, sd_parts[-1][1], sd_parts[-1][2])
            enc_digest = next(
                sig_cms_der[cs:ce]
                for tag, cs, ce, _ in verify_vcredist._iter_children(sig_cms_der, si_list[0][1], si_list[0][2])
                if tag == 0x04
            )
            now_str = datetime.now(timezone.utc).strftime("%Y%m%d%H%M%SZ").encode("ascii")
            tstinfo = der_tlv(
                0x30,
                der_tlv(0x02, b"\x01")
                + der_oid("1.3.6.1.4.1.311.10.3.28")
                + der_tlv(0x30, der_tlv(0x30, der_oid(verify_vcredist.OID_SHA256) + der_tlv(0x05, b"")) + der_tlv(0x04, hashlib.sha256(enc_digest).digest()))
                + der_tlv(0x02, b"\x01")
                + der_tlv(0x18, now_str),
            )
            (t / "tstinfo.der").write_bytes(tstinfo)
            subprocess.run(
                [
                    openssl, "cms", "-sign", "-binary", "-nodetach", "-nosmimecap", "-md", "sha256",
                    "-econtent_type", "1.2.840.113549.1.9.16.1.4",
                    "-in", str(t / "tstinfo.der"), "-signer", str(t / "tsa.pem"), "-inkey", str(t / "tsa.key"),
                    "-outform", "DER", "-out", str(t / "tst.der"),
                ],
                check=True,
                capture_output=True,
            )
            pkcs7_auth = inject_authenticode_timestamp(sig_cms_der, (t / "tst.der").read_bytes())
            win_cert = struct.pack("<IHH", 8 + len(pkcs7_auth), 0x0200, 0x0002) + pkcs7_auth
            win_cert += b"\x00" * ((-len(win_cert)) % 8)
            struct.pack_into("<II", pe, cert_dir_off, len(pe), len(win_cert))
            pe.extend(win_cert)

            valid_exe = t / "valid.exe"
            valid_exe.write_bytes(pe)
            verified = verify_vcredist.verify_executable(valid_exe, t / "ca.pem", openssl=openssl)
            self.assertEqual(verified["pe_digest"], pe_sha256.hex())
            self.assertIn("CN=Microsoft Corporation", verified["signer_subject"])

            bad_pe = bytearray(pe)
            bad_pe[0x210] ^= 0x01
            bad_pe_path = t / "bad_pe.exe"
            bad_pe_path.write_bytes(bad_pe)
            with self.assertRaisesRegex(verify_vcredist.VerificationError, "PE Authenticode digest mismatch"):
                verify_vcredist.verify_executable(bad_pe_path, t / "ca.pem", openssl=openssl)

            bad_sig = bytearray(pe)
            bad_sig[-24] ^= 0x01
            bad_sig_path = t / "bad_sig.exe"
            bad_sig_path.write_bytes(bad_sig)
            with self.assertRaises(verify_vcredist.VerificationError):
                verify_vcredist.verify_executable(bad_sig_path, t / "ca.pem", openssl=openssl)

            vv_src = (report.ROOT / "ci" / "verify_vcredist.py").read_text(encoding="utf-8")
            self.assertIn('"-no-CApath"', vv_src)
            self.assertIn('"-no-CAstore"', vv_src)
            cert_dir = t / "ambient_certs"
            cert_dir.mkdir()
            subj_hash = subprocess.run(
                [openssl, "x509", "-in", str(t / "ca.pem"), "-noout", "-subject_hash"],
                check=True,
                text=True,
                capture_output=True,
            ).stdout.strip()
            (cert_dir / f"{subj_hash}.0").write_text((t / "ca.pem").read_text(encoding="utf-8"), encoding="utf-8")
            with patch.dict(
                os.environ,
                {"SSL_CERT_FILE": str(t / "ca.pem"), "SSL_CERT_DIR": str(cert_dir)},
                clear=False,
            ):
                with self.assertRaisesRegex(verify_vcredist.VerificationError, "openssl cms failed"):
                    verify_vcredist.verify_executable(valid_exe, t / "wrong_ca.pem", openssl=openssl)

    def test_input_click_missing_args_safety_skip_policy(self):
        cid = "client/input/macro/click_missing_args"
        reason = "missing-arg Click macro crashes client on 515.<=1645 (2950615)"
        self.assertTrue(report.is_reviewed_client_skip(cid, "515.1637", reason))
        self.assertTrue(report.is_reviewed_client_skip(cid, "515.1645", reason))
        self.assertFalse(report.is_reviewed_client_skip(cid, "515.1637", ""))
        self.assertFalse(report.is_reviewed_client_skip(cid, "515.1637", "   "))
        self.assertFalse(report.is_reviewed_client_skip(cid, "515.1646", reason))
        self.assertFalse(report.is_reviewed_client_skip(cid, "516.1693", reason))

        def make_skip_log(ver_str):
            return (
                f"naptime  DM {ver_str}  DD {ver_str}  MS Windows\n"
                f"SKIP {cid}  {reason}\n"
                "0 passed  0 failed  0 errors  0 known  0 unexpected passes  1 skipped  0 unsupported  0 unavailable\n"
                "0 checks  0 mismatches  0 exceptions\n"
                "RESULT NEUTRAL\n"
                "DONE\n"
            )

        def make_pass_log(ver_str):
            return (
                f"naptime  DM {ver_str}  DD {ver_str}  MS Windows\n"
                f"CHECK {cid} input.dme:4 PASS\n"
                f"PASS {cid}\n"
                "1 passed  0 failed  0 errors  0 known  0 unexpected passes  0 skipped  0 unsupported  0 unavailable\n"
                "1 checks  0 mismatches  0 exceptions\n"
                "RESULT PASS\n"
                "DONE\n"
            )

        class FakeInputPopen:
            reply = None

            def __init__(self, cmd, stdout=None, stderr=None, **kwargs):
                self.returncode = FakeInputPopen.reply.returncode
                stdout.write(FakeInputPopen.reply.stdout)
                stdout.flush()
                self._stderr = FakeInputPopen.reply.stderr

            def communicate(self, timeout=None):
                return (None, self._stderr)

        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            setup_fake_client_repo(root)
            (root / "client" / "input.dme").write_text(
                '/proc/nt_client_register()\n'
                f'    test("{cid}", /proc/check_click_missing)\n'
                "/proc/check_click_missing()\n"
                "    CHECK_EQ(1, 1)\n",
                encoding="utf-8",
            )
            cases = report.client_catalog(root)
            input_ids = {cid}

            with patch("ci.matrix.subprocess.Popen", FakeInputPopen):
                FakeInputPopen.reply = subprocess.CompletedProcess([], 3, make_skip_log("515.1637").encode(), b"")
                self.assertTrue(matrix.run_client("515.1637", "input", root, input_ids))

                for bad_ver in ("515.1646", "516.1693"):
                    FakeInputPopen.reply = subprocess.CompletedProcess([], 3, make_skip_log(bad_ver).encode(), b"")
                    with redirect_stdout(io.StringIO()):
                        self.assertFalse(matrix.run_client(bad_ver, "input", root, input_ids))

            log_dir = root / "results" / "client" / "wine"
            log_dir.mkdir(parents=True, exist_ok=True)
            log_1637 = log_dir / "515.1637-input.log"
            log_1646 = log_dir / "515.1646-input.log"
            log_1693 = log_dir / "516.1693-input.log"
            log_1637.write_text(make_skip_log("515.1637"), encoding="utf-8")
            log_1693.write_text(make_pass_log("516.1693"), encoding="utf-8")

            with (
                patch("ci.report.ROOT", root),
                patch("ci.report.client_catalog", return_value=cases),
            ):
                out_ok = io.StringIO()
                with redirect_stdout(out_ok):
                    self.assertEqual(audit.audit([log_1637, log_1693], [], False, client=True, client_suite="input"), 0)

                for bad_ver, bad_path in (("515.1646", log_1646), ("516.1693", log_1693)):
                    bad_path.write_text(make_skip_log(bad_ver), encoding="utf-8")
                    out_bad = io.StringIO()
                    with redirect_stdout(out_bad):
                        code = audit.audit([log_1637, bad_path], [], False, client=True, client_suite="input")
                    self.assertEqual(code, 1, out_bad.getvalue())
                    self.assertIn(f"Disallowed skip  {cid}", out_bad.getvalue())

                prev_cwd = Path.cwd()
                try:
                    os.chdir(root)
                    # 515.1637 safety skip alone stays neutral (3)
                    with (
                        patch("ci.report.lookup", return_value={}),
                        patch("ci.matrix.builds", return_value=iter(["515.1637"])),
                        redirect_stdout(io.StringIO()) as comb_neutral_out,
                    ):
                        self.assertEqual(matrix.combine(full=False, client=True, client_suite="input"), 3, comb_neutral_out.getvalue())

                    # 515.1646 and 516.1693 skips both fail (1)
                    for bad_ver in ("515.1646", "516.1693"):
                        (log_dir / f"{bad_ver}-input.log").write_text(make_skip_log(bad_ver), encoding="utf-8")
                        with (
                            patch("ci.report.lookup", return_value={}),
                            patch("ci.matrix.builds", return_value=iter(["515.1637", bad_ver])),
                            redirect_stdout(io.StringIO()) as comb_bad_out,
                        ):
                            self.assertEqual(matrix.combine(full=False, client=True, client_suite="input"), 1, comb_bad_out.getvalue())
                            self.assertIn(f"disallowed skip {cid}", comb_bad_out.getvalue())
                finally:
                    os.chdir(prev_cwd)

    def test_audit_failure_rules_survives_col1_comments(self):
        dm_src = (
            '/proc/known_failures(id)\n'
            '\tif(id == "client/rendering/first")\n'
            '\t\treturn list("err 1")\n'
            '// Wave 2 comment at column 1 must NOT terminate rule scanning\n'
            '\tif(id == "client/rendering/second")\n'
            '\t\treturn list("err 2")\n'
            '/* Multiline block comment at column 1 must NOT terminate rule scanning or leak disabled rules:\n'
            '\tif(id == "client/rendering/disabled_in_block")\n'
            '\t\treturn list("disabled")\n'
            '/proc/commented_out_proc()\n'
            '*/\n'
            '// if(id == "client/rendering/commented_out")\n'
            '\tif(id == "client/rendering/third")\n'
            '\t\treturn list("err 3")\n'
            '\treturn null\n'
            '\n'
            '/proc/other_proc()\n'
            '\tif(id == "client/rendering/outside_proc")\n'
            '\t\treturn list("ignored")\n'
        )
        rules = audit.failure_rules(dm_src)
        self.assertEqual(
            dict(rules),
            {
                "client/rendering/first": 1,
                "client/rendering/second": 1,
                "client/rendering/third": 1,
            },
        )
        self.assertNotIn("client/rendering/disabled_in_block", rules)
        self.assertNotIn("client/rendering/commented_out", rules)
        self.assertNotIn("client/rendering/outside_proc", rules)

    def test_rendering_malformed_css_516_1676_safety_skip_policy(self):
        cid = "client/rendering/maptext/malformed_css"
        reason = "516.1676 malformed CSS hotfix guard"
        wrong_reason = "missing fixture"
        self.assertTrue(report.is_reviewed_client_skip(cid, "516.1676", reason))
        self.assertFalse(report.is_reviewed_client_skip(cid, "516.1676", wrong_reason))
        self.assertFalse(report.is_reviewed_client_skip(cid, "516.1676", ""))
        self.assertFalse(report.is_reviewed_client_skip(cid, "516.1676", "   "))
        self.assertFalse(report.is_reviewed_client_skip(cid, "516.1675", reason))
        self.assertFalse(report.is_reviewed_client_skip(cid, "516.1677", reason))
        self.assertFalse(report.is_reviewed_client_skip(cid, "515.1637", reason))

        def make_skip_log(ver_str, skip_reason=reason):
            return (
                f"naptime  DM {ver_str}  DD {ver_str}  MS Windows\n"
                f"SKIP {cid}  {skip_reason}\n"
                "0 passed  0 failed  0 errors  0 known  0 unexpected passes  1 skipped  0 unsupported  0 unavailable\n"
                "0 checks  0 mismatches  0 exceptions\n"
                "RESULT NEUTRAL\n"
                "DONE\n"
            )

        def make_pass_log(ver_str):
            return (
                f"naptime  DM {ver_str}  DD {ver_str}  MS Windows\n"
                f"CHECK {cid} rendering.dme:4 PASS\n"
                f"PASS {cid}\n"
                "1 passed  0 failed  0 errors  0 known  0 unexpected passes  0 skipped  0 unsupported  0 unavailable\n"
                "1 checks  0 mismatches  0 exceptions\n"
                "RESULT PASS\n"
                "DONE\n"
            )

        class FakeRenderPopen:
            reply = None

            def __init__(self, cmd, stdout=None, stderr=None, **kwargs):
                self.returncode = FakeRenderPopen.reply.returncode
                stdout.write(FakeRenderPopen.reply.stdout)
                stdout.flush()
                self._stderr = FakeRenderPopen.reply.stderr

            def communicate(self, timeout=None):
                return (None, self._stderr)

        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            setup_fake_client_repo(root)
            (root / "client" / "rendering.dme").write_text(
                '/proc/nt_client_register()\n'
                f'    test("{cid}", /proc/check_css)\n'
                "/proc/check_css()\n"
                "    CHECK_EQ(1, 1)\n",
                encoding="utf-8",
            )
            cases = report.client_catalog(root)
            with patch("ci.matrix.subprocess.Popen", FakeRenderPopen):
                FakeRenderPopen.reply = subprocess.CompletedProcess([], 3, make_skip_log("516.1676").encode(), b"")
                self.assertTrue(matrix.run_client("516.1676", "rendering", root, {cid}))
                FakeRenderPopen.reply = subprocess.CompletedProcess(
                    [], 3, make_skip_log("516.1676", wrong_reason).encode(), b""
                )
                with redirect_stdout(io.StringIO()):
                    self.assertFalse(matrix.run_client("516.1676", "rendering", root, {cid}))
                for bad_ver in ("516.1675", "516.1677"):
                    FakeRenderPopen.reply = subprocess.CompletedProcess([], 3, make_skip_log(bad_ver).encode(), b"")
                    with redirect_stdout(io.StringIO()):
                        self.assertFalse(matrix.run_client(bad_ver, "rendering", root, {cid}))

            log_dir = root / "results" / "client" / "wine"
            log_dir.mkdir(parents=True, exist_ok=True)
            log_1676 = log_dir / "516.1676-rendering.log"
            log_1677 = log_dir / "516.1677-rendering.log"
            log_1676.write_text(make_skip_log("516.1676"), encoding="utf-8")
            log_1677.write_text(make_pass_log("516.1677"), encoding="utf-8")
            with (
                patch("ci.report.ROOT", root),
                patch("ci.report.client_catalog", return_value=cases),
            ):
                with redirect_stdout(io.StringIO()):
                    self.assertEqual(audit.audit([log_1676, log_1677], [], False, client=True, client_suite="rendering"), 0)

                # Unrelated non-empty reason on 516.1676 MUST fail audit
                bad_reason_log = log_dir / "516.1676-bad-reason.log"
                bad_reason_log.write_text(make_skip_log("516.1676", wrong_reason), encoding="utf-8")
                out_wrong = io.StringIO()
                with redirect_stdout(out_wrong):
                    self.assertEqual(
                        audit.audit([bad_reason_log, log_1677], [], False, client=True, client_suite="rendering"), 1
                    )
                self.assertIn(f"Disallowed skip  {cid}", out_wrong.getvalue())

                for bad_ver in ("516.1675", "516.1677"):
                    bad_log = log_dir / f"{bad_ver}-rendering.log"
                    bad_log.write_text(make_skip_log(bad_ver), encoding="utf-8")
                    out_bad = io.StringIO()
                    with redirect_stdout(out_bad):
                        self.assertEqual(audit.audit([log_1676, bad_log], [], False, client=True, client_suite="rendering"), 1)
                    self.assertIn(f"Disallowed skip  {cid}", out_bad.getvalue())

                prev_cwd = Path.cwd()
                try:
                    os.chdir(root)
                    with (
                        patch("ci.report.lookup", return_value={}),
                        patch("ci.matrix.builds", return_value=iter(["516.1676"])),
                        redirect_stdout(io.StringIO()),
                    ):
                        self.assertEqual(matrix.combine(full=False, client=True, client_suite="rendering"), 3)

                    # Unrelated non-empty reason on 516.1676 MUST fail matrix.combine
                    log_1676.write_text(make_skip_log("516.1676", wrong_reason), encoding="utf-8")
                    with (
                        patch("ci.report.lookup", return_value={}),
                        patch("ci.matrix.builds", return_value=iter(["516.1676"])),
                        redirect_stdout(io.StringIO()) as comb_wrong_out,
                    ):
                        self.assertEqual(matrix.combine(full=False, client=True, client_suite="rendering"), 1)
                        self.assertIn(f"disallowed skip {cid}", comb_wrong_out.getvalue())
                    log_1676.write_text(make_skip_log("516.1676"), encoding="utf-8")

                    for bad_ver in ("516.1675", "516.1677"):
                        (log_dir / f"{bad_ver}-rendering.log").write_text(make_skip_log(bad_ver), encoding="utf-8")
                        with (
                            patch("ci.report.lookup", return_value={}),
                            patch("ci.matrix.builds", return_value=iter(["516.1676", bad_ver])),
                            redirect_stdout(io.StringIO()) as comb_bad_out,
                        ):
                            self.assertEqual(matrix.combine(full=False, client=True, client_suite="rendering"), 1)
                            self.assertIn(f"disallowed skip {cid}", comb_bad_out.getvalue())
                finally:
                    os.chdir(prev_cwd)

    def test_pr16_isolated_client_manifest_cli_audit_and_two_role_accounting(self):
        self.assertEqual(audit.REQUIRED_CLIENT_SUITES, matrix.REQUIRED_CLIENT_SUITES)
        for required_suite in ("rendering_wave23", "rendering_wave45", "session_wave2", "sound_wave2"):
            self.assertIn(required_suite, matrix.REQUIRED_CLIENT_SUITES)

        # Default isolated build selection includes 515.1637 and latest pinned Windows build,
        # sharded across 2 default parts (one endpoint each) with scoped 2984321 pair on part 0.
        iso_default = list(matrix.builds("wine", False, client=True, client_isolated=True))
        self.assertEqual(iso_default[0], "515.1637")
        self.assertEqual(len(iso_default), 2)
        self.assertEqual(matrix.CLIENT_ISOLATED_DEFAULT_PARTS, 2)
        self.assertEqual(matrix.CLIENT_ISOLATED_SCOPED_UNIT, "client_key_disconnect_proc")
        self.assertEqual(matrix.CLIENT_ISOLATED_SCOPED_BUILDS, ("516.1673", "516.1674"))
        part0 = matrix.shard_builds(
            "wine", False, part=0, parts=matrix.CLIENT_ISOLATED_DEFAULT_PARTS, client=True, client_isolated=True
        )
        part1 = matrix.shard_builds(
            "wine", False, part=1, parts=matrix.CLIENT_ISOLATED_DEFAULT_PARTS, client=True, client_isolated=True
        )
        self.assertEqual(part0, ["515.1637"])
        self.assertEqual(part1, [iso_default[1]])
        self.assertEqual(part0 + part1, iso_default)
        with self.assertRaises(ValueError):
            matrix.shard_builds("wine", False, part=2, parts=2, client=True, client_isolated=True)
        scoped = list(
            matrix.builds(
                "wine",
                False,
                client=True,
                client_isolated=True,
                build_list=list(matrix.CLIENT_ISOLATED_SCOPED_BUILDS),
            )
        )
        self.assertEqual(scoped, ["516.1673", "516.1674"])

        # Workflow contains intact regular jobs plus 2-shard default isolated jobs with distinct cache keys,
        # part-0-only scoped 2984321 run, separate output roots, and pinned SHAs
        wf_text = (report.ROOT / ".github" / "workflows" / "client.yml").read_text(encoding="utf-8")
        for needle in (
            "test-isolated:",
            "report-isolated:",
            "part: ${{ fromJSON(inputs.full && '[0,1,2,3]' || '[0,1]') }}",
            "PARTS: ${{ inputs.full && 4 || 2 }}",
            "CACHE_RANGE: ${{ inputs.full && format('isolated-full-{0}', matrix.part) || format('isolated-key-{0}', matrix.part) }}",
            "name: client-isolated-logs-${{ matrix.part }}",
            "pattern: client-isolated-logs-*",
            '"$PART" == 0',
            "results/client-isolated/wine",
            "results/client-isolated/scoped-2984321/wine",
            "ISOLATED_SCOPED_BUILDS: '516.1673,516.1674'",
            "ISOLATED_SCOPED_UNIT: 'client_key_disconnect_proc'",
            "--client-isolated",
            "naptime-client-isolated",
        ):
            self.assertIn(needle, wf_text)
        self.assertNotIn("|| '[0]')", wf_text)
        self.assertNotIn("|| 'isolated-key'", wf_text)

        # Validate isolated manifest schema, strict separation, CLI selection/listing, bare-site audit, and two-role checks
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            setup_fake_client_repo(root)
            shutil.copytree(report.ROOT / "ci", root / "ci", ignore=shutil.ignore_patterns("__pycache__"))
            (root / "client" / "wine_client.py").write_text("# stub\n", encoding="utf-8")
            (root / "report" / "reports.tsv").write_text(
                "2924046\twinget as json function has an odd return for strings\n"
                "2984321\tkey disconnect proc\n"
                "64361\ttwo windows sound channels\n",
                encoding="utf-8",
            )
            iso_dir = root / "client" / "isolated"
            iso_dir.mkdir(parents=True)
            (iso_dir / "client_key_disconnect_proc.dme").write_text(
                '/proc/nt_iso_emit()\n'
                '    test("client/session/key/disconnect_proc", /proc/test_iso_2984321, 2984321)\n'
                "/proc/test_iso_2984321()\n"
                "    CHECK_EQ(1, 1)\n"
                "/proc/known_failures(id)\n"
                "// Comment at column 1\n"
                '    if(id == "client/session/key/disconnect_proc" && world.byond_build == 1673)\n'
                '        return list("after_key expected 0 got 1")\n'
                "    return null\n",
                encoding="utf-8",
            )
            (iso_dir / "sound_two_windows.dme").write_text(
                '/proc/nt_w3_emit()\n'
                '    test("client/sound/channel/two_windows", /proc/test_w3_64361, 64361)\n'
                "/proc/test_w3_64361()\n"
                "    CHECK_EQ(1, 1)\n"
                "    CHECK_EQ(2, 2)\n"
                "    CHECK_EQ(3, 3)\n"
                "    CHECK_EQ(4, 4)\n"
                "    CHECK_EQ(5, 5)\n"
                "    CHECK_EQ(6, 6)\n"
                "    CHECK_EQ(7, 7)\n",
                encoding="utf-8",
            )
            manifest_data = {
                "schema_version": 1,
                "units": [
                    {
                        "stem": "client_key_disconnect_proc",
                        "dme": "client/isolated/client_key_disconnect_proc.dme",
                        "family": "session",
                        "mode": "standard",
                        "sound_null": False,
                        "intentional_disconnect": True,
                    },
                    {
                        "stem": "sound_two_windows",
                        "dme": "client/isolated/sound_two_windows.dme",
                        "family": "sound",
                        "mode": "two_windows",
                        "roles": ["A", "B"],
                        "expected_checks_per_role": 7,
                        "sound_null": True,
                    },
                ],
            }
            manifest_path = iso_dir / "manifest.json"
            manifest_path.write_text(json.dumps(manifest_data, indent=2) + "\n", encoding="utf-8")

            # Plain client_catalog() stays completely isolated from client/isolated/
            plain_cases = report.client_catalog(root)
            iso_cases = report.client_isolated_catalog(root)
            self.assertNotIn("client/session/key/disconnect_proc", plain_cases)
            self.assertNotIn("client/sound/channel/two_windows", plain_cases)
            self.assertEqual(
                set(iso_cases),
                {"client/session/key/disconnect_proc", "client/sound/channel/two_windows"},
            )
            self.assertEqual(
                audit.all_failure_rules(root, client=True, client_isolated=True),
                {"client/session/key/disconnect_proc": 1},
            )

            # Bare CHECK site resolution through owning unit to client/isolated/<file>:line
            log_iso = root / "516.1693-client_key_disconnect_proc.log"
            log_iso.write_text(
                "naptime  DM 516.1693  DD 516.1693  MS Windows\n"
                "CHECK client/session/key/disconnect_proc client_key_disconnect_proc.dme:4 PASS\n"
                "PASS client/session/key/disconnect_proc\n"
                "1 passed  0 failed  0 errors  0 known  0 unexpected passes  0 skipped  0 unsupported  0 unavailable\n"
                "1 checks  0 mismatches  0 exceptions\n"
                "RESULT PASS\n"
                "DONE\n",
                encoding="utf-8",
            )
            with (
                patch("ci.report.ROOT", root),
                patch("ci.report.client_isolated_catalog", return_value=iso_cases),
            ):
                out_iso = io.StringIO()
                with redirect_stdout(out_iso):
                    rc_iso = audit.audit(
                        [log_iso],
                        [],
                        False,
                        client=True,
                        client_suite="client_key_disconnect_proc",
                        client_isolated=True,
                    )
                self.assertEqual(rc_iso, 0, out_iso.getvalue())
                self.assertIn("1/1 cases  1/1 static assertion sites", out_iso.getvalue())

                # Duplicate header inside a reboot/isolated log must fail audit
                dup_log = root / "dup-header.log"
                dup_log.write_text(
                    "naptime  DM 516.1693  DD 516.1693  MS Windows\n"
                    + log_iso.read_text(encoding="utf-8"),
                    encoding="utf-8",
                )
                out_dup = io.StringIO()
                with redirect_stdout(out_dup):
                    rc_dup = audit.audit(
                        [dup_log],
                        [],
                        False,
                        client=True,
                        client_suite="client_key_disconnect_proc",
                        client_isolated=True,
                    )
                self.assertEqual(rc_dup, 1, out_dup.getvalue())
                self.assertIn("Duplicate header", out_dup.getvalue())

            # Two-role archived validation in real run_client() and combine() paths:
            # trims login preamble read-only while preserving originals, requires exact owned sites
            # per role, rejects missing files, duplicated sites (7x same site), excess rows, and verdict mismatch.
            cid2 = "client/sound/channel/two_windows"
            owned_sites_2 = {f"client/isolated/sound_two_windows.dme:{ln}" for ln in range(4, 11)}
            login_preamble = (
                "Mon Dec 22 02:00:00 2026\n"
                "World opened on network port 45123.\n"
                "Welcome BYOND! (5.0 Public Version 516.1693)\n"
                "Guest logged in\n"
            )
            role_body_pass = (
                "naptime  DM 516.1693  DD 516.1693  MS Windows\n"
                + "".join(f"CHECK {cid2} sound_two_windows.dme:{ln} PASS\n" for ln in range(4, 11))
                + f"PASS {cid2}\n"
                + "1 passed  0 failed  0 errors  0 known  0 unexpected passes  0 skipped  0 unsupported  0 unavailable\n"
                + "7 checks  0 mismatches  0 exceptions\n"
                + "RESULT PASS\n"
                + "DONE\n"
            )
            combined_body_pass = (
                "naptime  DM 516.1693  DD 516.1693  MS Windows\n"
                + "".join(f"CHECK {cid2} sound_two_windows.dme:{ln} PASS\n" for ln in range(4, 11)) * 2
                + f"PASS {cid2}\n"
                + "1 passed  0 failed  0 errors  0 known  0 unexpected passes  0 skipped  0 unsupported  0 unavailable\n"
                + "14 checks  0 mismatches  0 exceptions\n"
                + "RESULT PASS\n"
                + "DONE\n"
            )
            raw_with_preamble = login_preamble + role_body_pass
            res_two = matrix.validate_two_role_logs(
                {"A": raw_with_preamble, "B": raw_with_preamble},
                cid2,
                "516.1693",
                expected_sites=owned_sites_2,
                combined_rows={cid2: ("p", "")},
            )
            self.assertEqual(res_two["A"]["checks"], 7)
            self.assertEqual(res_two["B"]["checks"], 7)
            with self.assertRaisesRegex(ValueError, "Missing role A"):
                matrix.validate_two_role_logs({"B": raw_with_preamble}, cid2, "516.1693", expected_sites=owned_sites_2)
            role_short = raw_with_preamble.replace(f"CHECK {cid2} sound_two_windows.dme:10 PASS\n", "").replace("7 checks", "6 checks")
            with self.assertRaisesRegex(ValueError, "missing owned CHECK sites"):
                matrix.validate_two_role_logs(
                    {"A": raw_with_preamble, "B": role_short}, cid2, "516.1693", expected_sites=owned_sites_2
                )
            # Seven copies of the same site (line 4) must be rejected even though total count is 7
            role_dup7 = (
                login_preamble
                + "naptime  DM 516.1693  DD 516.1693  MS Windows\n"
                + "".join(f"CHECK {cid2} sound_two_windows.dme:4 PASS\n" for _ in range(7))
                + f"PASS {cid2}\n"
                + "1 passed  0 failed  0 errors  0 known  0 unexpected passes  0 skipped  0 unsupported  0 unavailable\n"
                + "7 checks  0 mismatches  0 exceptions\n"
                + "RESULT PASS\n"
                + "DONE\n"
            )
            with self.assertRaisesRegex(ValueError, "duplicate CHECK site"):
                matrix.validate_two_role_logs(
                    {"A": raw_with_preamble, "B": role_dup7}, cid2, "516.1693", expected_sites=owned_sites_2
                )
            # Excess CHECK row must be rejected
            role_excess = raw_with_preamble.replace(
                f"PASS {cid2}\n",
                f"CHECK {cid2} sound_two_windows.dme:99 PASS\nPASS {cid2}\n",
            ).replace("7 checks", "8 checks")
            with self.assertRaisesRegex(ValueError, "unexpected CHECK site"):
                matrix.validate_two_role_logs(
                    {"A": raw_with_preamble, "B": role_excess}, cid2, "516.1693", expected_sites=owned_sites_2
                )
            # Combined verdict disagreement must be rejected
            with self.assertRaisesRegex(ValueError, "Combined verdict"):
                matrix.validate_two_role_logs(
                    {"A": raw_with_preamble, "B": raw_with_preamble},
                    cid2,
                    "516.1693",
                    expected_sites=owned_sites_2,
                    combined_rows={cid2: ("b", "")},
                )

            # Real matrix.run_client() and matrix.combine() archived two-role validation
            iso_out_dir = root / "results" / "client-isolated" / "wine"
            iso_out_dir.mkdir(parents=True, exist_ok=True)
            iso_raw_dir = root / "results" / "client-isolated" / "raw-roles" / "516.1693"
            iso_raw_dir.mkdir(parents=True, exist_ok=True)
            raw_a = iso_raw_dir / "sound_two_windows-role-A.raw.txt"
            raw_b = iso_raw_dir / "sound_two_windows-role-B.raw.txt"
            raw_a.write_text(raw_with_preamble, encoding="utf-8")
            raw_b.write_text(raw_with_preamble, encoding="utf-8")

            class FakeIsoTwoRolePopen:
                reply = None

                def __init__(self, cmd, stdout=None, stderr=None, **kwargs):
                    self.returncode = FakeIsoTwoRolePopen.reply.returncode
                    stdout.write(FakeIsoTwoRolePopen.reply.stdout)
                    stdout.flush()
                    self._stderr = FakeIsoTwoRolePopen.reply.stderr

                def communicate(self, timeout=None):
                    return (None, self._stderr)

            shutil.copy2(report.ASSETS / "template.html", root / "report" / "template.html")
            with (
                patch("ci.report.ROOT", root),
                patch("ci.report.ASSETS", root / "report"),
                patch("ci.matrix.ROOT", root),
            ):
                with patch("ci.matrix.subprocess.Popen", FakeIsoTwoRolePopen):
                    FakeIsoTwoRolePopen.reply = subprocess.CompletedProcess([], 0, combined_body_pass.encode(), b"")
                    self.assertTrue(
                        matrix.run_client("516.1693", "sound_two_windows", iso_out_dir, {cid2}, client_isolated=True)
                    )
                    # Original archived .raw.txt files must stay completely untouched (login preamble preserved)
                    self.assertEqual(raw_a.read_text(encoding="utf-8"), raw_with_preamble)
                    self.assertEqual(raw_b.read_text(encoding="utf-8"), raw_with_preamble)

                    # Truncated single-role (7-check) combined log must fail run_client() even when both raw roles pass!
                    FakeIsoTwoRolePopen.reply = subprocess.CompletedProcess([], 0, role_body_pass.encode(), b"")
                    with redirect_stdout(io.StringIO()):
                        self.assertFalse(
                            matrix.run_client("516.1693", "sound_two_windows", iso_out_dir, {cid2}, client_isolated=True)
                        )
                    FakeIsoTwoRolePopen.reply = subprocess.CompletedProcess([], 0, combined_body_pass.encode(), b"")

                    # Missing Role B raw file must fail run_client()
                    raw_b.unlink()
                    with redirect_stdout(io.StringIO()):
                        self.assertFalse(
                            matrix.run_client("516.1693", "sound_two_windows", iso_out_dir, {cid2}, client_isolated=True)
                        )
                    # Duplicated site 7x in Role B must fail run_client()
                    raw_b.write_text(role_dup7, encoding="utf-8")
                    with redirect_stdout(io.StringIO()):
                        self.assertFalse(
                            matrix.run_client("516.1693", "sound_two_windows", iso_out_dir, {cid2}, client_isolated=True)
                        )

                # Now verify matrix.combine() and audit.audit() enforce archived two-role reconciliation too
                prev_cwd = Path.cwd()
                try:
                    os.chdir(root)
                    comb_path = iso_out_dir / "516.1693-sound_two_windows.log"
                    comb_path.write_text(combined_body_pass, encoding="utf-8")
                    raw_b.write_text(raw_with_preamble, encoding="utf-8")
                    with (
                        patch("ci.matrix.builds", return_value=iter(["516.1693"])),
                        redirect_stdout(io.StringIO()),
                    ):
                        self.assertEqual(
                            matrix.combine(
                                full=False,
                                client=True,
                                client_suite="sound_two_windows",
                                client_isolated=True,
                                output_dir=iso_out_dir,
                            ),
                            0,
                        )
                    with redirect_stdout(io.StringIO()):
                        self.assertEqual(
                            audit.audit(
                                [comb_path], [], False, client=True, client_suite="sound_two_windows", client_isolated=True
                            ),
                            0,
                        )
                    # Original raw file stays unmodified after combine()
                    self.assertEqual(raw_a.read_text(encoding="utf-8"), raw_with_preamble)

                    # Truncated 7-check single-role combined log with both valid raw roles intact MUST fail combine() AND audit()!
                    comb_path.write_text(role_body_pass, encoding="utf-8")
                    with (
                        patch("ci.matrix.builds", return_value=iter(["516.1693"])),
                        redirect_stdout(io.StringIO()) as comb_trunc_out,
                    ):
                        self.assertEqual(
                            matrix.combine(
                                full=False,
                                client=True,
                                client_suite="sound_two_windows",
                                client_isolated=True,
                                output_dir=iso_out_dir,
                            ),
                            1,
                        )
                        self.assertIn("Combined CHECK rows", comb_trunc_out.getvalue())
                    out_trunc_audit = io.StringIO()
                    with redirect_stdout(out_trunc_audit):
                        self.assertEqual(
                            audit.audit(
                                [comb_path], [], False, client=True, client_suite="sound_two_windows", client_isolated=True
                            ),
                            1,
                        )
                    self.assertIn("Two-window check count mismatch", out_trunc_audit.getvalue())
                    self.assertIn("disagree with raw roles", out_trunc_audit.getvalue())
                    comb_path.write_text(combined_body_pass, encoding="utf-8")

                    # Duplicated site 7x in Role B -> combine() returns 1
                    raw_b.write_text(role_dup7, encoding="utf-8")
                    with (
                        patch("ci.matrix.builds", return_value=iter(["516.1693"])),
                        redirect_stdout(io.StringIO()) as comb_dup_out,
                    ):
                        self.assertEqual(
                            matrix.combine(
                                full=False,
                                client=True,
                                client_suite="sound_two_windows",
                                client_isolated=True,
                                output_dir=iso_out_dir,
                            ),
                            1,
                        )
                        self.assertIn("duplicate CHECK site", comb_dup_out.getvalue())

                    # Missing Role B file -> combine() returns 2 (incomplete)
                    raw_b.unlink()
                    with (
                        patch("ci.matrix.builds", return_value=iter(["516.1693"])),
                        redirect_stdout(io.StringIO()) as comb_miss_out,
                    ):
                        self.assertEqual(
                            matrix.combine(
                                full=False,
                                client=True,
                                client_suite="sound_two_windows",
                                client_isolated=True,
                                output_dir=iso_out_dir,
                            ),
                            2,
                        )
                        self.assertIn("Missing archived raw role transcript", comb_miss_out.getvalue())
                    raw_b.write_text(raw_with_preamble, encoding="utf-8")
                finally:
                    os.chdir(prev_cwd)

            # run.sh --client --client-isolated listing (without Dream Seeker) and CLI rejections
            run_copy = root / "run.sh"
            run_copy.write_text((report.ROOT / "run.sh").read_text(encoding="utf-8"), encoding="utf-8")
            run_copy.chmod(0o755)
            # Remove wine_client.py to prove --list never needs Dream Seeker or wine_client.py
            (root / "client" / "wine_client.py").unlink()
            res_list = subprocess.run(
                ["bash", str(run_copy), "--client", "--client-isolated", "--list"],
                cwd=root,
                capture_output=True,
                text=True,
                timeout=10,
            )
            self.assertEqual(res_list.returncode, 0, res_list.stdout + res_list.stderr)
            self.assertIn("client/session/key/disconnect_proc  https://www.byond.com/forum/post/2984321", res_list.stdout)
            self.assertIn("client/sound/channel/two_windows  https://www.byond.com/forum/post/64361", res_list.stdout)
            self.assertIn("2 cases", res_list.stdout)

            res_exact = subprocess.run(
                [
                    "bash",
                    str(run_copy),
                    "--client",
                    "--client-isolated",
                    "--filter",
                    "client/session/key/disconnect_proc",
                    "--exact",
                    "--list",
                ],
                cwd=root,
                capture_output=True,
                text=True,
                timeout=10,
            )
            self.assertEqual(res_exact.returncode, 0, res_exact.stdout + res_exact.stderr)
            self.assertIn("1 cases", res_exact.stdout)
            self.assertNotIn("two_windows", res_exact.stdout)

            for bad_argv, expected_msg in (
                (["--client-isolated"], "--client-isolated requires --client"),
                (["--client", "--client-isolated", "--interactive"], "Cannot combine --client-isolated with --interactive"),
                (["--client", "--client-isolated", "--seed", "1"], "Only the main suite supports --seed"),
                (["--client", "--client-isolated", "--suite", "diagnostics"], "Cannot combine --suite with --client"),
                (["--client", "--client-isolated", "--filter", "client/session/absent", "--list"], "ERROR selection  no cases"),
                (["--client", "--client-isolated", "--client-suite", "unknown_unit", "--list"], "Unknown isolated client suite"),
                (["--client", "--client-suite", "client_key_disconnect_proc"], "Unknown client suite"),
            ):
                with self.subTest(bad_argv=bad_argv):
                    r = subprocess.run(
                        ["bash", str(run_copy), *bad_argv],
                        cwd=root,
                        capture_output=True,
                        text=True,
                        timeout=10,
                    )
                    self.assertEqual(r.returncode, 2, r.stdout + r.stderr)
                    self.assertIn(expected_msg, r.stderr)

            # Unlisted draft .dme in client/isolated/ must be rejected by manifest validation
            (iso_dir / "client_occupied_logout.dme").write_text("// draft\n", encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "Unlisted isolated client DMEs"):
                report.load_client_isolated_manifest(root)
            (iso_dir / "client_occupied_logout.dme").unlink()

            # Unit with 2 registrations must be rejected (exactly 1 case per isolated unit)
            (iso_dir / "client_key_disconnect_proc.dme").write_text(
                '/proc/nt_iso_emit()\n'
                '    test("client/session/key/a", /proc/test_a)\n'
                '    test("client/session/key/b", /proc/test_b)\n'
                "/proc/test_a()\n    CHECK_EQ(1, 1)\n"
                "/proc/test_b()\n    CHECK_EQ(2, 2)\n",
                encoding="utf-8",
            )
            with self.assertRaisesRegex(ValueError, "must register exactly 1 case"):
                report.client_isolated_catalog(root)

            # Paired invalid-manifest checks (parity with harness-pr1516):
            # 1) Path traversal and nested subdirectories under client/isolated/ rejected
            orig_manifest_text = manifest_path.read_text(encoding="utf-8")
            bad_manifest = json.loads(orig_manifest_text)
            bad_manifest["units"][0]["dme"] = "client/skin.dme"
            manifest_path.write_text(json.dumps(bad_manifest), encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "must stay directly under client/isolated"):
                report.load_client_isolated_manifest(root)

            sub_dir = iso_dir / "nested"
            sub_dir.mkdir()
            (sub_dir / "client_key_disconnect_proc.dme").write_text("// nested\n", encoding="utf-8")
            bad_nested = json.loads(orig_manifest_text)
            bad_nested["units"][0]["dme"] = "client/isolated/nested/client_key_disconnect_proc.dme"
            manifest_path.write_text(json.dumps(bad_nested), encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "must stay directly under client/isolated"):
                report.load_client_isolated_manifest(root)

            # 2) Uppercase draft prefixes rejected case-insensitively
            for draft_stem in ("Client_Occupied_Logout", "CLIENT_VERBS_MAPLESS"):
                bad_draft = json.loads(orig_manifest_text)
                bad_draft["units"][0]["stem"] = draft_stem
                bad_draft["units"][0]["dme"] = f"client/isolated/{draft_stem}.dme"
                manifest_path.write_text(json.dumps(bad_draft), encoding="utf-8")
                with self.assertRaisesRegex(ValueError, "Refusing draft isolated unit"):
                    report.load_client_isolated_manifest(root)

            # 3) Strict Python bool enforcement (never coerce string "false" to True)
            for bool_field in ("intentional_disconnect", "sound_null"):
                bad_bool = json.loads(orig_manifest_text)
                bad_bool["units"][0][bool_field] = "false"
                manifest_path.write_text(json.dumps(bad_bool), encoding="utf-8")
                with self.assertRaisesRegex(ValueError, f"Invalid {bool_field} flag"):
                    report.load_client_isolated_manifest(root)

            # 4) Invalid prompt marker filenames, quit_marker, boolean expected_checks_per_role, and explicit sound_null: null rejected
            for bad_fname, err_pat in (
                ("../escape.txt", "Invalid prompt_actions.file"),
                ("bad name.txt", "Invalid prompt_actions.file"),
                ("wrong.bin", "Expected .txt filename"),
            ):
                bad_marker = json.loads(orig_manifest_text)
                bad_marker["units"][0]["mode"] = "prompt"
                bad_marker["units"][0]["prompt_actions"] = [
                    {"file": bad_fname, "action": "key", "key": "Return", "title": "BadPrompt"}
                ]
                manifest_path.write_text(json.dumps(bad_marker), encoding="utf-8")
                with self.assertRaisesRegex(ValueError, err_pat):
                    report.load_client_isolated_manifest(root)

            bad_quit = json.loads(orig_manifest_text)
            bad_quit["units"][0]["mode"] = "user_close"
            bad_quit["units"][0]["close_trigger"] = "self_quit"
            bad_quit["units"][0]["quit_marker"] = "../quit.txt"
            manifest_path.write_text(json.dumps(bad_quit), encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "Invalid quit_marker"):
                report.load_client_isolated_manifest(root)

            bad_checks_bool = json.loads(orig_manifest_text)
            bad_checks_bool["units"][1]["expected_checks_per_role"] = True
            manifest_path.write_text(json.dumps(bad_checks_bool), encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "Invalid expected_checks_per_role"):
                report.load_client_isolated_manifest(root)

            bad_sound_null = json.loads(orig_manifest_text)
            bad_sound_null["units"][0]["sound_null"] = None
            manifest_path.write_text(json.dumps(bad_sound_null), encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "Invalid sound_null flag"):
                report.load_client_isolated_manifest(root)

            # Valid self_quit default quit_marker and explicit quit_marker are retained
            good_quit = json.loads(orig_manifest_text)
            good_quit["units"][0]["mode"] = "user_close"
            good_quit["units"][0]["close_trigger"] = "self_quit"
            manifest_path.write_text(json.dumps(good_quit), encoding="utf-8")
            parsed_quit = {u["stem"]: u for u in report.load_client_isolated_manifest(root)}
            self.assertEqual(parsed_quit["client_key_disconnect_proc"]["quit_marker"], "self-quit-armed.txt")
            good_quit["units"][0]["quit_marker"] = "custom-quit.txt"
            manifest_path.write_text(json.dumps(good_quit), encoding="utf-8")
            parsed_quit2 = {u["stem"]: u for u in report.load_client_isolated_manifest(root)}
            self.assertEqual(parsed_quit2["client_key_disconnect_proc"]["quit_marker"], "custom-quit.txt")

            # Simulate 2-shard default isolated CI merge across all 17 units x 2 endpoints (34 logs)
            # plus scoped 2984321 pair (2 logs) = 36 logical logs combined cleanly across both roots.
            shard_root = root / "shard_merge_repo"
            setup_fake_client_repo(shard_root)
            (shard_root / "report" / "reports.tsv").write_text(
                "2924046\twinget as json function has an odd return for strings\n"
                "2984321\tkey disconnect proc\n"
                "64361\ttwo windows sound channels\n",
                encoding="utf-8",
            )
            shard_iso_dir = shard_root / "client" / "isolated"
            shard_iso_dir.mkdir(parents=True)
            shard_units = []
            shard_units.append(
                {
                    "stem": "client_key_disconnect_proc",
                    "dme": "client/isolated/client_key_disconnect_proc.dme",
                    "family": "session",
                    "mode": "standard",
                    "sound_null": False,
                    "intentional_disconnect": True,
                }
            )
            (shard_iso_dir / "client_key_disconnect_proc.dme").write_text(
                '/proc/nt_iso_emit()\n'
                '    test("client/session/key/disconnect_proc", /proc/test_iso_2984321, 2984321)\n'
                "/proc/test_iso_2984321()\n"
                "    CHECK_EQ(1, 1)\n",
                encoding="utf-8",
            )
            shard_units.append(
                {
                    "stem": "sound_two_windows",
                    "dme": "client/isolated/sound_two_windows.dme",
                    "family": "sound",
                    "mode": "two_windows",
                    "roles": ["A", "B"],
                    "expected_checks_per_role": 7,
                    "sound_null": True,
                }
            )
            (shard_iso_dir / "sound_two_windows.dme").write_text(
                '/proc/nt_w3_emit()\n'
                '    test("client/sound/channel/two_windows", /proc/test_w3_64361, 64361)\n'
                "/proc/test_w3_64361()\n"
                "    CHECK_EQ(1, 1)\n"
                "    CHECK_EQ(2, 2)\n"
                "    CHECK_EQ(3, 3)\n"
                "    CHECK_EQ(4, 4)\n"
                "    CHECK_EQ(5, 5)\n"
                "    CHECK_EQ(6, 6)\n"
                "    CHECK_EQ(7, 7)\n",
                encoding="utf-8",
            )
            for idx in range(15):
                stem = f"unit_std_{idx:02d}"
                cid = f"client/session/isolated/unit_{idx:02d}"
                (shard_iso_dir / f"{stem}.dme").write_text(
                    f'/proc/nt_iso_emit()\n    test("{cid}", /proc/test_u_{idx:02d})\n'
                    f"/proc/test_u_{idx:02d}()\n    CHECK_EQ(1, 1)\n",
                    encoding="utf-8",
                )
                shard_units.append(
                    {
                        "stem": stem,
                        "dme": f"client/isolated/{stem}.dme",
                        "family": "session",
                        "mode": "standard",
                        "sound_null": False,
                    }
                )
            (shard_iso_dir / "manifest.json").write_text(
                json.dumps({"schema_version": 1, "units": shard_units}, indent=2) + "\n",
                encoding="utf-8",
            )

            merged_main_dir = shard_root / "results" / "client-isolated" / "wine"
            merged_scoped_dir = shard_root / "results" / "client-isolated" / "scoped-2984321" / "wine"
            merged_main_dir.mkdir(parents=True)
            merged_scoped_dir.mkdir(parents=True)
            shard_cases = report.client_isolated_catalog(shard_root)
            self.assertEqual(len(shard_cases), 17)
            two_checks = [(f"sound_two_windows.dme:{ln}", "PASS") for ln in range(4, 11)]

            # Part 0 produces 515.1637 (17 logs + 2 raw roles) + scoped 516.1673/516.1674 (2 logs);
            # Part 1 produces iso_default[1] (17 logs + 2 raw roles).
            for part_idx, part_builds in ((0, part0), (1, part1)):
                for ver in part_builds:
                    for cid, meta in shard_cases.items():
                        stem = meta["suite"]
                        if stem == "sound_two_windows":
                            (merged_main_dir / f"{ver}-{stem}.log").write_text(
                                make_client_log(ver, [(cid, "PASS", "", ())], checks={cid: two_checks * 2}),
                                encoding="utf-8",
                            )
                            rdir = merged_main_dir.parent / "raw-roles" / ver
                            rdir.mkdir(parents=True, exist_ok=True)
                            raw_log = make_client_log(ver, [(cid, "PASS", "", ())], checks={cid: two_checks})
                            for rname in ("A", "B"):
                                (rdir / f"{stem}-role-{rname}.raw.txt").write_text(raw_log, encoding="utf-8")
                        else:
                            (merged_main_dir / f"{ver}-{stem}.log").write_text(
                                make_client_log(
                                    ver, [(cid, "PASS", "", ())], checks={cid: [(f"{stem}.dme:4", "PASS")]}
                                ),
                                encoding="utf-8",
                            )
                if part_idx == 0:
                    for ver in matrix.CLIENT_ISOLATED_SCOPED_BUILDS:
                        (merged_scoped_dir / f"{ver}-{matrix.CLIENT_ISOLATED_SCOPED_UNIT}.log").write_text(
                            make_client_log(
                                ver,
                                [("client/session/key/disconnect_proc", "PASS", "", ())],
                                checks={"client/session/key/disconnect_proc": [("client_key_disconnect_proc.dme:4", "PASS")]},
                            ),
                            encoding="utf-8",
                        )

            main_logs = sorted(merged_main_dir.glob("*.log"))
            scoped_logs = sorted(merged_scoped_dir.glob("*.log"))
            self.assertEqual(len(main_logs), 34)
            self.assertEqual(len(scoped_logs), 2)
            self.assertEqual(len(main_logs) + len(scoped_logs), 36)

            with patch("ci.report.ROOT", shard_root):
                prev_cwd = os.getcwd()
                os.chdir(shard_root)
                try:
                    with redirect_stdout(io.StringIO()):
                        self.assertEqual(
                            matrix.combine(
                                full=False,
                                client=True,
                                client_isolated=True,
                                output_dir=merged_main_dir,
                                report_stem="client-isolated",
                            ),
                            0,
                        )
                        self.assertEqual(
                            matrix.combine(
                                full=False,
                                client=True,
                                client_suite=matrix.CLIENT_ISOLATED_SCOPED_UNIT,
                                client_isolated=True,
                                build_list=list(matrix.CLIENT_ISOLATED_SCOPED_BUILDS),
                                output_dir=merged_scoped_dir,
                                report_stem="client-isolated-2984321",
                            ),
                            0,
                        )
                    self.assertTrue((shard_root / "naptime-client-isolated.json").is_file())
                    self.assertTrue((shard_root / "naptime-client-isolated-2984321.json").is_file())
                    main_report = json.loads((shard_root / "naptime-client-isolated.json").read_text(encoding="utf-8"))
                    scoped_report = json.loads(
                        (shard_root / "naptime-client-isolated-2984321.json").read_text(encoding="utf-8")
                    )
                    self.assertEqual(len(main_report["cases"]), 17)
                    self.assertEqual(main_report["versions"], iso_default)
                    self.assertEqual(main_report["platforms"]["wine"]["missing"], [])
                    self.assertEqual(len(scoped_report["cases"]), 1)
                    self.assertEqual(scoped_report["versions"], list(matrix.CLIENT_ISOLATED_SCOPED_BUILDS))
                    self.assertEqual(scoped_report["platforms"]["wine"]["missing"], [])
                finally:
                    os.chdir(prev_cwd)

    def test_pr16_wire_contract_with_wine_client(self):
        wc_path = report.ROOT / "client" / "wine_client.py"
        spec = importlib.util.spec_from_file_location("_naptime_test_wine_client_pr16", wc_path)
        self.assertIsNotNone(spec)
        wc = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(wc)

        # 1. Manifest schema parity between ci.report and client/wine_client.py
        manifest_file = report.ROOT / "client" / "isolated" / "manifest.json"
        if manifest_file.is_file() and hasattr(wc, "load_isolated_manifest"):
            raw_manifest = json.loads(manifest_file.read_text(encoding="utf-8"))
            expected_count = len(raw_manifest["units"]) if isinstance(raw_manifest, dict) else len(raw_manifest)
            tool_units = {u["stem"]: u for u in report.load_client_isolated_manifest(report.ROOT)}
            harness_units = wc.load_isolated_manifest(report.ROOT, manifest_path=manifest_file)
            self.assertEqual(set(tool_units), set(harness_units))
            self.assertEqual(len(tool_units), expected_count)
            self.assertGreater(len(tool_units), 0)
            for stem, tu in tool_units.items():
                hu = harness_units[stem]
                for field in (
                    "stem",
                    "dme",
                    "family",
                    "mode",
                    "sound_null",
                    "intentional_disconnect",
                    "url_query",
                    "close_trigger",
                    "window_title",
                    "quit_marker",
                    "prompt_actions",
                    "roles",
                    "expected_checks_per_role",
                ):
                    self.assertEqual(tu[field], hu[field], f"Mismatch on {stem}.{field}")

        # 2. Exact CLI flag contract between run.sh / ci.matrix and wine_client.parse_args
        if hasattr(wc, "parse_args"):
            with tempfile.TemporaryDirectory() as folder:
                root = Path(folder)
                setup_fake_client_repo(root)
                shutil.copytree(report.ROOT / "ci", root / "ci", ignore=shutil.ignore_patterns("__pycache__"))
                (root / "report" / "reports.tsv").write_text(
                    "2924046\twinget as json function has an odd return for strings\n"
                    "64361\ttwo windows sound channels\n",
                    encoding="utf-8",
                )
                iso_dir = root / "client" / "isolated"
                iso_dir.mkdir(parents=True)
                (iso_dir / "sound_two_windows.dme").write_text(
                    '/proc/nt_w3_emit()\n'
                    '    test("client/sound/channel/two_windows", /proc/test_w3_64361, 64361)\n'
                    "/proc/test_w3_64361()\n    CHECK_EQ(1, 1)\n",
                    encoding="utf-8",
                )
                (iso_dir / "manifest.json").write_text(
                    json.dumps(
                        {
                            "schema_version": 1,
                            "units": [
                                {
                                    "stem": "sound_two_windows",
                                    "dme": "client/isolated/sound_two_windows.dme",
                                    "family": "sound",
                                    "mode": "two_windows",
                                    "roles": ["A", "B"],
                                    "expected_checks_per_role": 7,
                                    "sound_null": True,
                                }
                            ],
                        }
                    ),
                    encoding="utf-8",
                )
                captured = root / "captured_argv.json"
                (root / "client" / "wine_client.py").write_text(
                    f"import json, sys\nopen({str(captured)!r}, 'w').write(json.dumps(sys.argv[1:]))\n",
                    encoding="utf-8",
                )
                run_copy = root / "run.sh"
                run_copy.write_text((report.ROOT / "run.sh").read_text(encoding="utf-8"), encoding="utf-8")
                run_copy.chmod(0o755)
                raw_dir = root / "raw-roles"
                raw_dir.mkdir()
                res = subprocess.run(
                    [
                        "bash",
                        str(run_copy),
                        "--client",
                        "--client-isolated",
                        "--client-suite",
                        "sound_two_windows",
                        "--verbose",
                        "--trace",
                    ],
                    cwd=root,
                    env=dict(os.environ, NAPTIME_ISOLATED_RAW_LOG_DIR=str(raw_dir)),
                    capture_output=True,
                    text=True,
                    timeout=10,
                )
                self.assertEqual(res.returncode, 0, res.stdout + res.stderr)
                argv = json.loads(captured.read_text(encoding="utf-8"))
                parsed = wc.parse_args(argv)
                self.assertTrue(parsed.isolated)
                self.assertEqual(parsed.suite, "sound_two_windows")
                self.assertEqual(parsed.isolated_manifest, root / "client" / "isolated" / "manifest.json")
                self.assertEqual(parsed.raw_log_dir, raw_dir)
                self.assertEqual(parsed.repo_root, root)
                self.assertIn("verbose=1", parsed.params)
                self.assertIn("trace=1", parsed.params)
                parsed_list = wc.parse_args([*argv, "--list"])
                self.assertTrue(parsed_list.list_only)

    def test_launcher_rejects_nonconsecutive_and_contradictory_manual_grades(self):
        wc_path = report.ROOT / "client" / "wine_client.py"
        spec = importlib.util.spec_from_file_location("wine_client_pr3_manual_test", wc_path)
        wc = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(wc)

        cid = "client/interactive/skin/window_chrome"
        pass_tx = (
            "naptime  DM 516.1693  DD 516.1693  MS Windows\n"
            f"MANUAL Pass {cid}  token=t2\n"
            "MANUAL_SUMMARY pass=1 fail=0 skip=0 interrupted=0 total=1\n"
            "1 passed  0 failed  0 errors  0 known  0 unexpected passes  0 skipped  0 unsupported  0 unavailable\n"
            "RESULT PASS\n"
            "DONE\n"
        )
        contradictory_tx = (
            "naptime  DM 516.1693  DD 516.1693  MS Windows\n"
            f"MANUAL Fail {cid}  token=t1\n"
            "MANUAL_SUMMARY pass=1 fail=0 skip=0 interrupted=0 total=1\n"
            "1 passed  0 failed  0 errors  0 known  0 unexpected passes  0 skipped  0 unsupported  0 unavailable\n"
            "RESULT PASS\n"
            "DONE\n"
        )
        wrong_token_tx = (
            "naptime  DM 516.1693  DD 516.1693  MS Windows\n"
            f"MANUAL Pass {cid}  token=wrong_tok\n"
            "MANUAL_SUMMARY pass=1 fail=0 skip=0 interrupted=0 total=1\n"
            "1 passed  0 failed  0 errors  0 known  0 unexpected passes  0 skipped  0 unsupported  0 unavailable\n"
            "RESULT PASS\n"
            "DONE\n"
        )

        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)

            # Control 1: lone Pass at attempt 2 with no Replay at attempt 1 must fail (exit 2).
            lone_a2 = root / "lone_attempt2.jsonl"
            lone_a2.write_text(
                json.dumps(
                    {
                        "run": "r1",
                        "build": "516.1693",
                        "environment": "MS Windows",
                        "case_id": cid,
                        "trial_token": "t2",
                        "attempt": 2,
                        "action": "Pass",
                        "fixture_rev": "abc1234",
                    }
                )
                + "\n",
                encoding="utf-8",
            )
            c_gap, e_gap = wc.reconcile_interactive_outcomes(
                lone_a2,
                pass_tx,
                expected_run="r1",
                expected_build="516.1693",
                expected_environment="MS Windows",
                expected_fixture_rev="abc1234",
                expected_cases=[cid],
            )
            self.assertEqual(c_gap, 2)
            self.assertIn("non-consecutive attempt", e_gap)

            # Valid Replay at attempt 1 followed by Pass at attempt 2 succeeds (exit 0).
            valid_replay = root / "valid_replay.jsonl"
            valid_replay.write_text(
                json.dumps(
                    {
                        "run": "r1",
                        "build": "516.1693",
                        "environment": "MS Windows",
                        "case_id": cid,
                        "trial_token": "t1",
                        "attempt": 1,
                        "action": "Replay",
                        "fixture_rev": "abc1234",
                    }
                )
                + "\n"
                + json.dumps(
                    {
                        "run": "r1",
                        "build": "516.1693",
                        "environment": "MS Windows",
                        "case_id": cid,
                        "trial_token": "t2",
                        "attempt": 2,
                        "action": "Pass",
                        "fixture_rev": "abc1234",
                    }
                )
                + "\n",
                encoding="utf-8",
            )
            c_ok, e_ok = wc.reconcile_interactive_outcomes(
                valid_replay,
                pass_tx,
                expected_run="r1",
                expected_build="516.1693",
                expected_environment="MS Windows",
                expected_fixture_rev="abc1234",
                expected_cases=[cid],
            )
            self.assertEqual((c_ok, e_ok), (0, ""))

            # Control 2: transcript MANUAL Fail contradicting Pass in summary and outcomes.jsonl.
            pass_a1 = root / "pass_attempt1.jsonl"
            pass_a1.write_text(
                json.dumps(
                    {
                        "run": "r1",
                        "build": "516.1693",
                        "environment": "MS Windows",
                        "case_id": cid,
                        "trial_token": "t1",
                        "attempt": 1,
                        "action": "Pass",
                        "fixture_rev": "abc1234",
                    }
                )
                + "\n",
                encoding="utf-8",
            )
            c_eval, _, e_eval = wc.evaluate_output(contradictory_tx, "516.1693", interactive=True)
            self.assertEqual(c_eval, 2)
            self.assertIn("MANUAL rows", e_eval)
            c_rec, e_rec = wc.reconcile_interactive_outcomes(
                pass_a1,
                contradictory_tx,
                expected_run="r1",
                expected_build="516.1693",
                expected_environment="MS Windows",
                expected_fixture_rev="abc1234",
                expected_cases=[cid],
            )
            self.assertEqual(c_rec, 2)
            self.assertIn("does not match outcomes log", e_rec)

            # Wrong token in emitted MANUAL row is also rejected.
            c_tok, e_tok = wc.reconcile_interactive_outcomes(
                pass_a1,
                wrong_token_tx,
                expected_run="r1",
                expected_build="516.1693",
                expected_environment="MS Windows",
                expected_fixture_rev="abc1234",
                expected_cases=[cid],
            )
            self.assertEqual(c_tok, 2)
            self.assertIn("does not match outcomes log", e_tok)

            # Omitted MANUAL_SUMMARY line MUST be rejected by both evaluate_output and reconcile_interactive_outcomes.
            missing_summary_tx = (
                "naptime  DM 516.1693  DD 516.1693  MS Windows\n"
                f"MANUAL Pass {cid}  token=t1\n"
                "1 passed  0 failed  0 errors  0 known  0 unexpected passes  0 skipped  0 unsupported  0 unavailable\n"
                "RESULT PASS\n"
                "DONE\n"
            )
            c_ms_ev, _, e_ms_ev = wc.evaluate_output(missing_summary_tx, "516.1693", interactive=True)
            self.assertEqual(c_ms_ev, 2)
            self.assertIn("missing MANUAL_SUMMARY", e_ms_ev)
            c_ms_rec, e_ms_rec = wc.reconcile_interactive_outcomes(
                pass_a1,
                missing_summary_tx,
                expected_run="r1",
                expected_build="516.1693",
                expected_environment="MS Windows",
                expected_fixture_rev="abc1234",
                expected_cases=[cid],
            )
            self.assertEqual(c_ms_rec, 2)
            self.assertIn("missing MANUAL_SUMMARY", e_ms_rec)

    def test_launcher_post_done_teardown_allowlist(self):
        wc_path = report.ROOT / "client" / "wine_client.py"
        spec = importlib.util.spec_from_file_location("wine_client_pr3_teardown_test", wc_path)
        wc = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(wc)

        base_tx = (
            "naptime  DM 516.1682  DD 516.1682  MS Windows\n"
            "CHECK client/session/basic session.dme:10 PASS\n"
            "PASS client/session/basic\n"
            "1 passed  0 failed  0 errors  0 known  0 unexpected passes  0 skipped  0 unsupported  0 unavailable\n"
            "1 checks  0 mismatches  0 exceptions\n"
            "RESULT PASS\n"
            "DONE\n"
        )
        allowed_lines = (
            "BUG: Sequence number 63D3 expected but   16 received",
            "BUG: Sequence number  B1E expected but   16 received",
            "BUG: Finished erasure with refcount=23 (ref=5:0) DM (:0)",
            "BUG: Finished erasure with refcount=24 (ref=5:0) DM (:0)",
        )
        for teardown_line in allowed_lines:
            code, trimmed, err = wc.evaluate_output(
                base_tx + teardown_line + "\n",
                "516.1682",
                verbose=True,
                trace=True,
            )
            self.assertEqual((code, err), (0, ""), teardown_line)
            self.assertEqual(trimmed, base_tx)
            self.assertNotIn("BUG:", trimmed)

            pre_done = base_tx.replace("RESULT PASS\n", teardown_line + "\nRESULT PASS\n")
            c_pre, _, e_pre = wc.evaluate_output(pre_done, "516.1682", verbose=True, trace=True)
            self.assertEqual(c_pre, 2)
            self.assertIn("unexpected engine diagnostic", e_pre)

        for bad_diag in (
            "BUG: Unexpected crash during shutdown",
            "BUG: Finished erasure with refcount=24 (ref=5:0) DM (:0) unexpected",
        ):
            c_unk, _, e_unk = wc.evaluate_output(
                base_tx + bad_diag + "\n",
                "516.1682",
                verbose=True,
                trace=True,
            )
            self.assertEqual(c_unk, 2, bad_diag)
            self.assertIn("unexpected engine diagnostic", e_unk)

        c_trail, _, e_trail = wc.evaluate_output(
            base_tx + "stray trailing line\n",
            "516.1682",
            verbose=True,
            trace=True,
        )
        self.assertEqual(c_trail, 2)
        self.assertIn("final two lines", e_trail)

    def test_interactive_jump_emits_manual_skip_and_reconciles_neutral(self):
        wc_path = report.ROOT / "client" / "wine_client.py"
        spec = importlib.util.spec_from_file_location("wine_client_jump_manual_test", wc_path)
        wc = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(wc)

        int_dme = report.ROOT / "client" / "interactive.dme"
        if int_dme.is_file():
            self.assertIn(
                'nt_log("MANUAL Skip [claimed_id]  token=[expected_token]  [jump_reason]")',
                int_dme.read_text(encoding="utf-8"),
            )

        session_cases = [
            "client/interactive/session/file_prompts_and_ticks",
            "client/interactive/session/server_profiler_panel",
            "client/interactive/session/splash_reconnect_and_downloads",
            "client/interactive/session/splash_feedback",
            "client/interactive/session/local_launch_compare",
        ]
        skip_line = (
            f"MANUAL Skip {session_cases[0]}  token=t1-a1-s1  "
            f"jumped to {session_cases[1]}\n"
        )
        tx_with_skip = (
            "naptime  DM 516.1693  DD 516.1693  MS Windows\n"
            + skip_line
            + f"MANUAL Pass {session_cases[1]}  token=t2-a1-s2\n"
            + f"MANUAL Pass {session_cases[2]}  token=t3-a1-s3\n"
            + f"MANUAL Pass {session_cases[3]}  token=t4-a1-s4\n"
            + f"MANUAL Pass {session_cases[4]}  token=t5-a1-s5\n"
            + "MANUAL_SUMMARY pass=4 fail=0 skip=1 interrupted=0 total=5\n"
            + "4 passed  0 failed  0 errors  0 known  0 unexpected passes  1 skipped  0 unsupported  0 unavailable\n"
            + "RESULT NEUTRAL\n"
            + "DONE\n"
        )
        tx_missing_skip = tx_with_skip.replace(skip_line, "", 1)

        with tempfile.TemporaryDirectory() as td:
            outcomes = Path(td) / "outcomes.jsonl"
            records = [
                {
                    "run": "r-jump",
                    "build": "516.1693",
                    "environment": "MS Windows",
                    "case_id": session_cases[0],
                    "trial_token": "t1-a1-s1",
                    "attempt": 1,
                    "action": "Skip",
                    "reason": f"jumped to {session_cases[1]}",
                    "fixture_rev": "abc1234",
                },
                *[
                    {
                        "run": "r-jump",
                        "build": "516.1693",
                        "environment": "MS Windows",
                        "case_id": cid,
                        "trial_token": f"t{i}-a1-s{i}",
                        "attempt": 1,
                        "action": "Pass",
                        "reason": None,
                        "fixture_rev": "abc1234",
                    }
                    for i, cid in enumerate(session_cases[1:], 2)
                ],
            ]
            outcomes.write_text("\n".join(json.dumps(r) for r in records) + "\n", encoding="utf-8")

            c_ev, _, e_ev = wc.evaluate_output(tx_with_skip, "516.1693", interactive=True)
            self.assertEqual((c_ev, e_ev), (3, ""))
            c_rec, e_rec = wc.reconcile_interactive_outcomes(
                outcomes,
                tx_with_skip,
                expected_run="r-jump",
                expected_build="516.1693",
                expected_environment="MS Windows",
                expected_fixture_rev="abc1234",
                expected_cases=session_cases,
            )
            self.assertEqual((c_rec, e_rec), (3, ""))

            # Omitting the MANUAL Skip row from Jump MUST fail both evaluate_output and reconciliation with exit 2.
            c_bad_ev, _, e_bad_ev = wc.evaluate_output(tx_missing_skip, "516.1693", interactive=True)
            self.assertEqual(c_bad_ev, 2)
            self.assertTrue(e_bad_ev)
            c_bad_rec, e_bad_rec = wc.reconcile_interactive_outcomes(
                outcomes,
                tx_missing_skip,
                expected_run="r-jump",
                expected_build="516.1693",
                expected_environment="MS Windows",
                expected_fixture_rev="abc1234",
                expected_cases=session_cases,
            )
            self.assertEqual(c_bad_rec, 2)
            self.assertTrue(e_bad_rec)

    def test_isolated_post_done_quit_exit_codes_and_premature_rejection(self):
        wc_path = report.ROOT / "client" / "wine_client.py"
        spec = importlib.util.spec_from_file_location("wine_client_iso_quit_rc_test", wc_path)
        wc = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(wc)

        done_text = "naptime  DM 515.1637  DD 515.1637  MS Windows\nRESULT PASS\nDONE\n"
        incomplete_text = "naptime  DM 515.1637  DD 515.1637  MS Windows\nRESULT PASS\n"

        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            unit_dir = root / "isolated"
            unit_dir.mkdir()
            dd_stdout = root / "dd.stdout.log"
            ds_log = root / "ds.log"
            cap_png = root / "cap.png"
            unit = {"stem": "client_export_reconnect", "mode": "standard"}

            def _run_case(dd_text, ds_rc, dd_rc=0, ds_exits_before_dd=True, hang_dd=False):
                log_file = unit_dir / "client_export_reconnect.log"
                if log_file.exists():
                    log_file.unlink()
                dd_proc = MagicMock(pid=101, returncode=dd_rc)
                if hang_dd:
                    dd_proc.poll.return_value = None
                elif ds_exits_before_dd:
                    dd_polls = iter([None, None, dd_rc, dd_rc, dd_rc])
                    dd_proc.poll.side_effect = lambda: next(dd_polls, dd_rc)
                else:
                    dd_polls = iter([None, dd_rc, dd_rc, dd_rc])
                    dd_proc.poll.side_effect = lambda: next(dd_polls, dd_rc)

                ds_proc = MagicMock(pid=202, returncode=ds_rc)
                if ds_exits_before_dd:
                    ds_proc.poll.return_value = ds_rc
                else:
                    ds_polls = iter([None, ds_rc, ds_rc])
                    ds_proc.poll.side_effect = lambda: next(ds_polls, ds_rc)
                    ds_proc.wait.return_value = ds_rc

                def fake_popen(cmd, **_kwargs):
                    if "dd.exe" in cmd[1]:
                        (unit_dir / "client-ready.txt").write_text("41234\n", encoding="utf-8")
                        log_file.write_text(dd_text, encoding="utf-8")
                        return dd_proc
                    return ds_proc

                clock = {"now": 100.0}

                def fake_sleep(dur):
                    clock["now"] += (3.0 if hang_dd else dur)

                with (
                    patch.object(wc.subprocess, "Popen", side_effect=fake_popen),
                    patch.object(wc, "terminate_process"),
                    patch.object(wc, "capture_x11_window", return_value=False),
                    patch.object(wc.time, "monotonic", side_effect=lambda: clock["now"]),
                    patch.object(wc.time, "sleep", side_effect=fake_sleep),
                ):
                    return wc.run_dd_and_client(
                        "client_export_reconnect",
                        unit_dir,
                        "/usr/bin/wine",
                        "/byond/dd.exe",
                        "/byond/dreamseeker.exe",
                        {},
                        {},
                        ":99",
                        "verbose=1",
                        dd_stdout,
                        ds_log,
                        cap_png,
                        None,
                        2,
                        20,
                        41234,
                        isolated_unit=unit,
                    )

            for rc in (16, 240):
                reason_ok, _ = _run_case(done_text, ds_rc=rc, dd_rc=0, ds_exits_before_dd=True)
                self.assertEqual(reason_ok, "", f"post-DONE rc={rc} should succeed")
                reason_after, _ = _run_case(done_text, ds_rc=rc, dd_rc=0, ds_exits_before_dd=False)
                self.assertEqual(reason_after, "", f"post-DONE rc={rc} after dd exit should succeed")
                reason_early, _ = _run_case(incomplete_text, ds_rc=rc, dd_rc=0, ds_exits_before_dd=True)
                self.assertIn(f"dreamseeker.exe exited abnormally (code {rc}) before dd.exe completed", reason_early)

            reason_dd_fail, _ = _run_case(done_text, ds_rc=16, dd_rc=1, ds_exits_before_dd=True)
            self.assertIn("dd.exe exited with code 1", reason_dd_fail)
            reason_hang, _ = _run_case(done_text, ds_rc=16, dd_rc=0, ds_exits_before_dd=True, hang_dd=True)
            self.assertIn("dreamseeker.exe exited early (code 16) before dd.exe completed", reason_hang)
            reason_sig, _ = _run_case(done_text, ds_rc=-11, dd_rc=0, ds_exits_before_dd=True)
            self.assertIn("terminated by signal 11", reason_sig)

            # two_windows: positive .quit codes accepted only when that role wrote RESULT+DONE.
            two_dir = root / "two"
            two_dir.mkdir()
            two_tmp = root / "two_tmp"
            two_tmp.mkdir()
            for label, texts, rcs, expected_err in (
                ("post_done_ok", {"A": done_text, "B": done_text}, {"A": 16, "B": 240}, ""),
                ("pre_done_fail", {"A": done_text, "B": incomplete_text}, {"A": 0, "B": 16}, "role B dreamseeker.exe exited"),
                ("signal_fail", {"A": done_text, "B": done_text}, {"A": -11, "B": 0}, "role A dreamseeker.exe terminated by signal 11"),
            ):
                ports_iter = iter([42001, 42002])
                ds_roles = iter(["A", "B"])

                def fake_two_popen(cmd, _texts=texts, _rcs=rcs, _ds=ds_roles, **kwargs):
                    if "dd.exe" in cmd[1]:
                        role = wc.extract_param_value(cmd[cmd.index("-params") + 1], "role")
                        port = "42001" if role == "A" else "42002"
                        rdir = Path(kwargs.get("cwd", two_dir))
                        (rdir / f"client-ready-{role}.txt").write_text(port + "\n", encoding="utf-8")
                        (rdir / f"sound_two_windows-role-{role}.log").write_text(_texts[role], encoding="utf-8")
                        if role == "A":
                            (rdir / "role_A_ready_run-515.txt").write_text("run-515\n", encoding="utf-8")
                        p = MagicMock(returncode=0)
                        p.poll.return_value = 0
                        return p
                    role = next(_ds)
                    rc = _rcs[role]
                    p = MagicMock(returncode=rc)
                    p.poll.return_value = rc
                    return p

                with (
                    patch.object(wc, "allocate_ephemeral_port", side_effect=lambda: next(ports_iter)),
                    patch.object(wc.subprocess, "Popen", side_effect=fake_two_popen),
                    patch.object(wc, "terminate_process"),
                    patch.object(wc, "capture_x11_window", return_value=False),
                ):
                    _, reason_two, _ = wc.run_two_windows_isolated(
                        stem="sound_two_windows",
                        dmb_name="sound_two_windows.dmb",
                        unit_dir=two_dir,
                        roles=["A", "B"],
                        omitted_roles=[],
                        run_id="run-515",
                        wine_path="/usr/bin/wine",
                        dd_exe="/byond/dd.exe",
                        ds_exe="/byond/dreamseeker.exe",
                        wine_env={},
                        display=":99",
                        base_params="",
                        client_timeout=45,
                        expected_build="515.1637",
                        tmp_path=two_tmp,
                        x11_capture_png=two_tmp / "cap.png",
                        startup_timeout=2,
                        run_timeout=5,
                        use_alsa_null=True,
                    )
                if expected_err:
                    self.assertIn(expected_err, reason_two, label)
                else:
                    self.assertEqual(reason_two, "", label)

    def test_isolated_user_close_positive_win32_codes_and_crash_rejection(self):
        wc_path = report.ROOT / "client" / "wine_client.py"
        spec = importlib.util.spec_from_file_location("wine_client_iso_uc_rc_test", wc_path)
        wc = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(wc)

        clean_wine_log = (
            "MESA-EGL: warning: DRI3 error: Could not get DRI3 device\n"
            "MESA-EGL: warning: failed to open /dev/dri/card1: Permission denied\n"
        )
        crash_wine_lines = (
            "wine: Unhandled page fault on read access to 00000000 at address 0x00401000\n",
            "Unhandled exception: page fault on read access to 0x00000000\n",
            "01a4:err:seh:raise_exception Unhandled exception code c0000005\n",
        )
        done_text = "naptime  DM 515.1637  DD 515.1637  MS Windows\nRESULT PASS\nDONE\n"

        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            unit_dir = root / "isolated"
            unit_dir.mkdir()
            dd_stdout = root / "dd.stdout.log"
            ds_log = root / "ds.log"
            cap_png = root / "cap.png"

            def _run_uc(trigger, ds_rc, ds_log_text, arm_marker=True):
                for f in ("close-armed.txt", "self-quit-armed.txt", "client_reboot_closed.log", "sound_echo_exit.log"):
                    p = unit_dir / f
                    if p.exists():
                        p.unlink()
                stem = "client_reboot_closed" if trigger == "alt_f4" else "sound_echo_exit"
                title = "naptime_wave3_reboot_closed" if trigger == "alt_f4" else "naptime_wave3_1312554"
                unit = {
                    "stem": stem,
                    "mode": "user_close",
                    "close_trigger": trigger,
                    "window_title": title,
                    "quit_marker": "self-quit-armed.txt",
                }
                sup = wc.IsolatedUserCloseSupervisor(
                    unit_dir=unit_dir,
                    display=":99",
                    close_trigger=trigger,
                    expected_title=title,
                    run_id="run-uc-515",
                    quit_marker="self-quit-armed.txt",
                    window_timeout=0.3,
                    close_timeout=0.3,
                    ds_log_path=ds_log,
                )
                dd_proc = MagicMock(pid=101, returncode=0)
                dd_polls = iter([None, None, 0, 0, 0])
                dd_proc.poll.side_effect = lambda: next(dd_polls, 0)

                ds_state = {"exited": (trigger == "self_quit") or (not arm_marker)}
                ds_proc = MagicMock(pid=202, returncode=ds_rc)
                ds_proc.poll.side_effect = lambda: ds_rc if ds_state["exited"] else None
                ds_proc.wait.return_value = ds_rc

                def fake_send(_env, _wid, _key, **_kwargs):
                    ds_state["exited"] = True
                    return True, ""

                def fake_popen(cmd, **_kwargs):
                    if "dd.exe" in cmd[1]:
                        (unit_dir / "client-ready.txt").write_text("41234\n", encoding="utf-8")
                        if arm_marker:
                            if trigger == "alt_f4":
                                (unit_dir / "close-armed.txt").write_text(title + "\n", encoding="utf-8")
                            else:
                                (unit_dir / "self-quit-armed.txt").write_text("run-uc-515\n", encoding="utf-8")
                        (unit_dir / f"{stem}.log").write_text(done_text, encoding="utf-8")
                        return dd_proc
                    ds_log.write_text(ds_log_text, encoding="utf-8")
                    return ds_proc

                def fake_query(_env, _title, owner_pids=None, exclude_wids=None):
                    return ([], "") if ds_state["exited"] else (["1001"], "")

                with (
                    patch.object(wc.subprocess, "Popen", side_effect=fake_popen),
                    patch.object(wc, "terminate_process"),
                    patch.object(wc, "capture_x11_window", return_value=False),
                    patch.object(
                        wc,
                        "_dreamseeker_process_pids",
                        side_effect=lambda *_a, **_k: set() if ds_state["exited"] else {202},
                    ),
                    patch.object(wc, "_query_matching_x11_windows", side_effect=fake_query),
                    patch.object(wc, "_send_x11_key", side_effect=fake_send),
                ):
                    return wc.run_dd_and_client(
                        stem,
                        unit_dir,
                        "/usr/bin/wine",
                        "/byond/dd.exe",
                        "/byond/dreamseeker.exe",
                        {},
                        {},
                        ":99",
                        "verbose=1",
                        dd_stdout,
                        ds_log,
                        cap_png,
                        None,
                        2,
                        5,
                        41234,
                        isolated_unit=unit,
                        user_close_supervisor=sup,
                    )

            # Confirmed Alt+F4 and self_quit positive Win32 exit codes with clean ds_stdout pass.
            self.assertEqual(_run_uc("alt_f4", 144, clean_wine_log, arm_marker=True)[0], "")
            for rc in (144, 16):
                self.assertEqual(_run_uc("self_quit", rc, clean_wine_log, arm_marker=True)[0], "")

            # Signal kill (-11) still rejected for both Alt+F4 and self_quit.
            self.assertIn("terminated by signal 11 after Alt+F4", _run_uc("alt_f4", -11, clean_wine_log, arm_marker=True)[0])
            self.assertIn("terminated by signal 11 during self-quit", _run_uc("self_quit", -11, clean_wine_log, arm_marker=True)[0])

            # Wine crash diagnostics in ds_stdout still rejected even with positive code 144.
            for crash_line in crash_wine_lines:
                self.assertIn("crashed (code 144) after Alt+F4", _run_uc("alt_f4", 144, clean_wine_log + crash_line, arm_marker=True)[0])
                self.assertIn("crashed (code 144) during self-quit", _run_uc("self_quit", 144, clean_wine_log + crash_line, arm_marker=True)[0])

            # Premature exit 144 before close-armed.txt or self-quit-armed.txt still rejected.
            self.assertIn("before close-armed.txt", _run_uc("alt_f4", 144, clean_wine_log, arm_marker=False)[0])
            self.assertIn("before run-bound self-quit marker", _run_uc("self_quit", 144, clean_wine_log, arm_marker=False)[0])

    def test_pr15_independent_review_blockers_and_evidence_gaps(self):
        wc_path = report.ROOT / "client" / "wine_client.py"
        spec = importlib.util.spec_from_file_location("wine_client_pr15_r5_test", wc_path)
        wc = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(wc)

        cid = "client/sound/channel/two_windows"
        owned = tuple(f"sound_two_windows.dme:{200 + i}" for i in range(1, 8))

        def role_tx(ver):
            return (
                f"naptime  DM {ver}  DD {ver}  MS Windows\n"
                + "".join(f"CHECK {cid} {s} PASS\n" for s in owned)
                + f"PASS {cid}\n"
                + "1 passed  0 failed  0 errors  0 known  0 unexpected passes  0 skipped  0 unsupported  0 unavailable\n"
                + "7 checks  0 mismatches  0 exceptions\n"
                + "RESULT PASS\n"
                + "DONE\n"
            )

        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)

            # Blocking #1: 516.1665 per-role file-backed naptime.log isolation + missing peer rejection.
            for has_b in (True, False):
                u_dir = root / f"iso_1665_{has_b}"
                u_dir.mkdir()
                t_dir = root / f"tmp_1665_{has_b}"
                t_dir.mkdir()
                ports = iter([43001, 43002])
                ds_r = iter(["A", "B"])
                rdirs = {}
                dd_p = {"A": 0, "B": 0}
                ds_p = {"A": 0, "B": 0}

                def fake_1665(cmd, _hb=has_b, _rd=rdirs, _dp=dd_p, _sp=ds_p, _dsr=ds_r, **kwargs):
                    rdir = Path(kwargs["cwd"])
                    if "dd.exe" in cmd[1]:
                        r = wc.extract_param_value(cmd[cmd.index("-params") + 1], "role")
                        _rd[r] = rdir
                        (rdir / f"client-ready-{r}.txt").write_text(("43001" if r == "A" else "43002") + "\n", encoding="utf-8")
                        (rdir / f"sound_two_windows-role-{r}.log").write_text("Guest logged in\n", encoding="utf-8")
                        if r == "A":
                            (rdir / "role_A_ready_r1665.txt").write_text("r1665\n", encoding="utf-8")
                        p = MagicMock(returncode=0)

                        def ddp(_r=r):
                            _dp[_r] += 1
                            if _dp[_r] == 1:
                                (_rd["A"] / "naptime.log").write_text(role_tx("516.1665"), encoding="utf-8")
                                if _hb:
                                    (_rd["B"] / "naptime.log").write_text(role_tx("516.1665"), encoding="utf-8")
                                return None
                            return 0

                        p.poll.side_effect = ddp
                        return p
                    r = next(_dsr)
                    p = MagicMock(returncode=0)
                    p.poll.side_effect = lambda _r=r: None if (_sp.__setitem__(_r, _sp[_r] + 1) or _sp[_r] == 1) else 0
                    p.wait.return_value = 0
                    return p

                with (
                    patch.object(wc, "allocate_ephemeral_port", side_effect=lambda: next(ports)),
                    patch.object(wc.subprocess, "Popen", side_effect=fake_1665),
                    patch.object(wc, "terminate_process"),
                    patch.object(wc, "capture_x11_window", return_value=False),
                    patch.object(wc.time, "sleep", lambda _s: None),
                ):
                    outs, reason, _ = wc.run_two_windows_isolated(
                        stem="sound_two_windows",
                        dmb_name="sound_two_windows.dmb",
                        unit_dir=u_dir,
                        roles=["A", "B"],
                        omitted_roles=[],
                        run_id="r1665",
                        wine_path="/usr/bin/wine",
                        dd_exe="/byond/dd.exe",
                        ds_exe="/byond/dreamseeker.exe",
                        wine_env={},
                        display=":99",
                        base_params="",
                        client_timeout=45,
                        expected_build="516.1665",
                        tmp_path=t_dir,
                        x11_capture_png=t_dir / "cap.png",
                        startup_timeout=2,
                        run_timeout=5,
                        use_alsa_null=True,
                    )
                if has_b:
                    self.assertEqual(reason, "")
                    c, comb, e = wc.aggregate_two_windows_transcripts(
                        outs, ["A", "B"], "516.1665", verbose=True, trace=True,
                        expected_checks_per_role=7, expected_case_id=cid, expected_owned_sites=owned,
                    )
                    self.assertEqual((c, e), (0, ""))
                    self.assertEqual(comb.count(f"CHECK {cid} "), 14)
                else:
                    self.assertTrue(reason)

            # Blocking #2: early rc=0 DS exit hidden by late server output rejected in both two-window & single-world.
            for erole in ("A", "B"):
                u2 = root / f"early2_{erole}"
                u2.mkdir()
                t2 = root / f"tmp2_{erole}"
                t2.mkdir()
                ports2 = iter([43101, 43102])
                ds_r2 = iter(["A", "B"])
                rdirs2 = {}
                st2 = {"polled": False, "wrote": False}

                def fake_early2(cmd, _er=erole, _rd=rdirs2, _st=st2, _dsr=ds_r2, **kwargs):
                    rdir = Path(kwargs["cwd"])
                    if "dd.exe" in cmd[1]:
                        r = wc.extract_param_value(cmd[cmd.index("-params") + 1], "role")
                        _rd[r] = rdir
                        (rdir / f"client-ready-{r}.txt").write_text(("43101" if r == "A" else "43102") + "\n", encoding="utf-8")
                        (rdir / f"sound_two_windows-role-{r}.log").write_text("Guest logged in\n", encoding="utf-8")
                        if _er == "B" and r == "A":
                            (rdir / "role_A_ready_r-early.txt").write_text("r-early\n", encoding="utf-8")
                        p = MagicMock(returncode=0)

                        def ddp():
                            if not _st["polled"]:
                                return None
                            if not _st["wrote"]:
                                _st["wrote"] = True
                                for k in ("A", "B"):
                                    (_rd[k] / f"sound_two_windows-role-{k}.log").write_text(role_tx("515.1637"), encoding="utf-8")
                            return 0

                        p.poll.side_effect = ddp
                        return p
                    r = next(_dsr)
                    p = MagicMock(returncode=0)

                    def dsp(_r=r):
                        if _r == _er:
                            _st["polled"] = True
                            return 0
                        return 0 if _st["wrote"] else None

                    p.poll.side_effect = dsp
                    p.wait.return_value = 0
                    return p

                with (
                    patch.object(wc, "allocate_ephemeral_port", side_effect=lambda: next(ports2)),
                    patch.object(wc.subprocess, "Popen", side_effect=fake_early2),
                    patch.object(wc, "terminate_process"),
                    patch.object(wc, "capture_x11_window", return_value=False),
                    patch.object(wc.time, "sleep", lambda _s: None),
                ):
                    _, r_e2, _ = wc.run_two_windows_isolated(
                        stem="sound_two_windows",
                        dmb_name="sound_two_windows.dmb",
                        unit_dir=u2,
                        roles=["A", "B"],
                        omitted_roles=[],
                        run_id="r-early",
                        wine_path="/usr/bin/wine",
                        dd_exe="/byond/dd.exe",
                        ds_exe="/byond/dreamseeker.exe",
                        wine_env={},
                        display=":99",
                        base_params="",
                        client_timeout=45,
                        expected_build="515.1637",
                        tmp_path=t2,
                        x11_capture_png=t2 / "cap.png",
                        startup_timeout=2,
                        run_timeout=5,
                        use_alsa_null=True,
                    )
                self.assertIn(f"role {erole} dreamseeker.exe exited early (code 0)", r_e2)

            # Single-world non-intentional-disconnect early rc=0 rejected; intentional_disconnect lingering crash rejected.
            u_sw = root / "sw"
            u_sw.mkdir()
            dd_out = root / "sw.dd.out"
            ds_out = root / "sw.ds.log"
            cap = root / "sw.png"
            st_sw = {"ds_polled": False}
            dd_sw = MagicMock(pid=11, returncode=0)
            dd_sw.poll.side_effect = lambda: (
                (u_sw / "client_resources_empty.log").write_text(
                    "naptime  DM 515.1637  DD 515.1637  MS Windows\nRESULT PASS\nDONE\n", encoding="utf-8"
                ) or 0
                if st_sw["ds_polled"]
                else None
            )
            ds_sw = MagicMock(pid=22, returncode=0)
            ds_sw.poll.side_effect = lambda: (st_sw.__setitem__("ds_polled", True) or 0)
            with (
                patch.object(
                    wc.subprocess,
                    "Popen",
                    side_effect=lambda cmd, **_kw: (
                        (
                            (u_sw / "client-ready.txt").write_text("41234\n", encoding="utf-8"),
                            (u_sw / "client_resources_empty.log").write_text(
                                "naptime  DM 515.1637  DD 515.1637  MS Windows\n", encoding="utf-8"
                            ),
                            dd_sw,
                        )[2]
                        if "dd.exe" in cmd[1]
                        else ds_sw
                    ),
                ),
                patch.object(wc, "terminate_process"),
                patch.object(wc, "capture_x11_window", return_value=False),
                patch.object(wc.time, "sleep", lambda _s: None),
            ):
                r_sw, _ = wc.run_dd_and_client(
                    "client_resources_empty", u_sw, "/usr/bin/wine", "/byond/dd.exe", "/byond/dreamseeker.exe",
                    {}, {}, ":99", "verbose=1", dd_out, ds_out, cap, None, 2, 5, 41234,
                    isolated_unit={"stem": "client_resources_empty", "mode": "standard", "intentional_disconnect": False},
                )
            self.assertIn("dreamseeker.exe exited early (code 0)", r_sw)

            # Blocking #3: intentional_disconnect lingering client WITH Wine crash diagnostic fails.
            dd_c = MagicMock(pid=31, returncode=0)
            dd_c_it = iter([None, 0, 0, 0])
            dd_c.poll.side_effect = lambda: next(dd_c_it, 0)
            ds_c = MagicMock(pid=32, returncode=-15)
            ds_c.poll.return_value = None
            ds_c.wait.side_effect = wc.subprocess.TimeoutExpired(cmd="ds", timeout=3)
            with (
                patch.object(
                    wc.subprocess,
                    "Popen",
                    side_effect=lambda cmd, **_kw: (
                        (
                            (u_sw / "client-ready.txt").write_text("41234\n", encoding="utf-8"),
                            (u_sw / "client_del_disconnect.log").write_text(
                                "naptime  DM 515.1637  DD 515.1637  MS Windows\nRESULT PASS\nDONE\n", encoding="utf-8"
                            ),
                            dd_c,
                        )[2]
                        if "dd.exe" in cmd[1]
                        else (ds_out.write_text("wine: Unhandled exception 0xc0000005\n", encoding="utf-8"), ds_c)[1]
                    ),
                ),
                patch.object(wc, "terminate_process"),
                patch.object(wc, "capture_x11_window", return_value=False),
            ):
                r_b3, _ = wc.run_dd_and_client(
                    "client_del_disconnect", u_sw, "/usr/bin/wine", "/byond/dd.exe", "/byond/dreamseeker.exe",
                    {}, {}, ":99", "verbose=1", dd_out, ds_out, cap, None, 2, 5, 41234,
                    isolated_unit={"stem": "client_del_disconnect", "mode": "standard", "intentional_disconnect": True},
                )
            self.assertIn("dreamseeker.exe crashed", r_b3)

            # Blocking #4: BadWindow on windowfocus must NOT count as successful key press.
            with (
                patch.object(wc.shutil, "which", return_value="/usr/bin/xdotool"),
                patch.object(
                    wc.subprocess,
                    "run",
                    return_value=MagicMock(returncode=1, stdout="", stderr="BadWindow"),
                ),
                patch.object(wc, "_query_matching_x11_windows", return_value=([], "")),
            ):
                ok_b4, err_b4 = wc._send_x11_key({"DISPLAY": ":99"}, "1001", "Alt+F4", exact_title="T", owner_pids={99})
            self.assertFalse(ok_b4)
            self.assertIn("windowfocus failed", err_b4)

            # Blocking #5: witnessed OwnerPrompt staying open through FollowupPrompt rejected.
            p_dir = root / "prompt"
            p_dir.mkdir()
            sup_p = wc.IsolatedPromptSupervisor(
                unit_dir=p_dir,
                run_id="rp5",
                prompt_actions=[
                    {"file": "pre-prompt-armed.txt", "action": "witness", "response_file": "pre-prompt-witnessed.txt", "title": "OwnerPrompt"},
                    {"file": "prompt-action-2.txt", "action": "key", "key": "Return", "title": "FollowupPrompt"},
                ],
                display=":99",
                witness_timeout=0.2,
                action_timeout=0.2,
                dismiss_timeout=0.1,
            )
            ds_p = MagicMock(pid=888)
            (p_dir / "pre-prompt-armed.txt").write_text("rp5|OwnerPrompt\n", encoding="utf-8")
            with (
                patch.object(wc, "_dreamseeker_process_pids", return_value={888}),
                patch.object(wc, "_query_matching_x11_windows", return_value=(["111"], "")),
            ):
                self.assertEqual(sup_p.poll(ds_p), "")
            (p_dir / "prompt-action-2.txt").write_text("return|FollowupPrompt\n", encoding="utf-8")
            with (
                patch.object(wc, "_dreamseeker_process_pids", return_value={888}),
                patch.object(
                    wc,
                    "_query_matching_x11_windows",
                    side_effect=lambda _e, t, **_k: (["111"], "") if t == "OwnerPrompt" else (["222"], ""),
                ),
            ):
                err_b5 = sup_p.poll(ds_p)
            self.assertIn("Witnessed dialog 'OwnerPrompt' (wid 111) remained open", err_b5)

            # Evidence Gap #1: collect_role_daemon_output preserves runtime error from other stream.
            rl = root / "roleA.log"
            rs = root / "roleA.stdout.log"
            rl.write_text(role_tx("515.1637"), encoding="utf-8")
            rs.write_text("runtime error: something went wrong\n", encoding="utf-8")
            col = wc.collect_role_daemon_output(rl, rs)
            self.assertIn("runtime error: something went wrong", col)
            c_eg1, _, e_eg1 = wc.evaluate_output(col, "515.1637", verbose=True, trace=True)
            self.assertEqual(c_eg1, 2)
            self.assertIn("unexpected engine diagnostic", e_eg1)

    def test_pr15_ubuntu_ci_badwindow_retry_and_wait_closed_supervisor(self):
        wc_path = report.ROOT / "client" / "wine_client.py"
        spec = importlib.util.spec_from_file_location("wine_client_pr15_ci_fixes_test", wc_path)
        wc = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(wc)

        # 1a. Transient BadWindow (even with partial stdout) -> clean empty [].
        calls_a = []
        seq_a = iter(
            [
                MagicMock(
                    returncode=1,
                    stdout="701\n",
                    stderr="X Error of failed request:  BadWindow (invalid Window parameter)\n",
                ),
                MagicMock(returncode=1, stdout="", stderr="No such window\n"),
                MagicMock(returncode=1, stdout="", stderr=""),
            ]
        )

        def fake_run_a(cmd, **_kwargs):
            calls_a.append(cmd)
            return next(seq_a)

        with (
            patch.object(wc.shutil, "which", return_value="/usr/bin/xdotool"),
            patch.object(wc.subprocess, "run", side_effect=fake_run_a),
            patch.object(wc.time, "sleep") as sleep_a,
        ):
            wids_a, err_a = wc._query_matching_x11_windows({"DISPLAY": ":99"}, "DupPrompt")
        self.assertEqual((wids_a, err_a), ([], ""))
        self.assertEqual(len(calls_a), 3)
        self.assertEqual(sleep_a.call_count, 2)

        # 1b. Transient BadWindow -> still-visible ["701"] with verified name/pid.
        search_b = iter(
            [
                MagicMock(
                    returncode=0,
                    stdout="700\n",
                    stderr="X Error of failed request:  BadWindow (invalid Window parameter)\n",
                ),
                MagicMock(returncode=0, stdout="701\n", stderr=""),
            ]
        )

        def fake_run_b(cmd, **_kwargs):
            sub = cmd[1]
            if sub == "search":
                return next(search_b)
            if sub == "getwindowname":
                self.assertEqual(cmd[2], "701")
                return MagicMock(returncode=0, stdout="DupPrompt\n", stderr="")
            if sub == "getwindowpid":
                self.assertEqual(cmd[2], "701")
                return MagicMock(returncode=0, stdout="200\n", stderr="")
            return MagicMock(returncode=1, stdout="", stderr="unexpected")

        with (
            patch.object(wc.shutil, "which", return_value="/usr/bin/xdotool"),
            patch.object(wc.subprocess, "run", side_effect=fake_run_b),
            patch.object(wc.time, "sleep") as sleep_b,
        ):
            wids_b, err_b = wc._query_matching_x11_windows(
                {"DISPLAY": ":99"}, "DupPrompt", owner_pids={200}
            )
        self.assertEqual((wids_b, err_b), (["701"], ""))
        self.assertEqual(sleep_b.call_count, 1)

        # 1c. Persistent BadWindow across all 6 attempts (1 + 5 retries) -> error.
        calls_c = []
        with (
            patch.object(wc.shutil, "which", return_value="/usr/bin/xdotool"),
            patch.object(
                wc.subprocess,
                "run",
                side_effect=lambda cmd, **_kw: (
                    calls_c.append(cmd)
                    or MagicMock(
                        returncode=1,
                        stdout="",
                        stderr="X Error of failed request:  BadWindow (invalid Window parameter)\n",
                    )
                ),
            ),
            patch.object(wc.time, "sleep") as sleep_c,
        ):
            wids_c, err_c = wc._query_matching_x11_windows({"DISPLAY": ":99"}, "DupPrompt")
        self.assertIsNone(wids_c)
        self.assertIn("BadWindow", err_c)
        self.assertEqual(len(calls_c), 6)
        self.assertEqual(sleep_c.call_count, 5)

        # 1d. Non-BadWindow error fails immediately without retry.
        calls_d = []
        with (
            patch.object(wc.shutil, "which", return_value="/usr/bin/xdotool"),
            patch.object(
                wc.subprocess,
                "run",
                side_effect=lambda cmd, **_kw: (
                    calls_d.append(cmd)
                    or MagicMock(returncode=1, stdout="", stderr="Error: Can't open display: :99")
                ),
            ),
            patch.object(wc.time, "sleep") as sleep_d,
        ):
            wids_d, err_d = wc._query_matching_x11_windows({"DISPLAY": ":99"}, "DupPrompt")
        self.assertIsNone(wids_d)
        self.assertIn("Can't open display", err_d)
        self.assertEqual(len(calls_d), 1)
        self.assertEqual(sleep_d.call_count, 0)

        # 2. IsolatedPromptSupervisor wait_closed handshake & error cases.
        actions = [
            {
                "file": "pre-prompt-armed.txt",
                "action": "witness",
                "response_file": "pre-prompt-witnessed.txt",
                "title": "OwnerPrompt",
            },
            {
                "file": "pre-prompt-deleted.txt",
                "action": "wait_closed",
                "response_file": "pre-prompt-closed.txt",
                "title": "OwnerPrompt",
            },
            {
                "file": "prompt-action-2.txt",
                "action": "key",
                "key": "Return",
                "title": "FollowupPrompt",
            },
        ]
        ds = MagicMock(pid=7777)

        # 2a. Clean disappearance writes pre-prompt-closed.txt and lets FollowupPrompt succeed.
        with tempfile.TemporaryDirectory() as tmp:
            unit_dir = Path(tmp)
            sup = wc.IsolatedPromptSupervisor(
                unit_dir=unit_dir,
                run_id="run-ci-1",
                prompt_actions=actions,
                display=":99",
                witness_timeout=0.3,
                action_timeout=0.3,
                dismiss_timeout=0.5,
            )
            (unit_dir / "pre-prompt-armed.txt").write_text("run-ci-1|OwnerPrompt\n", encoding="utf-8")
            with (
                patch.object(wc, "_dreamseeker_process_pids", return_value={7777}),
                patch.object(wc, "_query_matching_x11_windows", return_value=(["111"], "")),
            ):
                self.assertEqual(sup.poll(ds), "")
            (unit_dir / "pre-prompt-deleted.txt").write_text("run-ci-1|OwnerPrompt\n", encoding="utf-8")
            polls = iter([(["111"], ""), ([], "")])
            with (
                patch.object(wc, "_dreamseeker_process_pids", return_value={7777}),
                patch.object(wc, "_query_matching_x11_windows", side_effect=lambda *_a, **_k: next(polls)),
                patch.object(wc.time, "sleep", lambda _s: None),
            ):
                self.assertEqual(sup.poll(ds), "")
            self.assertEqual(
                (unit_dir / "pre-prompt-closed.txt").read_text(encoding="utf-8").strip(),
                "closed|run-ci-1",
            )
            (unit_dir / "prompt-action-2.txt").write_text("return|FollowupPrompt\n", encoding="utf-8")
            closed_222 = {"v": False}

            def fake_follow(_env, title, owner_pids=None, exclude_wids=None):
                if title == "OwnerPrompt":
                    return ([], "")
                return ([], "") if closed_222["v"] else (["222"], "")

            def fake_send(_env, wid, key, **_kwargs):
                self.assertEqual((wid, key), ("222", "Return"))
                closed_222["v"] = True
                return True, ""

            with (
                patch.object(wc, "_dreamseeker_process_pids", return_value={7777}),
                patch.object(wc, "_query_matching_x11_windows", side_effect=fake_follow),
                patch.object(wc, "_send_x11_key", side_effect=fake_send),
            ):
                self.assertEqual(sup.poll(ds), "")
                self.assertEqual(sup.verify_complete(ds), "")

        # 2b. Lingering OwnerPrompt fails without writing pre-prompt-closed.txt or sending Escape.
        with tempfile.TemporaryDirectory() as tmp:
            unit_dir = Path(tmp)
            sup_linger = wc.IsolatedPromptSupervisor(
                unit_dir=unit_dir,
                run_id="run-ci-2",
                prompt_actions=actions,
                display=":99",
                witness_timeout=0.2,
                action_timeout=0.2,
                dismiss_timeout=0.15,
            )
            (unit_dir / "pre-prompt-armed.txt").write_text("run-ci-2|OwnerPrompt\n", encoding="utf-8")
            with (
                patch.object(wc, "_dreamseeker_process_pids", return_value={7777}),
                patch.object(wc, "_query_matching_x11_windows", return_value=(["111"], "")),
            ):
                self.assertEqual(sup_linger.poll(ds), "")
            (unit_dir / "pre-prompt-deleted.txt").write_text("run-ci-2|OwnerPrompt\n", encoding="utf-8")
            key_calls = []
            with (
                patch.object(wc, "_dreamseeker_process_pids", return_value={7777}),
                patch.object(wc, "_query_matching_x11_windows", return_value=(["111"], "")),
                patch.object(wc, "_send_x11_key", side_effect=lambda *a, **k: (key_calls.append(a), (True, ""))[1]),
            ):
                err_linger = sup_linger.poll(ds)
            self.assertIn("Witnessed dialog 'OwnerPrompt' (wid 111) remained open after owner deletion", err_linger)
            self.assertFalse((unit_dir / "pre-prompt-closed.txt").exists())
            self.assertEqual(key_calls, [])

        # 2c. Stale run_id, out-of-order, and undeclared pre-prompt-deleted.txt all fail.
        with tempfile.TemporaryDirectory() as tmp:
            unit_dir = Path(tmp)
            sup_stale = wc.IsolatedPromptSupervisor(
                unit_dir=unit_dir, run_id="run-ci-3", prompt_actions=actions, display=":99"
            )
            (unit_dir / "pre-prompt-armed.txt").write_text("run-ci-3|OwnerPrompt\n", encoding="utf-8")
            with (
                patch.object(wc, "_dreamseeker_process_pids", return_value={7777}),
                patch.object(wc, "_query_matching_x11_windows", return_value=(["111"], "")),
            ):
                self.assertEqual(sup_stale.poll(ds), "")
            (unit_dir / "pre-prompt-deleted.txt").write_text("run-ci-OLD|OwnerPrompt\n", encoding="utf-8")
            self.assertIn("Stale or mismatched run_id in pre-prompt-deleted.txt", sup_stale.poll(ds))
            self.assertFalse((unit_dir / "pre-prompt-closed.txt").exists())

        with tempfile.TemporaryDirectory() as tmp:
            unit_dir = Path(tmp)
            sup_ooo = wc.IsolatedPromptSupervisor(
                unit_dir=unit_dir, run_id="run-ci-4", prompt_actions=actions, display=":99"
            )
            (unit_dir / "pre-prompt-deleted.txt").write_text("run-ci-4|OwnerPrompt\n", encoding="utf-8")
            self.assertIn("Out-of-order prompt marker", sup_ooo.poll(ds))

        with tempfile.TemporaryDirectory() as tmp:
            unit_dir = Path(tmp)
            sup_undec = wc.IsolatedPromptSupervisor(
                unit_dir=unit_dir,
                run_id="run-ci-5",
                prompt_actions=[
                    {"file": "prompt-action-1.txt", "action": "key", "key": "Return", "title": "DupPrompt"},
                ],
                display=":99",
            )
            (unit_dir / "pre-prompt-deleted.txt").write_text("run-ci-5|OwnerPrompt\n", encoding="utf-8")
            self.assertIn("Unexpected undeclared prompt marker file: pre-prompt-deleted.txt", sup_undec.poll(ds))

        # 2d. Stale marker detection includes pre-prompt-deleted.txt and pre-prompt-closed.txt.
        with tempfile.TemporaryDirectory() as tmp:
            u_dir = Path(tmp)
            (u_dir / "pre-prompt-deleted.txt").write_text("x\n", encoding="utf-8")
            (u_dir / "pre-prompt-closed.txt").write_text("x\n", encoding="utf-8")
            self.assertEqual(
                sorted(wc.find_stale_isolated_markers(u_dir)),
                ["pre-prompt-closed.txt", "pre-prompt-deleted.txt"],
            )

    def test_pr15_r3_wait_closed_empty_title_race_and_strict_x11_diagnostics(self):
        wc_path = report.ROOT / "client" / "wine_client.py"
        spec = importlib.util.spec_from_file_location("wine_client_pr15_r3_fixes_test", wc_path)
        wc = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(wc)

        actions = [
            {
                "file": "pre-prompt-armed.txt",
                "action": "witness",
                "response_file": "pre-prompt-witnessed.txt",
                "title": "OwnerPrompt",
            },
            {
                "file": "pre-prompt-deleted.txt",
                "action": "wait_closed",
                "response_file": "pre-prompt-closed.txt",
                "title": "OwnerPrompt",
            },
            {
                "file": "prompt-action-2.txt",
                "action": "key",
                "key": "Return",
                "title": "FollowupPrompt",
            },
        ]
        ds = MagicMock(pid=7777)

        # Blocking #1: OwnerPrompt changing wid 111 -> 333 on same owning client fails at wait_closed,
        # before follow-up, and at verify_complete without acknowledging closure or sending Return.
        with tempfile.TemporaryDirectory() as tmp:
            unit_dir = Path(tmp)
            sup = wc.IsolatedPromptSupervisor(
                unit_dir=unit_dir,
                run_id="r3-b1-wait",
                prompt_actions=actions,
                display=":99",
                witness_timeout=0.2,
                action_timeout=0.2,
                dismiss_timeout=0.1,
            )
            (unit_dir / "pre-prompt-armed.txt").write_text("r3-b1-wait|OwnerPrompt\n", encoding="utf-8")
            with (
                patch.object(wc, "_dreamseeker_process_pids", return_value={7777}),
                patch.object(wc, "_query_matching_x11_windows", return_value=(["111"], "")),
            ):
                self.assertEqual(sup.poll(ds), "")
            (unit_dir / "pre-prompt-deleted.txt").write_text("r3-b1-wait|OwnerPrompt\n", encoding="utf-8")
            keys = []
            with (
                patch.object(wc, "_dreamseeker_process_pids", return_value={7777}),
                patch.object(
                    wc,
                    "_query_matching_x11_windows",
                    side_effect=lambda _e, t, owner_pids=None, **_k: (
                        self.assertEqual(owner_pids, {7777})
                        or ((["333"], "") if t == "OwnerPrompt" else (["222"], ""))
                    ),
                ),
                patch.object(wc, "_send_x11_key", side_effect=lambda *a, **k: (keys.append(a), (True, ""))[1]),
            ):
                err = sup.poll(ds)
            self.assertIn("wid 333; witnessed 111", err)
            self.assertFalse((unit_dir / "pre-prompt-closed.txt").exists())
            self.assertEqual(keys, [])

        for stage in ("before_followup", "at_complete"):
            with tempfile.TemporaryDirectory() as tmp:
                unit_dir = Path(tmp)
                sup = wc.IsolatedPromptSupervisor(
                    unit_dir=unit_dir,
                    run_id=f"r3-{stage}",
                    prompt_actions=actions,
                    display=":99",
                    witness_timeout=0.2,
                    action_timeout=0.2,
                    dismiss_timeout=0.1,
                )
                (unit_dir / "pre-prompt-armed.txt").write_text(f"r3-{stage}|OwnerPrompt\n", encoding="utf-8")
                with (
                    patch.object(wc, "_dreamseeker_process_pids", return_value={7777}),
                    patch.object(wc, "_query_matching_x11_windows", return_value=(["111"], "")),
                ):
                    self.assertEqual(sup.poll(ds), "")
                (unit_dir / "pre-prompt-deleted.txt").write_text(f"r3-{stage}|OwnerPrompt\n", encoding="utf-8")
                with (
                    patch.object(wc, "_dreamseeker_process_pids", return_value={7777}),
                    patch.object(wc, "_query_matching_x11_windows", return_value=([], "")),
                ):
                    self.assertEqual(sup.poll(ds), "")
                (unit_dir / "prompt-action-2.txt").write_text("return|FollowupPrompt\n", encoding="utf-8")
                keys = []
                closed_222 = {"v": False}

                def fake_q(_e, t, owner_pids=None, **_k):
                    self.assertEqual(owner_pids, {7777})
                    if t == "OwnerPrompt":
                        return (["333"], "") if stage == "before_followup" else ([], "")
                    return ([], "") if closed_222["v"] else (["222"], "")

                def fake_s(_e, wid, key, **_k):
                    keys.append((wid, key))
                    closed_222["v"] = True
                    return True, ""

                with (
                    patch.object(wc, "_dreamseeker_process_pids", return_value={7777}),
                    patch.object(wc, "_query_matching_x11_windows", side_effect=fake_q),
                    patch.object(wc, "_send_x11_key", side_effect=fake_s),
                ):
                    err_p = sup.poll(ds)
                if stage == "before_followup":
                    self.assertIn("wid 333; witnessed 111", err_p)
                    self.assertEqual(keys, [])
                else:
                    self.assertEqual(err_p, "")
                    self.assertEqual(keys, [("222", "Return")])
                    with (
                        patch.object(wc, "_dreamseeker_process_pids", return_value={7777}),
                        patch.object(wc, "_query_matching_x11_windows", return_value=(["333"], "")),
                    ):
                        err_c = sup.verify_complete(ds)
                    self.assertIn("wid 333; witnessed 111", err_c)

        # Blocking #2: prompt-action-2.txt appearing during wait_closed lookup fails immediately without
        # writing pre-prompt-closed.txt or dispatching Return.
        with tempfile.TemporaryDirectory() as tmp:
            unit_dir = Path(tmp)
            sup_r = wc.IsolatedPromptSupervisor(
                unit_dir=unit_dir,
                run_id="r3-b2",
                prompt_actions=actions,
                display=":99",
                witness_timeout=0.2,
                action_timeout=0.2,
                dismiss_timeout=0.2,
            )
            (unit_dir / "pre-prompt-armed.txt").write_text("r3-b2|OwnerPrompt\n", encoding="utf-8")
            with (
                patch.object(wc, "_dreamseeker_process_pids", return_value={7777}),
                patch.object(wc, "_query_matching_x11_windows", return_value=(["111"], "")),
            ):
                self.assertEqual(sup_r.poll(ds), "")
            (unit_dir / "pre-prompt-deleted.txt").write_text("r3-b2|OwnerPrompt\n", encoding="utf-8")
            keys_r = []

            def fake_q_race(_e, t, **_k):
                if t == "OwnerPrompt":
                    (unit_dir / "prompt-action-2.txt").write_text("return|FollowupPrompt\n", encoding="utf-8")
                    return ([], "")
                return (["222"], "")

            with (
                patch.object(wc, "_dreamseeker_process_pids", return_value={7777}),
                patch.object(wc, "_query_matching_x11_windows", side_effect=fake_q_race),
                patch.object(wc, "_send_x11_key", side_effect=lambda *a, **k: (keys_r.append(a), (True, ""))[1]),
            ):
                err_r = sup_r.poll(ds)
            self.assertIn("Out-of-order prompt marker: 'prompt-action-2.txt'", err_r)
            self.assertFalse((unit_dir / "pre-prompt-closed.txt").exists())
            self.assertEqual(sup_r.next_index, 1)
            self.assertEqual(keys_r, [])

        # Edge-case polish: strict disappearing-window stderr retry + contradictory rc=0 stderr rejection.
        hosted_bw = (
            "X Error of failed request:  BadWindow (invalid Window parameter)\n"
            "  Major opcode of failed request:  3 (X_GetWindowAttributes)\n"
            "  Resource id in failed request:  0xc00008\n"
            "  Serial number of failed request:  58\n"
            "  Current serial number in output stream:  59\n"
        )
        # Mixed BadWindow + unrelated error does NOT retry.
        mixed_calls = []
        with (
            patch.object(wc.shutil, "which", return_value="/usr/bin/xdotool"),
            patch.object(
                wc.subprocess,
                "run",
                side_effect=lambda cmd, **_kw: (
                    mixed_calls.append(cmd)
                    or MagicMock(returncode=1, stdout="", stderr=hosted_bw + "Error: Cannot read window list\n")
                ),
            ),
            patch.object(wc.time, "sleep") as sleep_m,
        ):
            wids_m, err_m = wc._query_matching_x11_windows({"DISPLAY": ":99"}, "DupPrompt")
        self.assertIsNone(wids_m)
        self.assertIn("Cannot read window list", err_m)
        self.assertEqual(len(mixed_calls), 1)
        self.assertEqual(sleep_m.call_count, 0)

        # Contradictory rc=0 with non-empty stderr and partial IDs in search is rejected.
        with (
            patch.object(wc.shutil, "which", return_value="/usr/bin/xdotool"),
            patch.object(
                wc.subprocess,
                "run",
                return_value=MagicMock(returncode=0, stdout="999\n", stderr="Error: Cannot read window list\n"),
            ),
            patch.object(wc.time, "sleep") as sleep_s0,
        ):
            wids_s0, err_s0 = wc._query_matching_x11_windows({"DISPLAY": ":99"}, "DupPrompt")
        self.assertIsNone(wids_s0)
        self.assertIn("xdotool search stderr error", err_s0)
        self.assertEqual(sleep_s0.call_count, 0)

        # Contradictory rc=0 with BadWindow on stderr in windowfocus is rejected without calling key.
        focus_calls = []
        with (
            patch.object(wc.shutil, "which", return_value="/usr/bin/xdotool"),
            patch.object(
                wc.subprocess,
                "run",
                side_effect=lambda cmd, **_kw: (
                    focus_calls.append(cmd) or MagicMock(returncode=0, stdout="", stderr=hosted_bw)
                ),
            ),
            patch.object(wc, "_query_matching_x11_windows", return_value=(["701"], "")),
        ):
            ok_f0, err_f0 = wc._send_x11_key(
                {"DISPLAY": ":99"}, "701", "Return", exact_title="DupPrompt", owner_pids={200}
            )
        self.assertFalse(ok_f0)
        self.assertIn("windowfocus stderr error", err_f0)
        self.assertEqual(len(focus_calls), 1)
        self.assertEqual(focus_calls[0][1], "windowfocus")

    def test_pr15_r4_reappearance_during_followup_discovery_and_subsequent_poll(self):
        wc_path = report.ROOT / "client" / "wine_client.py"
        spec = importlib.util.spec_from_file_location("wine_client_pr15_r4_fixes_test", wc_path)
        wc = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(wc)

        actions = [
            {
                "file": "pre-prompt-armed.txt",
                "action": "witness",
                "response_file": "pre-prompt-witnessed.txt",
                "title": "OwnerPrompt",
            },
            {
                "file": "pre-prompt-deleted.txt",
                "action": "wait_closed",
                "response_file": "pre-prompt-closed.txt",
                "title": "OwnerPrompt",
            },
            {
                "file": "prompt-action-2.txt",
                "action": "key",
                "key": "Return",
                "title": "FollowupPrompt",
            },
        ]

        def _make_x11_sim(windows_by_wid, on_search=None):
            key_calls = []

            def fake_run(cmd, **_kwargs):
                sub = cmd[1]
                if sub == "search":
                    pattern = cmd[-1]
                    if on_search is not None:
                        override = on_search(pattern, windows_by_wid)
                        if override is not None:
                            return override
                    matched = [
                        wid
                        for wid, (title, _pid) in sorted(windows_by_wid.items())
                        if f"^{wc.re.escape(title)}$" == pattern
                    ]
                    if not matched:
                        return MagicMock(returncode=1, stdout="", stderr="")
                    return MagicMock(returncode=0, stdout="\n".join(matched) + "\n", stderr="")
                if sub == "getwindowname":
                    wid = cmd[2]
                    if wid not in windows_by_wid:
                        return MagicMock(returncode=1, stdout="", stderr="No such window")
                    return MagicMock(returncode=0, stdout=windows_by_wid[wid][0] + "\n", stderr="")
                if sub == "getwindowpid":
                    wid = cmd[2]
                    if wid not in windows_by_wid:
                        return MagicMock(returncode=1, stdout="", stderr="No such window")
                    return MagicMock(returncode=0, stdout=f"{windows_by_wid[wid][1]}\n", stderr="")
                if sub == "windowfocus":
                    return MagicMock(returncode=0, stdout="", stderr="")
                if sub == "key":
                    key_calls.append(cmd)
                    windows_by_wid.pop(cmd[3], None)
                    return MagicMock(returncode=0, stdout="", stderr="")
                return MagicMock(returncode=1, stdout="", stderr=f"unexpected {cmd}")

            return fake_run, key_calls

        # (a) Exact R4 scenario: 333 appears during FollowupPrompt discovery -> fails before Return (0 key calls),
        #     and verify_complete() preserves error even after client quits and removes 333.
        with tempfile.TemporaryDirectory() as tmp:
            unit_dir = Path(tmp)
            sup = wc.IsolatedPromptSupervisor(
                unit_dir=unit_dir,
                run_id="r4-ci-333",
                prompt_actions=actions,
                display=":99",
                witness_timeout=0.3,
                action_timeout=0.5,
                dismiss_timeout=0.3,
            )
            ds = MagicMock(pid=7777)
            ds_alive = {"v": True}
            ds.poll.side_effect = lambda: None if ds_alive["v"] else 0
            windows = {"111": ("OwnerPrompt", 7777)}
            f_cnt = {"n": 0}

            def on_search_r4(pattern, wins):
                if pattern == "^FollowupPrompt$":
                    f_cnt["n"] += 1
                    if f_cnt["n"] == 1:
                        wins["333"] = ("OwnerPrompt", 7777)
                    elif f_cnt["n"] == 2:
                        wins["222"] = ("FollowupPrompt", 7777)
                return None

            fake_run, key_calls = _make_x11_sim(windows, on_search=on_search_r4)
            with (
                patch.object(wc.shutil, "which", return_value="/usr/bin/xdotool"),
                patch.object(wc.subprocess, "run", side_effect=fake_run),
                patch.object(
                    wc,
                    "_dreamseeker_process_pids",
                    side_effect=lambda *_a, **_k: {7777} if ds_alive["v"] else set(),
                ),
                patch.object(wc.time, "sleep", lambda _s: None),
            ):
                (unit_dir / "pre-prompt-armed.txt").write_text("r4-ci-333|OwnerPrompt\n", encoding="utf-8")
                self.assertEqual(sup.poll(ds), "")
                windows.pop("111")
                (unit_dir / "pre-prompt-deleted.txt").write_text("r4-ci-333|OwnerPrompt\n", encoding="utf-8")
                self.assertEqual(sup.poll(ds), "")
                (unit_dir / "prompt-action-2.txt").write_text("return|FollowupPrompt\n", encoding="utf-8")
                err_poll = sup.poll(ds)
                self.assertIn("wid 333; witnessed 111", err_poll)
                self.assertIn("before sending Return to 'FollowupPrompt'", err_poll)
                self.assertEqual(key_calls, [])
                windows.clear()
                ds_alive["v"] = False
                self.assertEqual(sup.verify_complete(ds), err_poll)
                self.assertEqual(key_calls, [])

        # (b) Pre-key lookup error fails before sending Return (0 key calls).
        with tempfile.TemporaryDirectory() as tmp:
            unit_dir = Path(tmp)
            sup_e = wc.IsolatedPromptSupervisor(
                unit_dir=unit_dir,
                run_id="r4-ci-err",
                prompt_actions=actions,
                display=":99",
                witness_timeout=0.3,
                action_timeout=0.5,
                dismiss_timeout=0.3,
            )
            ds = MagicMock(pid=7777)
            ds.poll.return_value = None
            windows = {"111": ("OwnerPrompt", 7777)}
            seen = {"f": False}

            def on_search_e(pattern, wins):
                if pattern == "^FollowupPrompt$":
                    wins["222"] = ("FollowupPrompt", 7777)
                    seen["f"] = True
                elif pattern == "^OwnerPrompt$" and seen["f"]:
                    return MagicMock(returncode=1, stdout="", stderr="Error: Can't open display: :99")
                return None

            fake_run_e, key_calls_e = _make_x11_sim(windows, on_search=on_search_e)
            with (
                patch.object(wc.shutil, "which", return_value="/usr/bin/xdotool"),
                patch.object(wc.subprocess, "run", side_effect=fake_run_e),
                patch.object(wc, "_dreamseeker_process_pids", return_value={7777}),
                patch.object(wc.time, "sleep", lambda _s: None),
            ):
                (unit_dir / "pre-prompt-armed.txt").write_text("r4-ci-err|OwnerPrompt\n", encoding="utf-8")
                self.assertEqual(sup_e.poll(ds), "")
                windows.pop("111")
                (unit_dir / "pre-prompt-deleted.txt").write_text("r4-ci-err|OwnerPrompt\n", encoding="utf-8")
                self.assertEqual(sup_e.poll(ds), "")
                (unit_dir / "prompt-action-2.txt").write_text("return|FollowupPrompt\n", encoding="utf-8")
                err_e = sup_e.poll(ds)
                self.assertIn("Can't open display", err_e)
                self.assertEqual(key_calls_e, [])

        # (c) Late reappearance on subsequent poll after FollowupPrompt closes is caught before client quits,
        #     and clean passing control succeeds.
        with tempfile.TemporaryDirectory() as tmp:
            unit_dir = Path(tmp)
            sup_l = wc.IsolatedPromptSupervisor(
                unit_dir=unit_dir,
                run_id="r4-ci-late",
                prompt_actions=actions,
                display=":99",
                witness_timeout=0.3,
                action_timeout=0.5,
                dismiss_timeout=0.3,
            )
            ds = MagicMock(pid=7777)
            ds_alive = {"v": True}
            ds.poll.side_effect = lambda: None if ds_alive["v"] else 0
            windows = {"111": ("OwnerPrompt", 7777)}
            fake_run_l, key_calls_l = _make_x11_sim(windows)
            with (
                patch.object(wc.shutil, "which", return_value="/usr/bin/xdotool"),
                patch.object(wc.subprocess, "run", side_effect=fake_run_l),
                patch.object(
                    wc,
                    "_dreamseeker_process_pids",
                    side_effect=lambda *_a, **_k: {7777} if ds_alive["v"] else set(),
                ),
                patch.object(wc.time, "sleep", lambda _s: None),
            ):
                (unit_dir / "pre-prompt-armed.txt").write_text("r4-ci-late|OwnerPrompt\n", encoding="utf-8")
                self.assertEqual(sup_l.poll(ds), "")
                windows.pop("111")
                (unit_dir / "pre-prompt-deleted.txt").write_text("r4-ci-late|OwnerPrompt\n", encoding="utf-8")
                self.assertEqual(sup_l.poll(ds), "")
                windows["222"] = ("FollowupPrompt", 7777)
                (unit_dir / "prompt-action-2.txt").write_text("return|FollowupPrompt\n", encoding="utf-8")
                self.assertEqual(sup_l.poll(ds), "")
                self.assertEqual(len(key_calls_l), 1)
                windows["333"] = ("OwnerPrompt", 7777)
                err_l = sup_l.poll(ds)
                self.assertIn("wid 333; witnessed 111", err_l)
                self.assertIn("during prompt supervision", err_l)
                windows.clear()
                ds_alive["v"] = False
                self.assertEqual(sup_l.verify_complete(ds), err_l)

        with tempfile.TemporaryDirectory() as tmp:
            unit_dir = Path(tmp)
            sup_ok = wc.IsolatedPromptSupervisor(
                unit_dir=unit_dir,
                run_id="r4-ci-ok",
                prompt_actions=actions,
                display=":99",
                witness_timeout=0.3,
                action_timeout=0.5,
                dismiss_timeout=0.3,
            )
            ds = MagicMock(pid=7777)
            ds.poll.return_value = None
            windows = {"111": ("OwnerPrompt", 7777), "999": ("OwnerPrompt", 9999)}
            fake_run_ok, key_calls_ok = _make_x11_sim(windows)
            with (
                patch.object(wc.shutil, "which", return_value="/usr/bin/xdotool"),
                patch.object(wc.subprocess, "run", side_effect=fake_run_ok),
                patch.object(wc, "_dreamseeker_process_pids", return_value={7777}),
                patch.object(wc.time, "sleep", lambda _s: None),
            ):
                (unit_dir / "pre-prompt-armed.txt").write_text("r4-ci-ok|OwnerPrompt\n", encoding="utf-8")
                self.assertEqual(sup_ok.poll(ds), "")
                windows.pop("111")
                (unit_dir / "pre-prompt-deleted.txt").write_text("r4-ci-ok|OwnerPrompt\n", encoding="utf-8")
                self.assertEqual(sup_ok.poll(ds), "")
                windows["222"] = ("FollowupPrompt", 7777)
                (unit_dir / "prompt-action-2.txt").write_text("return|FollowupPrompt\n", encoding="utf-8")
                self.assertEqual(sup_ok.poll(ds), "")
                self.assertEqual(len(key_calls_ok), 1)
                self.assertEqual(sup_ok.poll(ds), "")
                self.assertEqual(sup_ok.verify_complete(ds), "")

    def test_pr16_wave_suites_and_standalone_audit_raw_role_validation(self):
        wc_path = report.ROOT / "client" / "wine_client.py"
        spec = importlib.util.spec_from_file_location("wine_client_pr16_suites_test", wc_path)
        wc = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(wc)

        # 1. input_wave23 auto-enables --input-bridge, d3dcompiler, and 300s timeout.
        self.assertIn("input_wave23", wc.INPUT_BRIDGE_SUITES)
        self.assertIn("input_wave23", wc.D3DCOMPILER_SUITES)
        self.assertTrue(wc.needs_d3dcompiler("input_wave23"))
        overrides, _ = wc.resolve_wine_dll_overrides("input_wave23", None)
        self.assertIn("d3dcompiler_43=n,b", overrides)
        self.assertEqual(wc.effective_run_timeout(wc.parse_args(["--suite", "input_wave23"])), 300)
        self.assertEqual(wc.DEFAULT_SUITE_RUN_TIMEOUTS.get("skin_wave34"), 420)
        self.assertEqual(wc.effective_run_timeout(wc.parse_args(["--suite", "skin_wave34"])), 420)

        # 2. skin_wave34 and input_wave23 are required in both ci/matrix.py and ci/audit.py; browser stays optional.
        self.assertEqual(audit.REQUIRED_CLIENT_SUITES, matrix.REQUIRED_CLIENT_SUITES)
        self.assertIn("skin_wave34", matrix.REQUIRED_CLIENT_SUITES)
        self.assertIn("input_wave23", matrix.REQUIRED_CLIENT_SUITES)
        self.assertNotIn("browser", matrix.REQUIRED_CLIENT_SUITES)

        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            setup_fake_client_repo(root)
            (root / "report" / "reports.tsv").write_text(
                "2924046\twinget as json function has an odd return for strings\n"
                "64361\ttwo windows sound channels\n",
                encoding="utf-8",
            )
            shutil.copy2(report.ASSETS / "template.html", root / "report" / "template.html")
            for suite_name, cid in (
                ("skin_wave34", "client/skin/wave34/smoke"),
                ("input_wave23", "client/input/wave23/smoke"),
            ):
                (root / "client" / f"{suite_name}.dme").write_text(
                    '/proc/nt_client_register()\n'
                    f'    test("{cid}", /proc/check_{suite_name})\n'
                    f"/proc/check_{suite_name}()\n"
                    "    CHECK_EQ(1, 1)\n",
                    encoding="utf-8",
                )
            cases = report.client_catalog(root)
            log_dir = root / "results" / "client" / "wine"
            log_dir.mkdir(parents=True, exist_ok=True)
            prev_cwd = Path.cwd()
            try:
                os.chdir(root)
                with (
                    patch("ci.report.ROOT", root),
                    patch("ci.report.ASSETS", root / "report"),
                    patch("ci.report.client_catalog", return_value=cases),
                    patch("ci.report.lookup", return_value={}),
                    patch("ci.matrix.builds", side_effect=lambda *a, **kw: iter(["516.1693"])),
                ):
                    for suite_name, cid in (
                        ("skin_wave34", "client/skin/wave34/smoke"),
                        ("input_wave23", "client/input/wave23/smoke"),
                    ):
                        unavail = make_client_log(
                            "516.1693",
                            [(cid, "UNAVAILABLE", "missing runtime", ())],
                        )
                        p = log_dir / f"516.1693-{suite_name}.log"
                        p.write_text(unavail, encoding="utf-8")
                        out_c = io.StringIO()
                        with redirect_stdout(out_c):
                            self.assertEqual(
                                matrix.combine(full=False, client=True, client_suite=suite_name),
                                1,
                                out_c.getvalue(),
                            )
                        self.assertIn(f"{suite_name} suite is wholly unavailable", out_c.getvalue())
                        out_a = io.StringIO()
                        with redirect_stdout(out_a):
                            self.assertEqual(
                                audit.audit([p], [], False, client=True, client_suite=suite_name),
                                1,
                                out_a.getvalue(),
                            )
                        self.assertIn(f"Always skipped  {cid}", out_a.getvalue())
            finally:
                os.chdir(prev_cwd)

            # 3. Standalone ci/audit.py per-role raw archive validation (PR #15 R2 nonblocking finding):
            # Clean 7-A / 7-B split passes; malformed 8-A / 6-B split, wrong Role B build, and missing
            # Role B terminal pair all fail standalone audit even when the combined 14-check log is untouched!
            iso_dir = root / "client" / "isolated"
            iso_dir.mkdir(parents=True)
            cid2 = "client/sound/channel/two_windows"
            (iso_dir / "sound_two_windows.dme").write_text(
                '/proc/nt_w3_emit()\n'
                f'    test("{cid2}", /proc/test_w3_64361, 64361)\n'
                "/proc/test_w3_64361()\n"
                + "".join(f"    CHECK_EQ({i}, {i})\n" for i in range(1, 8)),
                encoding="utf-8",
            )
            (iso_dir / "manifest.json").write_text(
                json.dumps(
                    {
                        "schema_version": 1,
                        "units": [
                            {
                                "stem": "sound_two_windows",
                                "dme": "client/isolated/sound_two_windows.dme",
                                "family": "sound",
                                "mode": "two_windows",
                                "roles": ["A", "B"],
                                "expected_checks_per_role": 7,
                                "sound_null": True,
                            }
                        ],
                    },
                    indent=2,
                )
                + "\n",
                encoding="utf-8",
            )
            iso_cases = report.client_isolated_catalog(root)
            wine_dir = root / "results" / "client-isolated" / "wine"
            raw_dir = root / "results" / "client-isolated" / "raw-roles" / "516.1665"
            wine_dir.mkdir(parents=True)
            raw_dir.mkdir(parents=True)

            checks_7 = [f"CHECK {cid2} sound_two_windows.dme:{ln} PASS" for ln in range(4, 11)]

            def mk_log(ver, check_lines, include_terminal=True):
                lines = [
                    f"naptime  DM {ver}  DD {ver}  MS Windows",
                    *check_lines,
                    f"PASS {cid2}",
                    "1 passed  0 failed  0 errors  0 known  0 unexpected passes  0 skipped  0 unsupported  0 unavailable",
                    f"{len(check_lines)} checks  0 mismatches  0 exceptions",
                ]
                if include_terminal:
                    lines.extend(["RESULT PASS", "DONE"])
                return "\n".join(lines) + "\n"

            comb_path = wine_dir / "516.1665-sound_two_windows.log"
            comb_path.write_text(mk_log("516.1665", checks_7 + checks_7), encoding="utf-8")
            raw_a = raw_dir / "sound_two_windows-role-A.raw.txt"
            raw_b = raw_dir / "sound_two_windows-role-B.raw.txt"

            with (
                patch("ci.report.ROOT", root),
                patch("ci.report.client_isolated_catalog", return_value=iso_cases),
            ):
                # Clean 7-A / 7-B split passes standalone audit.
                raw_a.write_text("Guest logged in\n" + mk_log("516.1665", checks_7), encoding="utf-8")
                raw_b.write_text("Guest logged in\n" + mk_log("516.1665", checks_7), encoding="utf-8")
                out_ok = io.StringIO()
                with redirect_stdout(out_ok):
                    self.assertEqual(
                        audit.audit(
                            [comb_path], [], False, client=True, client_suite="sound_two_windows", client_isolated=True
                        ),
                        0,
                        out_ok.getvalue(),
                    )

                # Malformed 8-A / 6-B split (same concatenated 14 rows!) MUST fail standalone audit.
                raw_a.write_text(mk_log("516.1665", checks_7 + [checks_7[0]]), encoding="utf-8")
                raw_b.write_text(mk_log("516.1665", checks_7[1:]), encoding="utf-8")
                out_split = io.StringIO()
                with redirect_stdout(out_split):
                    self.assertEqual(
                        audit.audit(
                            [comb_path], [], False, client=True, client_suite="sound_two_windows", client_isolated=True
                        ),
                        1,
                        out_split.getvalue(),
                    )
                self.assertIn("Duplicate archived raw role site", out_split.getvalue())

                # Role B build mismatch (516.1693 vs 516.1665) MUST fail standalone audit.
                raw_a.write_text(mk_log("516.1665", checks_7), encoding="utf-8")
                raw_b.write_text(mk_log("516.1693", checks_7), encoding="utf-8")
                out_ver = io.StringIO()
                with redirect_stdout(out_ver):
                    self.assertEqual(
                        audit.audit(
                            [comb_path], [], False, client=True, client_suite="sound_two_windows", client_isolated=True
                        ),
                        1,
                        out_ver.getvalue(),
                    )
                self.assertIn("Archived raw role build mismatch", out_ver.getvalue())

                # Missing Role B terminal RESULT/DONE pair MUST fail standalone audit.
                raw_b.write_text(mk_log("516.1665", checks_7, include_terminal=False), encoding="utf-8")
                out_term = io.StringIO()
                with redirect_stdout(out_term):
                    self.assertEqual(
                        audit.audit(
                            [comb_path], [], False, client=True, client_suite="sound_two_windows", client_isolated=True
                        ),
                        1,
                        out_term.getvalue(),
                    )
                self.assertIn("Bad archived raw role terminal pair", out_term.getvalue())



class BrowserSplitSuitesTests(unittest.TestCase):
    def test_five_browser_suites_registered_with_300s_timeout_and_optional(self):
        wc_path = report.ROOT / "client" / "wine_client.py"
        spec = importlib.util.spec_from_file_location("wine_client_browser_split_test", wc_path)
        wc = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(wc)

        expected = ("browser", "browser_resources", "browser_assets", "browser_topic", "browser_api")
        for suite in expected:
            self.assertIn(suite, wc.BROWSER_SUITES)
            self.assertEqual(wc.DEFAULT_SUITE_RUN_TIMEOUTS.get(suite), 300)
            self.assertEqual(wc.effective_run_timeout(wc.parse_args(["--suite", suite])), 300)
            self.assertNotIn(suite, matrix.REQUIRED_CLIENT_SUITES)
            self.assertNotIn(suite, audit.REQUIRED_CLIENT_SUITES)

    def test_two_windows_serialized_client_startup_omitted_roles_and_failure_logs(self):
        wc_path = report.ROOT / "client" / "wine_client.py"
        spec = importlib.util.spec_from_file_location("wine_client_two_win_serial_test", wc_path)
        wc = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(wc)

        cid = "client/sound/channel/two_windows"
        done_tx = (
            "naptime  DM 516.1693  DD 516.1693  MS Windows\n"
            + "".join(f"CHECK {cid} sound_two_windows.dme:{244 + i} PASS\n" for i in range(7))
            + f"PASS {cid}\n"
            + "1 passed  0 failed  0 errors  0 known  0 unexpected passes  0 skipped  0 unsupported  0 unavailable\n"
            + "7 checks  0 mismatches  0 exceptions\n"
            + "RESULT PASS\n"
            + "DONE\n"
        )

        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)

            # 1. Role B's dreamseeker.exe MUST NOT spawn until Role A writes a matching run_id readiness marker;
            #    stale/mismatched run_id in role_A_ready_<run_id>.txt MUST be ignored!
            u1 = root / "serial_ok"
            u1.mkdir()
            t1 = root / "tmp_serial_ok"
            t1.mkdir()
            ports1 = iter([44101, 44102])
            events = []
            role_dirs = {}
            poll_state = {"a_ready_polls": 0, "b_spawned": False}

            def fake_serial_popen(cmd, **kwargs):
                rdir = Path(kwargs["cwd"])
                if "dd.exe" in cmd[1]:
                    r = wc.extract_param_value(cmd[cmd.index("-params") + 1], "role")
                    role_dirs[r] = rdir
                    (rdir / f"client-ready-{r}.txt").write_text(("44101" if r == "A" else "44102") + "\n", encoding="utf-8")
                    (rdir / f"sound_two_windows-role-{r}.log").write_text("Guest logged in\n", encoding="utf-8")
                    p = MagicMock(returncode=0)

                    def dd_poll(_r=r):
                        if not poll_state["b_spawned"]:
                            return None
                        (role_dirs[_r] / f"sound_two_windows-role-{_r}.log").write_text(done_tx, encoding="utf-8")
                        return 0

                    p.poll.side_effect = dd_poll
                    return p

                # dreamseeker.exe launch
                url = cmd[2]
                r = "A" if "44101" in url else "B"
                events.append(f"spawn_ds_{r}")
                if r == "A":
                    # Write a stale/mismatched run_id first; Role B must still wait!
                    (rdir / "role_A_ready_run-ser-1.txt").write_text("stale-old-run\n", encoding="utf-8")
                else:
                    # By the time Role B spawns, Role A's valid readiness marker must exist AND be synced to role_B!
                    self.assertEqual(
                        (role_dirs["A"] / "role_A_ready_run-ser-1.txt").read_text(encoding="utf-8").strip(),
                        "run-ser-1",
                    )
                    self.assertEqual(
                        (role_dirs["B"] / "role_A_ready_run-ser-1.txt").read_text(encoding="utf-8").strip(),
                        "run-ser-1",
                    )
                    poll_state["b_spawned"] = True
                    for k in ("A", "B"):
                        (role_dirs[k] / f"sound_two_windows-role-{k}.log").write_text(done_tx, encoding="utf-8")
                p = MagicMock(returncode=0)

                def ds_poll(_r=r):
                    if _r == "A" and not poll_state["b_spawned"]:
                        poll_state["a_ready_polls"] += 1
                        if poll_state["a_ready_polls"] == 1:
                            # Still mismatched on poll 1: Role B must NOT have spawned yet.
                            self.assertNotIn("spawn_ds_B", events)
                        elif poll_state["a_ready_polls"] == 2:
                            events.append("write_valid_A_ready")
                            (role_dirs["A"] / "role_A_ready_run-ser-1.txt").write_text(
                                "run-ser-1\n", encoding="utf-8"
                            )
                        return None
                    return 0 if poll_state["b_spawned"] else None

                p.poll.side_effect = ds_poll
                p.wait.return_value = 0
                return p

            with (
                patch.object(wc, "allocate_ephemeral_port", side_effect=lambda: next(ports1)),
                patch.object(wc.subprocess, "Popen", side_effect=fake_serial_popen),
                patch.object(wc, "terminate_process"),
                patch.object(wc, "capture_x11_window", return_value=False),
                patch.object(wc.time, "sleep", lambda _s: None),
            ):
                outs1, reason1, _ = wc.run_two_windows_isolated(
                    stem="sound_two_windows",
                    dmb_name="sound_two_windows.dmb",
                    unit_dir=u1,
                    roles=["A", "B"],
                    omitted_roles=[],
                    run_id="run-ser-1",
                    wine_path="/usr/bin/wine",
                    dd_exe="/byond/dd.exe",
                    ds_exe="/byond/dreamseeker.exe",
                    wine_env={},
                    display=":99",
                    base_params="",
                    client_timeout=45,
                    expected_build="516.1693",
                    tmp_path=t1,
                    x11_capture_png=t1 / "cap.png",
                    startup_timeout=2,
                    run_timeout=5,
                    use_alsa_null=True,
                )
            self.assertEqual(reason1, "")
            self.assertEqual(events, ["spawn_ds_A", "write_valid_A_ready", "spawn_ds_B"])
            self.assertEqual(set(outs1.keys()), {"A", "B"})

            # 2. omitted_roles (omitting A or B) launches ONLY the active role without blocking on readiness wait.
            for omit_r, active_r in (("A", "B"), ("B", "A")):
                uo = root / f"omit_{omit_r}"
                uo.mkdir()
                to = root / f"tmp_omit_{omit_r}"
                to.mkdir()
                spawned_roles = []

                def fake_omit_popen(cmd, _ar=active_r, **kwargs):
                    rdir = Path(kwargs["cwd"])
                    if "dd.exe" in cmd[1]:
                        r = wc.extract_param_value(cmd[cmd.index("-params") + 1], "role")
                        (rdir / f"client-ready-{r}.txt").write_text("44201\n", encoding="utf-8")
                        (rdir / f"sound_two_windows-role-{r}.log").write_text(done_tx, encoding="utf-8")
                        p = MagicMock(returncode=0)
                        p.poll.return_value = 0
                        return p
                    spawned_roles.append(_ar)
                    p = MagicMock(returncode=0)
                    p.poll.return_value = 0
                    p.wait.return_value = 0
                    return p

                with (
                    patch.object(wc, "allocate_ephemeral_port", return_value=44201),
                    patch.object(wc.subprocess, "Popen", side_effect=fake_omit_popen),
                    patch.object(wc, "terminate_process"),
                    patch.object(wc, "capture_x11_window", return_value=False),
                ):
                    outs_o, reason_o, _ = wc.run_two_windows_isolated(
                        stem="sound_two_windows",
                        dmb_name="sound_two_windows.dmb",
                        unit_dir=uo,
                        roles=["A", "B"],
                        omitted_roles=[omit_r],
                        run_id="run-omit-1",
                        wine_path="/usr/bin/wine",
                        dd_exe="/byond/dd.exe",
                        ds_exe="/byond/dreamseeker.exe",
                        wine_env={},
                        display=":99",
                        base_params="",
                        client_timeout=45,
                        expected_build="516.1693",
                        tmp_path=to,
                        x11_capture_png=to / "cap.png",
                        startup_timeout=2,
                        run_timeout=5,
                        use_alsa_null=True,
                    )
                self.assertEqual(reason_o, "")
                self.assertEqual(spawned_roles, [active_r])
                self.assertEqual(set(outs_o.keys()), {active_r})

            # 3. Early Role A exit during readiness wait aborts immediately BEFORE spawning Role B!
            ua = root / "early_a_wait"
            ua.mkdir()
            ta = root / "tmp_early_a_wait"
            ta.mkdir()
            ports_a = iter([44301, 44302])
            ds_spawned_a = []

            def fake_early_a_popen(cmd, **kwargs):
                rdir = Path(kwargs["cwd"])
                if "dd.exe" in cmd[1]:
                    r = wc.extract_param_value(cmd[cmd.index("-params") + 1], "role")
                    (rdir / f"client-ready-{r}.txt").write_text(("44301" if r == "A" else "44302") + "\n", encoding="utf-8")
                    (rdir / f"sound_two_windows-role-{r}.log").write_text("Guest logged in\n", encoding="utf-8")
                    p = MagicMock(returncode=0)
                    p.poll.return_value = None
                    return p
                ds_spawned_a.append(cmd[2])
                p = MagicMock(returncode=1)
                p.poll.return_value = 1
                return p

            with (
                patch.object(wc, "allocate_ephemeral_port", side_effect=lambda: next(ports_a)),
                patch.object(wc.subprocess, "Popen", side_effect=fake_early_a_popen),
                patch.object(wc, "terminate_process"),
                patch.object(wc, "capture_x11_window", return_value=False),
            ):
                _, reason_a, _ = wc.run_two_windows_isolated(
                    stem="sound_two_windows",
                    dmb_name="sound_two_windows.dmb",
                    unit_dir=ua,
                    roles=["A", "B"],
                    omitted_roles=[],
                    run_id="run-early-a",
                    wine_path="/usr/bin/wine",
                    dd_exe="/byond/dd.exe",
                    ds_exe="/byond/dreamseeker.exe",
                    wine_env={},
                    display=":99",
                    base_params="",
                    client_timeout=45,
                    expected_build="516.1693",
                    tmp_path=ta,
                    x11_capture_png=ta / "cap.png",
                    startup_timeout=2,
                    run_timeout=5,
                    use_alsa_null=True,
                )
            self.assertIn("role A dreamseeker.exe exited early (code 1)", reason_a)
            self.assertEqual(len(ds_spawned_a), 1)
            self.assertIn("44301", ds_spawned_a[0])

            # 4. Per-role DS logs (including empty logs) are preserved in failure artifacts!
            art_root = root / "artifacts"
            ds_a_log = t1 / "dreamseeker-role-A.log"
            ds_b_log = t1 / "dreamseeker-role-B.log"
            dd_a_log = t1 / "dd-role-A.stdout.log"
            dd_b_log = t1 / "dd-role-B.stdout.log"
            ds_a_log.write_text("ALSA role A diag\n", encoding="utf-8")
            ds_b_log.write_text("", encoding="utf-8")
            dd_a_log.write_text("dd A out\n", encoding="utf-8")
            dd_b_log.write_text("", encoding="utf-8")
            saved_dir = wc.save_failure_artifacts(
                art_root,
                "sound_two_windows",
                "516.1693",
                1,
                "role B missed readiness",
                "verbose=1&trace=1",
                "",
                root,
                root / "prefix",
                {
                    "dreamseeker-role-A.log": ds_a_log,
                    "dreamseeker-role-B.log": ds_b_log,
                    "dd-role-A.stdout.log": dd_a_log,
                    "dd-role-B.stdout.log": dd_b_log,
                },
            )
            self.assertEqual((saved_dir / "dreamseeker-role-A.log").read_text(encoding="utf-8"), "ALSA role A diag\n")
            self.assertTrue((saved_dir / "dreamseeker-role-B.log").is_file())
            self.assertEqual((saved_dir / "dd-role-A.stdout.log").read_text(encoding="utf-8"), "dd A out\n")
            self.assertTrue((saved_dir / "dd-role-B.stdout.log").is_file())

    def test_two_windows_readiness_gating_negative_controls_and_between_polls_sync(self):
        wc_path = report.ROOT / "client" / "wine_client.py"
        spec = importlib.util.spec_from_file_location("wine_client_two_win_gate_test", wc_path)
        wc = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(wc)

        cid = "client/sound/channel/two_windows"
        done_tx = (
            "naptime  DM 516.1693  DD 516.1693  MS Windows\n"
            + "".join(f"CHECK {cid} sound_two_windows.dme:{244 + i} PASS\n" for i in range(7))
            + f"PASS {cid}\n"
            + "1 passed  0 failed  0 errors  0 known  0 unexpected passes  0 skipped  0 unsupported  0 unavailable\n"
            + "7 checks  0 mismatches  0 exceptions\n"
            + "RESULT PASS\n"
            + "DONE\n"
        )

        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)

            # 1-4: missing, stale, daemon_exits, and copy_failed MUST ALL abort with a failure reason
            #      and MUST NEVER launch Role B!
            for scenario in ("missing", "stale", "daemon_exits", "copy_failed"):
                u_dir = root / f"gate_{scenario}"
                u_dir.mkdir()
                t_dir = root / f"tmp_{scenario}"
                t_dir.mkdir()
                ports = iter([45101, 45102])
                launched = []
                copy_attempts = []
                clock = {"now": 100.0}
                orig_atomic_write = wc._atomic_write_text

                def fake_sleep(dur, _clk=clock):
                    _clk["now"] += dur

                def fake_atomic_write(path, content, _sc=scenario, _ca=copy_attempts, _orig=orig_atomic_write):
                    p = Path(path)
                    if _sc == "copy_failed" and p.name == "role_A_ready_run-copy_failed.txt":
                        _ca.append(p)
                        raise OSError("simulated sync write failure")
                    return _orig(path, content)

                def fake_popen(cmd, _sc=scenario, _l=launched, **kwargs):
                    rdir = Path(kwargs["cwd"])
                    if "dd.exe" in cmd[1]:
                        r = wc.extract_param_value(cmd[cmd.index("-params") + 1], "role")
                        (rdir / f"client-ready-{r}.txt").write_text(
                            ("45101" if r == "A" else "45102") + "\n", encoding="utf-8"
                        )
                        (rdir / f"sound_two_windows-role-{r}.log").write_text("Guest logged in\n", encoding="utf-8")
                        p = MagicMock(returncode=0)
                        if _sc == "daemon_exits" and r == "A":
                            p.poll.return_value = 0
                        else:
                            p.poll.return_value = None
                        return p
                    r = "A" if "45101" in cmd[2] else "B"
                    _l.append(r)
                    if _sc == "stale" and r == "A":
                        (rdir / f"role_A_ready_run-{_sc}.txt").write_text("wrong-run-id\n", encoding="utf-8")
                    elif _sc == "copy_failed" and r == "A":
                        (rdir / f"role_A_ready_run-{_sc}.txt").write_text(f"run-{_sc}\n", encoding="utf-8")
                    p = MagicMock(returncode=0)
                    p.poll.return_value = None
                    return p

                with (
                    patch.object(wc, "allocate_ephemeral_port", side_effect=lambda: next(ports)),
                    patch.object(wc.subprocess, "Popen", side_effect=fake_popen),
                    patch.object(wc, "terminate_process"),
                    patch.object(wc, "capture_x11_window", return_value=False),
                    patch.object(wc.time, "monotonic", side_effect=lambda _c=clock: _c["now"]),
                    patch.object(wc.time, "sleep", side_effect=fake_sleep),
                    patch.object(wc, "_atomic_write_text", side_effect=fake_atomic_write),
                ):
                    _, reason, _ = wc.run_two_windows_isolated(
                        stem="sound_two_windows",
                        dmb_name="sound_two_windows.dmb",
                        unit_dir=u_dir,
                        roles=["A", "B"],
                        omitted_roles=[],
                        run_id=f"run-{scenario}",
                        wine_path="/usr/bin/wine",
                        dd_exe="/byond/dd.exe",
                        ds_exe="/byond/dreamseeker.exe",
                        wine_env={},
                        display=":99",
                        base_params="",
                        client_timeout=45,
                        expected_build="516.1693",
                        tmp_path=t_dir,
                        x11_capture_png=t_dir / "cap.png",
                        startup_timeout=2,
                        run_timeout=5,
                        use_alsa_null=True,
                        role_ready_timeout=0.15,
                    )
                self.assertEqual(launched, ["A"], f"{scenario}: Role B must NOT launch")
                self.assertTrue(reason, f"{scenario}: failure_reason must be set")
                if scenario == "daemon_exits":
                    self.assertIn("role A dd.exe exited (code 0) before writing valid", reason)
                elif scenario == "copy_failed":
                    self.assertEqual(
                        [(p.parent.name, p.name) for p in copy_attempts],
                        [("role_B", "role_A_ready_run-copy_failed.txt")],
                    )
                    self.assertIn(
                        "failed to sync valid role_A_ready_run-copy_failed.txt to role B",
                        reason,
                    )
                else:
                    self.assertIn(f"role A did not write valid role_A_ready_run-{scenario}.txt", reason)

            # 5: between_polls, daemon_poll_boundary & matching -> valid marker appearing during
            #    readiness sleep or Role A's daemon poll across the deadline MUST sync into role_B's
            #    directory BEFORE Role B spawns!
            for mode in ("between_polls", "daemon_poll_boundary", "matching"):
                u_dir = root / f"gate_{mode}"
                u_dir.mkdir()
                t_dir = root / f"tmp_{mode}"
                t_dir.mkdir()
                ports = iter([45201, 45202])
                launched = []
                b_had_marker = []
                rdirs = {}
                clock = {"now": 200.0}
                run_id = f"run-{mode}"
                trigger_hits = {"sleep": 0, "dd_poll": 0}
                b_launched = {"v": False}

                def fake_sleep_bp(dur, _m=mode, _l=launched, _rd=rdirs, _rid=run_id, _clk=clock, _th=trigger_hits):
                    _clk["now"] += dur
                    if _m == "between_polls" and _l == ["A"] and not (_rd["A"] / f"role_A_ready_{_rid}.txt").exists():
                        # Advance past deadline AND write valid marker during readiness-loop sleep!
                        _th["sleep"] += 1
                        _clk["now"] += 1.0
                        (_rd["A"] / f"role_A_ready_{_rid}.txt").write_text(_rid + "\n", encoding="utf-8")

                def fake_popen_bp(
                    cmd,
                    _m=mode,
                    _l=launched,
                    _bm=b_had_marker,
                    _rd=rdirs,
                    _rid=run_id,
                    _bl=b_launched,
                    _clk=clock,
                    _th=trigger_hits,
                    **kwargs,
                ):
                    rdir = Path(kwargs["cwd"])
                    if "dd.exe" in cmd[1]:
                        r = wc.extract_param_value(cmd[cmd.index("-params") + 1], "role")
                        _rd[r] = rdir
                        (rdir / f"client-ready-{r}.txt").write_text(
                            ("45201" if r == "A" else "45202") + "\n", encoding="utf-8"
                        )
                        (rdir / f"sound_two_windows-role-{r}.log").write_text("Guest logged in\n", encoding="utf-8")
                        p = MagicMock(returncode=0)

                        def dd_poll_bp(_r=r):
                            if _bl["v"]:
                                return 0
                            if (
                                _m == "daemon_poll_boundary"
                                and _r == "A"
                                and _l == ["A"]
                                and not (_rd["A"] / f"role_A_ready_{_rid}.txt").exists()
                            ):
                                _th["dd_poll"] += 1
                                _clk["now"] += 1.0
                                (_rd["A"] / f"role_A_ready_{_rid}.txt").write_text(_rid + "\n", encoding="utf-8")
                            return None

                        p.poll.side_effect = dd_poll_bp
                        return p
                    r = "A" if "45201" in cmd[2] else "B"
                    _l.append(r)
                    if r == "A" and _m == "matching":
                        (_rd["A"] / f"role_A_ready_{_rid}.txt").write_text(_rid + "\n", encoding="utf-8")
                    if r == "B":
                        synced = _rd["B"] / f"role_A_ready_{_rid}.txt"
                        _bm.append(
                            synced.is_file() and synced.read_text(encoding="utf-8").strip() == _rid
                        )
                        _bl["v"] = True
                        for k in ("A", "B"):
                            (_rd[k] / f"sound_two_windows-role-{k}.log").write_text(done_tx, encoding="utf-8")
                    p = MagicMock(returncode=0)
                    p.poll.side_effect = lambda: 0 if _bl["v"] else None
                    p.wait.return_value = 0
                    return p

                with (
                    patch.object(wc, "allocate_ephemeral_port", side_effect=lambda: next(ports)),
                    patch.object(wc.subprocess, "Popen", side_effect=fake_popen_bp),
                    patch.object(wc, "terminate_process"),
                    patch.object(wc, "capture_x11_window", return_value=False),
                    patch.object(wc.time, "monotonic", side_effect=lambda _c=clock: _c["now"]),
                    patch.object(wc.time, "sleep", side_effect=fake_sleep_bp),
                ):
                    outs, reason, _ = wc.run_two_windows_isolated(
                        stem="sound_two_windows",
                        dmb_name="sound_two_windows.dmb",
                        unit_dir=u_dir,
                        roles=["A", "B"],
                        omitted_roles=[],
                        run_id=run_id,
                        wine_path="/usr/bin/wine",
                        dd_exe="/byond/dd.exe",
                        ds_exe="/byond/dreamseeker.exe",
                        wine_env={},
                        display=":99",
                        base_params="",
                        client_timeout=45,
                        expected_build="516.1693",
                        tmp_path=t_dir,
                        x11_capture_png=t_dir / "cap.png",
                        startup_timeout=2,
                        run_timeout=5,
                        use_alsa_null=True,
                        role_ready_timeout=0.1,
                    )
                self.assertEqual(reason, "", mode)
                self.assertEqual(launched, ["A", "B"], mode)
                self.assertEqual(b_had_marker, [True], f"{mode}: Role B must see synced A marker at launch")
                self.assertEqual(set(outs.keys()), {"A", "B"})
                if mode == "between_polls":
                    self.assertEqual(trigger_hits["sleep"], 1)
                elif mode == "daemon_poll_boundary":
                    self.assertEqual(trigger_hits["dd_poll"], 1)


if __name__ == "__main__":
    unittest.main()
