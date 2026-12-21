import csv
import re
from collections import Counter
from pathlib import Path

from ci.audit import all_failure_rules
from ci.releases import number
from ci.report import TRANSITIONS


def stale_skip(build, reason):
    current = number(build)
    minimum = re.search(r"(?:^requires | before )(\d{3}(?:\.\d+)?)$", reason)
    if minimum:
        return current >= number(minimum[1])
    span = re.search(r"\b(\d{3})\.(\d+)(?:-| through )(?:(\d{3})\.)?(\d+)\b", reason)
    if span:
        start = int(span[1]), int(span[2])
        end = int(span[3] or span[1]), int(span[4])
        return not start <= current <= end
    versions = re.findall(r"\b\d{3}\.\d+\b", reason)
    if versions:
        return build not in versions
    major = re.search(r" on (\d{3})$", reason)
    return bool(major and current[0] != int(major[1]))


def transitions(data):
    for platform, matrix in data["platforms"].items():
        for case, result in zip(data["cases"], matrix["results"], strict=True):
            previous = None
            reasons = {i: data["messages"][int(key)] for key, indices in result.get("details", {}).items()
                       for i in indices}
            for i, (build, status) in enumerate(zip(data["versions"], result["runs"], strict=True)):
                if build in matrix["missing"] or status in "-a":
                    continue
                reason = reasons.get(i, "")
                before, old = previous or ("", "")
                if status in "su" and stale_skip(build, reason):
                    yield platform, case["id"], before, build, "review skip", reason
                if status == "x":
                    yield platform, case["id"], before, build, "unexpected pass", reason
                if kind := TRANSITIONS.get(old + status):
                    yield platform, case["id"], before, build, kind, reason
                if status in "bfe" and old in ("", "u"):
                    yield platform, case["id"], before, build, "first observed failure", reason
                previous = (build, status)


def unused(data, known):
    observed = {case["id"] for matrix in data["platforms"].values()
                for case, result in zip(data["cases"], matrix["results"], strict=True)
                if "b" in result["runs"] or "x" in result["runs"]}
    return sorted(known.keys() - observed)


def write(data, summary=None, output=Path("changes.tsv"), client=False):
    rows = list(transitions(data))
    for case in unused(data, all_failure_rules(Path(__file__).resolve().parents[1], client=client)):
        rows.append(("", case, "", "", "unused rule", "No matching failure in the matrix"))
    with Path(output).open("w", encoding="utf-8", newline="") as stream:
        table = csv.writer(stream, delimiter="\t", lineterminator="\n")
        table.writerow(["platform", "case", "previous", "build", "change", "detail"])
        table.writerows(rows)
    if summary:
        with Path(summary).open("a", encoding="utf-8") as stream:
            print("### Latest client results" if client else "### Latest results", file=stream)
            for platform, matrix in data["platforms"].items():
                version = next((v for v in reversed(data["versions"]) if v not in matrix["missing"]), None)
                if not version:
                    continue
                counts = Counter(kind for os, _, _, v, kind, _ in rows if v == version and os == platform)
                print(f"- {platform} {version} · {counts['regression']} regressions · "
                      f"{counts['fix']} fixes · {counts['unexpected pass']} unexpected passes", file=stream)
            reviews = Counter(row[4] for row in rows)
            for kind in ("unused rule", "review skip", "lost support"):
                if reviews[kind]:
                    print(f"- {kind} · {reviews[kind]}", file=stream)
            print(f"\nSee `{Path(output).name}` for observed boundaries and skip reviews.", file=stream)
