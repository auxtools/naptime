// Proactive input, clicks, drags, and macros test pack (Family 5: 05-input-clicks-macros.md).
// Designed to be #include'd into client/input.dme alongside input_helper.dm
// and registered via nt_proactive_input_register().
// Relies on input_bridge.py via nt_in_* helpers (zero blind sleeps, synchronized barriers).

var/nt_pro_in_cmd_armed = 0

/client/Command(command as command_text)
	if(nt_pro_in_cmd_armed && nt_client_is_active(src))
		nt_in_record(src, list("kind" = "pro_command", "cmd" = command))
	return ..()

/client/verb/nt_pro_any_down(k as text)
	set name = "nt-pro-any-down"
	set hidden = 1
	nt_in_record(src, list("kind" = "pro_any_down", "key" = k))

/client/verb/nt_pro_any_up(k as text)
	set name = "nt-pro-any-up"
	set hidden = 1
	nt_in_record(src, list("kind" = "pro_any_up", "key" = k))

/client/verb/nt_pro_mouse_macro()
	set name = "nt-pro-mouse-macro"
	set hidden = 1
	nt_in_record(src, list("kind" = "pro_mouse_macro"))

/proc/nt_proactive_input_register()
	test("client/input/proactive/click_buttons_modifiers_and_wheel", /proc/test_proactive_input_clicks_wheel)
	test("client/input/proactive/mouse_opacity_and_screen_click", /proc/test_proactive_input_opacity_hud)
	test("client/input/proactive/drag_drop_and_mouse_pos", /proc/test_proactive_input_drag_mousepos)
	test("client/input/proactive/macros_movement_and_focus", /proc/test_proactive_input_macros_focus)
	test("client/input/proactive/any_mouse_macros_and_command", /proc/test_proactive_input_any_mouse_command)

// 1. Left/right/middle clicks, Shift/Ctrl/Alt modifiers, negative-control turf click, and wheel up/down
/proc/test_proactive_input_clicks_wheel()
	var/client/C = nt_client
	C.show_popup_menus = 0

	var/obj/nt_target_a/A = nt_track(new /obj/nt_target_a(nt_vp_turf(2, 4)))
	CHECK_EQ(nt_in_sync_geom(C), 1)
	nt_in_focus(C)

	var/tx = nt_vp_x(2, 16)
	var/ty = nt_vp_y(4, 16)

	// Left click
	nt_in_arm(C)
	nt_in_click_dm(C, tx, ty, 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 1), 1)
	CHECK_EQ(nt_in_barrier(C), 1)
	var/list/c_left = nt_in_find("click", 1)
	CHECK_EQ(c_left ? c_left["src"] : null, A)
	var/list/p_left = c_left ? params2list(c_left["params"]) : list()
	CHECK_EQ(p_left["left"], "1")
	CHECK_EQ(p_left["icon-x"], "16")
	CHECK_EQ(p_left["icon-y"], "16")
	nt_in_disarm()

	// Right click (button 3) with show_popup_menus = 0
	nt_in_arm(C)
	nt_in_click_dm(C, tx, ty, 3)
	CHECK_EQ(nt_in_wait_event(C, "click", 1), 1)
	CHECK_EQ(nt_in_barrier(C), 1)
	var/list/c_right = nt_in_find("click", 1)
	CHECK_EQ(c_right ? c_right["src"] : null, A)
	var/list/p_right = c_right ? params2list(c_right["params"]) : list()
	CHECK_EQ(p_right["right"], "1")
	nt_in_disarm()

	// Middle click (button 2)
	nt_in_arm(C)
	nt_in_click_dm(C, tx, ty, 2)
	CHECK_EQ(nt_in_wait_event(C, "click", 1), 1)
	CHECK_EQ(nt_in_barrier(C), 1)
	var/list/c_mid = nt_in_find("click", 1)
	CHECK_EQ(c_mid ? c_mid["src"] : null, A)
	var/list/p_mid = c_mid ? params2list(c_mid["params"]) : list()
	CHECK_EQ(p_mid["middle"], "1")
	nt_in_disarm()

	// Modifier click (Shift + Ctrl + Alt)
	nt_in_arm(C)
	nt_in_click_dm(C, tx, ty, 1, "Shift_L+Control_L+Alt_L")
	CHECK_EQ(nt_in_wait_event(C, "click", 1), 1)
	CHECK_EQ(nt_in_barrier(C), 1)
	var/list/c_mod = nt_in_find("click", 1)
	var/list/p_mod = c_mod ? params2list(c_mod["params"]) : list()
	CHECK_EQ(p_mod["shift"], "1")
	CHECK_EQ(p_mod["ctrl"], "1")
	CHECK_EQ(p_mod["alt"], "1")
	nt_in_disarm()

	// Negative control: clicking adjacent empty turf (2,3) misses A and hits turf
	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(2, 16), nt_vp_y(3, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 1), 1)
	CHECK_EQ(nt_in_barrier(C), 1)
	var/list/c_neg = nt_in_find("click", 1)
	CHECK_EQ(isturf(c_neg ? c_neg["src"] : null), 1)
	CHECK_EQ(c_neg ? c_neg["src"] == A : 1, 0)
	nt_in_disarm()

	// MouseWheel up (button 4) and down (button 5)
	nt_in_arm(C)
	nt_in_click_dm(C, tx, ty, 4)
	nt_in_click_dm(C, tx, ty, 5)
	CHECK_EQ(nt_in_wait_event(C, "wheel", 2), 1)
	CHECK_EQ(nt_in_barrier(C), 1)
	var/list/w_up = nt_in_find("wheel", 1)
	var/list/w_dn = nt_in_find("wheel", 2)
	CHECK_EQ(w_up && w_up["dy"] > 0, 1)
	CHECK_EQ(w_dn && w_dn["dy"] < 0, 1)
	nt_in_disarm()

// 2. mouse_opacity (0, 1 pixel-alpha, 2 bounding box) across planes and HUD screen_loc click
/proc/test_proactive_input_opacity_hud()
	var/client/C = nt_client

	var/turf/T = nt_vp_turf(2, 4)
	var/obj/nt_lower_plane/low = nt_track(new /obj/nt_lower_plane(T))
	var/obj/nt_upper_half/mid = nt_track(new /obj/nt_upper_half(T))
	var/obj/nt_zero_opacity/top = nt_track(new /obj/nt_zero_opacity(T))
	top = top

	var/obj/nt_hud_src/hud = nt_track(new /obj/nt_hud_src())
	C.screen += hud

	CHECK_EQ(nt_in_sync_geom(C), 1)
	nt_in_focus(C)

	// Left opaque half of tile (2,4): passes through mouse_opacity=0 top, hits mouse_opacity=1 mid
	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(2, 6), nt_vp_y(4, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 1), 1)
	CHECK_EQ(nt_in_barrier(C), 1)
	var/list/c_opq = nt_in_find("click", 1)
	CHECK_EQ(c_opq ? c_opq["src"] : null, mid)
	nt_in_disarm()

	// Right transparent half of tile (2,4): passes through top and mid, hits mouse_opacity=2 low
	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(2, 26), nt_vp_y(4, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 1), 1)
	CHECK_EQ(nt_in_barrier(C), 1)
	var/list/c_trn = nt_in_find("click", 1)
	CHECK_EQ(c_trn ? c_trn["src"] : null, low)
	nt_in_disarm()

	// HUD object at screen_loc="1,1" receives Click() with loc == null
	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(1, 16), nt_vp_y(1, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 1), 1)
	CHECK_EQ(nt_in_barrier(C), 1)
	var/list/c_hud = nt_in_find("click", 1)
	CHECK_EQ(c_hud ? c_hud["src"] : null, hud)
	CHECK_EQ(c_hud ? c_hud["loc"] : "bad", null)
	nt_in_disarm()

// 3. Atom-to-atom MouseDrag/MouseDrop, same-object drop boundary (515.1624), and inner/outer-mouse-pos
/proc/test_proactive_input_drag_mousepos()
	var/client/C = nt_client

	var/obj/nt_target_a/A = nt_track(new /obj/nt_target_a(nt_vp_turf(2, 4)))
	var/obj/nt_target_b/B = nt_track(new /obj/nt_target_b(nt_vp_turf(4, 4)))
	A.mouse_drop_zone = 1
	B.mouse_drop_zone = 1
	CHECK_EQ(nt_in_sync_geom(C), 1)
	nt_in_focus(C)

	// Drag A (2,4) across (3,4) onto B (4,4): verify mousedown, mousedrag, mouseup, and mousedrop
	nt_in_arm(C)
	nt_in_mousedown_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 1)
	nt_in_move_dm(C, nt_vp_x(3, 16), nt_vp_y(4, 16))
	nt_in_move_dm(C, nt_vp_x(4, 16), nt_vp_y(4, 16))
	nt_in_mouseup_dm(C, nt_vp_x(4, 16), nt_vp_y(4, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "mousedrop", 1), 1)
	CHECK_EQ(nt_in_barrier(C), 1)
	CHECK_EQ(nt_in_count("mousedown"), 1)
	CHECK_EQ(nt_in_count("mousedrag") >= 1, 1)
	CHECK_EQ(nt_in_count("mouseup"), 1)
	CHECK_EQ(nt_in_count("mousedrop"), 1)
	var/list/drp = nt_in_find("mousedrop", 1)
	CHECK_EQ(drp ? drp["src"] : null, A)
	CHECK_EQ(drp ? drp["over"] : null, B)
	nt_in_disarm()

	// Plain press/release on A immediately after an earlier drag fires Click(), not MouseDrop() (515.1624 guard)
	nt_in_arm(C)
	nt_in_mousedown_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 1)
	nt_in_mouseup_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 1), 1)
	CHECK_EQ(nt_in_barrier(C), 1)
	CHECK_EQ(nt_in_count("mousedrop"), 0)
	var/list/c_same = nt_in_find("click", 1)
	CHECK_EQ(c_same ? c_same["src"] : null, A)
	nt_in_disarm()

	// 516.1651+ inner-mouse-pos and outer-mouse-pos: measure two distinct points and verify displacement
	if(C.byond_version > 516 || (C.byond_version == 516 && C.byond_build >= 1651))
		nt_in_move_dm(C, nt_vp_x(2, 16), nt_vp_y(2, 16))
		var/list/imp1 = nt_in_parse_pair(winget(C, "map1", "inner-mouse-pos"), ",")
		var/list/omp1 = nt_in_parse_pair(winget(C, "map1", "outer-mouse-pos"), ",")
		nt_in_move_dm(C, nt_vp_x(4, 16), nt_vp_y(4, 16))
		var/list/imp2 = nt_in_parse_pair(winget(C, "map1", "inner-mouse-pos"), ",")
		var/list/omp2 = nt_in_parse_pair(winget(C, "map1", "outer-mouse-pos"), ",")
		CHECK_EQ(imp2[1] - imp1[1], 64)
		CHECK_EQ(omp2[1] - omp1[1], 64)
		CHECK_EQ(abs(imp2[2] - imp1[2]), 64)
		CHECK_EQ(abs(omp2[2] - omp1[2]), 64)

// 4. Key press/release macros, runtime macro set switching, movement keys, and INPUT focus handoff
/proc/test_proactive_input_macros_focus()
	var/client/C = nt_client
	CHECK_EQ(nt_in_sync_geom(C), 1)
	nt_in_focus(C)

	// Press and release F2 fires macro_down then macro_up
	nt_in_arm(C)
	nt_in_keydown(C, "F2")
	CHECK_EQ(nt_in_wait_event(C, "macro_down", 1), 1)
	nt_in_keyup(C, "F2")
	CHECK_EQ(nt_in_wait_event(C, "macro_up", 1), 1)
	CHECK_EQ(nt_in_barrier(C), 1)
	var/list/md_f2 = nt_in_find("macro_down", 1)
	var/list/mu_f2 = nt_in_find("macro_up", 1)
	CHECK_EQ(md_f2 ? md_f2["key"] : null, "F2")
	CHECK_EQ(mu_f2 ? mu_f2["key"] : null, "F2")
	nt_in_disarm()

	// Switch active window macro set to macro_alt: F2 fires macro_alt and NOT macro_down
	winset(C, "default", "macro=macro_alt")
	CHECK_EQ(winget(C, "default", "macro"), "macro_alt")
	nt_in_arm(C)
	nt_in_key(C, "F2")
	CHECK_EQ(nt_in_wait_event(C, "macro_alt", 1), 1)
	CHECK_EQ(nt_in_barrier(C), 1)
	CHECK_EQ(nt_in_count("macro_down"), 0)
	var/list/ma_f2 = nt_in_find("macro_alt", 1)
	CHECK_EQ(ma_f2 ? ma_f2["key"] : null, "F2")
	nt_in_disarm()
	winset(C, "default", "macro=macro_main")

	// Directional movement via D (.east) then Up (.north) from (4,4,1) -> (5,4,1) -> (5,5,1)
	var/start_x = C.mob.x
	var/start_y = C.mob.y
	nt_in_arm(C)
	nt_in_key(C, "d")
	CHECK_EQ(nt_in_wait_event(C, "move", 1), 1)
	nt_in_key(C, "Up")
	CHECK_EQ(nt_in_wait_event(C, "move", 2), 1)
	CHECK_EQ(nt_in_barrier(C), 1)
	CHECK_EQ(C.mob.x, start_x + 1)
	CHECK_EQ(C.mob.y, start_y + 1)
	nt_in_disarm()

	// Focus input1, confirm focus via winget, type bound macro letters "wasdk42"
	// (must yield to focused INPUT, not trigger move/K macros), then restore map1 focus
	var/inp_cx = nt_in_inp_x + 40
	var/inp_cy = nt_in_inp_y + round(nt_in_inp_h / 2)
	nt_in_arm(C)
	nt_in_click_client(C, inp_cx, inp_cy, 1)
	CHECK_EQ(winget(C, "input1", "focus"), "true")
	nt_in_type(C, "wasdk42", 1, 1)
	CHECK_EQ(nt_in_wait_event(C, "input_submit", 1), 1)
	var/list/sub = nt_in_find("input_submit", 1)
	CHECK_EQ(sub ? sub["text"] : null, "wasdk42")
	CHECK_EQ(nt_in_count("move"), 0)
	CHECK_EQ(nt_in_count("macro_down"), 0)
	nt_in_disarm()

	// Return focus to map1 and verify bound character macro K fires again
	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(3, 16), nt_vp_y(3, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 1), 1)
	nt_in_key(C, "k")
	CHECK_EQ(nt_in_wait_event(C, "macro_down", 1), 1)
	CHECK_EQ(nt_in_barrier(C), 1)
	var/list/md_k = nt_in_find("macro_down", 1)
	CHECK_EQ(md_k ? md_k["key"] : null, "K")
	nt_in_disarm()

// 5. Any/Any+UP macros, mouse macros with pass-through (516.1674+), client/Command(), and long/unrecognized command safety.
/proc/test_proactive_input_any_mouse_command()
	var/client/C = nt_client
	CHECK_EQ(nt_in_sync_geom(C), 1)
	nt_in_focus(C)

	// Runtime Any and Any+UP macro set cloned from macro_alt (already provides F4 barrier)
	winclone(C, "macro_alt", "pro_any_m")
	winset(C, "pro_any_m.Any", "parent=pro_any_m;name=Any;command=\"nt-pro-any-down \[\[*]]\"")
	winset(C, "pro_any_m.AnyUp", "parent=pro_any_m;name=Any+UP;command=\"nt-pro-any-up \[\[*]]\"")
	winset(C, "default", "macro=pro_any_m")
	CHECK_EQ(winget(C, "default", "macro"), "pro_any_m")

	nt_in_arm(C)
	nt_in_keydown(C, "a")
	CHECK_EQ(nt_in_wait_event(C, "pro_any_down", 1), 1)
	nt_in_keyup(C, "a")
	CHECK_EQ(nt_in_wait_event(C, "pro_any_up", 1), 1)
	nt_in_keydown(C, "grave")
	CHECK_EQ(nt_in_wait_event(C, "pro_any_down", 2), 1)
	nt_in_keyup(C, "grave")
	CHECK_EQ(nt_in_wait_event(C, "pro_any_up", 2), 1)
	CHECK_EQ(nt_in_barrier(C), 1)
	var/list/ad1 = nt_in_find("pro_any_down", 1)
	var/list/au1 = nt_in_find("pro_any_up", 1)
	var/list/ad2 = nt_in_find("pro_any_down", 2)
	CHECK_EQ(ad1 ? ad1["key"] : null, "A")
	CHECK_EQ(au1 ? au1["key"] : null, "A")
	CHECK_EQ(ad2 ? ad2["key"] : null, "`")
	nt_in_disarm()

	winset(C, "default", "macro=macro_main")
	CHECK_EQ(nt_in_sync_geom(C), 1)

	// Mouse macro (MouseClick) suppressing default Click() when pass-through=false,
	// and firing both macro + Click() when pass-through=true on 516.1674+
	var/obj/nt_target_a/A = nt_track(new /obj/nt_target_a(nt_vp_turf(2, 4)))
	winclone(C, "macro_alt", "pro_mouse_m")
	winset(C, "pro_mouse_m.MouseClick", "parent=pro_mouse_m;name=MouseClick;command=\"nt-pro-mouse-macro\"")
	winset(C, "default", "macro=pro_mouse_m")
	CHECK_EQ(winget(C, "default", "macro"), "pro_mouse_m")

	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "pro_mouse_macro", 1), 1)
	CHECK_EQ(nt_in_barrier(C), 1)
	CHECK_EQ(nt_in_count("pro_mouse_macro") >= 1, 1)
	CHECK_EQ(nt_in_count("click"), 0)
	nt_in_disarm()

	if(C.byond_version > 516 || (C.byond_version == 516 && C.byond_build >= 1674))
		winset(C, "pro_mouse_m.MouseClick", "pass-through=true")
		CHECK_EQ(winget(C, "pro_mouse_m.MouseClick", "pass-through"), "true")
		nt_in_arm(C)
		nt_in_click_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 1)
		CHECK_EQ(nt_in_wait_event(C, "click", 1), 1)
		CHECK_EQ(nt_in_barrier(C), 1)
		CHECK_EQ(nt_in_count("pro_mouse_macro") >= 1, 1)
		var/list/c_pt = nt_in_find("click", 1)
		CHECK_EQ(c_pt ? c_pt["src"] : null, A)
		nt_in_disarm()

	winset(C, "default", "macro=macro_main")
	CHECK_EQ(nt_in_sync_geom(C), 1)

	// /client/Command() dispatch on unrecognized command (plus !unknown 69199),
	// 4200-char raw command safety (94166), and .dms F7 macro
	nt_pro_in_cmd_armed = 1
	nt_in_arm(C)
	winset(C, null, list("command" = "nt_unrecognized_cmd_probe"))
	winset(C, null, list("command" = "!nt_unknown_cmd"))
	var/long_cmd = "nt-macro-down "
	for(var/i = 1 to 260)
		long_cmd += "0123456789abcdef"
	winset(C, null, list("command" = long_cmd))
	nt_in_key(C, "F7")
	CHECK_EQ(nt_in_wait_event(C, "pro_command", 1), 1)
	CHECK_EQ(nt_in_wait_event(C, "macro_down", 1), 1)
	CHECK_EQ(nt_in_wait_event(C, "dms_macro", 1), 1)
	CHECK_EQ(nt_in_barrier(C), 1)
	CHECK_EQ(nt_in_count("pro_command") >= 1, 1)
	nt_in_disarm()
	nt_pro_in_cmd_armed = 0
