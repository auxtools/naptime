#!/usr/bin/env python3
"""Offline unit tests for capture_bridge.py protocol, generation markers, and failure-artifact evidence."""

from __future__ import annotations

import tempfile
import unittest
from pathlib import Path

try:
    from client import capture_bridge
except ImportError:
    import capture_bridge


def _solid_png(w: int, h: int, rgb: tuple[int, int, int]) -> bytes:
    return capture_bridge.encode_png_rgb(w, h, bytes(rgb) * (w * h))


def _scene_png(
    anchor_rgb: tuple[int, int, int] = (255, 0, 255),
    phase_rgb: tuple[int, int, int] | None = (0, 255, 128),
) -> bytes:
    w = h = 160
    rgb = bytearray(w * h * 3)
    for y in range(8):
        for x in range(8):
            idx = (y * w + x) * 3
            rgb[idx : idx + 3] = bytes(anchor_rgb)
    if phase_rgb is not None:
        for y in range(h - 8, h):
            for x in range(w - 8, w):
                idx = (y * w + x) * 3
                rgb[idx : idx + 3] = bytes(phase_rgb)
    return capture_bridge.encode_png_rgb(w, h, bytes(rgb))


class CaptureBridgeProtocolTests(unittest.TestCase):
    def test_parse_terminated_kv_accepts_exact_end_1(self) -> None:
        raw = "seq=7\nmode=clear\nEND=1\n"
        parsed = capture_bridge.parse_terminated_kv(raw)
        self.assertEqual(parsed, {"seq": "7", "mode": "clear"})

    def test_parse_terminated_kv_accepts_crlf(self) -> None:
        raw = "seq=2\r\nmode=stop\r\nEND=1\r\n"
        parsed = capture_bridge.parse_terminated_kv(raw)
        self.assertEqual(parsed, {"seq": "2", "mode": "stop"})

    def test_parse_terminated_kv_rejects_end_10(self) -> None:
        raw = "seq=7\nmode=clear\nEND=10\n"
        self.assertIsNone(capture_bridge.parse_terminated_kv(raw))

    def test_parse_terminated_kv_rejects_trailing_fields_after_end_1(self) -> None:
        raw = "seq=7\nmode=clear\nEND=1\nextra=stale\n"
        self.assertIsNone(capture_bridge.parse_terminated_kv(raw))

    def test_parse_terminated_kv_rejects_embedded_end_and_second_end(self) -> None:
        raw = "seq=7\nEND=1\nmode=clear\nEND=1\n"
        self.assertIsNone(capture_bridge.parse_terminated_kv(raw))

    def test_parse_terminated_kv_rejects_missing_trailing_newline(self) -> None:
        raw = "seq=7\nmode=clear\nEND=1"
        self.assertIsNone(capture_bridge.parse_terminated_kv(raw))


class CaptureBridgeAutoGenerationTests(unittest.TestCase):
    def test_auto_valid_prior_generation_returns_stale_and_clears_file(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            world_dir = root / "world"
            shots_dir = root / "shots"
            art_dir = root / "artifacts"
            world_dir.mkdir()
            shots_dir.mkdir()
            shot = shots_dir / "scene.png"
            shot.write_bytes(_scene_png(phase_rgb=(128, 0, 255)))  # #8000ff prior valid generation
            req = {
                "seq": "4",
                "phase": "#00ff80",
                "prev_phase": "#8000ff",
                "anchor": "#ff00ff",
                "out": "cap_4_1.png",
                "timeout": "1",
            }
            ack = capture_bridge.handle_auto(req, world_dir, shots_dir, art_dir, {})
            self.assertEqual(ack["status"], "stale")
            self.assertIn("obs_phase=#8000ff", ack["detail"])
            self.assertFalse(shot.exists())
            self.assertFalse(art_dir.exists())

    def test_auto_absent_black_generation_marker_rejected_as_bad_frame_and_preserved(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            world_dir = root / "world"
            shots_dir = root / "shots"
            art_dir = root / "artifacts"
            world_dir.mkdir()
            shots_dir.mkdir()
            png = _scene_png(phase_rgb=None)  # #000000 where phase swatch should be
            shot = shots_dir / "scene.png"
            shot.write_bytes(png)
            req = {
                "seq": "4",
                "phase": "#00ff80",
                "prev_phase": "#8000ff",
                "anchor": "#ff00ff",
                "out": "cap_4_1.png",
                "timeout": "1",
            }
            ack = capture_bridge.handle_auto(req, world_dir, shots_dir, art_dir, {})
            self.assertEqual(ack["status"], "bad_frame")
            self.assertIn("invalid_phase obs_phase=#000000", ack["detail"])
            self.assertFalse(shot.exists())
            saved_raw = Path(ack["raw_path"])
            self.assertTrue(saved_raw.is_file())
            self.assertEqual(saved_raw.read_bytes(), png)

    def test_auto_absent_black_marker_without_prev_phase_also_rejected(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            world_dir = root / "world"
            shots_dir = root / "shots"
            art_dir = root / "artifacts"
            world_dir.mkdir()
            shots_dir.mkdir()
            png = _scene_png(phase_rgb=None)
            (shots_dir / "scene.png").write_bytes(png)
            req = {
                "seq": "4",
                "phase": "#00ff80",
                "anchor": "#ff00ff",
                "out": "cap_4_1.png",
                "timeout": "1",
            }
            ack = capture_bridge.handle_auto(req, world_dir, shots_dir, art_dir, {})
            self.assertEqual(ack["status"], "bad_frame")
            self.assertTrue(Path(ack["raw_path"]).is_file())


class CaptureBridgeSaveArtifactTests(unittest.TestCase):
    def test_save_with_fail_seq_and_empty_history_rejects_ok(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            world_dir = root / "world"
            art_dir = root / "artifacts"
            world_dir.mkdir()
            req = {
                "seq": "4",
                "mode": "save_artifact",
                "tag": "missing_frame",
                "fail_seq": "3",
                "allow_no_frame": "0",
                "cmp_mode": "solid",
                "x1": "1",
                "y1": "1",
                "w": "4",
                "h": "4",
                "expected_hex": "#ffffff",
            }
            ack = capture_bridge.handle_save_artifact(req, world_dir, art_dir, {})
            self.assertEqual(ack["status"], "error")
            self.assertEqual(ack["frame_present"], "0")
            self.assertEqual(ack["cmp_present"], "0")
            self.assertIn("missing_frame_for_seq:3", ack["detail"])

    def test_save_rejects_mismatched_scratch_src_when_history_missing(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            world_dir = root / "world"
            art_dir = root / "artifacts"
            world_dir.mkdir()
            png = _solid_png(160, 160, (255, 0, 0))
            (world_dir / "cap_4_1.png").write_bytes(png)
            req = {
                "seq": "6",
                "mode": "save_artifact",
                "tag": "wrong",
                "fail_seq": "5",
                "src": "cap_4_1.png",
                "allow_no_frame": "0",
                "cmp_mode": "solid",
                "x1": "1",
                "y1": "1",
                "w": "1",
                "h": "1",
                "expected_hex": "#ffffff",
            }
            ack = capture_bridge.handle_save_artifact(req, world_dir, art_dir, {})
            self.assertEqual(ack["status"], "error")
            self.assertEqual(ack["frame_present"], "0")
            self.assertEqual(ack["cmp_present"], "0")
            self.assertEqual(ack["detail"], "missing_frame_for_seq:5")
            self.assertFalse((art_dir / "wrong_crop.png").exists())

    def test_save_rejects_missing_cmp_mode_on_normal_visual_failure(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            world_dir = root / "world"
            art_dir = root / "artifacts"
            world_dir.mkdir()
            png = _solid_png(160, 160, (255, 0, 0))
            history = {
                "3": {
                    "crop_png": png,
                    "raw_png": png,
                    "crop_x": 0,
                    "crop_y": 0,
                    "win_w": 160,
                    "win_h": 160,
                }
            }
            req = {
                "seq": "5",
                "mode": "save_artifact",
                "tag": "no_cmp",
                "fail_seq": "3",
                "allow_no_frame": "0",
            }
            ack = capture_bridge.handle_save_artifact(req, world_dir, art_dir, history)
            self.assertEqual(ack["status"], "error")
            self.assertEqual(ack["frame_present"], "1")
            self.assertEqual(ack["cmp_present"], "0")
            self.assertEqual(ack["detail"], "missing_cmp_mode")

    def test_save_without_fail_seq_and_without_allow_no_frame_rejects_ok(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            world_dir = root / "world"
            art_dir = root / "artifacts"
            world_dir.mkdir()
            req = {
                "seq": "5",
                "mode": "save_artifact",
                "tag": "no_seq",
                "fail_seq": "",
                "allow_no_frame": "0",
            }
            ack = capture_bridge.handle_save_artifact(req, world_dir, art_dir, {})
            self.assertEqual(ack["status"], "error")
            self.assertEqual(ack["detail"], "missing_fail_seq")

    def test_save_explicit_capture_error_allows_no_frame(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            world_dir = root / "world"
            art_dir = root / "artifacts"
            world_dir.mkdir()
            req = {
                "seq": "6",
                "mode": "save_artifact",
                "tag": "cap_err",
                "fail_seq": "",
                "allow_no_frame": "1",
                "detail": "capture_error:timeout",
            }
            ack = capture_bridge.handle_save_artifact(req, world_dir, art_dir, {})
            self.assertEqual(ack["status"], "ok")
            self.assertEqual(ack["frame_present"], "0")
            self.assertEqual(ack["cmp_present"], "0")
            self.assertTrue((art_dir / "cap_err_meta.txt").is_file())

    def test_save_rejects_bad_cmp_params_when_cmp_mode_requested(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            world_dir = root / "world"
            art_dir = root / "artifacts"
            world_dir.mkdir()
            png = _solid_png(160, 160, (255, 0, 0))
            history = {
                "3": {
                    "crop_png": png,
                    "raw_png": png,
                    "crop_x": 0,
                    "crop_y": 0,
                    "win_w": 160,
                    "win_h": 160,
                }
            }
            req = {
                "seq": "7",
                "mode": "save_artifact",
                "tag": "bad_cmp",
                "fail_seq": "3",
                "allow_no_frame": "0",
                "cmp_mode": "red_mask",
                "x1": "1",
                "y1": "1",
                "x2": "999",
                "y2": "999",
                "w": "8",
                "h": "8",
            }
            ack = capture_bridge.handle_save_artifact(req, world_dir, art_dir, history)
            self.assertEqual(ack["status"], "error")
            self.assertEqual(ack["frame_present"], "1")
            self.assertEqual(ack["cmp_present"], "0")
            self.assertEqual(ack["detail"], "missing_cmp_outputs:red_mask")

    def test_save_succeeds_with_frame_and_red_mask_outputs(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            world_dir = root / "world"
            art_dir = root / "artifacts"
            world_dir.mkdir()
            png = _solid_png(160, 160, (255, 0, 0))
            history = {
                "3": {
                    "crop_png": png,
                    "raw_png": png,
                    "crop_x": 0,
                    "crop_y": 0,
                    "win_w": 160,
                    "win_h": 160,
                }
            }
            req = {
                "seq": "8",
                "mode": "save_artifact",
                "tag": "settled_fail",
                "fail_seq": "3",
                "allow_no_frame": "0",
                "cmp_mode": "red_mask",
                "x1": "65",
                "y1": "139",
                "x2": "65",
                "y2": "77",
                "w": "8",
                "h": "8",
                "red_hi": "180",
                "red_lo": "30",
            }
            ack = capture_bridge.handle_save_artifact(req, world_dir, art_dir, history)
            self.assertEqual(ack["status"], "ok")
            self.assertEqual(ack["frame_present"], "1")
            self.assertEqual(ack["cmp_present"], "1")
            for suffix in ("crop.png", "raw.png", "expected.png", "actual.png", "diff.png", "meta.txt"):
                self.assertTrue((art_dir / f"settled_fail_{suffix}").is_file(), suffix)

    def test_save_succeeds_with_rgb_band_and_ring_solid_outputs(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            world_dir = root / "world"
            art_dir = root / "artifacts"
            world_dir.mkdir()
            png = _scene_png()
            history = {
                "9": {
                    "crop_png": png,
                    "raw_png": png,
                    "crop_x": 0,
                    "crop_y": 0,
                    "win_w": 160,
                    "win_h": 160,
                }
            }
            band_req = {
                "seq": "10",
                "mode": "save_artifact",
                "tag": "settled_white",
                "fail_seq": "9",
                "allow_no_frame": "0",
                "cmp_mode": "rgb_band",
                "x1": "80",
                "y1": "52",
                "w": "1",
                "h": "1",
                "r_lo": "245",
                "r_hi": "255",
                "g_lo": "245",
                "g_hi": "255",
                "b_lo": "245",
                "b_hi": "255",
            }
            ack_band = capture_bridge.handle_save_artifact(band_req, world_dir, art_dir, history)
            self.assertEqual(ack_band["status"], "ok")
            self.assertEqual(ack_band["frame_present"], "1")
            self.assertEqual(ack_band["cmp_present"], "1")
            for suffix in ("crop.png", "raw.png", "expected.png", "actual.png", "diff.png", "meta.txt"):
                self.assertTrue((art_dir / f"settled_white_{suffix}").is_file(), suffix)

            ring_req = {
                "seq": "11",
                "mode": "save_artifact",
                "tag": "ref_ring",
                "fail_seq": "9",
                "allow_no_frame": "0",
                "cmp_mode": "ring_solid",
                "x1": "1",
                "y1": "65",
                "w": "32",
                "h": "32",
                "expected_hex": "#000000",
            }
            ack_ring = capture_bridge.handle_save_artifact(ring_req, world_dir, art_dir, history)
            self.assertEqual(ack_ring["status"], "ok")
            self.assertEqual(ack_ring["frame_present"], "1")
            self.assertEqual(ack_ring["cmp_present"], "1")
            for suffix in ("crop.png", "raw.png", "expected.png", "actual.png", "diff.png", "meta.txt"):
                self.assertTrue((art_dir / f"ref_ring_{suffix}").is_file(), suffix)


if __name__ == "__main__":
    unittest.main()
