import argparse
import hashlib
import os
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import zipfile
from collections import defaultdict
from pathlib import Path

from ci import audit, changes, releases, report

ROOT = report.ROOT

PLATFORMS = ("linux", "wine", "windows")
CLIENT_DEFAULT_BUILDS = (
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
)
CLIENT_ISOLATED_DEFAULT_BUILDS = ("515.1637",)
CLIENT_ISOLATED_DEFAULT_PARTS = 2
CLIENT_ISOLATED_SCOPED_UNIT = "client_key_disconnect_proc"
CLIENT_ISOLATED_SCOPED_BUILDS = ("516.1673", "516.1674")
REQUIRED_CLIENT_SUITES = frozenset({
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
})
CLIENT_RUN_TIMEOUT = 600
VERSIONS = (ROOT / "builds.txt").read_text().split()
ARCHIVES = {name: digest for digest, name in (row.split() for row in (ROOT / "ci/archives.sha256").read_text().splitlines())}
CASES = report.catalog()
SUITES = defaultdict(set)
for name, case in CASES.items():
    SUITES[case["suite"]].add(name)


def builds(platform, full, client=False, client_isolated=False, build_list=None):
    if client and platform != "wine":
        raise ValueError("Client mode supports only wine")
    if client_isolated and not client:
        raise ValueError("Isolated client mode requires client=True")
    suffix = "_byond_linux.zip" if platform == "linux" else "_byond.zip"
    available = [v for v in VERSIONS if v + suffix in ARCHIVES]
    if not available:
        raise ValueError(f"No builds for {platform}")
    if build_list:
        avail_set = set(available)
        chosen = []
        for version in build_list:
            if version not in avail_set:
                raise ValueError(f"Unknown or unsupported {platform} build: {version}")
            if version not in chosen:
                chosen.append(version)
        yield from chosen
        return
    if full:
        yield from available
        return
    if client_isolated:
        selected = {v for v in CLIENT_ISOLATED_DEFAULT_BUILDS if v in available}
        selected.add(available[-1])
        yield from sorted(selected, key=releases.number)
        return
    if client:
        selected = {v for v in CLIENT_DEFAULT_BUILDS if v in available}
        selected.add(available[-1])
        yield from sorted(selected, key=releases.number)
        return
    yield from dict.fromkeys((available[0], available[-1]))


def shard_builds(platform, full, part=0, parts=1, client=False, client_isolated=False, build_list=None):
    if not 0 <= part < parts:
        raise ValueError("Invalid build partition")
    return list(
        builds(
            platform,
            full,
            client=client,
            client_isolated=client_isolated,
            build_list=build_list,
        )
    )[part::parts]


def suites():
    return sorted(SUITES, key=lambda s: (s != "main", s))


def client_catalog_suites(selected_suite=None, client_isolated=False):
    cases = report.client_isolated_catalog() if client_isolated else report.client_catalog()
    by_suite = defaultdict(set)
    for name, case in cases.items():
        by_suite[case["suite"]].add(name)
    names = sorted(by_suite)
    if not names:
        raise ValueError("No isolated client units found" if client_isolated else "No automated client suites found")
    if selected_suite:
        if selected_suite not in by_suite:
            kind = "isolated client suite" if client_isolated else "client suite"
            raise ValueError(f"Unknown {kind} {selected_suite}")
        names = [selected_suite]
        cases = {k: v for k, v in cases.items() if v["suite"] == selected_suite}
    return cases, by_suite, names


_CHECK_LINE_RE = re.compile(r"^CHECK (\S+) (\S+:\d+) (PASS|FAIL|ERROR)$")
_CHECKS_SUMMARY_RE = re.compile(r"^(\d+) checks  (\d+) mismatches  (\d+) exceptions$")


def _trim_transcript_preamble(raw_text):
    """Trim DD startup/login preamble before the single naptime header without mutating files."""
    normalized = raw_text.lstrip("\ufeff").replace("\r\n", "\n").replace("\r", "\n")
    lines = normalized.splitlines()
    while lines and not lines[-1].strip():
        lines.pop()
    header_indices = [i for i, line in enumerate(lines) if line.startswith("naptime  DM ")]
    if not header_indices:
        raise ValueError("Missing naptime header")
    if len(header_indices) > 1:
        raise ValueError(f"Duplicate naptime header ({len(header_indices)} found)")
    trimmed_lines = lines[header_indices[0]:]
    result_indices = [i for i, line in enumerate(trimmed_lines) if line.startswith("RESULT ")]
    done_indices = [i for i, line in enumerate(trimmed_lines) if line == "DONE"]
    if len(result_indices) != 1 or len(done_indices) != 1:
        raise ValueError("Expected single terminal RESULT/DONE pair")
    if done_indices[0] != len(trimmed_lines) - 1 or result_indices[0] != len(trimmed_lines) - 2:
        raise ValueError("Terminal RESULT/DONE pair must be the final two lines")
    return "\n".join(trimmed_lines) + "\n"


def validate_two_role_logs(
    role_logs,
    expected_case,
    version,
    expected_roles=("A", "B"),
    expected_sites=None,
    expected_checks_per_role=7,
    combined_rows=None,
    combined_log=None,
):
    """Validate both raw two-window role transcripts against owned sites and reconcile with combined result."""
    if not isinstance(role_logs, dict):
        raise ValueError("role_logs must be a mapping of role -> log text")
    extra = sorted(set(role_logs) - set(expected_roles))
    if extra:
        raise ValueError(f"Unexpected extra role transcripts for {expected_case}: {extra}")
    norm_expected_sites = set(expected_sites) if expected_sites is not None else None
    if norm_expected_sites is not None and not norm_expected_sites:
        raise ValueError(f"No owned static assertion sites found for {expected_case}")
    validated = {}
    for role in expected_roles:
        text = role_logs.get(role)
        if not isinstance(text, str) or not text.strip():
            raise ValueError(f"Missing role {role} transcript for {expected_case}")
        try:
            trimmed = _trim_transcript_preamble(text)
        except ValueError as exc:
            raise ValueError(f"Role {role}: {exc}") from exc
        rows = validate("wine", version, expected_case, trimmed, expected_cases={expected_case}, require_daemon=True)
        state, msg = rows[expected_case]
        if state not in ("p", "b"):
            raise ValueError(f"Role {role} did not pass {expected_case}: state={state} ({msg})")
        lines = trimmed.splitlines()
        seen_sites = []
        seen_check_rows = []
        seen_set = set()
        failed_checks = 0
        error_checks = 0
        checks_summary = None
        for line in lines:
            if line.startswith("CHECK "):
                match = _CHECK_LINE_RE.fullmatch(line)
                if not match:
                    raise ValueError(f"Role {role}: malformed CHECK line: {line}")
                cid, site, chk_state = match.groups()
                if cid != expected_case:
                    raise ValueError(f"Role {role}: unexpected CHECK case {cid} (expected {expected_case})")
                site = site.replace("\\", "/").removeprefix("./")
                if "/" not in site:
                    site = f"client/isolated/{site}"
                if site in seen_set:
                    raise ValueError(f"Role {role}: duplicate CHECK site {site} for {expected_case}")
                if norm_expected_sites is not None and site not in norm_expected_sites:
                    raise ValueError(f"Role {role}: unexpected CHECK site {site} for {expected_case}")
                seen_set.add(site)
                seen_sites.append(site)
                seen_check_rows.append((cid, site, chk_state))
                if chk_state == "FAIL":
                    failed_checks += 1
                elif chk_state == "ERROR":
                    error_checks += 1
            else:
                sm = _CHECKS_SUMMARY_RE.fullmatch(line)
                if sm:
                    if checks_summary is not None:
                        raise ValueError(f"Role {role}: duplicate check summary line")
                    checks_summary = tuple(map(int, sm.groups()))
        if norm_expected_sites is not None:
            missing = sorted(norm_expected_sites - seen_set)
            if missing:
                raise ValueError(f"Role {role}: missing owned CHECK sites for {expected_case}: {missing}")
            if len(seen_sites) != len(norm_expected_sites):
                raise ValueError(
                    f"Role {role}: CHECK count {len(seen_sites)} != owned site count {len(norm_expected_sites)}"
                )
        elif expected_checks_per_role is not None and len(seen_sites) != expected_checks_per_role:
            raise ValueError(
                f"Role {role}: check count {len(seen_sites)} != required {expected_checks_per_role} for {expected_case}"
            )
        if checks_summary is None:
            raise ValueError(f"Role {role}: missing check totals summary for {expected_case}")
        total_checks, mismatches, exceptions = checks_summary
        if total_checks != len(seen_sites):
            raise ValueError(
                f"Role {role}: check summary total {total_checks} != observed CHECK rows {len(seen_sites)}"
            )
        if state == "p" and (failed_checks or error_checks or mismatches or exceptions):
            raise ValueError(f"Role {role}: non-PASS CHECK or mismatch despite PASS verdict for {expected_case}")
        validated[role] = {
            "state": state,
            "checks": len(seen_sites),
            "sites": seen_set,
            "check_rows": seen_check_rows,
            "check_summary": checks_summary,
            "rows": rows,
        }

    if combined_rows is not None:
        if expected_case not in combined_rows or set(combined_rows) != {expected_case}:
            raise ValueError(f"Combined result case set {sorted(combined_rows)} != [{expected_case}]")
        comb_state, _ = combined_rows[expected_case]
        role_states = {validated[r]["state"] for r in expected_roles}
        expected_comb = "b" if "b" in role_states else "p"
        if comb_state != expected_comb:
            raise ValueError(
                f"Combined verdict {comb_state!r} disagrees with validated roles {expected_comb!r} for {expected_case}"
            )

    if combined_log is not None:
        comb_check_rows = []
        comb_summary = None
        for line in combined_log.splitlines():
            if line.startswith("CHECK "):
                match = _CHECK_LINE_RE.fullmatch(line)
                if not match:
                    raise ValueError(f"Combined log: malformed CHECK line: {line}")
                cid, site, chk_state = match.groups()
                if cid != expected_case:
                    raise ValueError(f"Combined log: unexpected CHECK case {cid} (expected {expected_case})")
                site = site.replace("\\", "/").removeprefix("./")
                if "/" not in site:
                    site = f"client/isolated/{site}"
                comb_check_rows.append((cid, site, chk_state))
            else:
                sm = _CHECKS_SUMMARY_RE.fullmatch(line)
                if sm:
                    if comb_summary is not None:
                        raise ValueError("Combined log: duplicate check summary line")
                    comb_summary = tuple(map(int, sm.groups()))
        expected_check_rows = [row for r in expected_roles for row in validated[r]["check_rows"]]
        expected_summary = tuple(
            sum(validated[r]["check_summary"][idx] for r in expected_roles) for idx in range(3)
        )
        if comb_summary is None:
            raise ValueError(f"Combined log missing check totals summary for {expected_case}")
        if comb_check_rows != expected_check_rows:
            raise ValueError(
                f"Combined CHECK rows ({len(comb_check_rows)}) do not match validated roles "
                f"({len(expected_check_rows)}) for {expected_case}"
            )
        if comb_summary != expected_summary:
            raise ValueError(
                f"Combined check summary {comb_summary} disagrees with validated roles "
                f"{expected_summary} for {expected_case}"
            )
    return validated


def _validate_archived_two_role_suite(
    version,
    suite,
    raw_dir,
    expected_case,
    unit,
    combined_rows,
    root=None,
    combined_log=None,
):
    base = ROOT if root is None else Path(root)
    roles = tuple(unit.get("roles") or ("A", "B"))
    role_logs = {}
    for role in roles:
        raw_path = Path(raw_dir) / f"{suite}-role-{role}.raw.txt"
        if not raw_path.is_file():
            raise FileNotFoundError(f"Missing archived raw role transcript: {raw_path}")
        role_logs[role] = raw_path.read_text(encoding="utf-8", errors="replace")
    sites_map, _, _, _, _ = audit._read_client_sources(base, client_suite=suite, client_isolated=True)
    owned_sites = {s for s, owners in sites_map.items() if expected_case in owners}
    return validate_two_role_logs(
        role_logs,
        expected_case,
        version,
        expected_roles=roles,
        expected_sites=owned_sites,
        expected_checks_per_role=unit.get("expected_checks_per_role"),
        combined_rows=combined_rows,
        combined_log=combined_log,
    )


def download_archive(platform, version, root):
    linux = platform == "linux"
    filename = version + ("_byond_linux.zip" if linux else "_byond.zip")
    url = f"https://byond-builds.dm-lang.org/{version.split('.')[0]}/{filename}"
    cache = Path(os.getenv("RUNNER_TEMP", root)) / "archives"
    cache.mkdir(parents=True, exist_ok=True)
    path = cache / filename
    if not path.exists() or hashlib.sha256(path.read_bytes()).hexdigest() != ARCHIVES[filename]:
        subprocess.run(["curl", "--fail", "--silent", "--show-error", "--location", "--retry", "3",
                        "--max-time", "90", "--output", str(path), url], check=True)
    if hashlib.sha256(path.read_bytes()).hexdigest() != ARCHIVES[filename]:
        raise ValueError(f"Unexpected archive for {version}")
    return path


def install(platform, version, root, client=False):
    linux = platform == "linux"
    path = download_archive(platform, version, root)
    target = root / version / ("linux" if linux else "windows")
    with zipfile.ZipFile(path) as source:
        releases.validate(source, linux)
        if client and "byond/bin/dreamseeker.exe" not in source.namelist():
            raise ValueError(f"Missing dreamseeker.exe in {version}")
        source.extractall(target)
    if linux:
        for exe in ("DreamMaker", "DreamDaemon"):
            (target / "byond/bin" / exe).chmod(0o755)


def extract_d3dx9(dest, version=None):
    dest = Path(dest)
    dest.mkdir(parents=True, exist_ok=True)
    chosen = version or list(builds("wine", False, client=True))[-1]
    archive_path = download_archive("wine", chosen, dest)
    cab_rel = "byond/directx/Jun2010_d3dx9_43_x86.cab"
    compiler_cab_rel = "byond/directx/Jun2010_D3DCompiler_43_x86.cab"
    with tempfile.TemporaryDirectory() as tmp:
        tmp_path = Path(tmp)
        with zipfile.ZipFile(archive_path) as source:
            names = set(source.namelist())
            if cab_rel not in names:
                raise ValueError(f"Missing {cab_rel} in {chosen}")
            if compiler_cab_rel not in names:
                raise ValueError(f"Missing {compiler_cab_rel} in {chosen}")
            cabs = [
                source.extract(cab_rel, tmp_path),
                source.extract(compiler_cab_rel, tmp_path),
            ]
        extracted = tmp_path / "out"
        extracted.mkdir()
        subprocess.run(["cabextract", "-q", "-d", str(extracted), *cabs], check=True)
        d3dx9 = next((p for p in extracted.iterdir() if p.name.lower() == "d3dx9_43.dll"), None)
        if d3dx9 is None or not d3dx9.is_file() or d3dx9.stat().st_size == 0:
            raise ValueError(f"Failed to extract d3dx9_43.dll from {cab_rel}")
        d3dcompiler = next((p for p in extracted.iterdir() if p.name.lower() == "d3dcompiler_43.dll"), None)
        if d3dcompiler is None or not d3dcompiler.is_file() or d3dcompiler.stat().st_size == 0:
            raise ValueError(f"Failed to extract d3dcompiler_43.dll from {compiler_cab_rel}")
        shutil.copy2(d3dx9, dest / "d3dx9_43.dll")
        shutil.copy2(d3dcompiler, dest / "d3dcompiler_43.dll")
    return dest / "d3dx9_43.dll"


def validate(platform, version, suite, log, expected_cases=None, require_daemon=False):
    actual, rows = report.parse(log, platform, require_daemon=require_daemon)
    if version != actual:
        raise ValueError(f"Expected {version}, got {actual}")
    expected = SUITES[suite] if expected_cases is None else expected_cases
    if rows.keys() != expected:
        raise ValueError(f"Wrong cases in {suite}: {sorted(rows.keys() ^ expected)}")
    return rows


def _is_suite_wholly_unavailable(rows):
    eligible = [state for state, _ in rows.values() if state != "u"]
    return bool(eligible) and all(state == "a" for state in eligible)


def execute(cmd, platform, version, suite, path, expected_cases=None, timeout=240, require_daemon=False, env=None):
    popen_kwargs = dict(cwd=ROOT, stderr=subprocess.PIPE)
    if env is not None:
        popen_kwargs["env"] = env
    if os.name == "posix":
        popen_kwargs["start_new_session"] = True
    with path.open("wb") as out_file:
        proc = subprocess.Popen(cmd, stdout=out_file, **popen_kwargs)
        try:
            _, stderr_bytes = proc.communicate(timeout=timeout)
        except subprocess.TimeoutExpired:
            if os.name == "posix":
                try:
                    os.killpg(proc.pid, signal.SIGTERM)
                except ProcessLookupError:
                    pass
            else:
                proc.terminate()
            try:
                _, stderr_bytes = proc.communicate(timeout=5)
            except subprocess.TimeoutExpired:
                if os.name == "posix":
                    try:
                        os.killpg(proc.pid, signal.SIGKILL)
                    except ProcessLookupError:
                        pass
                else:
                    proc.kill()
                _, stderr_bytes = proc.communicate()
            raw = path.read_bytes()
            log = raw.decode("utf-8-sig", errors="replace").replace("\r\n", "\n")
            path.write_text(log, encoding="utf-8")
            print(log[-2000:], (stderr_bytes or b"").decode(errors="replace")[-1000:])
            raise
    raw = path.read_bytes()
    log = raw.decode("utf-8-sig", errors="replace").replace("\r\n", "\n")
    path.write_text(log, encoding="utf-8")
    try:
        rows = validate(platform, version, suite, log, expected_cases=expected_cases, require_daemon=require_daemon)
        expected = report.EXIT_CODES[log.splitlines()[-2].split()[1]]
        if proc.returncode != expected:
            raise ValueError(f"Unexpected exit {proc.returncode}")
    except ValueError:
        print(log[-2000:], (stderr_bytes or b"").decode(errors="replace")[-1000:])
        raise
    return rows, expected, log


def run(platform, version, suite, folder):
    if platform == "windows" and suite == "main":
        cmd = ["pwsh", "-NoProfile", "-File", "run.ps1", "-Verbose", "-Build", version]
    else:
        bash = os.getenv("NAPTIME_BASH", "bash")
        cmd = [bash, "./run.sh", "--build", version, "--verbose"]
        if platform == "wine":
            cmd.append("--wine")
        if suite != "main":
            cmd += ["--suite", suite]
    rows, expected, _ = execute(cmd, platform, version, suite, folder / f"{version}-{suite}.log")
    for name, (state, message) in rows.items():
        if state in "efx":
            print(version, name, state, message)
    seed = os.environ.get("NAPTIME_SEED")
    if suite == "main" and seed and expected in (0, 3):
        cmd.extend(["-Seed" if platform == "windows" else "--seed", seed])
        rerun, code, log = execute(cmd, platform, version, suite, folder / f"{version}-seed-{seed}.log")
        if code != expected or f"SEED {seed}" not in log.splitlines() or rerun != rows:
            changed = [k for k in rows if rows[k] != rerun[k]]
            raise ValueError(f"Seed {seed} changed results: {changed}")
    return expected in (0, 3)


def run_client(version, suite, folder, expected_cases, client_isolated=False):
    bash = os.getenv("NAPTIME_BASH", "bash")
    cmd = [bash, "./run.sh", "--client"]
    env = None
    raw_dir = None
    iso_unit = None
    if client_isolated:
        cmd.append("--client-isolated")
        raw_dir = folder.parent / "raw-roles" / version
        raw_dir.mkdir(parents=True, exist_ok=True)
        env = dict(os.environ, NAPTIME_ISOLATED_RAW_LOG_DIR=str(raw_dir.resolve()))
        iso_units = {u["stem"]: u for u in report.load_client_isolated_manifest(report.ROOT)}
        iso_unit = iso_units.get(suite)
    cmd += ["--client-suite", suite, "--build", version, "--verbose", "--trace"]
    rows, expected, log = execute(
        cmd,
        "wine",
        version,
        suite,
        folder / f"{version}-{suite}.log",
        expected_cases=expected_cases,
        timeout=CLIENT_RUN_TIMEOUT,
        require_daemon=True,
        env=env,
    )
    if sum(1 for line in log.splitlines() if line.startswith("naptime  DM ")) != 1:
        print(f"{version} {suite}: duplicate naptime header in log", flush=True)
        return False
    has_xpass = False
    has_disallowed_skip = False
    for name, (state, message) in rows.items():
        if state in "efx":
            print(version, name, state, message)
        if state == "x":
            has_xpass = True
        elif state == "s" and not report.is_reviewed_client_skip(name, version, message):
            has_disallowed_skip = True
            print(f"{version} {suite}: disallowed skip {name} ({message})")
    if (client_isolated or suite in REQUIRED_CLIENT_SUITES) and _is_suite_wholly_unavailable(rows):
        print(f"{version} {suite}: {suite} suite is wholly unavailable", flush=True)
        return False
    if has_xpass:
        print(f"{version} {suite}: unexpected pass requires review", flush=True)
        return False
    if has_disallowed_skip:
        return False
    if client_isolated and iso_unit is not None and iso_unit["mode"] == "two_windows":
        expected_case = next(iter(expected_cases))
        try:
            _validate_archived_two_role_suite(
                version,
                suite,
                raw_dir,
                expected_case,
                iso_unit,
                rows,
                root=report.ROOT,
                combined_log=log,
            )
        except (OSError, ValueError) as exc:
            print(f"{version} {suite}: two-role validation failed: {exc}", flush=True)
            return False
    return expected in (0, 3)


def test(
    platform,
    full,
    installed,
    part,
    parts,
    client=False,
    client_suite=None,
    client_isolated=False,
    build_list=None,
    output_dir=None,
):
    if client_isolated and not client:
        raise ValueError("--client-isolated requires --client")
    if client:
        if platform != "wine":
            raise ValueError("Client mode supports only wine")
        _, by_suite, selected_suites = client_catalog_suites(client_suite, client_isolated=client_isolated)
        default_folder = Path("results") / ("client-isolated" if client_isolated else "client") / "wine"
        folder = Path(output_dir) if output_dir else default_folder
    else:
        folder = Path(output_dir) if output_dir else Path("results") / platform
    folder.mkdir(parents=True, exist_ok=True)
    ok = True
    with tempfile.TemporaryDirectory() as temp:
        if not installed:
            os.environ["BYOND_ROOT"] = Path(temp).as_posix()
        planned = shard_builds(
            platform,
            full,
            part=part,
            parts=parts,
            client=client,
            client_isolated=client_isolated,
            build_list=build_list,
        )
        for version in planned:
            prefix = "client-isolated/" if client_isolated else ("client/" if client else "")
            print(prefix + platform, version, flush=True)
            if not installed:
                try:
                    install(platform, version, Path(temp), client=client)
                except (OSError, ValueError, subprocess.SubprocessError, zipfile.BadZipFile) as exc:
                    print(exc)
                    ok = False
                    continue
            if client:
                for suite in selected_suites:
                    try:
                        if not run_client(version, suite, folder, by_suite[suite], client_isolated=client_isolated):
                            ok = False
                    except (OSError, ValueError, subprocess.SubprocessError) as exc:
                        print(version, suite, exc, flush=True)
                        ok = False
            else:
                for suite in suites():
                    try:
                        if not run(platform, version, suite, folder):
                            ok = False
                    except (OSError, ValueError, subprocess.SubprocessError) as exc:
                        print(version, suite, exc, flush=True)
                        ok = False
            if not installed:
                shutil.rmtree(Path(temp) / version)
    return 0 if ok else 1


def combine(
    full,
    client=False,
    client_suite=None,
    client_isolated=False,
    build_list=None,
    output_dir=None,
    report_stem=None,
):
    if client_isolated and not client:
        raise ValueError("--client-isolated requires --client")
    if client:
        selected_cases, by_suite, selected_suites = client_catalog_suites(client_suite, client_isolated=client_isolated)
        iso_units = (
            {u["stem"]: u for u in report.load_client_isolated_manifest(report.ROOT)}
            if client_isolated
            else {}
        )
        default_folder = Path("results") / ("client-isolated" if client_isolated else "client") / "wine"
        log_folder = Path(output_dir) if output_dir else default_folder
        stem = report_stem or ("client-isolated" if client_isolated else "client")
        logs = []
        incomplete = False
        required_unavailable = False
        has_xpass = False
        has_disallowed_skip = False
        has_role_error = False
        for version in builds("wine", full, client=True, client_isolated=client_isolated, build_list=build_list):
            for suite in selected_suites:
                path = log_folder / f"{version}-{suite}.log"
                try:
                    text = path.read_text(encoding="utf-8")
                    if sum(1 for line in text.splitlines() if line.startswith("naptime  DM ")) != 1:
                        raise ValueError("Duplicate naptime header")
                    rows = validate("wine", version, suite, text, expected_cases=by_suite[suite], require_daemon=True)
                    if (client_isolated or suite in REQUIRED_CLIENT_SUITES) and _is_suite_wholly_unavailable(rows):
                        required_unavailable = True
                        print(f"{path}: {suite} suite is wholly unavailable")
                    for name, (state, message) in rows.items():
                        if state == "x":
                            has_xpass = True
                            print(f"{path}: unexpected pass {name}")
                        elif state == "s" and not report.is_reviewed_client_skip(name, version, message):
                            has_disallowed_skip = True
                            print(f"{path}: disallowed skip {name} ({message})")
                    iso_unit = iso_units.get(suite)
                    if client_isolated and iso_unit is not None and iso_unit["mode"] == "two_windows":
                        raw_dir = log_folder.parent / "raw-roles" / version
                        expected_case = next(iter(by_suite[suite]))
                        try:
                            _validate_archived_two_role_suite(
                                version,
                                suite,
                                raw_dir,
                                expected_case,
                                iso_unit,
                                rows,
                                root=report.ROOT,
                                combined_log=text,
                            )
                        except FileNotFoundError as exc:
                            incomplete = True
                            print(f"{path}: {exc}")
                        except ValueError as exc:
                            has_role_error = True
                            print(f"{path}: two-role validation failed: {exc}")
                    logs.append(("wine", path, text))
                except (OSError, ValueError) as exc:
                    incomplete = True
                    print(path, exc)
        if not logs:
            Path(f"changes-{stem}.tsv").write_text("No valid client logs found.\n", encoding="utf-8")
            return 2
        data, status = report.assemble(selected_cases, logs, all_suites=True, requested=("wine",), require_daemon=True)
        report.write_report(data, Path(f"naptime-{stem}.html"))
        report.write_report(data, Path(f"naptime-{stem}.json"))
        if full:
            changes.write(data, os.environ.get("GITHUB_STEP_SUMMARY"), output=Path(f"changes-{stem}.tsv"), client=True)
        else:
            Path(f"changes-{stem}.tsv").write_text(
                "Run the full client matrix to compare all consecutive builds.\n", encoding="utf-8"
            )
        if incomplete:
            return 2
        if required_unavailable or has_xpass or has_disallowed_skip or has_role_error:
            return 1
        return status
    logs = []
    incomplete = False
    for platform in PLATFORMS:
        for version in builds(platform, full):
            for suite in suites():
                path = Path("results") / platform / f"{version}-{suite}.log"
                try:
                    text = path.read_text(encoding="utf-8")
                    validate(platform, version, suite, text)
                    logs.append((platform, path, text))
                except (OSError, ValueError) as exc:
                    incomplete = True
                    print(path, exc)
    data, status = report.assemble(CASES, logs, all_suites=True, requested=PLATFORMS)
    report.write_report(data, Path("naptime.html"))
    if full:
        changes.write(data, os.environ.get("GITHUB_STEP_SUMMARY"))
    else:
        Path("changes.tsv").write_text("Run the full matrix to compare consecutive builds.\n")
    return 2 if incomplete else status


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("action", choices=(*PLATFORMS, "report", "prepare-d3dx9"))
    parser.add_argument("--full", action="store_true")
    parser.add_argument("--installed", action="store_true")
    parser.add_argument("--part", type=int, default=0)
    parser.add_argument("--parts", type=int, default=1)
    parser.add_argument("--client", action="store_true")
    parser.add_argument("--client-isolated", action="store_true")
    parser.add_argument("--client-suite", default=None)
    parser.add_argument("--builds", default=None, help="Explicit comma-separated build versions")
    parser.add_argument("--output-dir", type=Path, default=None)
    parser.add_argument("--report-stem", default=None)
    parser.add_argument("--dest", type=Path, default=None)
    parser.add_argument("--build", default=None)
    args = parser.parse_args()
    if args.action == "prepare-d3dx9":
        if args.dest is None:
            parser.error("--dest is required for prepare-d3dx9")
        print(extract_d3dx9(args.dest, args.build))
        sys.exit(0)
    if args.client_isolated and not args.client:
        parser.error("--client-isolated requires --client")
    if args.client_suite and not args.client:
        parser.error("--client-suite requires --client")
    if args.client and args.action not in ("wine", "report"):
        parser.error("Client mode supports only wine and report")
    seed = os.environ.get("NAPTIME_SEED")
    if seed and args.client:
        parser.error("Client mode does not support NAPTIME_SEED")
    if seed and (not seed.isascii() or not seed.isdecimal() or len(seed) > 5 or str(int(seed)) != seed or int(seed) > 32767):
        parser.error("Seed must be an integer from 0 to 32767")
    if not 0 <= args.part < args.parts:
        parser.error("Invalid build partition")
    build_list = [b.strip() for b in args.builds.split(",") if b.strip()] if args.builds else None
    if args.action == "report":
        sys.exit(
            combine(
                args.full,
                client=args.client,
                client_suite=args.client_suite,
                client_isolated=args.client_isolated,
                build_list=build_list,
                output_dir=args.output_dir,
                report_stem=args.report_stem,
            )
        )
    sys.exit(
        test(
            args.action,
            args.full,
            args.installed,
            args.part,
            args.parts,
            client=args.client,
            client_suite=args.client_suite,
            client_isolated=args.client_isolated,
            build_list=build_list,
            output_dir=args.output_dir,
        )
    )
