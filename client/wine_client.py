#!/usr/bin/env python3
"""Run a Dream Seeker client suite under Wine and Xvfb."""

import argparse
from datetime import datetime, timezone
import getpass
import hashlib
import json
import os
from pathlib import Path
import re
import select
import shutil
import signal
import socket
import subprocess
import sys
import tempfile
import time


REQUIRED_DLLS = (
    "mfc140u.dll",
    "msvcp140.dll",
    "vcruntime140.dll",
    "d3dx9_43.dll",
)

RENDERING_EXTRA_DLLS = (
    "d3dcompiler_43.dll",
)

HEADLESS_RUNTIME_DLLS = (
    "msvcp140.dll",
    "vcruntime140.dll",
)

DIRECTX_CAB_MAP = {
    "d3dx9_43.dll": "Jun2010_d3dx9_43_x86.cab",
    "d3dcompiler_43.dll": "Jun2010_D3DCompiler_43_x86.cab",
}

CAPTURE_BRIDGE_SUITES = frozenset({"rendering", "rendering_wave23", "rendering_wave45"})
INPUT_BRIDGE_SUITES = frozenset({"input"})
D3DCOMPILER_SUITES = frozenset(
    {"rendering", "rendering_wave23", "rendering_wave45", "input", "interactive"}
)
ALSA_NULL_SUITES = frozenset({"sound", "sound_wave2"})
BROWSER_SUITES = frozenset({"browser"})

DEFAULT_SUITE_RUN_TIMEOUTS = {
    "skin": 420,
    "rendering": 300,
    "rendering_wave23": 300,
    "rendering_wave45": 300,
    "browser": 300,
    "input": 300,
    "session": 240,
    "sound": 180,
    "session_wave2": 240,
    "sound_wave2": 180,
}
DEFAULT_RUN_TIMEOUT = 180

ALSA_NULL_ASOUNDRC = (
    "pcm.!default {\n"
    "    type plug\n"
    '    slave.pcm "null"\n'
    "}\n"
    "ctl.!default {\n"
    "    type null\n"
    "}\n"
)

CACHEDIR_TAG_CONTENT = (
    "Signature: 8a477f597d28d172789f06886806bc55\n"
    "# This file is a directory cache tag created by naptime.\n"
)

HUB_NOISE_RE = re.compile(
    r"^The BYOND hub reports that port [0-9]+ is not reachable\.$"
)
DIAGNOSTIC_RE = re.compile(r"^(?:BUG:|runtime error:)", re.M)
POST_DONE_TEARDOWN_ALLOWLIST = (
    re.compile(r"^BUG: Sequence number\s+[0-9A-Fa-f]+ expected but\s+[0-9A-Fa-f]+ received$"),
    re.compile(r"^BUG: Finished erasure with refcount=\d+ \(ref=\d+:\d+\) DM \(:\d+\)$"),
)
HEADER_RE = re.compile(
    r"^naptime  DM (\d+\.\d+)  DD (\d+\.\d+)  (MS Windows|UNIX)$"
)
FULL_SUMMARY_RE = re.compile(
    r"^(\d+) passed  (\d+) failed  (\d+) errors  (\d+) known  "
    r"(\d+) unexpected passes  (\d+) skipped  (\d+) unsupported  (\d+) unavailable$"
)
CHECKS_SUMMARY_RE = re.compile(
    r"^(\d+) checks  (\d+) mismatches  (\d+) exceptions$"
)
LIST_SUMMARY_RE = re.compile(r"^(\d+) cases$")
LIST_ROW_RE = re.compile(r"^([a-z0-9_/]+)(?:  .*)?$")
STATUS_ROW_RE = re.compile(
    r"^(PASS|FAIL|ERROR|XFAIL|XPASS|SKIP|UNSUPPORTED|UNAVAILABLE) (\S+)(?:  (.*))?$"
)
CHECK_ROW_RE = re.compile(r"^CHECK (\S+) (.+:\d+) (PASS|FAIL|ERROR)$")
MANUAL_ROW_RE = re.compile(
    r"^MANUAL (Pass|Fail|Skip|Interrupted) (\S+)(?:  (.*))?$"
)
MANUAL_SUMMARY_RE = re.compile(
    r"^MANUAL_SUMMARY pass=(\d+) fail=(\d+) skip=(\d+) interrupted=(\d+) total=(\d+)$"
)
MANUAL_RESTORE_FAIL_RE = re.compile(r"^MANUAL_RESTORE_FAILED\b|^ERROR operator_restore\b")
INTERACTIVE_REG_RE = re.compile(r'^\s*test\(\s*"([^"]+)"\s*,')
RESULT_RE = re.compile(r"^RESULT (PASS|FAIL|ERROR|NEUTRAL)$")
PORT_COLLISION_RE = re.compile(
    r"Unable to open port|Address already in use|Could not bind|port .* in use",
    re.I,
)


class _SignalAbort(BaseException):
    def __init__(self, signum):
        super().__init__(f"interrupted by signal {signum}")
        self.signum = signum


def parse_args(argv=None):
    parser = argparse.ArgumentParser(
        description="Compile and run a naptime client suite under Wine and Xvfb."
    )
    parser.add_argument("--suite", required=True, help="Client suite name (client/<suite>.dme)")
    parser.add_argument(
        "--repo-root",
        type=Path,
        default=Path(__file__).resolve().parents[1],
        help="Path to the naptime repository root",
    )
    parser.add_argument(
        "--bin-dir",
        type=Path,
        default=None,
        help="Path to Windows BYOND bin directory containing dm.exe, dd.exe, dreamseeker.exe",
    )
    parser.add_argument("--build", default="", help="Expected BYOND version (e.g. 515.1637)")
    parser.add_argument("--params", default="", help="Query-style -params string")
    parser.add_argument(
        "--list",
        action="store_true",
        dest="list_only",
        help="List cases without starting Dream Seeker",
    )
    parser.add_argument(
        "--interactive",
        action="store_true",
        default=False,
        help="Run in operator-visible interactive trial mode (also implied by --suite interactive)",
    )
    parser.add_argument(
        "--capture-bridge",
        action="store_true",
        default=False,
        help="Launch client/capture_bridge.py alongside the suite (auto-enabled for rendering)",
    )
    parser.add_argument(
        "--input-bridge",
        action="store_true",
        default=False,
        help="Launch client/input_bridge.py alongside the suite (auto-enabled for input)",
    )
    parser.add_argument(
        "--alsa-null",
        action="store_true",
        default=False,
        help="Configure per-run ALSA null PCM via XDG_CONFIG_HOME (auto-enabled for sound)",
    )
    parser.add_argument("--compile-timeout", type=int, default=60)
    parser.add_argument("--startup-timeout", type=int, default=30)
    parser.add_argument("--run-timeout", "--timeout", dest="run_timeout", type=int, default=None)
    parser.add_argument("--client-timeout", type=int, default=None)
    parser.add_argument("--artifacts-dir", type=Path, default=None)
    parser.add_argument(
        "--save-artifacts",
        choices=("on-failure", "always", "never"),
        default="on-failure",
    )
    return parser.parse_args(argv)


def is_interactive_mode(args):
    return bool(args.interactive or args.suite == "interactive")


def effective_run_timeout(args):
    if args.run_timeout is not None:
        return args.run_timeout
    if is_interactive_mode(args):
        return 3600
    if args.suite in DEFAULT_SUITE_RUN_TIMEOUTS:
        return DEFAULT_SUITE_RUN_TIMEOUTS[args.suite]
    if (
        args.suite in CAPTURE_BRIDGE_SUITES
        or args.capture_bridge
        or args.suite in INPUT_BRIDGE_SUITES
        or args.input_bridge
    ):
        return 300
    return DEFAULT_RUN_TIMEOUT


def effective_client_timeout(args):
    if args.client_timeout is not None:
        return args.client_timeout
    if is_interactive_mode(args):
        return 120
    return 45


def ensure_cachedir_tag(directory):
    directory.mkdir(parents=True, exist_ok=True)
    tag = directory / "CACHEDIR.TAG"
    if not tag.exists():
        tag.write_text(CACHEDIR_TAG_CONTENT, encoding="utf-8")


def resolve_local_root(repo_root):
    dev_env = os.environ.get("NAPTIME_DEV")
    if dev_env:
        candidate = Path(dev_env).resolve() / "local"
        if candidate.is_dir():
            return candidate
    for ancestor in repo_root.resolve().parents:
        candidate = ancestor / "local"
        if candidate.is_dir() and (ancestor / "CLIENT-PLAN.md").is_file():
            return candidate
    parent_local = repo_root.resolve().parent / "local"
    if parent_local.is_dir():
        return parent_local
    return None


def resolve_artifacts_dir(explicit, repo_root):
    if explicit is not None:
        return explicit.resolve()
    env_dir = os.environ.get("NAPTIME_CLIENT_ARTIFACTS")
    if env_dir:
        return Path(env_dir).resolve()
    local_root = resolve_local_root(repo_root)
    if local_root is not None:
        return local_root / "client-artifacts"
    return (Path.cwd() / "client-artifacts").resolve()


def resolve_scratch_base(repo_root):
    env_tmp = os.environ.get("NAPTIME_WINE_TMPDIR")
    if env_tmp:
        path = Path(env_tmp).resolve()
        ensure_cachedir_tag(path)
        return path
    local_root = resolve_local_root(repo_root)
    if local_root is not None:
        path = local_root / "client-scratch"
        ensure_cachedir_tag(path)
        return path
    return None


def resolve_fixture_rev(repo_root):
    try:
        out = subprocess.check_output(
            ["git", "rev-parse", "--short", "HEAD"],
            cwd=repo_root,
            stderr=subprocess.DEVNULL,
            text=True,
            timeout=5,
        ).strip()
        if out:
            return out
    except (OSError, subprocess.SubprocessError):
        pass
    return "working-tree"


def find_wine():
    wine = shutil.which("wine")
    if not wine:
        raise RuntimeError("wine executable not found on PATH")
    return wine


def find_wineserver(wine_path):
    sibling = Path(wine_path).with_name("wineserver")
    if sibling.is_file() and os.access(sibling, os.X_OK):
        return str(sibling)
    return shutil.which("wineserver")


def byond_exe(bin_dir, name):
    if bin_dir is not None:
        candidate = bin_dir / name
        if not candidate.is_file():
            raise RuntimeError(f"Missing BYOND binary: {candidate}")
        return str(candidate)
    found = shutil.which(name)
    if found:
        return found
    return name


def allocate_ephemeral_port():
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as sock:
        sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        sock.bind(("127.0.0.1", 0))
        return sock.getsockname()[1]


def should_use_existing_display(interactive=False):
    if interactive:
        return bool(os.environ.get("DISPLAY"))
    flag = os.environ.get("NAPTIME_CLIENT_USE_EXISTING_DISPLAY")
    if flag == "0":
        return False
    if flag == "1":
        return bool(os.environ.get("DISPLAY"))
    if not os.environ.get("DISPLAY"):
        return False
    if "xvfb-run" in os.environ.get("XAUTHORITY", ""):
        return True
    if os.environ.get("GITHUB_ACTIONS") == "true":
        return True
    return False


def validate_interactive_environment():
    """Enforce Milestone 6 safety guards: never run manual trials in unattended CI."""
    if os.environ.get("GITHUB_ACTIONS") == "true" or os.environ.get("CI") == "true":
        raise RuntimeError("Interactive manual trials cannot run in unattended CI.")
    if not os.environ.get("DISPLAY"):
        raise RuntimeError("Interactive mode requires an operator-visible DISPLAY.")


def prepare_alsa_null_xdg(tmp_path):
    """Create a per-run XDG_CONFIG_HOME/alsa/asoundrc routing default PCM to ALSA null."""
    xdg_dir = tmp_path / "xdg"
    alsa_dir = xdg_dir / "alsa"
    alsa_dir.mkdir(parents=True, exist_ok=True)
    (alsa_dir / "asoundrc").write_text(ALSA_NULL_ASOUNDRC, encoding="utf-8")
    return xdg_dir


def _to_wine_z_path(posix_path):
    resolved = str(Path(posix_path).resolve())
    return "Z:" + resolved.replace("/", "\\")


def _has_valid_webview2_exe(directory):
    exe = Path(directory) / "msedgewebview2.exe"
    try:
        return exe.is_file() and exe.stat().st_size > 0
    except OSError:
        return False


def _find_edge_webview_app_dir(base_app_dir):
    """Return the highest version directory containing a valid msedgewebview2.exe."""
    base = Path(base_app_dir)
    if not base.is_dir():
        return None
    if _has_valid_webview2_exe(base):
        return base
    version_dirs = []
    try:
        for entry in base.iterdir():
            if not entry.is_dir():
                continue
            if _has_valid_webview2_exe(entry):
                parts = tuple(int(p) for p in entry.name.split(".") if p.isdigit())
                version_dirs.append((parts, entry))
    except OSError:
        return None
    if not version_dirs:
        return None
    version_dirs.sort(key=lambda item: item[0])
    return version_dirs[-1][1]


def discover_webview2_state(prefix):
    """Locate a verified WebView2 runtime directory; reject invalid explicit configuration.

    Returns (Path_or_None, state) where state is 'present', 'absent', or 'disabled'.
    """
    if os.environ.get("NAPTIME_BROWSER_DISABLE_WEBVIEW2") == "1":
        return None, "disabled"
    env_dir = os.environ.get("NAPTIME_WEBVIEW2_DIR")
    if env_dir is None:
        env_dir = os.environ.get("NAPTIME_WINE_WEBVIEW2_DIR")
    if env_dir is not None:
        cleaned = env_dir.strip()
        if not cleaned or cleaned.lower() in ("0", "none", "false"):
            return None, "disabled"
        candidate = Path(cleaned)
        if not candidate.is_dir():
            raise RuntimeError(f"Configured WebView2 directory does not exist: {candidate}")
        nested = _find_edge_webview_app_dir(candidate)
        if nested is None:
            raise RuntimeError(
                f"Configured WebView2 directory contains no valid msedgewebview2.exe: {candidate}"
            )
        return nested, "present"

    candidates = [
        prefix / "drive_c/Program Files/Microsoft/EdgeWebView/Application",
        prefix / "drive_c/Program Files (x86)/Microsoft/EdgeWebView/Application",
    ]
    home = os.environ.get("HOME")
    if home:
        home_p = Path(home)
        candidates.extend(
            [
                home_p
                / ".local/share/wineprefixes/auxtools-dev-client/drive_c/Program Files/Microsoft/EdgeWebView/Application",
                home_p
                / ".local/share/wineprefixes/auxtools-dev-client/drive_c/Program Files (x86)/Microsoft/EdgeWebView/Application",
            ]
        )
    for app_dir in candidates:
        found = _find_edge_webview_app_dir(app_dir)
        if found is not None:
            return found, "present"
    return None, "absent"


def discover_webview2_dir(prefix):
    """Return verified WebView2 directory Path, or None when absent/disabled."""
    found, _state = discover_webview2_state(prefix)
    return found


def _dir_has_wine_gecko(path):
    """Return True only when path contains a non-empty PE xul.dll binary."""
    p = Path(path)
    if not p.is_dir():
        return False
    try:
        for entry in p.rglob("*"):
            if entry.name.lower() == "xul.dll" and entry.is_file():
                try:
                    if entry.stat().st_size > 0:
                        with open(entry, "rb") as fh:
                            if fh.read(2) == b"MZ":
                                return True
                except OSError:
                    continue
    except OSError:
        return False
    return False


GECKO_SECTION_RE = re.compile(
    r"^\[Software\\\\Wine\\\\MSHTML(?:\\\\[^\]]*)?\](?:\s+\d+)?\s*$",
    re.I,
)
GECKO_VER_RE = re.compile(r'^"GeckoVer"\s*=\s*"([^"]+)"\s*$')


def _prefix_gecko_registration_state(prefix):
    """Inspect system.reg for structured Wine MSHTML GeckoVer registration.

    Returns 'registered', 'unregistered', or 'unknown' (when system.reg is missing/unreadable).
    Never infers registration from stray substrings outside [Software\\\\Wine\\\\MSHTML].
    """
    reg_path = Path(prefix) / "system.reg"
    if not reg_path.is_file():
        return "unknown"
    try:
        lines = reg_path.read_text(encoding="utf-8", errors="replace").splitlines()
    except OSError:
        return "unknown"
    in_mshtml_section = False
    for raw_line in lines:
        line = raw_line.strip()
        if line.startswith("[") and "]" in line:
            in_mshtml_section = bool(GECKO_SECTION_RE.match(line))
            continue
        if in_mshtml_section:
            m = GECKO_VER_RE.match(line)
            if m and m.group(1).strip():
                return "registered"
    return "unregistered"


def detect_browser_runtime(prefix, wine_path=None):
    """Inspect disposable Wine prefix and host Wine share dirs for Gecko/WebView2 runtimes."""
    mshtml_disabled = os.environ.get("NAPTIME_BROWSER_DISABLE_MSHTML") == "1"
    gecko_candidates = []
    env_gecko = os.environ.get("NAPTIME_WINE_GECKO_DIR")
    if env_gecko is not None:
        cleaned_gecko = env_gecko.strip()
        if cleaned_gecko and cleaned_gecko.lower() not in ("0", "none", "false"):
            gecko_path = Path(cleaned_gecko)
            if not _dir_has_wine_gecko(gecko_path):
                raise RuntimeError(
                    f"Configured Wine Gecko directory has no valid Gecko runtime: {gecko_path}"
                )
            gecko_candidates.append(gecko_path)
    gecko_candidates.append(prefix / "drive_c/windows/system32/gecko")
    if wine_path:
        wine_bin = Path(wine_path).resolve().parent
        gecko_candidates.append(wine_bin.parent / "share/wine/gecko")
    gecko_candidates.append(Path("/usr/share/wine/gecko"))

    gecko_files_present = any(_dir_has_wine_gecko(p) for p in gecko_candidates)
    reg_state = _prefix_gecko_registration_state(prefix)
    gecko_registered = reg_state == "registered"

    if mshtml_disabled:
        gecko_state = "disabled"
        gecko_present = False
    elif reg_state == "unknown":
        gecko_state = "unknown"
        gecko_present = False
    elif reg_state == "registered":
        if gecko_files_present:
            gecko_state = "present"
            gecko_present = True
        else:
            gecko_state = "unknown"
            gecko_present = False
    else:
        # reg_state == "unregistered" (system.reg read and contains no MSHTML GeckoVer)
        gecko_state = "unknown" if gecko_files_present else "absent"
        gecko_present = False

    webview2_dir, webview2_state = discover_webview2_state(prefix)

    return {
        "gecko_files_present": gecko_files_present,
        "gecko_registered": gecko_registered,
        "gecko_registration_state": reg_state,
        "gecko_state": gecko_state,
        "gecko_present": gecko_present,
        "webview2_state": webview2_state,
        "webview2_present": webview2_state == "present",
        "webview2_dir": webview2_dir,
    }


def needs_d3dcompiler(suite, use_capture_bridge=False, use_input_bridge=False, interactive=False):
    """Return True when the suite exercises BYOND HLSL filters requiring native d3dcompiler_43."""
    return bool(
        use_capture_bridge
        or use_input_bridge
        or interactive
        or suite in D3DCOMPILER_SUITES
    )


def resolve_wine_dll_overrides(
    suite,
    browser_runtime=None,
    use_capture_bridge=False,
    use_input_bridge=False,
    interactive=False,
    list_only=False,
):
    """Resolve runtime WINEDLLOVERRIDES while keeping prefix init overrides non-interactive."""
    explicit = os.environ.get("NAPTIME_WINE_DLL_OVERRIDES")
    if explicit is not None:
        mshtml_disabled = bool(re.search(r"(?:^|;)mshtml=d(?:$|;)", explicit))
        return explicit, not mshtml_disabled

    if (not list_only) and needs_d3dcompiler(
        suite,
        use_capture_bridge=use_capture_bridge,
        use_input_bridge=use_input_bridge,
        interactive=interactive,
    ):
        base = "mscoree=d;d3dx9_43=n,b;d3dcompiler_43=n,b;mfc140u=n,b;msvcp140=n,b;vcruntime140=n,b"
    else:
        base = "mscoree=d;d3dx9_43=n,b;mfc140u=n,b;msvcp140=n,b;vcruntime140=n,b"

    if suite in BROWSER_SUITES:
        disable_requested = os.environ.get("NAPTIME_BROWSER_DISABLE_MSHTML") == "1"
        gecko_present = bool((browser_runtime or {}).get("gecko_present"))
        if gecko_present and not disable_requested:
            return base, True
        return f"mshtml=d;{base}", False

    return f"mshtml=d;{base}", False


def base_wine_env(
    prefix,
    display=None,
    dll_overrides=None,
    clear_xauthority=False,
    xdg_config_home=None,
    webview2_dir=None,
):
    env = dict(os.environ)
    env["WINEPREFIX"] = str(prefix)
    env["WINEARCH"] = "win32"
    env.setdefault("WINEDEBUG", "err+all")
    if dll_overrides is not None:
        env["WINEDLLOVERRIDES"] = dll_overrides
    if display is None:
        env.pop("DISPLAY", None)
    else:
        env["DISPLAY"] = display
    if clear_xauthority:
        env.pop("XAUTHORITY", None)
    if xdg_config_home is not None:
        env["XDG_CONFIG_HOME"] = str(xdg_config_home)
    if webview2_dir is not None:
        env["WEBVIEW2_BROWSER_EXECUTABLE_FOLDER"] = _to_wine_z_path(webview2_dir)
        explicit_wv2_args = os.environ.get("NAPTIME_WEBVIEW2_ARGS")
        if explicit_wv2_args is not None:
            if explicit_wv2_args.strip():
                env["WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS"] = explicit_wv2_args
            else:
                env.pop("WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS", None)
        elif os.environ.get("NAPTIME_WEBVIEW2_TRUSTED_LOCAL") == "1":
            env["WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS"] = "--no-sandbox --disable-gpu"
        else:
            env.pop("WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS", None)
    else:
        env.pop("WEBVIEW2_BROWSER_EXECUTABLE_FOLDER", None)
        env.pop("WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS", None)
    return env


def dll_search_dirs(original_wineprefix):
    dirs = []
    env_dirs = os.environ.get("NAPTIME_WINE_DLL_DIR", "")
    for item in env_dirs.split(os.pathsep):
        if item:
            dirs.append(Path(item))
    home = os.environ.get("HOME")
    if home:
        dirs.append(
            Path(home)
            / ".local/share/wineprefixes/auxtools-dev/drive_c/windows/system32"
        )
    if original_wineprefix:
        dirs.append(Path(original_wineprefix) / "drive_c/windows/system32")
    unique = []
    seen = set()
    for d in dirs:
        key = str(d)
        if key not in seen:
            seen.add(key)
            unique.append(d)
    return unique


def find_case_insensitive(directory, filename):
    exact = directory / filename
    if exact.is_file():
        return exact
    if not directory.is_dir():
        return None
    target = filename.lower()
    try:
        for entry in directory.iterdir():
            if entry.name.lower() == target and entry.is_file():
                return entry
    except OSError:
        return None
    return None


def _file_sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as fh:
        while True:
            chunk = fh.read(65536)
            if not chunk:
                break
            h.update(chunk)
    return h.hexdigest()


def _is_wine_stub_dll(path):
    try:
        data = Path(path).read_bytes()
    except OSError:
        return True
    if not data:
        return True
    return b"Wine builtin DLL" in data or b"Wine placeholder DLL" in data


def _is_within(path, root):
    try:
        path.resolve().relative_to(root.resolve())
        return True
    except (OSError, ValueError):
        return False


def isolate_wine_documents(prefix):
    """Replace Wine user Documents symlinks with private directories inside prefix."""
    users_dir = prefix / "drive_c/users"
    if not users_dir.is_dir():
        return
    for user_dir in users_dir.iterdir():
        if not user_dir.is_dir() or user_dir.is_symlink():
            continue
        for doc_name in ("Documents", "My Documents"):
            doc_path = user_dir / doc_name
            if doc_path.is_symlink():
                doc_path.unlink()
                doc_path.mkdir(parents=True, exist_ok=True)
            elif not doc_path.exists() and doc_name == "Documents":
                doc_path.mkdir(parents=True, exist_ok=True)


def resolve_private_screenshots_dir(prefix):
    """Resolve and validate the private per-run BYOND screenshots directory inside prefix."""
    prefix_resolved = prefix.resolve()
    users_dir = prefix / "drive_c/users"
    users_dir.mkdir(parents=True, exist_ok=True)

    user_name = os.environ.get("USER") or getpass.getuser() or "steamuser"
    user_dir = users_dir / user_name
    if not user_dir.is_dir():
        candidates = sorted(
            d
            for d in users_dir.iterdir()
            if d.is_dir() and not d.is_symlink() and d.name.lower() != "public"
        )
        if candidates:
            user_dir = candidates[0]
        else:
            user_dir.mkdir(parents=True, exist_ok=True)

    if user_dir.is_symlink() or not _is_within(user_dir, prefix_resolved):
        raise RuntimeError(
            f"Refusing to use Wine user directory outside disposable prefix: {user_dir}"
        )

    docs_dir = user_dir / "Documents"
    if docs_dir.is_symlink():
        docs_dir.unlink()
    docs_dir.mkdir(parents=True, exist_ok=True)
    if docs_dir.is_symlink() or not _is_within(docs_dir, prefix_resolved):
        raise RuntimeError(
            f"Refusing to use Wine Documents directory outside disposable prefix: {docs_dir}"
        )

    shots_dir = docs_dir / "BYOND" / "screenshots"
    if shots_dir.is_symlink():
        shots_dir.unlink()
    shots_dir.mkdir(parents=True, exist_ok=True)
    if shots_dir.is_symlink() or not _is_within(shots_dir, prefix_resolved):
        raise RuntimeError(
            f"Refusing to use BYOND screenshots directory outside disposable prefix: {shots_dir}"
        )
    return shots_dir


def _extract_directx_cab_dll(bin_dir, dll, extract_dir):
    """Extract a verified x86 DirectX DLL from BYOND's bundled directx CAB archive."""
    if bin_dir is None:
        return None
    cab_name = DIRECTX_CAB_MAP.get(dll.lower())
    if not cab_name:
        return None
    directx_dir = Path(bin_dir).resolve().parent / "directx"
    cab_path = find_case_insensitive(directx_dir, cab_name)
    if cab_path is None:
        return None
    cabextract = shutil.which("cabextract")
    if not cabextract:
        return None
    sub_dir = extract_dir / dll.lower()
    sub_dir.mkdir(parents=True, exist_ok=True)
    res = subprocess.run(
        [cabextract, "-q", "-d", str(sub_dir), str(cab_path)],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        timeout=30,
        check=False,
    )
    if res.returncode != 0:
        return None
    extracted = find_case_insensitive(sub_dir, dll)
    if extracted is None or _is_wine_stub_dll(extracted):
        return None
    with open(extracted, "rb") as fh:
        if fh.read(2) != b"MZ":
            return None
    return extracted


def stage_runtime_dlls(
    prefix,
    original_wineprefix,
    dlls_to_stage,
    required=True,
    bin_dir=None,
):
    """Overlay verified x86 runtime DLLs ahead of Wine stubs and verify integrity."""
    system32 = prefix / "drive_c/windows/system32"
    system32.mkdir(parents=True, exist_ok=True)
    search_dirs = dll_search_dirs(original_wineprefix)
    explicit_dll_dir = bool(os.environ.get("NAPTIME_WINE_DLL_DIR", "").strip())
    using_template = bool(os.environ.get("NAPTIME_WINE_TEMPLATE_PREFIX", "").strip())

    missing = []
    staged = {}
    with tempfile.TemporaryDirectory(prefix="naptime-dx-") as dx_tmp:
        dx_tmp_path = Path(dx_tmp)
        for dll in dlls_to_stage:
            found = None
            for d in search_dirs:
                candidate = find_case_insensitive(d, dll)
                if candidate is not None and not _is_wine_stub_dll(candidate):
                    found = candidate
                    break

            if found is None:
                found = _extract_directx_cab_dll(bin_dir, dll, dx_tmp_path)

            if found is not None:
                existing = find_case_insensitive(system32, dll)
                target = system32 / dll
                if existing is not None and existing != target:
                    existing.unlink()
                if target.is_symlink() or target.exists():
                    target.unlink()
                shutil.copy2(found, target)
                if target.stat().st_size == 0 or _file_sha256(target) != _file_sha256(found):
                    raise RuntimeError(f"Failed to verify staged DLL {dll} from {found}")
                staged[dll] = str(found)
                continue

            existing = find_case_insensitive(system32, dll)
            if (
                using_template
                and not explicit_dll_dir
                and existing is not None
                and not _is_wine_stub_dll(existing)
            ):
                staged[dll] = f"template:{existing}"
                continue

            if required:
                missing.append(dll)

    if missing:
        searched = ", ".join(str(d) for d in search_dirs) or "(none)"
        raise RuntimeError(
            f"Missing required Dream Seeker DLLs: {', '.join(missing)}. "
            f"Searched: {searched}. Set NAPTIME_WINE_DLL_DIR or NAPTIME_WINE_TEMPLATE_PREFIX."
        )
    return staged


def prepare_wine_prefix(
    prefix,
    wine_path,
    wineserver_path,
    original_wineprefix,
    need_client_dlls,
    display=None,
    clear_xauthority=False,
    xdg_config_home=None,
    wineboot_log_path=None,
    extra_dlls=(),
    bin_dir=None,
):
    template = os.environ.get("NAPTIME_WINE_TEMPLATE_PREFIX")
    if template and (Path(template) / "system.reg").is_file():
        shutil.copytree(template, prefix, symlinks=True)
        if wineboot_log_path is not None:
            Path(wineboot_log_path).write_text(
                f"Copied template prefix from {template}\n", encoding="utf-8"
            )
    else:
        prefix.mkdir(parents=True, exist_ok=True)
        init_env = base_wine_env(
            prefix,
            display=display,
            dll_overrides="mscoree=d;mshtml=d",
            clear_xauthority=clear_xauthority,
            xdg_config_home=xdg_config_home,
        )
        wineboot = shutil.which("wineboot")
        cmd = [wineboot, "--init"] if wineboot else [wine_path, "wineboot", "--init"]
        res = subprocess.run(
            cmd,
            env=init_env,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            errors="replace",
            timeout=45,
        )
        if wineboot_log_path is not None:
            Path(wineboot_log_path).write_text(res.stdout or "", encoding="utf-8")
        if res.returncode != 0:
            raise RuntimeError(f"wineboot --init failed (exit {res.returncode}):\n{res.stdout}")
        if wineserver_path:
            subprocess.run([wineserver_path, "-w"], env=init_env, timeout=30, check=False)

    isolate_wine_documents(prefix)

    dlls_to_stage = (
        tuple(REQUIRED_DLLS) + tuple(extra_dlls)
        if need_client_dlls
        else HEADLESS_RUNTIME_DLLS
    )
    return stage_runtime_dlls(
        prefix,
        original_wineprefix,
        dlls_to_stage,
        required=need_client_dlls,
        bin_dir=bin_dir,
    )


def start_xvfb(log_path, timeout=15):
    xvfb = shutil.which("Xvfb")
    if not xvfb:
        raise RuntimeError("Xvfb executable not found on PATH")
    r_fd, w_fd = os.pipe()
    os.set_inheritable(w_fd, True)
    log_file = open(log_path, "wb")
    proc = None
    try:
        proc = subprocess.Popen(
            [xvfb, "-displayfd", str(w_fd), "-screen", "0", "1024x768x24", "-nolisten", "tcp"],
            stdout=log_file,
            stderr=log_file,
            pass_fds=(w_fd,),
        )
        os.close(w_fd)
        w_fd = -1
        buf = b""
        deadline = time.monotonic() + timeout
        while b"\n" not in buf:
            remaining = deadline - time.monotonic()
            if remaining <= 0:
                raise RuntimeError(f"Timed out waiting for Xvfb display after {timeout}s")
            ready, _, _ = select.select([r_fd], [], [], min(0.25, remaining))
            if ready:
                chunk = os.read(r_fd, 64)
                if not chunk:
                    break
                buf += chunk
            elif proc.poll() is not None:
                break
        display_text = buf.decode("ascii", errors="replace").strip()
        if not display_text.isdigit() or proc.poll() is not None:
            log_file.flush()
            xvfb_err = Path(log_path).read_text(encoding="utf-8", errors="replace")
            raise RuntimeError(f"Xvfb failed to start (display={display_text!r}):\n{xvfb_err}")
        return proc, f":{display_text}", log_file
    except BaseException:
        if w_fd >= 0:
            os.close(w_fd)
        if proc is not None and proc.poll() is None:
            terminate_process(proc)
        log_file.close()
        raise
    finally:
        if r_fd >= 0:
            os.close(r_fd)


def terminate_process(proc, grace=5):
    if proc is None or proc.poll() is not None:
        return
    try:
        proc.terminate()
    except OSError:
        return
    try:
        proc.wait(timeout=grace)
    except subprocess.TimeoutExpired:
        try:
            proc.kill()
        except OSError:
            return
        try:
            proc.wait(timeout=5)
        except subprocess.TimeoutExpired:
            pass


def _launch_bridge_process(label, cmd, cwd, display, clear_xauthority, log_path):
    env = dict(os.environ)
    if display:
        env["DISPLAY"] = display
    if clear_xauthority:
        env.pop("XAUTHORITY", None)
    log_file = open(log_path, "wb")
    proc = None
    try:
        proc = subprocess.Popen(
            cmd,
            cwd=cwd,
            env=env,
            stdout=log_file,
            stderr=subprocess.STDOUT,
        )
        time.sleep(0.1)
        if proc.poll() is not None:
            log_file.flush()
            detail = Path(log_path).read_text(encoding="utf-8", errors="replace")
            raise RuntimeError(
                f"{label} exited during startup (code {proc.returncode}):\n{detail}"
            )
        return proc, log_file
    except BaseException:
        terminate_process(proc)
        log_file.close()
        raise


def start_capture_bridge(
    suite_dir,
    screenshots_dir,
    artifact_dir,
    stop_file,
    prefix,
    display,
    clear_xauthority,
    log_path,
):
    """Launch client/capture_bridge.py on the suite's private display."""
    bridge_script = suite_dir / "capture_bridge.py"
    if not bridge_script.is_file():
        raise RuntimeError(f"Missing capture bridge helper: {bridge_script}")
    if stop_file.exists():
        stop_file.unlink()
    artifact_dir.mkdir(parents=True, exist_ok=True)
    cmd = [
        sys.executable,
        str(bridge_script),
        "--world-dir",
        str(suite_dir),
        "--screenshots-dir",
        str(screenshots_dir),
        "--artifact-dir",
        str(artifact_dir),
        "--stop-file",
        str(stop_file),
        "--prefix-dir",
        str(prefix),
    ]
    return _launch_bridge_process(
        "capture_bridge.py", cmd, suite_dir, display, clear_xauthority, log_path
    )


def start_input_bridge(
    suite_dir,
    artifact_dir,
    stop_file,
    display,
    clear_xauthority,
    log_path,
):
    """Launch client/input_bridge.py (or input_driver.py fallback) on the private display."""
    bridge_script = suite_dir / "input_bridge.py"
    if not bridge_script.is_file():
        fallback = suite_dir / "input_driver.py"
        if fallback.is_file():
            bridge_script = fallback
        else:
            raise RuntimeError(f"Missing input bridge helper: {bridge_script}")
    if stop_file.exists():
        stop_file.unlink()
    artifact_dir.mkdir(parents=True, exist_ok=True)
    cmd = [
        sys.executable,
        str(bridge_script),
        "--world-dir",
        str(suite_dir),
        "--artifact-dir",
        str(artifact_dir),
        "--stop-file",
        str(stop_file),
        "--display",
        str(display or ""),
    ]
    return _launch_bridge_process(
        bridge_script.name, cmd, suite_dir, display, clear_xauthority, log_path
    )


def _parse_bridge_kv_with_exact_end(raw_text):
    """Parse key=value bridge record requiring exact final END=1 line."""
    lines = [line.strip() for line in raw_text.replace("\r\n", "\n").splitlines() if line.strip()]
    if not lines or lines[-1] != "END=1":
        return None
    kv = {}
    for line in lines[:-1]:
        if "=" not in line:
            return None
        key, val = line.split("=", 1)
        if key == "END":
            return None
        kv[key.strip()] = val.strip()
    return kv


def _next_input_bridge_seq(suite_dir):
    max_seq = 900000
    if suite_dir is not None and Path(suite_dir).is_dir():
        for pat in ("input-req-*.txt", "input-ack-*.txt"):
            for p in Path(suite_dir).glob(pat):
                stem = p.stem
                suffix = stem.rsplit("-", 1)[-1]
                if suffix.isdigit():
                    max_seq = max(max_seq, int(suffix))
    return max_seq + 1


def stop_input_bridge_process(proc, suite_dir, stop_file, log_file, grace=3):
    """Request an explicit acknowledged release_all() stop from input_bridge.py."""
    err = ""
    try:
        if proc is None:
            return ""
        if proc.poll() is not None:
            return (
                f"input_bridge.py exited early (code {proc.returncode}) "
                "before shutdown release acknowledgement"
            )
        if suite_dir is None or not Path(suite_dir).is_dir():
            if stop_file is not None:
                try:
                    stop_file.write_text("stop\n", encoding="ascii")
                except OSError:
                    pass
            terminate_process(proc, grace=grace)
            return "input_bridge.py shutdown missing world directory for release acknowledgement"

        world_dir = Path(suite_dir)
        seq = str(_next_input_bridge_seq(world_dir))
        req_path = world_dir / f"input-req-{seq}.txt"
        ack_path = world_dir / f"input-ack-{seq}.txt"
        if ack_path.exists():
            try:
                ack_path.unlink()
            except OSError:
                pass
        req_body = f"seq={seq}\ngen=shutdown\naction=stop\nEND=1\n"
        tmp_req = req_path.with_suffix(".tmp")
        tmp_req.write_text(req_body, encoding="utf-8")
        os.replace(tmp_req, req_path)

        deadline = time.monotonic() + grace
        ack = None
        while time.monotonic() < deadline:
            if ack_path.is_file():
                try:
                    raw = ack_path.read_text(encoding="utf-8", errors="replace")
                except OSError:
                    raw = ""
                parsed = _parse_bridge_kv_with_exact_end(raw)
                if parsed is not None:
                    ack = parsed
                    break
            if proc.poll() is not None:
                if ack_path.is_file():
                    try:
                        ack = _parse_bridge_kv_with_exact_end(
                            ack_path.read_text(encoding="utf-8", errors="replace")
                        )
                    except OSError:
                        ack = None
                break
            time.sleep(0.02)

        if ack is None:
            err = "input_bridge.py did not acknowledge shutdown release"
        elif (
            ack.get("seq") != seq
            or ack.get("gen") != "shutdown"
            or ack.get("action") != "stop"
        ):
            err = f"input_bridge.py returned mismatched shutdown acknowledgement: {ack}"
        elif ack.get("status") != "ok":
            detail = ack.get("detail") or "release_failed"
            err = f"input_bridge.py failed to release inputs during shutdown: {detail}"

        if proc.poll() is None:
            if stop_file is not None and err:
                try:
                    stop_file.write_text("stop\n", encoding="ascii")
                except OSError:
                    pass
            try:
                proc.wait(timeout=grace)
            except subprocess.TimeoutExpired:
                terminate_process(proc, grace=grace)
                if not err:
                    err = "input_bridge.py required forced teardown during shutdown"
        if not err and proc.returncode not in (0, None):
            err = f"input_bridge.py exited with code {proc.returncode} during shutdown"
        return err
    finally:
        if log_file is not None:
            try:
                log_file.close()
            except OSError:
                pass


def stop_bridge_process(proc, stop_file, log_file, grace=3, label="bridge"):
    err = ""
    if stop_file is not None:
        try:
            stop_file.write_text("stop\n", encoding="ascii")
        except OSError:
            pass
    if proc is not None:
        if proc.poll() is None:
            try:
                proc.wait(timeout=grace)
            except subprocess.TimeoutExpired:
                terminate_process(proc, grace=grace)
                err = f"{label} required forced teardown during shutdown"
        if not err and proc.returncode not in (0, None):
            err = f"{label} exited with code {proc.returncode} during shutdown"
    if log_file is not None:
        try:
            log_file.close()
        except OSError:
            pass
    return err


def kill_wineserver(wineserver_path, prefix):
    if not wineserver_path:
        return
    env = base_wine_env(prefix, display=None)
    try:
        subprocess.run(
            [wineserver_path, "-k"],
            env=env,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=10,
            check=False,
        )
    except (OSError, subprocess.SubprocessError):
        pass


def wait_wineserver(wineserver_path, env, timeout=15):
    if not wineserver_path:
        return
    try:
        subprocess.run(
            [wineserver_path, "-w"],
            env=env,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=timeout,
            check=False,
        )
    except (OSError, subprocess.SubprocessError):
        pass


def _select_x11_target_window(env, title_hint=None, allow_generic_fallback=True):
    """Select a visible Dream Seeker X11 window.

    When allow_generic_fallback is False (operator desktop), requires an exact unique
    window title match on title_hint and never falls back to broad titles or root.
    """
    xdotool = shutil.which("xdotool")
    if not xdotool:
        return "root" if allow_generic_fallback else None

    def _search(pattern):
        try:
            res = subprocess.run(
                [xdotool, "search", "--onlyvisible", "--name", pattern],
                env=env,
                stdout=subprocess.PIPE,
                stderr=subprocess.DEVNULL,
                text=True,
                timeout=3,
                check=False,
            )
            return [w.strip() for w in res.stdout.splitlines() if w.strip().isdigit()]
        except (OSError, subprocess.SubprocessError):
            return []

    def _area(wid):
        try:
            res = subprocess.run(
                [xdotool, "getwindowgeometry", "--shell", wid],
                env=env,
                stdout=subprocess.PIPE,
                stderr=subprocess.DEVNULL,
                text=True,
                timeout=2,
                check=False,
            )
            kv = {}
            for line in res.stdout.splitlines():
                if "=" in line:
                    k, v = line.split("=", 1)
                    kv[k.strip()] = v.strip()
            w = int(kv.get("WIDTH", "0"))
            h = int(kv.get("HEIGHT", "0"))
            return w * h
        except (OSError, ValueError, subprocess.SubprocessError):
            return 0

    if not allow_generic_fallback:
        if not title_hint:
            return None
        exact_pattern = f"^{re.escape(title_hint)}$"
        wins = _search(exact_pattern)
        if len(wins) != 1:
            return None
        return wins[0] if _area(wins[0]) >= 64 * 64 else None

    patterns = ([f"^{re.escape(title_hint)}$", title_hint] if title_hint else []) + [
        "Naptime",
        "BYOND",
        ".",
    ]
    for pattern in patterns:
        wins = _search(pattern)
        if not wins:
            continue
        scored = sorted(((_area(wid), wid) for wid in wins), reverse=True)
        if scored and scored[0][0] >= 64 * 64:
            return scored[0][1]
    return "root"


def capture_x11_window(
    display,
    output_png,
    clear_xauthority=False,
    title_hint=None,
    allow_generic_fallback=True,
):
    """Attempt a bounded X11 window capture before teardown."""
    import_bin = shutil.which("import")
    if not import_bin or not display:
        return False
    env = dict(os.environ, DISPLAY=display)
    if clear_xauthority:
        env.pop("XAUTHORITY", None)
    target = _select_x11_target_window(
        env,
        title_hint=title_hint,
        allow_generic_fallback=allow_generic_fallback,
    )
    if target is None:
        return False
    try:
        res = subprocess.run(
            [import_bin, "-window", target, str(output_png)],
            env=env,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=5,
            check=False,
        )
        if res.returncode == 0 and output_png.is_file() and output_png.stat().st_size > 0:
            return True
        if allow_generic_fallback and target != "root":
            res = subprocess.run(
                [import_bin, "-window", "root", str(output_png)],
                env=env,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                timeout=5,
                check=False,
            )
            return res.returncode == 0 and output_png.is_file() and output_png.stat().st_size > 0
    except (OSError, subprocess.SubprocessError):
        pass
    return False


def read_ready_port(ready_path):
    if not ready_path.is_file():
        return None
    try:
        raw = ready_path.read_text(encoding="ascii", errors="replace")
    except OSError:
        return None
    if "\n" not in raw and "\r" not in raw:
        return None
    line = raw.splitlines()[0].strip() if raw.splitlines() else ""
    if not line.isdigit():
        raise RuntimeError(f"Invalid port in {ready_path.name}: {line!r}")
    port = int(line)
    if not (1 <= port <= 65535):
        raise RuntimeError(f"Out-of-range port in {ready_path.name}: {port}")
    return port


def normalize_output(raw_text):
    lines = []
    for line in raw_text.replace("\r\n", "\n").replace("\r", "\n").splitlines():
        if HUB_NOISE_RE.match(line):
            continue
        lines.append(line)
    return "\n".join(lines) + ("\n" if lines else "")


def collect_daemon_output(suite_dir, suite, dd_stdout_path):
    """Collect DD transcript once, including 516.1665 file-backed naptime.log."""
    self_log = suite_dir / f"{suite}.log"
    naptime_log = suite_dir / "naptime.log"
    parent_naptime_log = suite_dir.parent / "naptime.log"

    primary_text = ""
    if self_log.is_file() and self_log.stat().st_size > 0:
        primary_text = self_log.read_text(encoding="utf-8-sig", errors="replace")
    elif dd_stdout_path.is_file() and dd_stdout_path.stat().st_size > 0:
        primary_text = dd_stdout_path.read_text(encoding="utf-8-sig", errors="replace")

    parts = [primary_text] if primary_text else []

    for extra_log in (naptime_log, parent_naptime_log):
        if extra_log.is_file() and extra_log.stat().st_size > 0:
            extra_text = extra_log.read_text(encoding="utf-8-sig", errors="replace")
            if extra_text and extra_text not in primary_text:
                parts.append(extra_text)
            break

    if (
        self_log.is_file()
        and self_log.stat().st_size > 0
        and dd_stdout_path.is_file()
        and dd_stdout_path.stat().st_size > 0
    ):
        stdout_text = dd_stdout_path.read_text(encoding="utf-8-sig", errors="replace")
        if "naptime  DM " not in primary_text and "naptime  DM " in stdout_text:
            parts.append(stdout_text)
        else:
            extra_diags = [
                line
                for line in stdout_text.replace("\r\n", "\n").splitlines()
                if DIAGNOSTIC_RE.match(line) and line not in primary_text
            ]
            if extra_diags:
                parts.append("\n".join(extra_diags))

    return normalize_output("\n".join(parts))


def parse_param_flag(params, name):
    for part in (params or "").split("&"):
        if not part or "=" not in part:
            continue
        key, value = part.split("=", 1)
        if key == name and value and value != "0":
            return True
    return False


def _is_allowed_post_done_teardown(line):
    return any(pat.fullmatch(line) for pat in POST_DONE_TEARDOWN_ALLOWLIST)


def evaluate_output(
    output_text,
    expected_build,
    list_only=False,
    interactive=False,
    verbose=False,
    trace=False,
):
    """Validate transcript structure, mode, identity, diagnostics, rows, summary, and verdict."""
    normalized = normalize_output(output_text)
    lines = normalized.splitlines()

    done_indices = [i for i, line in enumerate(lines) if line == "DONE"]
    if len(done_indices) == 1:
        done_idx = done_indices[0]
        trailing_after_done = lines[done_idx + 1 :]
        if trailing_after_done and all(
            (not t.strip()) or _is_allowed_post_done_teardown(t)
            for t in trailing_after_done
        ):
            lines = lines[: done_idx + 1]

    for line in lines:
        if DIAGNOSTIC_RE.match(line):
            return 2, None, f"unexpected engine diagnostic: {line}"

    header_indices = [i for i, line in enumerate(lines) if line.startswith("naptime  DM ")]
    if not header_indices:
        return 2, None, "missing naptime header"
    if len(header_indices) > 1:
        return 2, None, f"repeated naptime header ({len(header_indices)} found)"

    header_idx = header_indices[0]
    header_match = HEADER_RE.fullmatch(lines[header_idx])
    if not header_match:
        return 2, None, f"malformed naptime header: {lines[header_idx]}"
    dm_ver, dd_ver, system_type = header_match.groups()
    if dm_ver != dd_ver:
        return 2, None, f"DM/DD version mismatch: DM {dm_ver} vs DD {dd_ver}"
    if system_type != "MS Windows":
        return 2, None, f"unexpected system type in header: {system_type}"
    if expected_build and dm_ver != expected_build:
        return 2, None, f"expected build {expected_build} got {dm_ver}"

    result_indices = [i for i, line in enumerate(lines) if line.startswith("RESULT ")]
    done_indices = [i for i, line in enumerate(lines) if line == "DONE"]
    if len(result_indices) != 1:
        return 2, None, f"expected 1 RESULT line, found {len(result_indices)}"
    if len(done_indices) != 1:
        return 2, None, f"expected 1 DONE marker, found {len(done_indices)}"
    if done_indices[0] != len(lines) - 1 or result_indices[0] != len(lines) - 2:
        return 2, None, "terminal RESULT/DONE pair must be the final two lines"

    trimmed_lines = lines[header_idx:]
    if len(trimmed_lines) < 4:
        return 2, None, "incomplete transcript"
    trimmed = "\n".join(trimmed_lines) + "\n"

    result_match = RESULT_RE.fullmatch(trimmed_lines[-2])
    if not result_match:
        return 2, trimmed, f"unexpected result line: {trimmed_lines[-2]}"
    verdict = result_match.group(1)

    body_lines = trimmed_lines[1:-2]
    full_summary_hits = [
        (i, m) for i, line in enumerate(body_lines) if (m := FULL_SUMMARY_RE.fullmatch(line))
    ]
    list_summary_hits = [
        (i, m) for i, line in enumerate(body_lines) if (m := LIST_SUMMARY_RE.fullmatch(line))
    ]
    if len(full_summary_hits) + len(list_summary_hits) != 1:
        return (
            2,
            trimmed,
            f"expected 1 summary line, found {len(full_summary_hits) + len(list_summary_hits)}",
        )

    if list_only:
        if not list_summary_hits:
            return 2, trimmed, "expected listing summary in --list mode"
        sum_idx, sum_match = list_summary_hits[0]
        if sum_idx != len(body_lines) - 1:
            return 2, trimmed, "unexpected trailing lines after listing summary"
        case_count = int(sum_match.group(1))
        content_lines = [line for line in body_lines[:sum_idx] if line.strip()]
        if case_count == 0:
            if verdict != "ERROR":
                return 2, trimmed, f"verdict {verdict} does not match 0-case listing (expected ERROR)"
            if content_lines != ["ERROR selection  no cases"]:
                return 2, trimmed, "0-case listing missing selection error row"
        else:
            if verdict != "PASS":
                return 2, trimmed, f"verdict {verdict} does not match listing count {case_count} (expected PASS)"
            seen_ids = set()
            for row in content_lines:
                m = LIST_ROW_RE.fullmatch(row)
                if not m:
                    return 2, trimmed, f"malformed listing row: {row}"
                case_id = m.group(1)
                if case_id in seen_ids:
                    return 2, trimmed, f"duplicate listing ID: {case_id}"
                seen_ids.add(case_id)
            if len(seen_ids) != case_count:
                return (
                    2,
                    trimmed,
                    f"listing count {case_count} does not match {len(seen_ids)} listed IDs",
                )
    else:
        if not full_summary_hits:
            return 2, trimmed, "received listing summary when execution was requested"
        sum_idx, sum_match = full_summary_hits[0]
        trailing = body_lines[sum_idx + 1 :]
        checks_match = None
        if len(trailing) == 1:
            checks_match = CHECKS_SUMMARY_RE.fullmatch(trailing[0])
            if not checks_match:
                return 2, trimmed, f"unexpected lines after summary: {trailing[0]}"
        elif trailing:
            return 2, trimmed, f"unexpected lines after summary: {trailing[0]}"

        if verbose and not interactive and checks_match is None:
            return 2, trimmed, "verbose run missing check totals line"
        require_all_rows = (not interactive) and bool(verbose or checks_match is not None)

        counts = dict(
            zip(
                ("PASS", "FAIL", "ERROR", "XFAIL", "XPASS", "SKIP", "UNSUPPORTED", "UNAVAILABLE"),
                map(int, sum_match.groups()),
            )
        )
        total = sum(counts.values())
        if total == 0:
            if interactive and verdict == "NEUTRAL":
                manual_grades, _manual_sum, manual_err = _parse_manual_transcript_rows(
                    body_lines[:sum_idx]
                )
                if manual_err:
                    return 2, trimmed, manual_err
                if manual_grades:
                    return (
                        2,
                        trimmed,
                        f"zero-case summary contradicts {len(manual_grades)} MANUAL rows",
                    )
                return 3, trimmed, ""
            return 2, trimmed, "summary reports zero cases"
        if counts["ERROR"] > 0:
            expected_verdict = "ERROR"
        elif counts["FAIL"] > 0:
            expected_verdict = "FAIL"
        elif counts["XPASS"] > 0 or counts["SKIP"] > 0 or (counts["PASS"] == 0 and counts["XFAIL"] == 0):
            expected_verdict = "NEUTRAL"
        else:
            expected_verdict = "PASS"
        if verdict != expected_verdict:
            return (
                2,
                trimmed,
                f"verdict {verdict} does not match summary counts (expected {expected_verdict})",
            )

        if interactive:
            manual_grades, manual_summary, manual_err = _parse_manual_transcript_rows(
                body_lines[:sum_idx]
            )
            if manual_err:
                return 2, trimmed, manual_err
            tx_pass = sum(1 for a, _, _ in manual_grades if a == "pass")
            tx_fail = sum(1 for a, _, _ in manual_grades if a == "fail")
            tx_skip = sum(1 for a, _, _ in manual_grades if a == "skip")
            tx_int = sum(1 for a, _, _ in manual_grades if a == "interrupted")
            if manual_summary is None:
                return 2, trimmed, "interactive transcript missing MANUAL_SUMMARY line"
            s_pass, s_fail, s_skip, s_int, _s_total = map(int, manual_summary.groups())
            if (tx_pass, tx_fail, tx_skip, tx_int) != (s_pass, s_fail, s_skip, s_int):
                return (
                    2,
                    trimmed,
                    f"MANUAL rows ({tx_pass}P/{tx_fail}F/{tx_skip}S/{tx_int}I) do not match "
                    f"MANUAL_SUMMARY ({s_pass}P/{s_fail}F/{s_skip}S/{s_int}I)",
                )
            if (
                counts["PASS"] != tx_pass
                or counts["FAIL"] != tx_fail
                or counts["SKIP"] != tx_skip + tx_int
                or counts["ERROR"] != 0
                or counts["XFAIL"] != 0
                or counts["XPASS"] != 0
                or counts["UNSUPPORTED"] != 0
                or counts["UNAVAILABLE"] != 0
            ):
                return (
                    2,
                    trimmed,
                    f"MANUAL rows ({tx_pass}P/{tx_fail}F/{tx_skip + tx_int}S) do not match "
                    f"summary counts ({counts['PASS']}P/{counts['FAIL']}F/{counts['SKIP']}S)",
                )
        else:
            observed = {k: 0 for k in counts}
            grouped_skips = {"UNSUPPORTED": 0, "UNAVAILABLE": 0}
            case_status = {}
            check_rows = []
            check_counts = {"PASS": 0, "FAIL": 0, "ERROR": 0}
            case_check_states = {}
            for row in body_lines[:sum_idx]:
                if row.startswith("CHECK "):
                    cm = CHECK_ROW_RE.fullmatch(row)
                    if not cm:
                        return 2, trimmed, f"malformed CHECK row: {row}"
                    cid, _site, cstate = cm.groups()
                    if cid in case_status:
                        return 2, trimmed, f"CHECK row appeared after result for {cid}"
                    check_rows.append((cid, cstate))
                    check_counts[cstate] += 1
                    case_check_states.setdefault(cid, set()).add(cstate)
                    continue
                sm = STATUS_ROW_RE.fullmatch(row)
                if not sm:
                    continue
                status, token, _rest = sm.groups()
                if status in grouped_skips and token.isdigit():
                    grouped_skips[status] += int(token)
                    continue
                if token in case_status:
                    return 2, trimmed, f"duplicate result ID: {token}"
                case_status[token] = status
                observed[status] += 1

            for status in ("FAIL", "ERROR", "XPASS", "SKIP"):
                if observed[status] != counts[status]:
                    return (
                        2,
                        trimmed,
                        f"observed {observed[status]} {status} rows but summary reports {counts[status]}",
                    )
            for status, obs_n in observed.items():
                if obs_n > counts[status]:
                    return (
                        2,
                        trimmed,
                        f"observed {obs_n} {status} rows exceeding summary count {counts[status]}",
                    )
            for status, grp_n in grouped_skips.items():
                if grp_n > counts[status]:
                    return (
                        2,
                        trimmed,
                        f"grouped {status} count {grp_n} exceeds summary count {counts[status]}",
                    )
            if require_all_rows:
                for status, expected_n in counts.items():
                    if observed[status] != expected_n:
                        return (
                            2,
                            trimmed,
                            f"verbose transcript has {observed[status]} {status} rows but summary reports {expected_n}",
                        )

            executed_cases = counts["PASS"] + counts["FAIL"] + counts["XFAIL"] + counts["XPASS"]
            if trace and executed_cases > 0 and not check_rows:
                return 2, trimmed, "trace run missing CHECK rows"
            if trace or check_rows:
                if checks_match is not None:
                    total_checks, total_mismatches, total_exceptions = map(int, checks_match.groups())
                    if len(check_rows) != total_checks:
                        return (
                            2,
                            trimmed,
                            f"observed {len(check_rows)} CHECK rows but check totals report {total_checks}",
                        )
                    if check_counts["FAIL"] != total_mismatches:
                        return (
                            2,
                            trimmed,
                            f"observed {check_counts['FAIL']} failing CHECK rows but check totals report {total_mismatches} mismatches",
                        )
                    if check_counts["ERROR"] > total_exceptions:
                        return (
                            2,
                            trimmed,
                            f"observed {check_counts['ERROR']} error CHECK rows exceeding {total_exceptions} exceptions",
                        )
                for cid, states in case_check_states.items():
                    if "FAIL" in states or "ERROR" in states:
                        st = case_status.get(cid)
                        if st in ("PASS", "XPASS"):
                            return (
                                2,
                                trimmed,
                                f"case {cid} reported {st} despite failing CHECK",
                            )
                        if counts["FAIL"] == 0 and counts["ERROR"] == 0 and counts["XFAIL"] == 0:
                            return (
                                2,
                                trimmed,
                                f"failing CHECK for {cid} contradicts summary counts",
                            )
                if trace and require_all_rows:
                    for cid, st in case_status.items():
                        if st in ("PASS", "FAIL", "XFAIL", "XPASS") and cid not in case_check_states:
                            return 2, trimmed, f"trace run missing CHECK rows for {cid}"

    exit_map = {"PASS": 0, "FAIL": 1, "ERROR": 2, "NEUTRAL": 3}
    return exit_map[verdict], trimmed, ""


class ManualOutcomesSyncer:
    """Incrementally append completed JSONL records from DM scratch to NAPTIME_INTERACTIVE_LOG."""

    def __init__(self, src_path, dest_path=None):
        self.src_path = Path(src_path)
        self.dest_path = Path(dest_path) if dest_path is not None else None
        self._offset = 0

    def flush(self, final=False):
        if self.dest_path is None or not self.src_path.is_file():
            return 0
        try:
            raw = self.src_path.read_bytes()
        except OSError:
            return 0
        if len(raw) <= self._offset:
            return 0
        pending = raw[self._offset :]
        if not final:
            last_nl = pending.rfind(b"\n")
            if last_nl < 0:
                return 0
            chunk = pending[: last_nl + 1]
        else:
            chunk = pending
        if not chunk:
            return 0
        self.dest_path.parent.mkdir(parents=True, exist_ok=True)
        with open(self.dest_path, "ab") as fh:
            fh.write(chunk)
            if final and not chunk.endswith(b"\n"):
                fh.write(b"\n")
        self._offset += len(chunk)
        return len(chunk)


def sync_interactive_outcomes(suite_dir, dest_log_path):
    """Copy append-only manual_outcomes.jsonl from DM scratch to NAPTIME_INTERACTIVE_LOG."""
    src = suite_dir / "manual_outcomes.jsonl"
    if not src.is_file() or src.stat().st_size == 0:
        return None
    if dest_log_path is None:
        return src
    syncer = ManualOutcomesSyncer(src, dest_log_path)
    syncer.flush(final=True)
    return Path(dest_log_path)


def select_interactive_cases(repo_root, filter_prefix="", exact=False):
    """Return ordered case IDs selected from client/interactive.dme for filter/exact."""
    dme = Path(repo_root) / "client" / "interactive.dme"
    if not dme.is_file():
        return None
    selected = []
    seen = set()
    prefix = f"{filter_prefix}/" if filter_prefix else ""
    for line in dme.read_text(encoding="utf-8", errors="replace").splitlines():
        m = INTERACTIVE_REG_RE.match(line)
        if not m:
            continue
        cid = m.group(1)
        if cid in seen:
            continue
        seen.add(cid)
        if not filter_prefix or cid == filter_prefix or (not exact and cid.startswith(prefix)):
            selected.append(cid)
    return selected


def _parse_manual_transcript_rows(lines):
    """Parse emitted MANUAL <Action> <case_id>  token=<tok> rows and MANUAL_SUMMARY."""
    grades = []
    seen_cases = set()
    seen_tokens = set()
    summary_match = None
    for line in lines:
        if line.startswith("MANUAL_SUMMARY"):
            sm = MANUAL_SUMMARY_RE.fullmatch(line)
            if not sm:
                return [], None, f"malformed MANUAL_SUMMARY line: {line}"
            if summary_match is not None:
                return [], None, "multiple MANUAL_SUMMARY lines in interactive transcript"
            summary_match = sm
            continue
        if line.startswith("MANUAL "):
            mm = MANUAL_ROW_RE.fullmatch(line)
            if not mm:
                return [], summary_match, f"malformed MANUAL transcript row: {line}"
            action = mm.group(1).lower()
            case_id = mm.group(2)
            rest = (mm.group(3) or "").strip()
            first_seg = rest.split("  ", 1)[0].strip() if rest else ""
            if not first_seg.startswith("token=") or not first_seg[6:].strip():
                return [], summary_match, f"MANUAL transcript row missing token for {case_id}: {line}"
            tok = first_seg[6:].strip()
            if case_id in seen_cases:
                return [], summary_match, f"duplicate MANUAL transcript row for {case_id}"
            if tok in seen_tokens:
                return [], summary_match, f"duplicate MANUAL transcript token {tok!r}"
            seen_cases.add(case_id)
            seen_tokens.add(tok)
            grades.append((action, case_id, tok))
    return grades, summary_match, ""


def reconcile_interactive_outcomes(
    outcomes_path,
    output_text,
    expected_run=None,
    expected_build=None,
    expected_environment="MS Windows",
    expected_fixture_rev=None,
    expected_cases=None,
):
    """Validate persisted outcomes.jsonl against selection, metadata, attempts, and verdict.

    Returns (exit_code, error_message). Empty error_message means valid reconciliation.
    """
    normalized = normalize_output(output_text or "")
    lines = normalized.splitlines()

    header_build = None
    header_env = None
    for line in lines:
        if MANUAL_RESTORE_FAIL_RE.match(line):
            return 2, f"operator restoration failed after retry: {line}"
        hm = HEADER_RE.fullmatch(line)
        if hm:
            header_build = hm.group(1)
            header_env = hm.group(3)
    transcript_grades, summary_match, tx_err = _parse_manual_transcript_rows(lines)
    if tx_err:
        return 2, tx_err
    verdict_match = None
    for line in reversed(lines):
        vm = RESULT_RE.fullmatch(line)
        if vm:
            verdict_match = vm
            break
    transcript_verdict = verdict_match.group(1) if verdict_match else None

    want_build = expected_build or header_build
    want_env = expected_environment or header_env
    expected_set = set(expected_cases) if expected_cases is not None else None

    file_path = Path(outcomes_path) if outcomes_path is not None else None
    if file_path is None or not file_path.is_file():
        return 2, "missing manual_outcomes.jsonl for interactive run"

    raw_lines = file_path.read_text(encoding="utf-8", errors="replace").splitlines()
    required_keys = (
        "run",
        "build",
        "environment",
        "case_id",
        "trial_token",
        "attempt",
        "action",
        "fixture_rev",
    )
    records = []
    for lineno, line in enumerate(raw_lines, 1):
        stripped = line.strip()
        if not stripped:
            continue
        try:
            rec = json.loads(stripped)
        except json.JSONDecodeError as exc:
            return 2, f"malformed JSON in manual outcomes at line {lineno}: {exc}"
        if not isinstance(rec, dict):
            return 2, f"malformed manual outcome record at line {lineno}"
        missing_keys = [
            k
            for k in required_keys
            if k not in rec
            or rec[k] is None
            or (isinstance(rec[k], str) and not rec[k].strip())
        ]
        if missing_keys:
            return 2, f"missing manual outcome fields {missing_keys} at line {lineno}"
        if not isinstance(rec["fixture_rev"], str) or not rec["fixture_rev"].strip():
            return 2, f"invalid fixture_rev {rec['fixture_rev']!r} at line {lineno}"
        attempt = rec["attempt"]
        if not isinstance(attempt, int) or isinstance(attempt, bool) or attempt < 1:
            return 2, f"invalid manual attempt {attempt!r} at line {lineno}"
        records.append(rec)

    if not records:
        return 2, "manual_outcomes.jsonl contains no records"

    seen_tokens = set()
    case_state = {}
    terminal_records = []
    ever_failed = set()
    interruptions = 0
    run_id = None
    seen_build = None
    seen_env = None
    seen_rev = None
    for rec in records:
        cur_run = str(rec["run"])
        if expected_run and cur_run != expected_run:
            return 2, f"manual run ID {cur_run!r} does not match expected {expected_run!r}"
        if run_id is None:
            run_id = cur_run
        elif cur_run != run_id:
            return 2, f"mismatched manual run ID {cur_run!r} (expected {run_id!r})"

        cur_build = str(rec["build"]).strip()
        if want_build and cur_build != want_build:
            return 2, f"manual outcome build {cur_build!r} does not match expected {want_build!r}"
        if seen_build is None:
            seen_build = cur_build
        elif cur_build != seen_build:
            return 2, f"mismatched manual build {cur_build!r} (expected {seen_build!r})"

        cur_env = str(rec["environment"]).strip()
        if want_env and cur_env != want_env:
            return 2, f"manual outcome environment {cur_env!r} does not match expected {want_env!r}"
        if seen_env is None:
            seen_env = cur_env
        elif cur_env != seen_env:
            return 2, f"mismatched manual environment {cur_env!r} (expected {seen_env!r})"

        cur_rev = str(rec["fixture_rev"]).strip()
        if expected_fixture_rev and cur_rev != expected_fixture_rev:
            return (
                2,
                f"manual outcome fixture_rev {cur_rev!r} does not match expected {expected_fixture_rev!r}",
            )
        if seen_rev is None:
            seen_rev = cur_rev
        elif cur_rev != seen_rev:
            return 2, f"mismatched manual fixture_rev {cur_rev!r} (expected {seen_rev!r})"

        cid = str(rec["case_id"])
        if expected_set is not None and cid not in expected_set:
            return 2, f"unregistered or unselected manual case {cid!r}"

        tok = str(rec["trial_token"])
        attempt = rec["attempt"]
        action = str(rec["action"]).lower()
        if action not in ("pass", "fail", "skip", "replay", "interrupted", "interrupt"):
            return 2, f"unknown manual action {rec['action']!r} for {cid}"
        if tok in seen_tokens:
            return 2, f"duplicate manual token {tok!r} for {cid}"
        seen_tokens.add(tok)

        info = case_state.setdefault(cid, {"last_attempt": 0, "final": None})
        if attempt != info["last_attempt"] + 1:
            return (
                2,
                f"non-consecutive attempt {attempt} after {info['last_attempt']} for {cid}",
            )
        if action == "replay":
            if info["final"] is not None:
                return 2, f"illegal Replay after terminal {info['final']!r} for {cid}"
            info["last_attempt"] = attempt
        elif action in ("interrupted", "interrupt"):
            if info["final"] is not None:
                return 2, f"illegal Interrupted after terminal {info['final']!r} for {cid}"
            interruptions += 1
            info["last_attempt"] = attempt
            info["final"] = "interrupted"
            terminal_records.append(("interrupted", cid, tok))
        else:
            if info["final"] is not None:
                return 2, f"duplicate terminal action {action!r} after {info['final']!r} for {cid}"
            info["last_attempt"] = attempt
            info["final"] = action
            terminal_records.append((action, cid, tok))
            if action == "fail":
                ever_failed.add(cid)

    incomplete_replays = [cid for cid, st in case_state.items() if st["final"] is None]
    if incomplete_replays:
        return 2, f"manual trial ended on Replay without terminal action: {incomplete_replays[0]}"

    if len(transcript_grades) != len(terminal_records):
        return (
            2,
            f"manual transcript emitted {len(transcript_grades)} MANUAL rows "
            f"but outcomes log has {len(terminal_records)} terminal grades",
        )
    for idx, (tx_row, jsonl_row) in enumerate(zip(transcript_grades, terminal_records), 1):
        if tx_row != jsonl_row:
            tx_act, tx_cid, tx_tok = tx_row
            j_act, j_cid, j_tok = jsonl_row
            return (
                2,
                f"manual transcript row #{idx} ({tx_act} {tx_cid} token={tx_tok}) "
                f"does not match outcomes log ({j_act} {j_cid} token={j_tok})",
            )

    finals = {cid: st["final"] for cid, st in case_state.items()}
    pass_n = sum(1 for v in finals.values() if v == "pass")
    fail_n = sum(1 for v in finals.values() if v == "fail")
    skip_n = sum(1 for v in finals.values() if v == "skip")
    int_n = sum(1 for v in finals.values() if v == "interrupted")

    selected_total = len(expected_set) if expected_set is not None else None
    if summary_match is None:
        return 2, "interactive transcript missing MANUAL_SUMMARY line"
    s_pass, s_fail, s_skip, s_int, s_total = map(int, summary_match.groups())
    if selected_total is not None and s_total != selected_total:
        return (
            2,
            f"manual summary total {s_total} does not match selected trial count {selected_total}",
        )
    selected_total = s_total
    if (s_pass, s_fail, s_skip, s_int) != (pass_n, fail_n, skip_n, int_n):
        return (
            2,
            f"manual summary ({s_pass}P/{s_fail}F/{s_skip}S/{s_int}I) does not match "
            f"outcomes log ({pass_n}P/{fail_n}F/{skip_n}S/{int_n}I)",
        )

    missing_selected = (
        sorted(expected_set - set(finals))
        if expected_set is not None
        else ([] if selected_total is None or len(finals) >= selected_total else ["<missing>"])
    )
    if missing_selected and interruptions == 0:
        return (
            2,
            f"missing terminal outcomes for selected manual trials without interruption: {missing_selected[0]}",
        )
    if ever_failed or fail_n > 0:
        expected_verdict, code = "FAIL", 1
    elif skip_n > 0 or interruptions > 0 or missing_selected or pass_n == 0:
        expected_verdict, code = "NEUTRAL", 3
    else:
        expected_verdict, code = "PASS", 0

    if transcript_verdict and transcript_verdict != expected_verdict:
        return (
            2,
            f"manual transcript verdict {transcript_verdict} does not match reconciled "
            f"outcomes verdict {expected_verdict}",
        )
    return code, ""


def extract_filter_param(params):
    for part in params.split("&"):
        if part.startswith("filter=") and len(part) > 7:
            return part.split("=", 1)[1]
    return None


def analyze_failure_context(params, output_text, exit_code, runner_reason):
    """Extract failing case IDs, selected case, and a non-blank failure reason."""
    filter_val = extract_filter_param(params or "")
    lines = (output_text or "").splitlines()

    failing_cases = []
    unexpected_passes = []
    skipped_cases = []
    last_case = None
    first_problem_summary = None

    for idx, line in enumerate(lines):
        m = STATUS_ROW_RE.fullmatch(line)
        if m:
            status, case_id, inline_reason = m.groups()
            if status in ("UNSUPPORTED", "UNAVAILABLE") and case_id.isdigit():
                continue
            last_case = case_id
            detail = ""
            if idx + 1 < len(lines) and lines[idx + 1].startswith("  "):
                detail = lines[idx + 1].strip()
            if status in ("FAIL", "ERROR"):
                if case_id not in failing_cases:
                    failing_cases.append(case_id)
                if first_problem_summary is None:
                    extra = detail or (inline_reason or "").strip()
                    first_problem_summary = (
                        f"{status} {case_id}: {extra}" if extra else f"{status} {case_id}"
                    )
            elif status == "XPASS":
                if case_id not in unexpected_passes:
                    unexpected_passes.append(case_id)
                if first_problem_summary is None:
                    first_problem_summary = f"XPASS {case_id}"
            elif status == "SKIP":
                if case_id not in skipped_cases:
                    skipped_cases.append(case_id)
                if first_problem_summary is None:
                    extra = (inline_reason or "").strip()
                    first_problem_summary = (
                        f"SKIP {case_id}: {extra}" if extra else f"SKIP {case_id}"
                    )
            continue
        mm = MANUAL_ROW_RE.fullmatch(line)
        if mm:
            action, case_id, extra = mm.groups()
            last_case = case_id
            if action == "Fail":
                if case_id not in failing_cases:
                    failing_cases.append(case_id)
                if first_problem_summary is None:
                    first_problem_summary = f"MANUAL Fail {case_id}" + (
                        f": {extra.strip()}" if extra and extra.strip() else ""
                    )
            continue
        cm = re.match(r"^CHECK (\S+) ", line)
        if cm:
            last_case = cm.group(1)

    if failing_cases:
        selected_case = failing_cases[0]
    elif unexpected_passes:
        selected_case = unexpected_passes[0]
    elif filter_val:
        selected_case = filter_val
    elif skipped_cases:
        selected_case = skipped_cases[0]
    else:
        selected_case = last_case

    reason = (runner_reason or "").strip()
    if not reason and exit_code != 0:
        if first_problem_summary:
            reason = first_problem_summary
        elif exit_code == 3:
            reason = "RESULT NEUTRAL"
        elif exit_code == 1:
            reason = "RESULT FAIL"
        else:
            reason = f"exit code {exit_code}"

    return {
        "filter": filter_val,
        "failing_cases": failing_cases,
        "unexpected_passes": unexpected_passes,
        "selected_case": selected_case,
        "reason": reason,
    }


def save_failure_artifacts(
    artifacts_root,
    suite,
    build,
    exit_code,
    reason,
    params,
    output_text,
    workdir,
    prefix,
    extra_files,
    bridge_artifact_dirs=None,
):
    ensure_cachedir_tag(artifacts_root)
    stamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    tag = f"{suite}-{build or 'default'}-{stamp}-{os.getpid()}"
    dest = artifacts_root / tag
    dest.mkdir(parents=True, exist_ok=True)

    keep_empty = {
        "wineboot.log",
        "build.log",
        "dd.stdout.log",
        "dd.self.log",
        "dreamseeker.log",
        "xvfb.log",
        "capture_bridge.log",
        "input_bridge.log",
    }
    copied_shots = []
    skin_snapshot = None
    for name, src in extra_files.items():
        if src is None or not Path(src).is_file():
            continue
        size = Path(src).stat().st_size
        if size == 0 and name not in keep_empty:
            continue
        shutil.copy2(src, dest / name)
        if size > 0 and name.lower().endswith(".png"):
            copied_shots.append(name)
        if size > 0 and name == "skin-state.txt":
            skin_snapshot = name

    bridge_files = {}
    for subdir_name, src_dir in (bridge_artifact_dirs or {}).items():
        if src_dir is None or not Path(src_dir).is_dir():
            continue
        copied = []
        sub_dest = dest / subdir_name
        for item in sorted(Path(src_dir).iterdir()):
            if not item.is_file():
                continue
            sub_dest.mkdir(exist_ok=True)
            shutil.copy2(item, sub_dest / item.name)
            copied.append(item.name)
        if copied:
            bridge_files[subdir_name] = copied

    shots_dest = dest / "screenshots"
    shot_sources = []
    if prefix is not None:
        shot_sources.extend(
            (prefix / "drive_c/users").glob("*/Documents/BYOND/screenshots/*.png")
        )
    if workdir is not None:
        shot_sources.extend(
            p for p in workdir.rglob("*.png") if "fixtures" not in p.parts
        )
    for i, shot in enumerate(shot_sources):
        if not shot.is_file():
            continue
        shots_dest.mkdir(exist_ok=True)
        out_name = shot.name if not (shots_dest / shot.name).exists() else f"{i}_{shot.name}"
        shutil.copy2(shot, shots_dest / out_name)
        copied_shots.append(f"screenshots/{out_name}")

    ctx = analyze_failure_context(params, output_text, exit_code, reason)
    meta = {
        "suite": suite,
        "build": build or None,
        "exit_code": exit_code,
        "reason": ctx["reason"],
        "params": params,
        "filter": ctx["filter"],
        "selected_case": ctx["selected_case"],
        "failing_cases": ctx["failing_cases"],
        "unexpected_passes": ctx["unexpected_passes"],
        "skin_snapshot": skin_snapshot,
        "screenshots": copied_shots,
        "capture_artifacts": bridge_files.get("capture", []),
        "bridge_artifacts": bridge_files,
    }
    (dest / "meta.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")
    return dest


def copy_workspace(repo_root, workdir):
    ignore = shutil.ignore_patterns("__pycache__", "*.pyc", "*.dmb", "*.rsc")
    for sub in ("framework", "compat", "client"):
        src = repo_root / sub
        if src.is_dir():
            shutil.copytree(src, workdir / sub, ignore=ignore)


def build_params_string(
    base_params,
    client_timeout,
    expected_build,
    list_only,
    extra_params=None,
):
    parts = [p for p in base_params.split("&") if p]
    keys = {p.split("=", 1)[0] for p in parts}
    if list_only and "list" not in keys:
        parts.append("list=1")
    if not list_only and "client_timeout" not in keys:
        parts.append(f"client_timeout={client_timeout}")
    if expected_build and "expect_build" not in keys:
        parts.append(f"expect_build={expected_build}")
    if extra_params:
        for key, value in extra_params.items():
            if key not in keys and value is not None and str(value) != "":
                parts.append(f"{key}={value}")
                keys.add(key)
    return "&".join(parts)


def run_dd_and_client(
    suite,
    suite_dir,
    wine_path,
    dd_exe,
    ds_exe,
    headless_env,
    gui_env,
    display,
    full_params,
    dd_stdout_path,
    ds_log_path,
    x11_capture_png,
    x11_failure_png,
    startup_timeout,
    run_timeout,
    requested_port,
    clear_xauthority=False,
    watched_bridges=(),
    interactive=False,
    title_hint=None,
    outcomes_syncer=None,
):
    """Run one DD + Dream Seeker attempt. Returns (failure_reason, port_collision)."""
    dd_proc = None
    ds_proc = None
    ready_path = suite_dir / "client-ready.txt"
    failure_skin_path = suite_dir / "client-failure-skin.txt"
    failure_ack_path = suite_dir / "client-failure-capture-ack.txt"
    quit_requested_path = suite_dir / "client-quit-requested.txt"
    quit_failed_path = suite_dir / "client-quit-failed.txt"
    quit_timeout_path = suite_dir / "client-quit-timeout.txt"
    for stale in (
        ready_path,
        failure_skin_path,
        failure_ack_path,
        quit_requested_path,
        quit_failed_path,
        quit_timeout_path,
    ):
        if stale.exists():
            stale.unlink()

    dd_cmd = [
        wine_path,
        dd_exe,
        f"{suite}.dmb",
        str(requested_port),
        "-close",
        "-invisible",
        "-quiet",
        "-safe",
        "-ip",
        "127.0.0.1",
        "-logself",
        "-params",
        full_params,
    ]
    failure_reason = ""
    try:
        with open(dd_stdout_path, "wb") as dd_out, open(ds_log_path, "wb") as ds_out:
            dd_proc = subprocess.Popen(
                dd_cmd,
                cwd=suite_dir,
                env=headless_env,
                stdout=dd_out,
                stderr=subprocess.STDOUT,
            )

            startup_deadline = time.monotonic() + startup_timeout
            ready_port = None
            while time.monotonic() < startup_deadline:
                ready_port = read_ready_port(ready_path)
                if ready_port is not None:
                    break
                if dd_proc.poll() is not None:
                    ready_port = read_ready_port(ready_path)
                    break
                for label, bproc in watched_bridges:
                    if bproc is not None and bproc.poll() is not None:
                        failure_reason = (
                            f"{label} exited early (code {bproc.returncode}) during startup"
                        )
                        terminate_process(dd_proc)
                        return failure_reason, False
                time.sleep(0.05)

            if dd_proc.poll() is not None:
                diag = collect_daemon_output(suite_dir, suite, dd_stdout_path)
                if requested_port != 0 and PORT_COLLISION_RE.search(diag):
                    return "port bind collision", True
                if dd_proc.returncode != 0:
                    return f"dd.exe exited with code {dd_proc.returncode}", False
                return "", False

            if ready_port is None:
                failure_reason = (
                    f"dd.exe did not write client-ready.txt within {startup_timeout}s"
                )
                terminate_process(dd_proc)
                return failure_reason, False

            if requested_port != 0 and ready_port != requested_port:
                failure_reason = (
                    f"client-ready.txt port {ready_port} does not match requested {requested_port}"
                )
                terminate_process(dd_proc)
                return failure_reason, False

            ds_cmd = [wine_path, ds_exe, f"byond://127.0.0.1:{ready_port}"]
            ds_proc = subprocess.Popen(
                ds_cmd,
                cwd=suite_dir,
                env=gui_env,
                stdout=ds_out,
                stderr=subprocess.STDOUT,
            )
            run_deadline = time.monotonic() + run_timeout
            ds_exited_at = None
            ds_exited_before_quit = None
            ds_grace = 10.0 if interactive else 5.0
            while time.monotonic() < run_deadline:
                if outcomes_syncer is not None:
                    outcomes_syncer.flush(final=False)
                if (
                    x11_failure_png is not None
                    and failure_skin_path.is_file()
                    and not failure_ack_path.is_file()
                    and ds_proc.poll() is None
                ):
                    try:
                        snap_text = failure_skin_path.read_text(encoding="utf-8", errors="replace")
                    except OSError:
                        snap_text = ""
                    if "---\n" in snap_text:
                        capture_x11_window(
                            display,
                            x11_failure_png,
                            clear_xauthority=clear_xauthority,
                            title_hint=title_hint,
                            allow_generic_fallback=not interactive,
                        )
                        failure_ack_path.write_text("1\n", encoding="ascii")
                for label, bproc in watched_bridges:
                    if bproc is not None and bproc.poll() is not None:
                        failure_reason = (
                            f"{label} exited early (code {bproc.returncode}) before shutdown"
                        )
                        break
                if failure_reason:
                    break
                if dd_proc.poll() is not None:
                    break
                if ds_proc.poll() is not None:
                    if ds_exited_at is None:
                        ds_exited_at = time.monotonic()
                        if (not interactive) and (not quit_requested_path.is_file()):
                            ds_exited_before_quit = ds_proc.returncode
                    elif time.monotonic() - ds_exited_at >= ds_grace:
                        failure_reason = (
                            f"dreamseeker.exe exited early (code {ds_proc.returncode}) "
                            "before dd.exe completed"
                        )
                        break
                time.sleep(0.1)

            if dd_proc.poll() is None:
                if not failure_reason:
                    failure_reason = f"client suite timed out after {run_timeout}s"
                capture_x11_window(
                    display,
                    x11_capture_png,
                    clear_xauthority=clear_xauthority,
                    title_hint=title_hint,
                    allow_generic_fallback=not interactive,
                )
                terminate_process(ds_proc)
                terminate_process(dd_proc)
            else:
                if ds_proc is not None and ds_proc.poll() is None:
                    try:
                        ds_proc.wait(timeout=5)
                    except subprocess.TimeoutExpired:
                        capture_x11_window(
                            display,
                            x11_capture_png,
                            clear_xauthority=clear_xauthority,
                            title_hint=title_hint,
                            allow_generic_fallback=not interactive,
                        )
                        terminate_process(ds_proc)
                        failure_reason = (
                            "dreamseeker.exe required forced teardown after shutdown"
                        )
                if not failure_reason:
                    for label, bproc in watched_bridges:
                        if bproc is not None and bproc.poll() is not None:
                            failure_reason = (
                                f"{label} exited early (code {bproc.returncode}) before shutdown"
                            )
                            break
                if not failure_reason:
                    if dd_proc.returncode != 0:
                        failure_reason = f"dd.exe exited with code {dd_proc.returncode}"
                    elif not interactive:
                        if quit_failed_path.is_file():
                            failure_reason = "failed to send .quit command to dreamseeker.exe"
                        elif quit_timeout_path.is_file():
                            failure_reason = "dreamseeker.exe did not disconnect after .quit"
                        elif ds_exited_before_quit is not None:
                            failure_reason = (
                                f"dreamseeker.exe exited before requested shutdown "
                                f"(code {ds_exited_before_quit})"
                            )
                        elif ds_proc is not None and not quit_requested_path.is_file():
                            diag_out = collect_daemon_output(suite_dir, suite, dd_stdout_path)
                            if "RESULT ERROR\nDONE\n" not in diag_out:
                                failure_reason = "dreamseeker.exe exited without requested shutdown"
                    if not failure_reason and ds_proc is not None and ds_proc.returncode is not None and ds_proc.returncode < 0:
                        failure_reason = (
                            f"dreamseeker.exe terminated by signal {-ds_proc.returncode}"
                        )
        return failure_reason, False
    finally:
        terminate_process(ds_proc)
        terminate_process(dd_proc)


def main(argv=None):
    args = parse_args(argv)
    if not re.fullmatch(r"[a-z0-9_]+", args.suite):
        print(f"Invalid client suite name: {args.suite}", file=sys.stderr)
        return 2

    repo_root = args.repo_root.resolve()
    bin_dir = args.bin_dir.resolve() if args.bin_dir is not None else None
    dme_rel = Path("client") / f"{args.suite}.dme"
    if not (repo_root / dme_rel).is_file():
        print(f"Unknown client suite: {args.suite} (missing {dme_rel})", file=sys.stderr)
        return 2

    interactive = is_interactive_mode(args)
    if args.alsa_null and args.suite not in ALSA_NULL_SUITES:
        print(
            f"--alsa-null is only supported for sound suites (got --suite {args.suite})",
            file=sys.stderr,
        )
        return 2
    if interactive and not args.list_only:
        try:
            validate_interactive_environment()
        except RuntimeError as exc:
            print(str(exc), file=sys.stderr)
            return 2

    run_timeout = effective_run_timeout(args)
    client_timeout = effective_client_timeout(args)
    use_capture_bridge = (not args.list_only) and (
        args.capture_bridge or args.suite in CAPTURE_BRIDGE_SUITES
    )
    use_input_bridge = (not args.list_only) and (
        args.input_bridge or args.suite in INPUT_BRIDGE_SUITES
    )
    use_alsa_null = (
        (not args.list_only)
        and (not interactive)
        and os.environ.get("NAPTIME_WINE_ALSA_NULL") != "0"
        and (args.suite in ALSA_NULL_SUITES)
    )

    artifacts_root = resolve_artifacts_dir(args.artifacts_dir, repo_root)
    scratch_base = resolve_scratch_base(repo_root)
    original_wineprefix = os.environ.get("WINEPREFIX")
    interactive_log_env = os.environ.get("NAPTIME_INTERACTIVE_LOG")
    interactive_run_env = os.environ.get("NAPTIME_INTERACTIVE_RUN")
    fixture_rev = resolve_fixture_rev(repo_root) if interactive else None

    def _on_signal(signum, _frame):
        raise _SignalAbort(signum)

    prev_int = signal.signal(signal.SIGINT, _on_signal)
    prev_term = signal.signal(signal.SIGTERM, _on_signal)

    try:
        with tempfile.TemporaryDirectory(
            prefix="naptime-client-",
            dir=str(scratch_base) if scratch_base is not None else None,
        ) as tmp:
            tmp_path = Path(tmp)
            workdir = tmp_path / "work"
            workdir.mkdir()
            suite_dir = workdir / "client"
            prefix = tmp_path / "wineprefix"
            wineboot_log_path = tmp_path / "wineboot.log"
            build_log_path = tmp_path / "build.log"
            dd_stdout_path = tmp_path / "dd.stdout.log"
            ds_log_path = tmp_path / "dreamseeker.log"
            xvfb_log_path = tmp_path / "xvfb.log"
            output_path = tmp_path / "output.log"
            x11_capture_png = tmp_path / "x11-teardown.png"
            x11_failure_png = tmp_path / "x11-failure.png"
            capture_artifact_dir = tmp_path / "capture-artifacts"
            capture_bridge_log_path = tmp_path / "capture_bridge.log"
            capture_stop_file = tmp_path / "capture_bridge.stop"
            input_artifact_dir = tmp_path / "input-artifacts"
            input_bridge_log_path = tmp_path / "input_bridge.log"
            input_stop_file = tmp_path / "input_bridge.stop"

            xvfb_proc = None
            xvfb_log_file = None
            capture_bridge_proc = None
            capture_bridge_log_file = None
            input_bridge_proc = None
            input_bridge_log_file = None
            outcomes_syncer = None
            wine_path = None
            wineserver_path = None
            display = None
            exit_code = 2
            failure_reason = ""
            output_text = ""

            try:
                wine_path = find_wine()
                wineserver_path = find_wineserver(wine_path)
                dm_exe = byond_exe(bin_dir, "dm.exe")
                dd_exe = byond_exe(bin_dir, "dd.exe")
                ds_exe = None if args.list_only else byond_exe(bin_dir, "dreamseeker.exe")

                copy_workspace(repo_root, workdir)
                own_xvfb = False
                if should_use_existing_display(interactive=interactive and not args.list_only):
                    display = os.environ["DISPLAY"]
                elif (not args.list_only) or shutil.which("Xvfb"):
                    # Even in --list mode (no Dream Seeker), 515.1637 dd.exe imports USER32
                    # and can exit 1 with nodrv_CreateWindow if Wine has no display driver.
                    xvfb_proc, display, xvfb_log_file = start_xvfb(xvfb_log_path)
                    own_xvfb = True

                xdg_config_home = prepare_alsa_null_xdg(tmp_path) if use_alsa_null else None
                use_d3dcompiler = (not args.list_only) and needs_d3dcompiler(
                    args.suite,
                    use_capture_bridge=use_capture_bridge,
                    use_input_bridge=use_input_bridge,
                    interactive=interactive,
                )
                extra_dlls = RENDERING_EXTRA_DLLS if use_d3dcompiler else ()

                prepare_wine_prefix(
                    prefix,
                    wine_path,
                    wineserver_path,
                    original_wineprefix,
                    need_client_dlls=not args.list_only,
                    display=display,
                    clear_xauthority=own_xvfb,
                    xdg_config_home=xdg_config_home,
                    wineboot_log_path=wineboot_log_path,
                    extra_dlls=extra_dlls,
                    bin_dir=bin_dir,
                )

                browser_runtime = (
                    detect_browser_runtime(prefix, wine_path)
                    if (args.suite in BROWSER_SUITES or interactive) and not args.list_only
                    else None
                )
                dll_overrides, mshtml_enabled = resolve_wine_dll_overrides(
                    args.suite,
                    browser_runtime,
                    use_capture_bridge=use_capture_bridge,
                    use_input_bridge=use_input_bridge,
                    interactive=interactive,
                    list_only=args.list_only,
                )
                webview2_dir = (
                    browser_runtime.get("webview2_dir") if browser_runtime else None
                )
                outcomes_syncer = (
                    ManualOutcomesSyncer(suite_dir / "manual_outcomes.jsonl", interactive_log_env)
                    if interactive and not args.list_only
                    else None
                )
                wine_env = base_wine_env(
                    prefix,
                    display=display,
                    dll_overrides=dll_overrides,
                    clear_xauthority=own_xvfb,
                    xdg_config_home=xdg_config_home,
                    webview2_dir=webview2_dir,
                )

                with open(build_log_path, "wb") as bf:
                    try:
                        comp = subprocess.run(
                            [wine_path, dm_exe, str(dme_rel)],
                            cwd=workdir,
                            env=wine_env,
                            stdout=bf,
                            stderr=subprocess.STDOUT,
                            timeout=args.compile_timeout,
                        )
                    except subprocess.TimeoutExpired:
                        failure_reason = f"dm.exe timed out after {args.compile_timeout}s"
                        print(failure_reason, file=sys.stderr)
                        return 2

                dmb_path = suite_dir / f"{args.suite}.dmb"
                if comp.returncode != 0 or not dmb_path.is_file() or dmb_path.stat().st_size == 0:
                    failure_reason = f"dm.exe failed (exit {comp.returncode})"
                    sys.stderr.write(build_log_path.read_text(encoding="utf-8", errors="replace"))
                    return 2

                if args.list_only:
                    wait_wineserver(wineserver_path, wine_env)
                    full_params = build_params_string(
                        args.params, client_timeout, args.build, list_only=True
                    )
                    with open(dd_stdout_path, "wb") as df:
                        try:
                            run = subprocess.run(
                                [
                                    wine_path,
                                    dd_exe,
                                    f"{args.suite}.dmb",
                                    "-close",
                                    "-invisible",
                                    "-quiet",
                                    "-safe",
                                    "-ip",
                                    "127.0.0.1",
                                    "-logself",
                                    "-params",
                                    full_params,
                                ],
                                cwd=suite_dir,
                                env=wine_env,
                                stdout=df,
                                stderr=subprocess.STDOUT,
                                timeout=run_timeout,
                            )
                        except subprocess.TimeoutExpired:
                            failure_reason = f"dd.exe --list timed out after {run_timeout}s"
                            print(failure_reason, file=sys.stderr)
                            return 2
                    if run.returncode != 0:
                        failure_reason = f"dd.exe --list exited {run.returncode}"
                else:
                    watched_bridges = []
                    if use_capture_bridge:
                        screenshots_dir = resolve_private_screenshots_dir(prefix)
                        capture_bridge_proc, capture_bridge_log_file = start_capture_bridge(
                            suite_dir=suite_dir,
                            screenshots_dir=screenshots_dir,
                            artifact_dir=capture_artifact_dir,
                            stop_file=capture_stop_file,
                            prefix=prefix,
                            display=display,
                            clear_xauthority=own_xvfb,
                            log_path=capture_bridge_log_path,
                        )
                        watched_bridges.append(("capture_bridge.py", capture_bridge_proc))
                    if use_input_bridge:
                        input_bridge_proc, input_bridge_log_file = start_input_bridge(
                            suite_dir=suite_dir,
                            artifact_dir=input_artifact_dir,
                            stop_file=input_stop_file,
                            display=display,
                            clear_xauthority=own_xvfb,
                            log_path=input_bridge_log_path,
                        )
                        watched_bridges.append(("input_bridge.py", input_bridge_proc))

                    max_attempts = 3
                    for attempt in range(max_attempts):
                        requested_port = allocate_ephemeral_port()
                        extra_params = {}
                        title_hint = None
                        if use_capture_bridge:
                            title_hint = f"naptime-render-{os.getpid()}-{requested_port}"
                            extra_params["window_title"] = title_hint
                        if use_input_bridge:
                            input_title = f"naptime-input-{os.getpid()}-{requested_port}"
                            extra_params["win_title"] = input_title
                            title_hint = title_hint or input_title
                        if use_alsa_null:
                            extra_params["alsa_null"] = "1"
                        if browser_runtime is not None:
                            extra_params["browser_gecko"] = browser_runtime["gecko_state"]
                            extra_params["browser_mshtml"] = (
                                "enabled" if mshtml_enabled else "disabled"
                            )
                            extra_params["browser_webview2"] = browser_runtime["webview2_state"]
                            if browser_runtime.get("webview2_state") == "disabled":
                                extra_params["browser_webview2_disabled"] = "1"
                        if interactive:
                            title_hint = title_hint or "Naptime Interactive"
                            extra_params["interactive"] = "1"
                            if interactive_run_env:
                                extra_params["manual_run"] = interactive_run_env
                            if fixture_rev:
                                extra_params["fixture_rev"] = fixture_rev

                        full_params = build_params_string(
                            args.params,
                            client_timeout,
                            args.build,
                            list_only=False,
                            extra_params=extra_params,
                        )
                        failure_reason, collision = run_dd_and_client(
                            args.suite,
                            suite_dir,
                            wine_path,
                            dd_exe,
                            ds_exe,
                            wine_env,
                            wine_env,
                            display,
                            full_params,
                            dd_stdout_path,
                            ds_log_path,
                            x11_capture_png,
                            x11_failure_png,
                            args.startup_timeout,
                            run_timeout,
                            requested_port,
                            clear_xauthority=own_xvfb,
                            watched_bridges=watched_bridges,
                            interactive=interactive,
                            title_hint=title_hint,
                            outcomes_syncer=outcomes_syncer,
                        )
                        if not collision or attempt + 1 == max_attempts:
                            break
                        for stale in (
                            suite_dir / "client-ready.txt",
                            suite_dir / "client-failure-skin.txt",
                            suite_dir / "client-failure-capture-ack.txt",
                            suite_dir / "client-quit-requested.txt",
                            suite_dir / "client-quit-failed.txt",
                            suite_dir / "client-quit-timeout.txt",
                            suite_dir / f"{args.suite}.log",
                            suite_dir / "naptime.log",
                        ):
                            if stale.exists():
                                stale.unlink()

                for b_err in (
                    stop_input_bridge_process(
                        input_bridge_proc,
                        suite_dir,
                        input_stop_file,
                        input_bridge_log_file,
                    ),
                    stop_bridge_process(
                        capture_bridge_proc,
                        capture_stop_file,
                        capture_bridge_log_file,
                        label="capture_bridge.py",
                    ),
                ):
                    if b_err and not failure_reason:
                        failure_reason = b_err
                input_bridge_proc = None
                input_bridge_log_file = None
                capture_bridge_proc = None
                capture_bridge_log_file = None

                if outcomes_syncer is not None:
                    outcomes_syncer.flush(final=True)

                output_text = collect_daemon_output(suite_dir, args.suite, dd_stdout_path)
                output_path.write_text(output_text, encoding="utf-8")

                if failure_reason:
                    exit_code = 2
                    if output_text.strip():
                        sys.stderr.write(output_text)
                    print(failure_reason, file=sys.stderr)
                else:
                    exit_code, trimmed_output, eval_err = evaluate_output(
                        output_text,
                        args.build,
                        list_only=args.list_only,
                        interactive=interactive,
                        verbose=parse_param_flag(args.params, "verbose"),
                        trace=parse_param_flag(args.params, "trace"),
                    )
                    if not eval_err and interactive and not args.list_only:
                        outcomes_file = (
                            Path(interactive_log_env)
                            if interactive_log_env
                            else (suite_dir / "manual_outcomes.jsonl")
                        )
                        selected_cases = select_interactive_cases(
                            repo_root,
                            filter_prefix=extract_filter_param(args.params) or "",
                            exact=parse_param_flag(args.params, "exact"),
                        )
                        rec_code, rec_err = reconcile_interactive_outcomes(
                            outcomes_file,
                            trimmed_output or output_text,
                            expected_run=interactive_run_env,
                            expected_build=args.build or None,
                            expected_environment="MS Windows",
                            expected_fixture_rev=fixture_rev,
                            expected_cases=selected_cases,
                        )
                        if rec_err:
                            exit_code = 2
                            eval_err = rec_err
                        else:
                            exit_code = rec_code
                    if eval_err:
                        failure_reason = eval_err
                        if output_text.strip():
                            sys.stderr.write(output_text)
                        print(f"Invalid client run: {eval_err}", file=sys.stderr)
                    elif trimmed_output is not None:
                        sys.stdout.write(trimmed_output)
                        sys.stdout.flush()
                return exit_code
            except _SignalAbort as exc:
                failure_reason = str(exc)
                output_text = collect_daemon_output(suite_dir, args.suite, dd_stdout_path)
                if output_text:
                    output_path.write_text(output_text, encoding="utf-8")
                print(f"Client harness aborted: {exc}", file=sys.stderr)
                return 2
            except Exception as exc:
                failure_reason = str(exc)
                print(f"Client harness error: {exc}", file=sys.stderr)
                return 2
            finally:
                if outcomes_syncer is not None:
                    outcomes_syncer.flush(final=True)
                stop_input_bridge_process(
                    input_bridge_proc, suite_dir, input_stop_file, input_bridge_log_file
                )
                stop_bridge_process(
                    capture_bridge_proc, capture_stop_file, capture_bridge_log_file, label="capture_bridge.py"
                )
                if wineserver_path and prefix.is_dir():
                    kill_wineserver(wineserver_path, prefix)
                terminate_process(xvfb_proc)
                if xvfb_log_file is not None:
                    xvfb_log_file.close()

                should_save = (
                    args.save_artifacts == "always"
                    or (args.save_artifacts == "on-failure" and exit_code != 0)
                )
                if should_save:
                    try:
                        extra = {
                            "wineboot.log": wineboot_log_path,
                            "build.log": build_log_path,
                            "dd.stdout.log": dd_stdout_path,
                            "dd.self.log": suite_dir / f"{args.suite}.log",
                            "naptime.log": suite_dir / "naptime.log",
                            "output.log": output_path,
                            "dreamseeker.log": ds_log_path,
                            "xvfb.log": xvfb_log_path,
                            "capture_bridge.log": capture_bridge_log_path,
                            "input_bridge.log": input_bridge_log_path,
                            "manual_outcomes.jsonl": suite_dir / "manual_outcomes.jsonl",
                            "skin-state.txt": suite_dir / "client-failure-skin.txt",
                            "x11-failure.png": x11_failure_png,
                            "x11-teardown.png": x11_capture_png,
                        }
                        bridge_dirs = {}
                        if use_capture_bridge:
                            bridge_dirs["capture"] = capture_artifact_dir
                        if use_input_bridge:
                            bridge_dirs["input"] = input_artifact_dir
                        saved = save_failure_artifacts(
                            artifacts_root,
                            args.suite,
                            args.build,
                            exit_code,
                            failure_reason,
                            args.params,
                            output_text,
                            workdir,
                            prefix,
                            extra,
                            bridge_artifact_dirs=bridge_dirs,
                        )
                        print(f"Saved client artifacts to {saved}", file=sys.stderr)
                    except OSError as exc:
                        print(f"Failed to save client artifacts: {exc}", file=sys.stderr)
    finally:
        signal.signal(signal.SIGINT, prev_int)
        signal.signal(signal.SIGTERM, prev_term)


if __name__ == "__main__":
    raise SystemExit(main())
