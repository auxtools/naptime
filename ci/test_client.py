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
from unittest.mock import patch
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

                # Unexpected pass returns neutral (3) so gate flags it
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
                ):
                    self.assertEqual(matrix.combine(full=False, client=True), 3)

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

                # Required suite with UNSUPPORTED + remaining eligible rows UNAVAILABLE must also fail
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
            (["--interactive"], "Interactive client mode is not yet implemented"),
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
                    timeout=0.3,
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
        spec = importlib.util.spec_from_file_location("_naptime_test_wine_client_m2", wc_path)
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


if __name__ == "__main__":
    unittest.main()
