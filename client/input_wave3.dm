// Input Wave 3 additive regression module for client/input.dme.
// Reuses client/input_helper.dm and client/input_bridge.py (observed synchronization, zero blind sleeps).
// Non-colliding nt_w3i_* symbols: safe alongside PR 4 base, input_wave2.dm, and proactive_input.dm.
// Integration (post-Wave 2):
//   1. #include "input_wave3.dm" after #include "input_helper.dm" in client/input.dme
//   2. Call nt_input_wave3_register() from /proc/nt_client_register()
//   3. Call nt_w3_input_cleanup(C) from /proc/nt_client_reset_skin(client/C)
//   4. Add the verified Wave 3 literal branch directly inside /proc/known_failures(id)
//      (see input-wave3/README.md for exact DME-level block).

var/nt_w3i_track_mousemove = 0
var/nt_w3i_prompt_done = 0
var/nt_w3i_prompt_val = null
var/image/nt_w3i_hover_img = null
var/nt_w3i_hover_attach = 0

/obj/nt_w3i_item
	name = "w3i_item"
	mouse_opacity = 2

/obj/nt_w3i_item/New()
	..()
	icon = nt_in_icon_solid("#30b0e0")

/obj/nt_w3i_item/MouseMove(location, control, params)
	if(nt_w3i_track_mousemove && usr && usr.client)
		nt_in_record(usr.client, list("kind" = "w3i_mousemove", "src" = src, "loc" = location, "ctrl" = control, "params" = params))
	return ..()

/obj/nt_w3i_menu_obj
	name = "w3i_menu_obj"
	mouse_opacity = 2

/obj/nt_w3i_menu_obj/New()
	..()
	icon = nt_in_icon_solid("#e06030")

/obj/nt_w3i_menu_obj/verb/nt_w3i_menu_act()
	set name = "AA W3I Menu"
	set src in view(usr)
	if(usr && usr.client)
		nt_in_record(usr.client, list("kind" = "w3i_menu", "src" = src))

/obj/nt_w3i_inelig
	name = "w3i_inelig"
	mouse_opacity = 2

/obj/nt_w3i_inelig/New()
	..()
	icon = nt_in_icon_solid("#4090e0")

/obj/nt_w3i_inelig/verb/nt_w3i_inelig_act()
	set name = "AB W3I Inelig"
	set src in view(usr)
	if(usr && usr.client)
		nt_in_record(usr.client, list("kind" = "w3i_inelig", "src" = src))

/obj/nt_w3i_inv_item
	name = "w3i_inv_item"

/obj/nt_w3i_inv_item/verb/nt_w3i_inv_ping()
	set name = "nt-w3i-inv-ping"
	set hidden = 1
	if(usr && usr.client)
		nt_in_record(usr.client, list("kind" = "w3i_inv_ping", "src" = src))

/obj/nt_w3i_pm
	name = "w3i_pm"
	plane = 7
	appearance_flags = PLANE_MASTER
	screen_loc = "LEFT,BOTTOM"
	mouse_opacity = 1

/obj/nt_w3i_plane_dot
	name = "w3i_plane_dot"
	plane = 7
	mouse_opacity = 1

/obj/nt_w3i_plane_dot/New()
	..()
	icon = nt_in_icon_solid("#30d070")

/obj/nt_w3i_alpha_icon
	name = "w3i_alpha_icon"
	mouse_opacity = 1

/obj/nt_w3i_alpha_icon/New()
	..()
	icon = nt_in_icon_solid("#e05020")

/obj/nt_w3i_rs_mask
	name = "w3i_rs_mask"
	icon = 'fixtures/alpha_mask_strip.png'
	mouse_opacity = 0

/obj/nt_w3i_rs_half
	name = "w3i_rs_half"
	icon = 'fixtures/half_opaque.png'
	mouse_opacity = 0

/obj/nt_w3i_inset_panel
	name = "w3i_inset_panel"
	appearance_flags = KEEP_TOGETHER
	mouse_opacity = 1

/obj/nt_w3i_inset_panel/New()
	..()
	icon = 'fixtures/half_opaque.png'

/obj/nt_w3i_inset_child
	name = "w3i_inset_child"
	blend_mode = BLEND_INSET_OVERLAY
	mouse_opacity = 1

/obj/nt_w3i_inset_child/New()
	..()
	icon = nt_in_icon_solid("#40c0ff")

/obj/nt_w3i_kt_parent
	name = "w3i_kt_parent"
	appearance_flags = KEEP_TOGETHER
	mouse_opacity = 1

/obj/nt_w3i_kt_parent/New()
	..()
	icon = 'fixtures/blank32.png'

/obj/nt_w3i_kt_mid
	name = "w3i_kt_mid"
	mouse_opacity = 1

/obj/nt_w3i_kt_mid/New()
	..()
	icon = 'fixtures/blank32.png'

/obj/nt_w3i_kt_grand
	name = "w3i_kt_grand"
	vis_flags = VIS_INHERIT_ID
	mouse_opacity = 2

/obj/nt_w3i_kt_grand/New()
	..()
	icon = nt_in_icon_solid("#d040e0")

/obj/nt_w3i_scaled_vis
	name = "w3i_scaled_vis"
	mouse_opacity = 2

/obj/nt_w3i_scaled_vis/New()
	..()
	icon = nt_in_icon_solid("#e0c030")

/obj/nt_w3i_ov_turn
	name = "w3i_ov_turn"
	icon = 'fixtures/blank32.png'
	mouse_opacity = 1

/obj/nt_w3i_sight_mark
	name = "w3i_sight_mark"
	mouse_opacity = 2

/obj/nt_w3i_sight_mark/New()
	..()
	icon = nt_in_icon_solid("#40e090")

/obj/nt_w3i_wall
	name = "w3i_wall"
	opacity = 1
	mouse_opacity = 2

/obj/nt_w3i_wall/New()
	..()
	icon = nt_in_icon_solid("#606060")

/turf/nt_w3i_iconless
	name = "w3i_iconless"
	icon = null
	mouse_opacity = 2

/obj/nt_w3i_maptext
	name = "w3i_maptext"
	icon = 'fixtures/blank32.png'
	mouse_opacity = 2
	maptext_width = 96
	maptext_height = 32

/obj/nt_w3i_maptext/MouseExited(location, control, params)
	if(usr && usr.client)
		nt_in_record(usr.client, list("kind" = "w3i_mtexit", "src" = src, "ctrl" = control, "params" = params))
	return ..()

/obj/nt_w3i_hover_tile_hook
	name = "w3i_hover_tile"
	mouse_opacity = 2

/obj/nt_w3i_hover_tile_hook/New()
	..()
	icon = nt_in_icon_solid("#282828")

/obj/nt_w3i_hover_tile_hook/MouseEntered(location, control, params)
	if(nt_w3i_hover_attach && usr && usr.client && nt_w3i_hover_img)
		nt_w3i_hover_img.loc = src
	return ..()

// MouseMove is scoped to /obj/nt_w3i_item so unrelated cases do not pay global /client/MouseMove traffic

// Wave 3 client verbs
/client/verb/nt_w3i_file_text(F as icon|null, T as text)
	set name = "nt-w3i-file-text"
	nt_in_record(src, list("kind" = "w3i_file_text", "f" = F, "t" = T))

/client/verb/nt_w3i_mdrop(dcell as text, pcell as text, oloc as text)
	set name = "nt-w3i-mdrop"
	set hidden = 1
	nt_in_record(src, list("kind" = "w3i_mdrop", "dcell" = dcell, "pcell" = pcell, "oloc" = oloc))

/client/verb/nt_w3i_mm(s as null|atom in world)
	set name = "nt-w3i-mm"
	set hidden = 1
	set popup_menu = 0
	nt_in_record(src, list("kind" = "w3i_mm", "s" = s))

/client/verb/nt_w3i_dotkey()
	set name = ".keytest"
	set hidden = 1
	nt_in_record(src, list("kind" = "w3i_dotkey"))

/client/verb/nt_w3i_fn(tag as text)
	set name = "nt-w3i-fn"
	set hidden = 1
	nt_in_record(src, list("kind" = "w3i_fn", "tag" = tag))

/client/verb/nt_w3i_nr(tag as text)
	set name = "nt-w3i-nr"
	set hidden = 1
	nt_in_record(src, list("kind" = "w3i_nr", "tag" = tag))

/proc/nt_w3i_first_wid(windows_str)
	if(!istext(windows_str) || !length(windows_str))
		return ""
	var/colon = findtext(windows_str, ":")
	if(colon <= 1)
		return ""
	return copytext(windows_str, 1, colon)

/proc/nt_w3i_wait_prompt(client/C, pattern, want_open = 1, timeout_ticks = 40)
	var/t = 0
	while(t < timeout_ticks && nt_client_is_active(C))
		var/list/lw = nt_in_rpc(list("action" = "list_windows", "pattern" = pattern), 20)
		if(lw["status"] == "ok")
			var/cnt = text2num(lw["count"])
			if(want_open && cnt >= 1)
				return lw
			if(!want_open && cnt == 0)
				return lw
		sleep(world.tick_lag)
		t++
	return null

/proc/nt_w3i_wait_prompt_change(client/C, pattern, old_wid, timeout_ticks = 40)
	var/t = 0
	while(t < timeout_ticks && nt_client_is_active(C))
		var/list/lw = nt_in_rpc(list("action" = "list_windows", "pattern" = pattern), 20)
		if(lw["status"] == "ok" && text2num(lw["count"]) >= 1)
			var/cur_wid = nt_w3i_first_wid("[lw["windows"]]")
			if(length(cur_wid) && cur_wid != old_wid)
				return lw
		sleep(world.tick_lag)
		t++
	return null

/proc/nt_w3i_wait_pixel(client/C, dm_x, dm_y, want_rgb, tag, timeout_ticks = 20)
	var/t = 0
	while(t < timeout_ticks && nt_client_is_active(C))
		var/icon/I = nt_in_capture_map(C, tag)
		if(nt_in_norm_rgb(I.GetPixel(dm_x, dm_y)) == want_rgb)
			return 1
		sleep(world.tick_lag)
		t++
	return 0

/proc/nt_w3_input_cleanup(client/C)
	nt_w3i_track_mousemove = 0
	nt_w3i_hover_attach = 0
	if(nt_w3i_hover_img && C)
		C.images -= nt_w3i_hover_img
	nt_w3i_hover_img = null
	if(!nt_client_is_active(C))
		return
	if(C.mob)
		C.mob.sight = 0
		C.mob.invisibility = 0
		for(var/obj/nt_w3i_inv_item/II in C.mob.contents)
			del(II)
	C.eye = C.mob
	C.show_popup_menus = 0
	winset(C, "default", "macro=macro_main")
	for(var/cid in list("w3i_grid", "w3i_info"))
		if(winget(C, cid, "type"))
			winset(C, cid, "parent=")
	for(var/wid in list("w3i_win_noclose", "w3i_win_close"))
		if(winget(C, wid, "type"))
			winset(C, wid, "is-visible=false;parent=")
	for(var/mname in list("macro_w3i_file", "macro_w3i_grid", "macro_w3i_mm", "macro_w3i_fn", "macro_w3i_arrow", "macro_w3i_nr"))
		if(winget(C, mname, "type"))
			winset(C, mname, "parent=")
	winset(C, "default.input1", list("is-default" = "false", "text" = "", "is-visible" = "true"))
	winset(C, "default.map1", "icon-size=32;focus=true")

/proc/nt_input_wave3_register()
	test("client/input/prompt/file_none_and_password", /proc/test_w3i_prompt_file_password, list(2961603, 2681197, 2707344))
	test("client/input/grid/click_drag_and_cells", /proc/test_w3i_grid_click_drag_cells, list(2913203, 2655759, 1376845))
	test("client/input/macro/mousemove_blank_and_dotkey", /proc/test_w3i_macro_mm_dotkey, list(2913412, 119032, 2132491))
	test("client/input/hit/alpha_masks_and_plane", /proc/test_w3i_hit_alpha_plane, list(2653169, 2561334, 2546174, 2540661, 2655083))
	test("client/input/menu/plane_transform_and_eligibility", /proc/test_w3i_menu_plane_transform, list(2540670, 2469308, 2042462, 2378537, 2702426, 115079))
	test("client/input/hit/coords_and_vis_groups", /proc/test_w3i_hit_coords_vis_groups, list(2470185, 1855534, 2459956, 2540790, 2064775))
	test("client/input/hit/transform_overlay_and_sight", /proc/test_w3i_hit_xform_sight, list(2352648, 2165098, 2101582, 2096549, 1305482))
	test("client/input/hover/maptext_and_indicators", /proc/test_w3i_hover_maptext_ind, list(2220034, 2086681, 867507))
	test("client/input/macro/nonrepeat_and_arrow_focus", /proc/test_w3i_macro_nonrepeat_arrow, list(2222738, 2219954, 1830527, 1626119, 101306))
	test("client/input/window/nonclosable_alt_f4", /proc/test_w3i_window_alt_f4, 75701)

// W3-1. Threads 2961603 (516.1652 -> 516.1653), 2681197, 2707344: icon|null verb prompt, empty password prompt, post-click prompt
/proc/test_w3i_prompt_file_password()
	var/client/C = nt_client

	// Part A (2961603): verb(F as icon|null, T as text) invoked via macro advances to text prompt and delivers F=null, T="ok1653"
	winclone(C, "macro_alt", "macro_w3i_file")
	winset(C, "macro_w3i_file.f8", list("parent" = "macro_w3i_file", "name" = "F8", "command" = "nt-w3i-file-text"))
	winset(C, "default", "macro=macro_w3i_file")
	nt_in_must_sync_geom(C, 1)

	nt_in_arm(C)
	nt_in_key(C, "F8")
	var/list/lw_file = nt_w3i_wait_prompt(C, "nt-w3i-file-text", 1, 40)
	CHECK_EQ(!!lw_file, 1)
	var/wins_str = lw_file ? "[lw_file["windows"]]" : ""
	var/is_icon_dlg = (findtext(wins_str, "%5Bicon%5D") || findtext(wins_str, "\[icon]")) ? 1 : 0
	var/is_text_dlg = (findtext(wins_str, "%22text%22") || findtext(wins_str, "\"text\"")) ? 1 : 0
	var/prompt_kind_ok = (is_icon_dlg || is_text_dlg) ? 1 : 0
	var/prompt_dismissed = 0
	var/repeated_icon_loop = 0
	var/icon_choice_valid = 1
	if(is_icon_dlg)
		var/wid1 = nt_w3i_first_wid(wins_str)
		icon_choice_valid = 0
		if(length(wid1))
			// Activate the focused None button rather than cancelling the chooser
			nt_in_key(C, "space", 1)
			var/list/lw_after = nt_w3i_wait_prompt_change(C, "nt-w3i-file-text", wid1, 40)
			if(lw_after)
				var/wins2 = "[lw_after["windows"]]"
				var/wid2 = nt_w3i_first_wid(wins2)
				var/after_is_icon = (findtext(wins2, "%5Bicon%5D") || findtext(wins2, "\[icon]")) ? 1 : 0
				var/after_is_text = (findtext(wins2, "%22text%22") || findtext(wins2, "\"text\"")) ? 1 : 0
				if(after_is_icon && length(wid2) && wid2 != wid1)
					// Witnessed a distinct repeated [icon] chooser after choosing None (2961603)
					icon_choice_valid = 1
					repeated_icon_loop = 1
					nt_in_key(C, "Escape", 1)
					prompt_dismissed = !!nt_w3i_wait_prompt(C, "nt-w3i-file-text", 0, 40)
				else if(after_is_text)
					icon_choice_valid = 1
					nt_in_prompt_type(C, "ok1653", 1, "nt-w3i-file-text")
					prompt_dismissed = !!nt_w3i_wait_prompt(C, "nt-w3i-file-text", 0, 40)
				else if(text2num(lw_after["count"]) > 0)
					nt_in_key(C, "Escape", 1)
					nt_w3i_wait_prompt(C, "nt-w3i-file-text", 0, 40)
			else
				nt_in_key(C, "Escape", 1)
				nt_w3i_wait_prompt(C, "nt-w3i-file-text", 0, 40)
	else if(is_text_dlg)
		nt_in_prompt_type(C, "ok1653", 1, "nt-w3i-file-text")
		prompt_dismissed = !!nt_w3i_wait_prompt(C, "nt-w3i-file-text", 0, 40)
	else if(lw_file)
		nt_in_key(C, "Escape", 1)
		nt_w3i_wait_prompt(C, "nt-w3i-file-text", 0, 40)
	CHECK_EQ(prompt_kind_ok, 1)
	CHECK_EQ(icon_choice_valid, 1)
	CHECK_EQ(prompt_dismissed, 1)
	nt_in_focus(C)
	nt_in_must_barrier(C)
	CHECK_EQ(repeated_icon_loop, 0)
	var/w3i_file_hits = nt_in_count("w3i_file_text")
	CHECK_EQ(w3i_file_hits, repeated_icon_loop ? 0 : 1)
	if(!repeated_icon_loop)
		var/list/eft = nt_in_find("w3i_file_text", 1)
		CHECK_EQ(!!eft, 1)
		if(eft)
			CHECK_EQ(isnull(eft["f"]), 1)
			CHECK_EQ(eft["t"], "ok1653")

	winset(C, "default", "macro=macro_main")
	nt_in_must_sync_geom(C, 1)

	// Part B (2681197): empty password prompt returns "" and does not prevent subsequent input() dialogs
	nt_w3i_prompt_done = 0
	nt_w3i_prompt_val = "sentinel"
	spawn(0)
		nt_w3i_prompt_val = input(C, "Enter password", "W3IPass") as password
		nt_w3i_prompt_done = 1
	CHECK_EQ(!!nt_w3i_wait_prompt(C, "W3IPass", 1, 40), 1)
	nt_in_key(C, "Return", 1)
	CHECK_EQ(!!nt_w3i_wait_prompt(C, "W3IPass", 0, 40), 1)
	var/pt = 0
	while(!nt_w3i_prompt_done && pt < 40)
		sleep(world.tick_lag)
		pt++
	CHECK_EQ(nt_w3i_prompt_done, 1)
	CHECK_EQ(nt_w3i_prompt_val, "")

	nt_w3i_prompt_done = 0
	nt_w3i_prompt_val = null
	spawn(0)
		nt_w3i_prompt_val = input(C, "After password", "W3IAfterPW") as text
		nt_w3i_prompt_done = 1
	CHECK_EQ(!!nt_w3i_wait_prompt(C, "W3IAfterPW", 1, 40), 1)
	nt_in_prompt_type(C, "afterpw", 1, "W3IAfterPW")
	CHECK_EQ(!!nt_w3i_wait_prompt(C, "W3IAfterPW", 0, 40), 1)
	pt = 0
	while(!nt_w3i_prompt_done && pt < 40)
		sleep(world.tick_lag)
		pt++
	CHECK_EQ(nt_w3i_prompt_done, 1)
	CHECK_EQ(nt_w3i_prompt_val, "afterpw")

	// Part C (2707344): rapid clicks across distinct targets followed by input() prompt work cleanly
	var/obj/nt_target_a/A = nt_track(new /obj/nt_target_a(nt_vp_turf(2, 4)))
	var/obj/nt_target_b/B = nt_track(new /obj/nt_target_b(nt_vp_turf(4, 4)))
	nt_in_focus(C)
	nt_in_must_sync_geom(C, 1)
	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 1)
	nt_in_click_dm(C, nt_vp_x(4, 16), nt_vp_y(4, 16), 1)
	nt_in_click_dm(C, nt_vp_x(4, 2), nt_vp_y(2, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 3), 1)
	nt_in_must_barrier(C)
	var/list/c1 = nt_in_find("click", 1)
	var/list/c2 = nt_in_find("click", 2)
	CHECK_EQ(c1 ? c1["src"] : null, A)
	CHECK_EQ(c2 ? c2["src"] : null, B)

	nt_w3i_prompt_done = 0
	nt_w3i_prompt_val = null
	spawn(0)
		nt_w3i_prompt_val = input(C, "Post clicks", "W3IPostClk") as text
		nt_w3i_prompt_done = 1
	CHECK_EQ(!!nt_w3i_wait_prompt(C, "W3IPostClk", 1, 40), 1)
	nt_in_prompt_type(C, "ok2707", 1, "W3IPostClk")
	CHECK_EQ(!!nt_w3i_wait_prompt(C, "W3IPostClk", 0, 40), 1)
	pt = 0
	while(!nt_w3i_prompt_done && pt < 40)
		sleep(world.tick_lag)
		pt++
	CHECK_EQ(nt_w3i_prompt_done, 1)
	CHECK_EQ(nt_w3i_prompt_val, "ok2707")
	nt_w3_input_cleanup(C)

// W3-2. Threads 2913203, 2655759, 1376845: grid click & hover params, stationary click emits no extra MouseMove, map->grid drop, cell->cell MouseDrop macro
/proc/test_w3i_grid_click_drag_cells()
	var/client/C = nt_client

	winset(C, "w3i_grid", list("parent" = "default", "type" = "grid", "pos" = "0,198", "size" = "116x40", "cells" = "2x1", "drop-zone" = "true"))
	var/obj/nt_w3i_item/G1 = nt_track(new /obj/nt_w3i_item())
	G1.name = "GridOne"
	var/obj/nt_w3i_item/G2 = nt_track(new /obj/nt_w3i_item())
	G2.name = "GridTwo"
	C << output(G1, "w3i_grid:1,1")
	C << output(G2, "w3i_grid:2,1")

	winset(C, "default.map1", "focus=true")
	nt_in_must_sync_geom(C, 1)

	// Control: prove /obj/nt_w3i_item/MouseMove is active on map1 before checking absence on stationary grid click (1376845)
	var/obj/nt_w3i_item/MM_ctrl = nt_track(new /obj/nt_w3i_item(nt_vp_turf(2, 2)))
	CHECK_EQ(nt_w3i_wait_pixel(C, nt_vp_x(2, 16), nt_vp_y(2, 16), "#30b0e0", "w3i_grid_mm"), 1)
	nt_w3i_track_mousemove = 1
	nt_in_arm(C)
	nt_in_move_dm(C, nt_vp_x(2, 10), nt_vp_y(2, 16))
	nt_in_wait_event(C, "mouseenter", 1, 30)
	nt_in_move_dm(C, nt_vp_x(2, 20), nt_vp_y(2, 16))
	CHECK_EQ(nt_in_wait_event(C, "w3i_mousemove", 1, 30), 1)
	nt_in_must_barrier(C)
	var/list/mmc = nt_in_find("w3i_mousemove", 1)
	CHECK_EQ(mmc ? mmc["src"] : null, MM_ctrl)
	del(MM_ctrl)

	// Part A (2655759 & 1376845): hover cell 1,1 (MouseEntered carries icon-x/icon-y/cell), then stationary click emits Click with zero extra MouseMove
	nt_in_arm(C)
	nt_in_move_client(C, 20, 218)
	CHECK_EQ(nt_in_wait_event(C, "mouseenter", 1, 30), 1)
	var/list/gme = nt_in_last("mouseenter")
	CHECK_EQ(gme ? gme["src"] : null, G1)
	CHECK_EQ(gme ? gme["ctrl"] : null, "default.w3i_grid")
	if(gme)
		var/list/gmep = params2list(gme["params"])
		CHECK_EQ(!!text2num(gmep["icon-x"]), 1)
		CHECK_EQ(!!text2num(gmep["icon-y"]), 1)
		CHECK_EQ(gmep["cell"], "1,1")

	var/mm_before_click = nt_in_count("w3i_mousemove")
	nt_in_click_client(C, 20, 218, 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 1, 30), 1)
	winset(C, "default.map1", "focus=true")
	nt_in_must_barrier(C)
	var/list/gc = nt_in_find("click", 1)
	CHECK_EQ(gc ? gc["src"] : null, G1)
	CHECK_EQ(gc ? gc["loc"] : null, "1,1")
	CHECK_EQ(gc ? gc["ctrl"] : null, "default.w3i_grid")
	CHECK_EQ(nt_in_count("w3i_mousemove"), mm_before_click)

	// Part B (2655759): drag map object A onto w3i_grid -> MouseDrop over_ctrl is "default.w3i_grid"
	nt_w3i_track_mousemove = 0
	var/obj/nt_target_a/A = nt_track(new /obj/nt_target_a(nt_vp_turf(2, 4)))
	CHECK_EQ(nt_w3i_wait_pixel(C, nt_vp_x(2, 16), nt_vp_y(4, 16), "#e02020", "w3i_grid_a"), 1)
	nt_in_arm(C)
	nt_in_mousedown_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 1)
	nt_in_move_dm(C, nt_vp_x(2, 16), nt_vp_y(2, 16))
	nt_in_move_client(C, 86, 218)
	nt_in_mouseup_client(C, 86, 218, 1)
	CHECK_EQ(nt_in_wait_event(C, "mousedrop", 1, 30), 1)
	winset(C, "default.map1", "focus=true")
	nt_in_must_barrier(C)
	var/list/gd = nt_in_find("mousedrop", 1)
	CHECK_EQ(gd ? gd["src"] : null, A)
	CHECK_EQ(gd ? gd["over"] : null, G2)
	CHECK_EQ(gd ? gd["over_ctrl"] : null, "default.w3i_grid")

	// Part C (2913203): MouseDrop macro receives [[drag-cell]] = "1,1" and [[drop-cell]] = "2,1"
	winclone(C, "macro_alt", "macro_w3i_grid")
	winset(C, "macro_w3i_grid.md", list("parent" = "macro_w3i_grid", "name" = "MouseDrop", "command" = "nt-w3i-mdrop \"\[\[drag-cell]]\" \"\[\[drop-cell]]\" \"\[\[over.loc]]\""))
	winset(C, "default", "macro=macro_w3i_grid")
	winset(C, "default.map1", "focus=true")
	nt_in_must_sync_geom(C, 1)

	nt_in_arm(C)
	nt_in_must_rpc(list("action" = "mousedown", "coord" = "client", "x" = 28, "y" = 218, "button" = 1, "inner_w" = nt_in_inner_w, "inner_h" = nt_in_inner_h))
	nt_in_move_client(C, 56, 218)
	nt_in_move_client(C, 86, 218)
	nt_in_mouseup_client(C, 86, 218, 1)
	CHECK_EQ(nt_in_wait_event(C, "w3i_mdrop", 1, 30), 1)
	winset(C, "default.map1", "focus=true")
	nt_in_must_barrier(C)
	var/list/md = nt_in_find("w3i_mdrop", 1)
	CHECK_EQ(md ? md["dcell"] : null, "1,1")
	CHECK_EQ(md ? md["pcell"] : null, "2,1")
	nt_w3_input_cleanup(C)

// W3-3. Threads 2913412, 119032, 2132491: MouseMove macro skipped over void space, .key* command macro, runtime F1/F2 rebinding
/proc/test_w3i_macro_mm_dotkey()
	var/client/C = nt_client

	// Part A (2913412): MouseMove macro fires over map atoms and stays silent over off-map blank void
	var/turf/nt_vis_red/R_mm = new /turf/nt_vis_red(locate(1, 1, 2))
	winclone(C, "macro_alt", "macro_w3i_mm")
	winset(C, "macro_w3i_mm.mm", list("parent" = "macro_w3i_mm", "name" = "MouseMove", "command" = "nt-w3i-mm \[\[src]]"))
	winset(C, "default", "macro=macro_w3i_mm")
	C.eye = R_mm
	// On locate(1,1,2) with view=2, viewport tile (3,3) is (1,1,2) red turf (#e02020), while (1,1) is off-map black void (#000000)
	CHECK_EQ(nt_w3i_wait_pixel(C, nt_vp_x(3, 16), nt_vp_y(3, 16), "#e02020", "w3i_mm_red"), 1)
	CHECK_EQ(nt_w3i_wait_pixel(C, nt_vp_x(1, 16), nt_vp_y(1, 16), "#000000", "w3i_mm_void"), 1)
	nt_in_must_sync_geom(C, 1)

	// Control: moving across (3,3) fires MouseMove macro with turf (1,1,2)
	nt_in_arm(C)
	nt_in_move_dm(C, nt_vp_x(3, 10), nt_vp_y(3, 16))
	nt_in_move_dm(C, nt_vp_x(3, 22), nt_vp_y(3, 16))
	CHECK_EQ(nt_in_wait_event(C, "w3i_mm", 1, 30), 1)
	nt_in_must_barrier(C)
	var/list/em = nt_in_last("w3i_mm")
	CHECK_EQ(em ? em["s"] : null, R_mm)

	// Subject (2913412): moving strictly within off-map void (1,1) emits zero MouseMove macro calls
	nt_in_move_dm(C, nt_vp_x(1, 8), nt_vp_y(1, 16))
	nt_in_must_barrier(C)
	nt_in_arm(C)
	nt_in_move_dm(C, nt_vp_x(1, 16), nt_vp_y(1, 16))
	nt_in_move_dm(C, nt_vp_x(1, 24), nt_vp_y(1, 16))
	nt_in_must_barrier(C)
	CHECK_EQ(nt_in_count("w3i_mm"), 0)

	C.eye = C.mob
	new /turf/nt_floor(R_mm)
	CHECK_EQ(nt_w3i_wait_pixel(C, nt_vp_x(1, 16), nt_vp_y(1, 16), "#202020", "w3i_mm_back"), 1)

	// Part B (119032 & 2132491): .key* verb macro + runtime F1/F2 rebinding on a macro set without F1/F2 in skin
	winclone(C, "macro_alt", "macro_w3i_fn")
	// Remove macro_alt's inherited F2 so F1 and F2 are both bound purely at runtime via winset
	winset(C, "macro_w3i_fn.F2", "parent=")
	winset(C, "macro_w3i_fn.dotk", list("parent" = "macro_w3i_fn", "name" = "K", "command" = ".keytest"))
	winset(C, "macro_w3i_fn.rf1", list("parent" = "macro_w3i_fn", "name" = "F1", "command" = "nt-w3i-fn F1"))
	winset(C, "macro_w3i_fn.rf2", list("parent" = "macro_w3i_fn", "name" = "F2", "command" = "nt-w3i-fn F2"))
	winset(C, "default", "macro=macro_w3i_fn")
	nt_in_must_sync_geom(C, 1)

	nt_in_arm(C)
	nt_in_key(C, "k")
	CHECK_EQ(nt_in_wait_event(C, "w3i_dotkey", 1, 30), 1)
	nt_in_key(C, "F1")
	nt_in_wait_event(C, "w3i_fn", 1, 30)
	nt_in_key(C, "F2")
	CHECK_EQ(nt_in_wait_event(C, "w3i_fn", 2, 30), 1)
	nt_in_must_barrier(C)
	CHECK_EQ(nt_in_count("w3i_dotkey"), 1)
	var/list/fn1 = nt_in_find("w3i_fn", 1)
	var/list/fn2 = nt_in_find("w3i_fn", 2)
	CHECK_EQ(fn1 ? fn1["tag"] : null, "F1")
	CHECK_EQ(fn2 ? fn2["tag"] : null, "F2")
	nt_w3_input_cleanup(C)

// W3-4. Threads 2653169, 2561334, 2546174, 2540661, 2655083: icon alpha mask, shifted RS mask, plane alpha filter, BLEND_INSET_OVERLAY, screen_loc < 1,1 margin
/proc/test_w3i_hit_alpha_plane()
	var/client/C = nt_client

	// Part A (2653169): alpha filter using icon directly -> opaque left half hits owner, transparent right half hits turf
	var/obj/nt_w3i_alpha_icon/AI = nt_track(new /obj/nt_w3i_alpha_icon(nt_vp_turf(2, 4)))
	AI.filters = filter(type = "alpha", icon = 'fixtures/half_opaque.png')
	// Part C (2546174): render_source alpha filter on PLANE_MASTER (plane 7) over tile (3,3) -> exposed left half hits dot, masked right half hits underlying mob
	var/obj/nt_w3i_rs_half/RH = nt_track(new /obj/nt_w3i_rs_half(nt_vp_turf(3, 3)))
	RH.render_target = "*w3i_pm_half"
	var/obj/nt_w3i_pm/PM = nt_track(new /obj/nt_w3i_pm())
	PM.filters = filter(type = "alpha", render_source = "*w3i_pm_half")
	var/obj/nt_w3i_plane_dot/PD = nt_track(new /obj/nt_w3i_plane_dot(nt_vp_turf(3, 3)))
	// Part D (2540661): KEEP_TOGETHER panel with BLEND_INSET_OVERLAY child -> visible left half hits child IC specifically, transparent right half hits floor
	var/obj/nt_w3i_inset_panel/IP = nt_track(new /obj/nt_w3i_inset_panel(nt_vp_turf(4, 2)))
	var/obj/nt_w3i_inset_child/IC = nt_track(new /obj/nt_w3i_inset_child())
	IP.vis_contents += IC

	C.screen += PM
	nt_in_must_sync_geom(C, 1)

	var/icon/I = nt_in_capture_map(C, "w3i_alpha_all")
	CHECK_EQ(nt_in_norm_rgb(I.GetPixel(nt_vp_x(2, 8), nt_vp_y(4, 16))), "#e05020")
	CHECK_EQ(nt_in_norm_rgb(I.GetPixel(nt_vp_x(2, 24), nt_vp_y(4, 16))), "#202020")
	CHECK_EQ(nt_in_norm_rgb(I.GetPixel(nt_vp_x(3, 8), nt_vp_y(3, 16))), "#30d070")
	CHECK_EQ(nt_in_norm_rgb(I.GetPixel(nt_vp_x(3, 24), nt_vp_y(3, 16))), "#d0d0d0")
	CHECK_EQ(nt_in_norm_rgb(I.GetPixel(nt_vp_x(4, 8), nt_vp_y(2, 16))), "#40c0ff")
	CHECK_EQ(nt_in_norm_rgb(I.GetPixel(nt_vp_x(4, 24), nt_vp_y(2, 16))), "#202020")

	// Click visible & transparent halves of Parts A, C, D
	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(2, 8), nt_vp_y(4, 16), 1)
	nt_in_click_dm(C, nt_vp_x(2, 24), nt_vp_y(4, 16), 1)
	nt_in_click_dm(C, nt_vp_x(3, 8), nt_vp_y(3, 16), 1)
	nt_in_click_dm(C, nt_vp_x(3, 24), nt_vp_y(3, 16), 1)
	nt_in_click_dm(C, nt_vp_x(4, 8), nt_vp_y(2, 16), 1)
	nt_in_click_dm(C, nt_vp_x(4, 24), nt_vp_y(2, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 6, 40), 1)
	nt_in_must_barrier(C)

	var/list/e1 = nt_in_find("click", 1)
	var/list/e2 = nt_in_find("click", 2)
	var/list/e5 = nt_in_find("click", 3)
	var/list/e6 = nt_in_find("click", 4)
	var/list/e7 = nt_in_find("click", 5)
	var/list/e8 = nt_in_find("click", 6)
	CHECK_EQ(e1 ? e1["src"] : null, AI)
	CHECK_EQ(isturf(e2 ? e2["src"] : null), 1)
	CHECK_EQ(e5 ? e5["src"] : null, PD)
	CHECK_EQ(e6 ? e6["src"] : null, C.mob)
	CHECK_EQ(e7 ? e7["src"] : null, IC)
	CHECK_EQ(isturf(e8 ? e8["src"] : null), 1)

	// Part B (2561334): shifted render_source alpha filter (y=16) WITH an off-map HUD ("SOUTH-1,WEST") active in C.screen during clicks
	// Adding SOUTH-1 expands the logical view to 5x6 in the 160x160 viewport, shifting map tiles up by 16px (+16 DM y)
	var/obj/nt_w3i_rs_mask/RM = nt_track(new /obj/nt_w3i_rs_mask(nt_vp_turf(4, 4)))
	RM.render_target = "*w3i_mask_rs"
	var/obj/nt_w3i_alpha_icon/RS = nt_track(new /obj/nt_w3i_alpha_icon(nt_vp_turf(4, 4)))
	RS.filters = filter(type = "alpha", render_source = "*w3i_mask_rs", y = 16)
	var/obj/nt_w3i_item/H_off = nt_track(new /obj/nt_w3i_item())
	H_off.screen_loc = "SOUTH-1,WEST"
	C.screen += H_off
	nt_in_must_sync_geom(C, 1)

	var/icon/IS = nt_in_capture_map(C, "w3i_alpha_shift")
	CHECK_EQ(nt_in_norm_rgb(IS.GetPixel(nt_vp_x(4, 16), nt_vp_y(4, 24) + 16)), "#e05020")
	CHECK_EQ(nt_in_norm_rgb(IS.GetPixel(nt_vp_x(4, 16), nt_vp_y(4, 8) + 16)), "#202020")
	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(4, 16), nt_vp_y(4, 24) + 16, 1)
	nt_in_click_dm(C, nt_vp_x(4, 16), nt_vp_y(4, 8) + 16, 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 2, 30), 1)
	nt_in_must_barrier(C)
	var/list/e3 = nt_in_find("click", 1)
	var/list/e4 = nt_in_find("click", 2)
	CHECK_EQ(e3 ? e3["src"] : null, RS)
	CHECK_EQ(isturf(e4 ? e4["src"] : null), 1)

	// Part E (2655083): HUD object at screen_loc "0,1" with plane master keeps map tiles clipped out of the left margin
	C.screen = list()
	winset(C, "default.map1", "icon-size=0")
	var/obj/nt_w3i_pm/PM2 = nt_track(new /obj/nt_w3i_pm())
	var/obj/nt_w3i_item/H_left = nt_track(new /obj/nt_w3i_item())
	H_left.screen_loc = "0,1"
	H_left.plane = 7
	C.screen += list(PM2, H_left)
	nt_in_must_sync_geom(C, 1)
	// Map view expands to 6x5 (cols 0..5) fit into 160x160; top-left margin cell (0,5) has no HUD object and must stay black (#000000) without rendering turfs
	var/icon/IM = nt_in_capture_map(C, "w3i_margin")
	CHECK_EQ(nt_in_norm_rgb(IM.GetPixel(12, 125)), "#000000")
	nt_in_arm(C)
	nt_in_click_dm(C, 12, 125, 1)
	nt_in_must_barrier(C)
	CHECK_EQ(nt_in_count("click"), 0)
	winset(C, "default.map1", "icon-size=32")
	nt_w3_input_cleanup(C)

// W3-5. Threads 2540670, 2469308, 2042462, 2378537, 2702426, 115079: right-click menus with plane master, Scale/Turn transforms, eligibility, and post-menu map click
/proc/test_w3i_menu_plane_transform()
	var/client/C = nt_client
	C.show_popup_menus = 1

	var/obj/nt_w3i_pm/PM = nt_track(new /obj/nt_w3i_pm())
	var/obj/nt_w3i_menu_obj/M_plane = nt_track(new /obj/nt_w3i_menu_obj(nt_vp_turf(2, 4)))
	M_plane.plane = 7
	var/obj/nt_w3i_menu_obj/M_scale = nt_track(new /obj/nt_w3i_menu_obj(nt_vp_turf(4, 4)))
	M_scale.transform = matrix().Scale(2)
	var/obj/nt_w3i_menu_obj/M_turn = nt_track(new /obj/nt_w3i_menu_obj(nt_vp_turf(2, 2)))
	M_turn.icon = 'fixtures/half_opaque.png'
	var/obj/nt_w3i_inelig/M_inelig = nt_track(new /obj/nt_w3i_inelig(nt_vp_turf(2, 3)))
	var/turf/T_plain = nt_vp_turf(4, 2)
	C.screen += PM
	nt_in_must_sync_geom(C, 1)

	// 1. (2540670 & 2378537) Right-click M_plane under PLANE_MASTER -> eligible first verb is AA W3I Menu (not AB W3I Inelig)
	nt_in_arm(C)
	var/list/pa1 = nt_in_open_popup_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 3)
	nt_in_select_popup_item(C, pa1["popup_wid"], 1, 1)
	nt_in_focus(C)
	nt_in_must_barrier(C)
	CHECK_EQ(nt_in_count("move"), 0)
	CHECK_EQ(nt_in_count("w3i_menu"), 1)
	CHECK_EQ(nt_in_count("w3i_inelig"), 0)
	var/list/em1 = nt_in_find("w3i_menu", 1)
	CHECK_EQ(em1 ? em1["src"] : null, M_plane)

	// 2. (2469308) Right-click scaled M_scale -> select AA W3I Menu
	nt_in_arm(C)
	var/list/pa2 = nt_in_open_popup_dm(C, nt_vp_x(4, 16), nt_vp_y(4, 16), 3)
	nt_in_select_popup_item(C, pa2["popup_wid"], 1, 1)
	nt_in_focus(C)
	nt_in_must_barrier(C)
	CHECK_EQ(nt_in_count("move"), 0)
	CHECK_EQ(nt_in_count("w3i_menu"), 1)
	var/list/em2 = nt_in_find("w3i_menu", 1)
	CHECK_EQ(em2 ? em2["src"] : null, M_scale)

	// 3. (2042462 & 115079) Animate M_turn with Turn(90), confirm rotated pixels, right-click open menu, and select AA W3I Menu via pointer click
	CHECK_EQ(nt_w3i_wait_pixel(C, nt_vp_x(2, 8), nt_vp_y(2, 16), "#dc2828", "w3i_anim_pre"), 1)
	animate(M_turn, transform = matrix().Turn(90), time = 2, easing = EASE_IN | EASE_OUT)
	CHECK_EQ(nt_w3i_wait_pixel(C, nt_vp_x(2, 16), nt_vp_y(2, 24), "#dc2828", "w3i_anim_post"), 1)
	CHECK_EQ(nt_w3i_wait_pixel(C, nt_vp_x(2, 16), nt_vp_y(2, 8), "#202020", "w3i_anim_vac"), 1)
	nt_in_arm(C)
	var/list/pa3 = nt_in_open_popup_dm(C, nt_vp_x(2, 16), nt_vp_y(2, 24), 3)
	nt_in_select_popup_item(C, pa3["popup_wid"], 1, 1)
	CHECK_EQ(nt_in_wait_event(C, "w3i_menu", 1, 30), 1)
	nt_in_focus(C)
	nt_in_must_barrier(C)
	CHECK_EQ(nt_in_count("move"), 0)
	CHECK_EQ(nt_in_count("w3i_menu"), 1)
	var/list/em3 = nt_in_find("w3i_menu", 1)
	CHECK_EQ(em3 ? em3["src"] : null, M_turn)

	// 4. (2378537) Verified open menu on ineligible M_inelig omits AA W3I Menu so the first alphabetical entry is AB W3I Inelig
	nt_in_arm(C)
	var/list/pa4 = nt_in_open_popup_dm(C, nt_vp_x(2, 16), nt_vp_y(3, 16), 3)
	nt_in_select_popup_item(C, pa4["popup_wid"], 1, 1)
	nt_in_focus(C)
	nt_in_must_barrier(C)
	CHECK_EQ(nt_in_count("w3i_menu"), 0)
	CHECK_EQ(nt_in_count("w3i_inelig"), 1)
	var/list/em4 = nt_in_find("w3i_inelig", 1)
	CHECK_EQ(em4 ? em4["src"] : null, M_inelig)

	// 5. (2702426) While a verified popup menu is open on M_plane (no Escape), pressing and releasing on T_plain delivers MouseDown and Click immediately
	nt_in_arm(C)
	nt_in_open_popup_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 3)
	nt_in_mousedown_dm(C, nt_vp_x(4, 16), nt_vp_y(2, 16), 1, "", 1)
	CHECK_EQ(nt_in_wait_event(C, "mousedown", 1, 30), 1)
	nt_in_mouseup_dm(C, nt_vp_x(4, 16), nt_vp_y(2, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 1, 30), 1)
	nt_in_focus(C)
	nt_in_must_barrier(C)
	CHECK_EQ(nt_in_count("w3i_menu"), 0)
	var/list/emd = nt_in_find("mousedown", 1)
	var/list/ec = nt_in_find("click", 1)
	CHECK_EQ(emd ? emd["src"] : null, T_plain)
	CHECK_EQ(ec ? ec["src"] : null, T_plain)
	nt_w3_input_cleanup(C)

// W3-6. Threads 2470185, 1855534, 2459956, 2540790, 2064775: asymmetric screen-loc, unprefixed chord screen-loc, KEEP_TOGETHER + vis_contents + VIS_INHERIT_ID coords, DblClick with plane master
/proc/test_w3i_hit_coords_vis_groups()
	var/client/C = nt_client

	// Part A (2470185 & 1855534): asymmetric screen-loc TileX:PixelX,TileY:PixelY and chorded buttons stay unprefixed
	nt_in_must_sync_geom(C, 1)
	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(2, 9), nt_vp_y(4, 23), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 1, 30), 1)
	nt_in_must_barrier(C)
	var/list/ca = nt_in_find("click", 1)
	var/list/pa = ca ? params2list(ca["params"]) : list()
	CHECK_EQ(pa["screen-loc"], "2:9,4:23")
	CHECK_EQ(pa["icon-x"], "9")
	CHECK_EQ(pa["icon-y"], "23")

	nt_in_arm(C)
	nt_in_mousedown_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "mousedown", 1, 30), 1)
	nt_in_mousedown_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 3)
	CHECK_EQ(nt_in_wait_event(C, "mousedown", 2, 30), 1)
	nt_in_mouseup_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 3)
	nt_in_mouseup_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "mouseup", 2, 30), 1)
	nt_in_must_barrier(C)
	var/list/md2 = nt_in_find("mousedown", 2)
	var/list/p_md2 = md2 ? params2list(md2["params"]) : list()
	CHECK_EQ(p_md2["screen-loc"], "2:16,4:16")

	// Part B (2459956 & 2540790): scaled vis_contents child inside KEEP_TOGETHER parent AND grandchild with VIS_INHERIT_ID
	var/obj/nt_w3i_kt_parent/KP = nt_track(new /obj/nt_w3i_kt_parent(nt_vp_turf(2, 4)))
	var/obj/nt_w3i_scaled_vis/SV = nt_track(new /obj/nt_w3i_scaled_vis())
	SV.transform = matrix().Scale(2, 2)
	KP.vis_contents += SV

	var/obj/nt_w3i_kt_parent/GP = nt_track(new /obj/nt_w3i_kt_parent(nt_vp_turf(4, 4)))
	var/obj/nt_w3i_kt_mid/GM = nt_track(new /obj/nt_w3i_kt_mid())
	var/obj/nt_w3i_kt_grand/GG = nt_track(new /obj/nt_w3i_kt_grand())
	GG.pixel_x = 8
	GG.pixel_y = 6
	GM.vis_contents += GG
	GP.vis_contents += GM

	// Part C (2064775): DblClick on object PD2 on mastered plane 7 reports tile-local icon-x/icon-y (not plane-master coordinates)
	var/obj/nt_w3i_pm/PM0 = nt_track(new /obj/nt_w3i_pm())
	var/obj/nt_w3i_plane_dot/PD2 = nt_track(new /obj/nt_w3i_plane_dot(nt_vp_turf(5, 2)))
	C.screen += PM0
	nt_in_must_sync_geom(C, 1)

	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(2, 24), nt_vp_y(4, 22), 1)
	nt_in_click_dm(C, nt_vp_x(4, 20), nt_vp_y(4, 22), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 2, 30), 1)
	nt_in_must_barrier(C)
	var/list/cs = nt_in_find("click", 1)
	var/list/cg = nt_in_find("click", 2)
	CHECK_EQ(cs ? cs["src"] : null, SV)
	if(cs)
		var/list/ps = params2list(cs["params"])
		CHECK_EQ(ps["icon-x"], "20")
		CHECK_EQ(ps["icon-y"], "19")
		CHECK_EQ(ps["vis-x"], "40")
		CHECK_EQ(ps["vis-y"], "38")
	CHECK_EQ(cg ? cg["src"] : null, GM)
	if(cg)
		var/list/pg = params2list(cg["params"])
		CHECK_EQ(pg["icon-x"], "20")
		CHECK_EQ(pg["icon-y"], "22")

	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(5, 13), nt_vp_y(2, 19), 1, "", 2)
	CHECK_EQ(nt_in_wait_event(C, "dblclick", 1, 30), 1)
	nt_in_must_barrier(C)
	var/list/dc = nt_in_find("dblclick", 1)
	CHECK_EQ(dc ? dc["src"] : null, PD2)
	if(dc)
		var/list/pdc = params2list(dc["params"])
		CHECK_EQ(pdc["icon-x"], "13")
		CHECK_EQ(pdc["icon-y"], "19")
	nt_w3_input_cleanup(C)

// W3-7. Threads 2352648, 2165098, 2101582, 2096549, 1305482: turned overlay MouseEntered params, Turn(90) hit+menu, SEE_PIXELS/SEE_TURFS clicks, iconless turf click
/proc/test_w3i_hit_xform_sight()
	var/client/C = nt_client

	// Part A (2352648 & 2165098): overlay-only atom with Turn(90) -> MouseEntered has icon-x/icon-y/screen-loc, Click hits rotated interior and misses vacated region
	var/obj/nt_w3i_ov_turn/OT = nt_track(new /obj/nt_w3i_ov_turn(nt_vp_turf(2, 4)))
	var/mutable_appearance/OV = new /mutable_appearance()
	OV.icon = 'fixtures/half_opaque.png'
	OT.overlays += OV
	OT.transform = matrix().Turn(90)
	nt_in_must_sync_geom(C, 1)

	// Half-opaque left strip (#dc2828) rotated 90 deg CW becomes the top half (y ~ 24), bottom half (y ~ 8) is vacated
	var/icon/IT = nt_in_capture_map(C, "w3i_turn_ov")
	CHECK_EQ(nt_in_norm_rgb(IT.GetPixel(nt_vp_x(2, 16), nt_vp_y(4, 24))), "#dc2828")
	CHECK_EQ(nt_in_norm_rgb(IT.GetPixel(nt_vp_x(2, 16), nt_vp_y(4, 8))), "#202020")

	nt_in_arm(C)
	nt_in_move_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 8))
	nt_in_must_barrier(C)
	nt_in_arm(C)
	nt_in_move_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 24))
	CHECK_EQ(nt_in_wait_event(C, "mouseenter", 1, 30), 1)
	nt_in_must_barrier(C)
	var/list/me = nt_in_last("mouseenter")
	CHECK_EQ(me ? me["src"] : null, OT)
	var/list/pme = me ? params2list(me["params"]) : list()
	CHECK_EQ(!!text2num(pme["icon-x"]), 1)
	CHECK_EQ(!!text2num(pme["icon-y"]), 1)
	CHECK_EQ(length(pme["screen-loc"]) > 0, 1)

	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 24), 1)
	nt_in_click_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 8), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 2, 30), 1)
	nt_in_must_barrier(C)
	var/list/c_in = nt_in_find("click", 1)
	var/list/c_out = nt_in_find("click", 2)
	CHECK_EQ(c_in ? c_in["src"] : null, OT)
	CHECK_EQ(isturf(c_out ? c_out["src"] : null), 1)

	// Part B (2101582 & 2096549): tile (5,3) behind opaque wall (4,3) is hidden and unclickable under sight=0,
	// stays dark under SEE_PIXELS alone while visible atoms remain clickable (2101582),
	// and becomes visible (#202020) and clickable under SEE_PIXELS | SEE_TURFS (2096549)
	var/obj/nt_w3i_sight_mark/SM = nt_track(new /obj/nt_w3i_sight_mark(nt_vp_turf(4, 4)))
	var/obj/nt_w3i_wall/W_obsc = nt_track(new /obj/nt_w3i_wall(nt_vp_turf(4, 3)))
	var/turf/T_obsc = nt_vp_turf(5, 3)
	C.mob.sight = 0
	nt_in_must_sync_geom(C, 1)
	CHECK_EQ(nt_w3i_wait_pixel(C, nt_vp_x(5, 16), nt_vp_y(3, 16), "#000000", "w3i_obsc_0"), 1)
	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(5, 16), nt_vp_y(3, 16), 1)
	nt_in_must_barrier(C)
	CHECK_EQ(nt_in_count("click"), 0)

	C.mob.sight = SEE_PIXELS
	nt_in_must_sync_geom(C, 1)
	CHECK_EQ(nt_w3i_wait_pixel(C, nt_vp_x(5, 16), nt_vp_y(3, 16), "#000000", "w3i_obsc_dark"), 1)
	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(4, 16), nt_vp_y(4, 16), 1)
	nt_in_click_dm(C, nt_vp_x(3, 16), nt_vp_y(3, 16), 1)
	nt_in_click_dm(C, nt_vp_x(4, 16), nt_vp_y(2, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 3, 30), 1)
	nt_in_must_barrier(C)
	var/list/s1 = nt_in_find("click", 1)
	var/list/s2 = nt_in_find("click", 2)
	var/list/s3 = nt_in_find("click", 3)
	CHECK_EQ(s1 ? s1["src"] : null, SM)
	CHECK_EQ(s2 ? s2["src"] : null, C.mob)
	CHECK_EQ(s3 ? s3["src"] : null, nt_vp_turf(4, 2))

	// Enabling SEE_TURFS alongside SEE_PIXELS turns off the SEE_PIXELS darkness on T_obsc and makes it clickable
	C.mob.sight = SEE_PIXELS | SEE_TURFS
	nt_in_must_sync_geom(C, 1)
	CHECK_EQ(nt_w3i_wait_pixel(C, nt_vp_x(5, 16), nt_vp_y(3, 16), "#202020", "w3i_obsc_seen"), 1)
	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(5, 16), nt_vp_y(3, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 1, 30), 1)
	nt_in_must_barrier(C)
	var/list/st = nt_in_find("click", 1)
	CHECK_EQ(st ? st["src"] : null, T_obsc)
	C.mob.sight = 0
	del(W_obsc)

	// Part C (1305482): iconless turf (icon=null, mouse_opacity=2) receives Click cleanly
	var/turf/T_spot = nt_vp_turf(2, 2)
	var/turf/nt_w3i_iconless/TI = new /turf/nt_w3i_iconless(T_spot)
	nt_in_must_sync_geom(C, 1)
	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(2, 16), nt_vp_y(2, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 1, 30), 1)
	nt_in_must_barrier(C)
	var/list/ci = nt_in_find("click", 1)
	CHECK_EQ(ci ? ci["src"] : null, TI)
	// Restore backing floor turf
	new /turf/nt_floor(TI)
	nt_w3_input_cleanup(C)

// W3-8. Threads 2220034, 2086681, 867507: maptext hover bounds, MouseEntered image indicator updates immediately, click without motion emits no extra MouseEntered
/proc/test_w3i_hover_maptext_ind()
	var/client/C = nt_client

	// Part A (2220034): HUD maptext object (96x32 at 1,5) triggers MouseEntered over glyph AND blank right margin, MouseExited outside
	var/obj/nt_w3i_maptext/MT = nt_track(new /obj/nt_w3i_maptext())
	MT.screen_loc = "1,5"
	MT.maptext = "<span style='font-size:12px;color:#ffff00'>HI</span>"
	C.screen += MT
	nt_in_must_sync_geom(C, 1)

	nt_in_arm(C)
	nt_in_move_dm(C, nt_vp_x(5, 16), nt_vp_y(1, 16))
	nt_in_must_barrier(C)
	nt_in_arm(C)
	nt_in_move_dm(C, nt_vp_x(1, 10), nt_vp_y(5, 16))
	CHECK_EQ(nt_in_wait_event(C, "mouseenter", 1, 30), 1)
	var/list/me_mt = nt_in_last("mouseenter")
	CHECK_EQ(me_mt ? me_mt["src"] : null, MT)
	// Move into blank right portion of the 96px maptext box (tile 3,5 x=16 -> offset 80px < 96px) -> must NOT exit MT
	nt_in_move_dm(C, nt_vp_x(3, 16), nt_vp_y(5, 16))
	nt_in_must_barrier(C)
	CHECK_EQ(nt_in_count("w3i_mtexit"), 0)
	// Move past 96px right edge into tile 4,5 -> MouseExited fires on MT
	nt_in_move_dm(C, nt_vp_x(4, 16), nt_vp_y(5, 16))
	CHECK_EQ(nt_in_wait_event(C, "w3i_mtexit", 1, 30), 1)
	nt_in_must_barrier(C)
	CHECK_EQ(nt_in_count("w3i_mtexit"), 1)
	C.screen = list()

	// Part B (2086681): MouseEntered moves a bright indicator image onto the hovered tile without lag
	var/obj/nt_w3i_hover_tile_hook/H1 = nt_track(new /obj/nt_w3i_hover_tile_hook(nt_vp_turf(2, 4)))
	var/obj/nt_w3i_hover_tile_hook/H2 = nt_track(new /obj/nt_w3i_hover_tile_hook(nt_vp_turf(4, 4)))
	nt_w3i_hover_img = image(nt_in_icon_solid("#ff20ff"), H1)
	nt_w3i_hover_img.layer = 10
	C.images += nt_w3i_hover_img
	nt_w3i_hover_attach = 1
	nt_in_must_sync_geom(C, 1)

	nt_in_arm(C)
	nt_in_move_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16))
	CHECK_EQ(nt_w3i_wait_pixel(C, nt_vp_x(2, 16), nt_vp_y(4, 16), "#ff20ff", "w3i_hov1"), 1)
	nt_in_move_dm(C, nt_vp_x(4, 16), nt_vp_y(4, 16))
	CHECK_EQ(nt_w3i_wait_pixel(C, nt_vp_x(4, 16), nt_vp_y(4, 16), "#ff20ff", "w3i_hov2"), 1)
	CHECK_EQ(nt_w3i_wait_pixel(C, nt_vp_x(2, 16), nt_vp_y(4, 16), "#282828", "w3i_hov1_clr"), 1)
	nt_w3i_hover_attach = 0

	// Part C (867507): hover once then click without moving -> no extra MouseEntered callback
	var/enters_before = nt_in_count("mouseenter")
	nt_in_click_dm(C, nt_vp_x(4, 16), nt_vp_y(4, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 1, 30), 1)
	nt_in_must_barrier(C)
	var/list/ch = nt_in_find("click", 1)
	CHECK_EQ(ch ? ch["src"] : null, H2)
	CHECK_EQ(nt_in_count("mouseenter"), enters_before)
	nt_w3_input_cleanup(C)

// W3-9. Threads 2222738, 2219954, 1830527, 1626119, 101306: arrow without +REP keeps map focus, typing focuses default input, non-repeat plain & /obj macros fire once, right-click chord suppressed when popups enabled
/proc/test_w3i_macro_nonrepeat_arrow()
	var/client/C = nt_client

	// Part A (1830527 & 1626119): measure live repeat window from SHIFT+K+REP first, then verify non-repeat plain K and /obj verb macro G fire once over that same repeat window
	var/obj/nt_w3i_inv_item/Inv = new /obj/nt_w3i_inv_item(C.mob)
	winclone(C, "macro_alt", "macro_w3i_nr")
	winset(C, "macro_w3i_nr.kd", list("parent" = "macro_w3i_nr", "name" = "K", "command" = "nt-w3i-nr K"))
	winset(C, "macro_w3i_nr.skd", list("parent" = "macro_w3i_nr", "name" = "SHIFT+K+REP", "command" = "nt-w3i-nr SHIFT_K_REP"))
	winset(C, "macro_w3i_nr.inv", list("parent" = "macro_w3i_nr", "name" = "G", "command" = "nt-w3i-inv-ping"))
	winset(C, "default", "macro=macro_w3i_nr")
	winset(C, "default.input1", "is-default=false;text=")
	winset(C, "default.map1", "focus=true")
	nt_in_must_sync_geom(C, 1)

	// Repeat-opportunity control: hold SHIFT+K+REP until >= 3 hits are observed and measure elapsed hold window
	nt_in_arm(C)
	var/rep_t0 = world.time
	nt_in_keydown(C, "Shift_L")
	nt_in_keydown(C, "k")
	CHECK_EQ(nt_in_wait_event(C, "w3i_nr", 3, 80), 1)
	var/rep_span = max(8, (world.time - rep_t0) + 4)
	nt_in_keyup(C, "k")
	nt_in_keyup(C, "Shift_L")
	nt_in_must_barrier(C)
	var/list/sk_evs = nt_in_all("w3i_nr")
	CHECK_EQ(sk_evs.len >= 3, 1)
	var/sk_tags_ok = (sk_evs.len >= 3)
	for(var/list/sev in sk_evs)
		if(sev["tag"] != "SHIFT_K_REP")
			sk_tags_ok = 0
	CHECK_EQ(sk_tags_ok, 1)

	// 1830527: hold plain K (non-repeat, alongside SHIFT+K+REP) for the measured repeat window -> fires ONCE with tag "K"
	nt_in_arm(C)
	nt_in_keydown(C, "k")
	CHECK_EQ(nt_in_wait_event(C, "w3i_nr", 1, 30), 1)
	var/k_until = world.time + rep_span
	while(world.time < k_until && nt_client_is_active(C) && nt_in_count("w3i_nr") <= 1)
		sleep(world.tick_lag)
	nt_in_keyup(C, "k")
	nt_in_must_barrier(C)
	CHECK_EQ(nt_in_count("w3i_nr"), 1)
	var/list/ek = nt_in_find("w3i_nr", 1)
	CHECK_EQ(ek ? ek["tag"] : null, "K")

	// 1626119: hold G bound to /obj verb in mob.contents without +REP for the measured repeat window -> fires ONCE
	nt_in_arm(C)
	nt_in_keydown(C, "g")
	CHECK_EQ(nt_in_wait_event(C, "w3i_inv_ping", 1, 30), 1)
	var/g_until = world.time + rep_span
	while(world.time < g_until && nt_client_is_active(C) && nt_in_count("w3i_inv_ping") <= 1)
		sleep(world.tick_lag)
	nt_in_keyup(C, "g")
	nt_in_must_barrier(C)
	CHECK_EQ(nt_in_count("w3i_inv_ping"), 1)
	var/list/einv = nt_in_find("w3i_inv_ping", 1)
	CHECK_EQ(einv ? einv["src"] : null, Inv)

	// Part A2 (2219954 & 2222738): arrow-only macro set (no letter macros) so holding Up for the measured repeat window
	// keeps map1 focus (verified while Up is held with zero map clicks), while typing unbound letter 'q' auto-focuses default.input1
	winclone(C, "macro_alt", "macro_w3i_arrow")
	winset(C, "macro_w3i_arrow.up_d", list("parent" = "macro_w3i_arrow", "name" = "North", "command" = "nt-w3i-nr NORTH"))
	winset(C, "macro_w3i_arrow.up_u", list("parent" = "macro_w3i_arrow", "name" = "North+UP", "command" = "nt-w3i-nr NORTH_UP"))
	winset(C, "default", "macro=macro_w3i_arrow")
	winset(C, "default.input1", "is-default=true;text=")
	winset(C, "default.map1", "focus=true")
	nt_in_must_sync_geom(C, 1)

	nt_in_arm(C)
	nt_in_keydown(C, "Up")
	CHECK_EQ(nt_in_wait_event(C, "w3i_nr", 1, 30), 1)
	var/up_until = world.time + rep_span
	while(world.time < up_until && nt_client_is_active(C))
		sleep(world.tick_lag)
	var/map_focus_held = winget(C, "default.map1", "focus")
	var/inp_focus_held = winget(C, "default.input1", "focus")
	nt_in_keyup(C, "Up")
	CHECK_EQ(nt_in_wait_event(C, "w3i_nr", 2, 30), 1)
	nt_in_must_barrier(C)
	CHECK_EQ(map_focus_held, "true")
	CHECK_EQ(inp_focus_held, "false")
	CHECK_EQ(nt_in_count("w3i_nr"), 2)
	var/list/en1 = nt_in_find("w3i_nr", 1)
	var/list/en2 = nt_in_find("w3i_nr", 2)
	CHECK_EQ(en1 ? en1["tag"] : null, "NORTH")
	CHECK_EQ(en2 ? en2["tag"] : null, "NORTH_UP")

	// 2222738: typing unbound letter 'q' from map1 focus still auto-focuses default.input1 and submits "q"
	nt_in_arm(C)
	nt_in_key(C, "q")
	var/qw = 0
	while(qw < 20 && nt_client_is_active(C))
		if(winget(C, "default.input1", "text") == "q")
			break
		sleep(world.tick_lag)
		qw++
	nt_in_key(C, "Return", 1)
	CHECK_EQ(nt_in_wait_event(C, "input_submit", 1, 30), 1)
	var/list/esub = nt_in_find("input_submit", 1)
	CHECK_EQ(esub ? esub["text"] : null, "q")
	winset(C, "default.input1", "is-default=false;text=")
	winset(C, "default.map1", "focus=true")

	// Part B (101306): with show_popup_menus=1 (right-click forwarding disabled), holding left then right-clicking does NOT send a right Click()
	C.show_popup_menus = 1
	nt_in_must_sync_geom(C, 1)
	nt_in_arm(C)
	nt_in_mousedown_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "mousedown", 1, 30), 1)
	nt_in_click_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 3, "", 1, 1)
	nt_in_mouseup_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 1)
	nt_in_key(C, "Escape", 1)
	nt_in_focus(C)
	nt_in_must_barrier(C)
	var/right_clicks = 0
	for(var/list/ev in nt_in_events)
		if(ev["kind"] == "click")
			var/list/ep = params2list(ev["params"])
			if(ep["right"] == "1")
				right_clicks++
	CHECK_EQ(right_clicks, 0)
	nt_w3_input_cleanup(C)

// W3-10. Thread 75701: Alt+F4 does not close a focused secondary window with can-close=false, while closing a can-close=true control window
/proc/test_w3i_window_alt_f4()
	var/client/C = nt_client

	winclone(C, "default", "w3i_win_noclose")
	winset(C, "w3i_win_noclose", list("title" = "W3I_NoClose", "titlebar" = "true", "can-close" = "false", "pos" = "300,40", "size" = "120x80", "is-visible" = "true"))
	CHECK_EQ(!!nt_w3i_wait_prompt(C, "W3I_NoClose", 1, 40), 1)
	CHECK_EQ(winget(C, "w3i_win_noclose", "is-visible"), "true")

	// Focus w3i_win_noclose explicitly by title and send Alt+F4 -> must stay visible
	var/orig_title = nt_in_win_title
	nt_in_win_title = "W3I_NoClose"
	nt_in_must_rpc(list("action" = "focus"))
	nt_in_key(C, "Alt_L+F4", 0)
	nt_in_win_title = orig_title
	nt_in_focus(C)
	winset(C, "default.map1", "focus=true")
	nt_in_arm(C)
	nt_in_must_barrier(C)
	CHECK_EQ(winget(C, "w3i_win_noclose", "is-visible"), "true")

	// Control: focused closable secondary window closes on Alt+F4
	winclone(C, "default", "w3i_win_close")
	winset(C, "w3i_win_close", list("title" = "W3I_Close", "titlebar" = "true", "can-close" = "true", "pos" = "300,140", "size" = "120x80", "is-visible" = "true"))
	CHECK_EQ(!!nt_w3i_wait_prompt(C, "W3I_Close", 1, 40), 1)
	nt_in_win_title = "W3I_Close"
	nt_in_must_rpc(list("action" = "focus"))
	nt_in_key(C, "Alt_L+F4", 0)
	nt_in_win_title = orig_title
	var/cw = 0
	while(cw < 40 && nt_client_is_active(C))
		if(winget(C, "w3i_win_close", "is-visible") == "false")
			break
		sleep(world.tick_lag)
		cw++
	CHECK_EQ(winget(C, "w3i_win_close", "is-visible"), "false")
	nt_in_focus(C)
	winset(C, "default.map1", "focus=true")
	nt_w3_input_cleanup(C)
