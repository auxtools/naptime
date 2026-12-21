#!/usr/bin/env python3
import argparse
import csv
import re
from collections import Counter, defaultdict
from pathlib import Path

from ci import report


GENERATED = {
    "compiler/limits/locals": ("variables.dm", 512),
    "compiler/limits/overrides_initial": ("variables.dm", 300),
    "compiler/limits/static": ("statics.dm", 512),
    "compiler/limits/globals": ("globals.dm", 512),
    "compiler/macro/stringify": ("large.dm", 1),
}


def _client_dme_paths(root, client_suite=None):
    client_dir = root / "client"
    if not client_dir.is_dir():
        return []
    if client_suite:
        target = client_dir / f"{client_suite}.dme"
        return [target] if target.is_file() else []
    return [p for p in sorted(client_dir.glob("*.dme")) if p.name != "interactive.dme"]


def read_sources(root, client=False, client_suite=None):
    sites = {}
    targets = defaultdict(set)
    bodies = defaultdict(set)
    if client:
        paths = _client_dme_paths(root, client_suite)
        if not client_suite and (root / "client").is_dir():
            paths.extend(p for p in sorted((root / "client").glob("*.dm")) if p.name != "interactive.dm")
    else:
        paths = [*root.glob("tests/*.dm"), *root.glob("isolated/*.dme"), *root.glob("isolated/*.dm")]
    for path in paths:
        source = path.read_text(encoding="utf-8")
        registrations = re.findall(r'\b(?:test|\w+_TEST)\("([^"]+)", (/proc/\w+)', source)
        local = {}
        for case, target in registrations:
            local[target] = case
            targets[target].add(case)
            body = re.search(r"^" + target + r"\(.*?\)\n((?:[ \t]+.*\n|\n)+)", source, re.M)
            if body and "CHECK_" in body[1]:
                bodies[body[1].strip()].add(case)
        owner = None
        for n, line in enumerate(source.splitlines(), 1):
            if line.startswith("/"):
                owner = local.get(line.split("(")[0])
            if re.match(r"\s*CHECK_(EQ|VALUE|CALL)\(", line):
                sites[f"{path.relative_to(root).as_posix()}:{n}"] = owner
    duplicates = {tuple(sorted(ids)) for ids in [*targets.values(), *bodies.values()] if len(ids) > 1}
    return sites, set().union(*targets.values()) if targets else set(), duplicates


def failure_rules(source):
    handler = re.search(r"^/proc/known_failures\(id\)\n(.*?)(?=^/|\Z)", source, re.M | re.S)
    if not handler:
        return Counter()
    body = handler[1]
    ids = re.findall(r'if\(id == "([^"]+)"', body)
    for group in re.findall(r'^(?:        |\t\t)if\((".*")\)$', body, re.M):
        ids.extend(re.findall(r'"([^"]+)"', group))
    if not ids and "return list(" in body:
        ids = set(re.findall(r'\btest\("([^"]+)"', source))
    return Counter(ids)


def all_failure_rules(root, client=False, client_suite=None):
    rules = Counter()
    if client:
        paths = _client_dme_paths(root, client_suite)
    else:
        paths = [root / "compat/known.dm", *root.glob("isolated/*.dme")]
    for path in paths:
        rules.update(failure_rules(path.read_text(encoding="utf-8")))
    return rules


def audit(logs, sources, require_mapped, client=False, client_suite=None):
    root = report.ROOT
    try:
        catalog = report.client_catalog() if client else report.catalog()
    except ValueError as exc:
        print(exc)
        return 1
    if client and client_suite:
        available_suites = {case["suite"] for case in catalog.values()}
        if client_suite not in available_suites:
            print(f"Unknown client suite  {client_suite}")
            return 1
        catalog = {k: v for k, v in catalog.items() if v["suite"] == client_suite}
    if client:
        sites, registered, duplicates = read_sources(root, client=True, client_suite=client_suite)
        rules = all_failure_rules(root, client=True, client_suite=client_suite)
    else:
        sites, registered, duplicates = read_sources(root)
        rules = all_failure_rules(root)
    hits, executed, listed, blocked = set(), set(), set(), set()
    issues = []
    for case, n in rules.items():
        if n > 1:
            issues.append(f"Duplicate failure rule  {case}")
        if case not in registered:
            issues.append(f"Unknown failure rule  {case}")
    unexpected = set()
    for path in logs:
        text = report.read_log(path)
        lines = text.splitlines()
        if (len(lines) < 4 or not lines[0].startswith("naptime  DM ") or lines[-1] != "DONE"
                or lines[-2] not in ("RESULT PASS", "RESULT NEUTRAL")):
            issues.append(f"Bad run  {path}")
            continue
        try:
            platform = "wine" if client else ("windows" if lines[0].endswith("MS Windows") else "linux")
            _, rows = report.parse(text, platform, require_daemon=client)
            for case in rows.keys() - catalog.keys():
                issues.append(f"Unknown result  {case}  {path}")
        except ValueError as exc:
            issues.append(f"Bad run  {path}  {exc}")
        ids = {}
        generated = defaultdict(set)
        traced = set()
        bad = set()
        count = failed = errors = details = 0
        checks = None
        for line in lines:
            if line.startswith("CHECK "):
                match = re.fullmatch(r"CHECK (\S+) (\S+:\d+) (PASS|FAIL|ERROR)", line)
                if not match:
                    issues.append(f"Bad check  {line}  {path}")
                    continue
                case, site, state = match.groups()
                site = site.replace("\\", "/").removeprefix("./")
                if "/" not in site:
                    site = ("client/" if client else "isolated/") + site
                failed += state == "FAIL"
                errors += state == "ERROR"
                traced.add(case)
                if state != "PASS":
                    bad.add(case)
                if case in ids:
                    issues.append(f"Late check  {case}  {path}")
                if not client and case in GENERATED and site.startswith("isolated/" + GENERATED[case][0] + ":"):
                    generated[case].add(site)
                elif site not in sites or sites[site] not in (case, None):
                    issues.append(f"Wrong site  {case}  {site}  {path}")
                hits.add(site)
                count += 1
            elif line.startswith(("PASS ", "XFAIL ", "XPASS ", "SKIP ", "UNSUPPORTED ", "UNAVAILABLE ")):
                fields = line.split()
                if len(fields) < 2:
                    issues.append(f"Bad result  {line}  {path}")
                    continue
                state, case = fields[:2]
                if case in ids:
                    issues.append(f"Duplicate ID  {case}  {path}")
                ids[case] = state
                if state not in report.NOT_RUN:
                    executed.add(case)
                if state == "XPASS":
                    unexpected.add(case)
                if state == "XFAIL" and "  DD " not in lines[0]:
                    blocked.add(case)
            elif line.startswith("  "):
                details += 1
            elif re.match(r"\d+ checks ", line):
                match = re.fullmatch(r"(\d+) checks  (\d+) mismatches  (\d+) exceptions", line)
                if not match or checks is not None:
                    issues.append(f"Bad check summary  {path}")
                    continue
                checks, mismatches, exceptions = map(int, match.groups())
                if failed != mismatches or errors > exceptions or details != mismatches + exceptions:
                    issues.append(f"Inconsistent failure counts  {path}")
        for case in traced:
            if ids.get(case) not in ("PASS", "XFAIL", "XPASS") or (case in bad and ids[case] != "XFAIL"):
                issues.append(f"Wrong result  {case}  {path}")
        if not client:
            for case, (_, size) in GENERATED.items():
                if ids.get(case) in ("PASS", "XPASS") and len(generated[case]) != size:
                    issues.append(f"Missing generated checks  {case}  {path}")
        runtime = "  DD " in lines[0] and registered.intersection(ids)
        if runtime:
            for case in sorted(runtime - traced):
                if ids[case] in ("PASS", "XPASS", "XFAIL"):
                    issues.append(f"Missing trace  {case}  {path}")
        if checks != count and (checks is not None or count or runtime):
            issues.append(f"Missing trace  {path}")
        listed.update(ids)
    expected = registered | catalog.keys()
    mapped = set()
    for file in sources:
        with file.open(encoding="utf-8-sig") as stream:
            for n, row in enumerate(csv.DictReader(stream, delimiter="\t"), 2):
                cases = row["cases"].split()
                mapped.update(cases)
                if len(cases) != len(set(cases)):
                    issues.append(f"Repeated mapping  {file}:{n}")
                if not cases and row["status"] not in ("blocked", "excluded", "index"):
                    issues.append(f"No case  {file}:{n}")
                for case in set(cases) - expected:
                    issues.append(f"Unknown case  {case}  {file}:{n}")
    if require_mapped:
        for case in sorted(expected - mapped):
            issues.append(f"No source  {case}")
    for group in sorted(duplicates):
        issues.append("Same test  " + "  ".join(group))
    for case in sorted(expected - listed):
        issues.append(f"Missing result  {case}")
    for case in sorted(listed - executed):
        issues.append(f"Always skipped  {case}")
    pending = [f"Unexpected pass  {case}" for case in sorted(unexpected)]
    for site in sorted(sites.keys() - hits):
        if sites[site] in blocked:
            pending.append(f"Compiler blocked  {site}")
        else:
            issues.append(f"Unreached  {site}")
    for issue in issues + pending:
        print(issue)
    print(f"{len(executed & expected)}/{len(expected)} cases  {len(sites.keys() & hits)}/{len(sites)} static assertion sites")
    return 1 if issues else 3 if pending else 0


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Check test coverage using verbose trace logs.")
    parser.add_argument("logs", nargs="+", type=Path, help="Logs from --verbose --trace runs")
    parser.add_argument("--sources", action="append", type=Path, default=[], help="Check a TSV index of case IDs")
    parser.add_argument("--require-mapped", action="store_true", help="Require an index entry for every case")
    parser.add_argument("--client", action="store_true", help="Audit automated client suites only")
    parser.add_argument("--client-suite", default=None, help="Restrict client audit to one suite")
    args = parser.parse_args()
    if args.client_suite and not args.client:
        parser.error("--client-suite requires --client")
    raise SystemExit(audit(args.logs, args.sources, args.require_mapped, args.client, args.client_suite))
