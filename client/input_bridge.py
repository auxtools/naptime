#!/usr/bin/env python3
"""Synchronized Xvfb/xdotool input bridge for naptime Wine client suites.

Coordinates with DM via atomic request/ack files in the world scratch directory:
  - Request file:  input-req-<seq>.txt  (key=value lines, terminated by END=1)
  - Response file: input-ack-<seq>.txt  (written atomically via .tmp + replace)

Safety and verification invariants:
  - Resolves exactly one visible Dream Seeker window by exact title.
  - Verifies actual native X11 focus (`getwindowfocus == wid`) before dispatching
    any window-focused event (unless `nofocus=1` for menu/input sub-focus).
  - Verifies actual X11 pointer location (`getmouselocation == (rx, ry)`) after
    every coordinate move before clicking, pressing, or releasing.
  - Preserves failed button/key releases in `held_buttons`/`held_keys` and
    reports `status=error` on incomplete release rather than discarding them.
  - Echoes `seq`, `gen`, and `action` on every acknowledgement.

Uses Python standard library only (no Pillow dependency).
"""

from __future__ import annotations

import argparse
import math
import os
import re
import shutil
import signal
import struct
import subprocess
import sys
import time
import urllib.parse
import zlib
from pathlib import Path


PNG_SIG = b"\x89PNG\r\n\x1a\n"
SAFE_NAME_RE = re.compile(r"^[A-Za-z0-9._-]+$")
SAFE_KEY_RE = re.compile(r"^[A-Za-z0-9_+-]+$")
REQ_FILENAME_RE = re.compile(r"^input-req-([1-9][0-9]*)\.txt$")


def encode_png_rgb(width: int, height: int, rgb: bytes) -> bytes:
    """Encode raw top-down 24-bit RGB bytes as a lossless PNG."""
    stride = width * 3
    if len(rgb) != stride * height:
        raise ValueError(f"RGB length mismatch: got {len(rgb)}, expected {stride * height}")
    raw = bytearray()
    for y in range(height):
        raw.append(0)
        start = y * stride
        raw.extend(rgb[start : start + stride])

    def chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    idat = zlib.compress(bytes(raw), level=6)
    return PNG_SIG + chunk(b"IHDR", ihdr) + chunk(b"IDAT", idat) + chunk(b"IEND", b"")


def parse_ppm_p6(data: bytes) -> tuple[int, int, bytes]:
    """Parse a binary P6 PPM (maxval 255 or 65535) into (width, height, 8-bit raw_rgb)."""
    if not data.startswith(b"P6"):
        raise ValueError("Expected binary P6 PPM output from import")
    pos = 2
    tokens: list[bytes] = []
    n = len(data)
    while len(tokens) < 3 and pos < n:
        while pos < n and data[pos] in b" \t\r\n":
            pos += 1
        if pos < n and data[pos] == ord("#"):
            while pos < n and data[pos] != ord("\n"):
                pos += 1
            continue
        start = pos
        while pos < n and data[pos] not in b" \t\r\n#":
            pos += 1
        if pos > start:
            tokens.append(data[start:pos])
    if len(tokens) < 3:
        raise ValueError("Truncated P6 PPM header")
    width = int(tokens[0])
    height = int(tokens[1])
    maxval = int(tokens[2])
    if maxval not in (255, 65535) or width <= 0 or height <= 0:
        raise ValueError(f"Unsupported PPM header: {width}x{height} maxval={maxval}")
    if pos >= n or data[pos] not in b" \t\r\n":
        raise ValueError("Missing whitespace separator after PPM header")
    pos += 1
    if maxval == 255:
        expected = width * height * 3
        rgb = data[pos : pos + expected]
        if len(rgb) != expected:
            raise ValueError(f"Truncated PPM pixel payload: got {len(rgb)}, expected {expected}")
        return width, height, rgb
    expected = width * height * 6
    raw16 = data[pos : pos + expected]
    if len(raw16) != expected:
        raise ValueError(f"Truncated 16-bit PPM pixel payload: got {len(raw16)}, expected {expected}")
    return width, height, raw16[0::2]


def crop_rgb(rgb: bytes, src_w: int, src_h: int, x: int, y: int, w: int, h: int) -> bytes:
    if x < 0 or y < 0 or w <= 0 or h <= 0 or x + w > src_w or y + h > src_h:
        raise ValueError(f"Crop ({x},{y},{w}x{h}) out of bounds for {src_w}x{src_h}")
    out = bytearray(w * h * 3)
    src_stride = src_w * 3
    dst_stride = w * 3
    for row in range(h):
        s_off = (y + row) * src_stride + x * 3
        d_off = row * dst_stride
        out[d_off : d_off + dst_stride] = rgb[s_off : s_off + dst_stride]
    return bytes(out)


def parse_kv_with_exact_end(raw_text: str) -> dict[str, str] | None:
    """Parse key=value bridge record requiring exact final END=1 line (no END=10 or trailing fields)."""
    lines = [line.strip() for line in raw_text.replace("\r\n", "\n").splitlines() if line.strip()]
    if not lines or lines[-1] != "END=1":
        return None
    out: dict[str, str] = {}
    for line in lines[:-1]:
        if "=" not in line:
            return None
        k, v = line.split("=", 1)
        k = k.strip()
        if not k or k == "END":
            return None
        out[k] = v.strip()
    return out


def read_kv_file(path: Path) -> dict[str, str]:
    parsed = parse_kv_with_exact_end(path.read_text(encoding="utf-8", errors="replace"))
    return parsed if parsed is not None else {}


def write_ack(world_dir: Path, seq: str, fields: dict[str, object]) -> None:
    lines = [f"{k}={v}" for k, v in fields.items() if v is not None]
    lines.append("END=1")
    payload = "\n".join(lines) + "\n"
    tmp_path = world_dir / f"input-ack-{seq}.txt.tmp"
    final_path = world_dir / f"input-ack-{seq}.txt"
    tmp_path.write_text(payload, encoding="utf-8")
    os.replace(tmp_path, final_path)


def _is_positive_ascii_int(value: str) -> bool:
    return bool(value) and value.isascii() and value.isdigit() and int(value) > 0


def _parse_bounded_float(
    raw: str, name: str, lo: float, hi: float, *, allow_zero: bool = True
) -> float:
    try:
        val = float(raw)
    except (TypeError, ValueError) as exc:
        raise ValueError(f"invalid_{name}:{raw!r}") from exc
    if not math.isfinite(val) or val > hi or (val < lo if allow_zero else val <= lo):
        raise ValueError(f"invalid_{name}:{val}")
    return val


def safe_scratch_path(world_dir: Path, name: str) -> Path | None:
    if not name or not SAFE_NAME_RE.match(name) or ".." in name:
        return None
    candidate = (world_dir / name).resolve()
    try:
        candidate.relative_to(world_dir.resolve())
    except ValueError:
        return None
    return candidate


class InputBridge:
    def __init__(self, world_dir: Path, artifact_dir: Path, display: str | None = None) -> None:
        self.world_dir = world_dir
        self.artifact_dir = artifact_dir
        self.env = dict(os.environ)
        if display:
            self.env["DISPLAY"] = display
        self.xdotool_bin = shutil.which("xdotool")
        self.import_bin = shutil.which("import")
        self.held_buttons: set[int] = set()
        self.held_keys: set[str] = set()
        self.last_seq: int = 0
        self.screen_w = 1024
        self.screen_h = 768
        self._query_display_size()

    def _run_xdo(self, *args: str, timeout: float = 8.0, check: bool = True) -> subprocess.CompletedProcess:
        if not self.xdotool_bin:
            raise RuntimeError("xdotool not found on PATH")
        return subprocess.run(
            [self.xdotool_bin, *args],
            env=self.env,
            capture_output=True,
            text=True,
            timeout=timeout,
            check=check,
        )

    def _query_display_size(self) -> None:
        if not self.xdotool_bin:
            return
        try:
            res = self._run_xdo("getdisplaygeometry", timeout=5.0, check=False)
            parts = res.stdout.strip().split()
            if res.returncode == 0 and len(parts) == 2 and parts[0].isdigit() and parts[1].isdigit():
                self.screen_w = int(parts[0])
                self.screen_h = int(parts[1])
        except Exception:
            pass

    def get_pointer(self, timeout: float = 5.0) -> tuple[int | None, int | None]:
        try:
            res = self._run_xdo("getmouselocation", "--shell", timeout=timeout, check=False)
            if res.returncode != 0:
                return None, None
            kv = {}
            for line in res.stdout.splitlines():
                if "=" in line:
                    k, v = line.split("=", 1)
                    if v.strip().lstrip("-").isdigit():
                        kv[k.strip()] = int(v.strip())
            return kv.get("X"), kv.get("Y")
        except Exception:
            return None, None

    def get_focus(self, timeout: float = 5.0) -> str:
        try:
            res = self._run_xdo("getwindowfocus", timeout=timeout, check=False)
            out = res.stdout.strip()
            return out if res.returncode == 0 and _is_positive_ascii_int(out) else ""
        except Exception:
            return ""

    def get_window_pid(self, wid: str, timeout: float = 5.0) -> str:
        if not _is_positive_ascii_int(wid):
            return ""
        try:
            res = self._run_xdo("getwindowpid", wid, timeout=timeout, check=False)
            out = res.stdout.strip()
            return out if res.returncode == 0 and _is_positive_ascii_int(out) else ""
        except Exception:
            return ""

    def verify_nofocus_target(self, wid: str) -> str:
        """Verify X11 focus belongs to wid or a same-PID popup/dialog without stealing focus."""
        focus_wid = self.get_focus()
        if focus_wid == wid:
            return focus_wid
        target_pid = self.get_window_pid(wid)
        focus_pid = self.get_window_pid(focus_wid)
        if focus_wid and target_pid and focus_pid and focus_pid == target_pid:
            return focus_wid
        raise RuntimeError(
            f"nofocus_foreign_window:expected_wid={wid}(pid={target_pid}),"
            f"got_focus={focus_wid}(pid={focus_pid})"
        )

    def resolve_owned_prompt(
        self, owner_wid: str, pattern: str, expected_wid: str = ""
    ) -> tuple[str, str, str]:
        """Resolve a unique visible dialog matching pattern owned by owner_wid's PID."""
        pat = pattern.strip()
        if not pat:
            raise ValueError("missing_prompt_pattern")
        owner_pid = self.get_window_pid(owner_wid)
        if not owner_pid:
            raise RuntimeError(f"prompt_owner_pid_missing:wid={owner_wid}")
        wins = self.list_visible_windows(pat)
        owned: list[tuple[str, str]] = []
        foreign: list[str] = []
        for w, nm in wins:
            if w == owner_wid:
                raise RuntimeError(f"prompt_matches_main_window:wid={owner_wid},pattern={pat}")
            mpid = self.get_window_pid(w)
            if mpid == owner_pid:
                owned.append((w, nm))
            else:
                foreign.append(f"{w}(pid={mpid or 'none'})")
        if foreign:
            raise RuntimeError(
                f"prompt_foreign_window:wids={','.join(foreign)},owner_pid={owner_pid}"
            )
        if not owned:
            raise RuntimeError(f"prompt_not_found:pattern={pat}")
        if len(owned) > 1:
            raise RuntimeError(
                f"prompt_ambiguous:pattern={pat},count={len(owned)},"
                f"wids={','.join(w for w, _ in owned)}"
            )
        dlg_wid, dlg_title = owned[0]
        if expected_wid and dlg_wid != expected_wid:
            raise RuntimeError(f"prompt_wid_mismatch:expected={expected_wid},got={dlg_wid}")
        return owner_pid, dlg_wid, dlg_title

    def verify_prompt_focus(
        self, owner_wid: str, dlg_wid: str, owner_pid: str, expected_focus: str = ""
    ) -> str:
        """Verify X11 focus belongs to the bound dialog (or unmanaged owner window in bare Xvfb)."""
        focus_wid = self.get_focus()
        if not focus_wid:
            raise RuntimeError(f"prompt_focus_missing:expected={dlg_wid}|{owner_wid}")
        if expected_focus and focus_wid != expected_focus:
            raise RuntimeError(f"prompt_focus_changed:before={expected_focus},after={focus_wid}")
        if focus_wid not in (dlg_wid, owner_wid):
            focus_pid = self.get_window_pid(focus_wid)
            raise RuntimeError(
                f"prompt_focus_mismatch:expected={dlg_wid}|{owner_wid}(pid={owner_pid}),"
                f"got={focus_wid}(pid={focus_pid or 'none'})"
            )
        focus_pid = self.get_window_pid(focus_wid)
        if focus_pid != owner_pid:
            raise RuntimeError(
                f"prompt_focus_pid_mismatch:wid={focus_wid},pid={focus_pid or 'none'},owner_pid={owner_pid}"
            )
        dlg_pid = self.get_window_pid(dlg_wid)
        if dlg_pid != owner_pid:
            raise RuntimeError(
                f"prompt_dialog_pid_mismatch:wid={dlg_wid},pid={dlg_pid or 'none'},owner_pid={owner_pid}"
            )
        return focus_wid

    def list_pid_windows_strict(self, pid: str, timeout: float = 4.0) -> list[str]:
        if not _is_positive_ascii_int(pid):
            raise RuntimeError(f"invalid_pid:{pid!r}")
        res = self._run_xdo("search", "--onlyvisible", "--pid", pid, timeout=timeout, check=False)
        stderr = (res.stderr or "").strip()
        stdout = (res.stdout or "").strip()
        if res.returncode == 1 and not stdout and not stderr:
            return []
        if res.returncode != 0 or stderr:
            raise RuntimeError(
                f"pid_windows_query_failed:pid={pid},rc={res.returncode},stderr={stderr or 'none'}"
            )
        out: list[str] = []
        for raw_line in res.stdout.splitlines():
            ln = raw_line.strip()
            if not ln:
                continue
            if not _is_positive_ascii_int(ln):
                raise RuntimeError(f"invalid_pid_window_id:{ln!r}")
            out.append(ln)
        return out

    def list_pid_windows(self, pid: str, timeout: float = 4.0) -> list[str]:
        try:
            return self.list_pid_windows_strict(pid, timeout=timeout)
        except Exception:
            return []

    def sample_root_patch(self, rx: int, ry: int, w: int = 9, h: int = 9, timeout: float = 5.0) -> bytes:
        if not self.import_bin:
            return b""
        cx = max(0, min(self.screen_w - w, rx))
        cy = max(0, min(self.screen_h - h, ry))
        try:
            res = subprocess.run(
                [self.import_bin, "-window", "root", "-crop", f"{w}x{h}+{cx}+{cy}", "-depth", "8", "ppm:-"],
                env=self.env,
                capture_output=True,
                timeout=timeout,
                check=False,
            )
        except subprocess.TimeoutExpired:
            return b""
        if res.returncode != 0:
            return b""
        try:
            pw, ph, rgb = parse_ppm_p6(res.stdout)
            if pw == w and ph == h and len(rgb) == w * h * 3:
                return rgb
        except Exception:
            return b""
        return b""

    def list_visible_windows(self, pattern: str = ".") -> list[tuple[str, str]]:
        res = self._run_xdo("search", "--onlyvisible", "--name", pattern, timeout=5.0, check=False)
        stderr = (res.stderr or "").strip()
        stdout = (res.stdout or "").strip()
        if res.returncode == 1 and not stdout and not stderr:
            return []
        if res.returncode != 0 or stderr:
            raise RuntimeError(
                f"list_windows_search_failed:rc={res.returncode},stderr={stderr or 'none'}"
            )
        out: list[tuple[str, str]] = []
        for line in res.stdout.splitlines():
            wid = line.strip()
            if not _is_positive_ascii_int(wid):
                continue
            nm_res = self._run_xdo("getwindowname", wid, timeout=5.0, check=False)
            nm_err = (nm_res.stderr or "").strip()
            if nm_res.returncode != 0 or nm_err:
                raise RuntimeError(
                    f"list_windows_name_failed:wid={wid},rc={nm_res.returncode},stderr={nm_err or 'none'}"
                )
            out.append((wid, nm_res.stdout.strip()))
        return out

    def resolve_window(self, title: str, timeout: float = 8.0) -> tuple[str, dict[str, int]]:
        if not title:
            raise ValueError("missing_window_title")
        escaped = re.escape(title)
        deadline = time.monotonic() + timeout
        last_matches: list[tuple[str, str]] = []
        while time.monotonic() < deadline:
            res = self._run_xdo("search", "--onlyvisible", "--name", f"^{escaped}$", timeout=5.0, check=False)
            exact: list[tuple[str, str]] = []
            for line in res.stdout.splitlines():
                wid = line.strip()
                if not _is_positive_ascii_int(wid):
                    continue
                nm = self._run_xdo("getwindowname", wid, timeout=5.0, check=False).stdout.strip()
                if nm == title:
                    exact.append((wid, nm))
            last_matches = exact
            if len(exact) == 1:
                wid = exact[0][0]
                geom_out = self._run_xdo("getwindowgeometry", "--shell", wid, timeout=5.0).stdout
                geom: dict[str, int] = {}
                for gl in geom_out.splitlines():
                    if "=" in gl:
                        k, v = gl.split("=", 1)
                        if v.strip().lstrip("-").isdigit():
                            geom[k.strip()] = int(v.strip())
                if all(k in geom for k in ("X", "Y", "WIDTH", "HEIGHT")) and geom["WIDTH"] > 0 and geom["HEIGHT"] > 0:
                    return wid, geom
            elif len(exact) > 1:
                raise RuntimeError(f"ambiguous_window_match:{len(exact)}")
            time.sleep(0.03)
        raise RuntimeError(f"window_not_found:{title}:matches={len(last_matches)}")

    def compute_insets(self, geom: dict[str, int], req: dict[str, str]) -> tuple[int, int]:
        inner_w_s = req.get("inner_w", "")
        inner_h_s = req.get("inner_h", "")
        if inner_w_s.isdigit() and inner_h_s.isdigit():
            inner_w = int(inner_w_s)
            inner_h = int(inner_h_s)
            if inner_w <= 0 or inner_h <= 0:
                raise ValueError(f"invalid_inner_size:{inner_w}x{inner_h}")
            if inner_w > geom["WIDTH"] or inner_h > geom["HEIGHT"]:
                raise ValueError(
                    f"inner_size_{inner_w}x{inner_h}_exceeds_x11_{geom['WIDTH']}x{geom['HEIGHT']}"
                )
            bx = (geom["WIDTH"] - inner_w) // 2
            bt = (geom["HEIGHT"] - inner_h) - bx
            if bx < 0 or bt < 0:
                raise ValueError(f"negative_insets:{bx},{bt}")
            return bx, bt
        return 0, 0

    def resolve_coords(self, req: dict[str, str], geom: dict[str, int]) -> tuple[int, int]:
        coord = req.get("coord", "dm")
        bx, bt = self.compute_insets(geom, req)
        if coord == "root":
            rx = int(req["x"])
            ry = int(req["y"])
        elif coord == "client":
            cx = int(req["x"])
            cy = int(req["y"])
            rx = geom["X"] + bx + cx
            ry = geom["Y"] + bt + cy
        elif coord == "map":
            map_x = int(req.get("map_x", "0"))
            map_y = int(req.get("map_y", "0"))
            mx = int(req["x"])
            my = int(req["y"])
            rx = geom["X"] + bx + map_x + mx
            ry = geom["Y"] + bt + map_y + my
        elif coord == "dm":
            map_x = int(req.get("map_x", "0"))
            map_y = int(req.get("map_y", "0"))
            map_w = int(req["map_w"])
            map_h = int(req["map_h"])
            dm_x = int(req["x"])
            dm_y = int(req["y"])
            if not (1 <= dm_x <= map_w and 1 <= dm_y <= map_h):
                raise ValueError(f"dm_coord_out_of_map:{dm_x},{dm_y}_in_{map_w}x{map_h}")
            mx = dm_x - 1
            my = map_h - dm_y
            rx = geom["X"] + bx + map_x + mx
            ry = geom["Y"] + bt + map_y + my
        elif coord == "outside":
            side = req.get("side", "right")
            margin = int(req.get("margin", "40"))
            if side == "right":
                rx = geom["X"] + geom["WIDTH"] + margin
                ry = geom["Y"] + geom["HEIGHT"] // 2
            elif side == "left":
                rx = geom["X"] - margin
                ry = geom["Y"] + geom["HEIGHT"] // 2
            elif side == "top":
                rx = geom["X"] + geom["WIDTH"] // 2
                ry = geom["Y"] - margin
            elif side == "bottom":
                rx = geom["X"] + geom["WIDTH"] // 2
                ry = geom["Y"] + geom["HEIGHT"] + margin
            else:
                raise ValueError(f"invalid_outside_side:{side}")
            if not (0 <= rx < self.screen_w and 0 <= ry < self.screen_h):
                raise ValueError(f"outside_point_offscreen:{rx},{ry}_screen={self.screen_w}x{self.screen_h}")
            if (geom["X"] <= rx < geom["X"] + geom["WIDTH"]) and (geom["Y"] <= ry < geom["Y"] + geom["HEIGHT"]):
                raise ValueError(f"outside_point_still_inside_window:{rx},{ry}")
        else:
            raise ValueError(f"unknown_coord_mode:{coord}")

        if not (0 <= rx < self.screen_w and 0 <= ry < self.screen_h):
            raise ValueError(f"root_coord_offscreen:{rx},{ry}_screen={self.screen_w}x{self.screen_h}")
        return rx, ry

    def ensure_focused(self, wid: str, timeout: float = 0.5) -> str:
        start = time.monotonic()
        deadline = start + timeout
        halfway = start + (timeout / 2.0)

        rem = deadline - time.monotonic()
        if rem <= 0:
            raise RuntimeError(f"focus_timeout:expected={wid},got=,rc=-1")
        focus_wid = self.get_focus(timeout=min(5.0, rem))
        if time.monotonic() > deadline:
            raise RuntimeError(f"focus_timeout:expected={wid},got={focus_wid},rc=-1")
        if focus_wid == wid:
            return focus_wid

        retried = False
        rem = deadline - time.monotonic()
        if rem <= 0:
            raise RuntimeError(f"focus_timeout:expected={wid},got={focus_wid},rc=-1")
        res = self._run_xdo("windowfocus", wid, timeout=min(6.0, rem), check=False)
        polled_after_cmd = False
        while True:
            rem = deadline - time.monotonic()
            if rem <= 0:
                if polled_after_cmd and focus_wid != wid:
                    break
                raise RuntimeError(f"focus_timeout:expected={wid},got={focus_wid},rc={res.returncode}")
            focus_wid = self.get_focus(timeout=min(5.0, rem))
            now = time.monotonic()
            if now > deadline:
                raise RuntimeError(f"focus_timeout:expected={wid},got={focus_wid},rc={res.returncode}")
            polled_after_cmd = True
            if res.returncode == 0 and focus_wid == wid:
                return focus_wid
            if now >= deadline:
                break
            if not retried and now >= halfway:
                retried = True
                rem = deadline - time.monotonic()
                if rem <= 0:
                    break
                polled_after_cmd = False
                res = self._run_xdo("windowfocus", wid, timeout=min(6.0, rem), check=False)
                continue
            sleep_s = min(0.01, deadline - now)
            if sleep_s <= 0:
                break
            time.sleep(sleep_s)
        raise RuntimeError(f"focus_mismatch:expected={wid},got={focus_wid},rc={res.returncode}")

    def _move_pointer(self, rx: int, ry: int, timeout: float = 0.5) -> tuple[int, int]:
        start = time.monotonic()
        deadline = start + timeout
        halfway = start + (timeout / 2.0)

        rem = deadline - time.monotonic()
        if rem <= 0:
            raise RuntimeError(f"pointer_timeout:expected={rx},{ry},got=None,None,rc=-1")
        px, py = self.get_pointer(timeout=min(5.0, rem))
        if time.monotonic() > deadline:
            raise RuntimeError(f"pointer_timeout:expected={rx},{ry},got={px},{py},rc=-1")
        if px == rx and py == ry:
            return px, py

        retried = False
        rem = deadline - time.monotonic()
        if rem <= 0:
            raise RuntimeError(f"pointer_timeout:expected={rx},{ry},got={px},{py},rc=-1")
        res = self._run_xdo("mousemove", str(rx), str(ry), timeout=min(6.0, rem), check=False)
        polled_after_cmd = False
        while True:
            rem = deadline - time.monotonic()
            if rem <= 0:
                if polled_after_cmd and (px != rx or py != ry):
                    break
                raise RuntimeError(f"pointer_timeout:expected={rx},{ry},got={px},{py},rc={res.returncode}")
            px, py = self.get_pointer(timeout=min(5.0, rem))
            now = time.monotonic()
            if now > deadline:
                raise RuntimeError(f"pointer_timeout:expected={rx},{ry},got={px},{py},rc={res.returncode}")
            polled_after_cmd = True
            if res.returncode == 0 and px == rx and py == ry:
                return px, py
            if now >= deadline:
                break
            if not retried and now >= halfway:
                retried = True
                rem = deadline - time.monotonic()
                if rem <= 0:
                    break
                polled_after_cmd = False
                res = self._run_xdo("mousemove", str(rx), str(ry), timeout=min(6.0, rem), check=False)
                continue
            sleep_s = min(0.01, deadline - now)
            if sleep_s <= 0:
                break
            time.sleep(sleep_s)
        raise RuntimeError(f"pointer_mismatch:expected={rx},{ry},got={px},{py},rc={res.returncode}")

    def move_and_verify(self, rx: int, ry: int) -> tuple[int, int]:
        return self._move_pointer(rx, ry)

    def release_all(self) -> tuple[bool, list[str]]:
        failed: list[str] = []
        for btn in sorted(list(self.held_buttons), reverse=True):
            try:
                res = self._run_xdo("mouseup", str(btn), timeout=4.0, check=False)
                if res.returncode == 0:
                    self.held_buttons.discard(btn)
                else:
                    failed.append(f"btn:{btn}:rc={res.returncode}")
            except Exception as exc:
                failed.append(f"btn:{btn}:{exc}")
        for key in sorted(list(self.held_keys), reverse=True):
            try:
                res = self._run_xdo("keyup", key, timeout=4.0, check=False)
                if res.returncode == 0:
                    self.held_keys.discard(key)
                else:
                    failed.append(f"key:{key}:rc={res.returncode}")
            except Exception as exc:
                failed.append(f"key:{key}:{exc}")
        return len(failed) == 0, failed

    def _validate_key(self, key: str) -> str:
        if not key or not SAFE_KEY_RE.match(key):
            raise ValueError(f"invalid_key:{key!r}")
        return key

    def _validate_button(self, raw: str) -> int:
        if not raw.isdigit():
            raise ValueError(f"invalid_button:{raw!r}")
        btn = int(raw)
        if not (1 <= btn <= 9):
            raise ValueError(f"out_of_range_button:{btn}")
        return btn

    def _parse_mods(self, raw: str) -> list[str]:
        if not raw:
            return []
        mods: list[str] = []
        for item in re.split(r"[,+]", raw):
            k = item.strip()
            if k:
                mods.append(self._validate_key(k))
        return mods

    def handle_request(self, req: dict[str, str]) -> dict[str, object]:
        seq = req.get("seq", "")
        gen = req.get("gen", "")
        action = req.get("action", "")
        title = urllib.parse.unquote(req.get("title", ""))
        base: dict[str, object] = {"seq": seq, "gen": gen, "action": action}

        try:
            if action == "ping":
                if not self.xdotool_bin:
                    return {**base, "status": "error", "detail": "missing_xdotool"}
                return {
                    **base,
                    "status": "ok",
                    "detail": "ready",
                    "screen_w": self.screen_w,
                    "screen_h": self.screen_h,
                    "has_import": 1 if self.import_bin else 0,
                }

            if action == "release_all":
                ok, failed = self.release_all()
                px, py = self.get_pointer()
                if not ok:
                    return {
                        **base,
                        "status": "error",
                        "detail": "release_failed:" + ",".join(failed),
                        "held_buttons": ",".join(str(b) for b in sorted(self.held_buttons)),
                        "held_keys": ",".join(sorted(self.held_keys)),
                        "focus_wid": self.get_focus(),
                        "ptr_x": px,
                        "ptr_y": py,
                    }
                return {
                    **base,
                    "status": "ok",
                    "detail": "released",
                    "focus_wid": self.get_focus(),
                    "ptr_x": px,
                    "ptr_y": py,
                }

            if action == "save_diag":
                out_name = req.get("out", "")
                if not out_name or not SAFE_NAME_RE.match(out_name) or ".." in out_name:
                    raise ValueError(f"invalid_diag_path:{out_name!r}")
                self.artifact_dir.mkdir(parents=True, exist_ok=True)
                diag_path = self.artifact_dir / out_name
                content = urllib.parse.unquote_plus(req.get("body", ""))
                diag_path.write_text(content, encoding="utf-8")
                return {**base, "status": "ok", "out": out_name}

            if action == "list_windows":
                if req.get("owned") == "1":
                    pat = urllib.parse.unquote_plus(req.get("pattern", "")).strip()
                    if not pat:
                        raise ValueError("missing_prompt_pattern")
                    owner_wid, _ = self.resolve_window(title)
                    owner_pid = self.get_window_pid(owner_wid)
                    if not owner_pid:
                        raise RuntimeError(f"prompt_owner_pid_missing:wid={owner_wid}")
                    wins = self.list_visible_windows(pat)
                    owned_wins: list[tuple[str, str]] = []
                    foreign_wids: list[str] = []
                    for w, nm in wins:
                        if w == owner_wid:
                            raise RuntimeError(f"prompt_matches_main_window:wid={owner_wid},pattern={pat}")
                        mpid = self.get_window_pid(w)
                        if mpid == owner_pid:
                            owned_wins.append((w, nm))
                        else:
                            foreign_wids.append(f"{w}(pid={mpid or 'none'})")
                    if foreign_wids:
                        raise RuntimeError(
                            f"prompt_foreign_window:wids={','.join(foreign_wids)},owner_pid={owner_pid}"
                        )
                    encoded = ";".join(f"{w}:{urllib.parse.quote(nm, safe='')}" for w, nm in owned_wins)
                    return {
                        **base,
                        "status": "ok",
                        "owner_wid": owner_wid,
                        "owner_pid": owner_pid,
                        "count": len(owned_wins),
                        "windows": encoded,
                    }
                pat = urllib.parse.unquote(req.get("pattern", "."))
                wins = self.list_visible_windows(pat)
                encoded = ";".join(f"{w}:{urllib.parse.quote(nm, safe='')}" for w, nm in wins)
                return {**base, "status": "ok", "count": len(wins), "windows": encoded}

            if action == "save_artifact":
                tag = req.get("tag", f"seq_{seq}")
                if not SAFE_NAME_RE.match(tag):
                    tag = f"seq_{seq}"
                self.artifact_dir.mkdir(parents=True, exist_ok=True)
                saved_png = ""
                if self.import_bin:
                    target = "root"
                    if title and req.get("root") != "1":
                        try:
                            wid, _ = self.resolve_window(title, timeout=2.0)
                            target = wid
                        except Exception:
                            pass
                    png_path = self.artifact_dir / f"input_{tag}.png"
                    res = subprocess.run(
                        [self.import_bin, "-window", target, str(png_path)],
                        env=self.env,
                        stdout=subprocess.DEVNULL,
                        stderr=subprocess.DEVNULL,
                        timeout=6.0,
                        check=False,
                    )
                    if res.returncode == 0 and png_path.is_file():
                        saved_png = str(png_path)
                meta_path = self.artifact_dir / f"input_{tag}_meta.txt"
                meta_lines = [f"{k}={v}" for k, v in sorted(req.items())]
                meta_lines.append(f"focus_wid={self.get_focus()}")
                px, py = self.get_pointer()
                meta_lines.append(f"ptr={px},{py}")
                meta_path.write_text("\n".join(meta_lines) + "\n", encoding="utf-8")
                return {**base, "status": "ok", "png": saved_png, "meta": str(meta_path)}

            # Window-scoped actions below
            wid, geom = self.resolve_window(title)
            base.update(
                {
                    "wid": wid,
                    "win_x": geom["X"],
                    "win_y": geom["Y"],
                    "win_w": geom["WIDTH"],
                    "win_h": geom["HEIGHT"],
                }
            )
            nofocus = req.get("nofocus") == "1"

            if action == "focus":
                bx, bt = self.compute_insets(geom, req)
                focus_wid = self.ensure_focused(wid)
                px, py = self.get_pointer()
                return {
                    **base,
                    "status": "ok",
                    "detail": "focused",
                    "focus_wid": focus_wid,
                    "border_x": bx,
                    "border_top": bt,
                    "ptr_x": px,
                    "ptr_y": py,
                }

            if action == "move":
                rx, ry = self.resolve_coords(req, geom)
                px, py = self.move_and_verify(rx, ry)
                return {**base, "status": "ok", "focus_wid": self.get_focus(), "ptr_x": px, "ptr_y": py}

            if action == "open_popup":
                btn = self._validate_button(req.get("button", "3"))
                allow_no_popup = req.get("allow_no_popup") == "1"
                timeout_s = _parse_bounded_float(
                    req.get("timeout", "2.0"), "timeout", 0.0, 30.0, allow_zero=False
                )
                settle_s = _parse_bounded_float(
                    req.get("settle", "0.08"), "settle", 0.0, 0.5, allow_zero=True
                )
                focus_wid = self.verify_nofocus_target(wid) if nofocus else self.ensure_focused(wid)
                rx, ry = self.resolve_coords(req, geom)
                px, py = self.move_and_verify(rx, ry)
                sample_x = max(0, min(self.screen_w - 9, rx + 6))
                sample_y = max(0, min(self.screen_h - 9, ry + 6))
                target_pid = self.get_window_pid(wid)
                before_wids = set(self.list_pid_windows(target_pid)) if target_pid else set()
                if target_pid and wid not in before_wids:
                    raise RuntimeError(
                        f"popup_baseline_incomplete:wid={wid},before_wids={len(before_wids)}"
                    )
                before_patch = self.sample_root_patch(sample_x, sample_y, 9, 9)
                if not target_pid and not before_patch:
                    raise RuntimeError("popup_observation_unavailable:before_missing")
                if self.import_bin and not before_patch:
                    raise RuntimeError("popup_observation_unavailable:before_patch_missing")
                click_res = self._run_xdo("click", str(btn))
                if click_res.returncode != 0:
                    raise RuntimeError(f"popup_click_failed:rc={click_res.returncode}")
                deadline = time.monotonic() + timeout_s
                new_wids: list[str] = []
                patch_changed = False
                after_wids = set(before_wids)
                saw_after_wids = False
                saw_after_patch = False
                first_detected_at: float | None = None
                both_ready_at: float | None = None
                settled = False
                while time.monotonic() < deadline:
                    cur_new_wids: list[str] = []
                    cur_patch_changed = False
                    if target_pid:
                        rem = max(0.01, deadline - time.monotonic())
                        cur_wids = self.list_pid_windows(target_pid, timeout=min(4.0, rem))
                        if cur_wids:
                            cur_wid_set = set(cur_wids)
                            cur_new_wids = sorted(cur_wid_set - before_wids)
                            if wid in cur_wid_set:
                                saw_after_wids = True
                                after_wids = cur_wid_set
                                new_wids = cur_new_wids
                            elif cur_new_wids:
                                after_wids = cur_wid_set
                                new_wids = cur_new_wids
                    if before_patch:
                        rem_p = max(0.01, deadline - time.monotonic())
                        after_patch = self.sample_root_patch(
                            sample_x, sample_y, 9, 9, timeout=min(5.0, rem_p)
                        )
                        if after_patch:
                            saw_after_patch = True
                            cur_patch_changed = after_patch != before_patch
                            patch_changed = cur_patch_changed
                    if cur_new_wids or cur_patch_changed:
                        now = time.monotonic()
                        if first_detected_at is None:
                            first_detected_at = now
                        both_ready = (not target_pid or bool(cur_new_wids)) and (
                            not before_patch or cur_patch_changed
                        )
                        if both_ready and both_ready_at is None:
                            both_ready_at = now
                        settle_anchor = both_ready_at if both_ready_at is not None else first_detected_at
                        if now <= deadline and (now - settle_anchor) >= settle_s:
                            settled = True
                            break
                        rem_settle = settle_s - (now - settle_anchor)
                        rem_deadline = deadline - now
                        if rem_deadline <= 0.0:
                            break
                        sleep_s = min(0.03, rem_settle, rem_deadline)
                        if sleep_s <= 0.0:
                            break
                        time.sleep(sleep_s)
                        continue
                    # No positive sample on this poll: reset settle timers, but preserve
                    # unresolved new_wids/patch_changed until a valid sample confirms baseline.
                    first_detected_at = None
                    both_ready_at = None
                    rem_deadline = deadline - time.monotonic()
                    if rem_deadline <= 0.0:
                        break
                    time.sleep(min(0.03, rem_deadline))
                if target_pid and not saw_after_wids:
                    cur_wids = self.list_pid_windows(target_pid)
                    if cur_wids:
                        cur_wid_set = set(cur_wids)
                        cur_new_wids = sorted(cur_wid_set - before_wids)
                        if wid in cur_wid_set:
                            saw_after_wids = True
                            after_wids = cur_wid_set
                            new_wids = cur_new_wids
                            if new_wids and settle_s == 0.0 and time.monotonic() <= deadline:
                                settled = True
                        elif cur_new_wids:
                            after_wids = cur_wid_set
                            new_wids = cur_new_wids
                if before_patch and not saw_after_patch:
                    after_patch = self.sample_root_patch(sample_x, sample_y, 9, 9)
                    if after_patch:
                        saw_after_patch = True
                        if after_patch != before_patch:
                            patch_changed = True
                            if settle_s == 0.0 and time.monotonic() <= deadline:
                                settled = True
                obs_valid = (not target_pid or saw_after_wids) and (not before_patch or saw_after_patch)
                if not obs_valid:
                    raise RuntimeError(
                        f"popup_observation_invalid:saw_after_wids={int(saw_after_wids)},"
                        f"saw_after_patch={int(saw_after_patch)}"
                    )
                if not new_wids and not patch_changed:
                    if allow_no_popup:
                        return {
                            **base,
                            "status": "ok",
                            "popup_opened": 0,
                            "clicked": 1,
                            "obs_valid": 1,
                            "focus_wid": focus_wid,
                            "ptr_x": px,
                            "ptr_y": py,
                            "popup_wid": "",
                            "new_wids": 0,
                            "patch_changed": 0,
                            "before_wids": len(before_wids),
                            "after_wids": len(after_wids),
                        }
                    raise RuntimeError(
                        f"popup_not_opened:before_wids={len(before_wids)},"
                        f"after_wids={len(after_wids)},patch_changed=0"
                    )
                if not settled:
                    raise RuntimeError(
                        f"popup_not_settled:new_wids={len(new_wids)},"
                        f"patch_changed={int(patch_changed)},settle={settle_s}"
                    )
                return {
                    **base,
                    "status": "ok",
                    "popup_opened": 1,
                    "clicked": 1,
                    "obs_valid": 1,
                    "focus_wid": focus_wid,
                    "ptr_x": px,
                    "ptr_y": py,
                    "popup_wid": new_wids[0] if new_wids else "",
                    "new_wids": len(new_wids),
                    "patch_changed": 1 if patch_changed else 0,
                }

            if action == "select_popup_item":
                popup_wid = req.get("popup_wid", "").strip()
                if popup_wid and (not _is_positive_ascii_int(popup_wid) or popup_wid == wid):
                    raise ValueError(f"invalid_popup_wid:{popup_wid!r}")
                subrow = int(req.get("subrow", "1"))
                subcount = int(req.get("subcount", "2"))
                if subrow < 1 or subcount < 1 or subrow > subcount:
                    raise ValueError(f"invalid_popup_subrow:{subrow}/{subcount}")
                timeout_s = _parse_bounded_float(
                    req.get("timeout", "2.5"), "timeout", 0.0, 10.0, allow_zero=False
                )
                sel_deadline = time.monotonic() + timeout_s

                def _rem(phase: str) -> float:
                    rem = sel_deadline - time.monotonic()
                    if rem <= 0.0:
                        raise RuntimeError(f"popup_select_timeout:{phase}")
                    return rem

                def _query_wids(phase: str) -> list[str]:
                    rem = _rem(phase)
                    wids = self.list_pid_windows_strict(target_pid, timeout=min(4.0, rem))
                    if time.monotonic() > sel_deadline:
                        raise RuntimeError(f"popup_select_timeout:{phase}")
                    return wids

                def _win_geom(target_w: str, phase: str) -> dict[str, int]:
                    rem = _rem(phase)
                    g_res = self._run_xdo(
                        "getwindowgeometry", "--shell", target_w, timeout=min(5.0, rem), check=False
                    )
                    if time.monotonic() > sel_deadline:
                        raise RuntimeError(f"popup_select_timeout:{phase}")
                    if g_res.returncode != 0:
                        raise RuntimeError(f"popup_geom_failed:wid={target_w},rc={g_res.returncode}")
                    g: dict[str, int] = {}
                    for gl in g_res.stdout.splitlines():
                        if "=" in gl:
                            gk, gv = gl.split("=", 1)
                            if gv.strip().lstrip("-").isdigit():
                                g[gk.strip()] = int(gv.strip())
                    if not all(k in g for k in ("X", "Y", "WIDTH", "HEIGHT")) or g["WIDTH"] <= 0 or g["HEIGHT"] <= 0:
                        raise RuntimeError(f"popup_geom_invalid:wid={target_w}")
                    return g

                target_pid = self.get_window_pid(wid, timeout=min(5.0, _rem("pid")))
                if time.monotonic() > sel_deadline:
                    raise RuntimeError("popup_select_timeout:pid")
                if not target_pid:
                    raise RuntimeError(f"popup_select_no_pid:wid={wid}")
                initial_wids = _query_wids("baseline")
                if wid not in initial_wids:
                    raise RuntimeError(f"popup_select_main_window_missing:wid={wid}")
                extra_wids = [w for w in initial_wids if w != wid]
                if not popup_wid:
                    if not extra_wids:
                        raise RuntimeError("popup_select_no_popup_window")
                    popup_wid = extra_wids[0]
                elif popup_wid not in extra_wids:
                    raise RuntimeError(
                        f"popup_select_missing_window:popup_wid={popup_wid},extra={','.join(extra_wids)}"
                    )

                # Exclude ALL pre-existing same-PID windows (main, popup, and any siblings)
                # from submenu discovery so only a newly opened submenu qualifies.
                preexisting_wids = set(initial_wids)
                non_popup_baseline = preexisting_wids - {popup_wid}

                g1 = _win_geom(popup_wid, "parent_geom")
                row1_x = g1["X"] + max(4, min(30, g1["WIDTH"] // 2))
                row1_y = g1["Y"] + max(4, g1["HEIGHT"] // 2)
                submenu_wid = ""
                for _attempt in range(5):
                    rem_move = _rem("open_submenu_move")
                    self._move_pointer(row1_x, row1_y, timeout=min(0.5, rem_move))
                    rem_click = _rem("open_submenu_click")
                    c_res = self._run_xdo("click", "1", timeout=min(4.0, rem_click), check=False)
                    if time.monotonic() > sel_deadline:
                        raise RuntimeError("popup_select_timeout:open_submenu_click")
                    if c_res.returncode != 0:
                        raise RuntimeError(f"popup_parent_click_failed:rc={c_res.returncode}")
                    step_end = min(sel_deadline, time.monotonic() + 0.35)
                    while time.monotonic() < step_end:
                        cur_wids = _query_wids("wait_submenu")
                        new_sub = [w for w in cur_wids if w not in preexisting_wids]
                        if new_sub:
                            submenu_wid = new_sub[0]
                            break
                        if popup_wid not in cur_wids:
                            raise RuntimeError(f"popup_closed_before_submenu:popup_wid={popup_wid}")
                        sleep_s = min(0.02, max(0.0, step_end - time.monotonic()))
                        if sleep_s <= 0.0:
                            break
                        time.sleep(sleep_s)
                    if submenu_wid:
                        break
                if not submenu_wid:
                    raise RuntimeError(f"popup_submenu_not_opened:popup_wid={popup_wid}")

                # Allow Wine submenu paint/layout to settle before verifying and clicking target item.
                settle_sleep = min(0.06, max(0.0, sel_deadline - time.monotonic()))
                if settle_sleep > 0.0:
                    time.sleep(settle_sleep)
                live_wids = _query_wids("submenu_live")
                if submenu_wid not in live_wids:
                    raise RuntimeError(f"popup_submenu_closed_without_item_click:submenu_wid={submenu_wid}")
                g2 = _win_geom(submenu_wid, "submenu_geom")
                sub_x = g2["X"] + max(4, min(30, g2["WIDTH"] // 2))
                sub_y = g2["Y"] + ((2 * subrow - 1) * g2["HEIGHT"]) // (2 * subcount)
                sub_y = max(g2["Y"] + 2, min(g2["Y"] + g2["HEIGHT"] - 3, sub_y))

                item_clicked = False
                closed = False
                for attempt in range(5):
                    if attempt > 0:
                        pre_wids = _query_wids("submenu_pre_click")
                        if submenu_wid not in pre_wids:
                            if not item_clicked:
                                raise RuntimeError(
                                    f"popup_submenu_closed_without_item_click:submenu_wid={submenu_wid}"
                                )
                            if wid in pre_wids and popup_wid not in pre_wids and not [
                                w for w in pre_wids if w not in non_popup_baseline
                            ]:
                                closed = True
                                break
                            raise RuntimeError(
                                f"popup_select_unexpected_windows:wids={','.join(pre_wids)}"
                            )
                    rem_move = _rem("select_item_move")
                    self._move_pointer(sub_x, sub_y, timeout=min(0.5, rem_move))
                    live_before_click = _query_wids("submenu_before_click")
                    if wid not in live_before_click:
                        raise RuntimeError(f"popup_select_main_window_missing:wid={wid}")
                    if submenu_wid not in live_before_click:
                        if not item_clicked:
                            raise RuntimeError(
                                f"popup_submenu_closed_without_item_click:submenu_wid={submenu_wid}"
                            )
                        if popup_wid not in live_before_click and not [
                            w for w in live_before_click if w not in non_popup_baseline
                        ]:
                            closed = True
                            break
                        raise RuntimeError(
                            f"popup_select_unexpected_windows:wids={','.join(live_before_click)}"
                        )
                    rem_click = _rem("select_item_click")
                    c_res = self._run_xdo("click", "1", timeout=min(4.0, rem_click), check=False)
                    if time.monotonic() > sel_deadline:
                        raise RuntimeError("popup_select_timeout:select_item_click")
                    if c_res.returncode != 0:
                        raise RuntimeError(f"popup_item_click_failed:rc={c_res.returncode}")
                    item_clicked = True
                    step_end = min(sel_deadline, time.monotonic() + 0.35)
                    while time.monotonic() < step_end:
                        post_wids = _query_wids("wait_close")
                        if (
                            wid in post_wids
                            and popup_wid not in post_wids
                            and submenu_wid not in post_wids
                            and not [w for w in post_wids if w not in non_popup_baseline]
                        ):
                            closed = True
                            break
                        sleep_s = min(0.02, max(0.0, step_end - time.monotonic()))
                        if sleep_s <= 0.0:
                            break
                        time.sleep(sleep_s)
                    if closed:
                        break
                if not item_clicked or not closed:
                    raise RuntimeError(
                        f"popup_select_not_closed:popup_wid={popup_wid},"
                        f"submenu_wid={submenu_wid},item_clicked={int(item_clicked)}"
                    )
                focus_rem = _rem("final_focus")
                try:
                    f_res = self._run_xdo(
                        "getwindowfocus", timeout=min(5.0, focus_rem), check=False
                    )
                except subprocess.TimeoutExpired:
                    raise RuntimeError("popup_select_timeout:final_focus")
                if time.monotonic() > sel_deadline:
                    raise RuntimeError("popup_select_timeout:final_focus")
                f_out = f_res.stdout.strip()
                final_focus = f_out if f_res.returncode == 0 and _is_positive_ascii_int(f_out) else ""
                return {
                    **base,
                    "status": "ok",
                    "popup_wid": popup_wid,
                    "submenu_wid": submenu_wid,
                    "closed": 1,
                    "ptr_x": sub_x,
                    "ptr_y": sub_y,
                    "focus_wid": final_focus,
                }

            if action == "dismiss_popup":
                force = req.get("force") == "1"
                max_attempts = int(req.get("attempts", "4"))
                if not (1 <= max_attempts <= 8):
                    raise ValueError(f"invalid_dismiss_attempts:{max_attempts}")
                target_pid = self.get_window_pid(wid)
                if not target_pid:
                    raise RuntimeError(f"dismiss_popup_no_pid:wid={wid}")

                def _query_extra_wids() -> list[str]:
                    cur = self.list_pid_windows_strict(target_pid)
                    if wid not in cur:
                        raise RuntimeError(f"dismiss_popup_main_window_missing:wid={wid}")
                    return [w for w in cur if w != wid]

                def _ensure_dismiss_focus() -> str:
                    try:
                        return self.verify_nofocus_target(wid)
                    except RuntimeError:
                        return self.ensure_focused(wid)

                extra_wids = _query_extra_wids()
                dismissed = 0
                if extra_wids or force:
                    min_escapes = 2 if force else 1
                    for attempt in range(max_attempts):
                        if attempt >= min_escapes and not extra_wids:
                            break
                        _ensure_dismiss_focus()
                        esc_res = self._run_xdo("key", "Escape", check=False)
                        if esc_res.returncode != 0:
                            raise RuntimeError(f"dismiss_popup_escape_failed:rc={esc_res.returncode}")
                        dismissed += 1
                        time.sleep(0.05)
                        extra_wids = _query_extra_wids()
                        if not extra_wids and dismissed >= min_escapes:
                            break
                    if extra_wids:
                        rx, ry = self.resolve_coords(
                            {"coord": "outside", "side": "right", "margin": "40"}, geom
                        )
                        self.move_and_verify(rx, ry)
                        clk_res = self._run_xdo("click", "1", check=False)
                        if clk_res.returncode != 0:
                            raise RuntimeError(f"dismiss_popup_click_failed:rc={clk_res.returncode}")
                        time.sleep(0.05)
                        _ensure_dismiss_focus()
                        esc_res = self._run_xdo("key", "Escape", check=False)
                        if esc_res.returncode != 0:
                            raise RuntimeError(f"dismiss_popup_escape_failed:rc={esc_res.returncode}")
                        dismissed += 1
                        time.sleep(0.05)
                        extra_wids = _query_extra_wids()
                if extra_wids:
                    raise RuntimeError(f"dismiss_popup_stuck:remaining={','.join(extra_wids)}")
                return {
                    **base,
                    "status": "ok",
                    "dismissed": dismissed,
                    "remaining_wids": 0,
                    "focus_wid": self.get_focus(),
                }

            if action == "wait_popup":
                # Deprecated fallback: requires explicit before_wids baseline; prefer atomic open_popup.
                timeout_s = _parse_bounded_float(
                    req.get("timeout", "2.0"), "timeout", 0.0, 30.0, allow_zero=False
                )
                rx, ry = self.resolve_coords(req, geom)
                sample_x = max(0, min(self.screen_w - 9, rx + 6))
                sample_y = max(0, min(self.screen_h - 9, ry + 6))
                target_pid = self.get_window_pid(wid)
                raw_bw = req.get("before_wids", "")
                if not raw_bw:
                    raise ValueError("wait_popup_requires_before_wids_use_open_popup")
                before_wids = {w.strip() for w in raw_bw.split(",") if _is_positive_ascii_int(w.strip())}
                deadline = time.monotonic() + timeout_s
                new_wids = []
                after_wids = set(before_wids)
                while time.monotonic() < deadline:
                    if target_pid:
                        after_wids = set(self.list_pid_windows(target_pid))
                        new_wids = sorted(after_wids - before_wids)
                        if new_wids:
                            break
                    time.sleep(0.03)
                if not new_wids:
                    raise RuntimeError(
                        f"popup_not_opened:before_wids={len(before_wids)},after_wids={len(after_wids)}"
                    )
                return {**base, "status": "ok", "popup_wid": new_wids[0], "new_wids": len(new_wids)}

            if action == "click":
                btn = self._validate_button(req.get("button", "1"))
                repeat = int(req.get("repeat", "1"))
                if not (1 <= repeat <= 5):
                    raise ValueError(f"invalid_repeat:{repeat}")
                mods = self._parse_mods(req.get("mods", ""))
                focus_wid = self.verify_nofocus_target(wid) if nofocus else self.ensure_focused(wid)
                if "x" in req or req.get("coord") == "outside":
                    rx, ry = self.resolve_coords(req, geom)
                    px, py = self.move_and_verify(rx, ry)
                else:
                    px, py = self.get_pointer()
                pressed: list[str] = []
                mod_release_errors: list[str] = []
                try:
                    for m in mods:
                        self._run_xdo("keydown", m)
                        self.held_keys.add(m)
                        pressed.append(m)
                    if repeat > 1:
                        click_res = self._run_xdo("click", "--repeat", str(repeat), "--delay", "40", str(btn))
                    else:
                        click_res = self._run_xdo("click", str(btn))
                    if click_res.returncode != 0:
                        raise RuntimeError(f"click_failed:rc={click_res.returncode}")
                finally:
                    for m in reversed(pressed):
                        r = self._run_xdo("keyup", m, check=False)
                        if r.returncode == 0:
                            self.held_keys.discard(m)
                        else:
                            mod_release_errors.append(f"mod:{m}:rc={r.returncode}")
                if mod_release_errors:
                    raise RuntimeError("release_failed:" + ",".join(mod_release_errors))
                return {**base, "status": "ok", "focus_wid": focus_wid, "ptr_x": px, "ptr_y": py}

            if action == "mousedown":
                btn = self._validate_button(req.get("button", "1"))
                mods = self._parse_mods(req.get("mods", ""))
                focus_wid = self.verify_nofocus_target(wid) if nofocus else self.ensure_focused(wid)
                if "x" in req or req.get("coord") == "outside":
                    rx, ry = self.resolve_coords(req, geom)
                    px, py = self.move_and_verify(rx, ry)
                else:
                    px, py = self.get_pointer()
                for m in mods:
                    self._run_xdo("keydown", m)
                    self.held_keys.add(m)
                self._run_xdo("mousedown", str(btn))
                self.held_buttons.add(btn)
                return {**base, "status": "ok", "focus_wid": focus_wid, "ptr_x": px, "ptr_y": py}

            if action == "mouseup":
                btn = self._validate_button(req.get("button", "1"))
                if "x" in req or req.get("coord") == "outside":
                    rx, ry = self.resolve_coords(req, geom)
                    px, py = self.move_and_verify(rx, ry)
                else:
                    px, py = self.get_pointer()
                res = self._run_xdo("mouseup", str(btn), check=False)
                if res.returncode != 0:
                    raise RuntimeError(f"mouseup_failed:btn={btn},rc={res.returncode}")
                self.held_buttons.discard(btn)
                return {**base, "status": "ok", "focus_wid": self.get_focus(), "ptr_x": px, "ptr_y": py}

            if action == "keydown":
                key = self._validate_key(req.get("key", ""))
                focus_wid = self.verify_nofocus_target(wid) if nofocus else self.ensure_focused(wid)
                self._run_xdo("keydown", key)
                self.held_keys.add(key)
                px, py = self.get_pointer()
                return {**base, "status": "ok", "focus_wid": focus_wid, "ptr_x": px, "ptr_y": py}

            if action == "keyup":
                key = self._validate_key(req.get("key", ""))
                res = self._run_xdo("keyup", key, check=False)
                if res.returncode != 0:
                    raise RuntimeError(f"keyup_failed:key={key},rc={res.returncode}")
                self.held_keys.discard(key)
                px, py = self.get_pointer()
                return {**base, "status": "ok", "focus_wid": self.get_focus(), "ptr_x": px, "ptr_y": py}

            if action == "key":
                key = self._validate_key(req.get("key", ""))
                post_delay = _parse_bounded_float(
                    req.get("post_delay", "0"), "post_delay", 0.0, 1.0, allow_zero=True
                )
                wait_windows = req.get("wait_windows", "")
                if wait_windows not in ("", "more", "less"):
                    raise ValueError(f"invalid_wait_windows:{wait_windows}")
                wait_timeout = _parse_bounded_float(
                    req.get("wait_timeout", "0.35"), "wait_timeout", 0.0, 2.0, allow_zero=True
                )
                focus_wid = self.verify_nofocus_target(wid) if nofocus else self.ensure_focused(wid)
                target_pid = ""
                before_wids: set[str] = set()
                if wait_windows:
                    target_pid = self.get_window_pid(wid)
                    if not target_pid:
                        raise RuntimeError(f"key_wait_windows_no_pid:wid={wid}")
                    before_wids = set(self.list_pid_windows_strict(target_pid))
                    if wid not in before_wids:
                        raise RuntimeError(f"key_wait_windows_baseline_incomplete:wid={wid}")
                self._run_xdo("key", key)
                window_changed = False
                if wait_windows:
                    w_deadline = time.monotonic() + wait_timeout
                    while time.monotonic() < w_deadline:
                        rem = w_deadline - time.monotonic()
                        if rem <= 0.0:
                            break
                        cur_wids = set(self.list_pid_windows_strict(target_pid, timeout=min(4.0, rem)))
                        if wait_windows == "more" and len(cur_wids - before_wids) > 0:
                            window_changed = True
                            break
                        if wait_windows == "less" and wid in cur_wids and len(cur_wids) < len(before_wids):
                            window_changed = True
                            break
                        sleep_s = min(0.02, max(0.0, w_deadline - time.monotonic()))
                        if sleep_s <= 0.0:
                            break
                        time.sleep(sleep_s)
                if post_delay > 0.0:
                    time.sleep(post_delay)
                px, py = self.get_pointer()
                resp = {**base, "status": "ok", "focus_wid": focus_wid, "ptr_x": px, "ptr_y": py}
                if wait_windows:
                    resp["window_changed"] = 1 if window_changed else 0
                return resp

            if action == "type":
                text = urllib.parse.unquote_plus(req.get("text", ""))
                focus_wid = self.verify_nofocus_target(wid) if nofocus else self.ensure_focused(wid)
                if text:
                    self._run_xdo("type", "--delay", "10", "--", text)
                if req.get("submit") == "1":
                    self._run_xdo("key", "Return")
                px, py = self.get_pointer()
                return {**base, "status": "ok", "focus_wid": focus_wid, "ptr_x": px, "ptr_y": py}

            if action == "prompt_type":
                pat = urllib.parse.unquote_plus(req.get("pattern", "")).strip()
                if not pat:
                    raise ValueError("missing_prompt_pattern")
                expected_wid = req.get("prompt_wid", "").strip()
                if not _is_positive_ascii_int(expected_wid):
                    raise ValueError(f"invalid_prompt_wid:{expected_wid!r}")
                text = urllib.parse.unquote_plus(req.get("text", ""))
                submit = req.get("submit", "1")
                if submit not in ("0", "1"):
                    raise ValueError(f"invalid_submit:{submit!r}")
                owner_pid, dlg_wid, dlg_title = self.resolve_owned_prompt(
                    wid, pat, expected_wid=expected_wid
                )
                focus_before = self.verify_prompt_focus(wid, dlg_wid, owner_pid)
                if text:
                    type_res = self._run_xdo("type", "--delay", "10", "--", text, check=False)
                    if type_res.returncode != 0:
                        raise RuntimeError(f"prompt_type_failed:rc={type_res.returncode}")
                focus_after = focus_before
                if submit == "1":
                    self.resolve_owned_prompt(wid, pat, expected_wid=dlg_wid)
                    focus_after = self.verify_prompt_focus(
                        wid, dlg_wid, owner_pid, expected_focus=focus_before
                    )
                    ret_res = self._run_xdo("key", "Return", check=False)
                    if ret_res.returncode != 0:
                        raise RuntimeError(f"prompt_submit_failed:rc={ret_res.returncode}")
                px, py = self.get_pointer()
                return {
                    **base,
                    "status": "ok",
                    "prompt_wid": dlg_wid,
                    "prompt_title": urllib.parse.quote(dlg_title, safe=""),
                    "focus_wid": focus_after,
                    "ptr_x": px,
                    "ptr_y": py,
                }

            if action == "capture_map":
                if not self.import_bin:
                    return {**base, "status": "error", "detail": "missing_import"}
                out_name = req.get("out", "")
                out_path = safe_scratch_path(self.world_dir, out_name)
                if out_path is None:
                    raise ValueError(f"invalid_out_path:{out_name!r}")
                bx, bt = self.compute_insets(geom, req)
                map_x = int(req.get("map_x", "0"))
                map_y = int(req.get("map_y", "0"))
                map_w = int(req["map_w"])
                map_h = int(req["map_h"])
                res = subprocess.run(
                    [self.import_bin, "-window", wid, "-depth", "8", "ppm:-"],
                    env=self.env,
                    capture_output=True,
                    timeout=8.0,
                    check=True,
                )
                src_w, src_h, rgb = parse_ppm_p6(res.stdout)
                crop_x = bx + map_x
                crop_y = bt + map_y
                cropped = crop_rgb(rgb, src_w, src_h, crop_x, crop_y, map_w, map_h)
                png_bytes = encode_png_rgb(map_w, map_h, cropped)
                tmp_png = out_path.with_suffix(out_path.suffix + ".tmp")
                tmp_png.write_bytes(png_bytes)
                os.replace(tmp_png, out_path)
                # Mirror capture into artifact_dir so reset cleanup never drops failure frames
                try:
                    self.artifact_dir.mkdir(parents=True, exist_ok=True)
                    (self.artifact_dir / out_name).write_bytes(png_bytes)
                except OSError:
                    pass
                px, py = self.get_pointer()
                return {
                    **base,
                    "status": "ok",
                    "out": out_name,
                    "width": map_w,
                    "height": map_h,
                    "crop_x": crop_x,
                    "crop_y": crop_y,
                    "focus_wid": self.get_focus(),
                    "ptr_x": px,
                    "ptr_y": py,
                }

            return {**base, "status": "error", "detail": f"unknown_action:{action}"}
        except Exception as exc:
            # Release held inputs on dispatch error unless the error itself is a release failure
            if not str(exc).startswith(("mouseup_failed:", "keyup_failed:", "release_failed:")):
                self.release_all()
            return {**base, "status": "error", "detail": str(exc).replace("\n", " ")}


    def process_pending_requests(self) -> tuple[bool, int]:
        """Process pending input-req-<seq>.txt files in strict numeric order.

        Returns (should_exit, exit_code). Enforces exact final END=1 line,
        filename-matched seq, strictly increasing seq, and acknowledged stop release.
        """
        try:
            candidates = list(self.world_dir.glob("input-req-*.txt"))
        except OSError:
            return False, 0

        ordered: list[tuple[int, str, Path]] = []
        for req_path in candidates:
            m = REQ_FILENAME_RE.match(req_path.name)
            if not m:
                try:
                    req_path.unlink()
                except OSError:
                    pass
                continue
            file_seq = m.group(1)
            ordered.append((int(file_seq), file_seq, req_path))
        ordered.sort(key=lambda item: item[0])

        for file_seq_int, file_seq, req_path in ordered:
            try:
                raw = req_path.read_text(encoding="utf-8", errors="replace")
            except OSError:
                continue
            # Leave files with no END= marker yet alone in case writer has not finished flushing.
            has_end_marker = any(
                ln.strip().startswith("END=") for ln in raw.replace("\r\n", "\n").splitlines()
            )
            if not has_end_marker:
                continue

            req = parse_kv_with_exact_end(raw)
            try:
                req_path.unlink()
            except OSError:
                pass

            if req is None:
                write_ack(
                    self.world_dir,
                    file_seq,
                    {
                        "seq": file_seq,
                        "gen": "",
                        "action": "",
                        "status": "error",
                        "detail": "malformed_terminator",
                    },
                )
                continue

            body_seq = req.get("seq", "")
            gen = req.get("gen", "")
            action = req.get("action", "")
            if body_seq != file_seq:
                write_ack(
                    self.world_dir,
                    file_seq,
                    {
                        "seq": file_seq,
                        "gen": gen,
                        "action": action,
                        "status": "error",
                        "detail": f"seq_filename_mismatch:file={file_seq},body={body_seq}",
                    },
                )
                continue

            if file_seq_int <= self.last_seq:
                write_ack(
                    self.world_dir,
                    file_seq,
                    {
                        "seq": file_seq,
                        "gen": gen,
                        "action": action,
                        "status": "error",
                        "detail": f"seq_not_increasing:got={file_seq_int},last={self.last_seq}",
                    },
                )
                continue

            self.last_seq = file_seq_int
            if action == "stop":
                ok, failed = self.release_all()
                clean = ok and not self.held_buttons and not self.held_keys
                write_ack(
                    self.world_dir,
                    file_seq,
                    {
                        "seq": file_seq,
                        "gen": gen,
                        "action": "stop",
                        "status": "ok" if clean else "error",
                        "detail": "stopped" if clean else ("release_failed:" + ",".join(failed)),
                    },
                )
                return True, (0 if clean else 1)

            ack = self.handle_request(req)
            write_ack(self.world_dir, file_seq, ack)

        return False, 0


def run_bridge_loop(
    bridge: InputBridge,
    stop_file: Path | None = None,
    poll_interval: float = 0.015,
    stop_flag: list[bool] | None = None,
) -> int:
    exit_code = 0
    stopped_via_ack = False
    try:
        while not (stop_flag and stop_flag[0]):
            should_exit, code = bridge.process_pending_requests()
            if should_exit:
                stopped_via_ack = True
                exit_code = code
                break
            if stop_file and stop_file.exists():
                break
            time.sleep(poll_interval)
    finally:
        if not stopped_via_ack or bridge.held_buttons or bridge.held_keys:
            ok, failed = bridge.release_all()
            if not ok or bridge.held_buttons or bridge.held_keys:
                print(
                    f"input_bridge shutdown release failed: {','.join(failed)}",
                    file=sys.stderr,
                    flush=True,
                )
                exit_code = 1
    return exit_code


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--world-dir", type=Path, required=True)
    parser.add_argument("--artifact-dir", type=Path, required=True)
    parser.add_argument("--stop-file", type=Path, default=None)
    parser.add_argument("--display", default=None)
    args = parser.parse_args()

    bridge = InputBridge(args.world_dir, args.artifact_dir, display=args.display)
    stop_flag = [False]

    def _on_signal(_signum, _frame):
        stop_flag[0] = True

    signal.signal(signal.SIGINT, _on_signal)
    signal.signal(signal.SIGTERM, _on_signal)

    return run_bridge_loop(bridge, stop_file=args.stop_file, stop_flag=stop_flag)


if __name__ == "__main__":
    raise SystemExit(main())
