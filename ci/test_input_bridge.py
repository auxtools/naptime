#!/usr/bin/env python3
"""Offline unit tests for client/input_bridge.py (mocked xdotool, no Wine/Xvfb)."""

from __future__ import annotations

import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "client"))
import input_bridge as ib  # noqa: E402


def cp(rc: int = 0, stdout: str = "", stderr: str = "") -> subprocess.CompletedProcess:
    return subprocess.CompletedProcess(["xdotool"], rc, stdout=stdout, stderr=stderr)


class InputBridgeTests(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.world_dir = Path(self.tmp.name) / "world"
        self.art_dir = Path(self.tmp.name) / "art"
        self.world_dir.mkdir()
        self.art_dir.mkdir()

    def tearDown(self) -> None:
        self.tmp.cleanup()

    def _make_bridge(self, fake_run):
        with mock.patch("shutil.which", return_value="/usr/bin/xdotool"):
            with mock.patch.object(ib.InputBridge, "_query_display_size"):
                bridge = ib.InputBridge(self.world_dir, self.art_dir, display=":99")
        bridge._run_xdo = fake_run  # type: ignore[method-assign]
        return bridge

    def test_focus_mismatch_fails_click(self) -> None:
        def fake_run(*args, **_kw):
            if args[:2] == ("search", "--onlyvisible"):
                return cp(0, "1001\n")
            if args[:1] == ("getwindowname",):
                return cp(0, "Naptime Input\n")
            if args[:1] == ("getwindowgeometry",):
                return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
            if args[:1] == ("windowfocus",):
                return cp(0)
            if args[:1] == ("getwindowfocus",):
                return cp(0, "9999\n")  # Wrong window focused!
            if args[:1] == ("getmouselocation",):
                return cp(0, "X=0\nY=0\n")
            return cp(0)

        bridge = self._make_bridge(fake_run)
        ack = bridge.handle_request(
            {
                "seq": "1",
                "gen": "2",
                "title": "Naptime Input",
                "action": "click",
                "coord": "dm",
                "x": "48",
                "y": "112",
                "map_x": "0",
                "map_y": "0",
                "map_w": "160",
                "map_h": "160",
                "inner_w": "240",
                "inner_h": "240",
            }
        )
        self.assertEqual(ack["status"], "error")
        self.assertIn("focus_mismatch", str(ack["detail"]))
        self.assertEqual(ack["seq"], "1")
        self.assertEqual(ack["gen"], "2")
        self.assertEqual(ack["action"], "click")

    def test_pointer_mismatch_fails_click(self) -> None:
        def fake_run(*args, **_kw):
            if args[:2] == ("search", "--onlyvisible"):
                return cp(0, "1001\n")
            if args[:1] == ("getwindowname",):
                return cp(0, "Naptime Input\n")
            if args[:1] == ("getwindowgeometry",):
                return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
            if args[:1] == ("windowfocus",):
                return cp(0)
            if args[:1] == ("getwindowfocus",):
                return cp(0, "1001\n")
            if args[:1] == ("mousemove",):
                return cp(0)
            if args[:1] == ("getmouselocation",):
                return cp(0, "X=0\nY=0\n")  # Did not move to (87, 88)!
            return cp(0)

        bridge = self._make_bridge(fake_run)
        ack = bridge.handle_request(
            {
                "seq": "2",
                "gen": "3",
                "title": "Naptime Input",
                "action": "click",
                "coord": "dm",
                "x": "48",
                "y": "112",
                "map_x": "0",
                "map_y": "0",
                "map_w": "160",
                "map_h": "160",
                "inner_w": "240",
                "inner_h": "240",
            }
        )
        self.assertEqual(ack["status"], "error")
        self.assertIn("pointer_mismatch:expected=87,88,got=0,0", str(ack["detail"]))

    def test_failed_release_preserves_held_state_and_fails_release_all(self) -> None:
        fail_release = {"enabled": True}
        ptr = {"x": 87, "y": 88}

        def fake_run(*args, **_kw):
            if args[:2] == ("search", "--onlyvisible"):
                return cp(0, "1001\n")
            if args[:1] == ("getwindowname",):
                return cp(0, "Naptime Input\n")
            if args[:1] == ("getwindowgeometry",):
                return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
            if args[:1] == ("windowfocus",):
                return cp(0)
            if args[:1] == ("getwindowfocus",):
                return cp(0, "1001\n")
            if args[:1] == ("mousemove",):
                ptr["x"], ptr["y"] = int(args[1]), int(args[2])
                return cp(0)
            if args[:1] == ("getmouselocation",):
                return cp(0, f"X={ptr['x']}\nY={ptr['y']}\n")
            if args[:1] in (("mouseup",), ("keyup",)):
                return cp(1 if fail_release["enabled"] else 0)
            return cp(0)

        bridge = self._make_bridge(fake_run)
        self.assertEqual(
            bridge.handle_request({"seq": "1", "gen": "1", "title": "Naptime Input", "action": "mousedown", "button": "1"})["status"],
            "ok",
        )
        self.assertEqual(
            bridge.handle_request({"seq": "2", "gen": "1", "title": "Naptime Input", "action": "keydown", "key": "k"})["status"],
            "ok",
        )
        self.assertEqual(bridge.held_buttons, {1})
        self.assertEqual(bridge.held_keys, {"k"})

        # Direct mouseup/keyup failure preserves held state
        ack_up = bridge.handle_request({"seq": "3", "gen": "1", "title": "Naptime Input", "action": "mouseup", "button": "1"})
        self.assertEqual(ack_up["status"], "error")
        self.assertEqual(bridge.held_buttons, {1})

        ack_ku = bridge.handle_request({"seq": "4", "gen": "1", "title": "Naptime Input", "action": "keyup", "key": "k"})
        self.assertEqual(ack_ku["status"], "error")
        self.assertEqual(bridge.held_keys, {"k"})

        # release_all fails and preserves held sets while xdotool fails
        ack_rel1 = bridge.handle_request({"seq": "5", "gen": "1", "title": "Naptime Input", "action": "release_all"})
        self.assertEqual(ack_rel1["status"], "error")
        self.assertEqual(bridge.held_buttons, {1})
        self.assertEqual(bridge.held_keys, {"k"})

        # Once xdotool succeeds again, release_all drains held sets cleanly
        fail_release["enabled"] = False
        ack_rel2 = bridge.handle_request({"seq": "6", "gen": "1", "title": "Naptime Input", "action": "release_all"})
        self.assertEqual(ack_rel2["status"], "ok")
        self.assertEqual(bridge.held_buttons, set())
        self.assertEqual(bridge.held_keys, set())

    def test_ambiguous_window_title_rejected(self) -> None:
        def fake_run(*args, **_kw):
            if args[:2] == ("search", "--onlyvisible"):
                return cp(0, "1001\n1002\n")
            if args[:1] == ("getwindowname",):
                return cp(0, "Naptime Input\n")
            return cp(0)

        bridge = self._make_bridge(fake_run)
        ack = bridge.handle_request({"seq": "1", "gen": "1", "title": "Naptime Input", "action": "focus"})
        self.assertEqual(ack["status"], "error")
        self.assertIn("ambiguous_window_match:2", str(ack["detail"]))

    def test_parse_mods_comma_and_plus(self) -> None:
        bridge = self._make_bridge(lambda *_a, **_k: cp(0))
        self.assertEqual(bridge._parse_mods("Shift_L,Control_L"), ["Shift_L", "Control_L"])
        self.assertEqual(bridge._parse_mods("Shift_L+Control_L+Alt_L"), ["Shift_L", "Control_L", "Alt_L"])

    def test_ppm_p6_8bit_and_16bit_crop_and_png(self) -> None:
        # 2x2 8-bit PPM
        rgb8 = bytes([10, 20, 30, 40, 50, 60, 70, 80, 90, 100, 110, 120])
        w8, h8, out8 = ib.parse_ppm_p6(b"P6\n2 2\n255\n" + rgb8)
        self.assertEqual((w8, h8, out8), (2, 2, rgb8))
        # 2x2 16-bit PPM (big-endian; high byte matches 8-bit sample)
        raw16 = bytearray()
        for b in rgb8:
            raw16.extend([b, b])
        w16, h16, out16 = ib.parse_ppm_p6(b"P6\n2 2\n65535\n" + bytes(raw16))
        self.assertEqual((w16, h16, out16), (2, 2, rgb8))
        cropped = ib.crop_rgb(out16, 2, 2, 1, 1, 1, 1)
        self.assertEqual(cropped, bytes([100, 110, 120]))
        png = ib.encode_png_rgb(1, 1, cropped)
        self.assertTrue(png.startswith(ib.PNG_SIG))

    def test_outside_and_inset_validation(self) -> None:
        bridge = self._make_bridge(lambda *_a, **_k: cp(0))
        geom = {"X": 10, "Y": 10, "WIDTH": 240, "HEIGHT": 240}
        with self.assertRaises(ValueError):
            bridge.resolve_coords({"coord": "outside", "side": "left", "margin": "40"}, geom)
        with self.assertRaises(ValueError):
            bridge.compute_insets(geom, {"inner_w": "300", "inner_h": "240"})
        self.assertEqual(
            bridge.resolve_coords({"coord": "outside", "side": "right", "margin": "40"}, geom),
            (290, 130),
        )

    def test_nofocus_rejects_foreign_window_and_allows_same_pid_popup(self) -> None:
        state = {"focus": "9999", "pids": {"1001": "4242", "1002": "4242", "9999": "7777"}}
        windowfocus_calls: list[tuple] = []

        def fake_run(*args, **_kw):
            if args[:2] == ("search", "--onlyvisible"):
                return cp(0, "1001\n")
            if args[:1] == ("getwindowname",):
                return cp(0, "Naptime Input\n")
            if args[:1] == ("getwindowgeometry",):
                return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
            if args[:1] == ("windowfocus",):
                windowfocus_calls.append(args)
                return cp(0)
            if args[:1] == ("getwindowfocus",):
                return cp(0, state["focus"] + "\n")
            if args[:1] == ("getwindowpid",):
                return cp(0, state["pids"].get(args[1], "") + "\n")
            if args[:1] == ("getmouselocation",):
                return cp(0, "X=80\nY=80\n")
            return cp(0)

        bridge = self._make_bridge(fake_run)
        # Foreign window (9999, PID 7777 != 4242) MUST fail even with nofocus=1
        ack_bad = bridge.handle_request(
            {"seq": "1", "gen": "1", "title": "Naptime Input", "action": "type", "text": "ok42", "submit": "1", "nofocus": "1"}
        )
        self.assertEqual(ack_bad["status"], "error")
        self.assertIn("nofocus_foreign_window", str(ack_bad["detail"]))
        self.assertEqual(windowfocus_calls, [])

        # Same-PID popup/dialog (1002, PID 4242 == 4242) MUST succeed without calling windowfocus
        state["focus"] = "1002"
        ack_ok = bridge.handle_request(
            {"seq": "2", "gen": "1", "title": "Naptime Input", "action": "type", "text": "ok42", "submit": "1", "nofocus": "1"}
        )
        self.assertEqual(ack_ok["status"], "ok")
        self.assertEqual(ack_ok["focus_wid"], "1002")
        self.assertEqual(windowfocus_calls, [])

    def test_save_diag_writes_artifact(self) -> None:
        bridge = self._make_bridge(lambda *_a, **_k: cp(0))
        ack = bridge.handle_request(
            {"seq": "9", "gen": "3", "action": "save_diag", "out": "diag_test.txt", "body": "case%3Dfoo+bar%0Agen%3D3%0A"}
        )
        self.assertEqual(ack["status"], "ok")
        self.assertEqual((self.art_dir / "diag_test.txt").read_text(encoding="utf-8"), "case=foo bar\ngen=3\n")

    def test_type_decodes_url_encoded_spaces(self) -> None:
        typed: list[tuple] = []

        def fake_run(*args, **_kw):
            if args[:2] == ("search", "--onlyvisible"):
                return cp(0, "1001\n")
            if args[:1] == ("getwindowname",):
                return cp(0, "Naptime Input\n")
            if args[:1] == ("getwindowgeometry",):
                return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
            if args[:1] == ("getwindowfocus",):
                return cp(0, "1001\n")
            if args[:1] == ("getmouselocation",):
                return cp(0, "X=80\nY=80\n")
            if args[:1] == ("type",):
                typed.append(args)
            return cp(0)

        bridge = self._make_bridge(fake_run)
        ack = bridge.handle_request(
            {"seq": "10", "gen": "1", "title": "Naptime Input", "action": "type", "text": "w2act+plain_val", "submit": "0", "nofocus": "1"}
        )
        self.assertEqual(ack["status"], "ok")
        self.assertEqual(typed, [("type", "--delay", "10", "--", "w2act plain_val")])

    def test_malformed_terminators_rejected_without_dispatch(self) -> None:
        dispatched: list[dict] = []
        bridge = self._make_bridge(lambda *_a, **_k: cp(0))
        bridge.handle_request = lambda req: (dispatched.append(req) or {"status": "ok"})  # type: ignore[method-assign]

        # END=10 must be rejected without dispatching
        (self.world_dir / "input-req-1.txt").write_text(
            "seq=1\ngen=1\naction=focus\nEND=10\n", encoding="utf-8"
        )
        # Trailing fields after END=1 must be rejected without dispatching
        (self.world_dir / "input-req-2.txt").write_text(
            "seq=2\ngen=1\naction=focus\nEND=1\nextra=bad\n", encoding="utf-8"
        )
        # Duplicate END=1 in body must be rejected without dispatching
        (self.world_dir / "input-req-3.txt").write_text(
            "seq=3\ngen=1\nEND=1\naction=focus\nEND=1\n", encoding="utf-8"
        )
        should_exit, code = bridge.process_pending_requests()
        self.assertEqual((should_exit, code), (False, 0))
        self.assertEqual(dispatched, [])
        for seq in ("1", "2", "3"):
            ack_path = self.world_dir / f"input-ack-{seq}.txt"
            self.assertTrue(ack_path.is_file())
            ack = ib.parse_kv_with_exact_end(ack_path.read_text(encoding="utf-8"))
            self.assertIsNotNone(ack)
            self.assertEqual(ack["status"], "error")
            self.assertEqual(ack["detail"], "malformed_terminator")

    def test_filename_mismatch_and_out_of_order_seq_rejected(self) -> None:
        dispatched: list[str] = []
        bridge = self._make_bridge(lambda *_a, **_k: cp(0))

        def fake_handle(req: dict[str, str]) -> dict[str, object]:
            dispatched.append(req["seq"])
            return {"seq": req["seq"], "gen": req.get("gen", ""), "action": req.get("action", ""), "status": "ok"}

        bridge.handle_request = fake_handle  # type: ignore[method-assign]

        # Exact finding #6 regression: seq=8 in file 1, seq=7 in file 2 must BOTH be rejected
        (self.world_dir / "input-req-1.txt").write_text("seq=8\ngen=1\naction=focus\nEND=1\n", encoding="utf-8")
        (self.world_dir / "input-req-2.txt").write_text("seq=7\ngen=1\naction=focus\nEND=1\n", encoding="utf-8")
        bridge.process_pending_requests()
        self.assertEqual(dispatched, [])
        for seq in ("1", "2"):
            ack = ib.parse_kv_with_exact_end((self.world_dir / f"input-ack-{seq}.txt").read_text(encoding="utf-8"))
            self.assertIsNotNone(ack)
            self.assertEqual(ack["status"], "error")
            self.assertIn("seq_filename_mismatch", ack["detail"])

        # Valid seq=8 advances last_seq to 8, then filename-matched decreasing seq=7 MUST be rejected
        (self.world_dir / "input-req-8.txt").write_text("seq=8\ngen=1\naction=focus\nEND=1\n", encoding="utf-8")
        bridge.process_pending_requests()
        self.assertEqual(dispatched, ["8"])

        (self.world_dir / "input-req-7.txt").write_text("seq=7\ngen=1\naction=focus\nEND=1\n", encoding="utf-8")
        bridge.process_pending_requests()
        self.assertEqual(dispatched, ["8"])
        ack7 = ib.parse_kv_with_exact_end((self.world_dir / "input-ack-7.txt").read_text(encoding="utf-8"))
        self.assertIsNotNone(ack7)
        self.assertEqual(ack7["status"], "error")
        self.assertIn("seq_not_increasing", ack7["detail"])

        # Higher seq=10 after seq=8 succeeds
        (self.world_dir / "input-req-10.txt").write_text("seq=10\ngen=1\naction=focus\nEND=1\n", encoding="utf-8")
        bridge.process_pending_requests()
        self.assertEqual(dispatched, ["8", "10"])

    def test_action_stop_clean_and_failed_release(self) -> None:
        # Clean action=stop: releases held key & button, writes exact END=1 status=ok ack, exits 0
        bridge_ok = self._make_bridge(lambda *_a, **_k: cp(0))
        bridge_ok.held_buttons.add(1)
        bridge_ok.held_keys.add("Shift_L")
        (self.world_dir / "input-req-900001.txt").write_text(
            "seq=900001\ngen=shutdown\naction=stop\nEND=1\n", encoding="utf-8"
        )
        rc_ok = ib.run_bridge_loop(bridge_ok, stop_file=None, poll_interval=0.005)
        self.assertEqual(rc_ok, 0)
        self.assertEqual(bridge_ok.held_buttons, set())
        self.assertEqual(bridge_ok.held_keys, set())
        raw_ok = (self.world_dir / "input-ack-900001.txt").read_text(encoding="utf-8")
        self.assertTrue(raw_ok.rstrip("\n").endswith("\nEND=1"))
        ack_ok = ib.parse_kv_with_exact_end(raw_ok)
        self.assertEqual(
            ack_ok,
            {"seq": "900001", "gen": "shutdown", "action": "stop", "status": "ok", "detail": "stopped"},
        )

        # Failed release on action=stop: writes status=error ack and exits non-zero (1)
        bridge_fail = self._make_bridge(
            lambda *args, **_k: cp(1) if args[:1] in (("mouseup",), ("keyup",)) else cp(0)
        )
        bridge_fail.held_buttons.add(1)
        bridge_fail.held_keys.add("k")
        (self.world_dir / "input-req-900002.txt").write_text(
            "seq=900002\ngen=shutdown\naction=stop\nEND=1\n", encoding="utf-8"
        )
        rc_fail = ib.run_bridge_loop(bridge_fail, stop_file=None, poll_interval=0.005)
        self.assertNotEqual(rc_fail, 0)
        self.assertEqual(bridge_fail.held_buttons, {1})
        self.assertEqual(bridge_fail.held_keys, {"k"})
        ack_fail = ib.parse_kv_with_exact_end(
            (self.world_dir / "input-ack-900002.txt").read_text(encoding="utf-8")
        )
        self.assertIsNotNone(ack_fail)
        self.assertEqual(ack_fail["seq"], "900002")
        self.assertEqual(ack_fail["gen"], "shutdown")
        self.assertEqual(ack_fail["action"], "stop")
        self.assertEqual(ack_fail["status"], "error")
        self.assertIn("release_failed:", ack_fail["detail"])

    def test_stop_file_shutdown_fails_nonzero_on_release_failure(self) -> None:
        stop_file = self.world_dir / "bridge.stop"
        stop_file.write_text("stop\n", encoding="utf-8")

        bridge_fail = self._make_bridge(
            lambda *args, **_k: cp(1) if args[:1] in (("mouseup",), ("keyup",)) else cp(0)
        )
        bridge_fail.held_buttons.add(1)
        rc_fail = ib.run_bridge_loop(bridge_fail, stop_file=stop_file, poll_interval=0.005)
        self.assertNotEqual(rc_fail, 0)
        self.assertEqual(bridge_fail.held_buttons, {1})

        bridge_ok = self._make_bridge(lambda *_a, **_k: cp(0))
        bridge_ok.held_buttons.add(1)
        rc_ok = ib.run_bridge_loop(bridge_ok, stop_file=stop_file, poll_interval=0.005)
        self.assertEqual(rc_ok, 0)
        self.assertEqual(bridge_ok.held_buttons, set())

    def test_open_popup_fails_when_sibling_window_exists_and_pixels_unchanged(self) -> None:
        # Mocked negative test: a second same-PID sibling window (1002) is ALREADY visible before click,
        # no new popup window appears, and sampled root pixels remain unchanged -> MUST error.
        def fake_run(*args, **_kw):
            if args[:2] == ("search", "--onlyvisible"):
                if "--pid" in args:
                    return cp(0, "1001\n1002\n")
                return cp(0, "1001\n")
            if args[:1] == ("getwindowname",):
                return cp(0, "Naptime Input\n")
            if args[:1] == ("getwindowgeometry",):
                return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
            if args[:1] == ("windowfocus",):
                return cp(0)
            if args[:1] == ("getwindowfocus",):
                return cp(0, "1001\n")
            if args[:1] == ("getwindowpid",):
                return cp(0, "4242\n")
            if args[:1] == ("getmouselocation",):
                return cp(0, "X=87\nY=88\n")
            return cp(0)

        bridge = self._make_bridge(fake_run)
        bridge.sample_root_patch = lambda *_a, **_k: b"\x20\xe0\xc0" * 81  # type: ignore[method-assign]
        ack = bridge.handle_request(
            {
                "seq": "1",
                "gen": "1",
                "title": "Naptime Input",
                "action": "open_popup",
                "coord": "dm",
                "x": "48",
                "y": "112",
                "map_x": "0",
                "map_y": "0",
                "map_w": "160",
                "map_h": "160",
                "inner_w": "240",
                "inner_h": "240",
                "timeout": "0.1",
            }
        )
        self.assertEqual(ack["status"], "error")
        self.assertIn("popup_not_opened", str(ack["detail"]))

    def test_open_popup_succeeds_on_new_popup_or_changed_patch(self) -> None:
        clicked = {"done": False}

        def fake_run(*args, **_kw):
            if args[:2] == ("search", "--onlyvisible"):
                if "--pid" in args:
                    return cp(0, "1001\n1002\n1003\n" if clicked["done"] else "1001\n1002\n")
                return cp(0, "1001\n")
            if args[:1] == ("getwindowname",):
                return cp(0, "Naptime Input\n")
            if args[:1] == ("getwindowgeometry",):
                return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
            if args[:1] == ("windowfocus",):
                return cp(0)
            if args[:1] == ("getwindowfocus",):
                return cp(0, "1001\n")
            if args[:1] == ("getwindowpid",):
                return cp(0, "4242\n")
            if args[:1] == ("getmouselocation",):
                return cp(0, "X=87\nY=88\n")
            if args[:1] == ("click",):
                clicked["done"] = True
                return cp(0)
            return cp(0)

        bridge = self._make_bridge(fake_run)
        bridge.sample_root_patch = lambda *_a, **_k: b"\x20\xe0\xc0" * 81  # type: ignore[method-assign]
        ack = bridge.handle_request(
            {
                "seq": "1",
                "gen": "1",
                "title": "Naptime Input",
                "action": "open_popup",
                "coord": "dm",
                "x": "48",
                "y": "112",
                "map_x": "0",
                "map_y": "0",
                "map_w": "160",
                "map_h": "160",
                "inner_w": "240",
                "inner_h": "240",
                "timeout": "0.2",
            }
        )
        self.assertEqual(ack["status"], "ok")
        self.assertEqual(ack["popup_opened"], 1)
        self.assertEqual(ack["clicked"], 1)
        self.assertEqual(ack["obs_valid"], 1)
        self.assertEqual(ack["popup_wid"], "1003")
        self.assertEqual(ack["new_wids"], 1)

    def test_open_popup_allow_no_popup_verified_vs_error_propagation(self) -> None:
        # 1. Verified click + valid before/after observations with unchanged sibling -> ok with popup_opened=0
        state = {"focus": "1001", "click_rc": 0, "after_patch_ok": True, "pid": "4242"}

        def fake_run(*args, **_kw):
            if args[:2] == ("search", "--onlyvisible"):
                if "--pid" in args:
                    return cp(0, "1001\n1002\n")
                return cp(0, "1001\n")
            if args[:1] == ("getwindowname",):
                return cp(0, "Naptime Input\n")
            if args[:1] == ("getwindowgeometry",):
                return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
            if args[:1] == ("windowfocus",):
                return cp(0)
            if args[:1] == ("getwindowfocus",):
                return cp(0, f"{state['focus']}\n")
            if args[:1] == ("getwindowpid",):
                return cp(0, f"{state['pid']}\n") if state["pid"] else cp(1, "")
            if args[:1] == ("getmouselocation",):
                return cp(0, "X=87\nY=88\n")
            if args[:1] == ("click",):
                return cp(state["click_rc"])
            return cp(0)

        base_req = {
            "seq": "1",
            "gen": "1",
            "title": "Naptime Input",
            "action": "open_popup",
            "allow_no_popup": "1",
            "coord": "dm",
            "x": "48",
            "y": "112",
            "map_x": "0",
            "map_y": "0",
            "map_w": "160",
            "map_h": "160",
            "inner_w": "240",
            "inner_h": "240",
            "timeout": "0.06",
        }

        bridge = self._make_bridge(fake_run)
        calls = {"n": 0}

        def fake_patch(*_a, **_k):
            calls["n"] += 1
            if calls["n"] == 1:
                return b"\x20\xe0\xc0" * 81
            return (b"\x20\xe0\xc0" * 81) if state["after_patch_ok"] else b""

        bridge.sample_root_patch = fake_patch  # type: ignore[method-assign]
        ack_none = bridge.handle_request(base_req)
        self.assertEqual(ack_none["status"], "ok")
        self.assertEqual(ack_none["popup_opened"], 0)
        self.assertEqual(ack_none["clicked"], 1)
        self.assertEqual(ack_none["obs_valid"], 1)

        # 2. Focus mismatch (rejected click) with allow_no_popup=1 -> MUST return status=error
        state["focus"] = "9999"
        calls["n"] = 0
        ack_focus = bridge.handle_request({**base_req, "seq": "2"})
        self.assertEqual(ack_focus["status"], "error")
        self.assertIn("focus_mismatch", str(ack_focus["detail"]))

        # 3. Failed xdotool click with allow_no_popup=1 -> MUST return status=error
        state["focus"] = "1001"
        state["click_rc"] = 1
        calls["n"] = 0
        ack_clk = bridge.handle_request({**base_req, "seq": "3"})
        self.assertEqual(ack_clk["status"], "error")

        # 4. Failed after-click patch observation with allow_no_popup=1 -> MUST return status=error
        state["click_rc"] = 0
        state["after_patch_ok"] = False
        calls["n"] = 0
        ack_obs = bridge.handle_request({**base_req, "seq": "4"})
        self.assertEqual(ack_obs["status"], "error")
        self.assertIn("popup_observation_invalid", str(ack_obs["detail"]))

        # 5. Unavailable before observations (no PID and no patch) -> MUST return status=error
        state["after_patch_ok"] = True
        state["pid"] = ""
        bridge.sample_root_patch = lambda *_a, **_k: b""  # type: ignore[method-assign]
        ack_unavail = bridge.handle_request({**base_req, "seq": "5"})
        self.assertEqual(ack_unavail["status"], "error")
        self.assertIn("popup_observation_unavailable", str(ack_unavail["detail"]))

    def test_open_popup_rejects_failed_or_incomplete_pid_baseline(self) -> None:
        # Strict-mode negative test: unchanged sibling (1001, 1002) with ONLY the initial
        # PID window search failing (or returning incomplete baseline missing target wid 1001)
        # MUST fail before clicking rather than counting existing windows as newly opened.
        for first_resp in (cp(1, ""), cp(0, "1002\n")):
            pid_calls = {"n": 0}
            clicks = {"n": 0}

            def fake_run(*args, _first=first_resp, _pc=pid_calls, _ck=clicks, **_kw):
                if args[:2] == ("search", "--onlyvisible"):
                    if "--pid" in args:
                        _pc["n"] += 1
                        return _first if _pc["n"] == 1 else cp(0, "1001\n1002\n")
                    return cp(0, "1001\n")
                if args[:1] == ("getwindowname",):
                    return cp(0, "Naptime Input\n")
                if args[:1] == ("getwindowgeometry",):
                    return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
                if args[:1] == ("windowfocus",):
                    return cp(0)
                if args[:1] == ("getwindowfocus",):
                    return cp(0, "1001\n")
                if args[:1] == ("getwindowpid",):
                    return cp(0, "4242\n")
                if args[:1] == ("getmouselocation",):
                    return cp(0, "X=87\nY=88\n")
                if args[:1] == ("click",):
                    _ck["n"] += 1
                    return cp(0)
                return cp(0)

            bridge = self._make_bridge(fake_run)
            bridge.sample_root_patch = lambda *_a, **_k: b"\x20\xe0\xc0" * 81  # type: ignore[method-assign]
            ack = bridge.handle_request(
                {
                    "seq": "1",
                    "gen": "1",
                    "title": "Naptime Input",
                    "action": "open_popup",
                    "coord": "dm",
                    "x": "48",
                    "y": "112",
                    "map_x": "0",
                    "map_y": "0",
                    "map_w": "160",
                    "map_h": "160",
                    "inner_w": "240",
                    "inner_h": "240",
                    "timeout": "0.1",
                }
            )
            self.assertEqual(ack["status"], "error")
            self.assertIn("popup_baseline_incomplete", str(ack["detail"]))
            self.assertEqual(clicks["n"], 0)

    def test_open_popup_allow_no_popup_handles_near_deadline_patch_timeout(self) -> None:
        def fake_run(*args, **_kw):
            if args[:2] == ("search", "--onlyvisible"):
                return cp(0, "1001\n")
            if args[:1] == ("getwindowname",):
                return cp(0, "Naptime Input\n")
            if args[:1] == ("getwindowgeometry",):
                return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
            if args[:1] == ("windowfocus",):
                return cp(0)
            if args[:1] == ("getwindowfocus",):
                return cp(0, "1001\n")
            if args[:1] == ("getwindowpid",):
                return cp(0, "4242\n")
            if args[:1] == ("getmouselocation",):
                return cp(0, "X=87\nY=88\n")
            return cp(0)

        ppm_ok = b"P6\n9 9\n255\n" + (b"\x20\x20\x20" * 81)
        req = {
            "seq": "1",
            "gen": "1",
            "title": "Naptime Input",
            "action": "open_popup",
            "allow_no_popup": "1",
            "coord": "dm",
            "x": "48",
            "y": "112",
            "map_x": "0",
            "map_y": "0",
            "map_w": "160",
            "map_h": "160",
            "inner_w": "240",
            "inner_h": "240",
            "timeout": "0.12",
        }

        # 1. Early after-patch succeeds, later near-deadline import times out -> clean popup_opened=0.
        calls1 = {"n": 0}

        def fake_subproc_near_deadline(cmd, **kw):
            calls1["n"] += 1
            if calls1["n"] <= 2:
                return subprocess.CompletedProcess(cmd, 0, stdout=ppm_ok, stderr=b"")
            raise subprocess.TimeoutExpired(cmd, kw.get("timeout", 0.01))

        bridge1 = self._make_bridge(fake_run)
        bridge1.import_bin = "/usr/bin/import"
        with mock.patch("input_bridge.subprocess.run", side_effect=fake_subproc_near_deadline):
            ack1 = bridge1.handle_request(req)
        self.assertEqual(ack1["status"], "ok", ack1)
        self.assertEqual(ack1["popup_opened"], 0)
        self.assertEqual(ack1["obs_valid"], 1)

        # 2. before_patch timing out must fail closed before clicking.
        def fake_subproc_all_timeout(cmd, **kw):
            raise subprocess.TimeoutExpired(cmd, kw.get("timeout", 5.0))

        bridge2 = self._make_bridge(fake_run)
        bridge2.import_bin = "/usr/bin/import"
        with mock.patch("input_bridge.subprocess.run", side_effect=fake_subproc_all_timeout):
            ack2 = bridge2.handle_request(req)
        self.assertEqual(ack2["status"], "error", ack2)
        self.assertIn("before_patch_missing", str(ack2["detail"]))

        # 3. before_patch succeeds, all after_patch calls time out -> fail closed (obs_valid=0).
        calls3 = {"n": 0}

        def fake_subproc_after_timeout(cmd, **kw):
            calls3["n"] += 1
            if calls3["n"] == 1:
                return subprocess.CompletedProcess(cmd, 0, stdout=ppm_ok, stderr=b"")
            raise subprocess.TimeoutExpired(cmd, kw.get("timeout", 0.01))

        bridge3 = self._make_bridge(fake_run)
        bridge3.import_bin = "/usr/bin/import"
        with mock.patch("input_bridge.subprocess.run", side_effect=fake_subproc_after_timeout):
            ack3 = bridge3.handle_request(req)
        self.assertEqual(ack3["status"], "error", ack3)
        self.assertIn("popup_observation_invalid", str(ack3["detail"]))

    def test_open_popup_allow_no_popup_preserves_unresolved_change_across_timeout(self) -> None:
        def make_fake_run(pid_seq=None):
            st = {"pid_idx": 0}

            def fake_run(*args, **_kw):
                if args[:2] == ("search", "--onlyvisible"):
                    if "--pid" in args and pid_seq is not None:
                        i = min(st["pid_idx"], len(pid_seq) - 1)
                        st["pid_idx"] += 1
                        item = pid_seq[i]
                        if isinstance(item, Exception):
                            raise item
                        return item
                    return cp(0, "1001\n")
                if args[:1] == ("getwindowname",):
                    return cp(0, "Naptime Input\n")
                if args[:1] == ("getwindowgeometry",):
                    return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
                if args[:1] == ("windowfocus",):
                    return cp(0)
                if args[:1] == ("getwindowfocus",):
                    return cp(0, "1001\n")
                if args[:1] == ("getwindowpid",):
                    return cp(0, "4242\n")
                if args[:1] == ("getmouselocation",):
                    return cp(0, "X=87\nY=88\n")
                return cp(0)

            return fake_run

        ppm_a = b"P6\n9 9\n255\n" + (b"\x20\x20\x20" * 81)
        ppm_b = b"P6\n9 9\n255\n" + (b"\xe0\xe0\xe0" * 81)
        req = {
            "seq": "1",
            "gen": "1",
            "title": "Naptime Input",
            "action": "open_popup",
            "allow_no_popup": "1",
            "coord": "dm",
            "x": "48",
            "y": "112",
            "map_x": "0",
            "map_y": "0",
            "map_w": "160",
            "map_h": "160",
            "inner_w": "240",
            "inner_h": "240",
            "timeout": "0.10",
            "settle": "0.08",
        }

        def run_patch_sequence(seq: list[bytes | None]):
            clk = {"t": 100.0}
            idx = {"n": 0}

            def fake_monotonic() -> float:
                return clk["t"]

            def fake_sleep(dt: float) -> None:
                clk["t"] += dt

            def fake_subproc(cmd, **kw):
                i = min(idx["n"], len(seq) - 1)
                idx["n"] += 1
                item = seq[i]
                if item is None:
                    clk["t"] += kw.get("timeout", 0.05)
                    raise subprocess.TimeoutExpired(cmd, kw.get("timeout", 0.05))
                return subprocess.CompletedProcess(cmd, 0, stdout=item, stderr=b"")

            bridge = self._make_bridge(make_fake_run())
            bridge.import_bin = "/usr/bin/import"
            with mock.patch("input_bridge.time.monotonic", side_effect=fake_monotonic):
                with mock.patch("input_bridge.time.sleep", side_effect=fake_sleep):
                    with mock.patch("input_bridge.subprocess.run", side_effect=fake_subproc):
                        return bridge.handle_request(req)

        # 1. A -> B -> timeout: unresolved change MUST fail as popup_not_settled (never popup_opened=0).
        ack_bt = run_patch_sequence([ppm_a, ppm_b, None])
        self.assertEqual(ack_bt["status"], "error", ack_bt)
        self.assertIn("popup_not_settled", str(ack_bt["detail"]))

        # 2. A -> B -> A (and A -> B -> A -> timeout): confirmed return to baseline permits popup_opened=0.
        ack_ba = run_patch_sequence([ppm_a, ppm_b, ppm_a])
        self.assertEqual(ack_ba["status"], "ok", ack_ba)
        self.assertEqual(ack_ba["popup_opened"], 0)
        self.assertEqual(ack_ba["obs_valid"], 1)

        ack_bat = run_patch_sequence([ppm_a, ppm_b, ppm_a, None])
        self.assertEqual(ack_bat["status"], "ok", ack_bat)
        self.assertEqual(ack_bat["popup_opened"], 0)
        self.assertEqual(ack_bat["obs_valid"], 1)

        # 3. A -> A -> timeout: unchanged-then-timeout still permits popup_opened=0.
        ack_at = run_patch_sequence([ppm_a, ppm_a, None])
        self.assertEqual(ack_at["status"], "ok", ack_at)
        self.assertEqual(ack_at["popup_opened"], 0)
        self.assertEqual(ack_at["obs_valid"], 1)

        # 4. Symmetric PID channel: baseline {1001} -> new window {1001,1003} -> pid query timeout -> popup_not_settled.
        clk_p = {"t": 200.0}

        def fake_mono_p() -> float:
            return clk_p["t"]

        def fake_sleep_p(dt: float) -> None:
            clk_p["t"] += dt

        pid_seq = [cp(0, "1001\n"), cp(0, "1001\n1003\n"), subprocess.TimeoutExpired(["xdotool"], 0.05)]
        bridge_p = self._make_bridge(make_fake_run(pid_seq=pid_seq))
        bridge_p.import_bin = None
        with mock.patch("input_bridge.time.monotonic", side_effect=fake_mono_p):
            with mock.patch("input_bridge.time.sleep", side_effect=fake_sleep_p):
                ack_pt = bridge_p.handle_request(req)
        self.assertEqual(ack_pt["status"], "error", ack_pt)
        self.assertIn("popup_not_settled", str(ack_pt["detail"]))

    def test_open_popup_allow_no_popup_requires_owner_in_after_wids(self) -> None:
        # Owner is 101, baseline is {101, 103}, patch is unchanged.
        # Post-click observation returning only sibling {103} (owner missing) must NOT
        # certify absence (obs_valid=1, popup_opened=0); returning {101, 103} cleanly certifies absence.
        def run_case(after_pid_stdout: str) -> dict:
            st = {"clicked": False}

            def fake_run(*args, **_kw):
                if args[:2] == ("search", "--onlyvisible"):
                    if "--pid" in args:
                        return cp(0, after_pid_stdout if st["clicked"] else "101\n103\n")
                    return cp(0, "101\n")
                if args[:1] == ("getwindowname",):
                    return cp(0, "Naptime Input\n")
                if args[:1] == ("getwindowgeometry",):
                    return cp(0, "WINDOW=101\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
                if args[:1] == ("windowfocus",):
                    return cp(0)
                if args[:1] == ("getwindowfocus",):
                    return cp(0, "101\n")
                if args[:1] == ("getwindowpid",):
                    return cp(0, "4242\n")
                if args[:1] == ("getmouselocation",):
                    return cp(0, "X=87\nY=88\n")
                if args[:1] == ("click",):
                    st["clicked"] = True
                    return cp(0)
                return cp(0)

            bridge = self._make_bridge(fake_run)
            bridge.sample_root_patch = lambda *_a, **_k: b"\x20\x20\x20" * 81  # type: ignore[method-assign]
            return bridge.handle_request(
                {
                    "seq": "1",
                    "gen": "1",
                    "title": "Naptime Input",
                    "action": "open_popup",
                    "allow_no_popup": "1",
                    "coord": "dm",
                    "x": "48",
                    "y": "112",
                    "map_x": "0",
                    "map_y": "0",
                    "map_w": "160",
                    "map_h": "160",
                    "inner_w": "240",
                    "inner_h": "240",
                    "timeout": "0.08",
                    "settle": "0.05",
                }
            )

        ack_sibling_only = run_case("103\n")
        self.assertEqual(ack_sibling_only["status"], "error", ack_sibling_only)
        self.assertIn("popup_observation_invalid", str(ack_sibling_only["detail"]))
        self.assertIn("saw_after_wids=0", str(ack_sibling_only["detail"]))

        ack_with_owner = run_case("101\n103\n")
        self.assertEqual(ack_with_owner["status"], "ok", ack_with_owner)
        self.assertEqual(ack_with_owner["popup_opened"], 0)
        self.assertEqual(ack_with_owner["obs_valid"], 1)

    def test_open_popup_ignores_transient_flicker_and_waits_for_settle(self) -> None:
        # 1. Single-frame pixel flicker without any persistent popup MUST NOT return ok.
        state = {"patch_calls": 0, "pid_calls": 0}

        def fake_run_flicker(*args, **_kw):
            if args[:2] == ("search", "--onlyvisible"):
                if "--pid" in args:
                    return cp(0, "1001\n")
                return cp(0, "1001\n")
            if args[:1] == ("getwindowname",):
                return cp(0, "Naptime Input\n")
            if args[:1] == ("getwindowgeometry",):
                return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
            if args[:1] == ("windowfocus",):
                return cp(0)
            if args[:1] == ("getwindowfocus",):
                return cp(0, "1001\n")
            if args[:1] == ("getwindowpid",):
                return cp(0, "4242\n")
            if args[:1] == ("getmouselocation",):
                return cp(0, "X=87\nY=88\n")
            return cp(0)

        bridge = self._make_bridge(fake_run_flicker)

        def flicker_patch(*_a, **_k):
            state["patch_calls"] += 1
            # Call 1 = before_patch; call 2 = transient 1-frame flicker; calls 3+ = back to baseline
            if state["patch_calls"] == 2:
                return b"\xff\xff\xff" * 81
            return b"\x20\xe0\xc0" * 81

        bridge.sample_root_patch = flicker_patch  # type: ignore[method-assign]
        ack_flicker = bridge.handle_request(
            {
                "seq": "1",
                "gen": "1",
                "title": "Naptime Input",
                "action": "open_popup",
                "coord": "dm",
                "x": "48",
                "y": "112",
                "map_x": "0",
                "map_y": "0",
                "map_w": "160",
                "map_h": "160",
                "inner_w": "240",
                "inner_h": "240",
                "timeout": "0.12",
                "settle": "0.05",
            }
        )
        self.assertEqual(ack_flicker["status"], "error")
        self.assertIn("popup_not_opened", str(ack_flicker["detail"]))

        # 2. New popup window appears first, then paints on a later poll: waits for paint + settle.
        state2 = {"pid_calls": 0, "patch_calls": 0, "clicked": False}

        def fake_run_staged(*args, **_kw):
            if args[:2] == ("search", "--onlyvisible"):
                if "--pid" in args:
                    state2["pid_calls"] += 1
                    return cp(0, "1001\n1003\n" if state2["clicked"] else "1001\n")
                return cp(0, "1001\n")
            if args[:1] == ("getwindowname",):
                return cp(0, "Naptime Input\n")
            if args[:1] == ("getwindowgeometry",):
                return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
            if args[:1] == ("windowfocus",):
                return cp(0)
            if args[:1] == ("getwindowfocus",):
                return cp(0, "1001\n")
            if args[:1] == ("getwindowpid",):
                return cp(0, "4242\n")
            if args[:1] == ("getmouselocation",):
                return cp(0, "X=87\nY=88\n")
            if args[:1] == ("click",):
                state2["clicked"] = True
                return cp(0)
            return cp(0)

        bridge2 = self._make_bridge(fake_run_staged)

        def staged_patch(*_a, **_k):
            state2["patch_calls"] += 1
            # Call 1 = before; call 2 = unpainted window; calls 3+ = painted popup
            if state2["patch_calls"] >= 3:
                return b"\xe0\xe0\xe0" * 81
            return b"\x20\xe0\xc0" * 81

        bridge2.sample_root_patch = staged_patch  # type: ignore[method-assign]
        ack_ok = bridge2.handle_request(
            {
                "seq": "1",
                "gen": "1",
                "title": "Naptime Input",
                "action": "open_popup",
                "coord": "dm",
                "x": "48",
                "y": "112",
                "map_x": "0",
                "map_y": "0",
                "map_w": "160",
                "map_h": "160",
                "inner_w": "240",
                "inner_h": "240",
                "timeout": "0.4",
                "settle": "0.05",
            }
        )
        self.assertEqual(ack_ok["status"], "ok")
        self.assertEqual(ack_ok["popup_wid"], "1003")
        self.assertEqual(ack_ok["patch_changed"], 1)
        self.assertGreaterEqual(state2["patch_calls"], 4)

    def test_key_wait_windows_more_and_less_and_dismiss_popup(self) -> None:
        state = {"wids": ["1001", "1002"], "pid_polls": 0, "keys": [], "clicks": 0}

        def fake_run(*args, **_kw):
            if args[:2] == ("search", "--onlyvisible"):
                if "--pid" in args:
                    state["pid_polls"] += 1
                    return cp(0, "\n".join(state["wids"]) + "\n")
                return cp(0, "1001\n")
            if args[:1] == ("getwindowname",):
                return cp(0, "Naptime Input\n")
            if args[:1] == ("getwindowgeometry",):
                return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
            if args[:1] == ("windowfocus",):
                return cp(0)
            if args[:1] == ("getwindowfocus",):
                return cp(0, "1001\n")
            if args[:1] == ("getwindowpid",):
                return cp(0, "4242\n")
            if args[:1] == ("getmouselocation",):
                return cp(0, "X=320\nY=160\n")
            if args[:1] == ("key",):
                k = args[1]
                state["keys"].append(k)
                if k == "Right":
                    state["wids"] = ["1001", "1002", "1003"]
                elif k == "Return":
                    state["wids"] = ["1001"]
                elif k == "Escape" and len(state["wids"]) > 1:
                    state["wids"] = state["wids"][:-1]
                return cp(0)
            if args[:1] == ("click",):
                state["clicks"] += 1
                state["wids"] = ["1001"]
                return cp(0)
            return cp(0)

        bridge = self._make_bridge(fake_run)
        ack_right = bridge.handle_request(
            {
                "seq": "1",
                "gen": "1",
                "title": "Naptime Input",
                "action": "key",
                "key": "Right",
                "nofocus": "1",
                "wait_windows": "more",
                "wait_timeout": "0.15",
                "post_delay": "0.01",
            }
        )
        self.assertEqual(ack_right["status"], "ok")
        self.assertEqual(ack_right["window_changed"], 1)

        ack_ret = bridge.handle_request(
            {
                "seq": "2",
                "gen": "1",
                "title": "Naptime Input",
                "action": "key",
                "key": "Return",
                "nofocus": "1",
                "wait_windows": "less",
                "wait_timeout": "0.15",
                "post_delay": "0.01",
            }
        )
        self.assertEqual(ack_ret["status"], "ok")
        self.assertEqual(ack_ret["window_changed"], 1)

        # Clean dismiss_popup with force=0 sends no keys
        state["keys"].clear()
        ack_noop = bridge.handle_request(
            {"seq": "3", "gen": "1", "title": "Naptime Input", "action": "dismiss_popup"}
        )
        self.assertEqual(ack_noop["status"], "ok")
        self.assertEqual(ack_noop["dismissed"], 0)
        self.assertEqual(ack_noop["remaining_wids"], 0)
        self.assertEqual(state["keys"], [])

        # Nested popup (2 extra windows) dismissed by two Escapes
        state["wids"] = ["1001", "1002", "1003"]
        ack_dism = bridge.handle_request(
            {"seq": "4", "gen": "1", "title": "Naptime Input", "action": "dismiss_popup", "force": "1"}
        )
        self.assertEqual(ack_dism["status"], "ok")
        self.assertEqual(ack_dism["dismissed"], 2)
        self.assertEqual(ack_dism["remaining_wids"], 0)
        self.assertEqual(state["keys"], ["Escape", "Escape"])

        # Force=1 when no extra windows still sends 2 defensive Escapes
        state["keys"].clear()
        ack_force = bridge.handle_request(
            {"seq": "5", "gen": "1", "title": "Naptime Input", "action": "dismiss_popup", "force": "1"}
        )
        self.assertEqual(ack_force["status"], "ok")
        self.assertEqual(ack_force["dismissed"], 2)
        self.assertEqual(state["keys"], ["Escape", "Escape"])

    def test_select_popup_item_retries_stolen_clicks_and_closes(self) -> None:
        # Simulate BYOND WM_TIMER stealing the first submenu click AND the first item click;
        # select_popup_item must retry pointer clicks using real popup geometry and close cleanly.
        state = {"wids": ["1001", "1002"], "clicks": [], "ptr": (0, 0)}

        def fake_run(*args, **_kw):
            if args[:2] == ("search", "--onlyvisible"):
                if "--pid" in args:
                    return cp(0, "\n".join(state["wids"]) + "\n")
                return cp(0, "1001\n")
            if args[:1] == ("getwindowname",):
                return cp(0, "Naptime Input\n")
            if args[:1] == ("getwindowgeometry",):
                wid = args[2]
                if wid == "1001":
                    return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
                if wid == "1002":
                    return cp(0, "WINDOW=1002\nX=151\nY=88\nWIDTH=120\nHEIGHT=26\n")
                if wid == "1003":
                    return cp(0, "WINDOW=1003\nX=269\nY=88\nWIDTH=124\nHEIGHT=40\n")
            if args[:1] == ("getwindowpid",):
                return cp(0, "4242\n")
            if args[:1] == ("getwindowfocus",):
                return cp(0, "1001\n")
            if args[:1] == ("mousemove",):
                state["ptr"] = (int(args[1]), int(args[2]))
                return cp(0)
            if args[:1] == ("getmouselocation",):
                return cp(0, f"X={state['ptr'][0]}\nY={state['ptr'][1]}\n")
            if args[:1] == ("click",):
                state["clicks"].append(state["ptr"])
                # Click 1 stolen; click 2 opens submenu 1003; click 3 stolen; click 4 closes all
                if len(state["clicks"]) == 2:
                    state["wids"] = ["1001", "1002", "1003"]
                elif len(state["clicks"]) == 4:
                    state["wids"] = ["1001"]
                return cp(0)
            return cp(0)

        bridge = self._make_bridge(fake_run)
        ack = bridge.handle_request(
            {
                "seq": "1",
                "gen": "1",
                "title": "Naptime Input",
                "action": "select_popup_item",
                "popup_wid": "1002",
                "subrow": "2",
                "subcount": "2",
                "timeout": "2.0",
            }
        )
        self.assertEqual(ack["status"], "ok", ack)
        self.assertEqual(ack["popup_wid"], "1002")
        self.assertEqual(ack["submenu_wid"], "1003")
        self.assertEqual(ack["closed"], 1)
        # First 2 clicks target row 1 of popup 1002; next 2 clicks target row 2 of submenu 1003 (Y=88+30=118)
        self.assertEqual(state["clicks"][:2], [(181, 101), (181, 101)])
        self.assertEqual(state["clicks"][2:], [(299, 118), (299, 118)])

    def test_select_popup_item_requires_verified_submenu_click_and_excludes_siblings(self) -> None:
        # (a1) {1001,1002} x2 -> {1001,1002,1003} -> {1001} without submenu click -> MUST fail
        # (a2) Replacing the last query with exit 2 empty stdout -> MUST fail
        for final_resp in (cp(0, "1001\n"), cp(2, "")):
            with self.subTest(final_rc=final_resp.returncode):
                seq = [cp(0, "1001\n1002\n"), cp(0, "1001\n1002\n"), cp(0, "1001\n1002\n1003\n"), final_resp]
                state = {"idx": 0, "ptr": (0, 0), "clicks": []}

                def fake_run(*args, _seq=seq, _st=state, **_kw):
                    if args[:2] == ("search", "--onlyvisible"):
                        if "--pid" in args:
                            i = min(_st["idx"], len(_seq) - 1)
                            _st["idx"] += 1
                            return _seq[i]
                        return cp(0, "1001\n")
                    if args[:1] == ("getwindowname",):
                        return cp(0, "Naptime Input\n")
                    if args[:1] == ("getwindowgeometry",):
                        w = args[2]
                        if w == "1001":
                            return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
                        if w == "1002":
                            return cp(0, "WINDOW=1002\nX=151\nY=88\nWIDTH=120\nHEIGHT=26\n")
                        if w == "1003":
                            return cp(0, "WINDOW=1003\nX=269\nY=88\nWIDTH=124\nHEIGHT=40\n")
                    if args[:1] == ("getwindowpid",):
                        return cp(0, "4242\n")
                    if args[:1] == ("getwindowfocus",):
                        return cp(0, "1001\n")
                    if args[:1] == ("mousemove",):
                        _st["ptr"] = (int(args[1]), int(args[2]))
                        return cp(0)
                    if args[:1] == ("getmouselocation",):
                        return cp(0, f"X={_st['ptr'][0]}\nY={_st['ptr'][1]}\n")
                    if args[:1] == ("click",):
                        _st["clicks"].append(_st["ptr"])
                        return cp(0)
                    return cp(0)

                bridge = self._make_bridge(fake_run)
                ack = bridge.handle_request(
                    {
                        "seq": "1",
                        "gen": "1",
                        "title": "Naptime Input",
                        "action": "select_popup_item",
                        "popup_wid": "1002",
                        "subrow": "2",
                        "subcount": "2",
                        "timeout": "1.0",
                    }
                )
                self.assertEqual(ack["status"], "error", ack)
                # Must never click on submenu coords (299, 118) or report closed=1
                self.assertNotIn((299, 118), state["clicks"])

        # (a3) Post-item-click query fails (exit 2 empty stdout) -> MUST fail (not ok, closed=1)
        st_post = {"wids": ["1001", "1002"], "ptr": (0, 0), "clicks": 0, "fail_next": False}

        def fake_run_post_err(*args, **_kw):
            if args[:2] == ("search", "--onlyvisible"):
                if "--pid" in args:
                    if st_post["fail_next"]:
                        return cp(2, "")
                    return cp(0, "\n".join(st_post["wids"]) + "\n")
                return cp(0, "1001\n")
            if args[:1] == ("getwindowname",):
                return cp(0, "Naptime Input\n")
            if args[:1] == ("getwindowgeometry",):
                w = args[2]
                if w == "1001":
                    return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
                if w == "1002":
                    return cp(0, "WINDOW=1002\nX=151\nY=88\nWIDTH=120\nHEIGHT=26\n")
                if w == "1003":
                    return cp(0, "WINDOW=1003\nX=269\nY=88\nWIDTH=124\nHEIGHT=40\n")
            if args[:1] == ("getwindowpid",):
                return cp(0, "4242\n")
            if args[:1] == ("getwindowfocus",):
                return cp(0, "1001\n")
            if args[:1] == ("mousemove",):
                st_post["ptr"] = (int(args[1]), int(args[2]))
                return cp(0)
            if args[:1] == ("getmouselocation",):
                return cp(0, f"X={st_post['ptr'][0]}\nY={st_post['ptr'][1]}\n")
            if args[:1] == ("click",):
                st_post["clicks"] += 1
                if st_post["clicks"] == 1:
                    st_post["wids"] = ["1001", "1002", "1003"]
                elif st_post["clicks"] == 2:
                    st_post["fail_next"] = True
                return cp(0)
            return cp(0)

        bridge_post = self._make_bridge(fake_run_post_err)
        ack_post = bridge_post.handle_request(
            {
                "seq": "1",
                "gen": "1",
                "title": "Naptime Input",
                "action": "select_popup_item",
                "popup_wid": "1002",
                "subrow": "2",
                "subcount": "2",
                "timeout": "1.0",
            }
        )
        self.assertEqual(ack_post["status"], "error", ack_post)
        self.assertIn("pid_windows_query_failed", str(ack_post["detail"]))

        # (a4) Pre-existing same-PID sibling 1004 is excluded from submenu discovery
        st_sib = {"wids": ["1001", "1002", "1004"], "ptr": (0, 0), "clicks": []}

        def fake_run_sib(*args, **_kw):
            if args[:2] == ("search", "--onlyvisible"):
                if "--pid" in args:
                    return cp(0, "\n".join(st_sib["wids"]) + "\n")
                return cp(0, "1001\n")
            if args[:1] == ("getwindowname",):
                return cp(0, "Naptime Input\n")
            if args[:1] == ("getwindowgeometry",):
                w = args[2]
                if w == "1001":
                    return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
                if w == "1002":
                    return cp(0, "WINDOW=1002\nX=151\nY=88\nWIDTH=120\nHEIGHT=26\n")
                if w == "1003":
                    return cp(0, "WINDOW=1003\nX=269\nY=88\nWIDTH=124\nHEIGHT=40\n")
                if w == "1004":
                    raise AssertionError("pre-existing sibling 1004 must never be queried as submenu")
            if args[:1] == ("getwindowpid",):
                return cp(0, "4242\n")
            if args[:1] == ("getwindowfocus",):
                return cp(0, "1001\n")
            if args[:1] == ("mousemove",):
                st_sib["ptr"] = (int(args[1]), int(args[2]))
                return cp(0)
            if args[:1] == ("getmouselocation",):
                return cp(0, f"X={st_sib['ptr'][0]}\nY={st_sib['ptr'][1]}\n")
            if args[:1] == ("click",):
                st_sib["clicks"].append(st_sib["ptr"])
                if len(st_sib["clicks"]) == 1:
                    st_sib["wids"] = ["1001", "1002", "1004", "1003"]
                elif len(st_sib["clicks"]) == 2:
                    st_sib["wids"] = ["1001", "1004"]
                return cp(0)
            return cp(0)

        bridge_sib = self._make_bridge(fake_run_sib)
        ack_sib = bridge_sib.handle_request(
            {
                "seq": "1",
                "gen": "1",
                "title": "Naptime Input",
                "action": "select_popup_item",
                "popup_wid": "1002",
                "subrow": "2",
                "subcount": "2",
                "timeout": "1.0",
            }
        )
        self.assertEqual(ack_sib["status"], "ok", ack_sib)
        self.assertEqual(ack_sib["submenu_wid"], "1003")
        self.assertEqual(ack_sib["closed"], 1)

    def test_select_popup_item_fails_without_click_when_submenu_vanishes_during_move(self) -> None:
        # Fake-clock control + regression: if submenu 1003 vanishes during mousemove 299 118
        # before the first item click, select_popup_item must fail with ZERO item clicks dispatched.
        def run_case(mode: str, timeout_s: str = "0.1"):
            clock = {"now": 500.0}
            state = {
                "wids": ["1001", "1002"],
                "clicks": [],
                "ptr": (0, 0),
                "sub_moves": 0,
            }

            def fake_sleep(dur: float) -> None:
                clock["now"] += dur

            def fake_run(*args, **_kw):
                if args[:2] == ("search", "--onlyvisible"):
                    if "--pid" in args:
                        return cp(0, "\n".join(state["wids"]) + "\n")
                    return cp(0, "1001\n")
                if args[:1] == ("getwindowname",):
                    return cp(0, "Naptime Input\n")
                if args[:1] == ("getwindowgeometry",):
                    w = args[2]
                    if w == "1001":
                        return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
                    if w == "1002":
                        return cp(0, "WINDOW=1002\nX=151\nY=88\nWIDTH=120\nHEIGHT=26\n")
                    if w == "1003":
                        return cp(0, "WINDOW=1003\nX=269\nY=88\nWIDTH=124\nHEIGHT=40\n")
                if args[:1] == ("getwindowpid",):
                    return cp(0, "4242\n")
                if args[:1] == ("getwindowfocus",):
                    return cp(0, "1001\n")
                if args[:1] == ("mousemove",):
                    mx, my = int(args[1]), int(args[2])
                    state["ptr"] = (mx, my)
                    if (mx, my) == (299, 118):
                        state["sub_moves"] += 1
                        if mode == "vanish_before_first_click" and state["sub_moves"] == 1:
                            state["wids"] = ["1001"]
                        elif mode == "close_during_retry_move" and state["sub_moves"] == 2:
                            state["wids"] = ["1001"]
                    return cp(0)
                if args[:1] == ("getmouselocation",):
                    return cp(0, f"X={state['ptr'][0]}\nY={state['ptr'][1]}\n")
                if args[:1] == ("click",):
                    state["clicks"].append(state["ptr"])
                    if len(state["clicks"]) == 1:
                        state["wids"] = ["1001", "1002", "1003"]
                    elif len(state["clicks"]) == 2 and mode == "control":
                        state["wids"] = ["1001"]
                    elif len(state["clicks"]) == 2 and mode == "close_during_retry_move":
                        state["ptr"] = (10, 10)
                    return cp(0)
                return cp(0)

            bridge = self._make_bridge(fake_run)
            with (
                mock.patch.object(ib.time, "monotonic", side_effect=lambda: clock["now"]),
                mock.patch.object(ib.time, "sleep", side_effect=fake_sleep),
            ):
                ack = bridge.handle_request(
                    {
                        "seq": "1",
                        "gen": "1",
                        "title": "Naptime Input",
                        "action": "select_popup_item",
                        "popup_wid": "1002",
                        "subrow": "2",
                        "subcount": "2",
                        "timeout": timeout_s,
                    }
                )
            return ack, state, clock["now"] - 500.0

        # Control succeeds at 60 ms with parent click + single item click
        ack_ok, st_ok, elapsed_ok = run_case("control")
        self.assertEqual(ack_ok["status"], "ok", ack_ok)
        self.assertEqual(ack_ok["closed"], 1)
        self.assertEqual(st_ok["clicks"], [(181, 101), (299, 118)])
        self.assertAlmostEqual(elapsed_ok, 0.06, places=6)

        # Submenu vanishes during mousemove 299 118 before first item click -> MUST fail with ZERO item clicks
        ack_vanish, st_vanish, _ = run_case("vanish_before_first_click")
        self.assertEqual(ack_vanish["status"], "error", ack_vanish)
        self.assertIn("popup_submenu_closed_without_item_click", str(ack_vanish["detail"]))
        self.assertEqual(st_vanish["clicks"], [(181, 101)])

        # After a first item click already fired, submenu finishing closure during retry move is accepted cleanly
        ack_retry, st_retry, _ = run_case("close_during_retry_move", timeout_s="1.0")
        self.assertEqual(ack_retry["status"], "ok", ack_retry)
        self.assertEqual(ack_retry["closed"], 1)
        self.assertEqual(st_retry["clicks"], [(181, 101), (299, 118)])

    def test_select_popup_item_caps_final_focus_timeout_and_enforces_deadline(self) -> None:
        # With 100 ms budget and 60 ms elapsed before final getwindowfocus, getwindowfocus must be
        # capped to <= 40 ms remaining (never 5.0 s) and exceeding the deadline must return error.
        for focus_mode in ("slow_return", "timeout_expired"):
            with self.subTest(focus_mode=focus_mode):
                clock = {"now": 600.0}
                state = {"wids": ["1001", "1002"], "clicks": [], "ptr": (0, 0)}
                focus_timeouts: list[float] = []

                def fake_sleep(dur: float, _clk=clock) -> None:
                    _clk["now"] += dur

                def fake_run(*args, _mode=focus_mode, _clk=clock, _st=state, _ft=focus_timeouts, **kw):
                    if args[:2] == ("search", "--onlyvisible"):
                        if "--pid" in args:
                            return cp(0, "\n".join(_st["wids"]) + "\n")
                        return cp(0, "1001\n")
                    if args[:1] == ("getwindowname",):
                        return cp(0, "Naptime Input\n")
                    if args[:1] == ("getwindowgeometry",):
                        w = args[2]
                        if w == "1001":
                            return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
                        if w == "1002":
                            return cp(0, "WINDOW=1002\nX=151\nY=88\nWIDTH=120\nHEIGHT=26\n")
                        if w == "1003":
                            return cp(0, "WINDOW=1003\nX=269\nY=88\nWIDTH=124\nHEIGHT=40\n")
                    if args[:1] == ("getwindowpid",):
                        return cp(0, "4242\n")
                    if args[:1] == ("getwindowfocus",):
                        _ft.append(float(kw["timeout"]))
                        if _mode == "timeout_expired":
                            raise subprocess.TimeoutExpired(cmd=["xdotool", "getwindowfocus"], timeout=kw["timeout"])
                        _clk["now"] += 0.15
                        return cp(0, "1001\n")
                    if args[:1] == ("mousemove",):
                        _st["ptr"] = (int(args[1]), int(args[2]))
                        return cp(0)
                    if args[:1] == ("getmouselocation",):
                        return cp(0, f"X={_st['ptr'][0]}\nY={_st['ptr'][1]}\n")
                    if args[:1] == ("click",):
                        _st["clicks"].append(_st["ptr"])
                        if len(_st["clicks"]) == 1:
                            _st["wids"] = ["1001", "1002", "1003"]
                        elif len(_st["clicks"]) == 2:
                            _st["wids"] = ["1001"]
                        return cp(0)
                    return cp(0)

                bridge = self._make_bridge(fake_run)
                with (
                    mock.patch.object(ib.time, "monotonic", side_effect=lambda _c=clock: _c["now"]),
                    mock.patch.object(ib.time, "sleep", side_effect=fake_sleep),
                ):
                    ack = bridge.handle_request(
                        {
                            "seq": "1",
                            "gen": "1",
                            "title": "Naptime Input",
                            "action": "select_popup_item",
                            "popup_wid": "1002",
                            "subrow": "2",
                            "subcount": "2",
                            "timeout": "0.1",
                        }
                    )
                self.assertEqual(ack["status"], "error", ack)
                self.assertIn("popup_select_timeout:final_focus", str(ack["detail"]))
                self.assertEqual(len(focus_timeouts), 1)
                self.assertAlmostEqual(focus_timeouts[0], 0.04, places=6)
                self.assertLessEqual(focus_timeouts[0], 0.04 + 1e-6)

    def test_dismiss_popup_propagates_move_failure_checks_focus_and_rejects_stuck(self) -> None:
        # (b1) Stuck {1001,1002} + mousemove failure -> MUST NOT click stale pointer, MUST return error
        st = {"clicks": 0, "escapes": 0, "focus": "1001", "move_fails": True}

        def fake_run(*args, **_kw):
            if args[:2] == ("search", "--onlyvisible"):
                if "--pid" in args:
                    return cp(0, "1001\n1002\n")
                return cp(0, "1001\n")
            if args[:1] == ("getwindowname",):
                return cp(0, "Naptime Input\n")
            if args[:1] == ("getwindowgeometry",):
                return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
            if args[:1] == ("getwindowpid",):
                return cp(0, "4242\n" if args[1] in ("1001", "1002") else "9999\n")
            if args[:1] == ("getwindowfocus",):
                return cp(0, f"{st['focus']}\n")
            if args[:1] == ("windowfocus",):
                return cp(0)
            if args[:1] == ("mousemove",):
                if st["move_fails"]:
                    raise RuntimeError("mousemove_boom")
                return cp(0)
            if args[:1] == ("getmouselocation",):
                return cp(0, "X=10\nY=10\n" if st["move_fails"] else "X=320\nY=160\n")
            if args[:1] == ("key",):
                st["escapes"] += 1
                return cp(0)
            if args[:1] == ("click",):
                st["clicks"] += 1
                return cp(0)
            return cp(0)

        bridge = self._make_bridge(fake_run)
        ack_mv = bridge.handle_request(
            {"seq": "1", "gen": "1", "title": "Naptime Input", "action": "dismiss_popup", "attempts": "2"}
        )
        self.assertEqual(ack_mv["status"], "error", ack_mv)
        self.assertIn("mousemove_boom", str(ack_mv["detail"]))
        self.assertEqual(st["clicks"], 0)

        # (b2) Even when mousemove + outside click succeed, stuck {1001,1002} MUST fail (not ok, remaining_wids=1)
        st["move_fails"] = False
        st["clicks"] = 0
        ack_stuck = bridge.handle_request(
            {"seq": "2", "gen": "1", "title": "Naptime Input", "action": "dismiss_popup", "attempts": "2"}
        )
        self.assertEqual(ack_stuck["status"], "error", ack_stuck)
        self.assertIn("dismiss_popup_stuck", str(ack_stuck["detail"]))
        self.assertEqual(st["clicks"], 1)

        # (b3) Foreign window keeps focus -> MUST fail BEFORE sending Escape
        st["focus"] = "9999"
        st["escapes"] = 0
        ack_focus = bridge.handle_request(
            {"seq": "3", "gen": "1", "title": "Naptime Input", "action": "dismiss_popup", "attempts": "2"}
        )
        self.assertEqual(ack_focus["status"], "error", ack_focus)
        self.assertIn("focus_mismatch", str(ack_focus["detail"]))
        self.assertEqual(st["escapes"], 0)

    def test_key_wait_windows_rejects_query_error_and_non_ascii_zero_ids(self) -> None:
        # (c1) key=Return, wait_windows=less: {1001,1002} -> exit 2 empty stdout MUST fail (not window_changed=1)
        st = {"sent_key": False}

        def fake_run_err(*args, **_kw):
            if args[:2] == ("search", "--onlyvisible"):
                if "--pid" in args:
                    return cp(2, "") if st["sent_key"] else cp(0, "1001\n1002\n")
                return cp(0, "1001\n")
            if args[:1] == ("getwindowname",):
                return cp(0, "Naptime Input\n")
            if args[:1] == ("getwindowgeometry",):
                return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
            if args[:1] == ("getwindowpid",):
                return cp(0, "4242\n")
            if args[:1] == ("getwindowfocus",):
                return cp(0, "1001\n")
            if args[:1] == ("key",):
                st["sent_key"] = True
                return cp(0)
            return cp(0)

        bridge_err = self._make_bridge(fake_run_err)
        ack_err = bridge_err.handle_request(
            {
                "seq": "1",
                "gen": "1",
                "title": "Naptime Input",
                "action": "key",
                "key": "Return",
                "nofocus": "1",
                "wait_windows": "less",
                "wait_timeout": "0.15",
            }
        )
        self.assertEqual(ack_err["status"], "error", ack_err)
        self.assertIn("pid_windows_query_failed", str(ack_err["detail"]))

        # (c2) Non-ASCII / zero IDs (PID '０', popup '0', submenu '٣') MUST be rejected before dispatch
        for label, pid_out, wids_seq, popup_req in (
            ("fullwidth_zero_pid", "０\n", ["1001\n1002\n"], "1002"),
            ("zero_popup_wid", "4242\n", ["1001\n0\n"], "0"),
            ("arabic_submenu_wid", "4242\n", ["1001\n1002\n", "1001\n1002\n٣\n"], "1002"),
        ):
            with self.subTest(case=label):
                s = {"idx": 0, "clicks": 0, "ptr": (0, 0)}

                def fake_run_bad(*args, _pid=pid_out, _wseq=wids_seq, _s=s, **_kw):
                    if args[:2] == ("search", "--onlyvisible"):
                        if "--pid" in args:
                            i = min(_s["idx"], len(_wseq) - 1)
                            _s["idx"] += 1
                            return cp(0, _wseq[i])
                        return cp(0, "1001\n")
                    if args[:1] == ("getwindowname",):
                        return cp(0, "Naptime Input\n")
                    if args[:1] == ("getwindowgeometry",):
                        return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
                    if args[:1] == ("getwindowpid",):
                        return cp(0, _pid)
                    if args[:1] == ("getwindowfocus",):
                        return cp(0, "1001\n")
                    if args[:1] == ("mousemove",):
                        _s["ptr"] = (int(args[1]), int(args[2]))
                        return cp(0)
                    if args[:1] == ("getmouselocation",):
                        return cp(0, f"X={_s['ptr'][0]}\nY={_s['ptr'][1]}\n")
                    if args[:1] == ("click",):
                        _s["clicks"] += 1
                        return cp(0)
                    return cp(0)

                b = self._make_bridge(fake_run_bad)
                ack_bad = b.handle_request(
                    {
                        "seq": "1",
                        "gen": "1",
                        "title": "Naptime Input",
                        "action": "select_popup_item",
                        "popup_wid": popup_req,
                        "subrow": "1",
                        "subcount": "2",
                        "timeout": "0.5",
                    }
                )
                self.assertEqual(ack_bad["status"], "error", ack_bad)
                if label in ("fullwidth_zero_pid", "zero_popup_wid"):
                    self.assertEqual(s["clicks"], 0)

        # (c3) Unused nt_in_popup_key helper is removed while active popup helpers remain
        helper_src = (Path(ib.__file__).resolve().parent / "input_helper.dm").read_text(encoding="utf-8")
        self.assertNotIn("/proc/nt_in_popup_key(", helper_src)
        self.assertIn("/proc/nt_in_select_popup_item(", helper_src)
        self.assertIn("/proc/nt_in_dismiss_popup(", helper_src)

    def test_open_popup_requires_completed_settle_and_select_popup_enforces_deadline(self) -> None:
        # (d1) Fake clock: open_popup patch changes at 1.98s on 2.0s timeout (80ms settle) -> MUST fail
        clk = {"t": 100.0}

        def fake_mono() -> float:
            return clk["t"]

        def fake_sleep(dt: float) -> None:
            clk["t"] += max(0.0, dt)

        def fake_run_open(*args, **_kw):
            if args[:2] == ("search", "--onlyvisible"):
                return cp(0, "1001\n")
            if args[:1] == ("getwindowname",):
                return cp(0, "Naptime Input\n")
            if args[:1] == ("getwindowgeometry",):
                return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
            if args[:1] == ("getwindowpid",):
                return cp(0, "4242\n")
            if args[:1] == ("getwindowfocus",):
                return cp(0, "1001\n")
            if args[:1] == ("getmouselocation",):
                return cp(0, "X=87\nY=88\n")
            if args[:1] == ("click",):
                clk["t"] = 100.0
                return cp(0)
            return cp(0)

        bridge = self._make_bridge(fake_run_open)
        patch_calls = {"n": 0}

        def late_patch(*_a, **_k):
            patch_calls["n"] += 1
            if patch_calls["n"] == 1:
                return b"\x20\xe0\xc0" * 81
            # Change root patch only at/after 1.98s (only 20ms left before 2.0s deadline, < 80ms settle)
            if clk["t"] >= 101.97:
                return b"\xe0\xe0\xe0" * 81
            return b"\x20\xe0\xc0" * 81

        bridge.sample_root_patch = late_patch  # type: ignore[method-assign]
        with mock.patch.object(ib.time, "monotonic", side_effect=fake_mono), mock.patch.object(
            ib.time, "sleep", side_effect=fake_sleep
        ):
            ack_unsettle = bridge.handle_request(
                {
                    "seq": "1",
                    "gen": "1",
                    "title": "Naptime Input",
                    "action": "open_popup",
                    "coord": "dm",
                    "x": "48",
                    "y": "112",
                    "map_x": "0",
                    "map_y": "0",
                    "map_w": "160",
                    "map_h": "160",
                    "inner_w": "240",
                    "inner_h": "240",
                    "timeout": "2.0",
                    "settle": "0.08",
                }
            )
        self.assertEqual(ack_unsettle["status"], "error", ack_unsettle)
        self.assertIn("popup_not_settled", str(ack_unsettle["detail"]))

        # (d2) Non-finite durations rejected BEFORE clicking
        clk_clicks = {"n": 0}

        def fake_run_nan(*args, **_kw):
            if args[:1] == ("click",):
                clk_clicks["n"] += 1
            return fake_run_open(*args, **_kw)

        bridge_nan = self._make_bridge(fake_run_nan)
        for bad_field, bad_val in (("timeout", "nan"), ("timeout", "inf"), ("settle", "nan")):
            ack_nan = bridge_nan.handle_request(
                {
                    "seq": "1",
                    "gen": "1",
                    "title": "Naptime Input",
                    "action": "open_popup",
                    "coord": "dm",
                    "x": "48",
                    "y": "112",
                    "map_x": "0",
                    "map_y": "0",
                    "map_w": "160",
                    "map_h": "160",
                    "inner_w": "240",
                    "inner_h": "240",
                    bad_field: bad_val,
                }
            )
            self.assertEqual(ack_nan["status"], "error", ack_nan)
            self.assertIn("invalid_", str(ack_nan["detail"]))
        self.assertEqual(clk_clicks["n"], 0)

        # (d3) select_popup_item with 100ms timeout and 110ms delayed PID search -> MUST fail with ZERO clicks
        clk2 = {"t": 200.0}
        sel_state = {"pid_searches": 0, "clicks": 0, "timeouts": []}

        def fake_run_sel(*args, **kw):
            if args[:2] == ("search", "--onlyvisible"):
                if "--pid" in args:
                    sel_state["pid_searches"] += 1
                    sel_state["timeouts"].append(kw.get("timeout"))
                    clk2["t"] += 0.11
                    return cp(0, "1001\n1002\n")
                return cp(0, "1001\n")
            if args[:1] == ("getwindowname",):
                return cp(0, "Naptime Input\n")
            if args[:1] == ("getwindowgeometry",):
                return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
            if args[:1] == ("getwindowpid",):
                sel_state["timeouts"].append(kw.get("timeout"))
                return cp(0, "4242\n")
            if args[:1] == ("getwindowfocus",):
                return cp(0, "1001\n")
            if args[:1] == ("click",):
                sel_state["clicks"] += 1
                return cp(0)
            return cp(0)

        bridge_sel = self._make_bridge(fake_run_sel)
        with mock.patch.object(ib.time, "monotonic", side_effect=lambda: clk2["t"]), mock.patch.object(
            ib.time, "sleep", side_effect=lambda dt: clk2.__setitem__("t", clk2["t"] + max(0.0, dt))
        ):
            ack_sel = bridge_sel.handle_request(
                {
                    "seq": "1",
                    "gen": "1",
                    "title": "Naptime Input",
                    "action": "select_popup_item",
                    "popup_wid": "1002",
                    "subrow": "2",
                    "subcount": "2",
                    "timeout": "0.1",
                }
            )
        self.assertEqual(ack_sel["status"], "error", ack_sel)
        self.assertIn("popup_select_timeout", str(ack_sel["detail"]))
        self.assertEqual(sel_state["clicks"], 0)
        self.assertTrue(all(t is not None and t <= 0.1 + 1e-6 for t in sel_state["timeouts"]))

    def test_list_windows_clean_nomatch_and_match(self) -> None:
        # Clean no-match: xdotool search returns rc=1 with empty stdout and empty stderr.
        def fake_nomatch(*args, **_kw):
            if args[:2] == ("search", "--onlyvisible"):
                return cp(1, "", "")
            return cp(0)

        bridge_nm = self._make_bridge(fake_nomatch)
        ack_nm = bridge_nm.handle_request(
            {"seq": "1", "gen": "1", "title": "Naptime Input", "action": "list_windows", "pattern": "click"}
        )
        self.assertEqual(ack_nm["status"], "ok")
        self.assertEqual(ack_nm["count"], 0)
        self.assertEqual(ack_nm["windows"], "")

        # Clean match: xdotool search returns rc=0 with window ID and clean getwindowname.
        def fake_match(*args, **_kw):
            if args[:2] == ("search", "--onlyvisible"):
                return cp(0, "1001\n", "")
            if args[:1] == ("getwindowname",):
                return cp(0, "click\n", "")
            return cp(0)

        bridge_m = self._make_bridge(fake_match)
        ack_m = bridge_m.handle_request(
            {"seq": "2", "gen": "1", "title": "Naptime Input", "action": "list_windows", "pattern": "click"}
        )
        self.assertEqual(ack_m["status"], "ok")
        self.assertEqual(ack_m["count"], 1)
        self.assertEqual(ack_m["windows"], "1001:click")

    def test_list_windows_rejects_failed_queries_and_stderr(self) -> None:
        # Exit 2 with error and empty stdout must return status=error (never count=0).
        for bad_res in (
            cp(2, "", "X11 connection error\n"),
            cp(2, "", ""),
            cp(1, "", "Invalid regex\n"),
            cp(1, "1001\n", ""),
            cp(0, "", "XGetWindowProperty failed\n"),
        ):
            def fake_bad(*args, _bad=bad_res, **_kw):
                if args[:2] == ("search", "--onlyvisible"):
                    return _bad
                return cp(0)

            bridge = self._make_bridge(fake_bad)
            ack = bridge.handle_request(
                {"seq": "1", "gen": "1", "title": "Naptime Input", "action": "list_windows", "pattern": "click"}
            )
            self.assertEqual(ack["status"], "error", f"Expected error for {bad_res!r}, got {ack!r}")
            self.assertIn("list_windows_search_failed", str(ack["detail"]))

        # getwindowname error must also fail closed rather than returning an empty name.
        def fake_bad_name(*args, **_kw):
            if args[:2] == ("search", "--onlyvisible"):
                return cp(0, "1001\n", "")
            if args[:1] == ("getwindowname",):
                return cp(1, "", "BadWindow\n")
            return cp(0)

        bridge_bn = self._make_bridge(fake_bad_name)
        ack_bn = bridge_bn.handle_request(
            {"seq": "2", "gen": "1", "title": "Naptime Input", "action": "list_windows", "pattern": "click"}
        )
        self.assertEqual(ack_bn["status"], "error")
        self.assertIn("list_windows_name_failed", str(ack_bn["detail"]))

    def test_no_sync_flag_on_mousemove_and_windowfocus(self) -> None:
        calls: list[tuple] = []
        focus = {"wid": "9999"}
        ptr = {"x": 10, "y": 20}

        def fake_run(*args, **_kw):
            calls.append(args)
            if args[:2] == ("search", "--onlyvisible"):
                return cp(0, "1001\n")
            if args[:1] == ("getwindowname",):
                return cp(0, "Naptime Input\n")
            if args[:1] == ("getwindowgeometry",):
                return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
            if args[:1] == ("windowfocus",):
                self.assertNotIn("--sync", args)
                focus["wid"] = args[1]
                return cp(0)
            if args[:1] == ("getwindowfocus",):
                return cp(0, f"{focus['wid']}\n")
            if args[:1] == ("mousemove",):
                self.assertNotIn("--sync", args)
                ptr["x"], ptr["y"] = int(args[1]), int(args[2])
                return cp(0)
            if args[:1] == ("getmouselocation",):
                return cp(0, f"X={ptr['x']}\nY={ptr['y']}\n")
            return cp(0)

        bridge = self._make_bridge(fake_run)
        ack = bridge.handle_request(
            {
                "seq": "1",
                "gen": "1",
                "title": "Naptime Input",
                "action": "click",
                "coord": "dm",
                "x": "48",
                "y": "112",
                "map_x": "0",
                "map_y": "0",
                "map_w": "160",
                "map_h": "160",
                "inner_w": "240",
                "inner_h": "240",
            }
        )
        self.assertEqual(ack["status"], "ok")
        self.assertEqual(ack["focus_wid"], "1001")
        self.assertEqual(ack["ptr_x"], 87)
        self.assertEqual(ack["ptr_y"], 88)
        self.assertTrue(any(c[:1] == ("windowfocus",) for c in calls))
        self.assertTrue(any(c[:1] == ("mousemove",) for c in calls))
        for c in calls:
            self.assertNotIn("--sync", c)

    def test_already_focused_and_at_coords_skip_windowfocus_and_mousemove(self) -> None:
        focus_calls: list[tuple] = []
        move_calls: list[tuple] = []

        def fake_run(*args, **_kw):
            if args[:2] == ("search", "--onlyvisible"):
                return cp(0, "1001\n")
            if args[:1] == ("getwindowname",):
                return cp(0, "Naptime Input\n")
            if args[:1] == ("getwindowgeometry",):
                return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
            if args[:1] == ("windowfocus",):
                focus_calls.append(args)
                return cp(0)
            if args[:1] == ("getwindowfocus",):
                return cp(0, "1001\n")
            if args[:1] == ("mousemove",):
                move_calls.append(args)
                return cp(0)
            if args[:1] == ("getmouselocation",):
                return cp(0, "X=87\nY=88\n")
            return cp(0)

        bridge = self._make_bridge(fake_run)
        ack = bridge.handle_request(
            {
                "seq": "1",
                "gen": "1",
                "title": "Naptime Input",
                "action": "click",
                "coord": "dm",
                "x": "48",
                "y": "112",
                "map_x": "0",
                "map_y": "0",
                "map_w": "160",
                "map_h": "160",
                "inner_w": "240",
                "inner_h": "240",
            }
        )
        self.assertEqual(ack["status"], "ok")
        self.assertEqual(focus_calls, [])
        self.assertEqual(move_calls, [])

    def test_delayed_pointer_and_focus_arrival_passes(self) -> None:
        focus_polls = {"n": 0}
        ptr_polls = {"n": 0}
        move_calls: list[tuple] = []
        focus_calls: list[tuple] = []

        def fake_run(*args, **_kw):
            if args[:2] == ("search", "--onlyvisible"):
                return cp(0, "1001\n")
            if args[:1] == ("getwindowname",):
                return cp(0, "Naptime Input\n")
            if args[:1] == ("getwindowgeometry",):
                return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
            if args[:1] == ("windowfocus",):
                focus_calls.append(args)
                return cp(0)
            if args[:1] == ("getwindowfocus",):
                focus_polls["n"] += 1
                # Initial check + first 2 polls return old wid; 3rd poll after windowfocus succeeds
                return cp(0, "1001\n" if focus_polls["n"] >= 4 else "9999\n")
            if args[:1] == ("mousemove",):
                move_calls.append(args)
                return cp(0)
            if args[:1] == ("getmouselocation",):
                ptr_polls["n"] += 1
                # Wait until mousemove has been issued, then arrive on the 3rd post-move poll
                if move_calls and ptr_polls["n"] >= 4:
                    return cp(0, "X=87\nY=88\n")
                return cp(0, "X=10\nY=20\n")
            return cp(0)

        bridge = self._make_bridge(fake_run)
        ack = bridge.handle_request(
            {
                "seq": "1",
                "gen": "1",
                "title": "Naptime Input",
                "action": "click",
                "coord": "dm",
                "x": "48",
                "y": "112",
                "map_x": "0",
                "map_y": "0",
                "map_w": "160",
                "map_h": "160",
                "inner_w": "240",
                "inner_h": "240",
            }
        )
        self.assertEqual(ack["status"], "ok")
        self.assertEqual(ack["focus_wid"], "1001")
        self.assertEqual(ack["ptr_x"], 87)
        self.assertEqual(ack["ptr_y"], 88)
        self.assertEqual(focus_calls, [("windowfocus", "1001")])
        self.assertEqual(move_calls, [("mousemove", "87", "88")])

    def test_stuck_pointer_retries_once_and_returns_error(self) -> None:
        move_calls: list[tuple] = []

        def fake_run(*args, **_kw):
            if args[:2] == ("search", "--onlyvisible"):
                return cp(0, "1001\n")
            if args[:1] == ("getwindowname",):
                return cp(0, "Naptime Input\n")
            if args[:1] == ("getwindowgeometry",):
                return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
            if args[:1] == ("getwindowfocus",):
                return cp(0, "1001\n")
            if args[:1] == ("mousemove",):
                move_calls.append(args)
                return cp(0)
            if args[:1] == ("getmouselocation",):
                return cp(0, "X=5\nY=6\n")
            return cp(0)

        bridge = self._make_bridge(fake_run)
        ack = bridge.handle_request(
            {
                "seq": "1",
                "gen": "1",
                "title": "Naptime Input",
                "action": "move",
                "coord": "dm",
                "x": "48",
                "y": "112",
                "map_x": "0",
                "map_y": "0",
                "map_w": "160",
                "map_h": "160",
                "inner_w": "240",
                "inner_h": "240",
            }
        )
        self.assertEqual(ack["status"], "error")
        self.assertIn("pointer_mismatch:expected=87,88,got=5,6,rc=0", str(ack["detail"]))
        self.assertEqual(move_calls, [("mousemove", "87", "88"), ("mousemove", "87", "88")])

    def test_late_focus_match_past_deadline_suppresses_click(self) -> None:
        # Scenario (a) from delta review: focus on 9999 targeting 1001, clock advances past
        # 0.5s during windowfocus (+5.0s) or during post-focus getwindowfocus (+0.4s after
        # +0.2s windowfocus) returning 1001. Neither case may dispatch a click.
        for wf_delta, gf_delta in ((5.0, 4.5), (0.2, 0.4)):
            clock = {"now": 100.0}
            clicks: list[tuple] = []
            seen_timeouts: list[tuple[str, float]] = []
            focused = {"wid": "9999"}

            def fake_run(*args, _wf=wf_delta, _gf=gf_delta, _clk=clock, _ck=clicks, _to=seen_timeouts, _f=focused, **kw):
                if "timeout" in kw:
                    _to.append((args[0], kw["timeout"]))
                if args[:2] == ("search", "--onlyvisible"):
                    return cp(0, "1001\n")
                if args[:1] == ("getwindowname",):
                    return cp(0, "Naptime Input\n")
                if args[:1] == ("getwindowgeometry",):
                    return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
                if args[:1] == ("windowfocus",):
                    _clk["now"] += _wf
                    _f["wid"] = "1001"
                    return cp(0)
                if args[:1] == ("getwindowfocus",):
                    if _f["wid"] == "1001":
                        _clk["now"] += _gf
                    return cp(0, f"{_f['wid']}\n")
                if args[:1] == ("getmouselocation",):
                    return cp(0, "X=87\nY=88\n")
                if args[:1] == ("click",):
                    _ck.append(args)
                    return cp(0)
                return cp(0)

            bridge = self._make_bridge(fake_run)
            with mock.patch.object(ib.time, "monotonic", side_effect=lambda _c=clock: _c["now"]):
                ack = bridge.handle_request(
                    {
                        "seq": "1",
                        "gen": "1",
                        "title": "Naptime Input",
                        "action": "click",
                        "coord": "dm",
                        "x": "48",
                        "y": "112",
                        "map_x": "0",
                        "map_y": "0",
                        "map_w": "160",
                        "map_h": "160",
                        "inner_w": "240",
                        "inner_h": "240",
                    }
                )
            self.assertEqual(ack["status"], "error", f"Expected error for wf={wf_delta}, gf={gf_delta}: {ack!r}")
            self.assertIn("focus_timeout", str(ack["detail"]))
            self.assertEqual(clicks, [], f"Click must NOT be dispatched after focus deadline (wf={wf_delta}, gf={gf_delta})")
            # Every focus-phase subprocess call must be capped to remaining deadline (<= 0.5s)
            focus_timeouts = [t for cmd, t in seen_timeouts if cmd in ("windowfocus", "getwindowfocus")]
            self.assertTrue(focus_timeouts)
            for t in focus_timeouts:
                self.assertGreater(t, 0.0)
                self.assertLessEqual(t, 0.5)
            if wf_delta == 0.2:
                # Second getwindowfocus must receive remaining ~0.3s, not 5.0s
                gf_timeouts = [t for cmd, t in seen_timeouts if cmd == "getwindowfocus"]
                self.assertEqual(len(gf_timeouts), 2)
                self.assertAlmostEqual(gf_timeouts[1], 0.3, places=6)

    def test_late_pointer_match_past_deadline_suppresses_click(self) -> None:
        # Scenario (b) from delta review: focus already 1001, clock advances past 0.5s during
        # mousemove (+5.0s) or during post-move getmouselocation (+0.4s after +0.2s mousemove)
        # returning target (87, 88). Neither case may dispatch a click.
        for mm_delta, gm_delta in ((5.0, 4.5), (0.2, 0.4)):
            clock = {"now": 200.0}
            clicks: list[tuple] = []
            seen_timeouts: list[tuple[str, float]] = []
            ptr = {"x": 0, "y": 0, "moved": False}

            def fake_run(*args, _mm=mm_delta, _gm=gm_delta, _clk=clock, _ck=clicks, _to=seen_timeouts, _p=ptr, **kw):
                if "timeout" in kw:
                    _to.append((args[0], kw["timeout"]))
                if args[:2] == ("search", "--onlyvisible"):
                    return cp(0, "1001\n")
                if args[:1] == ("getwindowname",):
                    return cp(0, "Naptime Input\n")
                if args[:1] == ("getwindowgeometry",):
                    return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
                if args[:1] == ("getwindowfocus",):
                    return cp(0, "1001\n")
                if args[:1] == ("mousemove",):
                    _clk["now"] += _mm
                    _p["x"], _p["y"], _p["moved"] = int(args[1]), int(args[2]), True
                    return cp(0)
                if args[:1] == ("getmouselocation",):
                    if _p["moved"]:
                        _clk["now"] += _gm
                    return cp(0, f"X={_p['x']}\nY={_p['y']}\n")
                if args[:1] == ("click",):
                    _ck.append(args)
                    return cp(0)
                return cp(0)

            bridge = self._make_bridge(fake_run)
            with mock.patch.object(ib.time, "monotonic", side_effect=lambda _c=clock: _c["now"]):
                ack = bridge.handle_request(
                    {
                        "seq": "1",
                        "gen": "1",
                        "title": "Naptime Input",
                        "action": "click",
                        "coord": "dm",
                        "x": "48",
                        "y": "112",
                        "map_x": "0",
                        "map_y": "0",
                        "map_w": "160",
                        "map_h": "160",
                        "inner_w": "240",
                        "inner_h": "240",
                    }
                )
            self.assertEqual(ack["status"], "error", f"Expected error for mm={mm_delta}, gm={gm_delta}: {ack!r}")
            self.assertIn("pointer_timeout", str(ack["detail"]))
            self.assertEqual(clicks, [], f"Click must NOT be dispatched after pointer deadline (mm={mm_delta}, gm={gm_delta})")
            ptr_timeouts = [t for cmd, t in seen_timeouts if cmd in ("mousemove", "getmouselocation")]
            self.assertTrue(ptr_timeouts)
            for t in ptr_timeouts:
                self.assertGreater(t, 0.0)
                self.assertLessEqual(t, 0.5)
            if mm_delta == 0.2:
                gm_timeouts = [t for cmd, t in seen_timeouts if cmd == "getmouselocation"]
                self.assertEqual(len(gm_timeouts), 2)
                self.assertAlmostEqual(gm_timeouts[1], 0.3, places=6)

    def test_in_deadline_recovery_caps_timeouts_and_dispatches_click(self) -> None:
        clock = {"now": 300.0}
        clicks: list[tuple] = []
        seen_timeouts: list[tuple[str, float]] = []
        focused = {"wid": "9999"}
        ptr = {"x": 0, "y": 0}

        def fake_run(*args, **kw):
            if "timeout" in kw:
                seen_timeouts.append((args[0], kw["timeout"]))
            if args[:2] == ("search", "--onlyvisible"):
                return cp(0, "1001\n")
            if args[:1] == ("getwindowname",):
                return cp(0, "Naptime Input\n")
            if args[:1] == ("getwindowgeometry",):
                return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
            if args[:1] == ("windowfocus",):
                clock["now"] += 0.15
                focused["wid"] = "1001"
                return cp(0)
            if args[:1] == ("getwindowfocus",):
                clock["now"] += 0.05
                return cp(0, f"{focused['wid']}\n")
            if args[:1] == ("mousemove",):
                clock["now"] += 0.15
                ptr["x"], ptr["y"] = int(args[1]), int(args[2])
                return cp(0)
            if args[:1] == ("getmouselocation",):
                clock["now"] += 0.05
                return cp(0, f"X={ptr['x']}\nY={ptr['y']}\n")
            if args[:1] == ("click",):
                clicks.append(args)
                return cp(0)
            return cp(0)

        bridge = self._make_bridge(fake_run)
        with mock.patch.object(ib.time, "monotonic", side_effect=lambda: clock["now"]):
            ack = bridge.handle_request(
                {
                    "seq": "1",
                    "gen": "1",
                    "title": "Naptime Input",
                    "action": "click",
                    "coord": "dm",
                    "x": "48",
                    "y": "112",
                    "map_x": "0",
                    "map_y": "0",
                    "map_w": "160",
                    "map_h": "160",
                    "inner_w": "240",
                    "inner_h": "240",
                }
            )
        self.assertEqual(ack["status"], "ok")
        self.assertEqual(clicks, [("click", "1")])
        wf_timeouts = [t for cmd, t in seen_timeouts if cmd == "windowfocus"]
        gf_timeouts = [t for cmd, t in seen_timeouts if cmd == "getwindowfocus"]
        mm_timeouts = [t for cmd, t in seen_timeouts if cmd == "mousemove"]
        gm_timeouts = [t for cmd, t in seen_timeouts if cmd == "getmouselocation"]
        self.assertAlmostEqual(gf_timeouts[0], 0.5, places=6)
        self.assertAlmostEqual(wf_timeouts[0], 0.45, places=6)
        self.assertAlmostEqual(gf_timeouts[1], 0.30, places=6)
        self.assertAlmostEqual(gm_timeouts[0], 0.5, places=6)
        self.assertAlmostEqual(mm_timeouts[0], 0.45, places=6)
        self.assertAlmostEqual(gm_timeouts[1], 0.30, places=6)

    def test_initial_query_past_deadline_suppresses_click(self) -> None:
        # Even if the initial getwindowfocus or getmouselocation already matches, exceeding the
        # 0.5s deadline during that initial query must reject without dispatching a click.
        for slow_cmd, expected_err in (("getwindowfocus", "focus_timeout"), ("getmouselocation", "pointer_timeout")):
            clock = {"now": 400.0}
            clicks: list[tuple] = []

            def fake_run(*args, _slow=slow_cmd, _clk=clock, _ck=clicks, **_kw):
                if args[:2] == ("search", "--onlyvisible"):
                    return cp(0, "1001\n")
                if args[:1] == ("getwindowname",):
                    return cp(0, "Naptime Input\n")
                if args[:1] == ("getwindowgeometry",):
                    return cp(0, "WINDOW=1001\nX=40\nY=40\nWIDTH=240\nHEIGHT=240\n")
                if args[:1] == ("getwindowfocus",):
                    if _slow == "getwindowfocus":
                        _clk["now"] += 0.6
                    return cp(0, "1001\n")
                if args[:1] == ("getmouselocation",):
                    if _slow == "getmouselocation":
                        _clk["now"] += 0.6
                    return cp(0, "X=87\nY=88\n")
                if args[:1] == ("click",):
                    _ck.append(args)
                    return cp(0)
                return cp(0)

            bridge = self._make_bridge(fake_run)
            with mock.patch.object(ib.time, "monotonic", side_effect=lambda _c=clock: _c["now"]):
                ack = bridge.handle_request(
                    {
                        "seq": "1",
                        "gen": "1",
                        "title": "Naptime Input",
                        "action": "click",
                        "coord": "dm",
                        "x": "48",
                        "y": "112",
                        "map_x": "0",
                        "map_y": "0",
                        "map_w": "160",
                        "map_h": "160",
                        "inner_w": "240",
                        "inner_h": "240",
                    }
                )
            self.assertEqual(ack["status"], "error")
            self.assertIn(expected_err, str(ack["detail"]))
            self.assertEqual(clicks, [])


def _extract_dm_proc(dm_path: Path, proc_name: str) -> str:
    lines = dm_path.read_text(encoding="utf-8").splitlines()
    start = None
    header = f"/proc/{proc_name}("
    for idx, line in enumerate(lines):
        if line.startswith(header):
            start = idx
            break
    if start is None:
        raise AssertionError(f"proc {proc_name} not found in {dm_path}")
    out = [lines[start]]
    for line in lines[start + 1 :]:
        if line and not line[0].isspace() and not line.startswith("//"):
            break
        out.append(line)
    return "\n".join(out) + "\n"


def _find_linux_byond_bin() -> Path | None:
    env_root = os.environ.get("BYOND_ROOT")
    candidates: list[Path] = []
    if env_root:
        candidates.append(Path(env_root))
    here = Path(__file__).resolve()
    for parent in here.parents:
        byond_dir = parent / "byond"
        if byond_dir.is_dir():
            candidates.append(byond_dir)
    for root in candidates:
        for version_dir in sorted(root.iterdir(), reverse=True):
            bin_dir = version_dir / "linux" / "byond" / "bin"
            if (bin_dir / "DreamMaker").is_file() and (bin_dir / "DreamDaemon").is_file():
                return bin_dir
    dm = shutil.which("DreamMaker")
    dd = shutil.which("DreamDaemon")
    if dm and dd:
        return Path(dm).parent
    return None


class InputHelperTypeTests(unittest.TestCase):
    def _helper_path(self) -> Path:
        return Path(ib.__file__).resolve().parent / "input_helper.dm"

    def test_nt_in_type_source_guards_nonempty_submit(self) -> None:
        src = _extract_dm_proc(self._helper_path(), "nt_in_type")
        # Nonempty submit branch must NOT gate on winget(..., "focus") and fall through to submit=1
        self.assertIn("if(submit && istext(text) && length(text))", src)
        self.assertNotIn('if(submit && istext(text) && length(text) && winget(C, "input1", "focus") == "true")', src)
        self.assertIn('winget(C, "input1", "focus") != "true"', src)
        self.assertIn('if(!matched)', src)
        self.assertIn('CRASH("input type failed: input1 text mismatch', src)
        self.assertIn('return nt_in_key(C, "Return", nofocus)', src)

    @unittest.skipUnless(_find_linux_byond_bin() is not None, "requires local Linux DreamMaker/DreamDaemon")
    def test_nt_in_type_dm_paths_persistent_empty_lost_focus_and_last_attempt_recovery(self) -> None:
        byond_bin = _find_linux_byond_bin()
        assert byond_bin is not None
        proc_src = _extract_dm_proc(self._helper_path(), "nt_in_type")
        harness = f"""
var/nt_in_inp_x = 0
var/nt_in_inp_y = 172
var/nt_in_inp_h = 24

var/mock_active = 1
var/mock_mode = ""
var/mock_type_calls = 0
var/mock_click_calls = 0
var/mock_return_calls = 0
var/mock_unchecked_submit_calls = 0
var/mock_focus_reads = 0
var/mock_text_reads = 0
var/mock_last_error = ""

/proc/nt_client_is_active(client/C)
\treturn mock_active

/proc/nt_in_click_client(client/C, cx, cy, button = 1, nofocus = 0)
\tmock_click_calls++
\treturn list("status" = "ok")

/proc/nt_in_must_rpc(list/fields, timeout_ticks = 80)
\tif(fields["action"] == "type")
\t\tmock_type_calls++
\t\tif(fields["submit"] == 1)
\t\t\tmock_unchecked_submit_calls++
\treturn list("status" = "ok")

/proc/nt_in_key(client/C, key, nofocus = 0)
\tif(key == "Return")
\t\tmock_return_calls++
\treturn list("status" = "ok", "key" = key)

/proc/mock_winset(client/C, elem, params)
\treturn

/proc/mock_winget(client/C, elem, prop)
\tif(prop == "focus")
\t\tmock_focus_reads++
\t\tif(mock_mode == "lost_focus_initial")
\t\t\treturn "false"
\t\tif(mock_mode == "lost_focus_during")
\t\t\treturn mock_type_calls == 0 ? "true" : "false"
\t\tif(mock_mode == "lost_focus_before_submit")
\t\t\treturn mock_focus_reads >= 5 ? "false" : "true"
\t\treturn "true"
\tif(prop == "text")
\t\tmock_text_reads++
\t\tif(mock_mode == "persistent_empty")
\t\t\treturn ""
\t\tif(mock_mode == "recover_last_attempt")
\t\t\tif(mock_type_calls == 1)
\t\t\t\treturn ""
\t\t\tif(mock_type_calls == 2)
\t\t\t\treturn "wasd"
\t\t\tif(mock_type_calls >= 3)
\t\t\t\treturn "wasdk42"
\t\t\treturn ""
\t\tif(mock_mode == "lost_focus_before_submit")
\t\t\treturn mock_type_calls >= 1 ? "wasdk42" : ""
\t\treturn ""
\treturn ""

#define winget(C, elem, prop) mock_winget(C, elem, prop)
#define winset(C, elem, params) mock_winset(C, elem, params)
#define sleep(t)

{proc_src}

#undef winget
#undef winset
#undef sleep

/proc/run_case(mode, text = "wasdk42", submit = 1)
\tmock_active = 1
\tmock_mode = mode
\tmock_type_calls = 0
\tmock_click_calls = 0
\tmock_return_calls = 0
\tmock_unchecked_submit_calls = 0
\tmock_focus_reads = 0
\tmock_text_reads = 0
\tmock_last_error = ""
\tvar/ok = 1
\ttry
\t\tnt_in_type(null, text, submit, 1)
\tcatch(var/exception/E)
\t\tok = 0
\t\tmock_last_error = E.name
\treturn "[mode]|ok=[ok]|type=[mock_type_calls]|click=[mock_click_calls]|ret=[mock_return_calls]|unck=[mock_unchecked_submit_calls]|err=[mock_last_error]"

/world/New()
\t..()
\tvar/list/rows = list()
\trows += run_case("persistent_empty")
\trows += run_case("lost_focus_initial")
\trows += run_case("lost_focus_during")
\trows += run_case("lost_focus_before_submit")
\trows += run_case("recover_last_attempt")
\trows += run_case("lost_focus_initial", "plain", 0)
\ttext2file(jointext(rows, "\\n") + "\\n", "out.txt")
\tshutdown()
"""
        env = dict(os.environ)
        env["LD_LIBRARY_PATH"] = str(byond_bin) + (":" + env["LD_LIBRARY_PATH"] if env.get("LD_LIBRARY_PATH") else "")
        with tempfile.TemporaryDirectory(prefix="nt_in_type_dm_") as td:
            td_path = Path(td)
            dme = td_path / "harness.dme"
            dme.write_text(harness, encoding="utf-8")
            dm_res = subprocess.run(
                [str(byond_bin / "DreamMaker"), str(dme)],
                cwd=td,
                env=env,
                capture_output=True,
                text=True,
                timeout=20,
                check=False,
            )
            self.assertEqual(dm_res.returncode, 0, f"DreamMaker failed:\n{dm_res.stdout}\n{dm_res.stderr}")
            dd_res = subprocess.run(
                [str(byond_bin / "DreamDaemon"), str(td_path / "harness.dmb"), "-invisible", "-trusted"],
                cwd=td,
                env=env,
                capture_output=True,
                text=True,
                timeout=20,
                check=False,
            )
            out_file = td_path / "out.txt"
            self.assertTrue(out_file.is_file(), f"DreamDaemon did not write out.txt (rc={dd_res.returncode}):\n{dd_res.stdout}\n{dd_res.stderr}")
            rows = {}
            for line in out_file.read_text(encoding="utf-8").splitlines():
                if not line.strip():
                    continue
                parts = line.split("|")
                key = parts[0]
                kv = dict(p.split("=", 1) for p in parts[1:])
                rows.setdefault(key, []).append(kv)

            # 1. Persistent empty text: 3 type attempts, 2 re-focus clicks, ZERO Return, clear error
            r_empty = rows["persistent_empty"][0]
            self.assertEqual(r_empty["ok"], "0")
            self.assertEqual(r_empty["type"], "3")
            self.assertEqual(r_empty["click"], "2")
            self.assertEqual(r_empty["ret"], "0")
            self.assertEqual(r_empty["unck"], "0")
            self.assertIn("input1 text mismatch", r_empty["err"])

            # 2a. Initial lost focus: ZERO type, ZERO unchecked submit=1, ZERO Return, clear error
            r_init = rows["lost_focus_initial"][0]
            self.assertEqual(r_init["ok"], "0")
            self.assertEqual(r_init["type"], "0")
            self.assertEqual(r_init["ret"], "0")
            self.assertEqual(r_init["unck"], "0")
            self.assertIn("input1 not focused", r_init["err"])

            # 2b. Lost focus during typing: ZERO Return, clear focus error
            r_during = rows["lost_focus_during"][0]
            self.assertEqual(r_during["ok"], "0")
            self.assertEqual(r_during["ret"], "0")
            self.assertEqual(r_during["unck"], "0")
            self.assertIn("input1 not focused", r_during["err"])

            # 2c. Lost focus right before submit: ZERO Return, clear focus error
            r_presub = rows["lost_focus_before_submit"][0]
            self.assertEqual(r_presub["ok"], "0")
            self.assertEqual(r_presub["ret"], "0")
            self.assertEqual(r_presub["unck"], "0")
            self.assertIn("input1 lost focus before submit", r_presub["err"])

            # 3. Recovery on last attempt (attempt 3): 3 type attempts, 2 clicks, 1 Return, ok=1
            r_rec = rows["recover_last_attempt"][0]
            self.assertEqual(r_rec["ok"], "1")
            self.assertEqual(r_rec["type"], "3")
            self.assertEqual(r_rec["click"], "2")
            self.assertEqual(r_rec["ret"], "1")
            self.assertEqual(r_rec["unck"], "0")

            # 4. Non-submit (submit=0): single type call without requiring input1 focus
            r_nosub = rows["lost_focus_initial"][1]
            self.assertEqual(r_nosub["ok"], "1")
            self.assertEqual(r_nosub["type"], "1")
            self.assertEqual(r_nosub["ret"], "0")
            self.assertEqual(r_nosub["unck"], "0")


class PromptTypeBridgeAndHelperTests(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.world_dir = Path(self.tmp.name) / "world"
        self.art_dir = Path(self.tmp.name) / "art"
        self.world_dir.mkdir()
        self.art_dir.mkdir()

    def tearDown(self) -> None:
        self.tmp.cleanup()

    def _make_bridge(self, fake_run):
        with mock.patch("shutil.which", return_value="/usr/bin/xdotool"):
            with mock.patch.object(ib.InputBridge, "_query_display_size"):
                bridge = ib.InputBridge(self.world_dir, self.art_dir, display=":99")
        bridge.import_bin = None
        bridge._run_xdo = fake_run  # type: ignore[method-assign]
        return bridge

    def _run_prompt_scenario(
        self,
        *,
        pattern: str = "W2Untyped",
        prompt_wid: str = "1002",
        text: str = "ok1832",
        submit: str = "1",
        owner_pid: str = "4242",
        match_windows: list[tuple[str, str, str]] | None = None,
        match_windows_after_type: list[tuple[str, str, str]] | None = None,
        focus_before: str = "1002",
        focus_after_type: str | None = None,
        extra_pids: dict[str, str] | None = None,
        type_rc: int = 0,
        return_rc: int = 0,
    ) -> tuple[dict, list[tuple[str, ...]]]:
        """Replay a prompt_type request against mocked xdotool state."""
        if match_windows is None:
            match_windows = [("1002", "W2Untyped", owner_pid)]
        state = {"typed": False}
        dispatched: list[tuple[str, ...]] = []

        def current_matches() -> list[tuple[str, str, str]]:
            if state["typed"] and match_windows_after_type is not None:
                return match_windows_after_type
            return match_windows

        def pid_map() -> dict[str, str]:
            pm = {"1001": owner_pid, "1003": owner_pid, "9000": "9999"}
            if extra_pids:
                pm.update(extra_pids)
            for w, _, p in current_matches():
                pm[w] = p
            return pm

        def name_map() -> dict[str, str]:
            nm = {"1001": "Naptime Input", "1003": "W2 Clone Window", "9000": "Foreign App"}
            for w, title, _ in current_matches():
                nm[w] = title
            return nm

        def fake_run(*args, timeout=8.0, check=True):
            if args[:3] == ("search", "--onlyvisible", "--name"):
                pat = args[3]
                if pat == "^Naptime\\ Input$":
                    return cp(0, "1001\n")
                wids = [w for w, _, _ in current_matches()]
                return cp(0, "\n".join(wids) + "\n") if wids else cp(1, "")
            if args[:1] == ("getwindowname",):
                w = args[1]
                return cp(0, name_map().get(w, "") + "\n")
            if args[:2] == ("getwindowgeometry", "--shell"):
                return cp(0, "WINDOW=1001\nX=10\nY=20\nWIDTH=240\nHEIGHT=240\n")
            if args[:1] == ("getwindowpid",):
                w = args[1]
                p = pid_map().get(w, "")
                return cp(0, f"{p}\n") if p else cp(1, "")
            if args[:1] == ("getwindowfocus",):
                cur_focus = (
                    focus_after_type
                    if (state["typed"] and focus_after_type is not None)
                    else focus_before
                )
                return cp(0, f"{cur_focus}\n") if cur_focus else cp(0, "")
            if args[:2] == ("getmouselocation", "--shell"):
                return cp(0, "X=50\nY=60\n")
            if args[:1] == ("type",):
                dispatched.append(args)
                state["typed"] = True
                return cp(type_rc)
            if args[:1] == ("key",):
                dispatched.append(args)
                return cp(return_rc)
            return cp(0)

        bridge = self._make_bridge(fake_run)
        ack = bridge.handle_request(
            {
                "seq": "1",
                "gen": "1",
                "title": "Naptime Input",
                "action": "prompt_type",
                "pattern": pattern,
                "prompt_wid": prompt_wid,
                "text": text,
                "submit": submit,
            }
        )
        return ack, dispatched

    def test_list_windows_owned_enforces_owner_pid_and_rejects_foreign_or_main(self) -> None:
        scenarios = [
            ("unique_owned", "W2Untyped", "4242", [("1002", "W2Untyped", "4242")], "ok", 1, ""),
            ("zero_matches", "W2Untyped", "4242", [], "ok", 0, ""),
            ("duplicate_owned", "W2Untyped", "4242", [("1002", "W2Untyped", "4242"), ("1003", "W2Untyped", "4242")], "ok", 2, ""),
            ("foreign_match", "W2Untyped", "4242", [("2001", "W2Untyped", "9999")], "error", None, "prompt_foreign_window"),
            ("matches_main", "Naptime", "4242", [("1001", "Naptime Input", "4242")], "error", None, "prompt_matches_main_window"),
            ("empty_pattern", "   ", "4242", [], "error", None, "missing_prompt_pattern"),
            ("zero_owner_and_dialog_pid", "W2Untyped", "0", [("1002", "W2Untyped", "0")], "error", None, "prompt_owner_pid_missing"),
            ("non_ascii_owner_and_dialog_pid", "W2Untyped", "٢٠٠", [("1002", "W2Untyped", "٢٠٠")], "error", None, "prompt_owner_pid_missing"),
            ("dialog_zero_pid", "W2Untyped", "4242", [("1002", "W2Untyped", "0")], "error", None, "prompt_foreign_window"),
            ("dialog_non_ascii_pid", "W2Untyped", "4242", [("1002", "W2Untyped", "٢٠٠")], "error", None, "prompt_foreign_window"),
        ]
        for name, pat, opid, matches, want_status, want_count, want_err in scenarios:
            with self.subTest(name=name):
                def fake_run(*args, timeout=8.0, check=True, _m=matches, _op=opid):
                    if args[:3] == ("search", "--onlyvisible", "--name"):
                        if args[3] == "^Naptime\\ Input$":
                            return cp(0, "1001\n")
                        wids = [w for w, _, _ in _m]
                        return cp(0, "\n".join(wids) + "\n") if wids else cp(1, "")
                    if args[:1] == ("getwindowname",):
                        if args[1] == "1001":
                            return cp(0, "Naptime Input\n")
                        for w, t, _ in _m:
                            if w == args[1]:
                                return cp(0, f"{t}\n")
                        return cp(1, "")
                    if args[:2] == ("getwindowgeometry", "--shell"):
                        return cp(0, "WINDOW=1001\nX=10\nY=20\nWIDTH=240\nHEIGHT=240\n")
                    if args[:1] == ("getwindowpid",):
                        if args[1] == "1001":
                            return cp(0, f"{_op}\n")
                        for w, _, p in _m:
                            if w == args[1]:
                                return cp(0, f"{p}\n")
                        return cp(1, "")
                    return cp(0)

                bridge = self._make_bridge(fake_run)
                ack = bridge.handle_request(
                    {
                        "seq": "1",
                        "gen": "1",
                        "title": "Naptime Input",
                        "action": "list_windows",
                        "pattern": pat,
                        "owned": "1",
                    }
                )
                self.assertEqual(ack["status"], want_status)
                if want_count is not None:
                    self.assertEqual(ack["count"], want_count)
                if want_err:
                    self.assertIn(want_err, str(ack["detail"]))

    def test_prompt_type_accepts_bound_dialog_focus_and_bare_xvfb_owner_focus(self) -> None:
        # 1. Focus directly on bound dialog 1002
        ack, dispatched = self._run_prompt_scenario(focus_before="1002", focus_after_type="1002")
        self.assertEqual(ack["status"], "ok")
        self.assertEqual(ack["prompt_wid"], "1002")
        self.assertEqual(ack["focus_wid"], "1002")
        self.assertEqual(dispatched, [("type", "--delay", "10", "--", "ok1832"), ("key", "Return")])

        # 2. Bare Xvfb: unmanaged Wine keeps X11 focus on owning main window 1001 while 1002 is unique owned dialog
        ack2, dispatched2 = self._run_prompt_scenario(focus_before="1001", focus_after_type="1001")
        self.assertEqual(ack2["status"], "ok")
        self.assertEqual(ack2["prompt_wid"], "1002")
        self.assertEqual(ack2["focus_wid"], "1001")
        self.assertEqual(dispatched2, [("type", "--delay", "10", "--", "ok1832"), ("key", "Return")])

        # 3. Non-submit path (submit=0): types without Return
        ack3, dispatched3 = self._run_prompt_scenario(submit="0", focus_before="1002")
        self.assertEqual(ack3["status"], "ok")
        self.assertEqual(ack3["prompt_wid"], "1002")
        self.assertEqual(dispatched3, [("type", "--delay", "10", "--", "ok1832")])

    def test_prompt_type_rejects_wrong_windows_and_focus_before_dispatch(self) -> None:
        cases = [
            ("empty_pattern", dict(pattern="   "), "missing_prompt_pattern"),
            ("missing_prompt_wid", dict(prompt_wid=""), "invalid_prompt_wid"),
            ("zero_matches", dict(match_windows=[]), "prompt_not_found"),
            (
                "foreign_title_match_with_main_focused",
                dict(match_windows=[("2001", "W2Untyped", "9999")], focus_before="1001"),
                "prompt_foreign_window",
            ),
            (
                "duplicate_owned_matches",
                dict(match_windows=[("1002", "W2Untyped", "4242"), ("1003", "W2Untyped", "4242")]),
                "prompt_ambiguous",
            ),
            (
                "matches_main_window",
                dict(match_windows=[("1001", "Naptime Input", "4242")], prompt_wid="1001"),
                "prompt_matches_main_window",
            ),
            (
                "bound_wid_mismatch",
                dict(match_windows=[("1004", "W2Untyped", "4242")], prompt_wid="1002", focus_before="1004"),
                "prompt_wid_mismatch",
            ),
            (
                "same_pid_sibling_focused",
                dict(match_windows=[("1002", "W2Untyped", "4242")], focus_before="1003"),
                "prompt_focus_mismatch",
            ),
            (
                "initially_foreign_focused",
                dict(match_windows=[("1002", "W2Untyped", "4242")], focus_before="9000"),
                "prompt_focus_mismatch",
            ),
            (
                "zero_owner_and_dialog_pid",
                dict(owner_pid="0", match_windows=[("1002", "W2Untyped", "0")], focus_before="1002"),
                "prompt_owner_pid_missing",
            ),
            (
                "non_ascii_owner_and_dialog_pid",
                dict(owner_pid="٢٠٠", match_windows=[("1002", "W2Untyped", "٢٠٠")], focus_before="1002"),
                "prompt_owner_pid_missing",
            ),
            (
                "dialog_zero_pid",
                dict(owner_pid="4242", match_windows=[("1002", "W2Untyped", "0")], focus_before="1002"),
                "prompt_foreign_window",
            ),
            (
                "dialog_non_ascii_pid",
                dict(owner_pid="4242", match_windows=[("1002", "W2Untyped", "٢٠٠")], focus_before="1002"),
                "prompt_foreign_window",
            ),
            (
                "non_ascii_prompt_wid",
                dict(prompt_wid="١٠٠٢"),
                "invalid_prompt_wid",
            ),
            (
                "zero_prompt_wid",
                dict(prompt_wid="0"),
                "invalid_prompt_wid",
            ),
        ]
        for name, kwargs, expected_err in cases:
            with self.subTest(name=name):
                ack, dispatched = self._run_prompt_scenario(**kwargs)
                self.assertEqual(ack["status"], "error")
                self.assertIn(expected_err, str(ack["detail"]))
                self.assertEqual(dispatched, [])

    def test_prompt_type_rejects_focus_move_or_dialog_change_before_return(self) -> None:
        cases = [
            (
                "focus_moved_to_foreign_9000",
                dict(focus_before="1002", focus_after_type="9000"),
                "prompt_focus_changed",
            ),
            (
                "focus_moved_to_same_pid_sibling_1003",
                dict(focus_before="1002", focus_after_type="1003"),
                "prompt_focus_changed",
            ),
            (
                "focus_dropped_from_dialog_to_main_1001",
                dict(focus_before="1002", focus_after_type="1001"),
                "prompt_focus_changed",
            ),
            (
                "dialog_disappeared_before_return",
                dict(focus_before="1002", match_windows_after_type=[]),
                "prompt_not_found",
            ),
            (
                "dialog_replaced_before_return",
                dict(focus_before="1002", match_windows_after_type=[("1004", "W2Untyped", "4242")]),
                "prompt_wid_mismatch",
            ),
            (
                "type_command_failed",
                dict(focus_before="1002", type_rc=1),
                "prompt_type_failed",
            ),
        ]
        for name, kwargs, expected_err in cases:
            with self.subTest(name=name):
                ack, dispatched = self._run_prompt_scenario(**kwargs)
                self.assertEqual(ack["status"], "error")
                self.assertIn(expected_err, str(ack["detail"]))
                # Crucial: Return must NEVER be dispatched after mismatch or type failure
                self.assertNotIn(("key", "Return"), dispatched)

        # Explicit Return failure also surfaces error
        ack_ret, dispatched_ret = self._run_prompt_scenario(focus_before="1002", return_rc=1)
        self.assertEqual(ack_ret["status"], "error")
        self.assertIn("prompt_submit_failed", str(ack_ret["detail"]))
        self.assertIn(("key", "Return"), dispatched_ret)

    @unittest.skipUnless(_find_linux_byond_bin() is not None, "requires local Linux DreamMaker/DreamDaemon")
    def test_nt_in_prompt_type_dm_paths(self) -> None:
        helper_path = Path(ib.__file__).resolve().parent / "input_wave23_helpers.dm"
        if not helper_path.is_file():
            self.skipTest(f"missing {helper_path}")
        byond_bin = _find_linux_byond_bin()
        assert byond_bin is not None
        parse_src = _extract_dm_proc(helper_path, "nt_in_prompt_parse_single_wid")
        prompt_src = _extract_dm_proc(helper_path, "nt_in_prompt_type")
        harness = f"""
var/mock_active = 1
var/mock_mode = ""
var/mock_prompt_type_calls = 0
var/mock_last_bound_wid = ""
var/mock_last_bound_pat = ""

/proc/nt_client_is_active(client/C)
\treturn mock_active

/proc/nt_in_rpc(list/fields, timeout_ticks = 80)
\tif(fields["action"] == "list_windows")
\t\tif(fields["owned"] != "1")
\t\t\treturn list("status" = "error", "detail" = "missing_owned_flag")
\t\tif(mock_mode == "lw_foreign_err")
\t\t\treturn list("status" = "error", "detail" = "prompt_foreign_window:wids=2001(pid=9999)")
\t\tif(mock_mode == "lw_zero")
\t\t\treturn list("status" = "ok", "owner_wid" = "1001", "count" = "0", "windows" = "")
\t\tif(mock_mode == "lw_dup")
\t\t\treturn list("status" = "ok", "owner_wid" = "1001", "count" = "2", "windows" = "1002:W2Untyped;1003:W2Untyped")
\t\tif(mock_mode == "lw_main")
\t\t\treturn list("status" = "ok", "owner_wid" = "1001", "count" = "1", "windows" = "1001:Naptime%20Input")
\t\treturn list("status" = "ok", "owner_wid" = "1001", "count" = "1", "windows" = "1002:W2Untyped")
\treturn list("status" = "error", "detail" = "unexpected_action")

/proc/nt_in_must_rpc(list/fields, timeout_ticks = 80)
\tif(fields["action"] == "prompt_type")
\t\tmock_prompt_type_calls++
\t\tmock_last_bound_wid = fields["prompt_wid"]
\t\tmock_last_bound_pat = fields["pattern"]
\t\tif(mock_mode == "echo_wrong_wid")
\t\t\treturn list("status" = "ok", "wid" = "1001", "prompt_wid" = "1009", "focus_wid" = "1002")
\t\tif(mock_mode == "echo_sibling_focus")
\t\t\treturn list("status" = "ok", "wid" = "1001", "prompt_wid" = "1002", "focus_wid" = "1003")
\t\tif(mock_mode == "ok_owner_focus")
\t\t\treturn list("status" = "ok", "wid" = "1001", "prompt_wid" = "1002", "focus_wid" = "1001")
\t\treturn list("status" = "ok", "wid" = "1001", "prompt_wid" = "1002", "focus_wid" = "1002")
\tCRASH("unexpected must_rpc action")

{parse_src}
{prompt_src}

/proc/run_case(mode, pat, active = 1)
\tmock_active = active
\tmock_mode = mode
\tmock_prompt_type_calls = 0
\tmock_last_bound_wid = ""
\tmock_last_bound_pat = ""
\tvar/ok = 0
\tvar/err = ""
\ttry
\t\tnt_in_prompt_type(null, "ok1832", 1, pat)
\t\tok = 1
\tcatch(var/exception/e)
\t\terr = e.name
\ttext2file("[mode]|ok=[ok]|pt=[mock_prompt_type_calls]|wid=[mock_last_bound_wid]|pat=[mock_last_bound_pat]|err=[err]\\n", "out.txt")

/world/New()
\t..()
\trun_case("inactive", "W2Untyped", 0)
\trun_case("empty_pat", "   ", 1)
\trun_case("lw_foreign_err", "W2Untyped", 1)
\trun_case("lw_zero", "W2Untyped", 1)
\trun_case("lw_dup", "W2Untyped", 1)
\trun_case("lw_main", "W2Untyped", 1)
\trun_case("echo_wrong_wid", "W2Untyped", 1)
\trun_case("echo_sibling_focus", "W2Untyped", 1)
\trun_case("ok_dlg_focus", "W2Untyped", 1)
\trun_case("ok_owner_focus", "W2Untyped", 1)
\tdel(src)
"""
        with tempfile.TemporaryDirectory() as td:
            work = Path(td)
            dme = work / "prompt_harness.dme"
            dme.write_text(harness, encoding="utf-8")
            env = os.environ.copy()
            env["LD_LIBRARY_PATH"] = f"{byond_bin}:{env.get('LD_LIBRARY_PATH', '')}"
            dm_res = subprocess.run(
                [str(byond_bin / "DreamMaker"), dme.name],
                cwd=work,
                env=env,
                capture_output=True,
                text=True,
                errors="replace",
                timeout=30,
            )
            self.assertEqual(dm_res.returncode, 0, dm_res.stdout + dm_res.stderr)
            dd_res = subprocess.run(
                [str(byond_bin / "DreamDaemon"), "prompt_harness.dmb", "-close", "-invisible", "-quiet", "-safe"],
                cwd=work,
                env=env,
                capture_output=True,
                text=True,
                errors="replace",
                timeout=30,
            )
            out_file = work / "out.txt"
            self.assertTrue(out_file.is_file(), f"DreamDaemon did not write out.txt (rc={dd_res.returncode})")
            rows = {}
            for line in out_file.read_text(encoding="utf-8").splitlines():
                if not line.strip():
                    continue
                parts = line.split("|")
                rows[parts[0]] = dict(p.split("=", 1) for p in parts[1:])

            for fail_mode, want_err in (
                ("inactive", "client inactive"),
                ("empty_pat", "missing dialog pattern"),
                ("lw_foreign_err", "prompt_foreign_window"),
                ("lw_zero", "expected 1 owned visible dialog"),
                ("lw_dup", "expected 1 owned visible dialog"),
                ("lw_main", "matched main client window"),
            ):
                self.assertEqual(rows[fail_mode]["ok"], "0", fail_mode)
                self.assertEqual(rows[fail_mode]["pt"], "0", fail_mode)
                self.assertIn(want_err, rows[fail_mode]["err"], fail_mode)

            self.assertEqual(rows["echo_wrong_wid"]["ok"], "0")
            self.assertIn("echoed prompt_wid mismatch", rows["echo_wrong_wid"]["err"])
            self.assertEqual(rows["echo_sibling_focus"]["ok"], "0")
            self.assertIn("neither dialog", rows["echo_sibling_focus"]["err"])

            for ok_mode in ("ok_dlg_focus", "ok_owner_focus"):
                self.assertEqual(rows[ok_mode]["ok"], "1", ok_mode)
                self.assertEqual(rows[ok_mode]["pt"], "1", ok_mode)
                self.assertEqual(rows[ok_mode]["wid"], "1002", ok_mode)
                self.assertEqual(rows[ok_mode]["pat"], "W2Untyped", ok_mode)


if __name__ == "__main__":
    unittest.main()
