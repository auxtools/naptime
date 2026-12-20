import io
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path
from unittest.mock import patch

from ci import audit


def trace_log(case_id, filename, count):
    checks = "".join(f"CHECK {case_id} {filename}:{i + 1} PASS\n" for i in range(count))
    return (
        "naptime  DM 516.1693  DD 516.1693  UNIX\n"
        f"{checks}"
        f"PASS {case_id}\n"
        "1 passed  0 failed  0 errors  0 known  0 unexpected passes  0 skipped  0 unsupported  0 unavailable\n"
        f"{count} checks  0 mismatches  0 exceptions\n"
        "RESULT PASS\n"
        "DONE\n"
    )


class AuditGeneratedTests(unittest.TestCase):
    def test_limits_generated_entries(self):
        self.assertEqual(audit.GENERATED["compiler/limits/overrides_initial"], ("variables.dm", 300))
        self.assertEqual(audit.GENERATED["compiler/limits/globals"], ("globals.dm", 512))

    def test_limits_generated_trace_audit(self):
        cases = {
            "compiler/limits/overrides_initial": ("variables.dm", 300),
            "compiler/limits/globals": ("globals.dm", 512),
        }
        for case_id, (filename, expected) in cases.items():
            with self.subTest(case_id=case_id), tempfile.TemporaryDirectory() as folder:
                log_path = Path(folder) / "limits.log"
                log_path.write_text(trace_log(case_id, filename, expected), encoding="utf-8")
                catalog = {case_id: dict(id=case_id, bugs=[])}
                with (
                    patch("ci.audit.read_sources", return_value=({}, {case_id}, set())),
                    patch("ci.audit.all_failure_rules", return_value={}),
                    patch("ci.report.catalog", return_value=catalog),
                ):
                    out = io.StringIO()
                    with redirect_stdout(out):
                        code = audit.audit([log_path], [], False)
                    self.assertEqual(code, 0, out.getvalue())

                    log_path.write_text(trace_log(case_id, filename, expected - 1), encoding="utf-8")
                    out = io.StringIO()
                    with redirect_stdout(out):
                        code = audit.audit([log_path], [], False)
                    self.assertEqual(code, 1)
                    self.assertIn(f"Missing generated checks  {case_id}", out.getvalue())
