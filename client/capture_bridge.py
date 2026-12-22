#!/usr/bin/env python3
"""Deterministic screenshot capture bridge for naptime Wine client tests.

Coordinates with DM via atomic request/ack files in the world scratch directory:
  - mode=clear: clears stale PNGs from the private Wine screenshots folder
    after confirming it resides strictly inside --prefix-dir.
  - mode=auto: consumes exactly one new, fully decoded PNG written by Dream
    Seeker's `.screenshot auto` command into the Wine BYOND screenshots folder.
    Fails closed on multiple files, bad dimensions, bad anchors/gutters,
    transparency, or failed removal; reserves `stale` strictly for an otherwise
    valid frame showing an older generation marker.
  - mode=x11: locates a single exact visible Dream Seeker X11 window by unique
    title, captures raw 8-bit RGB via `import -window WID -depth 8 ppm:-`,
    locates the unique 160x160 map viewport via two corner HUD swatches + 6
    black gutters (no resampling), and writes a lossless 24-bit RGB PNG.
    Fails closed immediately on ambiguous windows or ambiguous crops.
  - mode=save_artifact: copies captured PNGs, matching raw X11 frame by seq,
    expected/actual regions, a lossless diff PNG highlighting failed pixels
    (for regions_match, red_mask, solid, and strip_tol), and metadata into the
    failure artifact directory. Never substitutes a frame from another seq.

Uses Python standard library only (no Pillow dependency).
"""

from __future__ import annotations

import argparse
import os
import struct
import subprocess
import sys
import time
import zlib
from pathlib import Path


PNG_SIG = b"\x89PNG\r\n\x1a\n"


def parse_hex_rgb(text: str) -> tuple[int, int, int]:
    s = text.strip().lstrip("#")
    if len(s) != 6:
        raise ValueError(f"Expected 6-digit hex color, got {text!r}")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16))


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


def decode_png_rgba(data: bytes) -> tuple[int, int, bytes] | None:
    """Validate and decode any non-interlaced 1/2/4/8-bit PNG into top-down RGBA."""
    if len(data) < 33 or not data.startswith(PNG_SIG):
        return None
    pos = 8
    width = height = bit_depth = color_type = interlace = None
    plte: bytes | None = None
    trns: bytes | None = None
    idat_parts: list[bytes] = []
    saw_iend = False
    while pos + 12 <= len(data):
        length = struct.unpack(">I", data[pos : pos + 4])[0]
        tag = data[pos + 4 : pos + 8]
        body_start = pos + 8
        body_end = body_start + length
        if body_end + 4 > len(data):
            return None
        body = data[body_start:body_end]
        crc_expected = struct.unpack(">I", data[body_end : body_end + 4])[0]
        if (zlib.crc32(tag + body) & 0xFFFFFFFF) != crc_expected:
            return None
        pos = body_end + 4
        if tag == b"IHDR":
            if length != 13:
                return None
            width, height, bit_depth, color_type, comp, flt, interlace = struct.unpack(
                ">IIBBBBB", body
            )
            if comp != 0 or flt != 0 or interlace != 0:
                return None
            if color_type not in (0, 2, 3, 4, 6):
                return None
            if bit_depth not in (1, 2, 4, 8):
                return None
            if color_type in (2, 4, 6) and bit_depth != 8:
                return None
        elif tag == b"PLTE":
            plte = body
        elif tag == b"tRNS":
            trns = body
        elif tag == b"IDAT":
            idat_parts.append(body)
        elif tag == b"IEND":
            saw_iend = True
            break

    if not saw_iend or width is None or height is None or not idat_parts:
        return None
    if color_type == 3 and (plte is None or len(plte) % 3 != 0):
        return None

    try:
        raw = zlib.decompress(b"".join(idat_parts))
    except zlib.error:
        return None

    channels = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[color_type]
    bits_per_pixel = channels * bit_depth
    stride = (width * bits_per_pixel + 7) // 8
    bpp = max(1, bits_per_pixel // 8)
    if len(raw) != height * (1 + stride):
        return None

    prev = bytearray(stride)
    out = bytearray(width * height * 4)
    out_pos = 0

    for y in range(height):
        row_start = y * (1 + stride)
        ftype = raw[row_start]
        src = raw[row_start + 1 : row_start + 1 + stride]
        cur = bytearray(stride)
        if ftype == 0:
            cur[:] = src
        elif ftype == 1:
            for i in range(stride):
                left = cur[i - bpp] if i >= bpp else 0
                cur[i] = (src[i] + left) & 0xFF
        elif ftype == 2:
            for i in range(stride):
                cur[i] = (src[i] + prev[i]) & 0xFF
        elif ftype == 3:
            for i in range(stride):
                left = cur[i - bpp] if i >= bpp else 0
                up = prev[i]
                cur[i] = (src[i] + ((left + up) >> 1)) & 0xFF
        elif ftype == 4:
            for i in range(stride):
                a = cur[i - bpp] if i >= bpp else 0
                b = prev[i]
                c = prev[i - bpp] if i >= bpp else 0
                p = a + b - c
                pa = abs(p - a)
                pb = abs(p - b)
                pc = abs(p - c)
                pr = a if (pa <= pb and pa <= pc) else (b if pb <= pc else c)
                cur[i] = (src[i] + pr) & 0xFF
        else:
            return None

        if color_type == 6:
            out[out_pos : out_pos + width * 4] = cur
            out_pos += width * 4
        elif color_type == 2:
            tr_rgb = None
            if trns is not None and len(trns) == 6:
                tr_rgb = (trns[1], trns[3], trns[5])
            for x in range(width):
                si = x * 3
                r, g, b = cur[si], cur[si + 1], cur[si + 2]
                a = 0 if (tr_rgb is not None and (r, g, b) == tr_rgb) else 255
                out[out_pos] = r
                out[out_pos + 1] = g
                out[out_pos + 2] = b
                out[out_pos + 3] = a
                out_pos += 4
        elif color_type == 4:
            for x in range(width):
                v = cur[x * 2]
                a = cur[x * 2 + 1]
                out[out_pos] = v
                out[out_pos + 1] = v
                out[out_pos + 2] = v
                out[out_pos + 3] = a
                out_pos += 4
        elif color_type == 3:
            assert plte is not None
            mask = (1 << bit_depth) - 1
            ppb = 8 // bit_depth
            for x in range(width):
                byte = cur[x // ppb]
                shift = 8 - bit_depth * ((x % ppb) + 1)
                idx = (byte >> shift) & mask
                po = idx * 3
                if po + 3 > len(plte):
                    return None
                a = trns[idx] if (trns is not None and idx < len(trns)) else 255
                out[out_pos] = plte[po]
                out[out_pos + 1] = plte[po + 1]
                out[out_pos + 2] = plte[po + 2]
                out[out_pos + 3] = a
                out_pos += 4
        elif color_type == 0:
            mask = (1 << bit_depth) - 1
            ppb = 8 // bit_depth
            scale = 255 // mask
            tr_gray = trns[1] if (trns is not None and len(trns) == 2) else None
            for x in range(width):
                byte = cur[x // ppb]
                shift = 8 - bit_depth * ((x % ppb) + 1)
                raw_v = (byte >> shift) & mask
                v = raw_v * scale
                a = 0 if (tr_gray is not None and raw_v == tr_gray) else 255
                out[out_pos] = v
                out[out_pos + 1] = v
                out[out_pos + 2] = v
                out[out_pos + 3] = a
                out_pos += 4
        prev = cur

    return (width, height, bytes(out))


def rgba_to_rgb_if_opaque(rgba: bytes) -> bytes | None:
    """Convert RGBA to RGB, returning None if any pixel has alpha < 255."""
    n = len(rgba) // 4
    out = bytearray(n * 3)
    oi = 0
    for i in range(0, len(rgba), 4):
        if rgba[i + 3] != 255:
            return None
        out[oi] = rgba[i]
        out[oi + 1] = rgba[i + 1]
        out[oi + 2] = rgba[i + 2]
        oi += 3
    return bytes(out)


def decode_png_rgb(data: bytes) -> tuple[int, int, bytes] | None:
    """Decode a fully opaque non-interlaced PNG into (width, height, rgb)."""
    dec = decode_png_rgba(data)
    if dec is None:
        return None
    w, h, rgba = dec
    rgb = rgba_to_rgb_if_opaque(rgba)
    if rgb is None:
        return None
    return (w, h, rgb)


def parse_ppm_p6(data: bytes) -> tuple[int, int, bytes] | None:
    """Parse binary PPM (P6) bytes into (width, height, rgb_bytes)."""
    n = len(data)
    i = 0

    def next_token() -> bytes | None:
        nonlocal i
        while i < n:
            if data[i : i + 1] == b"#":
                nl = data.find(b"\n", i)
                i = n if nl < 0 else nl + 1
            elif data[i] in (9, 10, 11, 12, 13, 32):
                i += 1
            else:
                break
        if i >= n:
            return None
        start = i
        while i < n and data[i] not in (9, 10, 11, 12, 13, 32, 35):
            i += 1
        return data[start:i]

    magic = next_token()
    if magic != b"P6":
        return None
    w_tok = next_token()
    h_tok = next_token()
    m_tok = next_token()
    if not (w_tok and h_tok and m_tok):
        return None
    width = int(w_tok)
    height = int(h_tok)
    maxval = int(m_tok)
    if maxval != 255 or width <= 0 or height <= 0:
        return None
    if i >= n or data[i] not in (9, 10, 13, 32):
        return None
    i += 1
    expected = width * height * 3
    if n - i < expected:
        return None
    return (width, height, data[i : i + expected])


def safe_scratch_path(world_dir: Path, basename: str) -> Path | None:
    if not basename or "/" in basename or "\\" in basename or basename in (".", ".."):
        return None
    if Path(basename).name != basename:
        return None
    resolved_root = world_dir.resolve()
    target = (resolved_root / basename).resolve()
    if target.parent != resolved_root:
        return None
    return target


def verify_private_screenshots_dir(screenshots_dir: Path, prefix_dir: Path | None) -> bool:
    """Require screenshots_dir to resolve strictly inside prefix_dir (never prefix root or outside)."""
    if prefix_dir is None:
        return False
    try:
        resolved_prefix = prefix_dir.resolve()
        if not resolved_prefix.is_dir():
            return False
        resolved_dir = screenshots_dir.resolve()
        if resolved_dir == resolved_prefix:
            return False
        return resolved_prefix in resolved_dir.parents
    except OSError:
        return False


def check_swatch(
    rgb: bytes,
    img_w: int,
    x0: int,
    y0: int,
    size: int,
    color: tuple[int, int, int],
) -> bool:
    row_bytes = bytes(color) * size
    stride = img_w * 3
    for dy in range(size):
        off = (y0 + dy) * stride + x0 * 3
        if rgb[off : off + size * 3] != row_bytes:
            return False
    return True


def is_uniform_swatch(rgb: bytes, img_w: int, x0: int, y0: int, size: int) -> tuple[int, int, int] | None:
    c = pixel_at(rgb, img_w, x0, y0)
    return c if check_swatch(rgb, img_w, x0, y0, size, c) else None


def pixel_at(rgb: bytes, img_w: int, x: int, y: int) -> tuple[int, int, int]:
    off = (y * img_w + x) * 3
    return (rgb[off], rgb[off + 1], rgb[off + 2])


def rgba_at(rgba: bytes, img_w: int, x: int, y: int) -> tuple[int, int, int, int]:
    off = (y * img_w + x) * 4
    return (rgba[off], rgba[off + 1], rgba[off + 2], rgba[off + 3])


def check_gutters(
    rgb: bytes,
    img_w: int,
    ax: int,
    ay: int,
    vp_w: int,
    vp_h: int,
    sw: int,
) -> bool:
    black = (0, 0, 0)
    if pixel_at(rgb, img_w, ax + sw, ay) != black:
        return False
    if pixel_at(rgb, img_w, ax, ay + sw) != black:
        return False
    if pixel_at(rgb, img_w, ax + sw, ay + sw) != black:
        return False
    if pixel_at(rgb, img_w, ax + vp_w - sw - 1, ay + vp_h - 1) != black:
        return False
    if pixel_at(rgb, img_w, ax + vp_w - 1, ay + vp_h - sw - 1) != black:
        return False
    if pixel_at(rgb, img_w, ax + vp_w - sw - 1, ay + vp_h - sw - 1) != black:
        return False
    return True


def find_viewport_candidate_in_rgb(
    rgb: bytes,
    img_w: int,
    img_h: int,
    vp_w: int,
    vp_h: int,
    anchor: tuple[int, int, int],
    phase: tuple[int, int, int],
    sw: int = 8,
) -> tuple[tuple[int, int] | None, tuple[int, int, int] | None, str]:
    """Locate unique (ax, ay) viewport candidate by anchor and gutters, returning observed phase swatch."""
    if img_w < vp_w or img_h < vp_h:
        return (None, None, f"window_too_small:{img_w}x{img_h}")
    anchor_row = bytes(anchor) * sw
    stride = img_w * 3
    candidates: list[tuple[int, int]] = []
    max_y = img_h - vp_h
    max_x = img_w - vp_w

    for y in range(max_y + 1):
        row_start = y * stride
        row = rgb[row_start : row_start + (max_x + sw) * 3]
        search_from = 0
        while True:
            idx = row.find(anchor_row, search_from)
            if idx < 0:
                break
            if idx % 3 == 0:
                x = idx // 3
                if x <= max_x:
                    if (
                        check_swatch(rgb, img_w, x, y, sw, anchor)
                        and check_gutters(rgb, img_w, x, y, vp_w, vp_h, sw)
                    ):
                        candidates.append((x, y))
            search_from = idx + 3

    if not candidates:
        return (None, None, f"swatches_not_matched:{img_w}x{img_h}")
    if len(candidates) > 1:
        exact = [
            (x, y)
            for (x, y) in candidates
            if check_swatch(rgb, img_w, x + vp_w - sw, y + vp_h - sw, sw, phase)
        ]
        if len(exact) == 1:
            return (exact[0], phase, "ok")
        return (None, None, "ambiguous_crop_matches")

    ax, ay = candidates[0]
    obs_phase = is_uniform_swatch(rgb, img_w, ax + vp_w - sw, ay + vp_h - sw, sw)
    return ((ax, ay), obs_phase, "ok")


def find_viewport_in_rgb(
    rgb: bytes,
    img_w: int,
    img_h: int,
    vp_w: int,
    vp_h: int,
    anchor: tuple[int, int, int],
    phase: tuple[int, int, int],
    sw: int = 8,
) -> tuple[tuple[int, int] | None, str]:
    """Locate unique (ax, ay) where the vp_w x vp_h map viewport sits with requested phase."""
    loc, obs_phase, reason = find_viewport_candidate_in_rgb(
        rgb, img_w, img_h, vp_w, vp_h, anchor, phase, sw=sw
    )
    if loc is None:
        return (None, reason)
    if obs_phase == phase:
        return (loc, "ok")
    return (None, f"swatches_not_matched:{img_w}x{img_h}")


def crop_rgb(rgb: bytes, img_w: int, x0: int, y0: int, w: int, h: int) -> bytes:
    stride = img_w * 3
    out = bytearray(w * h * 3)
    dst = 0
    for dy in range(h):
        src = (y0 + dy) * stride + x0 * 3
        out[dst : dst + w * 3] = rgb[src : src + w * 3]
        dst += w * 3
    return bytes(out)


def crop_rgba(rgba: bytes, img_w: int, x0: int, y0: int, w: int, h: int) -> bytes:
    stride = img_w * 4
    out = bytearray(w * h * 4)
    dst = 0
    for dy in range(h):
        src = (y0 + dy) * stride + x0 * 4
        out[dst : dst + w * 4] = rgba[src : src + w * 4]
        dst += w * 4
    return bytes(out)


def rgba_to_rgb_lossy_vis(rgba: bytes) -> bytes:
    """Convert RGBA to RGB for visual artifact preview (transparent shown as dark magenta)."""
    n = len(rgba) // 4
    out = bytearray(n * 3)
    oi = 0
    for i in range(0, len(rgba), 4):
        if rgba[i + 3] == 255:
            out[oi] = rgba[i]
            out[oi + 1] = rgba[i + 1]
            out[oi + 2] = rgba[i + 2]
        else:
            out[oi] = 128
            out[oi + 1] = 0
            out[oi + 2] = 128
        oi += 3
    return bytes(out)


def write_atomic(path: Path, data: bytes) -> None:
    tmp = path.with_name(path.name + ".tmp")
    tmp.write_bytes(data)
    os.replace(tmp, path)


def parse_terminated_kv(raw_text: str) -> dict[str, str] | None:
    """Parse key=value request text only if its exact final non-empty line is END=1."""
    if not raw_text.endswith("\n"):
        return None
    lines = [line.rstrip("\r") for line in raw_text.splitlines()]
    while lines and not lines[-1]:
        lines.pop()
    if not lines or lines[-1] != "END=1":
        return None
    out: dict[str, str] = {}
    for line in lines[:-1]:
        s = line.strip()
        if not s:
            continue
        if "=" not in s:
            return None
        k, v = s.split("=", 1)
        k = k.strip()
        if not k or k == "END":
            return None
        out[k] = v.strip()
    return out


def read_kv_file(path: Path) -> dict[str, str]:
    parsed = parse_terminated_kv(path.read_text(encoding="utf-8", errors="replace"))
    if parsed is None:
        return {}
    return parsed


def write_ack(world_dir: Path, seq: str, fields: dict[str, str]) -> None:
    lines = [f"{k}={v}" for k, v in fields.items()]
    lines.append("END=1")
    text = "\n".join(lines) + "\n"
    write_atomic(world_dir / f"capture-ack-{seq}.txt", text.encode("utf-8"))


def find_x11_window(title: str, min_w: int, min_h: int) -> tuple[tuple[str, int, int] | None, str]:
    """Require exactly one visible X11 window matching exact title and minimum geometry."""
    try:
        proc = subprocess.run(
            ["xdotool", "search", "--onlyvisible", "--name", title],
            capture_output=True,
            text=True,
            timeout=5,
            check=False,
        )
    except (OSError, subprocess.TimeoutExpired) as exc:
        return (None, f"xdotool_error:{exc}")
    if proc.returncode != 0:
        return (None, f"window_not_found:{title}")
    wids = [line.strip() for line in proc.stdout.splitlines() if line.strip()]
    matches: list[tuple[str, int, int]] = []
    for wid in wids:
        try:
            name_p = subprocess.run(
                ["xdotool", "getwindowname", wid],
                capture_output=True,
                text=True,
                timeout=5,
                check=False,
            )
            if name_p.returncode != 0 or name_p.stdout.strip() != title:
                continue
            g = subprocess.run(
                ["xdotool", "getwindowgeometry", "--shell", wid],
                capture_output=True,
                text=True,
                timeout=5,
                check=False,
            )
        except (OSError, subprocess.TimeoutExpired):
            continue
        if g.returncode != 0:
            continue
        kv = {}
        for line in g.stdout.splitlines():
            if "=" in line:
                k, v = line.split("=", 1)
                kv[k.strip()] = v.strip()
        try:
            w = int(kv.get("WIDTH", "0"))
            h = int(kv.get("HEIGHT", "0"))
        except ValueError:
            continue
        if w >= min_w and h >= min_h:
            matches.append((wid, w, h))
    if len(matches) == 1:
        return (matches[0], "ok")
    if len(matches) > 1:
        return (None, f"ambiguous_windows:{len(matches)}")
    return (None, f"window_not_found:{title}")


def capture_x11_ppm(wid: str) -> tuple[int, int, bytes] | None:
    try:
        proc = subprocess.run(
            ["import", "-window", wid, "-depth", "8", "ppm:-"],
            capture_output=True,
            timeout=5,
            check=False,
        )
    except (OSError, subprocess.TimeoutExpired) as exc:
        print(f"capture_x11_ppm exception for {wid}: {exc}", file=sys.stderr, flush=True)
        return None
    if proc.returncode != 0 or not proc.stdout:
        err = proc.stderr.decode("utf-8", errors="replace").strip()
        print(f"capture_x11_ppm failed ({proc.returncode}) for {wid}: {err}", file=sys.stderr, flush=True)
        return None
    parsed = parse_ppm_p6(proc.stdout)
    if parsed is None:
        hdr = proc.stdout[:40]
        print(f"capture_x11_ppm bad ppm header for {wid}: {hdr!r}", file=sys.stderr, flush=True)
    return parsed


def parse_allowed_stale_phases(
    req: dict[str, str],
    phase: tuple[int, int, int],
    seen_phases: set[tuple[int, int, int]] | None,
) -> tuple[set[tuple[int, int, int]] | None, str]:
    allowed_stale: set[tuple[int, int, int]] = set()
    has_explicit_stale = "prev_phase" in req or "valid_phases" in req
    prev_hex = req.get("prev_phase", "").strip()
    if prev_hex:
        try:
            allowed_stale.add(parse_hex_rgb(prev_hex))
        except ValueError:
            return (None, f"invalid_prev_phase:{prev_hex}")
    valid_hexes = req.get("valid_phases", "").strip()
    if valid_hexes:
        for item in valid_hexes.split(","):
            item = item.strip()
            if not item:
                continue
            try:
                allowed_stale.add(parse_hex_rgb(item))
            except ValueError:
                return (None, f"invalid_valid_phase:{item}")
    if not has_explicit_stale and seen_phases:
        allowed_stale.update(seen_phases)
    allowed_stale.discard(phase)
    return (allowed_stale, "")


def handle_auto(
    req: dict[str, str],
    world_dir: Path,
    screenshots_dir: Path,
    artifact_dir: Path,
    frame_history: dict[str, dict],
    seen_phases: set[tuple[int, int, int]] | None = None,
) -> dict[str, str]:
    seq = req["seq"]
    vp_w = int(req.get("width", "160"))
    vp_h = int(req.get("height", "160"))
    anchor = parse_hex_rgb(req["anchor"])
    phase = parse_hex_rgb(req["phase"])
    allowed_stale, stale_err = parse_allowed_stale_phases(req, phase, seen_phases)
    if allowed_stale is None:
        return {"seq": seq, "status": "error", "method": "auto", "detail": stale_err}
    out_path = safe_scratch_path(world_dir, req.get("out", ""))
    if out_path is None:
        return {"seq": seq, "status": "error", "method": "auto", "detail": "invalid_out_path"}
    world_prefix = req.get("world_name", "")
    timeout = float(req.get("timeout", "5.0"))

    deadline = time.monotonic() + timeout
    last_err = "no_screenshot_file"

    while time.monotonic() < deadline:
        pngs: list[Path] = []
        if screenshots_dir.is_dir():
            for p in screenshots_dir.iterdir():
                if not p.is_file() or p.suffix.lower() != ".png":
                    continue
                if world_prefix and not p.name.startswith(world_prefix):
                    continue
                pngs.append(p)
            pngs.sort(key=lambda p: p.stat().st_mtime_ns)

        if len(pngs) > 1:
            artifact_dir.mkdir(parents=True, exist_ok=True)
            for idx, p in enumerate(pngs, 1):
                try:
                    (artifact_dir / f"auto_multi_seq{seq}_{idx}.png").write_bytes(p.read_bytes())
                    p.unlink()
                except OSError:
                    pass
            return {
                "seq": seq,
                "status": "error",
                "method": "auto",
                "detail": f"multiple_auto_pngs:{len(pngs)}",
            }

        if len(pngs) == 1:
            src = pngs[0]
            try:
                data = src.read_bytes()
            except OSError:
                time.sleep(0.025)
                continue
            dec_rgba = decode_png_rgba(data)
            if dec_rgba is None:
                # Keep incomplete file in place until writer finishes.
                last_err = "incomplete_png"
                time.sleep(0.025)
                continue

            w, h, rgba = dec_rgba
            rgb = rgba_to_rgb_if_opaque(rgba)

            def remove_src() -> bool:
                try:
                    src.unlink()
                except OSError:
                    return False
                return not src.exists()

            if rgb is None:
                artifact_dir.mkdir(parents=True, exist_ok=True)
                bad_out = artifact_dir / f"auto_transparent_seq{seq}.png"
                bad_out.write_bytes(data)
                remove_src()
                return {
                    "seq": seq,
                    "status": "bad_frame",
                    "method": "auto",
                    "detail": "transparent_pixel_in_auto_png",
                    "raw_path": str(bad_out),
                }

            if w != vp_w or h != vp_h:
                artifact_dir.mkdir(parents=True, exist_ok=True)
                raw_out = artifact_dir / f"auto_bad_dim_seq{seq}.png"
                raw_out.write_bytes(data)
                remove_src()
                return {
                    "seq": seq,
                    "status": "bad_dim",
                    "method": "auto",
                    "width": str(w),
                    "height": str(h),
                    "detail": f"expected_{vp_w}x{vp_h}_got_{w}x{h}",
                    "raw_path": str(raw_out),
                }

            anchor_ok = check_swatch(rgb, w, 0, 0, 8, anchor)
            gutters_ok = check_gutters(rgb, w, 0, 0, w, h, 8)
            obs_phase = is_uniform_swatch(rgb, w, w - 8, h - 8, 8)

            if not anchor_ok or not gutters_ok or obs_phase is None:
                artifact_dir.mkdir(parents=True, exist_ok=True)
                bad_out = artifact_dir / f"auto_bad_swatch_seq{seq}.png"
                bad_out.write_bytes(data)
                remove_src()
                obs_a = pixel_at(rgb, w, 2, 2)
                obs_p = pixel_at(rgb, w, w - 3, h - 3)
                return {
                    "seq": seq,
                    "status": "bad_frame",
                    "method": "auto",
                    "detail": (
                        f"anchor_ok={int(anchor_ok)} gutters_ok={int(gutters_ok)} "
                        f"uniform_phase={int(obs_phase is not None)} "
                        f"obs_anchor=#{obs_a[0]:02x}{obs_a[1]:02x}{obs_a[2]:02x} "
                        f"obs_phase=#{obs_p[0]:02x}{obs_p[1]:02x}{obs_p[2]:02x}"
                    ),
                    "raw_path": str(bad_out),
                }

            if obs_phase != phase:
                obs_hex = f"#{obs_phase[0]:02x}{obs_phase[1]:02x}{obs_phase[2]:02x}"
                if obs_phase in allowed_stale:
                    # Valid anchor, valid gutters, known prior generation swatch -> stale generation.
                    if not remove_src():
                        return {
                            "seq": seq,
                            "status": "error",
                            "method": "auto",
                            "detail": "failed_remove_stale_auto_png",
                        }
                    return {
                        "seq": seq,
                        "status": "stale",
                        "method": "auto",
                        "detail": f"phase_mismatch obs_phase={obs_hex}",
                    }
                artifact_dir.mkdir(parents=True, exist_ok=True)
                bad_out = artifact_dir / f"auto_bad_phase_seq{seq}.png"
                bad_out.write_bytes(data)
                remove_src()
                return {
                    "seq": seq,
                    "status": "bad_frame",
                    "method": "auto",
                    "detail": f"invalid_phase obs_phase={obs_hex}",
                    "raw_path": str(bad_out),
                }

            if not remove_src():
                return {
                    "seq": seq,
                    "status": "error",
                    "method": "auto",
                    "detail": "failed_remove_consumed_auto_png",
                }

            if seen_phases is not None:
                seen_phases.add(phase)
            write_atomic(out_path, data)
            frame_history[seq] = {
                "method": "auto",
                "raw_png": data,
                "crop_png": data,
                "width": w,
                "height": h,
                "crop_x": 0,
                "crop_y": 0,
                "win_w": w,
                "win_h": h,
            }
            if len(frame_history) > 32:
                oldest = next(iter(frame_history))
                frame_history.pop(oldest, None)
            return {
                "seq": seq,
                "status": "ok",
                "method": "auto",
                "width": str(w),
                "height": str(h),
                "crop_x": "0",
                "crop_y": "0",
                "win_w": str(w),
                "win_h": str(h),
            }
        time.sleep(0.025)

    return {
        "seq": seq,
        "status": "timeout",
        "method": "auto",
        "detail": last_err,
    }


def handle_x11(
    req: dict[str, str],
    world_dir: Path,
    artifact_dir: Path,
    frame_history: dict[str, dict],
    seen_phases: set[tuple[int, int, int]] | None = None,
) -> dict[str, str]:
    seq = req["seq"]
    vp_w = int(req.get("width", "160"))
    vp_h = int(req.get("height", "160"))
    anchor = parse_hex_rgb(req["anchor"])
    phase = parse_hex_rgb(req["phase"])
    allowed_stale, stale_err = parse_allowed_stale_phases(req, phase, seen_phases)
    if allowed_stale is None:
        return {"seq": seq, "status": "error", "method": "x11", "detail": stale_err}
    title = req.get("title", "")
    out_path = safe_scratch_path(world_dir, req.get("out", ""))
    if out_path is None:
        return {"seq": seq, "status": "error", "method": "x11", "detail": "invalid_out_path"}
    timeout = float(req.get("timeout", "5.0"))

    deadline = time.monotonic() + timeout
    last_frame: tuple[int, int, bytes] | None = None
    last_detail = "window_not_found"

    while time.monotonic() < deadline:
        win, win_reason = find_x11_window(title, vp_w, vp_h)
        if win is None:
            if win_reason.startswith("ambiguous_windows") or win_reason.startswith("xdotool_error"):
                return {"seq": seq, "status": "error", "method": "x11", "detail": win_reason}
            last_detail = win_reason
            time.sleep(0.04)
            continue
        wid, _win_w, _win_h = win
        frame = capture_x11_ppm(wid)
        if frame is None:
            last_detail = f"import_failed:{wid}"
            time.sleep(0.04)
            continue
        fw, fh, rgb = frame
        last_frame = frame
        loc, obs_phase, reason = find_viewport_candidate_in_rgb(
            rgb, fw, fh, vp_w, vp_h, anchor, phase, sw=8
        )
        if reason == "ambiguous_crop_matches":
            artifact_dir.mkdir(parents=True, exist_ok=True)
            raw_out = artifact_dir / f"x11_ambiguous_seq{seq}.png"
            raw_out.write_bytes(encode_png_rgb(fw, fh, rgb))
            return {
                "seq": seq,
                "status": "error",
                "method": "x11",
                "detail": "ambiguous_crop_matches",
                "raw_path": str(raw_out),
            }
        if loc is not None:
            ax, ay = loc
            if obs_phase == phase:
                cropped = crop_rgb(rgb, fw, ax, ay, vp_w, vp_h)
                crop_png = encode_png_rgb(vp_w, vp_h, cropped)
                raw_png = encode_png_rgb(fw, fh, rgb)
                if seen_phases is not None:
                    seen_phases.add(phase)
                write_atomic(out_path, crop_png)
                frame_history[seq] = {
                    "method": "x11",
                    "raw_png": raw_png,
                    "crop_png": crop_png,
                    "width": vp_w,
                    "height": vp_h,
                    "crop_x": ax,
                    "crop_y": ay,
                    "win_w": fw,
                    "win_h": fh,
                }
                if len(frame_history) > 32:
                    oldest = next(iter(frame_history))
                    frame_history.pop(oldest, None)
                return {
                    "seq": seq,
                    "status": "ok",
                    "method": "x11",
                    "width": str(vp_w),
                    "height": str(vp_h),
                    "crop_x": str(ax),
                    "crop_y": str(ay),
                    "win_w": str(fw),
                    "win_h": str(fh),
                }
            if obs_phase is not None and obs_phase in allowed_stale:
                obs_hex = f"#{obs_phase[0]:02x}{obs_phase[1]:02x}{obs_phase[2]:02x}"
                last_detail = f"stale_phase obs_phase={obs_hex}"
                time.sleep(0.04)
                continue
            artifact_dir.mkdir(parents=True, exist_ok=True)
            raw_out = artifact_dir / f"x11_bad_phase_seq{seq}.png"
            raw_out.write_bytes(encode_png_rgb(fw, fh, rgb))
            if obs_phase is None:
                obs_p = pixel_at(rgb, fw, ax + vp_w - 3, ay + vp_h - 3)
                detail = f"nonuniform_phase obs_phase=#{obs_p[0]:02x}{obs_p[1]:02x}{obs_p[2]:02x}"
            else:
                detail = f"invalid_phase obs_phase=#{obs_phase[0]:02x}{obs_phase[1]:02x}{obs_phase[2]:02x}"
            return {
                "seq": seq,
                "status": "bad_frame",
                "method": "x11",
                "detail": detail,
                "raw_path": str(raw_out),
            }
        last_detail = reason
        time.sleep(0.04)

    raw_path = ""
    if last_frame is not None:
        artifact_dir.mkdir(parents=True, exist_ok=True)
        fw, fh, rgb = last_frame
        raw_out = artifact_dir / f"diagnostic_timeout_x11_seq{seq}.png"
        raw_out.write_bytes(encode_png_rgb(fw, fh, rgb))
        raw_path = str(raw_out)
    return {
        "seq": seq,
        "status": "timeout",
        "method": "x11",
        "detail": last_detail,
        "raw_path": raw_path,
    }


def dm_rect_to_topdown(dm_x: int, dm_y: int, w: int, h: int, img_h: int) -> tuple[int, int]:
    """Convert DM lower-left (dm_x, dm_y) 1-based rect to PNG top-left 0-based (u, v)."""
    u = dm_x - 1
    v = img_h - (dm_y + h - 1)
    return (u, v)


def write_diff_images(
    crop_bytes: bytes,
    req: dict[str, str],
    artifact_dir: Path,
    tag: str,
) -> list[str]:
    """Generate expected, actual, and lossless diff PNGs preserving opacity checks."""
    saved: list[str] = []
    cmp_mode = req.get("cmp_mode", "")
    if not cmp_mode:
        return saved
    decoded = decode_png_rgba(crop_bytes)
    if decoded is None:
        return saved
    img_w, img_h, rgba = decoded
    try:
        w = int(req.get("w", "0"))
        h = int(req.get("h", "0"))
        x1 = int(req.get("x1", "0"))
        y1 = int(req.get("y1", "0"))
    except ValueError:
        return saved
    if w <= 0 or h <= 0:
        return saved

    if cmp_mode == "solid":
        exp_hex = req.get("expected_hex", "")
        if not exp_hex:
            return saved
        exp_c = parse_hex_rgb(exp_hex)
        u1, v1 = dm_rect_to_topdown(x1, y1, w, h, img_h)
        if u1 < 0 or v1 < 0 or u1 + w > img_w or v1 + h > img_h:
            return saved
        act_rgba = crop_rgba(rgba, img_w, u1, v1, w, h)
        exp_rgb = bytes(exp_c) * (w * h)
        diff_rgb = bytearray(w * h * 3)
        for p in range(w * h):
            ai = p * 4
            oi = p * 3
            r, g, b, a = act_rgba[ai], act_rgba[ai + 1], act_rgba[ai + 2], act_rgba[ai + 3]
            if a == 255 and (r, g, b) == exp_c:
                diff_rgb[oi] = r // 3
                diff_rgb[oi + 1] = g // 3
                diff_rgb[oi + 2] = b // 3
            else:
                diff_rgb[oi] = 0
                diff_rgb[oi + 1] = 255
                diff_rgb[oi + 2] = 255
        exp_p = artifact_dir / f"{tag}_expected.png"
        act_p = artifact_dir / f"{tag}_actual.png"
        dif_p = artifact_dir / f"{tag}_diff.png"
        exp_p.write_bytes(encode_png_rgb(w, h, exp_rgb))
        act_p.write_bytes(encode_png_rgb(w, h, rgba_to_rgb_lossy_vis(act_rgba)))
        dif_p.write_bytes(encode_png_rgb(w, h, bytes(diff_rgb)))
        saved.extend([str(exp_p), str(act_p), str(dif_p)])
        return saved

    if cmp_mode == "rgb_band":
        try:
            r_lo = int(req["r_lo"])
            r_hi = int(req["r_hi"])
            g_lo = int(req["g_lo"])
            g_hi = int(req["g_hi"])
            b_lo = int(req["b_lo"])
            b_hi = int(req["b_hi"])
            spread_raw = req.get("max_spread", "").strip()
            max_spread = int(spread_raw) if spread_raw else None
        except (KeyError, ValueError):
            return saved
        if max_spread is not None and max_spread < 0:
            return saved
        u1, v1 = dm_rect_to_topdown(x1, y1, w, h, img_h)
        if u1 < 0 or v1 < 0 or u1 + w > img_w or v1 + h > img_h:
            return saved
        act_rgba = crop_rgba(rgba, img_w, u1, v1, w, h)
        # If max_spread is requested, identify per-channel spread outliers across opaque pixels.
        spread_allowed: list[tuple[int, int] | None] = [None, None, None]
        spread_violated = [False, False, False]
        if max_spread is not None:
            opaque_rgb = [
                (act_rgba[p * 4], act_rgba[p * 4 + 1], act_rgba[p * 4 + 2])
                for p in range(w * h)
                if act_rgba[p * 4 + 3] == 255
            ]
            if opaque_rgb:
                for ch in range(3):
                    vals = [pix[ch] for pix in opaque_rgb]
                    if max(vals) - min(vals) > max_spread:
                        spread_violated[ch] = True
                        uniq = sorted(set(vals))
                        best_count = 0
                        best_windows: list[tuple[int, int]] = []
                        for lo in uniq:
                            hi = lo + max_spread
                            cnt = sum(1 for v in vals if lo <= v <= hi)
                            if cnt > best_count:
                                best_count = cnt
                                best_windows = [(lo, hi)]
                            elif cnt == best_count:
                                best_windows.append((lo, hi))
                        # If all best windows share a common sub-interval covering strictly > half,
                        # flag only pixels outside that majority cluster; otherwise flag all pixels.
                        inter_lo = max(lo for lo, _ in best_windows)
                        inter_hi = min(hi for _, hi in best_windows)
                        if inter_lo <= inter_hi and sum(1 for v in vals if inter_lo <= v <= inter_hi) * 2 > len(vals):
                            spread_allowed[ch] = (inter_lo, inter_hi)
                        else:
                            spread_allowed[ch] = None

        exp_c = ((r_lo + r_hi) // 2, (g_lo + g_hi) // 2, (b_lo + b_hi) // 2)
        exp_rgb = bytearray(w * h * 3)
        diff_rgb = bytearray(w * h * 3)
        for p in range(w * h):
            ai = p * 4
            oi = p * 3
            r, g, b, a = act_rgba[ai], act_rgba[ai + 1], act_rgba[ai + 2], act_rgba[ai + 3]
            in_band = a == 255 and r_lo <= r <= r_hi and g_lo <= g <= g_hi and b_lo <= b <= b_hi
            spread_ok = True
            if a == 255 and max_spread is not None:
                for ch, val in enumerate((r, g, b)):
                    if spread_violated[ch]:
                        win = spread_allowed[ch]
                        if win is None or not (win[0] <= val <= win[1]):
                            spread_ok = False
                            break
            if in_band and spread_ok:
                exp_rgb[oi] = r
                exp_rgb[oi + 1] = g
                exp_rgb[oi + 2] = b
                diff_rgb[oi] = r // 3
                diff_rgb[oi + 1] = g // 3
                diff_rgb[oi + 2] = b // 3
            else:
                er, eg, eb = exp_c
                if spread_violated[0] and spread_allowed[0] is not None:
                    er = max(r_lo, min(r_hi, (spread_allowed[0][0] + spread_allowed[0][1]) // 2))
                if spread_violated[1] and spread_allowed[1] is not None:
                    eg = max(g_lo, min(g_hi, (spread_allowed[1][0] + spread_allowed[1][1]) // 2))
                if spread_violated[2] and spread_allowed[2] is not None:
                    eb = max(b_lo, min(b_hi, (spread_allowed[2][0] + spread_allowed[2][1]) // 2))
                exp_rgb[oi] = er
                exp_rgb[oi + 1] = eg
                exp_rgb[oi + 2] = eb
                diff_rgb[oi] = 0
                diff_rgb[oi + 1] = 255
                diff_rgb[oi + 2] = 255
        exp_p = artifact_dir / f"{tag}_expected.png"
        act_p = artifact_dir / f"{tag}_actual.png"
        dif_p = artifact_dir / f"{tag}_diff.png"
        exp_p.write_bytes(encode_png_rgb(w, h, bytes(exp_rgb)))
        act_p.write_bytes(encode_png_rgb(w, h, rgba_to_rgb_lossy_vis(act_rgba)))
        dif_p.write_bytes(encode_png_rgb(w, h, bytes(diff_rgb)))
        saved.extend([str(exp_p), str(act_p), str(dif_p)])
        return saved

    if cmp_mode == "not_solid":
        forb_hex = req.get("forbidden_hex", "")
        if not forb_hex:
            return saved
        try:
            forb_c = parse_hex_rgb(forb_hex)
        except ValueError:
            return saved
        u1, v1 = dm_rect_to_topdown(x1, y1, w, h, img_h)
        if u1 < 0 or v1 < 0 or u1 + w > img_w or v1 + h > img_h:
            return saved
        act_rgba = crop_rgba(rgba, img_w, u1, v1, w, h)
        alt_c = (255 - forb_c[0], 255 - forb_c[1], 255 - forb_c[2])
        exp_rgb = bytearray(w * h * 3)
        diff_rgb = bytearray(w * h * 3)
        for p in range(w * h):
            ai = p * 4
            oi = p * 3
            r, g, b, a = act_rgba[ai], act_rgba[ai + 1], act_rgba[ai + 2], act_rgba[ai + 3]
            same = a == 255 and (r, g, b) != forb_c
            if same:
                exp_rgb[oi] = r
                exp_rgb[oi + 1] = g
                exp_rgb[oi + 2] = b
                diff_rgb[oi] = r // 3
                diff_rgb[oi + 1] = g // 3
                diff_rgb[oi + 2] = b // 3
            else:
                exp_rgb[oi : oi + 3] = bytes(alt_c)
                diff_rgb[oi] = 0
                diff_rgb[oi + 1] = 255
                diff_rgb[oi + 2] = 255
        exp_p = artifact_dir / f"{tag}_expected.png"
        act_p = artifact_dir / f"{tag}_actual.png"
        dif_p = artifact_dir / f"{tag}_diff.png"
        exp_p.write_bytes(encode_png_rgb(w, h, bytes(exp_rgb)))
        act_p.write_bytes(encode_png_rgb(w, h, rgba_to_rgb_lossy_vis(act_rgba)))
        dif_p.write_bytes(encode_png_rgb(w, h, bytes(diff_rgb)))
        saved.extend([str(exp_p), str(act_p), str(dif_p)])
        return saved

    if cmp_mode == "ring_solid":
        exp_hex = req.get("expected_hex", "")
        if not exp_hex:
            return saved
        try:
            exp_c = parse_hex_rgb(exp_hex)
            border = int(req.get("border", "1"))
        except ValueError:
            return saved
        if border <= 0:
            return saved
        if x1 < 1 or y1 < 1 or x1 + w - 1 > img_w or y1 + h - 1 > img_h:
            return saved
        # Match nt_region_ring_solid: compare the visible outside perimeter around
        # (x1..x1+w-1, y1..y1+h-1), clipped to the viewport and excluding corner swatches.
        cx1 = max(1, x1 - border)
        cx2 = min(img_w, x1 + w - 1 + border)
        cy1 = max(1, y1 - border)
        cy2 = min(img_h, y1 + h - 1 + border)
        cw = cx2 - cx1 + 1
        ch = cy2 - cy1 + 1
        if cw <= 0 or ch <= 0:
            return saved
        u1, v1 = dm_rect_to_topdown(cx1, cy1, cw, ch, img_h)
        if u1 < 0 or v1 < 0 or u1 + cw > img_w or v1 + ch > img_h:
            return saved
        act_rgba = crop_rgba(rgba, img_w, u1, v1, cw, ch)
        exp_rgb = bytearray(cw * ch * 3)
        diff_rgb = bytearray(cw * ch * 3)
        for py in range(ch):
            dm_y = cy2 - py
            for px in range(cw):
                dm_x = cx1 + px
                p = py * cw + px
                ai = p * 4
                oi = p * 3
                r, g, b, a = act_rgba[ai], act_rgba[ai + 1], act_rgba[ai + 2], act_rgba[ai + 3]
                in_inner = (x1 <= dm_x <= x1 + w - 1) and (y1 <= dm_y <= y1 + h - 1)
                in_swatch = (
                    (1 <= dm_x <= 8 and img_h - 7 <= dm_y <= img_h)
                    or (img_w - 7 <= dm_x <= img_w and 1 <= dm_y <= 8)
                )
                on_ring = (not in_inner) and (not in_swatch)
                if on_ring:
                    exp_rgb[oi : oi + 3] = bytes(exp_c)
                    same = a == 255 and (r, g, b) == exp_c
                else:
                    exp_rgb[oi] = r
                    exp_rgb[oi + 1] = g
                    exp_rgb[oi + 2] = b
                    same = True
                if same:
                    diff_rgb[oi] = r // 3
                    diff_rgb[oi + 1] = g // 3
                    diff_rgb[oi + 2] = b // 3
                else:
                    diff_rgb[oi] = 0
                    diff_rgb[oi + 1] = 255
                    diff_rgb[oi + 2] = 255
        exp_p = artifact_dir / f"{tag}_expected.png"
        act_p = artifact_dir / f"{tag}_actual.png"
        dif_p = artifact_dir / f"{tag}_diff.png"
        exp_p.write_bytes(encode_png_rgb(cw, ch, bytes(exp_rgb)))
        act_p.write_bytes(encode_png_rgb(cw, ch, rgba_to_rgb_lossy_vis(act_rgba)))
        dif_p.write_bytes(encode_png_rgb(cw, ch, bytes(diff_rgb)))
        saved.extend([str(exp_p), str(act_p), str(dif_p)])
        return saved

    if cmp_mode in ("regions_match", "red_mask", "strip_tol"):
        try:
            x2 = int(req.get("x2", "0"))
            y2 = int(req.get("y2", "0"))
        except ValueError:
            return saved
        u1, v1 = dm_rect_to_topdown(x1, y1, w, h, img_h)
        u2, v2 = dm_rect_to_topdown(x2, y2, w, h, img_h)
        if (
            u1 < 0
            or v1 < 0
            or u2 < 0
            or v2 < 0
            or u1 + w > img_w
            or u2 + w > img_w
            or v1 + h > img_h
            or v2 + h > img_h
        ):
            return saved
        exp_rgba = crop_rgba(rgba, img_w, u1, v1, w, h)
        act_rgba = crop_rgba(rgba, img_w, u2, v2, w, h)
        diff_rgb = bytearray(w * h * 3)
        red_hi = int(req.get("red_hi", "180"))
        red_lo = int(req.get("red_lo", "30"))
        tol = int(req.get("tol", "0"))
        for p in range(w * h):
            ai = p * 4
            oi = p * 3
            p1 = (exp_rgba[ai], exp_rgba[ai + 1], exp_rgba[ai + 2], exp_rgba[ai + 3])
            p2 = (act_rgba[ai], act_rgba[ai + 1], act_rgba[ai + 2], act_rgba[ai + 3])
            if p1[3] != 255 or p2[3] != 255:
                same = False
            elif cmp_mode == "regions_match":
                same = p1[:3] == p2[:3]
            elif cmp_mode == "strip_tol":
                same = (
                    abs(p1[0] - p2[0]) <= tol
                    and abs(p1[1] - p2[1]) <= tol
                    and abs(p1[2] - p2[2]) <= tol
                )
            else:
                b1 = 1 if p1[0] >= red_hi else (0 if p1[0] <= red_lo else -1)
                b2 = 1 if p2[0] >= red_hi else (0 if p2[0] <= red_lo else -1)
                same = b1 >= 0 and b2 >= 0 and b1 == b2
            if same:
                diff_rgb[oi] = p2[0] // 3
                diff_rgb[oi + 1] = p2[1] // 3
                diff_rgb[oi + 2] = p2[2] // 3
            else:
                diff_rgb[oi] = 0
                diff_rgb[oi + 1] = 255
                diff_rgb[oi + 2] = 255
        exp_p = artifact_dir / f"{tag}_expected.png"
        act_p = artifact_dir / f"{tag}_actual.png"
        dif_p = artifact_dir / f"{tag}_diff.png"
        exp_p.write_bytes(encode_png_rgb(w, h, rgba_to_rgb_lossy_vis(exp_rgba)))
        act_p.write_bytes(encode_png_rgb(w, h, rgba_to_rgb_lossy_vis(act_rgba)))
        dif_p.write_bytes(encode_png_rgb(w, h, bytes(diff_rgb)))
        saved.extend([str(exp_p), str(act_p), str(dif_p)])
    return saved


def handle_save_artifact(
    req: dict[str, str],
    world_dir: Path,
    artifact_dir: Path,
    frame_history: dict[str, dict],
) -> dict[str, str]:
    seq = req["seq"]
    fail_seq = req.get("fail_seq", "").strip()
    allow_no_frame = req.get("allow_no_frame", "0").strip() == "1"
    cmp_mode = req.get("cmp_mode", "").strip()
    tag = req.get("tag", f"fail_{seq}").replace("/", "_").replace(" ", "_")
    artifact_dir.mkdir(parents=True, exist_ok=True)
    saved: list[str] = []

    rec = frame_history.get(fail_seq) if fail_seq else None
    crop_bytes: bytes | None = None
    frame_present = 0
    cmp_present = 0

    if rec is not None:
        frame_present = 1
        crop_bytes = rec["crop_png"]
        dst_crop = artifact_dir / f"{tag}_crop.png"
        dst_crop.write_bytes(crop_bytes)
        saved.append(str(dst_crop))
        dst_raw = artifact_dir / f"{tag}_raw.png"
        dst_raw.write_bytes(rec["raw_png"])
        saved.append(str(dst_raw))

    if crop_bytes is not None and cmp_mode:
        diff_saved = write_diff_images(crop_bytes, req, artifact_dir, tag)
        saved.extend(diff_saved)
        if len(diff_saved) == 3:
            cmp_present = 1

    error_detail = ""
    if fail_seq and not frame_present:
        error_detail = f"missing_frame_for_seq:{fail_seq}"
    elif not fail_seq and not allow_no_frame:
        error_detail = "missing_fail_seq"
    elif not allow_no_frame and not cmp_mode:
        error_detail = "missing_cmp_mode"
    elif cmp_mode and not cmp_present:
        error_detail = f"missing_cmp_outputs:{cmp_mode}"

    meta_path = artifact_dir / f"{tag}_meta.txt"
    meta_lines = [f"{k}={v}" for k, v in sorted(req.items())]
    meta_lines.append(f"frame_present={frame_present}")
    meta_lines.append(f"cmp_present={cmp_present}")
    if error_detail:
        meta_lines.append(f"error_detail={error_detail}")
    if rec is not None:
        meta_lines.append(f"recorded_crop_x={rec['crop_x']}")
        meta_lines.append(f"recorded_crop_y={rec['crop_y']}")
        meta_lines.append(f"recorded_win_w={rec['win_w']}")
        meta_lines.append(f"recorded_win_h={rec['win_h']}")
    meta_path.write_text("\n".join(meta_lines) + "\n", encoding="utf-8")
    saved.append(str(meta_path))

    if error_detail:
        return {
            "seq": seq,
            "status": "error",
            "method": "save_artifact",
            "detail": error_detail,
            "frame_present": str(frame_present),
            "cmp_present": str(cmp_present),
            "saved": ",".join(saved),
        }

    return {
        "seq": seq,
        "status": "ok",
        "method": "save_artifact",
        "frame_present": str(frame_present),
        "cmp_present": str(cmp_present),
        "saved": ",".join(saved),
    }


def clear_screenshots_dir(screenshots_dir: Path, prefix_dir: Path | None) -> tuple[bool, str]:
    if not verify_private_screenshots_dir(screenshots_dir, prefix_dir):
        return (False, "unsafe_screenshots_dir")
    if not screenshots_dir.is_dir():
        return (True, "ok")
    for p in list(screenshots_dir.iterdir()):
        if p.is_file() and p.suffix.lower() == ".png":
            try:
                p.unlink()
            except OSError as exc:
                return (False, f"unlink_failed:{p.name}:{exc}")
            if p.exists():
                return (False, f"file_remained:{p.name}")
    return (True, "ok")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--world-dir", type=Path, required=True)
    parser.add_argument("--screenshots-dir", type=Path, required=True)
    parser.add_argument("--artifact-dir", type=Path, required=True)
    parser.add_argument("--prefix-dir", type=Path, required=True)
    parser.add_argument("--stop-file", type=Path, default=None)
    args = parser.parse_args()

    ok_init, init_detail = clear_screenshots_dir(args.screenshots_dir, args.prefix_dir)
    if not ok_init:
        print(f"ERROR: screenshots-dir safety check failed: {init_detail}", file=sys.stderr)
        return 2

    last_seq_num = 0
    frame_history: dict[str, dict] = {}
    seen_phases: set[tuple[int, int, int]] = set()

    while True:
        if args.stop_file and args.stop_file.exists():
            return 0
        try:
            req_files = sorted(args.world_dir.glob("capture-req-*.txt"))
        except OSError:
            req_files = []
        for req_path in req_files:
            try:
                raw_text = req_path.read_text(encoding="utf-8", errors="replace")
            except OSError:
                continue
            req = parse_terminated_kv(raw_text)
            if req is None:
                continue
            seq = req.get("seq", "")
            if not seq.isdigit() or req_path.name != f"capture-req-{seq}.txt":
                continue
            try:
                req_path.unlink()
            except OSError:
                pass
            seq_num = int(seq)
            if seq_num <= last_seq_num:
                continue
            last_seq_num = seq_num

            mode = req.get("mode", "")
            if mode == "stop":
                write_ack(args.world_dir, seq, {"seq": seq, "status": "ok", "method": "stop"})
                return 0
            elif mode == "clear":
                ok, detail = clear_screenshots_dir(args.screenshots_dir, args.prefix_dir)
                write_ack(
                    args.world_dir,
                    seq,
                    {
                        "seq": seq,
                        "status": "ok" if ok else "error",
                        "method": "clear",
                        "detail": detail,
                    },
                )
            elif mode == "auto":
                ack = handle_auto(
                    req,
                    args.world_dir,
                    args.screenshots_dir,
                    args.artifact_dir,
                    frame_history,
                    seen_phases,
                )
                write_ack(args.world_dir, seq, ack)
            elif mode == "x11":
                ack = handle_x11(
                    req,
                    args.world_dir,
                    args.artifact_dir,
                    frame_history,
                    seen_phases,
                )
                write_ack(args.world_dir, seq, ack)
            elif mode == "save_artifact":
                ack = handle_save_artifact(req, args.world_dir, args.artifact_dir, frame_history)
                write_ack(args.world_dir, seq, ack)
            else:
                write_ack(
                    args.world_dir,
                    seq,
                    {"seq": seq, "status": "error", "method": mode, "detail": f"unknown_mode:{mode}"},
                )
        time.sleep(0.02)


if __name__ == "__main__":
    raise SystemExit(main())
