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
REQUIRED_CLIENT_SUITES = frozenset({"skin", "rendering", "input", "session", "sound"})
CLIENT_RUN_TIMEOUT = 600
VERSIONS = (ROOT / "builds.txt").read_text().split()
ARCHIVES = {name: digest for digest, name in (row.split() for row in (ROOT / "ci/archives.sha256").read_text().splitlines())}
CASES = report.catalog()
SUITES = defaultdict(set)
for name, case in CASES.items():
    SUITES[case["suite"]].add(name)


def builds(platform, full, client=False, build_list=None):
    if client and platform != "wine":
        raise ValueError("Client mode supports only wine")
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
    if client:
        selected = {v for v in CLIENT_DEFAULT_BUILDS if v in available}
        selected.add(available[-1])
        yield from sorted(selected, key=releases.number)
        return
    yield from dict.fromkeys((available[0], available[-1]))


def shard_builds(platform, full, part=0, parts=1, client=False, build_list=None):
    if not 0 <= part < parts:
        raise ValueError("Invalid build partition")
    return list(builds(platform, full, client=client, build_list=build_list))[part::parts]


def suites():
    return sorted(SUITES, key=lambda s: (s != "main", s))


def client_catalog_suites(selected_suite=None):
    cases = report.client_catalog()
    by_suite = defaultdict(set)
    for name, case in cases.items():
        by_suite[case["suite"]].add(name)
    names = sorted(by_suite)
    if not names:
        raise ValueError("No automated client suites found")
    if selected_suite:
        if selected_suite not in by_suite:
            raise ValueError(f"Unknown client suite {selected_suite}")
        names = [selected_suite]
        cases = {k: v for k, v in cases.items() if v["suite"] == selected_suite}
    return cases, by_suite, names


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


def run_client(version, suite, folder, expected_cases):
    bash = os.getenv("NAPTIME_BASH", "bash")
    cmd = [bash, "./run.sh", "--client", "--client-suite", suite, "--build", version, "--verbose", "--trace"]
    rows, expected, log = execute(
        cmd,
        "wine",
        version,
        suite,
        folder / f"{version}-{suite}.log",
        expected_cases=expected_cases,
        timeout=CLIENT_RUN_TIMEOUT,
        require_daemon=True,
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
    if suite in REQUIRED_CLIENT_SUITES and _is_suite_wholly_unavailable(rows):
        print(f"{version} {suite}: {suite} suite is wholly unavailable", flush=True)
        return False
    if has_xpass:
        print(f"{version} {suite}: unexpected pass requires review", flush=True)
        return False
    if has_disallowed_skip:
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
    build_list=None,
    output_dir=None,
):
    if client:
        if platform != "wine":
            raise ValueError("Client mode supports only wine")
        _, by_suite, selected_suites = client_catalog_suites(client_suite)
        folder = Path(output_dir) if output_dir else Path("results") / "client" / "wine"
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
            build_list=build_list,
        )
        for version in planned:
            prefix = "client/" if client else ""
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
                        if not run_client(version, suite, folder, by_suite[suite]):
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
    build_list=None,
    output_dir=None,
    report_stem=None,
):
    if client:
        selected_cases, by_suite, selected_suites = client_catalog_suites(client_suite)
        log_folder = Path(output_dir) if output_dir else Path("results") / "client" / "wine"
        stem = report_stem or "client"
        logs = []
        incomplete = False
        required_unavailable = False
        has_xpass = False
        has_disallowed_skip = False
        for version in builds("wine", full, client=True, build_list=build_list):
            for suite in selected_suites:
                path = log_folder / f"{version}-{suite}.log"
                try:
                    text = path.read_text(encoding="utf-8")
                    if sum(1 for line in text.splitlines() if line.startswith("naptime  DM ")) != 1:
                        raise ValueError("Duplicate naptime header")
                    rows = validate("wine", version, suite, text, expected_cases=by_suite[suite], require_daemon=True)
                    if suite in REQUIRED_CLIENT_SUITES and _is_suite_wholly_unavailable(rows):
                        required_unavailable = True
                        print(f"{path}: {suite} suite is wholly unavailable")
                    for name, (state, message) in rows.items():
                        if state == "x":
                            has_xpass = True
                            print(f"{path}: unexpected pass {name}")
                        elif state == "s" and not report.is_reviewed_client_skip(name, version, message):
                            has_disallowed_skip = True
                            print(f"{path}: disallowed skip {name} ({message})")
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
        if required_unavailable or has_xpass or has_disallowed_skip:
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
            build_list=build_list,
            output_dir=args.output_dir,
        )
    )
