import json
import os
import shutil
import stat
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BASH = shutil.which("bash")


def _write_exec(path: Path, content: str) -> None:
    path.write_text(content, encoding="utf-8")
    path.chmod(path.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)


def _make_stub_compiler(path: Path, spec_path: Path) -> None:
    _write_exec(
        path,
        f"""#!{sys.executable}
import json, os, pathlib, sys
spec = json.loads(pathlib.Path({str(spec_path)!r}).read_text(encoding="utf-8"))
args = sys.argv[1:]
target = args[-1] if args else ""
stem = target[:-4] if target.endswith(".dme") else target
if target.endswith("control.dme"):
    pathlib.Path(target[:-4] + ".dmb").write_bytes(b"DMB")
    print(f"DM compiler version {{spec.get('control_version', '516.1693')}}")
    print(f"loading {{target}}")
    print(f"saving {{target[:-4]}}.dmb")
    print(f"{{target[:-4]}}.dmb - 0 errors, 0 warnings (0:01)")
    sys.exit(0)
counter_file = pathlib.Path({str(spec_path)!r} + ".count")
seq = int(counter_file.read_text()) if counter_file.exists() else 0
counter_file.write_text(str(seq + 1))
steps = spec.get("steps")
entry = steps[seq] if steps and seq < len(steps) else spec.get(target, spec.get("default", {{}}))
out = entry.get("out", "")
if out:
    sys.stdout.write(out)
    if not out.endswith("\\n"):
        sys.stdout.write("\\n")
for fname, data in entry.get("write_files", {{}}).items():
    pathlib.Path(fname).write_bytes(data.encode("latin1") if isinstance(data, str) else bytes(data))
for fname in entry.get("remove_files", []):
    p = pathlib.Path(fname)
    if p.exists():
        p.unlink()
sys.exit(entry.get("rc", 0))
""",
    )


def _make_stub_daemon(path: Path, spec_path: Path) -> None:
    _write_exec(
        path,
        f"""#!{sys.executable}
import json, pathlib, sys, time
spec = json.loads(pathlib.Path({str(spec_path)!r}).read_text(encoding="utf-8"))
if spec.get("wait_finished"):
    ready_file = spec.get("ready_file", "ready")
    ready_bytes = spec.get("ready_bytes", "32").encode("latin1")
    pathlib.Path(ready_file).write_bytes(ready_bytes)
    for _ in range(150):
        if pathlib.Path("finished").exists():
            break
        time.sleep(0.02)
if "stdout_bytes" in spec:
    sys.stdout.buffer.write(spec["stdout_bytes"].encode("latin1"))
    sys.stdout.buffer.flush()
for fname, data in spec.get("write_files", {{}}).items():
    pathlib.Path(fname).write_bytes(data.encode("latin1"))
sys.exit(spec.get("rc", 0))
""",
    )


@unittest.skipIf(sys.platform == "win32" or BASH is None, "requires POSIX bash")
class ShellMatcherTests(unittest.TestCase):
    def _run_suite(self, suite: str, case_filter: str, dm_spec: dict, dd_spec: dict | None = None, build: str = "516.1693"):
        with tempfile.TemporaryDirectory() as td:
            work = Path(td) / "work"
            shutil.copytree(ROOT / "isolated", work / "isolated")
            dm_json = Path(td) / "dm.json"
            dd_json = Path(td) / "dd.json"
            dm_spec = dict(dm_spec)
            dm_spec.setdefault("control_version", build)
            dm_json.write_text(json.dumps(dm_spec), encoding="utf-8")
            dd_json.write_text(json.dumps(dd_spec or {}), encoding="utf-8")
            stub_dm = Path(td) / "stub_dm"
            stub_dd = Path(td) / "stub_dd"
            _make_stub_compiler(stub_dm, dm_json)
            _make_stub_daemon(stub_dd, dd_json)
            driver = Path(td) / "driver.sh"
            driver.write_text(
                f"""set -eu
platform=linux
launcher=()
compiler=({str(stub_dm)!r})
daemon=({str(stub_dd)!r})
build={build!r}
filter={case_filter!r}
params="verbose=1&exact=1&"
PYTHON={sys.executable!r}
compile_world() {{
    timeout -k 2 "$2" "${{compiler[@]}}" "$1.dme" > build.log 2>&1 && [[ -s $1.dmb ]] || {{ cat build.log; exit 2; }}
}}
source isolated/{suite}.sh
""",
                encoding="utf-8",
            )
            proc = subprocess.run(
                [BASH, str(driver)],
                cwd=work,
                capture_output=True,
                text=True,
                timeout=30,
            )
            return proc.returncode, proc.stdout, proc.stderr

    def _case_status(self, stdout: str, case_id: str) -> str:
        for line in stdout.splitlines():
            parts = line.split()
            if len(parts) >= 2 and parts[1] == case_id:
                return parts[0]
        return f"MISSING({stdout!r})"

    def test_whole_log_rejects_unexpected_lines(self):
        # 1. diagnostics.sh: stray "other.dme does not exist." must FAIL
        dm_spec = {
            "w6a_empty_file_literal.dme": {
                "rc": 255,
                "out": (
                    "DM compiler version 516.1693\n"
                    "other.dme does not exist.\n"
                    "loading w6a_empty_file_literal.dme\n"
                    "w6a_empty_file_literal.dme:1:error: '': invalid file\n"
                    "w6a_empty_file_literal.dmb - 1 error, 0 warnings (0:01)\n"
                ),
            }
        }
        _, out, _ = self._run_suite("diagnostics", "compiler/diagnostic/w6a_empty_file_literal", dm_spec)
        self.assertEqual(self._case_status(out, "compiler/diagnostic/w6a_empty_file_literal"), "FAIL")

        # 2. w6a_full_paths_indent: stray line must FAIL
        dm_spec_fp = {
            "w6a_full_paths_indent.dme": {
                "rc": 255,
                "out": (
                    "DM compiler version 516.1693\n"
                    "other.dme does not exist.\n"
                    "loading w6a_full_paths_indent.dme\n"
                    "/tmp/x/w6a_full_paths_sub/bad_indent.dm:3:error: inconsistent indentation\n"
                    "/tmp/x/w6a_full_paths_sub/bad_indent.dm:4:error: inconsistent indentation\n"
                    "w6a_full_paths_indent.dmb - 2 errors, 0 warnings (0:01)\n"
                ),
            }
        }
        _, out, _ = self._run_suite("diagnostics", "compiler/diagnostic/w6a_full_paths_indent", dm_spec_fp)
        self.assertEqual(self._case_status(out, "compiler/diagnostic/w6a_full_paths_indent"), "FAIL")

        # 3. compiler_projects.sh w6b_map_removed_var: stray line before Failed to load map file must FAIL
        dm_map_bad = {
            "main.dme": {
                "rc": 255,
                "out": (
                    "DM compiler version 516.1693\n"
                    "other.dme does not exist.\n"
                    "loading main.dme\n"
                    "m.dmm:1:error: invalid variable name: removed_var\n"
                    "m.dmm:1:error: expected )\n"
                    "Failed to load map file rawjunk.\n"
                    "main.dmb - 2 errors, 0 warnings (0:01)\n"
                ),
            }
        }
        _, out, err = self._run_suite("compiler_projects", "compiler/projects/w6b_map_removed_var", dm_map_bad)
        self.assertEqual(err, "")
        self.assertEqual(self._case_status(out, "compiler/projects/w6b_map_removed_var"), "FAIL")

        # 4. compiler_projects.sh w6b_map_removed_var: legitimate Failed to load map file block PASSES with zero stderr
        dm_map_ok = {
            "main.dme": {
                "rc": 255,
                "out": (
                    "DM compiler version 516.1693\n"
                    "loading main.dme\n"
                    "m.dmm:1:error: invalid variable name: removed_var\n"
                    "m.dmm:1:error: expected )\n"
                    "Failed to load map file raw\nmultiline junk.\n"
                    "main.dmb - 2 errors, 0 warnings (0:01)\n"
                ),
            }
        }
        _, out, err = self._run_suite("compiler_projects", "compiler/projects/w6b_map_removed_var", dm_map_ok)
        self.assertEqual(err, "")
        self.assertEqual(self._case_status(out, "compiler/projects/w6b_map_removed_var"), "PASS")

        # 5. check_compiler_log_lines with allow_map_fail=1: zero awk warnings and rejects mainXdmb summary prefix
        dm_map_xdmb = {
            "main.dme": {
                "rc": 255,
                "out": (
                    "DM compiler version 516.1693\n"
                    "loading main.dme\n"
                    "m.dmm:1:error: invalid variable name: removed_var\n"
                    "m.dmm:1:error: expected )\n"
                    "Failed to load map file rawjunk.\n"
                    "mainXdmb - 2 errors, 0 warnings (0:01)\n"
                ),
            }
        }
        _, out, err = self._run_suite("compiler_projects", "compiler/projects/w6b_map_removed_var", dm_map_xdmb)
        self.assertEqual(err, "")
        self.assertEqual(self._case_status(out, "compiler/projects/w6b_map_removed_var"), "FAIL")

        with tempfile.TemporaryDirectory() as td:
            bad_log = Path(td) / "bad.log"
            bad_log.write_text(dm_map_xdmb["main.dme"]["out"], encoding="utf-8")
            good_log = Path(td) / "good.log"
            good_log.write_text(dm_map_ok["main.dme"]["out"], encoding="utf-8")
            p_bad = subprocess.run(
                [BASH, "-c", f'source {str(ROOT / "isolated/checks.sh")!r}; check_compiler_log_lines {str(bad_log)!r} main 0 "" 1'],
                capture_output=True,
                text=True,
                timeout=10,
            )
            self.assertEqual(p_bad.stderr, "")
            self.assertNotEqual(p_bad.returncode, 0)
            p_good = subprocess.run(
                [BASH, "-c", f'source {str(ROOT / "isolated/checks.sh")!r}; check_compiler_log_lines {str(good_log)!r} main 0 "" 1'],
                capture_output=True,
                text=True,
                timeout=10,
            )
            self.assertEqual(p_good.stderr, "")
            self.assertEqual(p_good.returncode, 0)

            # Non-UTF-8 bytes in map-failure excerpt under a UTF-8 locale must emit zero awk stderr
            utf8_env = dict(os.environ)
            utf8_env["LC_ALL"] = "C.UTF-8"
            raw_good = Path(td) / "raw_good.log"
            raw_good.write_bytes(
                b"DM compiler version 516.1693\n"
                b"loading main.dme\n"
                b"m.dmm:1:error: invalid variable name: removed_var\n"
                b"m.dmm:1:error: expected )\n"
                b"Failed to load map file \xff\xfe\x80.\n"
                b"main.dmb - 2 errors, 0 warnings (0:01)\n"
            )
            raw_bad = Path(td) / "raw_bad.log"
            raw_bad.write_bytes(
                b"DM compiler version 516.1693\n"
                b"loading main.dme\n"
                b"m.dmm:1:error: invalid variable name: removed_var\n"
                b"m.dmm:1:error: expected )\n"
                b"Failed to load map file \xff\xfe\x80.\n"
                b"mainXdmb - 2 errors, 0 warnings (0:01)\n"
            )
            p_raw_good = subprocess.run(
                [BASH, "-c", f'source {str(ROOT / "isolated/checks.sh")!r}; check_compiler_log_lines {str(raw_good)!r} main 0 "" 1'],
                env=utf8_env,
                capture_output=True,
                text=True,
                timeout=10,
            )
            self.assertEqual(p_raw_good.stderr, "")
            self.assertEqual(p_raw_good.returncode, 0)
            p_raw_bad = subprocess.run(
                [BASH, "-c", f'source {str(ROOT / "isolated/checks.sh")!r}; check_compiler_log_lines {str(raw_bad)!r} main 0 "" 1'],
                env=utf8_env,
                capture_output=True,
                text=True,
                timeout=10,
            )
            self.assertEqual(p_raw_bad.stderr, "")
            self.assertNotEqual(p_raw_bad.returncode, 0)

        # 6. Map-failure notice must not hide compiler notices (including foreign comment notes) inside or after the map line
        for map_injection in (
            "Failed to load map file m.dmm\nother.dme does not exist.\n",
            "Failed to load map file m.dmm.\nother.dme does not exist.\n",
            "Failed to load map file m.dmm\nDM compiler version 515.1637\n",
            "Failed to load map file raw\nother.dme:99: beginning of comment\nmultiline junk.\n",
        ):
            dm_map_inj = {
                "main.dme": {
                    "rc": 255,
                    "out": (
                        "DM compiler version 516.1693\n"
                        "loading main.dme\n"
                        "m.dmm:1:error: invalid variable name: removed_var\n"
                        "m.dmm:1:error: expected )\n"
                        + map_injection
                        + "main.dmb - 2 errors, 0 warnings (0:01)\n"
                    ),
                }
            }
            _, out, err = self._run_suite("compiler_projects", "compiler/projects/w6b_map_removed_var", dm_map_inj)
            self.assertEqual(err, "")
            self.assertEqual(self._case_status(out, "compiler/projects/w6b_map_removed_var"), "FAIL")

        # 6b. w6c_dmm_undef_key: valid multiline map excerpt PASSES, foreign comment note inside excerpt FAILS
        dm_dmm_ok = {
            "w6c_dmm_undef_key.dme": {
                "rc": 255,
                "out": (
                    "DM compiler version 516.1693\n"
                    "loading w6c_dmm_undef_key.dme\n"
                    'w6c_bad.dmm:5:error: undefined map symbol: "b"\n'
                    "Failed to load map file raw\nmultiline junk.\n"
                    "w6c_dmm_undef_key.dmb - 1 error, 0 warnings (0:01)\n"
                ),
            }
        }
        _, out, err = self._run_suite("diagnostics", "compiler/diagnostic/w6c_dmm_undef_key", dm_dmm_ok)
        self.assertEqual(err, "")
        self.assertEqual(self._case_status(out, "compiler/diagnostic/w6c_dmm_undef_key"), "PASS")

        dm_dmm_comment = {
            "w6c_dmm_undef_key.dme": {
                "rc": 255,
                "out": (
                    "DM compiler version 516.1693\n"
                    "loading w6c_dmm_undef_key.dme\n"
                    'w6c_bad.dmm:5:error: undefined map symbol: "b"\n'
                    "Failed to load map file raw\n"
                    "other.dme:99: beginning of comment\n"
                    "multiline junk.\n"
                    "w6c_dmm_undef_key.dmb - 1 error, 0 warnings (0:01)\n"
                ),
            }
        }
        _, out, err = self._run_suite("diagnostics", "compiler/diagnostic/w6c_dmm_undef_key", dm_dmm_comment)
        self.assertEqual(err, "")
        self.assertEqual(self._case_status(out, "compiler/diagnostic/w6c_dmm_undef_key"), "FAIL")

        # 7. Shared allowlist rejects foreign comment notes, conflicting banners, unrelated loads, and saves on rejected compiles
        for extra_line in (
            "other.dme:99: beginning of comment\n",
            "DM compiler version 515.1637\n",
            "loading other.dme\n",
            "loading other_w6a_empty_file_literal.dme\n",
            "saving w6a_empty_file_literal.dmb\n",
        ):
            dm_bad_meta = {
                "w6a_empty_file_literal.dme": {
                    "rc": 255,
                    "out": (
                        "DM compiler version 516.1693\n"
                        "loading w6a_empty_file_literal.dme\n"
                        + extra_line
                        + "w6a_empty_file_literal.dme:1:error: '': invalid file\n"
                        "w6a_empty_file_literal.dmb - 1 error, 0 warnings (0:01)\n"
                    ),
                }
            }
            _, out, err = self._run_suite("diagnostics", "compiler/diagnostic/w6a_empty_file_literal", dm_bad_meta)
            self.assertEqual(err, "")
            self.assertEqual(self._case_status(out, "compiler/diagnostic/w6a_empty_file_literal"), "FAIL")

        # 8. Legitimate fixture-scoped comment continuation passes on w6b_slashed_block_close XFAIL, foreign file fails
        dm_comment_ok = {
            "main.dme": {
                "rc": 255,
                "out": (
                    "DM compiler version 516.1693\n"
                    "loading main.dme\n"
                    "main.dme:6:error: end of file reached inside of comment\n"
                    "main.dme:2: beginning of comment\n"
                    "main.dmb - 1 error, 0 warnings (0:01)\n"
                ),
            }
        }
        _, out, err = self._run_suite("compiler_projects", "compiler/projects/w6b_slashed_block_close", dm_comment_ok)
        self.assertEqual(err, "")
        self.assertEqual(self._case_status(out, "compiler/projects/w6b_slashed_block_close"), "XFAIL")

        dm_comment_bad = {
            "main.dme": {
                "rc": 255,
                "out": dm_comment_ok["main.dme"]["out"].replace("main.dme:2:", "other.dme:2:"),
            }
        }
        _, out, err = self._run_suite("compiler_projects", "compiler/projects/w6b_slashed_block_close", dm_comment_bad)
        self.assertEqual(err, "")
        self.assertEqual(self._case_status(out, "compiler/projects/w6b_slashed_block_close"), "FAIL")

    def test_recovery_branches_reject_extra_warning_prefix_count_and_unrelated_error(self):
        # w6a_lentext_zero_args: extra unrelated warning, prefixed count, extra error -> FAIL; valid -> XPASS
        cases = [
            (
                "w6a_lentext_zero_args",
                255,
                {},
                (
                    "DM compiler version 516.1693\n"
                    "w6a_lentext_zero_args.dme:2:error: lentext: expected 1 argument\n"
                    "w6a_lentext_zero_args.dme:2:warning (unused_var): x: unused\n"
                    "w6a_lentext_zero_args.dmb - 1 error, 1 warning (0:01)\n"
                ),
                "FAIL",
            ),
            (
                "w6a_lentext_zero_args",
                255,
                {},
                (
                    "DM compiler version 516.1693\n"
                    "w6a_lentext_zero_args.dme:2:error: lentext: expected 1 argument\n"
                    "w6a_lentext_zero_args.dmb - 11 errors, 0 warnings (0:01)\n"
                ),
                "FAIL",
            ),
            (
                "w6a_lentext_zero_args",
                255,
                {},
                (
                    "DM compiler version 516.1693\n"
                    "w6a_lentext_zero_args.dme:2:error: lentext: expected 1 argument\n"
                    "error: unrelated\n"
                    "w6a_lentext_zero_args.dmb - 2 errors, 0 warnings (0:01)\n"
                ),
                "FAIL",
            ),
            (
                "w6a_lentext_zero_args",
                255,
                {},
                (
                    "DM compiler version 516.1693\n"
                    "w6a_lentext_zero_args.dme:2:error: lentext: expected 1 argument\n"
                    "w6a_lentext_zero_args.dme:2:warning (new_name): lentext: lentext is being phased out; replace with length\n"
                    "w6a_lentext_zero_args.dmb - 1 error, 1 warning (0:01)\n"
                ),
                "XPASS",
            ),
            (
                "w6a_set_indented_mid_proc",
                0,
                {"w6a_set_indented_mid_proc.dmb": "DMB"},
                (
                    "DM compiler version 516.1693\n"
                    "w6a_set_indented_mid_proc.dme:4:warning (set): misplaced set\n"
                    "w6a_set_indented_mid_proc.dme:5:warning (unused_var): extra\n"
                    "saving w6a_set_indented_mid_proc.dmb\n"
                    "w6a_set_indented_mid_proc.dmb - 0 errors, 2 warnings (0:01)\n"
                ),
                "FAIL",
            ),
            (
                "w6a_set_indented_mid_proc",
                0,
                {"w6a_set_indented_mid_proc.dmb": "DMB"},
                (
                    "DM compiler version 516.1693\n"
                    "w6a_set_indented_mid_proc.dme:99:warning (unused_var): offset: variable defined but not used\n"
                    "saving w6a_set_indented_mid_proc.dmb\n"
                    "w6a_set_indented_mid_proc.dmb - 0 errors, 1 warning (0:01)\n"
                ),
                "FAIL",
            ),
            (
                "w6a_set_indented_mid_proc",
                0,
                {"w6a_set_indented_mid_proc.dmb": "DMB"},
                (
                    "DM compiler version 516.1693\n"
                    "w6a_set_indented_mid_proc.dme:4:warning (set): misplaced set\n"
                    "saving w6a_set_indented_mid_proc.dmb\n"
                    "w6a_set_indented_mid_proc.dmb - 0 errors, 1 warning (0:01)\n"
                ),
                "XPASS",
            ),
            (
                "w6a_set_indented_mid_proc",
                0,
                {"w6a_set_indented_mid_proc.dmb": "DMB"},
                (
                    "DM compiler version 516.1693\n"
                    "w6a_set_indented_mid_proc.dme:4:warning (set): misplaced set\n"
                    "w6a_set_indented_mid_proc.dme:9:warning (set): misplaced set\n"
                    "w6a_set_indented_mid_proc.dme:14:warning (set): misplaced set\n"
                    "saving w6a_set_indented_mid_proc.dmb\n"
                    "w6a_set_indented_mid_proc.dmb - 0 errors, 3 warnings (0:01)\n"
                ),
                "XPASS",
            ),
            (
                "w6a_set_late_unindented",
                0,
                {"w6a_set_late_unindented.dmb": "DMB"},
                (
                    "DM compiler version 516.1693\n"
                    "w6a_set_late_unindented.dme:99:warning (unused_var): offset: variable defined but not used\n"
                    "saving w6a_set_late_unindented.dmb\n"
                    "w6a_set_late_unindented.dmb - 0 errors, 1 warning (0:01)\n"
                ),
                "FAIL",
            ),
            (
                "w6a_set_late_unindented",
                0,
                {"w6a_set_late_unindented.dmb": "DMB"},
                (
                    "DM compiler version 516.1693\n"
                    "w6a_set_late_unindented.dme:3:warning (set): misplaced set\n"
                    "saving w6a_set_late_unindented.dmb\n"
                    "w6a_set_late_unindented.dmb - 0 errors, 1 warning (0:01)\n"
                ),
                "XPASS",
            ),
            (
                "w6a_abs_label_proc_style",
                255,
                {},
                (
                    "DM compiler version 516.1693\n"
                    "w6a_abs_label_proc_style.dme:4:error: unrelated\n"
                    "w6a_abs_label_proc_style.dmb - 1 error, 0 warnings (0:01)\n"
                ),
                "FAIL",
            ),
            (
                "w6a_abs_label_proc_style",
                255,
                {},
                (
                    "DM compiler version 516.1693\n"
                    "w6a_abs_label_proc_style.dme:4:error: bad label\n"
                    "w6a_abs_label_proc_style.dme:5:warning (no_effect): extra\n"
                    "w6a_abs_label_proc_style.dmb - 1 error, 1 warning (0:01)\n"
                ),
                "FAIL",
            ),
            (
                "w6a_abs_label_proc_style",
                255,
                {},
                (
                    "DM compiler version 516.1693\n"
                    "w6a_abs_label_proc_style.dme:4:error: bad label\n"
                    "w6a_abs_label_proc_style.dme:2:warning (unused_var): v: variable defined but not used\n"
                    "w6a_abs_label_proc_style.dmb - 1 error, 1 warning (0:01)\n"
                ),
                "XPASS",
            ),
            (
                "w6a_goto_typepath",
                255,
                {},
                (
                    "DM compiler version 516.1693\n"
                    "w6a_goto_typepath.dme:2:error: unrelated\n"
                    "w6a_goto_typepath.dmb - 1 error, 0 warnings (0:01)\n"
                ),
                "FAIL",
            ),
            (
                "w6a_goto_typepath",
                255,
                {},
                (
                    "DM compiler version 516.1693\n"
                    "w6a_goto_typepath.dme:2:error: invalid goto\n"
                    "error: unrelated\n"
                    "w6a_goto_typepath.dmb - 2 errors, 0 warnings (0:01)\n"
                ),
                "FAIL",
            ),
            (
                "w6a_goto_typepath",
                255,
                {},
                (
                    "DM compiler version 516.1693\n"
                    "w6a_goto_typepath.dme:2:error: invalid goto\n"
                    "w6a_goto_typepath.dmb - 1 error, 0 warnings (0:01)\n"
                ),
                "XPASS",
            ),
            (
                "w6b_empty_if",
                0,
                {"w6b_empty_if.dmb": "DMB"},
                (
                    "DM compiler version 516.1693\n"
                    "w6b_empty_if.dme:2:warning (no_effect): unrelated\n"
                    "saving w6b_empty_if.dmb\n"
                    "w6b_empty_if.dmb - 0 errors, 1 warning (0:01)\n"
                ),
                "FAIL",
            ),
            (
                "w6b_empty_if",
                255,
                {},
                (
                    "DM compiler version 516.1693\n"
                    "w6b_empty_if.dme:2:error: unrelated\n"
                    "w6b_empty_if.dmb - 1 error, 0 warnings (0:01)\n"
                ),
                "FAIL",
            ),
            (
                "w6b_dup_param_default",
                255,
                {},
                (
                    "DM compiler version 516.1693\n"
                    "w6b_dup_param_default.dme:1:error: unrelated\n"
                    "w6b_dup_param_default.dmb - 1 error, 0 warnings (0:01)\n"
                ),
                "FAIL",
            ),
            (
                "w6a_lentext_zero_args",
                255,
                {},
                (
                    "DM compiler version 516.1693\n"
                    "w6a_lentext_zero_args.dme:2:error: lentext: unrelated\n"
                    "w6a_lentext_zero_args.dmb - 1 error, 0 warnings (0:01)\n"
                ),
                "FAIL",
            ),
        ]
        for fixture, rc, files, out_txt, expected in cases:
            with self.subTest(fixture=fixture, expected=expected):
                dm_spec = {f"{fixture}.dme": {"rc": rc, "write_files": files, "out": out_txt}}
                _, out, _ = self._run_suite("diagnostics", f"compiler/diagnostic/{fixture}", dm_spec)
                self.assertEqual(self._case_status(out, f"compiler/diagnostic/{fixture}"), expected)

    def test_keyword_type_path_rejection_strictness(self):
        # 1. Extra unrelated error with 2 errors summary -> FAIL
        bad_two = {
            "p.dme": {
                "rc": 255,
                "out": (
                    "DM compiler version 516.1693\n"
                    "p.dme:3:error: /obj/global: invalid type\n"
                    "p.dme:99:error: unrelated\n"
                    "p.dmb - 2 errors, 0 warnings (0:01)\n"
                ),
            }
        }
        _, out, _ = self._run_suite("compiler_projects", "compiler/projects/keyword_type_path_unsafe_calls", bad_two)
        self.assertEqual(self._case_status(out, "compiler/projects/keyword_type_path_unsafe_calls"), "FAIL")

        # 2. Two error lines with 1 error summary -> FAIL
        bad_mismatch = {
            "p.dme": {
                "rc": 255,
                "out": (
                    "DM compiler version 516.1693\n"
                    "p.dme:3:error: /obj/global: invalid type\n"
                    "p.dme:99:error: unrelated\n"
                    "p.dmb - 1 error, 0 warnings (0:01)\n"
                ),
            }
        }
        _, out, _ = self._run_suite("compiler_projects", "compiler/projects/keyword_type_path_unsafe_calls", bad_mismatch)
        self.assertEqual(self._case_status(out, "compiler/projects/keyword_type_path_unsafe_calls"), "FAIL")

        # 3. 11 errors summary -> FAIL
        bad_eleven = {
            "p.dme": {
                "rc": 255,
                "out": (
                    "DM compiler version 516.1693\n"
                    "p.dme:3:error: /obj/global: invalid type\n"
                    "p.dmb - 11 errors, 0 warnings (0:01)\n"
                ),
            }
        }
        _, out, _ = self._run_suite("compiler_projects", "compiler/projects/keyword_type_path_unsafe_calls", bad_eleven)
        self.assertEqual(self._case_status(out, "compiler/projects/keyword_type_path_unsafe_calls"), "FAIL")

        # 4. global_counter: undefined var -> FAIL
        bad_undef = {
            "p.dme": {
                "rc": 255,
                "out": (
                    "DM compiler version 516.1693\n"
                    "p.dme:3:error: global_counter: undefined var\n"
                    "p.dmb - 1 error, 0 warnings (0:01)\n"
                ),
            }
        }
        _, out, _ = self._run_suite("compiler_projects", "compiler/projects/keyword_type_path_unsafe_calls", bad_undef)
        self.assertEqual(self._case_status(out, "compiler/projects/keyword_type_path_unsafe_calls"), "FAIL")

        # 4b. Wrong keyword (/obj/static on global), unrelated type (/obj/other), and unrelated reason (/obj/global: unrelated) -> FAIL
        for bad_line in (
            "p.dme:3:error: /obj/static: invalid type path",
            "p.dme:3:error: /obj/other: invalid type path",
            "p.dme:3:error: /obj/global: unrelated",
        ):
            bad_kw = {
                "p.dme": {
                    "rc": 255,
                    "out": f"DM compiler version 516.1693\n{bad_line}\np.dmb - 1 error, 0 warnings (0:01)\n",
                }
            }
            _, out, _ = self._run_suite("compiler_projects", "compiler/projects/keyword_type_path_unsafe_calls", bad_kw)
            self.assertEqual(self._case_status(out, "compiler/projects/keyword_type_path_unsafe_calls"), "FAIL")

        # 5. Valid 1-error keyword rejection on all 6 shapes -> PASS
        steps = [
            {"rc": 255, "out": "DM compiler version 516.1693\np.dme:3:error: /obj/global: invalid type\np.dmb - 1 error, 0 warnings (0:01)\n"},
            {"rc": 255, "out": "DM compiler version 516.1693\np.dme:3:error: /obj/global: invalid type\np.dmb - 1 error, 0 warnings (0:01)\n"},
            {"rc": 255, "out": "DM compiler version 516.1693\np.dme:1:error: /obj/global: invalid type\np.dmb - 1 error, 0 warnings (0:01)\n"},
            {"rc": 255, "out": "DM compiler version 516.1693\np.dme:3:error: /obj/static: invalid type\np.dmb - 1 error, 0 warnings (0:01)\n"},
            {"rc": 255, "out": "DM compiler version 516.1693\np.dme:3:error: /obj/static: invalid type\np.dmb - 1 error, 0 warnings (0:01)\n"},
            {"rc": 255, "out": "DM compiler version 516.1693\np.dme:1:error: /obj/static: invalid type\np.dmb - 1 error, 0 warnings (0:01)\n"},
        ]
        _, out, _ = self._run_suite("compiler_projects", "compiler/projects/keyword_type_path_unsafe_calls", {"steps": steps})
        self.assertEqual(self._case_status(out, "compiler/projects/keyword_type_path_unsafe_calls"), "PASS")

    def test_xml_strict_structure_and_guards(self):
        valid_w6a_xml = (
            "loading w6a_xml_list_override.dme\n"
            '<?xml version="1.0" encoding="utf-8" ?>\n'
            "<dm><object>datum"
            "<object>xl_fresh<var>items<val><list>list"
            '<item>/atom</item><item>/atom/movable</item><item>"honk"<val>2</val></item><item>list</item>'
            "</list></val></var></object>"
            "<object>xl_base<var>items<val><list>list</list></val></var>"
            '<object>sub<var>items<val>/atom/atom/movable"honk"2</val></var></object>'
            "</object></object></dm>\n"
        )
        # Valid control -> XFAIL
        _, out, err = self._run_suite(
            "diagnostics",
            "compiler/diagnostic/w6a_xml_list_override",
            {"w6a_xml_list_override.dme": {"rc": 0, "out": valid_w6a_xml}},
        )
        self.assertEqual(err, "")
        self.assertEqual(self._case_status(out, "compiler/diagnostic/w6a_xml_list_override"), "XFAIL")

        # Empty <dm/> and <dm></dm> -> clean FAIL without traceback
        for empty_xml in ("loading w6a_xml_list_override.dme\n<dm/>\n", "loading w6a_xml_list_override.dme\n<dm></dm>\n"):
            _, out, err = self._run_suite(
                "diagnostics",
                "compiler/diagnostic/w6a_xml_list_override",
                {"w6a_xml_list_override.dme": {"rc": 0, "out": empty_xml}},
            )
            self.assertEqual(err, "")
            self.assertEqual(self._case_status(out, "compiler/diagnostic/w6a_xml_list_override"), "FAIL")

        # Duplicate <val>wrong</val>, malformed loading line, <item>BAD<list/></item> -> FAIL
        mutants = [
            valid_w6a_xml.replace('</val></var></object></object></object>', '</val><val>wrong</val></var></object></object></object>'),
            "loading foo.dme:99:error: unrelated\n" + valid_w6a_xml,
            valid_w6a_xml.replace("<item>list</item>", "<item>BAD<list/></item>"),
        ]
        for bad_xml in mutants:
            _, out, err = self._run_suite(
                "diagnostics",
                "compiler/diagnostic/w6a_xml_list_override",
                {"w6a_xml_list_override.dme": {"rc": 0, "out": bad_xml}},
            )
            self.assertEqual(err, "")
            self.assertEqual(self._case_status(out, "compiler/diagnostic/w6a_xml_list_override"), "FAIL")

        # xml_list_override: <val>"override_one""override_two"<junk/></val>, duplicate <val>, bad loading -> FAIL
        valid_ovr = (
            "loading xml_ovr.dme\n"
            '<?xml version="1.0" encoding="utf-8" ?>\n'
            "<dm><object>datum<object>x_parent"
            '<var>ordered<val><list>list<item>"first"</item><item>"second"</item></list></val></var>'
            '<object>child<var>ordered<val>"override_one""override_two"</val></var></object>'
            "</object></object></dm>\n"
        )
        _, out, _ = self._run_suite(
            "compiler_projects",
            "compiler/projects/xml_list_override",
            {"xml_ovr.dme": {"rc": 0, "out": valid_ovr}},
        )
        self.assertEqual(self._case_status(out, "compiler/projects/xml_list_override"), "XFAIL")

        for bad_ovr in (
            valid_ovr.replace('"override_one""override_two"', '"override_one""override_two"<junk/>'),
            valid_ovr.replace('"override_one""override_two"</val>', '"override_one""override_two"</val><val>wrong</val>'),
            "loading foo.dme:99:error: unrelated\n" + valid_ovr,
            "loading xml_ovr.dme\n<dm></dm>\n",
        ):
            _, out, err = self._run_suite(
                "compiler_projects",
                "compiler/projects/xml_list_override",
                {"xml_ovr.dme": {"rc": 0, "out": bad_ovr}},
            )
            self.assertEqual(err, "")
            self.assertEqual(self._case_status(out, "compiler/projects/xml_list_override"), "FAIL")

        # All 5 XML probes must reject loading other_<fixture>.dme while accepting directory prefixes
        valid_const_xml = (
            "loading w6a_xml_const_expr.dme\n"
            '<?xml version="1.0" encoding="utf-8" ?>\n'
            "<dm><var>xl_one<val>1</val></var><var>xl_two<val>2</val></var><var>xl_sum<val>xl_onexl_two</val></var></dm>\n"
        )
        valid_img_xml = (
            "loading w6a_xml_image_sub_global.dme\n"
            '<?xml version="1.0" encoding="utf-8" ?>\n'
            '<dm><var>xl_noslash<val>"ok2"</val></var><var>icon_state<val>"hrm"</val></var></dm>\n'
        )
        valid_suite_xml = (
            "loading xml_suite.dme\n"
            '<?xml version="1.0" encoding="utf-8" ?>\n'
            "<dm><object>datum<object>x_parent"
            '<var>txt_amp<val>"a &amp; b"</val></var>'
            '<var>txt_url<val>"http://example.com?x=1&amp;y=2&amp;z=3"</val></var>'
            '<var>txt_html<val>"&lt;b&gt;\\"q\\"&lt;/b&gt;"</val></var>'
            '<var>txt_quote<val>"Circuit Crate (\\"Ripley\\" APLU)"</val></var>'
            '<var>txt_slash<val>"a\\\\b"</val></var>'
            '<var>ordered<val><list>list<item>"first"</item><item>"second"</item></list></val></var>'
            '<var>assoc<val><list>list<item>"k1"<val>"v1"</val></item><item>"k2"<val>"v2"</val></item></list></val></var>'
            "</object></object></dm>\n"
        )
        xml_probes = [
            ("diagnostics", "compiler/diagnostic/w6a_xml_list_override", "w6a_xml_list_override", valid_w6a_xml, "XFAIL"),
            ("diagnostics", "compiler/diagnostic/w6a_xml_const_expr", "w6a_xml_const_expr", valid_const_xml, "XFAIL"),
            ("diagnostics", "compiler/diagnostic/w6a_xml_image_sub_global", "w6a_xml_image_sub_global", valid_img_xml, "XFAIL"),
            ("compiler_projects", "compiler/projects/xml_output", "xml_suite", valid_suite_xml, "PASS"),
            ("compiler_projects", "compiler/projects/xml_list_override", "xml_ovr", valid_ovr, "XFAIL"),
        ]
        for suite, case_id, fixture, valid_xml, ok_status in xml_probes:
            with self.subTest(xml_probe=case_id):
                bad_prefix = valid_xml.replace(f"loading {fixture}.dme", f"loading other_{fixture}.dme", 1)
                _, out, err = self._run_suite(suite, case_id, {f"{fixture}.dme": {"rc": 0, "out": bad_prefix}})
                self.assertEqual(err, "")
                self.assertEqual(self._case_status(out, case_id), "FAIL")

                good_dir = valid_xml.replace(f"loading {fixture}.dme", f"loading sub/{fixture}.dme", 1)
                _, out, err = self._run_suite(suite, case_id, {f"{fixture}.dme": {"rc": 0, "out": good_dir}})
                self.assertEqual(err, "")
                self.assertEqual(self._case_status(out, case_id), ok_status)

    def test_log_merge_newline_boundary_and_slashed_comment_marker(self):
        # 1. Missing trailing newline before naptime.log BUG:/runtime error:/OUT=wrong must FAIL
        dm_clean = {
            "main.dme": {
                "rc": 0,
                "write_files": {"main.dmb": "DMB"},
                "out": "DM compiler version 516.1693\nloading main.dme\nsaving main.dmb\nmain.dmb - 0 errors, 0 warnings (0:01)\n",
            }
        }
        for log_payload in ("BUG: hidden\n", "runtime error: hidden\n", "W6B_SPACE_TAB s=WRONG\n"):
            dd_spec = {
                "rc": 0,
                "stdout_bytes": "W6B_SPACE_TAB s=ABC",  # no trailing newline!
                "write_files": {"naptime.log": log_payload},
            }
            _, out, _ = self._run_suite("compiler_projects", "compiler/projects/w6b_extra_space_tab", dm_clean, dd_spec)
            self.assertEqual(self._case_status(out, "compiler/projects/w6b_extra_space_tab"), "FAIL")

        # 2. Valid control without trailing newline -> PASS
        dd_ok = {"rc": 0, "stdout_bytes": "W6B_SPACE_TAB s=ABC"}
        _, out, _ = self._run_suite("compiler_projects", "compiler/projects/w6b_extra_space_tab", dm_clean, dd_ok)
        self.assertEqual(self._case_status(out, "compiler/projects/w6b_extra_space_tab"), "PASS")

        # 3. Slashed-comment recovery: extra "W6B_AFTER_OK wrong" must FAIL; exact single line -> XPASS
        dd_dup = {"rc": 0, "stdout_bytes": "W6B_AFTER_OK\nW6B_AFTER_OK wrong\n"}
        _, out, _ = self._run_suite("compiler_projects", "compiler/projects/w6b_slashed_block_close", dm_clean, dd_dup)
        self.assertEqual(self._case_status(out, "compiler/projects/w6b_slashed_block_close"), "FAIL")

        dd_exact = {"rc": 0, "stdout_bytes": "W6B_AFTER_OK\n"}
        _, out, _ = self._run_suite("compiler_projects", "compiler/projects/w6b_slashed_block_close", dm_clean, dd_exact)
        self.assertEqual(self._case_status(out, "compiler/projects/w6b_slashed_block_close"), "XPASS")

        # 4. Timezone log merge newline boundary: BUG:/runtime error: on line 1 of naptime.log must abort with exit 2
        dm_tz = {
            "isolated/timezone.dme": {
                "rc": 0,
                "write_files": {"isolated/timezone.dmb": "DMB"},
                "out": "DM compiler version 516.1693\n",
            }
        }
        for tz_diag in ("BUG: hidden tz error\n", "runtime error: hidden tz error\n"):
            dd_tz = {
                "rc": 0,
                "stdout_bytes": "no-newline-banner",
                "write_files": {"naptime.log": tz_diag, "tz_probe_out.txt": "0\n"},
            }
            rc, _, err = self._run_suite("timezone", "", dm_tz, dd_tz)
            self.assertEqual(rc, 2)
            self.assertIn("unexpected daemon diagnostic", err)

        # 5. Timezone raw output file validation: embedded NUL or multiline junk must abort with exit 2
        for bad_raw, want_err in (
            ("0\x00\n", "embedded NUL byte"),
            ("0\n1\n", "multiple lines"),
            ("0\njunk\n", "multiple lines"),
            ("0\n1", "trailing text after newline"),
        ):
            dd_tz_bad = {
                "rc": 0,
                "stdout_bytes": "ok\n",
                "write_files": {"tz_probe_out.txt": bad_raw},
            }
            rc, _, err = self._run_suite("timezone", "", dm_tz, dd_tz_bad)
            self.assertEqual(rc, 2)
            self.assertIn(want_err, err)

    def test_lock_tests_filename_artifact_readiness_and_skin_recovery(self):
        # 1. w6b_locked_new_dmi: notmain.rsc -> FAIL
        dm_dmi_notmain = {
            "steps": [
                {"rc": 0, "write_files": {"main.dmb": "INIT_DMB", "main.rsc": "base.dmi"}, "out": "DM compiler version 516.1693\nsaving main.dmb\nmain.dmb - 0 errors, 0 warnings (0:01)\n"},
                {"rc": 255, "out": "DM compiler version 516.1693\nBUG: The file notmain.rsc is locked up!\nmain.dme:14:error: 'pie.dmi': cannot find file\nmain.dmb - 1 error, 0 warnings (0:01)\n"},
            ]
        }
        dd_dmi = {"rc": 0, "wait_finished": True, "ready_bytes": "32\n"}
        _, out, _ = self._run_suite("compiler_projects", "compiler/projects/w6b_locked_new_dmi", dm_dmi_notmain, dd_dmi)
        self.assertEqual(self._case_status(out, "compiler/projects/w6b_locked_new_dmi"), "FAIL")

        # 2. w6b_locked_new_dmi: readiness "3\n2" -> ERROR
        dd_dmi_nl = {"rc": 0, "wait_finished": True, "ready_bytes": "3\n2\n"}
        _, out, _ = self._run_suite("compiler_projects", "compiler/projects/w6b_locked_new_dmi", dm_dmi_notmain, dd_dmi_nl)
        self.assertEqual(self._case_status(out, "compiler/projects/w6b_locked_new_dmi"), "ERROR")

        # 3. w6b_locked_new_dmi: locked step overwrites main.dmb -> FAIL
        dm_dmi_overwrite = {
            "steps": [
                {"rc": 0, "write_files": {"main.dmb": "INIT_DMB", "main.rsc": "base.dmi"}, "out": "DM compiler version 516.1693\nsaving main.dmb\nmain.dmb - 0 errors, 0 warnings (0:01)\n"},
                {"rc": 255, "write_files": {"main.dmb": "REPLACED_DMB"}, "out": "DM compiler version 516.1693\nBUG: The file main.rsc is locked up!\nmain.dme:14:error: 'pie.dmi': cannot find file\nmain.dmb - 1 error, 0 warnings (0:01)\n"},
            ]
        }
        _, out, _ = self._run_suite("compiler_projects", "compiler/projects/w6b_locked_new_dmi", dm_dmi_overwrite, dd_dmi)
        self.assertEqual(self._case_status(out, "compiler/projects/w6b_locked_new_dmi"), "FAIL")

        # 3b. w6b_locked_new_dmi: deleted or truncated 0-byte main.dmb -> FAIL
        for dmi_mut in ({"remove_files": ["main.dmb"]}, {"write_files": {"main.dmb": ""}}):
            dm_dmi_missing = {
                "steps": [
                    {"rc": 0, "write_files": {"main.dmb": "INIT_DMB", "main.rsc": "base.dmi"}, "out": "DM compiler version 516.1693\nsaving main.dmb\nmain.dmb - 0 errors, 0 warnings (0:01)\n"},
                    {"rc": 255, **dmi_mut, "out": "DM compiler version 516.1693\nBUG: The file main.rsc is locked up!\nmain.dme:14:error: 'pie.dmi': cannot find file\nmain.dmb - 1 error, 0 warnings (0:01)\n"},
                ]
            }
            _, out, _ = self._run_suite("compiler_projects", "compiler/projects/w6b_locked_new_dmi", dm_dmi_missing, dd_dmi)
            self.assertEqual(self._case_status(out, "compiler/projects/w6b_locked_new_dmi"), "FAIL")

        # 4. w6b_locked_new_dmi: valid control -> PASS
        dm_dmi_ok = {
            "steps": [
                {"rc": 0, "write_files": {"main.dmb": "INIT_DMB", "main.rsc": "base.dmi"}, "out": "DM compiler version 516.1693\nsaving main.dmb\nmain.dmb - 0 errors, 0 warnings (0:01)\n"},
                {"rc": 255, "out": "DM compiler version 516.1693\nBUG: The file main.rsc is locked up!\nmain.dme:14:error: 'pie.dmi': cannot find file\nmain.dmb - 1 error, 0 warnings (0:01)\n"},
                {"rc": 0, "write_files": {"main.dmb": "NEW_DMB", "main.rsc": "base.dmi pie.dmi"}, "out": "DM compiler version 516.1693\nsaving main.dmb\nmain.dmb - 0 errors, 0 warnings (0:01)\n"},
                {"rc": 255, "out": "DM compiler version 516.1693\nctrl.dme:2:error: 'missing_pie.dmi': cannot find file\nctrl.dmb - 1 error, 0 warnings (0:01)\n"},
            ]
        }
        _, out, _ = self._run_suite("compiler_projects", "compiler/projects/w6b_locked_new_dmi", dm_dmi_ok, dd_dmi)
        self.assertEqual(self._case_status(out, "compiler/projects/w6b_locked_new_dmi"), "PASS")

        # 5. w6b_locked_skin: claiming saving main.dmb without replacing main.dmb -> FAIL
        dd_skin = {"rc": 0, "wait_finished": True, "ready_bytes": "ok\n"}
        dm_skin_no_replace = {
            "steps": [
                {"rc": 0, "write_files": {"main.dmb": "INIT_DMB", "main.rsc": "640x480"}, "out": "DM compiler version 516.1693\nsaving main.dmb\nmain.dmb - 0 errors, 0 warnings (0:01)\n"},
                {"rc": 0, "out": "DM compiler version 516.1693\nBUG: The file main.rsc is locked up!\nskin.dmf: cannot find file\nsaving main.dmb\nmain.dmb - 0 errors, 0 warnings (0:01)\n"},
                {"rc": 0, "write_files": {"main.dmb": "NEW_DMB", "main.rsc": "800x600"}, "out": "DM compiler version 516.1693\nsaving main.dmb\nmain.dmb - 0 errors, 0 warnings (0:01)\n"},
            ]
        }
        _, out, _ = self._run_suite("compiler_projects", "compiler/projects/w6b_locked_skin", dm_skin_no_replace, dd_skin)
        self.assertEqual(self._case_status(out, "compiler/projects/w6b_locked_skin"), "FAIL")

        # 6. w6b_locked_skin: recovery with extra unrelated error -> FAIL
        dm_skin_extra_err = {
            "steps": [
                {"rc": 0, "write_files": {"main.dmb": "INIT_DMB", "main.rsc": "640x480"}, "out": "DM compiler version 516.1693\nsaving main.dmb\nmain.dmb - 0 errors, 0 warnings (0:01)\n"},
                {"rc": 255, "out": "DM compiler version 516.1693\nBUG: The file main.rsc is locked up!\nskin.dmf: cannot find file\nerror: unrelated\nmain.dmb - 2 errors, 0 warnings (0:01)\n"},
                {"rc": 0, "write_files": {"main.dmb": "NEW_DMB", "main.rsc": "800x600"}, "out": "DM compiler version 516.1693\nsaving main.dmb\nmain.dmb - 0 errors, 0 warnings (0:01)\n"},
            ]
        }
        _, out, _ = self._run_suite("compiler_projects", "compiler/projects/w6b_locked_skin", dm_skin_extra_err, dd_skin)
        self.assertEqual(self._case_status(out, "compiler/projects/w6b_locked_skin"), "FAIL")

        # 6b. w6b_locked_skin: deleted/truncated main.dmb or unrelated skin.dmf.bak diagnostic -> FAIL
        for skin_mut in (
            {"remove_files": ["main.dmb"], "out": "DM compiler version 516.1693\nBUG: The file main.rsc is locked up!\nskin.dmf: cannot find file\nmain.dmb - 1 error, 0 warnings (0:01)\n"},
            {"write_files": {"main.dmb": ""}, "out": "DM compiler version 516.1693\nBUG: The file main.rsc is locked up!\nskin.dmf: cannot find file\nmain.dmb - 1 error, 0 warnings (0:01)\n"},
            {"out": "DM compiler version 516.1693\nBUG: The file main.rsc is locked up!\nmain.dme:1:error: unrelated skin.dmf.bak: invalid syntax\nmain.dmb - 1 error, 0 warnings (0:01)\n"},
        ):
            dm_skin_bad_rec = {
                "steps": [
                    {"rc": 0, "write_files": {"main.dmb": "INIT_DMB", "main.rsc": "640x480"}, "out": "DM compiler version 516.1693\nsaving main.dmb\nmain.dmb - 0 errors, 0 warnings (0:01)\n"},
                    {"rc": 255, **skin_mut},
                    {"rc": 0, "write_files": {"main.dmb": "NEW_DMB", "main.rsc": "800x600"}, "out": "DM compiler version 516.1693\nsaving main.dmb\nmain.dmb - 0 errors, 0 warnings (0:01)\n"},
                ]
            }
            _, out, _ = self._run_suite("compiler_projects", "compiler/projects/w6b_locked_skin", dm_skin_bad_rec, dd_skin)
            self.assertEqual(self._case_status(out, "compiler/projects/w6b_locked_skin"), "FAIL")

        # 7. w6b_locked_skin: valid XFAIL (replaced DMB) and valid XPASS (unchanged DMB, single error)
        dm_skin_xfail = {
            "steps": [
                {"rc": 0, "write_files": {"main.dmb": "INIT_DMB", "main.rsc": "640x480"}, "out": "DM compiler version 516.1693\nsaving main.dmb\nmain.dmb - 0 errors, 0 warnings (0:01)\n"},
                {"rc": 0, "write_files": {"main.dmb": "LOCKED_DMB"}, "out": "DM compiler version 516.1693\nBUG: The file main.rsc is locked up!\nskin.dmf: cannot find file\nsaving main.dmb\nmain.dmb - 0 errors, 0 warnings (0:01)\n"},
                {"rc": 0, "write_files": {"main.dmb": "NEW_DMB", "main.rsc": "800x600"}, "out": "DM compiler version 516.1693\nsaving main.dmb\nmain.dmb - 0 errors, 0 warnings (0:01)\n"},
            ]
        }
        _, out, _ = self._run_suite("compiler_projects", "compiler/projects/w6b_locked_skin", dm_skin_xfail, dd_skin)
        self.assertEqual(self._case_status(out, "compiler/projects/w6b_locked_skin"), "XFAIL")

        dm_skin_xpass = {
            "steps": [
                {"rc": 0, "write_files": {"main.dmb": "INIT_DMB", "main.rsc": "640x480"}, "out": "DM compiler version 516.1693\nsaving main.dmb\nmain.dmb - 0 errors, 0 warnings (0:01)\n"},
                {"rc": 255, "out": "DM compiler version 516.1693\nBUG: The file main.rsc is locked up!\nskin.dmf: cannot find file\nmain.dmb - 1 error, 0 warnings (0:01)\n"},
                {"rc": 0, "write_files": {"main.dmb": "NEW_DMB", "main.rsc": "800x600"}, "out": "DM compiler version 516.1693\nsaving main.dmb\nmain.dmb - 0 errors, 0 warnings (0:01)\n"},
            ]
        }
        _, out, _ = self._run_suite("compiler_projects", "compiler/projects/w6b_locked_skin", dm_skin_xpass, dd_skin)
        self.assertEqual(self._case_status(out, "compiler/projects/w6b_locked_skin"), "XPASS")

    def test_mixed_eol_new_empty_parent_scoped_to_1638(self):
        warn_1638 = (
            "DM compiler version 515.1638\n"
            "loading w6a_mixed_eol_new.dme\n"
            "w6a_mixed_eol_new.dme:7:warning (empty_parent): ..: ..() calls an empty parent proc\n"
            "saving w6a_mixed_eol_new.dmb\n"
            "w6a_mixed_eol_new.dmb - 0 errors, 1 warning (0:01)\n"
        )
        _, out, err = self._run_suite(
            "diagnostics",
            "compiler/diagnostic/w6a_mixed_eol_new",
            {"w6a_mixed_eol_new.dme": {"rc": 0, "write_files": {"w6a_mixed_eol_new.dmb": "DMB"}, "out": warn_1638}},
            build="515.1638",
        )
        self.assertEqual(err, "")
        self.assertEqual(self._case_status(out, "compiler/diagnostic/w6a_mixed_eol_new"), "PASS")

        # Same empty_parent warning must FAIL on non-1638 builds
        _, out, err = self._run_suite(
            "diagnostics",
            "compiler/diagnostic/w6a_mixed_eol_new",
            {"w6a_mixed_eol_new.dme": {"rc": 0, "write_files": {"w6a_mixed_eol_new.dmb": "DMB"}, "out": warn_1638.replace("515.1638", "516.1693")}},
            build="516.1693",
        )
        self.assertEqual(err, "")
        self.assertEqual(self._case_status(out, "compiler/diagnostic/w6a_mixed_eol_new"), "FAIL")

        # Unrelated warning on 515.1638 must also FAIL
        other_warn = warn_1638.replace("warning (empty_parent): ..: ..() calls an empty parent proc", "warning (unused_var): x: unused")
        _, out, err = self._run_suite(
            "diagnostics",
            "compiler/diagnostic/w6a_mixed_eol_new",
            {"w6a_mixed_eol_new.dme": {"rc": 0, "write_files": {"w6a_mixed_eol_new.dmb": "DMB"}, "out": other_warn}},
            build="515.1638",
        )
        self.assertEqual(err, "")
        self.assertEqual(self._case_status(out, "compiler/diagnostic/w6a_mixed_eol_new"), "FAIL")

    def test_full_paths_indent_windows_short_and_long_paths(self):
        # 1. Replay exact native Windows 515.1637 and 516.1693 compiler logs (including cygpath -w -l short->long resolution)
        for build, tmp_dir, stamp in (
            ("515.1637", "tmp.mL5DKHTOjG", "12/21/26 3:09 am"),
            ("516.1693", "tmp.MqyM6JG9bA", "12/21/26 3:15 am"),
        ):
            with tempfile.TemporaryDirectory() as td:
                work = Path(td) / "work"
                shutil.copytree(ROOT / "isolated", work / "isolated")
                fake_bin = Path(td) / "bin"
                fake_bin.mkdir()
                long_path = rf"C:\Users\runneradmin\AppData\Local\Temp\{tmp_dir}\isolated\diagnostics\w6a_full_paths_sub\bad_indent.dm"
                short_path = rf"C:\Users\RUNNER~1\AppData\Local\Temp\{tmp_dir}\isolated\diagnostics\w6a_full_paths_sub\bad_indent.dm"
                _write_exec(
                    fake_bin / "cygpath",
                    f"""#!{sys.executable}
import sys
args = sys.argv[1:]
if "-l" in args:
    print({long_path!r})
else:
    print({short_path!r})
""",
                )
                dm_json = Path(td) / "dm.json"
                dm_spec = {
                    "control_version": build,
                    "w6a_full_paths_indent.dme": {
                        "rc": 255,
                        "out": (
                            f"DM compiler version {build}\r\n"
                            "loading w6a_full_paths_indent.dme\r\n"
                            f"{long_path}:3:error: inconsistent indentation\r\n"
                            f"{long_path}:4:error: inconsistent indentation\r\n"
                            f"w6a_full_paths_indent.dmb - 2 errors, 0 warnings ({stamp})\r\n"
                            "Total time: 0:00\r\n"
                        ),
                    },
                }
                dm_json.write_text(json.dumps(dm_spec), encoding="utf-8")
                stub_dm = Path(td) / "stub_dm"
                _make_stub_compiler(stub_dm, dm_json)
                driver = Path(td) / "driver.sh"
                driver.write_text(
                    f"""set -eu
export PATH="{fake_bin}:$PATH"
platform=windows
launcher=()
compiler=({str(stub_dm)!r})
daemon=(true)
build={build!r}
filter='compiler/diagnostic/w6a_full_paths_indent'
params="verbose=1&exact=1&"
PYTHON={sys.executable!r}
source isolated/diagnostics.sh
""",
                    encoding="utf-8",
                )
                proc = subprocess.run([BASH, str(driver)], cwd=work, capture_output=True, text=True, timeout=30)
                self.assertEqual(proc.stderr, "")
                self.assertEqual(self._case_status(proc.stdout, "compiler/diagnostic/w6a_full_paths_indent"), "PASS")

                # Relative path and other absolute file must FAIL
                for bad_path in (
                    r"w6a_full_paths_sub\bad_indent.dm",
                    rf"C:\Users\runneradmin\AppData\Local\Temp\{tmp_dir}\isolated\diagnostics\w6a_full_paths_sub\other.dm",
                    rf"D:\Users\runneradmin\AppData\Local\Temp\{tmp_dir}\isolated\diagnostics\w6a_full_paths_sub\bad_indent.dm",
                ):
                    dm_spec["w6a_full_paths_indent.dme"]["out"] = (
                        f"DM compiler version {build}\r\n"
                        "loading w6a_full_paths_indent.dme\r\n"
                        f"{bad_path}:3:error: inconsistent indentation\r\n"
                        f"{bad_path}:4:error: inconsistent indentation\r\n"
                        f"w6a_full_paths_indent.dmb - 2 errors, 0 warnings ({stamp})\r\n"
                        "Total time: 0:00\r\n"
                    )
                    dm_json.write_text(json.dumps(dm_spec), encoding="utf-8")
                    proc = subprocess.run([BASH, str(driver)], cwd=work, capture_output=True, text=True, timeout=30)
                    self.assertEqual(proc.stderr, "")
                    self.assertEqual(self._case_status(proc.stdout, "compiler/diagnostic/w6a_full_paths_indent"), "FAIL")

        # 2. Alias path resolution (short-name/symlink dir -> canonical long dir) passes via realpath/samefile while relative path still fails
        with tempfile.TemporaryDirectory() as td:
            real_base = Path(td) / "runneradmin"
            alias_base = Path(td) / "RUNNER~1"
            shutil.copytree(ROOT / "isolated", real_base / "isolated")
            alias_base.symlink_to(real_base)
            real_target = real_base / "isolated/diagnostics/w6a_full_paths_sub/bad_indent.dm"
            dm_json = Path(td) / "dm.json"
            dm_spec = {
                "control_version": "516.1693",
                "w6a_full_paths_indent.dme": {
                    "rc": 255,
                    "out": (
                        "DM compiler version 516.1693\n"
                        "loading w6a_full_paths_indent.dme\n"
                        f"{real_target}:3:error: inconsistent indentation\n"
                        f"{real_target}:4:error: inconsistent indentation\n"
                        "w6a_full_paths_indent.dmb - 2 errors, 0 warnings (0:01)\n"
                        "Total time: 0:00\n"
                    ),
                },
            }
            dm_json.write_text(json.dumps(dm_spec), encoding="utf-8")
            stub_dm = Path(td) / "stub_dm"
            _make_stub_compiler(stub_dm, dm_json)
            driver = Path(td) / "driver.sh"
            driver.write_text(
                f"""set -eu
cd -L {str(alias_base)!r}
platform=linux
launcher=()
compiler=({str(stub_dm)!r})
daemon=(true)
build='516.1693'
filter='compiler/diagnostic/w6a_full_paths_indent'
params="verbose=1&exact=1&"
PYTHON={sys.executable!r}
source isolated/diagnostics.sh
""",
                encoding="utf-8",
            )
            proc = subprocess.run([BASH, str(driver)], capture_output=True, text=True, timeout=30)
            self.assertEqual(proc.stderr, "")
            self.assertEqual(self._case_status(proc.stdout, "compiler/diagnostic/w6a_full_paths_indent"), "PASS")

            # Even when realpath/samefile points to the same file, a relative path must FAIL
            dm_spec["w6a_full_paths_indent.dme"]["out"] = dm_spec["w6a_full_paths_indent.dme"]["out"].replace(
                str(real_target), "w6a_full_paths_sub/bad_indent.dm"
            )
            dm_json.write_text(json.dumps(dm_spec), encoding="utf-8")
            proc = subprocess.run([BASH, str(driver)], capture_output=True, text=True, timeout=30)
            self.assertEqual(proc.stderr, "")
            self.assertEqual(self._case_status(proc.stdout, "compiler/diagnostic/w6a_full_paths_indent"), "FAIL")

    def test_recovery_cross_fixture_error_bodies_rejected(self):
        # Every diagnostic-emitting Wave 6 recovery must XPASS on genuine recovery and FAIL on every cross-fixture error body
        cross_error_bodies = [
            "findtext: expected 2 to 4 arguments (found 1)",
            "W6A_DENS: undefined var",
            "o:x: undefined type: /nonexistent_type_xyz",
            "lentext: unexpected token",
            "ex: duplicate definition",
            "?: bad variable definition",
            ".: expected end of statement",
            "else: 'else' clause without preceding 'if' statement",
            "value: unknown variable type",
            'unterminated text (expecting ")',
            "expected expression",
            "unrelated",
        ]
        cross_warning_bodies = [
            ("unused_var", "offset: variable defined but not used"),
            ("unused_var", "set: variable defined but not used"),
            ("no_effect", ": statement has no effect"),
            ("new_name", "lentext: lentext is being phased out; replace with length"),
            ("set", "unrelated"),
        ]
        # (fixture, build, rc, write_dmb, summary, line_no, kind, genuine_lines, tail_lines)
        recovery_specs = [
            ("w6a_goto_typepath", "516.1693", 255, False, "1 error, 0 warnings", 2, "error", ["w6a_goto_typepath.dme:2:error: /datum: invalid goto target"], []),
            ("w6a_lentext_zero_args", "516.1693", 255, False, "1 error, 0 warnings", 2, "error", ["w6a_lentext_zero_args.dme:2:error: lentext: expected 1 argument (found 0)"], []),
            ("w6a_lentext_two_args", "516.1693", 255, False, "1 error, 0 warnings", 2, "error", ["w6a_lentext_two_args.dme:2:error: lentext: expected 1 argument (found 2)"], []),
            ("w6a_var_repeated_const_path", "516.1693", 255, False, "2 errors, 0 warnings", 1, "error", ["w6a_var_repeated_const_path.dme:1:error: duplicate const modifier", "w6a_var_repeated_const_path.dme:2:error: duplicate const modifier"], ["w6a_var_repeated_const_path.dme:2:error: duplicate const modifier"]),
            ("w6a_embedded_line_comment", "516.1693", 255, False, "1 error, 0 warnings", 2, "error", ["w6a_embedded_line_comment.dme:2:error: bad embedded expression [//]"], []),
            ("w6a_empty_interp", "516.1693", 255, False, "1 error, 0 warnings", 2, "error", ["w6a_empty_interp.dme:2:error: empty embedded expression []"], []),
            ("w6a_param_leading_slash_var", "516.1693", 255, False, "1 error, 0 warnings", 1, "error", ["w6a_param_leading_slash_var.dme:1:error: /var/x: bad argument definition"], []),
            ("w6b_var_parens_bare", "516.1693", 255, False, "1 error, 0 warnings", 1, "error", ["w6b_var_parens_bare.dme:1:error: test: bad argument definition"], []),
            ("w6b_dup_param_default", "516.1693", 255, False, "1 error, 0 warnings", 1, "error", ["w6b_dup_param_default.dme:1:error: a: duplicate definition"], []),
            ("w6b_repeated_var_const", "516.1693", 255, False, "1 error, 0 warnings", 2, "error", ["w6b_repeated_var_const.dme:2:error: duplicate const modifier"], []),
            ("w6b_nonexistent_type_decl", "516.1693", 255, False, "1 error, 0 warnings", 2, "error", ["w6b_nonexistent_type_decl.dme:2:error: x: undefined type: /nonexistent_type_xyz"], []),
            ("w6c_nameless_verb_alone", "516.1693", 255, False, "1 error, 0 warnings", 1, "error", ["w6c_nameless_verb_alone.dme:1:error: verb: invalid verb definition"], []),
            ("w6c_nameless_verb_after_named", "516.1693", 255, False, "1 error, 0 warnings", 3, "error", ["w6c_nameless_verb_after_named.dme:3:error: verb: invalid verb definition"], []),
            ("w6a_set_indented_mid_proc", "516.1693", 0, True, "0 errors, 1 warning", 4, "warning", ["w6a_set_indented_mid_proc.dme:4:warning (set): misplaced set statement"], []),
            ("w6a_set_late_unindented", "516.1693", 0, True, "0 errors, 1 warning", 3, "warning", ["w6a_set_late_unindented.dme:3:warning (set): misplaced set statement"], []),
            ("w6a_macro_param_directive", "516.1693", 255, False, "1 error, 0 warnings", 2, "error", ["w6a_macro_param_directive.dme:2:error: #error help"], []),
            ("w6a_abs_label_proc_style", "516.1693", 255, False, "1 error, 0 warnings", 4, "error", ["w6a_abs_label_proc_style.dme:4:error: proc definition not allowed inside another proc"], []),
            ("w6a_div_literal_null_interp", "515.1637", 255, False, "1 error, 0 warnings", 2, "error", ["w6a_div_literal_null_interp.dme:2:error: null: attempted division by zero"], []),
            ("w6c_nameless_verb", "516.1693", 255, False, "1 error, 0 warnings", 1, "error", ["w6c_nameless_verb.dme:1:error: verb: invalid verb definition"], []),
            ("w6b_empty_if", "516.1693", 255, False, "1 error, 0 warnings", 2, "error", ["w6b_empty_if.dme:2:error: if: empty statement"], []),
            ("w6b_empty_if", "516.1693", 0, True, "0 errors, 1 warning", 2, "warning", ["w6b_empty_if.dme:2:warning (no_effect): if: if statement has no effect"], []),
            ("w6b_empty_while", "516.1693", 255, False, "1 error, 0 warnings", 2, "error", ["w6b_empty_while.dme:2:error: while: empty statement"], []),
            ("w6b_empty_while", "516.1693", 0, True, "0 errors, 1 warning", 2, "warning", ["w6b_empty_while.dme:2:warning (no_effect): while: while statement has no effect"], []),
            ("w6b_empty_else", "516.1693", 255, False, "1 error, 0 warnings", 4, "error", ["w6b_empty_else.dme:4:error: else: empty statement"], []),
            ("w6b_empty_else", "516.1693", 0, True, "0 errors, 1 warning", 4, "warning", ["w6b_empty_else.dme:4:warning (empty_else): else: empty else clause"], []),
            ("w6b_builtin_named_arg", "516.1693", 255, False, "1 error, 0 warnings", 2, "error", ["w6b_builtin_named_arg.dme:2:error: arglist: arglist() or named arguments cannot be used here"], []),
            ("w6b_builtin_named_copytext_first", "516.1693", 255, False, "1 error, 0 warnings", 2, "error", ["w6b_builtin_named_copytext_first.dme:2:error: arglist: arglist() or named arguments cannot be used here"], []),
            ("w6b_builtin_named_copytext_start", "516.1693", 255, False, "1 error, 0 warnings", 2, "error", ["w6b_builtin_named_copytext_start.dme:2:error: arglist: arglist() or named arguments cannot be used here"], []),
            ("w6b_builtin_named_copytext_end", "516.1693", 255, False, "1 error, 0 warnings", 2, "error", ["w6b_builtin_named_copytext_end.dme:2:error: arglist: arglist() or named arguments cannot be used here"], []),
            ("w6b_builtin_named_roll_first", "516.1693", 255, False, "1 error, 0 warnings", 2, "error", ["w6b_builtin_named_roll_first.dme:2:error: arglist: arglist() or named arguments cannot be used here"], []),
            ("w6b_builtin_named_roll_later", "516.1693", 255, False, "1 error, 0 warnings", 2, "error", ["w6b_builtin_named_roll_later.dme:2:error: arglist: arglist() or named arguments cannot be used here"], []),
            ("w6b_image_step_xy", "515.1637", 255, False, "2 errors, 1 warning", 3, "error", ["w6b_image_step_xy.dme:3:error: I.step_x: undefined var", "w6b_image_step_xy.dme:3:error: I.step_y: undefined var", "w6b_image_step_xy.dme:2:warning (unused_var): I: variable defined but not used"], ["w6b_image_step_xy.dme:3:error: I.step_y: undefined var", "w6b_image_step_xy.dme:2:warning (unused_var): I: variable defined but not used"]),
        ]

        with tempfile.TemporaryDirectory() as td:
            work = Path(td) / "work"
            shutil.copytree(ROOT / "isolated", work / "isolated")
            dm_json = Path(td) / "dm.json"
            stub_dm = Path(td) / "stub_dm"
            _make_stub_compiler(stub_dm, dm_json)
            diag_dir = work / "isolated/diagnostics"

            def run_one(fixture: str, build: str, rc: int, write_dmb: bool, summary: str, diag_lines: list[str]) -> str:
                for old in (diag_dir / f"{fixture}.dmb", diag_dir / "control.dmb", diag_dir / "log"):
                    if old.exists():
                        old.unlink()
                save_line = f"saving {fixture}.dmb\n" if write_dmb else ""
                files = {f"{fixture}.dmb": "DMB"} if write_dmb else {}
                out_text = (
                    f"DM compiler version {build}\n"
                    f"loading {fixture}.dme\n"
                    + "\n".join(diag_lines)
                    + f"\n{save_line}{fixture}.dmb - {summary} (0:01)\n"
                )
                dm_spec = {"control_version": build, f"{fixture}.dme": {"rc": rc, "write_files": files, "out": out_text}}
                dm_json.write_text(json.dumps(dm_spec), encoding="utf-8")
                script = (
                    f"set -eu\nplatform=linux\nlauncher=()\ncompiler=({str(stub_dm)!r})\ndaemon=(true)\n"
                    f"build={build!r}\nfilter='compiler/diagnostic/{fixture}'\nparams='verbose=1&exact=1&'\n"
                    f"PYTHON={sys.executable!r}\nsource isolated/diagnostics.sh\n"
                )
                proc = subprocess.run([BASH, "-c", script], cwd=work, capture_output=True, text=True, timeout=30)
                self.assertEqual(proc.stderr, "", f"stderr on {fixture}: {proc.stderr!r}")
                return self._case_status(proc.stdout, f"compiler/diagnostic/{fixture}")

            own_xfail = {
                ("w6a_macro_param_directive", "expected expression"),
                ("w6b_builtin_named_arg", "findtext: expected 2 to 4 arguments (found 1)"),
            }
            for fixture, build, rc, write_dmb, summary, line_no, kind, genuine_lines, tail_lines in recovery_specs:
                with self.subTest(fixture=fixture, kind=kind, mode="genuine"):
                    self.assertEqual(run_one(fixture, build, rc, write_dmb, summary, genuine_lines), "XPASS")
                if kind == "error":
                    for body in cross_error_bodies:
                        mutated = [f"{fixture}.dme:{line_no}:error: {body}"] + tail_lines
                        want = "XFAIL" if (fixture, body) in own_xfail else "FAIL"
                        with self.subTest(fixture=fixture, kind=kind, body=body, want=want):
                            self.assertEqual(run_one(fixture, build, rc, write_dmb, summary, mutated), want)
                else:
                    for cat, body in cross_warning_bodies:
                        mutated = [f"{fixture}.dme:{line_no}:warning ({cat}): {body}"] + tail_lines
                        with self.subTest(fixture=fixture, kind=kind, cat=cat, body=body):
                            self.assertEqual(run_one(fixture, build, rc, write_dmb, summary, mutated), "FAIL")

    def test_project_nonexistent_type_vars_subject_strictness(self):
        # w6b_nonexistent_type_vars must accept declaration-of-x recovery and reject member-access/cross-fixture subjects
        cases = [
            ("main.dme:2:error: x: undefined type: /nonexistent_type_xyz", "XPASS"),
            ("main.dme:2:error: /datum/d/var/x: undefined type: /nonexistent_type_xyz", "XPASS"),
            ("main.dme:2:error: /nonexistent_type_xyz: undefined type", "XPASS"),
            ("main.dme:2:error: o:x: undefined type: /nonexistent_type_xyz", "FAIL"),
            ("main.dme:2:error: o.x: undefined type: /nonexistent_type_xyz", "FAIL"),
            ("main.dme:2:error: value: unknown variable type", "FAIL"),
            ("main.dme:2:error: findtext: expected 2 to 4 arguments (found 1)", "FAIL"),
            ("main.dme:2:error: unrelated", "FAIL"),
        ]
        for diag_line, expected in cases:
            with self.subTest(diag=diag_line, expected=expected):
                dm_spec = {
                    "main.dme": {
                        "rc": 255,
                        "out": (
                            "DM compiler version 516.1693\n"
                            "loading main.dme\n"
                            f"{diag_line}\n"
                            "main.dmb - 1 error, 0 warnings (0:01)\n"
                        ),
                    }
                }
                _, out, err = self._run_suite("compiler_projects", "compiler/projects/w6b_nonexistent_type_vars", dm_spec)
                self.assertEqual(err, "")
                self.assertEqual(self._case_status(out, "compiler/projects/w6b_nonexistent_type_vars"), expected)


if __name__ == "__main__":
    unittest.main()
