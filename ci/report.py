#!/usr/bin/env python3
import argparse
import json
import os
import re
import shlex
import subprocess
import sys
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "report"
STATES = {"PASS": "p", "FAIL": "f", "ERROR": "e", "XFAIL": "b", "XPASS": "x", "SKIP": "s",
          "UNSUPPORTED": "u", "UNAVAILABLE": "a"}
EXIT_CODES = {"PASS": 0, "FAIL": 1, "ERROR": 2, "NEUTRAL": 3}
NOT_RUN = ("SKIP", "UNSUPPORTED", "UNAVAILABLE")
TRANSITIONS = {
    **{a + b: "regression" for a in "px" for b in "bfes"},
    **{a + b: "fix" for a in "bfes" for b in "px"},
    **{a + "u": "lost support" for a in "pxbfes"},
    **{"u" + b: "new support" for b in "pxbfes"},
    "sb": "runnable with known failure",
}
HEADER = re.compile(r"naptime  DM (\d+\.\d+)(?:  DD (\d+\.\d+)(?:  (UNIX|MS Windows))?)?")
SUMMARY = re.compile(r"^(\d+) passed  (\d+) failed  (\d+) errors  (\d+) known  (\d+) unexpected passes  (\d+) skipped(?:  (\d+) unsupported  (\d+) unavailable)?$", re.M)
RECORD = re.compile(r"^(" + "|".join(STATES) + r") (\S+)(.*)\n((?:  .*\n)*)", re.M)
NOTES = {
    "lists/find/nested_equiv": "Find began matching equivalent lists in 516.1674 and overloaded equality in 516.1689. Membership still checks identity.",
    "movement/pixel/alignment": "Checks repeated movement across tile boundaries with equivalent positive and negative offsets. The original project is unavailable.",
    "world/tick/first": "The forum reports expect a tick at time zero. The reference leaves the first tick unspecified.",
    "flow/scoped_statics": "Checks how often the compiler evaluates the receiver for each assignment form.",
    "flow/safe_statics_and_nonstatic_scoped": "Checks which object changes when the compiler accepts a non-static :: assignment. The reference only permits writes to static variables.",
    "flow/safe_statics_and_nonstatic_scoped/inc": "Checks the receiver of a non-static :: increment accepted by DreamMaker.",
    "compiler/diagnostic/implied": "DreamMaker rejects __IMPLIED_TYPE__ when the source is untyped, even with a typed destination.",
    "compiler/diagnostic/optimize": "DreamMaker requires an explicit on or off after #pragma optimize **.",
    "compiler/diagnostic/inode": "DreamMaker reports that the file does not exist when its inode exceeds 32 bits.",
    "compiler/diagnostic/parent": "The compiler emits an unexpected empty_parent warning.",
    "flow/labels/while": "DreamMaker rejects continue to the inner loop label on 516.1690 through 516.1692.",
}
STANDALONE = {
    "alist/subtract/self": {
        "proc": "/proc/test_alist_subtract_self",
        "deps": (),
    },
    "text/article/gender": {
        "proc": "/proc/test_text_article_gender",
        "deps": ("/datum/noun",),
    },
}
STANDALONE_MACROS = {"CHECK_EQ", "CHECK_VALUE", "CHECK_CALL"}


def _scan_line(line, comment_depth=0, ml_string=None, in_directive=False):
    pos = 0
    n = len(line)
    kind = "directive" if in_directive else "empty"
    directive_name = None
    saw_comment = comment_depth > 0
    saw_comment_before_code = False
    continuing_directive = in_directive
    saw_line_comment = False
    last_code_ch = None
    in_raw_str = False
    str_stack = []

    while pos < n:
        if comment_depth > 0:
            open_i = line.find("/*", pos)
            close_i = line.find("*/", pos)
            if open_i != -1 and (close_i == -1 or open_i < close_i):
                comment_depth += 1
                pos = open_i + 2
            elif close_i != -1:
                comment_depth -= 1
                pos = close_i + 2
            else:
                pos = n
                break
            continue

        if ml_string is not None:
            kind = "code"
            if ml_string == '@{"':
                end_i = line.find('"}', pos)
                if end_i == -1:
                    pos = n
                    break
                ml_string = None
                last_code_ch = "}"
                pos = end_i + 2
                continue
            ch = line[pos]
            if ch == "\\" and pos + 1 < n:
                last_code_ch = line[pos + 1]
                pos += 2
                continue
            if line.startswith('"}', pos):
                ml_string = None
                last_code_ch = "}"
                pos += 2
                continue
            last_code_ch = ch
            pos += 1
            continue

        if in_raw_str:
            end_i = line.find('"', pos)
            if end_i == -1:
                pos = n
                break
            in_raw_str = False
            last_code_ch = '"'
            pos = end_i + 1
            continue

        if str_stack and str_stack[-1] == 0:
            ch = line[pos]
            if ch == "\\" and pos + 1 < n:
                last_code_ch = line[pos + 1]
                pos += 2
                continue
            if ch == '"':
                str_stack.pop()
                last_code_ch = '"'
                pos += 1
                continue
            if ch == "[":
                str_stack[-1] = 1
                last_code_ch = "["
                pos += 1
                continue
            last_code_ch = ch
            pos += 1
            continue

        ch = line[pos]
        if ch.isspace():
            pos += 1
            continue
        if line.startswith("//", pos):
            saw_line_comment = True
            pos = n
            break
        if line.startswith("/*", pos):
            saw_comment = True
            comment_depth = 1
            pos += 2
            continue
        if kind == "empty" and ch == "#" and not saw_comment and not str_stack:
            kind = "directive"
            continuing_directive = True
            m = re.match(r"#\s*([A-Za-z_]\w*)", line[pos:])
            directive_name = m.group(1) if m else ""
            last_code_ch = line[pos + (m.end() if m else 1) - 1]
            pos += m.end() if m else 1
            continue
        if kind == "empty":
            kind = "code"
            if saw_comment:
                saw_comment_before_code = True
        if line.startswith('@{"', pos):
            ml_string = '@{"'
            last_code_ch = '"'
            pos += 3
            continue
        if line.startswith('{"', pos):
            ml_string = '{"'
            last_code_ch = '"'
            pos += 2
            continue
        if line.startswith('@"', pos):
            in_raw_str = True
            last_code_ch = '"'
            pos += 2
            continue
        if ch == '"':
            str_stack.append(0)
            last_code_ch = '"'
            pos += 1
            continue
        if str_stack:
            if ch == "[":
                str_stack[-1] += 1
            elif ch == "]":
                str_stack[-1] -= 1
        last_code_ch = ch
        pos += 1

    next_directive = (
        continuing_directive
        and comment_depth == 0
        and ml_string is None
        and not saw_line_comment
        and last_code_ch == "\\"
    )
    return comment_depth, ml_string, next_directive, kind, directive_name, saw_comment_before_code


def _is_top_level_decl(line):
    return line.startswith("var/") or (line.startswith("/") and not line.startswith(("//", "/*")))


def _probe_after_block(lines, start_idx, header, path):
    idx = start_idx
    comment_depth = 0
    ml_string = None
    in_directive = False
    branch_decl_stack = []
    saw_directive = False

    def fail():
        if saw_directive or lines[start_idx].startswith("#"):
            raise ValueError(f"Preprocessor directive not allowed in standalone block {header} ({path})")
        raise ValueError(f"Ambiguous column-one comment continuation in standalone block {header} ({path})")

    while idx < len(lines):
        line = lines[idx]
        prev_open = comment_depth > 0 or ml_string is not None or in_directive
        comment_depth, ml_string, in_directive, kind, directive_name, saw_comment_before_code = _scan_line(
            line, comment_depth, ml_string, in_directive
        )
        if prev_open:
            if kind == "code" and saw_comment_before_code and (not branch_decl_stack or not branch_decl_stack[-1]):
                fail()
            idx += 1
            continue
        if kind == "empty":
            idx += 1
            continue
        if kind == "directive":
            saw_directive = True
            if directive_name in ("if", "ifdef", "ifndef"):
                branch_decl_stack.append(branch_decl_stack[-1] if branch_decl_stack else False)
            elif directive_name in ("else", "elif"):
                if branch_decl_stack:
                    branch_decl_stack[-1] = branch_decl_stack[-2] if len(branch_decl_stack) > 1 else False
            elif directive_name == "endif":
                if branch_decl_stack:
                    branch_decl_stack.pop()
            idx += 1
            continue
        if saw_comment_before_code:
            if not branch_decl_stack or not branch_decl_stack[-1]:
                fail()
            idx += 1
            continue
        if not branch_decl_stack:
            if line[0].isspace() or not _is_top_level_decl(line):
                fail()
            return
        if not branch_decl_stack[-1]:
            if line[0].isspace() or not _is_top_level_decl(line):
                fail()
            branch_decl_stack[-1] = True
        idx += 1

    if comment_depth > 0 or ml_string is not None or in_directive or branch_decl_stack:
        fail()


def extract_dm_block(source, header, path):
    lines = source.splitlines()
    if header.startswith("/proc/"):
        starts = [i for i, line in enumerate(lines) if line.startswith(header + "(")]
    else:
        starts = [i for i, line in enumerate(lines) if line.rstrip() == header]
    if len(starts) != 1:
        raise ValueError(f"Expected 1 definition of {header} in {path}, found {len(starts)}")
    start = starts[0]
    comment_depth, ml_string, in_directive, *_ = _scan_line(lines[start])
    end = start + 1
    while end < len(lines):
        line = lines[end]
        if comment_depth > 0 or ml_string is not None or in_directive:
            comment_depth, ml_string, in_directive, *_ = _scan_line(line, comment_depth, ml_string, in_directive)
            end += 1
            continue
        if line and not line[0].isspace():
            if line.startswith(("#", "//", "/*")):
                # A directive or column-one comment followed by indented lines or non-declaration
                # text means extraction could silently omit checks from the proc/type body.
                _probe_after_block(lines, end, header, path)
            elif not _is_top_level_decl(line):
                raise ValueError(f"Ambiguous column-one continuation in standalone block {header} ({path})")
            break
        comment_depth, ml_string, in_directive, kind, *_ = _scan_line(line)
        if kind == "directive":
            raise ValueError(f"Preprocessor directive not allowed in standalone block {header} ({path})")
        end += 1
    if comment_depth > 0 or ml_string is not None or in_directive:
        raise ValueError(f"Unclosed comment or multiline string in standalone block {header} ({path})")
    while end > start + 1 and not lines[end - 1].strip():
        end -= 1
    block_lines = lines[start:end]
    if len(block_lines) < 2:
        raise ValueError(f"Empty standalone block {header} ({path})")
    for line in block_lines:
        stripped = line.lstrip()
        if stripped.startswith("#"):
            raise ValueError(f"Preprocessor directive not allowed in standalone block {header} ({path})")
    return "\n".join(block_lines)


def build_standalone(case_id, rel_file, spec, root=ROOT):
    path = root / rel_file.split("#", 1)[0]
    source = path.read_text(encoding="utf-8")
    blocks = [extract_dm_block(source, dep, path) for dep in spec["deps"]]
    proc_block = extract_dm_block(source, spec["proc"], path)
    blocks.append(proc_block)
    combined = "\n\n".join(blocks)
    used_checks = set(re.findall(r"\bCHECK_[A-Z_]+\b", combined))
    unsupported_checks = used_checks - STANDALONE_MACROS
    if unsupported_checks:
        raise ValueError(f"Unsupported assertion macros in standalone {case_id}: {sorted(unsupported_checks)}")
    if re.search(r"\b(?:global|world|known_failures)\b", combined):
        raise ValueError(f"Disallowed global/world reference in standalone {case_id}")
    proc_name = spec["proc"].removeprefix("/proc/")
    parts = [
        f"// Standalone reproduction for {case_id}",
        "// Save as repro.dme, then run:",
        "//   DreamMaker repro.dme",
        "//   DreamDaemon repro.dmb -close -invisible -safe",
        "",
    ]
    if "CHECK_EQ" in used_checks or "CHECK_VALUE" in used_checks or "CHECK_CALL" in used_checks:
        parts.append("#define CHECK_EQ(actual, expected) nt_check(actual, expected, #actual)")
    if "CHECK_VALUE" in used_checks:
        parts.append("#define CHECK_VALUE(actual, expected) if(1) { try { nt_check(actual, expected, #actual) } catch(var/exception/nt_e) { nt_err(nt_e) } }")
    if "CHECK_CALL" in used_checks:
        parts.append("#define CHECK_CALL(action) if(1) { try { action; nt_check(1, 1, #action) } catch(var/exception/nt_e) { nt_err(nt_e) } }")
    parts.extend([
        "",
        "var/nt_failed = 0",
        "",
        "/proc/nt_val(v)",
        "    if(isnull(v))",
        '        return "null"',
        "    if(istext(v))",
        "        return json_encode(v)",
        "    if(isnum(v))",
        "        return num2text(v, 12)",
        "    if(islist(v))",
        '        return "list([length(v)])"',
        '    return "[v]"',
        "",
        "/proc/nt_check(actual, expected, expr)",
        "    if(isnull(actual) == isnull(expected) && isnum(actual) == isnum(expected) && istext(actual) == istext(expected) && actual == expected)",
        "        return",
        "    nt_failed++",
        '    world.log << "FAIL  [expr] expected [nt_val(expected)] got [nt_val(actual)]"',
    ])
    if "CHECK_VALUE" in used_checks or "CHECK_CALL" in used_checks:
        parts.extend([
            "",
            "/proc/nt_err(exception/e)",
            "    nt_failed++",
            '    world.log << "ERROR  [trimtext(e.name)]"',
        ])
    parts.extend([
        "",
        combined,
        "",
        "/world/New()",
        '    world.log << "DM [DM_VERSION].[DM_BUILD]  DD [world.byond_version].[world.byond_build]  [world.system_type]"',
        "    try",
        f"        {proc_name}()",
        "    catch(var/exception/e)",
        "        nt_failed++",
        '        world.log << "ERROR  [trimtext(e.name)]"',
        '    world.log << (nt_failed ? "RESULT FAIL" : "RESULT PASS")',
        "    del(world)",
    ])
    return "\n".join(parts) + "\n"


REPORT_ID = re.compile(r"^\d{5,}$")
SHELL_CONTROL = {"||", "&&", ";", "|"}


def _read_tsv(path):
    return dict(line.split("\t", 1) for line in path.read_text(encoding="utf-8").splitlines() if line.strip())


def lookup(name):
    return _read_tsv(ASSETS / name)


def registrations(source, path):
    if re.search(r'^[ \t]*#(?:else|endif)[ \t]+[^\n]*\b(?:test|skip|unsupported|unavailable|\w+_TEST)\(', source, re.M):
        raise ValueError(f"Registration after a directive in {path}")
    return re.findall(r'\b(?:test|\w+_TEST)\("([^"]+)", (/proc/\w+)(.*)', source)


def dm_reports(args, path):
    text = args.lstrip()
    if text.startswith(")"):
        return []
    if not text.startswith(","):
        raise ValueError(f"Unexpected registration arguments {args!r} in {path}")
    depth = 0
    in_string = False
    escape = False
    chars = []
    closed = False
    for ch in text[1:]:
        if in_string:
            chars.append(ch)
            if escape:
                escape = False
            elif ch == "\\":
                escape = True
            elif ch == '"':
                in_string = False
            continue
        if ch == '"':
            in_string = True
            chars.append(ch)
        elif ch == "(":
            depth += 1
            chars.append(ch)
        elif ch == ")":
            if depth == 0:
                closed = True
                break
            depth -= 1
            chars.append(ch)
        elif ch == "," and depth == 0:
            closed = True
            break
        else:
            chars.append(ch)
    if not closed or depth != 0:
        raise ValueError(f"Unclosed registration arguments {args!r} in {path}")
    expr = "".join(chars).strip()
    if not expr or expr == "null":
        return []
    if REPORT_ID.fullmatch(expr):
        return [expr]
    match = re.fullmatch(r"list\(\s*(\d+(?:\s*,\s*\d+)*)\s*\)", expr)
    if match:
        ids = re.findall(r"\d+", match[1])
        if all(REPORT_ID.fullmatch(i) for i in ids):
            return ids
    raise ValueError(f"Invalid report argument {expr!r} in {path}")


def shell_reports(line, kind, path):
    lexer = shlex.shlex(line, posix=True, punctuation_chars="|&;")
    lexer.whitespace_split = True
    tokens = list(lexer)
    index = 4 if kind == "probe" else 2
    if len(tokens) <= index or tokens[index] in SHELL_CONTROL:
        return []
    ids = []
    for part in re.split(r"[\s,]+", tokens[index].strip()):
        if not part:
            continue
        if not REPORT_ID.fullmatch(part):
            raise ValueError(f"Invalid report ID {part!r} in {path}: {line}")
        ids.append(part)
    return ids


def _skip_first_arg(args, path):
    text = args.lstrip()
    if not text.startswith(","):
        raise ValueError(f"Unexpected registration arguments {args!r} in {path}")
    depth = 0
    in_string = False
    escape = False
    for idx, ch in enumerate(text[1:], 1):
        if in_string:
            if escape:
                escape = False
            elif ch == "\\":
                escape = True
            elif ch == '"':
                in_string = False
            continue
        if ch == '"':
            in_string = True
        elif ch == "(":
            depth += 1
        elif ch == ")":
            if depth == 0:
                return ")"
            depth -= 1
        elif ch == "," and depth == 0:
            return text[idx:]
    raise ValueError(f"Unclosed registration arguments {args!r} in {path}")


def _mark_exact(cases):
    for name, case in cases.items():
        parent = name.rpartition("/")[0]
        while parent:
            if parent in cases and cases[parent]["suite"] == case["suite"]:
                cases[parent]["exact"] = True
            parent = parent.rpartition("/")[0]


def _client_suite_sources(dme_path):
    """Return [dme_path, ...local #include "*.dm" files...] in deterministic order."""
    paths = [dme_path]
    seen = {dme_path.resolve()}
    queue = [dme_path]
    while queue:
        cur = queue.pop(0)
        text = cur.read_text(encoding="utf-8")
        for match in re.finditer(r'^\s*#include\s+"([^"]+\.dm)"', text, re.MULTILINE):
            inc = (cur.parent / match.group(1)).resolve()
            if inc in seen or not inc.is_file():
                continue
            try:
                inc.relative_to(dme_path.parent.resolve())
            except ValueError:
                continue
            seen.add(inc)
            paths.append(inc)
            queue.append(inc)
    return paths


def client_catalog(root=None):
    base = ROOT if root is None else Path(root)
    assets = ASSETS if root is None else base / "report"
    reports_map = lookup("reports.tsv") if root is None else _read_tsv(assets / "reports.tsv")
    client_topics_path = assets / "client_topics.tsv"
    topics = _read_tsv(client_topics_path) if client_topics_path.is_file() else {}
    cases = {}
    client_dir = base / "client"
    if client_dir.is_dir():
        for path in sorted(client_dir.glob("*.dme")):
            if path.name == "interactive.dme":
                continue
            suite = path.stem
            suite_files = _client_suite_sources(path)
            proc_locs = {}
            for src_path in suite_files:
                src_text = src_path.read_text(encoding="utf-8")
                src_rel = src_path.relative_to(base).as_posix()
                for i, line in enumerate(src_text.splitlines(), 1):
                    if line.startswith("/proc/"):
                        proc_locs[line.split("(")[0]] = f"{src_rel}#L{i}"
            for src_path in suite_files:
                source = src_path.read_text(encoding="utf-8")
                rel = src_path.relative_to(base).as_posix()
                for name, proc, args in registrations(source, src_path):
                    if proc not in proc_locs:
                        raise ValueError(f"Missing test target {proc} for {name} in {src_path}")
                    if name in cases:
                        raise ValueError(f"Duplicate test {name}")
                    cases[name] = dict(
                        id=name,
                        suite=suite,
                        file=proc_locs[proc],
                        refs=topics.get(name, "").split(),
                        bugs=list(dm_reports(args, src_path)),
                    )
                for lineno, line in enumerate(source.splitlines(), 1):
                    stripped = line.lstrip()
                    if stripped.startswith("//"):
                        continue
                    for name, args in re.findall(r'\b(?:skip|unsupported|unavailable)\("([^"]+)"(.*)', line):
                        bugs = dm_reports(_skip_first_arg(args, src_path), src_path)
                        if name not in cases:
                            cases[name] = dict(
                                id=name,
                                suite=suite,
                                file=f"{rel}#L{lineno}",
                                refs=topics.get(name, "").split(),
                                bugs=list(bugs),
                            )
                        elif cases[name]["suite"] != suite:
                            raise ValueError(f"Duplicate test {name}")
                        else:
                            for bug in bugs:
                                if bug not in cases[name]["bugs"]:
                                    cases[name]["bugs"].append(bug)
    _mark_exact(cases)
    stale = topics.keys() - cases.keys()
    if stale:
        raise ValueError(f"Unknown topic links: {sorted(stale)}")
    missing = {n for case in cases.values() for n in case["bugs"]} - reports_map.keys()
    if missing:
        raise ValueError(f"Missing report titles: {sorted(missing)}")
    return cases


def select_client_suites(filter_prefix="", exact=False, root=None):
    cases = client_catalog(root)
    if not filter_prefix:
        return sorted({case["suite"] for case in cases.values()})
    prefix = filter_prefix + "/"
    matched = {
        case["suite"]
        for name, case in cases.items()
        if name == filter_prefix or (not exact and name.startswith(prefix))
    }
    return sorted(matched)


def interactive_catalog(root=None):
    base = ROOT if root is None else Path(root)
    assets = ASSETS if root is None else base / "report"
    reports_map = lookup("reports.tsv") if root is None else _read_tsv(assets / "reports.tsv")
    path = base / "client" / "interactive.dme"
    if not path.is_file():
        return {}
    source = path.read_text(encoding="utf-8")
    lines = {line.split("(")[0]: i for i, line in enumerate(source.splitlines(), 1) if line.startswith("/proc/")}
    rel = path.relative_to(base).as_posix()
    cases = {}
    for name, proc, args in registrations(source, path):
        if proc not in lines:
            raise ValueError(f"Missing test target {proc} for {name} in {path}")
        if name in cases:
            raise ValueError(f"Duplicate test {name}")
        cases[name] = dict(
            id=name,
            suite="interactive",
            file=f"{rel}#L{lines[proc]}",
            refs=[],
            bugs=list(dm_reports(args, path)),
        )
    _mark_exact(cases)
    missing = {n for case in cases.values() for n in case["bugs"]} - reports_map.keys()
    if missing:
        raise ValueError(f"Missing report titles: {sorted(missing)}")
    return cases


# Explicitly reviewed client safety skips permitted to remain neutral on their
# specific affected build range. All other client SKIP outcomes fail the gate.
REVIEWED_CLIENT_SAFETY_SKIPS = {
    "client/browser/lifecycle/remove_focused": lambda v: v[0] == 516 and v[1] < 1683,
    "client/input/macro/click_missing_args": lambda v: v[0] == 515 and v[1] <= 1645,
    "client/rendering/maptext/malformed_css": lambda v: v == (516, 1676),
}
REVIEWED_CLIENT_SAFETY_SKIP_REASONS = {
    "client/rendering/maptext/malformed_css": "516.1676 malformed CSS hotfix guard",
}


def is_reviewed_client_skip(case_id, version, reason):
    reason_text = str(reason).strip() if reason is not None else ""
    if not reason_text:
        return False
    expected_reason = REVIEWED_CLIENT_SAFETY_SKIP_REASONS.get(case_id)
    if expected_reason is not None and reason_text != expected_reason:
        return False
    pred = REVIEWED_CLIENT_SAFETY_SKIPS.get(case_id)
    if pred is None or not version:
        return False
    parts = str(version).split(".")
    if len(parts) != 2:
        return False
    try:
        parsed = (int(parts[0]), int(parts[1]))
    except ValueError:
        return False
    return bool(pred(parsed))


def summarize_manual_outcomes(
    path,
    expected_cases=None,
    *,
    expected_build=None,
    expected_environment=None,
    registered_cases=None,
):
    file_path = Path(path)
    if not file_path.is_file():
        raise ValueError(f"Missing manual outcomes log: {file_path}")
    records = []
    required_keys = ("run", "build", "environment", "fixture_rev", "case_id", "trial_token", "attempt", "action")
    for lineno, line in enumerate(file_path.read_text(encoding="utf-8").splitlines(), 1):
        stripped = line.strip()
        if not stripped:
            continue
        try:
            rec = json.loads(stripped)
        except json.JSONDecodeError as exc:
            raise ValueError(f"Malformed JSON in manual outcomes at {file_path}:{lineno}: {exc}") from exc
        if not isinstance(rec, dict):
            raise ValueError(f"Malformed manual outcome record at {file_path}:{lineno}")
        missing_keys = [
            k for k in required_keys if k not in rec or rec[k] is None or (isinstance(rec[k], str) and not rec[k].strip())
        ]
        if missing_keys:
            raise ValueError(f"Missing fields {missing_keys} at {file_path}:{lineno}")
        attempt = rec["attempt"]
        if not isinstance(attempt, int) or isinstance(attempt, bool) or attempt < 1:
            raise ValueError(f"Invalid attempt {attempt!r} at {file_path}:{lineno}")
        records.append(rec)
    if not records:
        raise ValueError(f"Manual outcomes log is empty: {file_path}")

    allowed_registered = set(registered_cases) if registered_cases is not None else None
    allowed_selected = set(expected_cases) if expected_cases is not None else None
    seen_tokens = set()
    case_state = {}
    replays = 0
    interruptions = 0
    ever_failed = set()
    run_id = None
    build_id = None
    env_name = None
    fixture_rev = None
    for rec in records:
        cur_run = str(rec["run"]).strip()
        cur_build = str(rec["build"]).strip()
        cur_env = str(rec["environment"]).strip()
        cur_rev = str(rec["fixture_rev"]).strip()
        if run_id is None:
            run_id = cur_run
        elif cur_run != run_id:
            raise ValueError(f"Mismatched manual run ID {cur_run!r} (expected {run_id!r})")
        if build_id is None:
            build_id = cur_build
        elif cur_build != build_id:
            raise ValueError(f"Mismatched manual build {cur_build!r} (expected {build_id!r})")
        if env_name is None:
            env_name = cur_env
        elif cur_env != env_name:
            raise ValueError(f"Mismatched manual environment {cur_env!r} (expected {env_name!r})")
        if fixture_rev is None:
            fixture_rev = cur_rev
        elif cur_rev != fixture_rev:
            raise ValueError(f"Mismatched manual fixture_rev {cur_rev!r} (expected {fixture_rev!r})")
        if expected_build is not None and cur_build != str(expected_build):
            raise ValueError(f"Unexpected manual build {cur_build!r} (expected {expected_build!r})")
        if expected_environment is not None and cur_env != str(expected_environment):
            raise ValueError(f"Unexpected manual environment {cur_env!r} (expected {expected_environment!r})")

        cid = str(rec["case_id"]).strip()
        if not cid.startswith("client/interactive/"):
            raise ValueError(f"Unregistered manual case {cid!r}")
        if allowed_registered is not None and cid not in allowed_registered:
            raise ValueError(f"Unregistered manual case {cid!r}")
        if allowed_selected is not None and cid not in allowed_selected:
            raise ValueError(f"Unselected manual case {cid!r}")

        tok = str(rec["trial_token"]).strip()
        attempt = rec["attempt"]
        action = str(rec["action"]).strip().lower()
        if action not in ("pass", "fail", "skip", "replay", "interrupted", "interrupt"):
            raise ValueError(f"Unknown manual action {rec['action']!r} for {cid}")
        if tok in seen_tokens:
            raise ValueError(f"Duplicate manual action for token {tok!r} on {cid}")
        seen_tokens.add(tok)

        info = case_state.setdefault(cid, {"last_attempt": 0, "final": None, "pending_replay": False})
        if attempt != info["last_attempt"] + 1:
            raise ValueError(f"Non-increasing attempt {attempt} after {info['last_attempt']} for {cid}")
        if action == "replay":
            if info["final"] is not None:
                raise ValueError(f"Illegal Replay after terminal {info['final']!r} for {cid}")
            replays += 1
            info["last_attempt"] = attempt
            info["pending_replay"] = True
        elif action in ("interrupted", "interrupt"):
            if info["final"] is not None:
                raise ValueError(f"Illegal Interrupted after terminal {info['final']!r} for {cid}")
            interruptions += 1
            info["last_attempt"] = attempt
            info["final"] = "interrupted"
            info["pending_replay"] = False
        else:
            if info["final"] is not None:
                raise ValueError(f"Duplicate terminal action {action!r} after {info['final']!r} for {cid}")
            info["last_attempt"] = attempt
            info["final"] = action
            info["pending_replay"] = False
            if action == "fail":
                ever_failed.add(cid)

    finals = {cid: st["final"] for cid, st in case_state.items() if st["final"] is not None}
    incomplete_replays = sorted(cid for cid, st in case_state.items() if st["final"] is None)
    missing_expected = sorted(allowed_selected - set(finals)) if allowed_selected is not None else []
    counts = Counter(finals.values())
    if incomplete_replays or (missing_expected and not interruptions):
        verdict_name, code = "ERROR", 2
    elif ever_failed or counts["fail"]:
        verdict_name, code = "FAIL", 1
    elif not finals or counts["skip"] or interruptions or missing_expected:
        verdict_name, code = "NEUTRAL", 3
    else:
        verdict_name, code = "PASS", 0
    return {
        "run": run_id,
        "build": build_id,
        "environment": env_name,
        "fixture_rev": fixture_rev,
        "verdict": verdict_name,
        "exit_code": code,
        "final_outcomes": finals,
        "incomplete_replays": incomplete_replays,
        "missing_expected": missing_expected,
        "counts": {
            "pass": counts["pass"],
            "fail": counts["fail"],
            "skip": counts["skip"],
            "replay": replays,
            "interrupted": interruptions,
        },
        "total_records": len(records),
    }


def catalog(client=False):
    if client:
        return client_catalog()
    topics = lookup("topics.tsv")
    cases = {}

    def add(name, suite, path, bugs):
        if name in cases:
            raise ValueError(f"Duplicate test {name}")
        cases[name] = dict(id=name, suite=suite, file=path, refs=topics.get(name, "").split(),
                           bugs=list(bugs))
        if name in NOTES:
            cases[name]["note"] = NOTES[name]

    for path in [*ROOT.glob("tests/*.dm"), *ROOT.glob("isolated/*.dme")]:
        suite = "main" if path.suffix == ".dm" else path.stem
        source = path.read_text(encoding="utf-8")
        lines = {line.split("(")[0]: i for i, line in enumerate(source.splitlines(), 1) if line.startswith("/proc/")}
        for name, proc, args in registrations(source, path):
            if proc in lines:
                file = f"{path.relative_to(ROOT).as_posix()}#L{lines[proc]}"
            else:
                file = f"isolated/{suite}.sh"
            add(name, suite, file, dm_reports(args, path))
            if name in STANDALONE:
                if STANDALONE[name]["proc"] != proc:
                    raise ValueError(f"Standalone proc mismatch for {name}: expected {STANDALONE[name]['proc']}, registered {proc}")
                cases[name]["standalone"] = build_standalone(name, file, STANDALONE[name], ROOT)

    for suite in ("diagnostics", "flist_accented", "logging", "progress", "world_del", "compiler_projects"):
        script = f"isolated/{suite}.sh"
        for line in (ROOT / script).read_text(encoding="utf-8").splitlines():
            if line.startswith("probe "):
                key = line.split()[1]
                file = f"isolated/diagnostics/{key}.dme"
                add("compiler/diagnostic/" + key, suite, file if (ROOT / file).exists() else script,
                    shell_reports(line, "probe", script))
            elif line.startswith("select_case "):
                add(line.split()[1], suite, script, shell_reports(line, "select_case", script))
    _mark_exact(cases)
    stale = topics.keys() - cases.keys()
    if stale:
        raise ValueError(f"Unknown topic links: {sorted(stale)}")
    missing = {n for case in cases.values() for n in case["bugs"]} - lookup("reports.tsv").keys()
    if missing:
        raise ValueError(f"Missing report titles: {sorted(missing)}")
    stale_standalone = STANDALONE.keys() - cases.keys()
    if stale_standalone:
        raise ValueError(f"Unknown standalone cases: {sorted(stale_standalone)}")
    return cases


def verdict(states):
    if "e" in states:
        return "ERROR"
    if "f" in states:
        return "FAIL"
    if states & {"s", "x"} or states <= {"u", "a"}:
        return "NEUTRAL"
    return "PASS"


def parse(text, platform, require_daemon=False):
    lines = text.splitlines()
    header = HEADER.fullmatch(lines[0]) if lines else None
    diagnostics = [line for line in lines if line.startswith(("BUG:", "runtime error:"))]
    if not header or len(lines) < 5 or lines[-1] != "DONE":
        if diagnostics:
            raise ValueError(f"Unexpected engine error  {diagnostics[0]}")
        raise ValueError("Incomplete run")
    version, daemon, system = header.groups()
    if require_daemon and (not daemon or not system):
        raise ValueError("Missing daemon or platform header")
    if daemon and daemon != version:
        raise ValueError("Compiler and daemon versions differ")
    if system and system != ("UNIX" if platform == "linux" else "MS Windows"):
        raise ValueError(f"Wrong platform for {system}")
    if any(line.startswith(("naptime  DM ", "RESULT ", "DONE")) for line in lines[1:-2]):
        raise ValueError("Repeated run")
    rows = {}
    counts = Counter()
    for status, name, reason, details in RECORD.findall(text):
        if name in rows:
            raise ValueError(f"Duplicate test {name}")
        message = (reason.strip() + "\n" + re.sub("^  ", "", details, flags=re.M)).strip()
        if system and status == "XFAIL" and not details.strip():
            raise ValueError(f"Missing failure details for {name}")
        if status in ("PASS", "XPASS", *NOT_RUN) and details:
            raise ValueError(f"Unexpected failure details for {name}")
        rows[name] = (STATES[status], message)
        counts[status] += 1
    http_map = {
        "BUG: Http error: HTTP server returned unexpected status: 404": "http/status",
        "BUG: Http error: HTTP server returned unexpected status: 204": "http/status_204",
        "BUG: Http error: HTTP server returned unexpected status: 403": "http/status_403",
    }
    expected_http = (
        {case for case in http_map.values() if rows.get(case, (None,))[0] == "b"}
        if version == "516.1664"
        else set()
    )
    if diagnostics or expected_http:
        memory = (diagnostics == ["BUG: Out of memory."] and platform == "linux"
                  and rows == {"lists/insert/memory": ("p", "")})
        http = False
        if (version == "516.1664"
                and bool(rows) and all(name.startswith("http/") for name in rows)
                and len(diagnostics) == len(set(diagnostics))
                and all(line in http_map for line in diagnostics)):
            seen_cases = set()
            pending = None
            http = True
            for line in lines:
                if line in http_map:
                    if pending is not None:
                        http = False
                        break
                    pending = http_map[line]
                elif match := re.match(r"^(PASS|FAIL|ERROR|XFAIL|XPASS|SKIP|UNSUPPORTED|UNAVAILABLE) (\S+)(?:  .*)?$", line):
                    if pending is not None:
                        if match[1] != "XFAIL" or match[2] != pending:
                            http = False
                            break
                        seen_cases.add(pending)
                        pending = None
            if pending is not None or seen_cases != expected_http:
                http = False
        modpath = (diagnostics == ["BUG: Attempted to write ref type 41"]
                   and set(rows) == {"savefile/paths/modified_type"}
                   and rows["savefile/paths/modified_type"][0] == "b")
        if not (memory or http or modpath):
            if diagnostics:
                raise ValueError(f"Unexpected engine error  {diagnostics[0]}")
            missing = ", ".join(sorted(expected_http))
            raise ValueError(f"Missing expected HTTP diagnostic for {missing}")
    summaries = SUMMARY.findall(text)
    if not rows or len(summaries) != 1 or tuple(int(n or 0) for n in summaries[0]) != tuple(counts[k] for k in STATES):
        raise ValueError("Missing or inconsistent results. Use --verbose")
    result = verdict({state for state, _ in rows.values()})
    if lines[-2] != "RESULT " + result:
        raise ValueError("Wrong result")
    return version, rows


def revision():
    try:
        return subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True,
                                       stderr=subprocess.DEVNULL).strip()
    except (OSError, subprocess.CalledProcessError):
        return "main"


def repository():
    if os.environ.get("GITHUB_REPOSITORY"):
        return os.environ["GITHUB_REPOSITORY"]
    try:
        remote = subprocess.check_output(["git", "config", "--get", "remote.origin.url"], cwd=ROOT,
                                         text=True, stderr=subprocess.DEVNULL).strip()
    except (OSError, subprocess.CalledProcessError):
        return "auxtools/naptime"
    match = re.fullmatch(r"(?:https://github\.com/|git@github\.com:)([\w-]+/naptime)(?:\.git)?", remote)
    return match[1] if match else "auxtools/naptime"


def assemble(cases, logs, all_suites=False, requested=(), require_daemon=False):
    runs = {key: {} for key in requested}
    names = set()
    observed = set()
    for platform, label, text in logs:
        try:
            version, rows = parse(text, platform, require_daemon=require_daemon)
            target = runs.setdefault(platform, {}).setdefault(version, {})
            for name, row in rows.items():
                if name not in cases:
                    raise ValueError(f"Unknown test {name}")
                if name in target:
                    raise ValueError(f"Duplicate result for {platform} {version} {name}")
                target[name] = row
                names.add(name)
                observed.add(row[0])
        except ValueError as exc:
            raise ValueError(f"{label}: {exc}") from exc
    if not names:
        raise ValueError("No runs found")

    selected = [cases[name] for name in sorted(cases if all_suites else names)]
    messages = {}
    platforms = {}
    versions = sorted({v for builds in runs.values() for v in builds}, key=lambda v: tuple(map(int, v.split("."))))
    for platform, builds in runs.items():
        missing = [v for v in versions if v not in builds]
        results = []
        for case in selected:
            states = []
            details = defaultdict(list)
            for i, version in enumerate(versions):
                if version in builds:
                    state, message = builds[version].get(case["id"], ("-", ""))
                else:
                    state, message = "-", "No results for this build."
                states.append(state)
                if message:
                    details[messages.setdefault(message, len(messages))].append(i)
            row = {"runs": "".join(states)}
            if details:
                row["details"] = details
            results.append(row)
        platforms[platform] = dict(missing=missing, results=results)
    bugs = {n for case in selected for n in case["bugs"]}
    reports = {n: title for n, title in lookup("reports.tsv").items() if n in bugs}
    data = dict(versions=versions, platforms=platforms, revision=revision(), cases=selected,
                repository=repository(),
                messages=list(messages), reports=reports, transitions=TRANSITIONS)
    return data, EXIT_CODES[verdict(observed)]


def write_report(data, output):
    payload = json.dumps(data, ensure_ascii=False, separators=(",", ":"))
    if output.suffix == ".json":
        output.write_text(payload + "\n", encoding="utf-8")
    else:
        template = (ASSETS / "template.html").read_text(encoding="utf-8")
        output.write_text(template.replace("__RESULTS__", payload.replace("<", r"\u003c")), encoding="utf-8")


def read_log(path):
    raw = path.read_bytes()
    encoding = "utf-16" if raw.startswith((b"\xff\xfe", b"\xfe\xff")) else "utf-8-sig"
    return raw.decode(encoding).replace("\r\n", "\n")


def saved(args):
    for platform in ("linux", "wine", "windows"):
        for path in getattr(args, platform):
            yield platform, path, read_log(path)


def build_plan(args):
    if not args.build and not args.installed:
        return {platform: [None] for platform in args.platform}
    if not os.getenv("BYOND_ROOT"):
        raise ValueError("Set BYOND_ROOT")
    root = Path(os.environ["BYOND_ROOT"])
    if getattr(args, "client", False):
        required = {"wine": ("windows/byond/bin/dm.exe", "windows/byond/bin/dd.exe", "windows/byond/bin/dreamseeker.exe")}
    else:
        required = {"linux": ("linux/byond/bin/DreamMaker",), "wine": ("windows/byond/bin/dm.exe",)}
    supported = (ROOT / "builds.txt").read_text().split()
    plan = {platform: [] for platform in args.platform}
    for version in args.build or supported:
        if version not in supported:
            raise ValueError(f"Unknown build {version}")
        found = False
        for platform in plan:
            if all((root / version / rel).is_file() for rel in required[platform]):
                plan[platform].append(version)
                found = True
        if args.build and not found:
            raise ValueError(f"Build {version} is not installed on any selected platform")
    return plan


def execute(args, cases):
    if getattr(args, "client", False):
        suites = sorted({c["suite"] for c in cases.values()})
        if not suites:
            raise ValueError("No automated client suites found")
        for platform, builds in build_plan(args).items():
            for build in builds:
                version = build
                for suite in suites:
                    cmd = ["./run.sh", "--client", "--client-suite", suite, "--verbose"]
                    if build:
                        cmd.extend(["--build", build])
                    label = f"{platform} {version or 'default'} {suite}"
                    print(label, file=sys.stderr, flush=True)
                    run = subprocess.run(cmd, cwd=ROOT, stdout=subprocess.PIPE, text=True, encoding="utf-8")
                    if run.returncode not in (0, 1, 3) and not (run.returncode == 2 and run.stdout.endswith("RESULT ERROR\nDONE\n")):
                        raise ValueError(f"{label} failed\n{run.stdout}")
                    if not version:
                        header = HEADER.match(run.stdout)
                        if not header:
                            raise ValueError(f"{label}: Missing version")
                        version = header[1]
                    yield platform, label, run.stdout
        return
    suites = ["main"]
    if args.all_suites:
        suites.extend(sorted({c["suite"] for c in cases.values()} - {"main"}))
    for platform, builds in build_plan(args).items():
        for build in builds:
            version = build
            for suite in suites:
                cmd = ["./run.sh", "--verbose"]
                if platform == "wine":
                    cmd.append("--wine")
                if build:
                    cmd.extend(["--build", build])
                if suite != "main":
                    cmd.extend(["--suite", suite])
                label = f"{platform} {version or 'default'} {suite}"
                print(label, file=sys.stderr, flush=True)
                run = subprocess.run(cmd, cwd=ROOT, stdout=subprocess.PIPE, text=True, encoding="utf-8")
                if run.returncode not in (0, 1, 3) and not (run.returncode == 2 and run.stdout.endswith("RESULT ERROR\nDONE\n")):
                    raise ValueError(f"{label} failed\n{run.stdout}")
                if not version:
                    header = HEADER.match(run.stdout)
                    if not header:
                        raise ValueError(f"{label}: Missing version")
                    version = header[1]
                yield platform, label, run.stdout


def main():
    parser = argparse.ArgumentParser(description="Build an offline test report.")
    modes = parser.add_subparsers(required=True, dest="mode")
    run = modes.add_parser("run", help="Run tests with run.sh")
    run.add_argument("--platform", nargs="+", choices=("linux", "wine"), default=None)
    builds = run.add_mutually_exclusive_group()
    builds.add_argument("--build", nargs="+", metavar="VERSION")
    builds.add_argument("--installed", action="store_true", help="Use all installed builds in builds.txt")
    run.add_argument("--all-suites", action="store_true", help="Include isolated suites")
    run.add_argument("--client", action="store_true", help="Run automated client suites under Wine")
    run.add_argument("--client-suite", action="append", default=None, metavar="NAME", help="Select automated client suite")
    logs = modes.add_parser("logs", help="Read saved verbose runs")
    for platform in ("linux", "wine", "windows"):
        logs.add_argument("--" + platform, type=Path, nargs="+", default=[], metavar="LOG")
    logs.add_argument("--client", action="store_true", help="Read saved automated client suite logs")
    logs.add_argument("--client-suite", action="append", default=None, metavar="NAME", help="Select automated client suite")
    client_suites_cmd = modes.add_parser("client-suites", help="List automated client suites matching a filter")
    client_suites_cmd.add_argument("--filter", default="", metavar="PREFIX")
    client_suites_cmd.add_argument("--exact", action="store_true")
    for mode in (run, logs):
        mode.add_argument("-o", "--output", type=Path, default=Path("naptime.html"))
    args = parser.parse_args()
    if args.mode == "client-suites":
        if args.exact and not args.filter:
            parser.error("--exact requires --filter")
        try:
            matched = select_client_suites(args.filter, args.exact)
        except (OSError, ValueError) as exc:
            parser.error(str(exc))
        if not matched:
            print("ERROR selection  no cases", file=sys.stderr)
            return 2
        for suite in matched:
            print(suite)
        return 0
    if args.output.resolve() == ASSETS / "template.html":
        parser.error("Choose an output other than the report template")
    if args.output.suffix not in (".html", ".json"):
        parser.error("Use an .html or .json output file")
    if args.client_suite and not args.client:
        parser.error("--client-suite requires --client")
    if args.mode == "run":
        if args.client:
            if args.platform is None:
                args.platform = ["wine"]
            elif args.platform != ["wine"]:
                parser.error("Client mode supports only --platform wine")
            if args.all_suites:
                parser.error("Client mode does not support --all-suites")
        elif args.platform is None:
            args.platform = ["linux"]
    elif args.client and (args.linux or args.windows):
        parser.error("Client mode supports only --wine logs")
    try:
        cases = client_catalog() if args.client else catalog()
        if args.client and args.client_suite:
            available = {c["suite"] for c in cases.values()}
            for suite in args.client_suite:
                if suite not in available:
                    raise ValueError(f"Unknown client suite {suite}")
            selected = set(args.client_suite)
            cases = {k: v for k, v in cases.items() if v["suite"] in selected}
        if args.mode == "run":
            data, code = assemble(
                cases,
                execute(args, cases),
                True if args.client else args.all_suites,
                args.platform,
                require_daemon=args.client,
            )
        else:
            data, _ = assemble(
                cases,
                saved(args),
                requested=("wine",) if args.client else (),
                require_daemon=args.client,
            )
            code = 0
        write_report(data, args.output)
        print(args.output)
        return code
    except (OSError, ValueError) as exc:
        parser.error(str(exc))


if __name__ == "__main__":
    raise SystemExit(main())
