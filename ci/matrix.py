import argparse
import hashlib
import os
import shutil
import subprocess
import sys
import tempfile
import zipfile
from collections import defaultdict
from pathlib import Path

from ci import changes, releases, report

ROOT = report.ROOT

PLATFORMS = ("linux", "wine", "windows")
VERSIONS = (ROOT / "builds.txt").read_text().split()
ARCHIVES = {name: digest for digest, name in (row.split() for row in (ROOT / "ci/archives.sha256").read_text().splitlines())}
CASES = report.catalog()
SUITES = defaultdict(set)
for name, case in CASES.items():
    SUITES[case["suite"]].add(name)


def builds(platform, full):
    suffix = "_byond_linux.zip" if platform == "linux" else "_byond.zip"
    available = [v for v in VERSIONS if v + suffix in ARCHIVES]
    if not available:
        raise ValueError(f"No builds for {platform}")
    yield from available if full else dict.fromkeys((available[0], available[-1]))


def suites():
    return sorted(SUITES, key=lambda s: (s != "main", s))


def install(platform, version, root):
    linux = platform == "linux"
    filename = version + ("_byond_linux.zip" if linux else "_byond.zip")
    url = f"https://byond-builds.dm-lang.org/{version.split('.')[0]}/{filename}"
    cache = Path(os.getenv("RUNNER_TEMP", root)) / "archives"
    cache.mkdir(exist_ok=True)
    path = cache / filename
    if not path.exists() or hashlib.sha256(path.read_bytes()).hexdigest() != ARCHIVES[filename]:
        subprocess.run(["curl", "--fail", "--silent", "--show-error", "--location", "--retry", "3",
                        "--max-time", "90", "--output", str(path), url], check=True)
    if hashlib.sha256(path.read_bytes()).hexdigest() != ARCHIVES[filename]:
        raise ValueError(f"Unexpected archive for {version}")
    target = root / version / ("linux" if linux else "windows")
    with zipfile.ZipFile(path) as source:
        releases.validate(source, linux)
        source.extractall(target)
    if linux:
        for exe in ("DreamMaker", "DreamDaemon"):
            (target / "byond/bin" / exe).chmod(0o755)


def validate(platform, version, suite, log):
    actual, rows = report.parse(log, platform)
    if version != actual:
        raise ValueError(f"Expected {version}, got {actual}")
    if rows.keys() != SUITES[suite]:
        raise ValueError(f"Wrong cases in {suite}: {sorted(rows.keys() ^ SUITES[suite])}")
    return rows


def execute(cmd, platform, version, suite, path):
    result = subprocess.run(cmd, cwd=ROOT, capture_output=True, timeout=240)
    log = result.stdout.decode("utf-8-sig", errors="replace").replace("\r\n", "\n")
    path.write_text(log, encoding="utf-8")
    try:
        rows = validate(platform, version, suite, log)
        expected = report.EXIT_CODES[log.splitlines()[-2].split()[1]]
        if result.returncode != expected:
            raise ValueError(f"Unexpected exit {result.returncode}")
    except ValueError:
        print(log[-2000:], result.stderr.decode(errors="replace")[-1000:])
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


def test(platform, full, installed, part, parts):
    folder = Path("results") / platform
    folder.mkdir(parents=True, exist_ok=True)
    ok = True
    with tempfile.TemporaryDirectory() as temp:
        if not installed:
            os.environ["BYOND_ROOT"] = Path(temp).as_posix()
        for version in list(builds(platform, full))[part::parts]:
            print(platform, version, flush=True)
            if not installed:
                try:
                    install(platform, version, Path(temp))
                except (OSError, ValueError, subprocess.SubprocessError, zipfile.BadZipFile) as exc:
                    print(exc)
                    ok = False
                    continue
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


def combine(full):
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
    parser.add_argument("action", choices=(*PLATFORMS, "report"))
    parser.add_argument("--full", action="store_true")
    parser.add_argument("--installed", action="store_true")
    parser.add_argument("--part", type=int, default=0)
    parser.add_argument("--parts", type=int, default=1)
    args = parser.parse_args()
    seed = os.environ.get("NAPTIME_SEED")
    if seed and (not seed.isascii() or not seed.isdecimal() or len(seed) > 5 or str(int(seed)) != seed or int(seed) > 32767):
        parser.error("Seed must be an integer from 0 to 32767")
    if not 0 <= args.part < args.parts:
        parser.error("Invalid build partition")
    if args.action == "report":
        sys.exit(combine(args.full))
    sys.exit(test(args.action, args.full, args.installed, args.part, args.parts))
