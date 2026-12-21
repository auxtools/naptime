#!/usr/bin/env python3
"""Offline unit tests for capture_bridge.py request termination and failure-artifact evidence."""

from __future__ import annotations

import tempfile
import unittest
from pathlib import Path

from client import capture_bridge


def _solid_png(w: int, h: int, rgb: tuple[int, int, int]) -> bytes:
    return capture_bridge.encode_png_rgb(w, h, bytes(rgb) * (w * h))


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
            }
            ack = capture_bridge.handle_save_artifact(req, world_dir, art_dir, {})
            self.assertEqual(ack["status"], "error")
            self.assertEqual(ack["frame_present"], "0")
            self.assertEqual(ack["cmp_present"], "0")
            self.assertIn("missing_frame_for_seq:3", ack["detail"])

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


if __name__ == "__main__":
    unittest.main()
