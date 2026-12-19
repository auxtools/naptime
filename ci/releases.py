import argparse
import hashlib
import io
import re
import subprocess
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MIRROR = "https://byond-builds.dm-lang.org/"
VERSION = re.compile(r"5\d{2}\.\d{4,5}")


def download(path):
    return subprocess.check_output(["curl", "-fsSL", "--retry", "3", "--max-time", "120", MIRROR + path])


def number(version):
    return tuple(map(int, version.split(".")))


def discover(fetch, first, latest):
    channels = {int(v) for v in re.findall(rb"""href=['"](5\d\d)/?['"]""", fetch("index.html"))}
    channels.update(range(number(first)[0], number(latest)[0] + 1))
    found = set()
    for major in sorted(channels):
        if major < number(first)[0]:
            continue
        listing = fetch(f"{major}/index.html").decode()
        files = re.findall(rf"""href=['"]({major}\.\d{{4,5}}_byond(?:_linux)?\.zip)['"]""", listing)
        if not files:
            raise ValueError(f"Empty mirror index for {major}")
        found.update(f for f in files if number(f.split('_')[0]) >= number(first))
    return found


def validate(archive, linux):
    required = ("DreamMaker", "DreamDaemon") if linux else ("dm.exe", "dd.exe")
    if not all("byond/bin/" + name in archive.namelist() for name in required):
        raise ValueError("Missing BYOND executables")


def update(root, requested="", fetch=download):
    builds = root / "builds.txt"
    lock = root / "ci/archives.sha256"
    versions = builds.read_text().split()
    hashes = {f: h for h, f in (line.split() for line in lock.read_text().splitlines())}
    if requested and not VERSION.fullmatch(requested):
        raise ValueError("Use a version such as 516.1692")
    found = discover(fetch, versions[0], versions[-1])
    available = {f.split("_")[0] for f in found}
    if requested and requested not in available:
        raise ValueError(f"No mirrored ZIP for {requested}")
    added = []
    for filename in sorted(found - hashes.keys()):
        version = filename.split("_")[0]
        if requested and version != requested:
            continue
        content = fetch(version.split(".")[0] + "/" + filename)
        with zipfile.ZipFile(io.BytesIO(content)) as archive:
            validate(archive, filename.endswith("_linux.zip"))
        hashes[filename] = hashlib.sha256(content).hexdigest()
        added.append(filename)
        if version not in versions:
            versions.append(version)
    if added:
        versions.sort(key=number)
        builds.write_text("".join(v + "\n" for v in versions))
        lock.write_text("".join(f"{hashes[f]}  {f}\n" for f in sorted(hashes)))
    return added


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("build", nargs="?", default="")
    args = parser.parse_args()
    print("\n".join(update(ROOT, args.build)) or "No new builds")
