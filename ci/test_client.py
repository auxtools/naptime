import importlib.util
from pathlib import Path
import unittest

from ci import audit, matrix, report


ROOT = Path(__file__).resolve().parents[1]


def _load_module(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


wine_client = _load_module("wine_client", ROOT / "client" / "wine_client.py")


class ClientSuiteContractTests(unittest.TestCase):
    def test_client_catalog_matches_required_suites(self):
        cases = report.client_catalog()
        suites = {c["suite"] for c in cases.values()}
        self.assertEqual(suites, {"skin", "rendering", "input", "session", "sound"})
        self.assertEqual(matrix.REQUIRED_CLIENT_SUITES, suites)
        self.assertEqual(audit.REQUIRED_CLIENT_SUITES, suites)
        self.assertGreater(len(cases), 50)

    def test_headless_catalog_is_independent_of_client(self):
        headless = report.catalog()
        self.assertEqual(len(headless), 1516)
        self.assertFalse(any(k.startswith("client/") for k in headless))

    def test_select_client_cases_prefix_and_exact(self):
        prefix = report.select_client_cases("client/skin/winget")
        self.assertEqual(set(prefix), {"client/skin/winget/json", "client/skin/winget/json_dm"})
        exact = report.select_client_cases("client/skin/winget/json", exact=True)
        self.assertEqual(set(exact), {"client/skin/winget/json"})
        self.assertEqual(report.select_client_suites("client/skin/winget"), ["skin"])

    def test_static_audit_finds_no_duplicate_targets_or_unknown_rules(self):
        sites, registered, duplicates, _, _ = audit._read_client_sources(ROOT)
        self.assertEqual(duplicates, set())
        self.assertEqual(registered, set(report.client_catalog()))
        self.assertGreater(len(sites), 0)
        rules = audit.all_failure_rules(ROOT, client=True)
        for case_id, count in rules.items():
            self.assertEqual(count, 1, f"Duplicate known_failures rule for {case_id}")
            self.assertIn(case_id, registered, f"Unknown known_failures rule for {case_id}")

    def test_reviewed_client_safety_skip(self):
        self.assertTrue(
            report.is_reviewed_client_skip(
                "client/input/macro/click_missing_args", "515.1645", "crashes Dream Seeker on 515.1645"
            )
        )
        self.assertFalse(
            report.is_reviewed_client_skip(
                "client/input/macro/click_missing_args", "515.1646", "crashes Dream Seeker on 515.1645"
            )
        )
        self.assertFalse(
            report.is_reviewed_client_skip("client/skin/round_trip", "515.1637", "arbitrary")
        )

    def test_client_bridges_import_cleanly(self):
        _load_module("capture_bridge", ROOT / "client" / "capture_bridge.py")
        _load_module("input_bridge", ROOT / "client" / "input_bridge.py")

    def test_evaluate_output_validates_pass_and_rejects_bad_transcripts(self):
        good = (
            "naptime  DM 516.1693  DD 516.1693  MS Windows\n"
            "CHECK client/skin/round_trip skin.dme:10 PASS\n"
            "PASS client/skin/round_trip  1/1\n"
            "1 passed  0 failed  0 errors  0 known  0 unexpected passes  0 skipped  0 unsupported  0 unavailable\n"
            "1 checks  0 mismatches  0 exceptions\n"
            "RESULT PASS\n"
            "DONE\n"
        )
        code, trimmed, err = wine_client.evaluate_output(good, "516.1693", verbose=True, trace=True)
        self.assertEqual((code, err), (0, ""))
        self.assertTrue(trimmed.startswith("naptime  DM 516.1693"))

        wrong_build = good.replace("516.1693", "515.1637")
        code, _, err = wine_client.evaluate_output(wrong_build, "516.1693", verbose=True, trace=True)
        self.assertEqual(code, 2)
        self.assertIn("expected build", err)

        diag = "naptime  DM 516.1693  DD 516.1693  MS Windows\nBUG: boom\nRESULT PASS\nDONE\n"
        code, _, err = wine_client.evaluate_output(diag, "516.1693")
        self.assertEqual(code, 2)
        self.assertIn("diagnostic", err)

        post_done_ok = good + "BUG: Sequence number 0001 expected but 0002 received\n"
        code, _, err = wine_client.evaluate_output(post_done_ok, "516.1693", verbose=True, trace=True)
        self.assertEqual((code, err), (0, ""))

    def test_matrix_client_builds_and_suites(self):
        b = list(matrix.builds("wine", full=False, client=True))
        self.assertIn("515.1637", b)
        self.assertIn(matrix.VERSIONS[-1], b)
        with self.assertRaises(ValueError):
            list(matrix.builds("linux", full=False, client=True))
        _, _, names = matrix.client_catalog_suites()
        self.assertEqual(names, ["input", "rendering", "session", "skin", "sound"])


if __name__ == "__main__":
    unittest.main()
