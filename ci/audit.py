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
_PROC_CALL_RE = re.compile(r'(?:/proc/|\b)([A-Za-z_]\w*)\s*\(')


def _client_dme_paths(root, client_suite=None, client_isolated=False):
    root = Path(root).resolve()
    if client_isolated:
        units = report.load_client_isolated_manifest(root)
        if client_suite:
            matched = [root / u["dme"] for u in units if u["stem"] == client_suite]
            return matched
        return [root / u["dme"] for u in units]
    client_dir = root / "client"
    if not client_dir.is_dir():
        return []
    if client_suite:
        target = client_dir / f"{client_suite}.dme"
        return [target] if target.is_file() else []
    return [p for p in sorted(client_dir.glob("*.dme")) if p.name != "interactive.dme"]


def _client_source_paths(root, client_suite=None, client_isolated=False):
    root_resolved = Path(root).resolve()
    paths = []
    seen = set()
    for dme in _client_dme_paths(root_resolved, client_suite, client_isolated=client_isolated):
        for src in report._client_suite_sources(dme):
            resolved = src.resolve()
            if resolved not in seen:
                seen.add(resolved)
                paths.append(src)
    return paths


def _read_client_sources(root, client_suite=None, client_isolated=False):
    """Build suite-scoped static assertion ownership via per-suite proc call graphs."""
    root = Path(root).resolve()
    sites = {}
    direct_sites = defaultdict(set)
    targets = defaultdict(set)
    bodies = defaultdict(set)
    case_dirs = {}
    for dme in _client_dme_paths(root, client_suite, client_isolated=client_isolated):
        suite_dir = dme.parent.relative_to(root).as_posix()
        suite_files = report._client_suite_sources(dme)
        proc_bodies = {}
        proc_sites = defaultdict(list)
        case_target = {}
        for path in suite_files:
            source = path.read_text(encoding="utf-8")
            rel = path.relative_to(root).as_posix()
            for case, target in re.findall(r'\b(?:test|\w+_TEST)\("([^"]+)", (/proc/\w+)', source):
                case_target[case] = target
                targets[target].add(case)
                case_dirs[case] = suite_dir
            cur_proc = None
            cur_lines = []
            for n, line in enumerate(source.splitlines(), 1):
                if line.startswith("/"):
                    if cur_proc is not None:
                        proc_bodies[cur_proc] = "\n".join(cur_lines)
                    header = line.split("(")[0].strip()
                    cur_proc = header if header.startswith("/proc/") else None
                    cur_lines = []
                    continue
                if cur_proc is not None:
                    cur_lines.append(line)
                    if re.match(r"\s*CHECK_(EQ|VALUE|CALL)\(", line):
                        proc_sites[cur_proc].append(f"{rel}:{n}")
            if cur_proc is not None:
                proc_bodies[cur_proc] = "\n".join(cur_lines)

        for case, target in case_target.items():
            body = proc_bodies.get(target, "")
            if body and "CHECK_" in body:
                bodies[body.strip()].add(case)
            for s in proc_sites.get(target, ()):
                direct_sites[case].add(s)

        defined_names = {p.removeprefix("/proc/"): p for p in proc_bodies}
        callees = defaultdict(set)
        for proc, body in proc_bodies.items():
            for name in _PROC_CALL_RE.findall(body):
                callee = defined_names.get(name)
                if callee and callee != proc:
                    callees[proc].add(callee)

        proc_owners = defaultdict(set)
        for case, target in case_target.items():
            stack = [target]
            visited = set()
            while stack:
                cur = stack.pop()
                if cur in visited:
                    continue
                visited.add(cur)
                proc_owners[cur].add(case)
                stack.extend(callees.get(cur, ()))

        for proc, site_list in proc_sites.items():
            owners = frozenset(proc_owners.get(proc, ()))
            for s in site_list:
                sites[s] = sites.get(s, frozenset()) | owners

    duplicates = {tuple(sorted(ids)) for ids in [*targets.values(), *bodies.values()] if len(ids) > 1}
    registered = set().union(*targets.values()) if targets else set()
    return sites, registered, duplicates, direct_sites, case_dirs


def read_sources(root, client=False, client_suite=None, client_isolated=False):
    if client:
        sites, registered, duplicates, _, _ = _read_client_sources(root, client_suite, client_isolated=client_isolated)
        return sites, registered, duplicates
    root = Path(root).resolve()
    sites = {}
    targets = defaultdict(set)
    bodies = defaultdict(set)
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


def _strip_dm_comments(text):
    """Strip DM // and nested /* ... */ comments while preserving quotes and line breaks."""
    out = []
    depth = 0
    i = 0
    n = len(text)
    in_str = None
    while i < n:
        ch = text[i]
        nxt = text[i + 1] if i + 1 < n else ""
        if depth > 0:
            if ch == "/" and nxt == "*":
                depth += 1
                i += 2
            elif ch == "*" and nxt == "/":
                depth -= 1
                i += 2
            else:
                if ch == "\n":
                    out.append("\n")
                i += 1
            continue
        if in_str is not None:
            out.append(ch)
            if ch == "\\" and i + 1 < n:
                out.append(nxt)
                i += 2
                continue
            if ch == in_str:
                in_str = None
            i += 1
            continue
        if ch == '"':
            in_str = '"'
            out.append(ch)
            i += 1
        elif ch == "/" and nxt == "*":
            depth = 1
            i += 2
        elif ch == "/" and nxt == "/":
            while i < n and text[i] != "\n":
                i += 1
        else:
            out.append(ch)
            i += 1
    return "".join(out)


def failure_rules(source):
    stripped = _strip_dm_comments(source)
    handler = re.search(r"^/proc/known_failures\(id\)\n(.*?)(?=^/|\Z)", stripped, re.M | re.S)
    if not handler:
        return Counter()
    body = handler[1]
    ids = re.findall(r'if\(id == "([^"]+)"', body)
    for group in re.findall(r'^(?:        |\t\t)if\((".*")\)$', body, re.M):
        ids.extend(re.findall(r'"([^"]+)"', group))
    if not ids and "return list(" in body:
        ids = set(re.findall(r'\btest\("([^"]+)"', stripped))
    return Counter(ids)


def all_failure_rules(root, client=False, client_suite=None, client_isolated=False):
    rules = Counter()
    if client:
        paths = _client_dme_paths(root, client_suite, client_isolated=client_isolated)
    else:
        paths = [root / "compat/known.dm", *root.glob("isolated/*.dme")]
    for path in paths:
        rules.update(failure_rules(path.read_text(encoding="utf-8")))
    return rules


def audit(logs, sources, require_mapped, client=False, client_suite=None, client_isolated=False):
    if client_isolated and not client:
        print("--client-isolated requires --client")
        return 1
    root = report.ROOT
    try:
        if client:
            catalog = report.client_isolated_catalog() if client_isolated else report.client_catalog()
        else:
            catalog = report.catalog()
    except ValueError as exc:
        print(exc)
        return 1
    if client and client_suite:
        available_suites = {case["suite"] for case in catalog.values()}
        if client_suite not in available_suites:
            kind = "isolated client suite" if client_isolated else "client suite"
            print(f"Unknown {kind}  {client_suite}")
            return 1
        catalog = {k: v for k, v in catalog.items() if v["suite"] == client_suite}
    direct_sites = {}
    case_dirs = {}
    two_windows_by_case = {}
    if client:
        sites, registered, duplicates, direct_sites, case_dirs = _read_client_sources(
            root, client_suite=client_suite, client_isolated=client_isolated
        )
        rules = all_failure_rules(root, client=True, client_suite=client_suite, client_isolated=client_isolated)
        if client_isolated:
            iso_units = {u["stem"]: u for u in report.load_client_isolated_manifest(root)}
            for cid, meta in catalog.items():
                unit = iso_units.get(meta.get("suite"))
                if unit and unit.get("mode") == "two_windows":
                    two_windows_by_case[cid] = unit
    else:
        sites, registered, duplicates = read_sources(root)
        rules = all_failure_rules(root)
    hits, executed, listed, blocked = set(), set(), set(), set()
    states_by_case = defaultdict(set)
    unexplained_skips = set()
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
        if sum(1 for line in lines if line.startswith("naptime  DM ")) != 1:
            issues.append(f"Duplicate header  {path}")
            continue
        log_ver = ""
        try:
            platform = "wine" if client else ("windows" if lines[0].endswith("MS Windows") else "linux")
            log_ver, rows = report.parse(text, platform, require_daemon=client)
            for case in rows.keys() - catalog.keys():
                issues.append(f"Unknown result  {case}  {path}")
            if client:
                for case, (st, msg) in rows.items():
                    if st == "s" and not report.is_reviewed_client_skip(case, log_ver, msg):
                        unexplained_skips.add(case)
                        issues.append(f"Disallowed skip  {case}  {path}")
        except ValueError as exc:
            issues.append(f"Bad run  {path}  {exc}")
        ids = {}
        generated = defaultdict(set)
        traced = set()
        traced_sites_by_case = defaultdict(set)
        traced_rows_by_case = defaultdict(list)
        bad = set()
        count = failed = errors = details = 0
        checks = None
        check_totals = None
        for line in lines:
            if line.startswith("CHECK "):
                match = re.fullmatch(r"CHECK (\S+) (\S+:\d+) (PASS|FAIL|ERROR)", line)
                if not match:
                    issues.append(f"Bad check  {line}  {path}")
                    continue
                case, site, state = match.groups()
                site = site.replace("\\", "/").removeprefix("./")
                if "/" not in site:
                    if client_isolated:
                        owner_dir = case_dirs.get(case, "client/isolated")
                        site = f"{owner_dir}/{site}"
                    else:
                        site = ("client/" if client else "isolated/") + site
                failed += state == "FAIL"
                errors += state == "ERROR"
                traced.add(case)
                traced_sites_by_case[case].add(site)
                traced_rows_by_case[case].append((site, state))
                if state != "PASS":
                    bad.add(case)
                if case in ids:
                    issues.append(f"Late check  {case}  {path}")
                if not client and case in GENERATED and site.startswith("isolated/" + GENERATED[case][0] + ":"):
                    generated[case].add(site)
                elif site not in sites:
                    issues.append(f"Wrong site  {case}  {site}  {path}")
                elif client:
                    if case not in sites[site]:
                        issues.append(f"Wrong site  {case}  {site}  {path}")
                elif sites[site] not in (case, None):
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
                states_by_case[case].add(state)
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
                check_totals = (checks, mismatches, exceptions)
                if failed != mismatches or errors > exceptions or details != mismatches + exceptions:
                    issues.append(f"Inconsistent failure counts  {path}")
        for case in traced:
            if ids.get(case) not in ("PASS", "XFAIL", "XPASS") or (case in bad and ids[case] != "XFAIL"):
                issues.append(f"Wrong result  {case}  {path}")
        if client:
            for case in sorted(traced):
                own = direct_sites.get(case)
                if not own or not (traced_sites_by_case[case] & own):
                    issues.append(f"Missing own site  {case}  {path}")
                tw_unit = two_windows_by_case.get(case)
                if tw_unit is not None:
                    tw_roles = tuple(tw_unit.get("roles") or ("A", "B"))
                    tw_per_role = tw_unit.get("expected_checks_per_role") or len(own or ())
                    expected_total = len(tw_roles) * tw_per_role
                    case_rows = traced_rows_by_case[case]
                    if len(case_rows) != expected_total:
                        issues.append(
                            f"Two-window check count mismatch  {case}  got {len(case_rows)} expected {expected_total}  {path}"
                        )
                    site_counts = Counter(s for s, _ in case_rows)
                    for own_site in sorted(own or ()):
                        if site_counts[own_site] != len(tw_roles):
                            issues.append(
                                f"Two-window site count mismatch  {case}  {own_site}  "
                                f"got {site_counts[own_site]} expected {len(tw_roles)}  {path}"
                            )
                    # When archived raw role transcripts sit beside this log, reconcile combined CHECK rows
                    # and check totals against both validated roles.
                    tw_stem = tw_unit["stem"]
                    raw_dir = path.parent.parent / "raw-roles" / log_ver if log_ver else None
                    if raw_dir is not None and raw_dir.is_dir():
                        expected_combined_rows = []
                        expected_role_totals = [0, 0, 0]
                        role_verdicts = set()
                        raw_ok = True
                        for rname in tw_roles:
                            rpath = raw_dir / f"{tw_stem}-role-{rname}.raw.txt"
                            if not rpath.is_file():
                                issues.append(f"Missing archived raw role  {case}  {rname}  {path}")
                                raw_ok = False
                                break
                            rraw = report.read_log(rpath)
                            rlines = rraw.splitlines()
                            hdr_idxs = [i for i, ln in enumerate(rlines) if ln.startswith("naptime  DM ")]
                            if len(hdr_idxs) != 1:
                                issues.append(f"Bad archived raw role header  {case}  {rname}  {path}")
                                raw_ok = False
                                break
                            rtrimmed = rlines[hdr_idxs[0] :]
                            res_idxs = [i for i, ln in enumerate(rtrimmed) if ln.startswith("RESULT ")]
                            done_idxs = [i for i, ln in enumerate(rtrimmed) if ln == "DONE"]
                            if (
                                len(rtrimmed) < 4
                                or len(res_idxs) != 1
                                or len(done_idxs) != 1
                                or done_idxs[0] != len(rtrimmed) - 1
                                or res_idxs[0] != len(rtrimmed) - 2
                            ):
                                issues.append(f"Bad archived raw role terminal pair  {case}  {rname}  {path}")
                                raw_ok = False
                                break
                            try:
                                r_ver, r_parsed_rows = report.parse(
                                    "\n".join(rtrimmed) + "\n", "wine", require_daemon=True
                                )
                            except ValueError as exc:
                                issues.append(f"Bad archived raw role transcript  {case}  {rname}  {exc}  {path}")
                                raw_ok = False
                                break
                            if r_ver != log_ver:
                                issues.append(
                                    f"Archived raw role build mismatch  {case}  {rname}  "
                                    f"got {r_ver} expected {log_ver}  {path}"
                                )
                                raw_ok = False
                                break
                            if set(r_parsed_rows) != {case} or r_parsed_rows[case][0] not in ("p", "b"):
                                issues.append(f"Bad archived raw role verdict  {case}  {rname}  {path}")
                                raw_ok = False
                                break
                            r_state = r_parsed_rows[case][0]
                            role_verdicts.add(r_state)
                            r_rows = []
                            r_seen_sites = set()
                            r_failed_checks = 0
                            r_error_checks = 0
                            r_summary = None
                            for rln in rtrimmed:
                                if rln.startswith("CHECK "):
                                    rm = re.fullmatch(r"CHECK (\S+) (\S+:\d+) (PASS|FAIL|ERROR)", rln)
                                    if not rm or rm.group(1) != case:
                                        issues.append(f"Bad archived raw role check  {case}  {rname}  {path}")
                                        raw_ok = False
                                        break
                                    rsite = rm.group(2).replace("\\", "/").removeprefix("./")
                                    if "/" not in rsite:
                                        rsite = f"{case_dirs.get(case, 'client/isolated')}/{rsite}"
                                    if rsite in r_seen_sites:
                                        issues.append(
                                            f"Duplicate archived raw role site  {case}  {rname}  {rsite}  {path}"
                                        )
                                        raw_ok = False
                                        break
                                    if own and rsite not in own:
                                        issues.append(
                                            f"Unexpected archived raw role site  {case}  {rname}  {rsite}  {path}"
                                        )
                                        raw_ok = False
                                        break
                                    r_seen_sites.add(rsite)
                                    r_chk_state = rm.group(3)
                                    if r_chk_state == "FAIL":
                                        r_failed_checks += 1
                                    elif r_chk_state == "ERROR":
                                        r_error_checks += 1
                                    r_rows.append((rsite, r_chk_state))
                                elif re.match(r"\d+ checks ", rln):
                                    rsm = re.fullmatch(r"(\d+) checks  (\d+) mismatches  (\d+) exceptions", rln)
                                    if not rsm or r_summary is not None:
                                        issues.append(f"Bad archived raw role summary  {case}  {rname}  {path}")
                                        raw_ok = False
                                        break
                                    r_summary = tuple(map(int, rsm.groups()))
                            if not raw_ok:
                                break
                            if own and r_seen_sites != own:
                                missing_sites = sorted(own - r_seen_sites)
                                issues.append(
                                    f"Missing archived raw role site(s)  {case}  {rname}  {missing_sites}  {path}"
                                )
                                raw_ok = False
                                break
                            if len(r_rows) != tw_per_role:
                                issues.append(
                                    f"Archived raw role check count mismatch  {case}  {rname}  "
                                    f"got {len(r_rows)} expected {tw_per_role}  {path}"
                                )
                                raw_ok = False
                                break
                            if (
                                r_summary is None
                                or r_summary[0] != len(r_rows)
                                or (r_state == "p" and (r_failed_checks or r_error_checks or r_summary[1] or r_summary[2]))
                            ):
                                issues.append(f"Bad archived raw role totals  {case}  {rname}  {path}")
                                raw_ok = False
                                break
                            expected_combined_rows.extend(r_rows)
                            for idx_t in range(3):
                                expected_role_totals[idx_t] += r_summary[idx_t]
                        if raw_ok:
                            expected_comb_id = "XFAIL" if "b" in role_verdicts else "PASS"
                            if ids.get(case) != expected_comb_id:
                                issues.append(
                                    f"Two-window combined verdict disagrees with raw roles  {case}  "
                                    f"got {ids.get(case)} expected {expected_comb_id}  {path}"
                                )
                            if case_rows != expected_combined_rows:
                                issues.append(
                                    f"Two-window combined CHECK rows disagree with raw roles  {case}  {path}"
                                )
                            if check_totals != tuple(expected_role_totals):
                                issues.append(
                                    f"Two-window combined check totals disagree with raw roles  {case}  {path}"
                                )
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
    optional_unavailable = set()
    if client and not client_isolated:
        for case in listed - executed:
            suite_name = catalog.get(case, {}).get("suite")
            obs = states_by_case[case]
            # Optional suites (e.g. browser without WebView2 on Ubuntu CI) may report
            # UNAVAILABLE on eligible builds alongside UNSUPPORTED or explicitly
            # reviewed case+build safety SKIP entries.
            if (
                suite_name
                and suite_name not in REQUIRED_CLIENT_SUITES
                and "UNAVAILABLE" in obs
                and obs <= {"UNAVAILABLE", "UNSUPPORTED", "SKIP"}
                and case not in unexplained_skips
            ):
                optional_unavailable.add(case)
    # Never swallow unexpected passes into neutral exit 3 in client mode.
    if client:
        for case in sorted(unexpected):
            issues.append(f"Unexpected pass  {case}")
        pending = []
    else:
        pending = [f"Unexpected pass  {case}" for case in sorted(unexpected)]
    for case in sorted(listed - executed):
        if case in optional_unavailable:
            pending.append(f"Runtime unavailable  {case}")
        else:
            issues.append(f"Always skipped  {case}")
    for site in sorted(sites.keys() - hits):
        if not client and sites[site] in blocked:
            pending.append(f"Compiler blocked  {site}")
        elif client and sites[site] and sites[site] <= optional_unavailable:
            pending.append(f"Runtime unavailable  {site}")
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
    parser.add_argument("--client-isolated", action="store_true", help="Audit isolated client units from client/isolated/manifest.json")
    parser.add_argument("--client-suite", default=None, help="Restrict client audit to one suite")
    args = parser.parse_args()
    if args.client_isolated and not args.client:
        parser.error("--client-isolated requires --client")
    if args.client_suite and not args.client:
        parser.error("--client-suite requires --client")
    raise SystemExit(
        audit(
            args.logs,
            args.sources,
            args.require_mapped,
            client=args.client,
            client_suite=args.client_suite,
            client_isolated=args.client_isolated,
        )
    )
