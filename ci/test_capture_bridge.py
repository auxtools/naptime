#!/usr/bin/env python3
"""Offline unit tests for capture_bridge.py protocol, generation markers, and failure-artifact evidence."""

from __future__ import annotations

import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

try:
    from client import capture_bridge
except ImportError:
    import capture_bridge


def _solid_png(w: int, h: int, rgb: tuple[int, int, int]) -> bytes:
    return capture_bridge.encode_png_rgb(w, h, bytes(rgb) * (w * h))


def _scene_png(
    anchor_rgb: tuple[int, int, int] = (255, 0, 255),
    phase_rgb: tuple[int, int, int] | None = (0, 255, 128),
    dm_pixels: dict[tuple[int, int], tuple[int, int, int]] | None = None,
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
    if dm_pixels:
        for (dm_x, dm_y), color in dm_pixels.items():
            u = dm_x - 1
            v = h - dm_y
            idx = (v * w + u) * 3
            rgb[idx : idx + 3] = bytes(color)
    return capture_bridge.encode_png_rgb(w, h, bytes(rgb))


def _count_cyan_diff_pixels(png_path: Path) -> int:
    decoded = capture_bridge.decode_png_rgba(png_path.read_bytes())
    assert decoded is not None
    w, h, rgba = decoded
    count = 0
    for p in range(w * h):
        i = p * 4
        if (rgba[i], rgba[i + 1], rgba[i + 2]) == (0, 255, 255):
            count += 1
    return count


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


class CaptureBridgeX11GenerationTests(unittest.TestCase):
    def test_x11_retries_prior_generation_but_rejects_invalid_markers_on_first_grab(self) -> None:
        def _scene_rgb(phase_rgb: tuple[int, int, int]) -> bytes:
            png = _scene_png(phase_rgb=phase_rgb)
            dec = capture_bridge.decode_png_rgb(png)
            assert dec is not None
            return dec[2]

        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            world_dir = root / "world"
            world_dir.mkdir()

            # 1. Valid prior generation (#00ff80) retries and accepts the second grab (#8000ff)
            art_stale = root / "art_stale"
            history_stale: dict[str, dict] = {}
            req_stale = {
                "seq": "1",
                "title": "test",
                "width": "160",
                "height": "160",
                "anchor": "#ff00ff",
                "phase": "#8000ff",
                "prev_phase": "#00ff80",
                "out": "cap_1_1.png",
                "timeout": "1",
            }
            frames_stale = [(160, 160, _scene_rgb((0, 255, 128))), (160, 160, _scene_rgb((128, 0, 255)))]
            with patch.object(capture_bridge, "find_x11_window", return_value=(("1", 160, 160), "ok")), patch.object(
                capture_bridge, "capture_x11_ppm", side_effect=frames_stale
            ) as grab_stale:
                ack_stale = capture_bridge.handle_x11(req_stale, world_dir, art_stale, history_stale)
            self.assertEqual(ack_stale["status"], "ok")
            self.assertEqual(grab_stale.call_count, 2)
            self.assertFalse(art_stale.exists())
            self.assertEqual(
                history_stale["1"]["raw_png"],
                capture_bridge.encode_png_rgb(*frames_stale[1]),
            )

            # 2. Impossible markers (#000000 and #abcdef) return bad_frame on grab 1 and preserve raw PNG
            for seq, label, bad_rgb, exp_hex in (
                ("2", "black", (0, 0, 0), "#000000"),
                ("3", "bogus", (0xAB, 0xCD, 0xEF), "#abcdef"),
            ):
                art_bad = root / f"art_{label}"
                history_bad: dict[str, dict] = {}
                req_bad = {
                    "seq": seq,
                    "title": "test",
                    "width": "160",
                    "height": "160",
                    "anchor": "#ff00ff",
                    "phase": "#8000ff",
                    "prev_phase": "#00ff80",
                    "out": f"cap_{seq}_1.png",
                    "timeout": "1",
                }
                frames_bad = [(160, 160, _scene_rgb(bad_rgb)), (160, 160, _scene_rgb((128, 0, 255)))]
                with patch.object(
                    capture_bridge, "find_x11_window", return_value=(("1", 160, 160), "ok")
                ), patch.object(
                    capture_bridge, "capture_x11_ppm", side_effect=frames_bad
                ) as grab_bad:
                    ack_bad = capture_bridge.handle_x11(req_bad, world_dir, art_bad, history_bad)
                self.assertEqual(ack_bad["status"], "bad_frame")
                self.assertIn(f"invalid_phase obs_phase={exp_hex}", ack_bad["detail"])
                self.assertEqual(grab_bad.call_count, 1)
                self.assertNotIn(seq, history_bad)
                retained = list(art_bad.glob("*.png"))
                self.assertEqual(len(retained), 1)
                self.assertEqual(retained[0], Path(ack_bad["raw_path"]))
                self.assertEqual(retained[0].read_bytes(), capture_bridge.encode_png_rgb(*frames_bad[0]))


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

    def test_ring_solid_outside_perimeter_marks_clipped_and_hud_fault_pixels(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            world_dir = root / "world"
            art_dir = root / "artifacts"
            world_dir.mkdir()

            cases = [
                # Clipped left-edge ring around (1,65,32,32): (33,65) is on the outside perimeter
                ("clipped_ring", (1, 65, 32, 32), (33, 65), (33, 34)),
                # HUD ring around (66,140,6,6): (72,140) is on the outside perimeter
                ("hud_ring", (66, 140, 6, 6), (72, 140), (8, 8)),
            ]
            for label, (x1, y1, w, h), fault_pt, exp_dim in cases:
                ctrl_png = _scene_png()
                fault_png = _scene_png(dm_pixels={fault_pt: (255, 0, 0)})
                for variant, png in (("control", ctrl_png), ("fault", fault_png)):
                    history = {
                        "1": {
                            "crop_png": png,
                            "raw_png": png,
                            "crop_x": 0,
                            "crop_y": 0,
                            "win_w": 160,
                            "win_h": 160,
                        }
                    }
                    req = {
                        "seq": "2",
                        "mode": "save_artifact",
                        "tag": f"{label}_{variant}",
                        "fail_seq": "1",
                        "allow_no_frame": "0",
                        "cmp_mode": "ring_solid",
                        "x1": str(x1),
                        "y1": str(y1),
                        "w": str(w),
                        "h": str(h),
                        "expected_hex": "#000000",
                    }
                    ack = capture_bridge.handle_save_artifact(req, world_dir, art_dir, history)
                    self.assertEqual(ack["status"], "ok")
                    self.assertEqual(ack["cmp_present"], "1")

                ctrl_diff = art_dir / f"{label}_control_diff.png"
                fault_diff = art_dir / f"{label}_fault_diff.png"
                ctrl_act = art_dir / f"{label}_control_actual.png"
                fault_act = art_dir / f"{label}_fault_actual.png"
                dec = capture_bridge.decode_png_rgba(fault_diff.read_bytes())
                self.assertIsNotNone(dec)
                self.assertEqual((dec[0], dec[1]), exp_dim)
                self.assertNotEqual(ctrl_act.read_bytes(), fault_act.read_bytes())
                self.assertNotEqual(ctrl_diff.read_bytes(), fault_diff.read_bytes())
                self.assertEqual(_count_cyan_diff_pixels(ctrl_diff), 0)
                self.assertEqual(_count_cyan_diff_pixels(fault_diff), 1)

    def test_core_edge_and_exterior_faults_mark_exact_diff_pixels(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            world_dir = root / "world"
            art_dir = root / "artifacts"
            world_dir.mkdir()

            # Edge point (42,80) beside core (43,75): valid blue outline vs failing white
            edge_ctrl = _scene_png(dm_pixels={(42, 80): (0, 0, 255)})
            edge_fault = _scene_png(dm_pixels={(42, 80): (255, 255, 255)})
            for variant, png in (("control", edge_ctrl), ("fault", edge_fault)):
                history = {
                    "1": {
                        "crop_png": png,
                        "raw_png": png,
                        "crop_x": 0,
                        "crop_y": 0,
                        "win_w": 160,
                        "win_h": 160,
                    }
                }
                req = {
                    "seq": "2",
                    "mode": "save_artifact",
                    "tag": f"edge_{variant}",
                    "fail_seq": "1",
                    "allow_no_frame": "0",
                    "cmp_mode": "not_solid",
                    "x1": "42",
                    "y1": "80",
                    "w": "1",
                    "h": "1",
                    "forbidden_hex": "#ffffff",
                }
                ack = capture_bridge.handle_save_artifact(req, world_dir, art_dir, history)
                self.assertEqual(ack["status"], "ok")
                self.assertEqual(ack["cmp_present"], "1")
            self.assertNotEqual(
                (art_dir / "edge_control_actual.png").read_bytes(),
                (art_dir / "edge_fault_actual.png").read_bytes(),
            )
            self.assertNotEqual(
                (art_dir / "edge_control_diff.png").read_bytes(),
                (art_dir / "edge_fault_diff.png").read_bytes(),
            )
            self.assertEqual(_count_cyan_diff_pixels(art_dir / "edge_control_diff.png"), 0)
            self.assertEqual(_count_cyan_diff_pixels(art_dir / "edge_fault_diff.png"), 1)

            # Exterior line (38,77,1,8) beside core (43,75): black control vs red fault at (38,77)
            ext_ctrl = _scene_png()
            ext_fault = _scene_png(dm_pixels={(38, 77): (255, 0, 0)})
            for variant, png in (("control", ext_ctrl), ("fault", ext_fault)):
                history = {
                    "1": {
                        "crop_png": png,
                        "raw_png": png,
                        "crop_x": 0,
                        "crop_y": 0,
                        "win_w": 160,
                        "win_h": 160,
                    }
                }
                req = {
                    "seq": "3",
                    "mode": "save_artifact",
                    "tag": f"ext_{variant}",
                    "fail_seq": "1",
                    "allow_no_frame": "0",
                    "cmp_mode": "solid",
                    "x1": "38",
                    "y1": "77",
                    "w": "1",
                    "h": "8",
                    "expected_hex": "#000000",
                }
                ack = capture_bridge.handle_save_artifact(req, world_dir, art_dir, history)
                self.assertEqual(ack["status"], "ok")
                self.assertEqual(ack["cmp_present"], "1")
            self.assertNotEqual(
                (art_dir / "ext_control_actual.png").read_bytes(),
                (art_dir / "ext_fault_actual.png").read_bytes(),
            )
            self.assertNotEqual(
                (art_dir / "ext_control_diff.png").read_bytes(),
                (art_dir / "ext_fault_diff.png").read_bytes(),
            )
            self.assertEqual(_count_cyan_diff_pixels(art_dir / "ext_control_diff.png"), 0)
            self.assertEqual(_count_cyan_diff_pixels(art_dir / "ext_fault_diff.png"), 1)

    def test_rgb_band_max_spread_and_in_band_blue_baseline_highlights(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            world_dir = root / "world"
            art_dir = root / "artifacts"
            world_dir.mkdir()

            def _run_band(tag: str, pixels: dict[tuple[int, int], tuple[int, int, int]], **band: str) -> int:
                png = _scene_png(dm_pixels=pixels)
                history = {
                    "7": {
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
                    "tag": tag,
                    "fail_seq": "7",
                    "allow_no_frame": "0",
                    "cmp_mode": "rgb_band",
                    "w": "1",
                    "h": "8",
                    "y1": "77",
                    "max_spread": "4",
                    **band,
                }
                ack = capture_bridge.handle_save_artifact(req, world_dir, art_dir, history)
                self.assertEqual(ack["status"], "ok")
                self.assertEqual(ack["cmp_present"], "1")
                return _count_cyan_diff_pixels(art_dir / f"{tag}_diff.png")

            # 1. Spread-only failure in 48..207: all #80807f -> 0 highlights; one #85807f (spread 5 > 4) -> 1 highlight
            base_strip = {(125, y): (0x80, 0x80, 0x7F) for y in range(77, 85)}
            spread_fault = dict(base_strip)
            spread_fault[(125, 80)] = (0x85, 0x80, 0x7F)
            mid_band = dict(x1="125", r_lo="48", r_hi="207", g_lo="48", g_hi="207", b_lo="48", b_hi="207")
            self.assertEqual(_run_band("spread_ctrl", base_strip, **mid_band), 0)
            self.assertEqual(_run_band("spread_fault", spread_fault, **mid_band), 1)
            self.assertNotEqual(
                (art_dir / "spread_ctrl_diff.png").read_bytes(),
                (art_dir / "spread_fault_diff.png").read_bytes(),
            )

            # 2. Blue baseline (0..10, 0..10, 245..255, max_spread=4): 7x #0101fe + 1x #0b01fe -> 1 highlight (not 8)
            blue_ctrl = {(56, y): (0x01, 0x01, 0xFE) for y in range(77, 85)}
            blue_fault = dict(blue_ctrl)
            blue_fault[(56, 80)] = (0x0B, 0x01, 0xFE)
            blue_band = dict(x1="56", r_lo="0", r_hi="10", g_lo="0", g_hi="10", b_lo="245", b_hi="255")
            self.assertEqual(_run_band("blue_ctrl", blue_ctrl, **blue_band), 0)
            self.assertEqual(_run_band("blue_fault", blue_fault, **blue_band), 1)
            self.assertNotEqual(
                (art_dir / "blue_ctrl_diff.png").read_bytes(),
                (art_dir / "blue_fault_diff.png").read_bytes(),
            )


if __name__ == "__main__":
    unittest.main()
