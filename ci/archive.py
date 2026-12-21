import json
import os
import re
import subprocess
from pathlib import Path


def api(path):
    command = ["gh", "api", "repos/" + os.environ["GITHUB_REPOSITORY"] + "/" + path]
    return json.loads(subprocess.check_output(command, timeout=60))


def verify(source, report):
    if not source.isdecimal():
        raise ValueError("Invalid run ID")
    run = api(f"actions/runs/{source}")
    if (run["path"] != ".github/workflows/test.yml" or run["head_branch"] != "main"
            or run["event"] not in ("push", "workflow_dispatch")
            or run["head_repository"]["full_name"] != os.environ["GITHUB_REPOSITORY"]):
        raise ValueError("Expected the naptime workflow on main")
    if run["head_sha"] != os.environ["GITHUB_SHA"]:
        comparison = api(f"compare/{run['head_sha']}...{os.environ['GITHUB_SHA']}")
        if comparison["status"] != "ahead":
            raise ValueError("Run is outside main history")
    jobs = api(f"actions/runs/{source}/jobs?per_page=100")["jobs"]
    test_job_re = re.compile(r"test \((linux|wine|windows), (\d+)\)")
    test_jobs = {}
    for job in jobs:
        match = test_job_re.fullmatch(job["name"])
        if match:
            test_jobs[(match[1], int(match[2]))] = job["conclusion"]
    passed = {job["name"] for job in jobs if job["conclusion"] == "success"}
    if not test_jobs or any(status != "success" for status in test_jobs.values()):
        raise ValueError("Incomplete matrix")
    seen_parts = {part for _, part in test_jobs}
    if run["head_sha"] == os.environ["GITHUB_SHA"]:
        part_count = 6
    else:
        part_count = max(seen_parts) + 1
        if part_count not in (4, 6):
            raise ValueError("Incomplete matrix")
    required = {f"test ({platform}, {part})" for platform in ("linux", "wine", "windows") for part in range(part_count)}
    if seen_parts != set(range(part_count)) or not (required | {"report"}) <= passed:
        raise ValueError("Incomplete matrix")
    marker = '<script id="results" type="application/json">'
    data = json.loads(report.split(marker, 1)[1].split("</script>", 1)[0])
    version = data["versions"][-1]
    if data["revision"] != run["head_sha"] or not re.fullmatch(r"\d+\.\d+", version):
        raise ValueError("Report does not match its run")
    return version, run["head_sha"], run["run_attempt"]


def history_index(paths):
    names = []
    for path in paths:
        if path in ("index.html", "history/index.html"):
            continue
        match = re.fullmatch(r"history/(\d+\.\d+-\d+-\d+)\.html", path)
        if not match:
            raise ValueError("Unexpected archive name")
        names.append(match[1])
    links = []
    for name in sorted(names, key=lambda n: tuple(map(int, re.findall(r"\d+", n))), reverse=True):
        version, run, attempt = name.split("-")
        label = f"BYOND {version} · run {run}.{attempt}"
        links.append(f'<li><a href="{name}">{label}</a></li>')
    return (
        '<!doctype html><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1">'
        '<title>naptime history</title><style>body{font:1rem/1.8 system-ui;max-width:42rem;'
        'margin:3rem auto;padding:0 1rem;color:#173c34}a{color:#136450}</style>'
        '<a href="/">Latest results</a><h1>naptime history</h1><ul>' + "".join(links) + '</ul>'
    )


def archive(source, report, site):
    version, revision, attempt = verify(source, report)
    path = f"history/{version}-{source}-{attempt}.html"

    def git(*args):
        result = subprocess.run(["git", *args], cwd=site, capture_output=True, text=True, timeout=90)
        if result.returncode:
            raise RuntimeError(f"git {args[0]} failed: {result.stderr.strip()}")
        return result.stdout.strip()

    if not (site / ".git").is_dir() or git("branch", "--show-current") != "reports":
        raise ValueError("Expected a checkout of the reports branch")
    if git("status", "--porcelain"):
        raise ValueError("Expected a clean reports checkout")
    files = set()
    for entry in git("ls-tree", "-r", "HEAD").splitlines():
        mode, filename = entry.split("\t", 1)
        if not mode.startswith("100644 blob "):
            raise ValueError("Unexpected archive file type")
        files.add(filename)
    index = history_index(files | {path})
    if path in files:
        if (site / path).read_bytes() != report.encode():
            raise ValueError("Archived report differs from the artifact")
        if "index.html" not in files or (site / "index.html").read_bytes() != report.encode():
            raise ValueError("A different report is current")
    for filename in files:
        match = re.fullmatch(r"history/\d+\.\d+-(\d+)-(\d+)\.html", filename)
        if match and tuple(map(int, match.groups())) > (int(source), attempt):
            raise ValueError("A newer run is already archived")

    (site / "history").mkdir(exist_ok=True)
    for name, content in (("index.html", report), (path, report), ("history/index.html", index)):
        (site / name).write_bytes(content.encode())
    git("add", "--", "index.html", path, "history/index.html")
    if git("diff", "--cached", "--name-only"):
        git("-c", "user.name=github-actions[bot]",
            "-c", "user.email=41898282+github-actions[bot]@users.noreply.github.com",
            "commit", "-m", f"{version} on {revision}")
        git("push", "origin", "HEAD:refs/heads/reports")
    return git("rev-parse", "HEAD")


if __name__ == "__main__":
    report = Path("results/naptime.html").read_text(encoding="utf-8")
    print("Report commit", archive(os.environ["SOURCE"], report, Path("site")))
