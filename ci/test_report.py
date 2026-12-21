import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from ci import report


def log(version, status="PASS", platform="linux", name="example", detail=""):
    system = "UNIX" if platform == "linux" else "MS Windows"
    verdict = status if status in ("FAIL", "ERROR") else "NEUTRAL" if status in (*report.NOT_RUN, "XPASS") else "PASS"
    counts = [int(key == status) for key in report.STATES]
    summary = ("{} passed  {} failed  {} errors  {} known  {} unexpected passes  {} skipped"
               "  {} unsupported  {} unavailable").format(*counts)
    text = (f"naptime  DM {version}  DD {version}  {system}\n"
            f"{status} {name}\n{detail}{summary}\nRESULT {verdict}\nDONE\n")
    return platform, version, text


class ReportTests(unittest.TestCase):
    cases = {name: dict(id=name, bugs=[]) for name in ("example", "other")}

    def test_registration_after_directive(self):
        case = '    test("demo", /proc/example)'
        with self.assertRaisesRegex(ValueError, "Registration after a directive"):
            report.registrations("#endif" + case, "demo.dm")
        self.assertEqual(report.registrations("#endif\n" + case, "demo.dm"), [("demo", "/proc/example", ")")])

    def test_shared_builds(self):
        runs = [log("516.1655"), log("516.1653"), log("516.1654", platform="wine")]
        data, code = report.assemble(self.cases, runs)
        self.assertEqual(code, 0)
        self.assertEqual(data["versions"], ["516.1653", "516.1654", "516.1655"])
        self.assertEqual(data["platforms"]["linux"]["missing"], ["516.1654"])
        self.assertEqual(data["platforms"]["linux"]["results"][0]["runs"], "p-p")
        self.assertEqual(data["platforms"]["wine"]["results"][0]["runs"], "-p-")

    @patch.dict("os.environ", GITHUB_REPOSITORY="example/naptime")
    def test_source_repository(self):
        data, _ = report.assemble(self.cases, [log("516.1692")])
        self.assertEqual(data["repository"], "example/naptime")

    @patch.dict("os.environ", GITHUB_REPOSITORY="")
    @patch("ci.report.subprocess.check_output")
    def test_local_repository(self, git):
        for url in ("https://github.com/example/naptime.git", "git@github.com:example/naptime"):
            git.return_value = url
            self.assertEqual(report.repository(), "example/naptime")
        git.return_value = "/home/example/naptime"
        self.assertEqual(report.repository(), "auxtools/naptime")

    def test_non_runs(self):
        logs = [log("516.1692", "UNSUPPORTED"), log("516.1692", "UNAVAILABLE", name="other")]
        data, code = report.assemble(self.cases, logs)
        self.assertEqual(code, 3)
        self.assertEqual([r["runs"] for r in data["platforms"]["linux"]["results"]], ["u", "a"])
        with self.assertRaisesRegex(ValueError, "inconsistent"):
            report.parse(logs[0][2].replace("1 unsupported", "0 unsupported"), "linux")
        old = log("516.1692", "SKIP")[2].replace("  0 unsupported  0 unavailable", "")
        self.assertEqual(report.parse(old, "linux")[1]["example"], ("s", ""))

    def test_outcomes(self):
        for status, state, code in [("FAIL", "f", 1), ("ERROR", "e", 2), ("XFAIL", "b", 0),
                                    ("XPASS", "x", 3), ("SKIP", "s", 3),
                                    ("UNSUPPORTED", "u", 0), ("UNAVAILABLE", "a", 0)]:
            detail = "  example.dm:4  x expected 1 got 0\n" if status == "XFAIL" else ""
            runs = [log("516.1692", status, detail=detail), log("516.1692", name="other")]
            data, result = report.assemble(self.cases, runs)
            self.assertEqual(result, code)
            self.assertEqual(data["platforms"]["linux"]["results"][0]["runs"], state)
        self.assertEqual(report.assemble(self.cases, [log("516.1692", "SKIP")])[1], 3)

    def test_defect_skip_in_run(self):
        for status, verdict in [("PASS", "NEUTRAL"), ("XFAIL", "NEUTRAL"), ("FAIL", "FAIL"), ("ERROR", "ERROR")]:
            with self.subTest(status=status):
                detail = "  example.dm:4  x expected 1 got 0\n" if status == "XFAIL" else ""
                platform, _, text = log("516.1692", status, detail=detail)
                text = text.replace("0 skipped", "1 skipped").replace("RESULT PASS", "RESULT " + verdict)
                text = text.replace("  UNIX\n", "  UNIX\nSKIP other  known crash\n")
                self.assertEqual(report.parse(text, platform)[1]["other"], ("s", "known crash"))
                with self.assertRaisesRegex(ValueError, "Wrong result"):
                    report.parse(text.replace("RESULT " + verdict, "RESULT PASS"), platform)

    def test_failure_details(self):
        for detail in ("", "  \n"):
            platform, _, text = log("516.1692", "XFAIL", detail=detail)
            with self.assertRaisesRegex(ValueError, "Missing failure details"):
                report.parse(text, platform)
        for status in ("PASS", "XPASS", *report.NOT_RUN):
            platform, _, text = log("516.1692", status, detail="  x expected 1 got 0\n")
            with self.assertRaisesRegex(ValueError, "Unexpected failure details"):
                report.parse(text, platform)

    def test_compiler_projects_shell_log(self):
        text = (
            "naptime  DM 516.1693\n"
            "PASS compiler/projects/xml_output\n"
            "UNAVAILABLE compiler/projects/linux_path  requires Linux\n"
            "ERROR compiler/projects/bad_skin  compiler timed out\n"
            "1 passed  0 failed  1 errors  0 known  0 unexpected passes  0 skipped  0 unsupported  1 unavailable\n"
            "RESULT ERROR\n"
            "DONE\n"
        )
        ver, rows = report.parse(text, "windows")
        self.assertEqual(ver, "516.1693")
        self.assertEqual(rows["compiler/projects/xml_output"], ("p", ""))
        self.assertEqual(rows["compiler/projects/linux_path"], ("a", "requires Linux"))
        self.assertEqual(rows["compiler/projects/bad_skin"], ("e", "compiler timed out"))

    def test_compiler_diagnostic(self):
        platform, _, text = log("516.1692", "XFAIL")
        text = text.replace("  DD 516.1692  UNIX", "").replace("XFAIL example", "XFAIL example  invalid expression")
        _, rows = report.parse(text, platform)
        self.assertEqual(rows["example"], ("b", "invalid expression"))

    def test_engine_error(self):
        platform, _, text = log("516.1692", name="lists/insert/memory")
        text = text.replace("PASS lists", "BUG: Out of memory.\nPASS lists")
        self.assertEqual(report.parse(text, platform)[1]["lists/insert/memory"], ("p", ""))
        for bad in (text.replace("lists/insert/memory", "other"),
                    text.replace("BUG:", "runtime error: bad ref\nBUG:")):
            with self.assertRaisesRegex(ValueError, "Unexpected engine error"):
                report.parse(bad, platform)

    def test_http_516_1664_engine_errors(self):
        detail = "  http.dme:71  islist(response) expected 1 got 0\n"
        # Single-status positive cases: 404, 204, 403
        for code, case in [("404", "http/status"), ("204", "http/status_204"), ("403", "http/status_403")]:
            with self.subTest(code=code):
                platform, _, text = log("516.1664", "XFAIL", name=case, detail=detail)
                text = text.replace("XFAIL ", f"BUG: Http error: HTTP server returned unexpected status: {code}\nXFAIL ")
                self.assertEqual(report.parse(text, platform)[1][case][0], "b")
        # Combined 404 + 204 + 403 positive case (with passing, trace, and unavailable siblings)
        combined = (
            "naptime  DM 516.1664  DD 516.1664  UNIX\n"
            "PASS http/post\n"
            "BUG: Http error: HTTP server returned unexpected status: 404\n"
            "CHECK http/status http.dme:71 FAIL\n"
            "XFAIL http/status\n" + detail +
            "BUG: Http error: HTTP server returned unexpected status: 204\n"
            "CHECK http/status_204 http.dme:174 FAIL\n"
            "XFAIL http/status_204\n" + detail +
            "BUG: Http error: HTTP server returned unexpected status: 403\n"
            "CHECK http/status_403 http.dme:181 FAIL\n"
            "XFAIL http/status_403\n" + detail +
            "UNAVAILABLE http/secure  requires test certificate\n"
            "1 passed  0 failed  0 errors  3 known  0 unexpected passes  0 skipped  0 unsupported  1 unavailable\n"
            "RESULT PASS\nDONE\n"
        )
        ver, rows = report.parse(combined, "linux")
        self.assertEqual(ver, "516.1664")
        for case in ("http/status", "http/status_204", "http/status_403"):
            self.assertEqual(rows[case][0], "b")
        # Negative controls: duplicate, swapped 204/403, missing 204, intervening result,
        # 500, 516.1665, extra runtime error, non-http case, wrong single-case code, passing with bug
        dup = combined.replace("status: 204", "status: 404")
        swapped = (combined
                   .replace("status: 204", "status: __TMP__")
                   .replace("status: 403", "status: 204")
                   .replace("status: __TMP__", "status: 403"))
        missing_204 = combined.replace("BUG: Http error: HTTP server returned unexpected status: 204\n", "")
        intervening = combined.replace(
            "BUG: Http error: HTTP server returned unexpected status: 404\n",
            "BUG: Http error: HTTP server returned unexpected status: 404\nPASS http/chunked\n",
        ).replace("1 passed", "2 passed")
        wrong_status = combined.replace("status: 403", "status: 500")
        wrong_build = combined.replace("516.1664", "516.1665")
        extra_runtime = combined.replace("PASS http/post\n", "PASS http/post\nruntime error: extra\n")
        non_http = combined.replace("PASS http/post", "PASS other/case")
        _, _, mismatch = log("516.1664", "XFAIL", name="http/status_204", detail=detail)
        mismatch = mismatch.replace("XFAIL ", "BUG: Http error: HTTP server returned unexpected status: 404\nXFAIL ")
        _, _, pass_with_bug = log("516.1664", "PASS", name="http/status")
        pass_with_bug = pass_with_bug.replace("PASS ", "BUG: Http error: HTTP server returned unexpected status: 404\nPASS ")
        for bad in (dup, swapped, missing_204, intervening, wrong_status, wrong_build, extra_runtime, non_http, mismatch, pass_with_bug):
            with self.assertRaisesRegex(ValueError, "Unexpected engine error"):
                report.parse(bad, "linux")
        # Missing all diagnostics on affected 516.1664 XFAILs must also be rejected
        for case in ("http/status", "http/status_204", "http/status_403"):
            with self.subTest(missing_single=case):
                platform, _, single_no_diag = log("516.1664", "XFAIL", name=case, detail=detail)
                with self.assertRaisesRegex(ValueError, "Missing expected HTTP diagnostic"):
                    report.parse(single_no_diag, platform)
        all_diags_removed = "\n".join(
            line for line in combined.splitlines()
            if not line.startswith("BUG: Http error:")
        ) + "\n"
        with self.assertRaisesRegex(ValueError, "Missing expected HTTP diagnostic"):
            report.parse(all_diags_removed, "linux")
        # Filtered 516.1664 HTTP run with zero affected XFAILs and zero diagnostics remains valid
        platform, _, no_xfail = log("516.1664", "PASS", name="http/get")
        self.assertEqual(report.parse(no_xfail, platform)[1]["http/get"][0], "p")

    def test_engine_error_before_header(self):
        _, _, text = log("516.1692")
        with self.assertRaisesRegex(ValueError, "BUG: Bad ref"):
            report.parse("startup banner\nBUG: Bad ref\n" + text, "linux")

    def test_bad_input(self):
        platform, version, text = log("516.1692")
        for bad in [text[:-6], text.replace("PASS example", ""), text.replace("1 passed", "2 passed"),
                    text.replace("RESULT PASS", "RESULT FAIL"), text.replace("DD 516.1692", "DD 516.1691")]:
            with self.assertRaises(ValueError):
                report.parse(bad, platform)
        with self.assertRaises(ValueError):
            report.assemble(self.cases, [log(version), log(version)])
        with self.assertRaises(ValueError):
            report.parse(text, "wine")

    def test_embedded_data(self):
        message = "é中 </script>"
        data, _ = report.assemble(self.cases, [log("516.1692", "FAIL", detail=f"  {message}\n")])
        with tempfile.TemporaryDirectory() as folder:
            html = Path(folder) / "report.html"
            raw = html.with_suffix(".json")
            report.write_report(data, html)
            report.write_report(data, raw)
            payload = html.read_text(encoding="utf-8").split('type="application/json">')[1].split("</script>")[0]
            self.assertEqual(json.loads(payload), json.loads(raw.read_text(encoding="utf-8")))
            self.assertEqual(json.loads(payload)["messages"], [message])

    def test_filtered_report_keeps_exact_match(self):
        cases = report.catalog()
        data, _ = report.assemble(cases, [log("516.1692", name="calls/arguments")])
        self.assertEqual(len(data["cases"]), 1)
        self.assertTrue(data["cases"][0]["exact"])
        self.assertNotIn("exact", cases["calls/arguments/optional"])

    def test_dm_report_id_extraction(self):
        self.assertEqual(report.dm_reports(")", "demo.dm"), [])
        self.assertEqual(report.dm_reports(", null)", "demo.dm"), [])
        self.assertEqual(report.dm_reports(", 63738)", "demo.dm"), ["63738"])
        self.assertEqual(report.dm_reports(", 195162)", "demo.dm"), ["195162"])
        self.assertEqual(report.dm_reports(", 2993781)", "demo.dm"), ["2993781"])
        self.assertEqual(report.dm_reports(", 12345678)", "demo.dm"), ["12345678"])
        self.assertEqual(
            report.dm_reports(", list(63738, 195162, 2993781))", "demo.dm"),
            ["63738", "195162", "2993781"],
        )
        # Must ignore numbers in later arguments and trailing comments
        self.assertEqual(
            report.dm_reports(', 63738, "fails after 65536 items (2999999)", "SKIP") // 123456', "demo.dm"),
            ["63738"],
        )
        self.assertEqual(
            report.dm_reports(', null, "requires 516.1652 (65536)", "SKIP")', "demo.dm"),
            [],
        )
        self.assertEqual(report.dm_reports(") // see 63738 and 2993781", "demo.dm"), [])
        for bad in (", 42)", ', "63738")', ", list(63738, 42))", ", 63738"):
            with self.assertRaises(ValueError):
                report.dm_reports(bad, "demo.dm")

    def test_shell_report_id_extraction(self):
        self.assertEqual(
            report.shell_reports("probe old_bug 1637 '1:error: near 65536' 63738", "probe", "diagnostics.sh"),
            ["63738"],
        )
        self.assertEqual(
            report.shell_reports('probe mid_bug 1681 "1:error: 15000ms" 195162 # 999999', "probe", "diagnostics.sh"),
            ["195162"],
        )
        self.assertEqual(
            report.shell_reports("probe multi 1637 '1:warning: #warn 65536' '63738 2993781'", "probe", "diagnostics.sh"),
            ["63738", "2993781"],
        )
        self.assertEqual(
            report.shell_reports("probe no_report 1637 '1:error: limit 65536'", "probe", "diagnostics.sh"),
            [],
        )
        self.assertEqual(
            report.shell_reports("select_case world/log 63738 || finish_checks", "select_case", "logging.sh"),
            ["63738"],
        )
        self.assertEqual(
            report.shell_reports("select_case world/log 195162||finish_checks", "select_case", "logging.sh"),
            ["195162"],
        )
        self.assertEqual(
            report.shell_reports("select_case world/log || finish_checks", "select_case", "logging.sh"),
            [],
        )
        self.assertEqual(
            report.shell_reports(
                'select_case compiler/projects/xml_output "1936045 1953312 2704045" && check_xml',
                "select_case",
                "compiler_projects.sh",
            ),
            ["1936045", "1953312", "2704045"],
        )
        self.assertEqual(
            report.shell_reports("probe sample 1637 '' '' 65536", "probe", "diagnostics.sh"),
            [],
        )
        self.assertEqual(
            report.shell_reports("select_case sample 195162 65536 || finish_checks", "select_case", "logging.sh"),
            ["195162"],
        )
        with self.assertRaises(ValueError):
            report.shell_reports("probe bad 1637 '' 42", "probe", "diagnostics.sh")

    def test_short_report_ids_in_assembled_report(self):
        cases = {
            "example": dict(id="example", suite="main", file="tests/example.dm#L1", refs=[], bugs=["63738", "195162"]),
        }
        fake_reports = {"63738": "Old 5-digit report", "195162": "6-digit report", "2993781": "Unused"}
        with patch("ci.report.lookup", return_value=fake_reports):
            data, code = report.assemble(cases, [log("516.1693")])
        self.assertEqual(code, 0)
        self.assertEqual(data["cases"][0]["bugs"], ["63738", "195162"])
        self.assertEqual(data["reports"], {"63738": "Old 5-digit report", "195162": "6-digit report"})

    def test_standalone_pilot_cases(self):
        cases = report.catalog()
        # 1. Simple expression case
        self.assertIn("standalone", cases["alist/subtract/self"])
        self.assertIn("/proc/test_alist_subtract_self()", cases["alist/subtract/self"]["standalone"])
        self.assertIn("items -= alias", cases["alist/subtract/self"]["standalone"])
        # 2. Small type / helper case
        self.assertIn("standalone", cases["text/article/gender"])
        self.assertIn("/datum/noun", cases["text/article/gender"]["standalone"])
        self.assertIn("/proc/test_text_article_gender()", cases["text/article/gender"]["standalone"])
        # 3. Fixture-heavy case must retain existing commands only (no standalone)
        self.assertNotIn("standalone", cases["peer/topic/params"])

    def test_standalone_rejects_directives_and_globals(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / "tests").mkdir()
            (root / "tests/bad_dir.dm").write_text(
                "/proc/bad_dir()\n#if DM_BUILD >= 1650\n    CHECK_EQ(1, 1)\n#endif\n",
                encoding="utf-8",
            )
            with self.assertRaisesRegex(ValueError, "Preprocessor directive"):
                report.build_standalone("bad/dir", "tests/bad_dir.dm#L1", {"proc": "/proc/bad_dir", "deps": ()}, root)
            (root / "tests/bad_dir_comment.dm").write_text(
                "/proc/bad_dir_comment()\n    CHECK_EQ(1, 1)\n#if DM_BUILD >= 1650\n// column-one comment\n    CHECK_EQ(2, 2)\n#endif\n",
                encoding="utf-8",
            )
            with self.assertRaisesRegex(ValueError, "Preprocessor directive"):
                report.build_standalone(
                    "bad/dir_comment",
                    "tests/bad_dir_comment.dm#L1",
                    {"proc": "/proc/bad_dir_comment", "deps": ()},
                    root,
                )
            (root / "tests/bad_dir_block_comment.dm").write_text(
                "/proc/bad_dir_block_comment()\n    CHECK_EQ(1, 1)\n#if DM_BUILD >= 1650\n/* multi-line\ncomment */\n    CHECK_EQ(2, 2)\n#endif\n",
                encoding="utf-8",
            )
            with self.assertRaisesRegex(ValueError, "Preprocessor directive"):
                report.build_standalone(
                    "bad/dir_block_comment",
                    "tests/bad_dir_block_comment.dm#L1",
                    {"proc": "/proc/bad_dir_block_comment", "deps": ()},
                    root,
                )
            (root / "tests/bad_col1_comment.dm").write_text(
                "/proc/bad_col1_comment()\n    CHECK_EQ(1, 1)\n// column-one comment before indented check\n    CHECK_EQ(2, 2)\n",
                encoding="utf-8",
            )
            with self.assertRaisesRegex(ValueError, "Ambiguous column-one comment"):
                report.build_standalone(
                    "bad/col1_comment",
                    "tests/bad_col1_comment.dm#L1",
                    {"proc": "/proc/bad_col1_comment", "deps": ()},
                    root,
                )
            (root / "tests/bad_dir_adjacent_comments.dm").write_text(
                "/proc/bad_dir_adjacent_comments()\n    CHECK_EQ(1, 1)\n#if DM_BUILD >= 1650\n/* a */ /* b */\n    CHECK_EQ(2, 2)\n#endif\n",
                encoding="utf-8",
            )
            with self.assertRaisesRegex(ValueError, "Preprocessor directive"):
                report.build_standalone(
                    "bad/dir_adjacent_comments",
                    "tests/bad_dir_adjacent_comments.dm#L1",
                    {"proc": "/proc/bad_dir_adjacent_comments", "deps": ()},
                    root,
                )
            (root / "tests/bad_comment_adjacent_comments.dm").write_text(
                "/proc/bad_comment_adjacent_comments()\n    CHECK_EQ(1, 1)\n// note\n/* a */ /* b */\n    CHECK_EQ(2, 2)\n",
                encoding="utf-8",
            )
            with self.assertRaisesRegex(ValueError, "Ambiguous column-one comment"):
                report.build_standalone(
                    "bad/comment_adjacent_comments",
                    "tests/bad_comment_adjacent_comments.dm#L1",
                    {"proc": "/proc/bad_comment_adjacent_comments", "deps": ()},
                    root,
                )
            (root / "tests/bad_dir_trailing_code.dm").write_text(
                "/proc/bad_dir_trailing_code()\n    CHECK_EQ(1, 1)\n#if DM_BUILD >= 1650\n/* a */ CHECK_EQ(2, 2)\n#endif\n",
                encoding="utf-8",
            )
            with self.assertRaisesRegex(ValueError, "Preprocessor directive"):
                report.build_standalone(
                    "bad/dir_trailing_code",
                    "tests/bad_dir_trailing_code.dm#L1",
                    {"proc": "/proc/bad_dir_trailing_code", "deps": ()},
                    root,
                )
            (root / "tests/bad_dir_nested_comment.dm").write_text(
                "/proc/bad_dir_nested_comment()\n    CHECK_EQ(1, 1)\n#if DM_BUILD >= 1650\n/* outer\n/* inner\n*/\n*/\n    CHECK_EQ(2, 2)\n#endif\n",
                encoding="utf-8",
            )
            with self.assertRaisesRegex(ValueError, "Preprocessor directive"):
                report.build_standalone(
                    "bad/dir_nested_comment",
                    "tests/bad_dir_nested_comment.dm#L1",
                    {"proc": "/proc/bad_dir_nested_comment", "deps": ()},
                    root,
                )
            (root / "tests/bad_nested_comment.dm").write_text(
                "/proc/bad_nested_comment()\n    CHECK_EQ(1, 1)\n/* outer\n/* inner\n*/\n*/\n    CHECK_EQ(2, 2)\n",
                encoding="utf-8",
            )
            with self.assertRaisesRegex(ValueError, "Ambiguous column-one comment"):
                report.build_standalone(
                    "bad/nested_comment",
                    "tests/bad_nested_comment.dm#L1",
                    {"proc": "/proc/bad_nested_comment", "deps": ()},
                    root,
                )
            (root / "tests/bad_dir_inline_block_comment.dm").write_text(
                "/proc/bad_dir_inline_block_comment()\n    CHECK_EQ(1, 1)\n#if DM_BUILD >= 1650 /* outer\ntext\n*/\n    CHECK_EQ(2, 2)\n#endif\n",
                encoding="utf-8",
            )
            with self.assertRaisesRegex(ValueError, "Preprocessor directive"):
                report.build_standalone(
                    "bad/dir_inline_block_comment",
                    "tests/bad_dir_inline_block_comment.dm#L1",
                    {"proc": "/proc/bad_dir_inline_block_comment", "deps": ()},
                    root,
                )
            (root / "tests/bad_dir_inline_block_comment_bare.dm").write_text(
                "/proc/bad_dir_inline_block_comment_bare()\n    CHECK_EQ(1, 1)\n#if DM_BUILD >= 1650 /* outer\ntext\n*/\n    CHECK_EQ(2, 2)\n",
                encoding="utf-8",
            )
            with self.assertRaisesRegex(ValueError, "Preprocessor directive"):
                report.build_standalone(
                    "bad/dir_inline_block_comment_bare",
                    "tests/bad_dir_inline_block_comment_bare.dm#L1",
                    {"proc": "/proc/bad_dir_inline_block_comment_bare", "deps": ()},
                    root,
                )
            (root / "tests/bad_disabled_decl.dm").write_text(
                '/proc/bad_disabled_decl()\n    CHECK_EQ(1, 1)\n#if 0\n/proc/old()\n    return\n#endif\n    CHECK_EQ("c" in items, 0)\n',
                encoding="utf-8",
            )
            with self.assertRaisesRegex(ValueError, "Preprocessor directive"):
                report.build_standalone(
                    "bad/disabled_decl",
                    "tests/bad_disabled_decl.dm#L1",
                    {"proc": "/proc/bad_disabled_decl", "deps": ()},
                    root,
                )
            (root / "tests/ok_commented_decl_in_body.dm").write_text(
                '/proc/ok_commented_decl_in_body()\n    CHECK_EQ(1, 1)\n    /* outer\n/* nested */\n/proc/old()\n*/\n    CHECK_EQ("c" in items, 0)\n/proc/after()\n    CHECK_EQ(9, 9)\n',
                encoding="utf-8",
            )
            commented_src = report.build_standalone(
                "ok/commented_decl",
                "tests/ok_commented_decl_in_body.dm#L1",
                {"proc": "/proc/ok_commented_decl_in_body", "deps": ()},
                root,
            )
            self.assertIn('CHECK_EQ("c" in items, 0)', commented_src)
            self.assertNotIn("CHECK_EQ(9, 9)", commented_src)
            (root / "tests/ok_multiline_string_decl.dm").write_text(
                '/proc/ok_multiline_string_decl()\n    var/s = {"\n/proc/old()\n"}\n    CHECK_EQ(length(s), 13)\n/proc/after()\n    CHECK_EQ(9, 9)\n',
                encoding="utf-8",
            )
            ml_src = report.build_standalone(
                "ok/multiline_string_decl",
                "tests/ok_multiline_string_decl.dm#L1",
                {"proc": "/proc/ok_multiline_string_decl", "deps": ()},
                root,
            )
            self.assertIn("CHECK_EQ(length(s), 13)", ml_src)
            self.assertNotIn("CHECK_EQ(9, 9)", ml_src)
            (root / "tests/ok_after_if_block_decl.dm").write_text(
                "/proc/ok_after_if_block_decl()\n    CHECK_EQ(1, 1)\n#if DM_VERSION >= 516\n/proc/other()\n    CHECK_EQ(2, 2)\n#endif\n/proc/third()\n    CHECK_EQ(3, 3)\n",
                encoding="utf-8",
            )
            after_if_src = report.build_standalone(
                "ok/after_if_block",
                "tests/ok_after_if_block_decl.dm#L1",
                {"proc": "/proc/ok_after_if_block_decl", "deps": ()},
                root,
            )
            self.assertIn("CHECK_EQ(1, 1)", after_if_src)
            self.assertNotIn("CHECK_EQ(2, 2)", after_if_src)
            (root / "tests/ok_after_endif_comment.dm").write_text(
                "#if DM_BUILD >= 1650\n/proc/ok_after_endif_comment()\n    CHECK_EQ(1, 1)\n#endif\n// next section\n/* a */ /* b */\n/* outer\n/* inner\n*/\n*/\n/proc/other()\n    CHECK_EQ(2, 2)\n",
                encoding="utf-8",
            )
            ok_source = report.build_standalone(
                "ok/after_endif",
                "tests/ok_after_endif_comment.dm#L2",
                {"proc": "/proc/ok_after_endif_comment", "deps": ()},
                root,
            )
            self.assertIn("CHECK_EQ(1, 1)", ok_source)
            self.assertNotIn("CHECK_EQ(2, 2)", ok_source)
            (root / "tests/bad_world.dm").write_text(
                "/proc/bad_world()\n    CHECK_EQ(world.maxx, 1)\n",
                encoding="utf-8",
            )
            with self.assertRaisesRegex(ValueError, "Disallowed global/world"):
                report.build_standalone("bad/world", "tests/bad_world.dm#L1", {"proc": "/proc/bad_world", "deps": ()}, root)

    def test_standalone_escaping_and_old_report_compat(self):
        tricky = 'world.log << "</script><!-- é \\a [thing] & 1 < 2 && 2 > 1"\n'
        cases = {
            "example": dict(id="example", suite="main", file="tests/example.dm#L1", refs=[], bugs=[], standalone=tricky),
            "legacy": dict(id="legacy", suite="main", file="tests/example.dm#L1", refs=[], bugs=[]),
        }
        data, _ = report.assemble(cases, [log("516.1693", name="example"), log("516.1693", name="legacy")])
        with tempfile.TemporaryDirectory() as folder:
            html = Path(folder) / "report.html"
            report.write_report(data, html)
            text = html.read_text(encoding="utf-8")
            payload = text.split('type="application/json">')[1].split("</script>")[0]
            self.assertNotIn("</script>", payload)
            parsed = json.loads(payload)
            by_id = {c["id"]: c for c in parsed["cases"]}
            self.assertEqual(by_id["example"]["standalone"], tricky)
            self.assertNotIn("standalone", by_id["legacy"])

    def test_links(self):
        cases = report.catalog()
        self.assertFalse(report.lookup("topics.tsv").keys() - cases.keys())
        for case in cases.values():
            self.assertTrue((report.ROOT / case["file"].split("#")[0]).is_file(), case["id"])
