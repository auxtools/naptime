// Input Wave 2 additive regression module for client/input.dme.
// Reuses client/input_helper.dm and client/input_bridge.py (observed synchronization, zero blind sleeps).
// Integration (post-PR 4):
//   1. #include "input_wave2.dm" after #include "input_helper.dm" in client/input.dme
//   2. Call nt_input_wave2_register() from /proc/nt_client_register()
//   3. Call nt_w2_cleanup_ui(C) from /proc/nt_client_reset_skin(client/C)
//   4. Add the 3 verified Wave 2 literal branches directly inside /proc/known_failures(id)
//      (see input-wave2/README.md for exact DME-level blocks).

/area/nt_w2_area
	name = "W2 Blank Area"
	icon = 'fixtures/blank32.png'
	mouse_opacity = 2

/area/nt_w2_area_opaque
	name = "W2 Opaque Area"
	mouse_opacity = 2

/area/nt_w2_area_opaque/New()
	..()
	icon = nt_in_icon_solid("#204020")

/mob/nt_tester/proc/nt_w2_area_act(area/A as area in world)
	set name = "AA Area Act"
	if(usr && usr.client)
		nt_in_record(usr.client, list("kind" = "w2_area", "src" = A))

/obj/nt_w2_half_verb
	name = "half_target"
	icon = 'fixtures/half_opaque.png'
	mouse_opacity = 1

/obj/nt_w2_half_verb/verb/nt_w2_half_act()
	set name = "AA Half Action"
	set src in view(usr)
	if(usr && usr.client)
		nt_in_record(usr.client, list("kind" = "w2_half", "src" = src))

/obj/nt_w2_half_filt
	name = "half_filt"
	icon = 'fixtures/half_opaque.png'
	mouse_opacity = 1

/obj/nt_w2_half_filt/verb/nt_w2_half_filt_act()
	set name = "AA Filt Action"
	set src in view(usr)
	if(usr && usr.client)
		nt_in_record(usr.client, list("kind" = "w2_half_filt", "src" = src))

/obj/nt_w2_named
	name = "Joe"
	mouse_opacity = 2

/obj/nt_w2_named/New()
	..()
	icon = nt_in_icon_solid("#40a0e0")

/obj/nt_w2_kt_parent
	name = "kt_parent"
	icon = 'fixtures/half_opaque.png'
	appearance_flags = KEEP_TOGETHER
	plane = 2
	layer = 5
	mouse_opacity = 1

/obj/nt_w2_kt_child
	name = "kt_child"
	plane = 2
	layer = 4
	mouse_opacity = 0

/obj/nt_w2_kt_child/New()
	..()
	icon = nt_in_icon_solid("#e040c0")

/obj/nt_w2_kt_small
	name = "kt_small"
	appearance_flags = KEEP_TOGETHER
	mouse_opacity = 2

/obj/nt_w2_kt_small/New()
	..()
	var/icon/I = icon('fixtures/blank32.png')
	I.Crop(1, 1, 16, 16)
	I.DrawBox("#e0a020", 1, 1, 16, 16)
	icon = I

/obj/nt_w2_big_xform
	name = "big_xform"
	mouse_opacity = 2

/obj/nt_w2_big_xform/New()
	..()
	var/icon/I = icon('fixtures/blank32.png')
	I.Scale(96, 96)
	I.DrawBox("#40c0e0", 1, 1, 96, 96)
	icon = I

/obj/nt_w2_hud_mark
	name = "hud_mark"
	mouse_opacity = 1

/obj/nt_w2_hud_mark/New()
	..()
	icon = nt_in_icon_solid("#20d080")

/obj/nt_w2_plane_master
	name = "w2_pm"
	plane = 6
	appearance_flags = PLANE_MASTER
	screen_loc = "LEFT,BOTTOM"
	mouse_opacity = 1

/obj/nt_w2_maptext_obj
	name = "w2_maptext"
	mouse_opacity = 2
	maptext_width = 160
	maptext_height = 64

/obj/nt_w2_maptext_obj/New()
	..()
	icon = 'fixtures/blank32.png'

// Additive client hooks (input.dme does not define MouseExited or Topic)
/client/MouseExited(object, location, control, params)
	nt_in_record(src, list("kind" = "mouseexit", "src" = object, "loc" = location, "ctrl" = control, "params" = params))
	return ..()

/client/Topic(href, list/href_list, hsrc)
	nt_in_record(src, list("kind" = "topic", "href" = href, "list" = href_list))
	return ..()

// Wave 2 verbs (mob verbs added dynamically per case and removed on reset so PR 4 base menus stay untouched)
/obj/nt_w2_override_target
	name = "w2_hidden_target"
	mouse_opacity = 2

/obj/nt_w2_override_target/New()
	..()
	icon = nt_in_icon_solid("#e08020")

/mob/nt_tester/proc/nt_w2_view_usr(obj/nt_w2_override_target/T in view(usr))
	set name = "AA View Usr"
	if(usr && usr.client)
		nt_in_record(usr.client, list("kind" = "w2_view_usr", "src" = T))

/mob/nt_tester/proc/nt_w2_view_src(obj/nt_w2_override_target/T in view(src))
	set name = "AB View Src"
	if(usr && usr.client)
		nt_in_record(usr.client, list("kind" = "w2_view_src", "src" = T))

/mob/nt_tester/proc/nt_w2_world_fmt(obj/nt_w2_named/T in world)
	set name = "AB World Fmt"
	if(usr && usr.client)
		nt_in_record(usr.client, list("kind" = "w2_world_fmt", "src" = T))

/mob/nt_tester/proc/nt_w2_pick_arg(obj/nt_w2_named/T in view(usr))
	set name = "AA Pick Arg"
	if(usr && usr.client)
		nt_in_record(usr.client, list("kind" = "w2_named", "src" = T))

/client/verb/nt_w2_mark(tag as text)
	set name = "nt-w2-mark"
	set hidden = 1
	nt_in_record(src, list("kind" = "w2_mark", "tag" = tag))

/client/verb/nt_w2_any_down(k as text)
	set name = "nt-w2-any-down"
	set hidden = 1
	if(k == "F4")
		return
	nt_in_record(src, list("kind" = "w2_any_down", "key" = k))

/client/verb/nt_w2_any_up(k as text)
	set name = "nt-w2-any-up"
	set hidden = 1
	if(k == "F4")
		return
	nt_in_record(src, list("kind" = "w2_any_up", "key" = k))

/client/verb/nt_w2_req(val as text)
	set name = "nt-w2-req"
	set hidden = 1
	nt_in_record(src, list("kind" = "w2_req", "val" = val))

/client/verb/nt_w2_embed(val as text)
	set name = "nt-w2-embed"
	set hidden = 1
	nt_in_record(src, list("kind" = "w2_embed", "val" = val))

/client/verb/nt_w2_prefix(tag as text, msg as text)
	set name = "nt-w2-prefix"
	set hidden = 1
	nt_in_record(src, list("kind" = "w2_prefix", "tag" = tag, "msg" = msg))

/client/verb/nt_w2_act(msg as text)
	set name = "w2act"
	nt_in_record(src, list("kind" = "w2_act", "msg" = msg))

/client/verb/nt_w2_act_extra(msg as text)
	set name = "w2act extra"
	nt_in_record(src, list("kind" = "w2_act_extra", "msg" = msg))

/client/verb/nt_w2_rep_down(k as text)
	set name = "nt-w2-rep-down"
	set hidden = 1
	nt_in_record(src, list("kind" = "w2_rep_down", "key" = k))

/client/verb/nt_w2_rep_rep(k as text)
	set name = "nt-w2-rep-rep"
	set hidden = 1
	nt_in_record(src, list("kind" = "w2_rep_rep", "key" = k))

/client/verb/nt_w2_rep_up(k as text)
	set name = "nt-w2-rep-up"
	set hidden = 1
	nt_in_record(src, list("kind" = "w2_rep_up", "key" = k))

var/nt_w2_prompt_done = 0
var/nt_w2_prompt_val = null

/proc/nt_w2_cleanup_ui(client/C)
	if(!nt_client_is_active(C))
		return
	if(C.mob)
		C.mob.verbs -= list(
			/mob/nt_tester/proc/nt_w2_view_usr,
			/mob/nt_tester/proc/nt_w2_view_src,
			/mob/nt_tester/proc/nt_w2_world_fmt,
			/mob/nt_tester/proc/nt_w2_pick_arg,
			/mob/nt_tester/proc/nt_w2_area_act
		)
	winset(C, "default", "macro=macro_main")
	if(winget(C, "w2_nl_btn", "type"))
		winset(C, "w2_nl_btn", "parent=")
	if(winget(C, "w2_cover_win", "type"))
		winset(C, "w2_cover_win", "is-visible=false;parent=")
	if(winget(C, "w2_clone", "type"))
		winset(C, "w2_clone", "is-visible=false;parent=")
	winset(C, "default.input1", list("is-default" = "false", "command" = "nt-input-submit ", "text" = "", "is-visible" = "true"))
	for(var/mname in list("macro_w2_any", "macro_w2_missing", "macro_w2_empty", "macro_w2_rep", "macro_w2_mouse"))
		if(winget(C, mname, "type"))
			winset(C, mname, "parent=")
	if(winget(C, "macro_main.w2_f8", "type"))
		winset(C, "macro_main.w2_f8", "parent=")
	if(winget(C, "macro_main.w2_f9", "type"))
		winset(C, "macro_main.w2_f9", "parent=")
	var/area/default_area = locate(/area)
	for(var/area/nt_w2_area/A in world)
		for(var/turf/T in A.contents)
			if(default_area)
				default_area.contents += T
		del(A)
	for(var/area/nt_w2_area_opaque/AO in world)
		for(var/turf/T2 in AO.contents)
			if(default_area)
				default_area.contents += T2
		del(AO)
	C.eye = C.mob

/proc/nt_w2_wait_prompt(client/C, pattern, want_open = 1, timeout_ticks = 40)
	var/t = 0
	while(t < timeout_ticks && nt_client_is_active(C))
		var/list/lw = nt_in_rpc(list("action" = "list_windows", "pattern" = pattern), 20)
		if(lw["status"] == "ok")
			var/cnt = text2num(lw["count"])
			if(want_open && cnt >= 1)
				return 1
			if(!want_open && cnt == 0)
				return 1
		sleep(world.tick_lag)
		t++
	return 0

/proc/nt_w2_wait_pixel(client/C, dm_x, dm_y, want_rgb, tag, timeout_ticks = 20)
	var/t = 0
	while(t < timeout_ticks && nt_client_is_active(C))
		var/icon/I = nt_in_capture_map(C, tag)
		if(nt_in_norm_rgb(I.GetPixel(dm_x, dm_y)) == want_rgb)
			return 1
		sleep(world.tick_lag)
		t++
	return 0

/proc/nt_input_wave2_register()
	test("client/input/menu/transparent_bounds", /proc/test_w2_menu_transparent_bounds, 2974032)
	test("client/input/macro/newline_commands", /proc/test_w2_macro_newline_commands, 2937895)
	test("client/input/menu/right_click_view_override", /proc/test_w2_menu_view_override, 2983791)
	test("client/input/menu/name_resolution", /proc/test_w2_menu_name_resolution, list(1978151, 1301769, 2973765))
	test("client/input/hover/interposed_control", /proc/test_w2_hover_interposed_control, list(2921714, 2537595))
	test("client/input/macro/any_key_names", /proc/test_w2_macro_any_key_names, list(2909981, 2909577, 2119339, 2671770))
	test("client/input/macro/any_missing_and_focus", /proc/test_w2_macro_any_missing_focus, list(2316589, 2116356, 2116082, 2909588, 2198824, 2236145))
	test("client/input/macro/embedded_query", /proc/test_w2_macro_embedded_query, list(2767022, 2857980))
	test("client/input/command/prefix_and_unknown", /proc/test_w2_command_prefix_unknown, list(69199, 2145878))
	test("client/input/macro/repeat_overlap_and_modifiers", /proc/test_w2_macro_repeat_overlap_mods, list(118947, 119140, 118901, 118521, 96779, 69038))
	test("client/input/macro/focus_release_and_prompts", /proc/test_w2_macro_focus_release_prompts, list(106644, 96766, 92477, 1832362, 2548220, 2392983))
	test("client/input/drag/same_object_and_double", /proc/test_w2_drag_same_and_double, list(2906703, 461994, 639327, 93136, 2392797))
	test("client/input/mouse/chord_and_mid_drag", /proc/test_w2_mouse_chord_mid_drag, list(87116, 71259, 676435, 2598202))
	test("client/input/hit/group_and_transform_coords", /proc/test_w2_hit_group_transform, list(2546486, 2542740, 2761902, 2390734, 2238087))
	test("client/input/hud/visual_coordinates", /proc/test_w2_hud_visual_coords, list(2884230, 2762405))
	test("client/input/maptext/links_and_bounds", /proc/test_w2_maptext_links_bounds, list(2527365, 2527307, 2430517))

// W2-1. Thread 2974032 (516.1666 -> 516.1667): right-click menu bounds keep original transparent padding, exclude filter halo
/proc/test_w2_menu_transparent_bounds()
	var/client/C = nt_client
	// Plain half-opaque object with NO filter (on 516.1666, trimmed transparent half drops off right-click menu)
	var/obj/nt_w2_half_verb/H = nt_track(new /obj/nt_w2_half_verb(nt_vp_turf(2, 4)))
	// Separate object with outline filter halo extending into neighbor tile (3,4)
	var/obj/nt_w2_half_filt/HF = nt_track(new /obj/nt_w2_half_filt(nt_vp_turf(4, 4)))
	HF.filters = filter(type = "outline", size = 6, color = "#00ff00")
	C.show_popup_menus = 1
	nt_in_must_sync_geom(C, 1)

	// Verify rendered opaque half on H and visible green outline halo extending onto tile (3,4)
	var/icon/I = nt_in_capture_map(C, "w2_trans_bounds")
	CHECK_EQ(nt_in_norm_rgb(I.GetPixel(nt_vp_x(2, 6), nt_vp_y(4, 16))), "#dc2828")
	CHECK_EQ(nt_in_norm_rgb(I.GetPixel(nt_vp_x(2, 26), nt_vp_y(4, 16))), "#202020")
	CHECK_EQ(nt_in_norm_rgb(I.GetPixel(nt_vp_x(3, 30), nt_vp_y(4, 16))), "#00ff00")

	// Control 1: right-click opaque left half of H (2,4) offers half_target -> AA Half Action
	nt_in_arm(C)
	var/list/pa1 = nt_in_open_popup_dm(C, nt_vp_x(2, 6), nt_vp_y(4, 16), 3)
	nt_in_select_popup_item(C, pa1["popup_wid"], 1, 1)
	nt_in_focus(C)
	nt_w23_barrier(C)
	CHECK_EQ(nt_in_count("move"), 0)
	var/w2_half_opaque_hits = nt_in_count("w2_half")
	CHECK_EQ(w2_half_opaque_hits, 1)
	var/list/e1 = nt_in_find("w2_half", 1)
	if(e1)
		CHECK_EQ(e1["src"], H)

	// Control 2: prove HF is actionable inside its own original bounds (4,4)
	nt_in_arm(C)
	var/list/pa2 = nt_in_open_popup_dm(C, nt_vp_x(4, 6), nt_vp_y(4, 16), 3)
	nt_in_select_popup_item(C, pa2["popup_wid"], 1, 1)
	nt_in_focus(C)
	nt_w23_barrier(C)
	CHECK_EQ(nt_in_count("move"), 0)
	var/w2_half_filt_inside_hits = nt_in_count("w2_half_filt")
	CHECK_EQ(w2_half_filt_inside_hits, 1)
	var/list/ef = nt_in_find("w2_half_filt", 1)
	if(ef)
		CHECK_EQ(ef["src"], HF)

	// Subject 1 (2974032): right-click transparent right half of H (2,4) inside original 32x32 bounds
	// Accept absence ONLY after verified click and valid before/after observations; propagate all other errors as hard failures
	nt_in_arm(C)
	if(nt_in_try_open_popup_dm(C, nt_vp_x(2, 26), nt_vp_y(4, 16), 3, "0.5"))
		nt_in_select_popup_item(C, "", 1, 1)
	nt_in_focus(C)
	nt_w23_barrier(C)
	CHECK_EQ(nt_in_count("move"), 0)
	var/w2_half_transparent_hits = nt_in_count("w2_half")
	CHECK_EQ(w2_half_transparent_hits, 1)
	var/list/e2 = nt_in_find("w2_half", 1)
	if(e2)
		CHECK_EQ(e2["src"], H)

	// Subject 2 (2974032): right-click visible green filter halo outside original 32x32 bounds (3,4 local_x=30)
	// Must NOT offer HF; propagate any rejected click or invalid observation as a hard failure
	nt_in_arm(C)
	if(nt_in_try_open_popup_dm(C, nt_vp_x(3, 30), nt_vp_y(4, 16), 3, "0.4"))
		nt_in_select_popup_item(C, "", 1, 1)
	nt_in_focus(C)
	nt_w23_barrier(C)
	CHECK_EQ(nt_in_count("move"), 0)
	var/w2_half_halo_hits = nt_in_count("w2_half_filt")
	CHECK_EQ(w2_half_halo_hits, 0)

// W2-2. Thread 2937895 (515.1641 -> 515.1642): newline-separated commands in mouse macro, skin button, and keyboard macro
/proc/test_w2_macro_newline_commands()
	var/client/C = nt_client
	winset(C, "macro_main.w2_f9", list("type" = "macro", "parent" = "macro_main", "name" = "F9", "command" = "nt-w2-mark K1\nnt-w2-mark K2"))
	winset(C, "w2_nl_btn", list("type" = "button", "parent" = "default", "pos" = "168,144", "size" = "64x24", "text" = "NL", "command" = "nt-w2-mark B1\nnt-w2-mark B2"))
	nt_in_must_sync_geom(C, 1)

	// Passing keyboard macro control
	nt_in_arm(C)
	nt_in_key(C, "F9")
	nt_w23_barrier(C)
	var/list/km = nt_in_all("w2_mark")
	var/km_len = km.len
	CHECK_EQ(km_len, 2)
	var/list/km_tags = list()
	for(var/list/ke in km)
		km_tags += ke["tag"]
	if(km.len >= 1)
		CHECK_EQ(("K1" in km_tags), 1)
	if(km.len >= 2)
		CHECK_EQ(("K2" in km_tags), 1)

	// Skin-initiated button command with \n (2937895)
	nt_in_arm(C)
	nt_in_click_client(C, 200, 156, 1)
	nt_w23_barrier(C)
	var/list/bm = nt_in_all("w2_mark")
	var/bm_len = bm.len
	CHECK_EQ(bm_len, 2)
	var/list/bm_tags = list()
	for(var/list/be in bm)
		bm_tags += be["tag"]
	if(bm.len >= 1)
		CHECK_EQ(("B1" in bm_tags), 1)
	if(bm.len >= 2)
		CHECK_EQ(("B2" in bm_tags), 1)

	// Mouse macro with \n (2937895): require M1 first even on single-marker affected builds
	winclone(C, "macro_alt", "macro_w2_mouse")
	winset(C, "macro_w2_mouse.md", list("parent" = "macro_w2_mouse", "name" = "MouseDown", "command" = "nt-w2-mark M1\nnt-w2-mark M2"))
	winset(C, "default", "macro=macro_w2_mouse")
	winset(C, "map1", "focus=true")
	nt_in_must_sync_geom(C, 1)
	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 1)
	nt_w23_barrier(C)
	var/list/mm = nt_in_all("w2_mark")
	var/mm_first = (mm.len >= 1) ? mm[1]["tag"] : null
	var/mm_len = mm.len
	CHECK_EQ(mm_first, "M1")
	CHECK_EQ(mm_len, 2)
	if(mm.len >= 2)
		CHECK_EQ(mm[2]["tag"], "M2")
	nt_w2_cleanup_ui(C)

// W2-3. Thread 2983791 (117-blocker, 516.1685 -> 516.1686): view(usr) vs view(src) verb on image.override target
/proc/test_w2_menu_view_override()
	var/client/C = nt_client
	C.mob.verbs += list(/mob/nt_tester/proc/nt_w2_view_usr, /mob/nt_tester/proc/nt_w2_view_src)
	var/obj/nt_w2_override_target/T = nt_track(new /obj/nt_w2_override_target(nt_vp_turf(2, 4)))
	var/image/img = image(icon = nt_in_icon_solid("#20e0c0"), loc = T)
	img.override = TRUE
	img.name = "w2_revealed_target"
	C.images += img
	C.show_popup_menus = 1
	nt_in_must_sync_geom(C, 1)

	var/tx = nt_vp_x(2, 16)
	var/ty = nt_vp_y(4, 16)

	// Confirm image.override visually replaced T with #20e0c0
	var/icon/I = nt_in_capture_map(C, "w2_view_override")
	CHECK_EQ(nt_in_norm_rgb(I.GetPixel(tx, ty)), "#20e0c0")

	// Alphabetical submenu order on T starts with: AA View Usr (1), AB View Src (2)
	// Control: AA View Usr (in view(usr)) on overridden T -> item 1, must NOT invoke AB View Src
	nt_in_arm(C)
	var/list/pa1 = nt_in_open_popup_dm(C, tx, ty, 3)
	nt_in_select_popup_item(C, pa1["popup_wid"], 1, 2)
	nt_in_focus(C)
	nt_w23_barrier(C)
	CHECK_EQ(nt_in_count("move"), 0)
	var/w2_view_usr_hits = nt_in_count("w2_view_usr")
	CHECK_EQ(w2_view_usr_hits, 1)
	CHECK_EQ(nt_in_count("w2_view_src"), 0)
	var/list/eu = nt_in_find("w2_view_usr", 1)
	if(eu)
		CHECK_EQ(eu["src"], T)

	// Subject (2983791): AB View Src (in view(src)) on overridden T -> item 2, must NOT invoke AA View Usr
	nt_in_arm(C)
	var/list/pa2 = nt_in_open_popup_dm(C, tx, ty, 3)
	nt_in_select_popup_item(C, pa2["popup_wid"], 2, 2)
	nt_in_focus(C)
	nt_w23_barrier(C)
	CHECK_EQ(nt_in_count("move"), 0)
	var/w2_view_src_hits = nt_in_count("w2_view_src")
	CHECK_EQ(w2_view_src_hits, 1)
	CHECK_EQ(nt_in_count("w2_view_usr"), 0)
	var/list/es = nt_in_find("w2_view_src", 1)
	if(es)
		CHECK_EQ(es["src"], T)
	nt_w2_cleanup_ui(C)

// W2-4. Threads 1978151 (formatted name in world), 1301769 (blank vs opaque area menu), 2973765 (apostrophe argument-taking verb)
/proc/test_w2_menu_name_resolution()
	var/client/C = nt_client
	C.mob.verbs += list(/mob/nt_tester/proc/nt_w2_world_fmt, /mob/nt_tester/proc/nt_w2_pick_arg, /mob/nt_tester/proc/nt_w2_area_act)

	// 1978151: atom with formatting tags in name invoked via "in world" verb
	var/obj/nt_w2_named/F = nt_track(new /obj/nt_w2_named(nt_vp_turf(2, 4)))
	F.name = "<b>Fmt</b> Target"
	// 1301769: blank-icon area on (4,4) alongside opaque-icon area peer on (4,2)
	var/area/nt_w2_area/A = new /area/nt_w2_area()
	A.contents += nt_vp_turf(4, 4)
	var/area/nt_w2_area_opaque/AO = new /area/nt_w2_area_opaque()
	AO.contents += nt_vp_turf(4, 2)
	// 2973765: "Joe" on adjacent tile (1,2) earlier in view(usr) alongside "Joe's Box" alone on tile (2,2)
	// Keeping Joe off (2,2) avoids same-layer co-located popup ordering ambiguity while keeping Joe earlier in view(usr).
	var/obj/nt_w2_named/Joe = nt_track(new /obj/nt_w2_named(nt_vp_turf(1, 2)))
	Joe.name = "Joe"
	var/obj/nt_w2_named/Box = nt_track(new /obj/nt_w2_named(nt_vp_turf(2, 2)))
	Box.name = "Joe's Box"

	// Observed camera round-trip via z=2 center (4,4,2) so dynamic area assignments are rendered before menu interaction
	CHECK_EQ(nt_w2_wait_pixel(C, nt_vp_x(2, 16), nt_vp_y(4, 16), "#40a0e0", "w2_area_pre"), 1)
	C.eye = locate(4, 4, 2)
	CHECK_EQ(nt_w2_wait_pixel(C, nt_vp_x(2, 16), nt_vp_y(4, 16), "#202020", "w2_area_away"), 1)
	C.eye = C.mob
	CHECK_EQ(nt_w2_wait_pixel(C, nt_vp_x(2, 16), nt_vp_y(4, 16), "#40a0e0", "w2_area_back"), 1)
	C.show_popup_menus = 1
	nt_in_must_sync_geom(C, 1)

	// 1978151: submenu on F starts with AA Pick Arg (1), AB World Fmt (2)
	nt_in_arm(C)
	var/list/pa1 = nt_in_open_popup_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 3)
	nt_in_select_popup_item(C, pa1["popup_wid"], 2, 2)
	nt_in_focus(C)
	nt_w23_barrier(C)
	CHECK_EQ(nt_in_count("move"), 0)
	var/w2_fmt_hits = nt_in_count("w2_world_fmt")
	CHECK_EQ(w2_fmt_hits, 1)
	var/list/ef = nt_in_find("w2_world_fmt", 1)
	if(ef)
		CHECK_EQ(ef["src"], F)

	// 2973765: argument-taking verb AA Pick Arg (obj/nt_w2_named/T in view(usr)) on "Joe's Box" alongside "Joe"
	nt_in_arm(C)
	var/list/pa2 = nt_in_open_popup_dm(C, nt_vp_x(2, 16), nt_vp_y(2, 16), 3)
	nt_in_select_popup_item(C, pa2["popup_wid"], 1, 2)
	nt_in_focus(C)
	nt_w23_barrier(C)
	CHECK_EQ(nt_in_count("move"), 0)
	var/w2_named_hits = nt_in_count("w2_named")
	CHECK_EQ(w2_named_hits, 1)
	var/list/eb = nt_in_find("w2_named", 1)
	if(eb)
		CHECK_EQ(eb["src"], Box)

	// 1301769 opaque area peer on (4,2): must open popup and select AO
	nt_in_arm(C)
	var/list/pa3 = nt_in_open_popup_dm(C, nt_vp_x(4, 16), nt_vp_y(2, 16), 3)
	nt_in_select_popup_item(C, pa3["popup_wid"], 1, 1)
	nt_in_focus(C)
	nt_w23_barrier(C)
	CHECK_EQ(nt_in_count("move"), 0)
	var/w2_area_opaque_hits = nt_in_count("w2_area")
	CHECK_EQ(w2_area_opaque_hits, 1)
	var/list/eao = nt_in_find("w2_area", 1)
	if(eao)
		CHECK_EQ(eao["src"], AO)

	// 1301769 blank-icon area on (4,4): verify popup opens before pointer selection (zero stray mob moves)
	nt_in_arm(C)
	var/list/pa4 = nt_in_open_popup_dm(C, nt_vp_x(4, 16), nt_vp_y(4, 16), 3)
	nt_in_select_popup_item(C, pa4["popup_wid"], 1, 1)
	nt_in_focus(C)
	nt_w23_barrier(C)
	CHECK_EQ(nt_in_count("move"), 0)
	var/w2_area_hits = nt_in_count("w2_area")
	CHECK_EQ(w2_area_hits, 1)
	var/list/ea = nt_in_find("w2_area", 1)
	if(ea)
		CHECK_EQ(ea["src"], A)

	nt_w2_cleanup_ui(C)

// W2-5. Threads 2921714 & 2537595: MouseExited when a floating window interposes over map + hover stability
/proc/test_w2_hover_interposed_control()
	var/client/C = nt_client
	var/obj/nt_target_a/A = nt_track(new /obj/nt_target_a(nt_vp_turf(2, 4)))
	nt_in_must_sync_geom(C, 1)

	nt_in_arm(C)
	nt_in_move_dm(C, nt_vp_x(4, 16), nt_vp_y(4, 16))
	nt_in_move_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16))
	CHECK_EQ(nt_in_wait_event(C, "mouseenter", 1), 1)
	var/list/me1 = nt_in_last("mouseenter")
	CHECK_EQ(!!me1, 1)
	if(me1)
		CHECK_EQ(me1["src"], A)
	CHECK_EQ(nt_client_is_active(C), 1)

	// Interpose a floating child window directly over default's map1 without moving pointer -> MouseExited(A) must fire
	var/def_pos = winget(C, "default", "pos")
	var/exits_before = nt_in_count("mouseexit")
	winclone(C, "default", "w2_cover_win")
	winset(C, "w2_cover_win", list("title" = "W2 Cover", "pos" = def_pos, "size" = "160x160", "is-visible" = "true"))
	CHECK_EQ(winget(C, "w2_cover_win", "is-visible"), "true")
	CHECK_EQ(nt_in_wait_event(C, "mouseexit", exits_before + 1), 1)
	var/list/mx = nt_in_last("mouseexit")
	CHECK_EQ(!!mx, 1)
	if(mx)
		CHECK_EQ(mx["src"], A)

	// Hide covering window and verify hover returns cleanly to A
	var/enters_before = nt_in_count("mouseenter")
	winset(C, "w2_cover_win", "is-visible=false")
	CHECK_EQ(winget(C, "w2_cover_win", "is-visible"), "false")
	nt_in_focus(C)
	nt_in_move_dm(C, nt_vp_x(2, 17), nt_vp_y(4, 16))
	CHECK_EQ(nt_in_wait_event(C, "mouseenter", enters_before + 1), 1)
	var/list/me2 = nt_in_last("mouseenter")
	CHECK_EQ(!!me2, 1)
	if(me2)
		CHECK_EQ(me2["src"], A)
	nt_w2_cleanup_ui(C)

// W2-6. Threads 2909981, 2909577, 2119339, 2671770: Any macro key names (uppercase A, grave, punctuation)
/proc/test_w2_macro_any_key_names()
	var/client/C = nt_client
	winclone(C, "macro_alt", "macro_w2_any")
	winset(C, "macro_w2_any.any_d", list("parent" = "macro_w2_any", "name" = "Any", "command" = "nt-w2-any-down \"\[\[*]]\""))
	winset(C, "macro_w2_any.any_u", list("parent" = "macro_w2_any", "name" = "Any+UP", "command" = "nt-w2-any-up \"\[\[*]]\""))
	winset(C, "default", "macro=macro_w2_any")
	nt_in_must_sync_geom(C, 1)

	// 2909577: 'a' key reports uppercase "A" on both press and release
	nt_in_arm(C)
	nt_in_key(C, "a")
	CHECK_EQ(nt_in_wait_event(C, "w2_any_up", 1, 15), 1)
	nt_w23_barrier(C)
	var/list/ad = nt_in_find("w2_any_down", 1)
	var/list/au = nt_in_find("w2_any_up", 1)
	CHECK_EQ(ad ? ad["key"] : null, "A")
	CHECK_EQ(au ? au["key"] : null, "A")

	// 2909981: unshifted grave reports "`" (not "~")
	nt_in_arm(C)
	nt_in_key(C, "grave")
	CHECK_EQ(nt_in_wait_event(C, "w2_any_up", 1, 15), 1)
	nt_w23_barrier(C)
	var/list/gd = nt_in_find("w2_any_down", 1)
	var/list/gu = nt_in_find("w2_any_up", 1)
	CHECK_EQ(gd ? gd["key"] : null, "`")
	CHECK_EQ(gu ? gu["key"] : null, "`")

	// 2119339 & 2671770: punctuation keys minus and bracketleft deliver matching plain key names
	nt_in_arm(C)
	nt_in_key(C, "minus")
	nt_in_wait_event(C, "w2_any_up", 1, 15)
	nt_in_key(C, "bracketleft")
	CHECK_EQ(nt_in_wait_event(C, "w2_any_up", 2, 15), 1)
	nt_w23_barrier(C)
	var/list/d1 = nt_in_find("w2_any_down", 1)
	var/list/u1 = nt_in_find("w2_any_up", 1)
	var/list/d2 = nt_in_find("w2_any_down", 2)
	var/list/u2 = nt_in_find("w2_any_up", 2)
	CHECK_EQ(d1 ? d1["key"] : null, "-")
	CHECK_EQ(u1 ? u1["key"] : null, "-")
	CHECK_EQ(d2 ? d2["key"] : null, "\[")
	CHECK_EQ(u2 ? u2["key"] : null, "\[")
	nt_w2_cleanup_ui(C)

// W2-7. Threads 2316589, 2116356, 2116082, 2909588, 2198824, 2236145: Any missing args & default input focus handoff
/proc/test_w2_macro_any_missing_focus()
	var/client/C = nt_client

	// Part A (2316589): Any / Any+UP bound to verb with missing required arg -> silent ignore, no prompt, no crash
	winclone(C, "macro_alt", "macro_w2_missing")
	winset(C, "macro_w2_missing.any_d", list("parent" = "macro_w2_missing", "name" = "Any", "command" = "nt-w2-req"))
	winset(C, "macro_w2_missing.any_u", list("parent" = "macro_w2_missing", "name" = "Any+UP", "command" = "nt-w2-req"))
	winset(C, "default", "macro=macro_w2_missing")
	nt_in_must_sync_geom(C, 1)

	nt_in_arm(C)
	nt_in_key(C, "z")
	nt_w23_barrier(C)
	CHECK_EQ(nt_client_is_active(C), 1)
	CHECK_EQ(nt_in_count("w2_req"), 0)

	// Part B (2116356, 2116082, 2909588): default input with Any active
	winclone(C, "macro_alt", "macro_w2_any")
	winset(C, "macro_w2_any.any_d", list("parent" = "macro_w2_any", "name" = "Any", "command" = "nt-w2-any-down \"\[\[*]]\""))
	winset(C, "macro_w2_any.any_u", list("parent" = "macro_w2_any", "name" = "Any+UP", "command" = "nt-w2-any-up \"\[\[*]]\""))
	winset(C, "default", "macro=macro_w2_any")
	winset(C, "default.input1", "is-default=true;text=")
	winset(C, "default.map1", "focus=true")
	nt_in_must_sync_geom(C, 1)

	// 2116356: pressing 'z' while map1 is focused routes ONLY to Any, input1 does not steal focus
	nt_in_arm(C)
	nt_in_key(C, "z")
	CHECK_EQ(nt_in_wait_event(C, "w2_any_up", 1, 15), 1)
	nt_w23_barrier(C)
	CHECK_EQ(nt_in_count("w2_any_down"), 1)
	CHECK_EQ(winget(C, "default.input1", "text"), "")

	// 2116082 & 2909588: clicking input1 explicitly types into input1 with ZERO Any callbacks
	var/icx = nt_in_inp_x + 40
	var/icy = nt_in_inp_y + round(nt_in_inp_h / 2)
	nt_in_arm(C)
	nt_in_click_client(C, icx, icy, 1)
	CHECK_EQ(winget(C, "default.input1", "focus"), "true")
	nt_in_type(C, "ok99", 0, 1)
	CHECK_EQ(winget(C, "default.input1", "text"), "ok99")
	nt_in_type(C, "ok99", 1, 1)
	CHECK_EQ(nt_in_wait_event(C, "input_submit", 1), 1)
	nt_in_click_dm(C, nt_vp_x(5, 16), nt_vp_y(5, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 1), 1)
	var/list/sub = nt_in_find("input_submit", 1)
	CHECK_EQ(sub ? sub["text"] : null, "ok99")
	CHECK_EQ(nt_in_count("w2_any_down"), 0)
	CHECK_EQ(nt_in_count("w2_any_up"), 0)

	// Part C (2198824 & 2236145): macro set without Any and with an unused empty-command Q entry -> pressing 'q' from map focus auto-focuses default input1
	winclone(C, "macro_alt", "macro_w2_empty")
	winset(C, "macro_w2_empty.q_unused", list("parent" = "macro_w2_empty", "name" = "Q", "command" = ""))
	winset(C, "default", "macro=macro_w2_empty")
	winset(C, "default.input1", "is-default=true;text=")
	winset(C, "default.map1", "focus=true")
	nt_in_must_sync_geom(C, 1)

	nt_in_arm(C)
	nt_in_key(C, "q")
	nt_in_key(C, "Return", 1)
	CHECK_EQ(nt_in_wait_event(C, "input_submit", 1), 1)
	var/list/qsub = nt_in_find("input_submit", 1)
	CHECK_EQ(qsub ? qsub["text"] : null, "q")
	nt_w2_cleanup_ui(C)

// W2-8. Threads 2767022 (embedded winget in macro, 1 & 2 windows) & 2857980 (embedded winget in input command prefix)
/proc/test_w2_macro_embedded_query()
	var/client/C = nt_client
	winset(C, "macro_main.w2_f8", list("type" = "macro", "parent" = "macro_main", "name" = "F8", "command" = "nt-w2-embed \"\[\[default.drop_label.text]]\""))
	nt_in_must_sync_geom(C, 1)

	// 2767022 single window
	nt_in_arm(C)
	nt_in_key(C, "F8")
	CHECK_EQ(nt_in_wait_event(C, "w2_embed", 1, 15), 1)
	nt_w23_barrier(C)
	var/list/e1 = nt_in_find("w2_embed", 1)
	CHECK_EQ(e1 ? e1["val"] : null, "drop")

	// 2767022 cloned second window open
	winclone(C, "default", "w2_clone")
	winset(C, "w2_clone", list("title" = "W2 Clone Window", "pos" = "300,0", "is-visible" = "true"))
	CHECK_EQ(winget(C, "w2_clone", "is-visible"), "true")
	winset(C, "map1", "focus=true")
	nt_in_focus(C)

	nt_in_arm(C)
	nt_in_key(C, "F8")
	CHECK_EQ(nt_in_wait_event(C, "w2_embed", 1, 15), 1)
	nt_w23_barrier(C)
	var/list/e2 = nt_in_find("w2_embed", 1)
	CHECK_EQ(e2 ? e2["val"] : null, "drop")
	winset(C, "w2_clone", "is-visible=false")

	// 2857980: input control command prefix with embedded winget
	winset(C, "default.input1", list("command" = "nt-w2-prefix \[\[default.drop_label.text]] \"", "text" = ""))
	CHECK_EQ(winget(C, "default.input1", "text"), "")
	var/icx = nt_in_inp_x + 40
	var/icy = nt_in_inp_y + round(nt_in_inp_h / 2)
	nt_in_arm(C)
	nt_in_click_client(C, icx, icy, 1)
	CHECK_EQ(winget(C, "default.input1", "focus"), "true")
	nt_in_type(C, "hello2857", 1, 1)
	CHECK_EQ(nt_in_wait_event(C, "w2_prefix", 1), 1)
	var/list/ep = nt_in_find("w2_prefix", 1)
	CHECK_EQ(ep ? ep["tag"] : null, "drop")
	CHECK_EQ(ep ? ep["msg"] : null, "hello2857")
	nt_w2_cleanup_ui(C)

// W2-9. Threads 69199 (!something unknown command), 2145878 (exact verb match)
/proc/test_w2_command_prefix_unknown()
	var/client/C = nt_client
	winset(C, "default.input1", list("command" = "", "text" = ""))
	nt_in_must_sync_geom(C, 1)
	var/icx = nt_in_inp_x + 40
	var/icy = nt_in_inp_y + round(nt_in_inp_h / 2)

	// 69199: submitting "!something" must not crash client
	nt_in_arm(C)
	nt_in_click_client(C, icx, icy, 1)
	CHECK_EQ(winget(C, "default.input1", "focus"), "true")
	nt_in_type(C, "!something", 1, 1)
	nt_in_click_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 1), 1)
	CHECK_EQ(nt_client_is_active(C), 1)

	// 2145878: exact verb name "w2act" runs w2act (not "w2act extra")
	winset(C, "default.input1", "text=")
	CHECK_EQ(winget(C, "default.input1", "text"), "")
	nt_in_arm(C)
	nt_in_click_client(C, icx, icy, 1)
	CHECK_EQ(winget(C, "default.input1", "focus"), "true")
	nt_in_type(C, "w2act plain_val", 0, 1)
	CHECK_EQ(winget(C, "default.input1", "text"), "w2act \"plain_val")
	nt_in_key(C, "Return", 1)
	CHECK_EQ(nt_in_wait_event(C, "w2_act", 1), 1)
	var/list/ea = nt_in_find("w2_act", 1)
	CHECK_EQ(ea ? ea["msg"] : null, "plain_val")
	CHECK_EQ(nt_in_count("w2_act_extra"), 0)
	nt_w2_cleanup_ui(C)

// W2-10. Threads 118947, 119140, 118901, 118521, 96779, 69038: overlapping repeat macros & modifier switch/hold
/proc/test_w2_macro_repeat_overlap_mods()
	var/client/C = nt_client
	winclone(C, "macro_alt", "macro_w2_rep")
	winset(C, "macro_w2_rep.kd", list("parent" = "macro_w2_rep", "name" = "K", "command" = "nt-w2-rep-down K"))
	winset(C, "macro_w2_rep.kr", list("parent" = "macro_w2_rep", "name" = "K+REP", "command" = "nt-w2-rep-rep K"))
	winset(C, "macro_w2_rep.ku", list("parent" = "macro_w2_rep", "name" = "K+UP", "command" = "nt-w2-rep-up K"))
	winset(C, "macro_w2_rep.jd", list("parent" = "macro_w2_rep", "name" = "J", "command" = "nt-w2-rep-down J"))
	winset(C, "macro_w2_rep.jr", list("parent" = "macro_w2_rep", "name" = "J+REP", "command" = "nt-w2-rep-rep J"))
	winset(C, "macro_w2_rep.ju", list("parent" = "macro_w2_rep", "name" = "J+UP", "command" = "nt-w2-rep-up J"))
	winset(C, "macro_w2_rep.skd", list("parent" = "macro_w2_rep", "name" = "SHIFT+K", "command" = "nt-w2-rep-down SHIFT_K"))
	winset(C, "macro_w2_rep.skr", list("parent" = "macro_w2_rep", "name" = "SHIFT+K+REP", "command" = "nt-w2-rep-rep SHIFT_K"))
	winset(C, "macro_w2_rep.sku", list("parent" = "macro_w2_rep", "name" = "SHIFT+K+UP", "command" = "nt-w2-rep-up SHIFT_K"))
	winset(C, "default", "macro=macro_w2_rep")
	nt_in_must_sync_geom(C, 1)

	// Part A (118901, 118521, 96779, 69038): hold K until K+REP, press J, release K -> J+REP takes over, release J -> stops
	nt_in_arm(C)
	nt_in_keydown(C, "k")
	CHECK_EQ(nt_in_wait_event(C, "w2_rep_down", 1, 15), 1)
	CHECK_EQ(nt_in_wait_event(C, "w2_rep_rep", 1, 25), 1)
	nt_in_keydown(C, "j")
	CHECK_EQ(nt_in_wait_event(C, "w2_rep_down", 2, 15), 1)
	nt_in_keyup(C, "k")
	CHECK_EQ(nt_in_wait_event(C, "w2_rep_up", 1, 15), 1)
	var/saw_j_rep = 0
	var/wt = 0
	while(!saw_j_rep && wt < 25 && nt_client_is_active(C))
		var/list/lj = nt_in_last("w2_rep_rep")
		if(lj && lj["key"] == "J")
			saw_j_rep = 1
			break
		sleep(world.tick_lag)
		wt++
	CHECK_EQ(saw_j_rep, 1)
	nt_in_keyup(C, "j")
	CHECK_EQ(nt_in_wait_event(C, "w2_rep_up", 2, 15), 1)
	var/reps_at_up = nt_in_count("w2_rep_rep")
	nt_w23_barrier(C)
	CHECK_EQ(nt_in_count("w2_rep_rep"), reps_at_up)

	// Part B (118947): hold K, add Shift_L -> SHIFT_K repeats, release Shift_L -> K resumes, release K -> stops
	nt_in_arm(C)
	nt_in_keydown(C, "k")
	CHECK_EQ(nt_in_wait_event(C, "w2_rep_rep", 1, 25), 1)
	nt_in_keydown(C, "Shift_L")
	var/saw_shift = 0
	wt = 0
	while(!saw_shift && wt < 25 && nt_client_is_active(C))
		var/list/lr = nt_in_last("w2_rep_rep")
		if(lr && lr["key"] == "SHIFT_K")
			saw_shift = 1
			break
		sleep(world.tick_lag)
		wt++
	CHECK_EQ(saw_shift, 1)
	nt_in_keyup(C, "Shift_L")
	var/saw_plain = 0
	wt = 0
	while(!saw_plain && wt < 25 && nt_client_is_active(C))
		var/list/lr2 = nt_in_last("w2_rep_rep")
		if(lr2 && lr2["key"] == "K")
			saw_plain = 1
			break
		sleep(world.tick_lag)
		wt++
	CHECK_EQ(saw_plain, 1)
	nt_in_keyup(C, "k")
	nt_w23_barrier(C)

	// Part C (119140): hold Shift_L FIRST with NO SHIFT+J binding, press J -> plain J still fires
	nt_in_arm(C)
	nt_in_keydown(C, "Shift_L")
	nt_in_key(C, "j")
	nt_in_keyup(C, "Shift_L")
	CHECK_EQ(nt_in_wait_event(C, "w2_rep_down", 1, 15), 1)
	nt_w23_barrier(C)
	var/list/jd_mod = nt_in_find("w2_rep_down", 1)
	CHECK_EQ(jd_mod ? jd_mod["key"] : null, "J")
	nt_w2_cleanup_ui(C)

// W2-11. Threads 106644, 96766, 92477, 1832362, 2548220, 2392983: focus-change key-up & input() prompt edge cases
/proc/test_w2_macro_focus_release_prompts()
	var/client/C = nt_client

	// Part A (106644, 92477, 96766): hold K until repeat arrives, shift focus to input1 via winset, release K -> macro_up fires once & repeat stops
	nt_in_arm(C)
	nt_in_keydown(C, "k")
	CHECK_EQ(nt_in_wait_event(C, "macro_down", 1, 15), 1)
	CHECK_EQ(nt_in_wait_event(C, "macro_rep", 1, 25), 1)
	winset(C, "default.input1", "focus=true")
	CHECK_EQ(winget(C, "default.input1", "focus"), "true")
	nt_in_keyup(C, "k")
	CHECK_EQ(nt_in_wait_event(C, "macro_up", 1, 15), 1)
	var/reps_after = nt_in_count("macro_rep")
	winset(C, "map1", "focus=true")
	nt_in_must_sync_geom(C, 1)
	nt_w23_barrier(C)
	CHECK_EQ(nt_in_count("macro_up"), 1)
	CHECK_EQ(nt_in_count("macro_rep"), reps_after)

	// Part B (1832362): untyped input() without list/default falls back to text
	nt_w2_prompt_done = 0
	nt_w2_prompt_val = null
	spawn(0)
		nt_w2_prompt_val = input(C, "Enter untyped", "W2Untyped")
		nt_w2_prompt_done = 1
	CHECK_EQ(nt_w2_wait_prompt(C, "W2Untyped", 1), 1)
	nt_in_prompt_type(C, "ok1832", 1, "W2Untyped")
	CHECK_EQ(nt_w2_wait_prompt(C, "W2Untyped", 0), 1)
	var/pt = 0
	while(!nt_w2_prompt_done && pt < 40)
		sleep(world.tick_lag)
		pt++
	CHECK_EQ(nt_w2_prompt_done, 1)
	CHECK_EQ(nt_w2_prompt_val, "ok1832")

	// Part C (2548220): Escape cancels input() as text|null -> null
	nt_w2_prompt_done = 0
	nt_w2_prompt_val = "sentinel"
	spawn(0)
		nt_w2_prompt_val = input(C, "Cancel me", "W2Cancel") as text|null
		nt_w2_prompt_done = 1
	CHECK_EQ(nt_w2_wait_prompt(C, "W2Cancel", 1), 1)
	nt_in_key(C, "Escape", 1)
	CHECK_EQ(nt_w2_wait_prompt(C, "W2Cancel", 0), 1)
	pt = 0
	while(!nt_w2_prompt_done && pt < 40)
		sleep(world.tick_lag)
		pt++
	CHECK_EQ(nt_w2_prompt_done, 1)
	CHECK_EQ(nt_w2_prompt_val, null)

	// Part D (2392983): input() in list default-selects entry with apostrophe
	nt_w2_prompt_done = 0
	nt_w2_prompt_val = null
	spawn(0)
		nt_w2_prompt_val = input(C, "Choose", "W2ListPick", "Beepsky's") in list("Alpha", "Beepsky's", "Gamma")
		nt_w2_prompt_done = 1
	CHECK_EQ(nt_w2_wait_prompt(C, "W2ListPick", 1), 1)
	nt_in_key(C, "Return", 1)
	CHECK_EQ(nt_w2_wait_prompt(C, "W2ListPick", 0), 1)
	pt = 0
	while(!nt_w2_prompt_done && pt < 40)
		sleep(world.tick_lag)
		pt++
	CHECK_EQ(nt_w2_prompt_done, 1)
	CHECK_EQ(nt_w2_prompt_val, "Beepsky's")
	nt_in_focus(C)
	nt_w23_barrier(C)

// W2-12. Threads 2906703, 461994, 639327, 93136, 2392797: same-object drag after cross drag, double-click down/click order & drag+eye
/proc/test_w2_drag_same_and_double()
	var/client/C = nt_client
	var/obj/nt_target_a/A = nt_track(new /obj/nt_target_a(nt_vp_turf(2, 4)))
	var/obj/nt_target_b/B = nt_track(new /obj/nt_target_b(nt_vp_turf(4, 4)))
	nt_in_must_sync_geom(C, 1)

	// Part A (2906703): cross-object drag A->B first, then move inside A and release on A -> Click(A), zero MouseDrop
	nt_in_arm(C)
	nt_in_mousedown_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "mousedown", 1), 1)
	nt_in_move_dm(C, nt_vp_x(4, 16), nt_vp_y(4, 16))
	CHECK_EQ(nt_in_wait_event(C, "mousedrag", 1), 1)
	nt_in_mouseup_dm(C, nt_vp_x(4, 16), nt_vp_y(4, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "mousedrop", 1), 1)
	nt_w23_barrier(C)
	var/list/d0 = nt_in_find("mousedrop", 1)
	CHECK_EQ(d0 ? d0["over"] : null, B)

	nt_in_arm(C)
	nt_in_mousedown_dm(C, nt_vp_x(2, 10), nt_vp_y(4, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "mousedown", 1), 1)
	nt_in_move_dm(C, nt_vp_x(2, 22), nt_vp_y(4, 16))
	nt_in_mouseup_dm(C, nt_vp_x(2, 22), nt_vp_y(4, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 1), 1)
	nt_w23_barrier(C)
	CHECK_EQ(nt_in_count("mousedrop"), 0)
	var/list/sc = nt_in_find("click", 1)
	CHECK_EQ(sc ? sc["src"] : null, A)

	// Part B (461994, 639327, 93136): double-click produces 2 MouseDowns preceding DblClick and 2 Clicks with matching loc
	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 1, "", 2)
	CHECK_EQ(nt_in_wait_event(C, "dblclick", 1), 1)
	nt_w23_barrier(C)
	var/list/downs = nt_in_all("mousedown")
	var/list/clicks = nt_in_all("click")
	var/list/dbl = nt_in_find("dblclick", 1)
	CHECK_EQ(downs.len, 2)
	CHECK_EQ(clicks.len, 2)
	CHECK_EQ(!!dbl, 1)
	if(downs.len == 2 && clicks.len == 2 && dbl)
		CHECK_EQ(downs[1]["src"], A)
		CHECK_EQ(downs[2]["src"], A)
		CHECK_EQ(clicks[1]["src"], A)
		CHECK_EQ(clicks[2]["src"], A)
		CHECK_EQ(dbl["src"], A)
		CHECK_EQ(downs[1]["loc"], nt_vp_turf(2, 4))
		CHECK_EQ(downs[2]["loc"], nt_vp_turf(2, 4))
		CHECK_EQ(clicks[1]["loc"], nt_vp_turf(2, 4))
		CHECK_EQ(clicks[2]["loc"], nt_vp_turf(2, 4))
		CHECK_EQ(dbl["loc"], nt_vp_turf(2, 4))
		CHECK_EQ(params2list(downs[1]["params"])["screen-loc"], "2:16,4:16")
		CHECK_EQ(params2list(downs[2]["params"])["screen-loc"], "2:16,4:16")
		CHECK_EQ(params2list(dbl["params"])["screen-loc"], "2:16,4:16")
		// Verify second mousedown occurred before dblclick in event order
		var/md_seen = 0
		var/md2_before_dbl = 0
		for(var/list/ev in nt_in_events)
			if(ev["gen"] != nt_in_gen)
				continue
			if(ev["kind"] == "mousedown")
				md_seen++
			else if(ev["kind"] == "dblclick")
				if(md_seen >= 2)
					md2_before_dbl = 1
				break
		CHECK_EQ(md2_before_dbl, 1)

	// Part C (2392797): double-click (witness fresh dblclick!) and hold second press, shift eye, wait for frame, drag -> hits B
	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 1)
	nt_in_mousedown_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "dblclick", 1), 1)
	C.eye = locate(5, 4, 1)
	CHECK_EQ(nt_w2_wait_pixel(C, nt_vp_x(3, 16), nt_vp_y(4, 16), "#2060e0", "w2_eye_shift"), 1)
	nt_in_move_dm(C, nt_vp_x(3, 16), nt_vp_y(4, 16))
	nt_in_mouseup_dm(C, nt_vp_x(3, 16), nt_vp_y(4, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "mousedrag", 1), 1)
	nt_in_wait_event(C, "mouseup", 1)
	nt_w23_barrier(C)
	var/list/ed = nt_in_last("mousedrag")
	CHECK_EQ(ed ? ed["over"] : null, B)
	C.eye = C.mob
	nt_w2_cleanup_ui(C)

// W2-13. Threads 87116, 71259, 676435, 2598202: press-order chord release, Alt+drag release, mid-drag button switch (release left first)
/proc/test_w2_mouse_chord_mid_drag()
	var/client/C = nt_client
	var/obj/nt_target_a/A = nt_track(new /obj/nt_target_a(nt_vp_turf(2, 4)))
	var/obj/nt_target_b/B = nt_track(new /obj/nt_target_b(nt_vp_turf(4, 4)))
	nt_in_must_sync_geom(C, 1)

	// Part A (87116, 71259): press left then right, release left then right (press order)
	nt_in_arm(C)
	nt_in_mousedown_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "mousedown", 1), 1)
	nt_in_mousedown_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 3)
	CHECK_EQ(nt_in_wait_event(C, "mousedown", 2), 1)
	nt_in_mouseup_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "mouseup", 1), 1)
	nt_in_mouseup_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 3)
	CHECK_EQ(nt_in_wait_event(C, "mouseup", 2), 1)
	nt_w23_barrier(C)
	var/list/ups = nt_in_all("mouseup")
	CHECK_EQ(ups.len, 2)
	if(ups.len == 2)
		CHECK_EQ(params2list(ups[1]["params"])["button"], "left")
		CHECK_EQ(params2list(ups[2]["params"])["button"], "right")

	// Part B (676435): drag A, hold Alt_L, release over B, release Alt_L -> MouseDrop(A->B)
	nt_in_arm(C)
	nt_in_mousedown_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "mousedown", 1), 1)
	nt_in_move_dm(C, nt_vp_x(3, 16), nt_vp_y(4, 16))
	CHECK_EQ(nt_in_wait_event(C, "mousedrag", 1), 1)
	nt_in_keydown(C, "Alt_L")
	nt_in_move_dm(C, nt_vp_x(4, 16), nt_vp_y(4, 16))
	nt_in_mouseup_dm(C, nt_vp_x(4, 16), nt_vp_y(4, 16), 1)
	nt_in_keyup(C, "Alt_L")
	CHECK_EQ(nt_in_wait_event(C, "mousedrop", 1), 1)
	nt_w23_barrier(C)
	var/list/ad = nt_in_find("mousedrop", 1)
	CHECK_EQ(ad ? ad["src"] : null, A)
	CHECK_EQ(ad ? ad["over"] : null, B)

	// Part C (2598202): drag A with left, press & hold right, release LEFT FIRST while right stays down,
	// verify motion callback still arrives while right remains held, then release right and verify hover restores
	nt_in_arm(C)
	nt_in_mousedown_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "mousedown", 1), 1)
	nt_in_move_dm(C, nt_vp_x(3, 16), nt_vp_y(4, 16))
	CHECK_EQ(nt_in_wait_event(C, "mousedrag", 1), 1)
	nt_in_mousedown_dm(C, nt_vp_x(3, 16), nt_vp_y(4, 16), 3)
	CHECK_EQ(nt_in_wait_event(C, "mousedown", 2), 1)
	nt_in_mouseup_dm(C, nt_vp_x(3, 16), nt_vp_y(4, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "mouseup", 1), 1)
	var/enters_mid = nt_in_count("mouseenter")
	var/drags_mid = nt_in_count("mousedrag")
	nt_in_move_dm(C, nt_vp_x(4, 16), nt_vp_y(4, 16))
	var/mw = 0
	while(mw < 30 && nt_client_is_active(C) && nt_in_count("mouseenter") <= enters_mid && nt_in_count("mousedrag") <= drags_mid)
		sleep(world.tick_lag)
		mw++
	nt_w23_barrier(C)
	var/motion_while_right_held = (nt_in_count("mouseenter") > enters_mid || nt_in_count("mousedrag") > drags_mid)
	CHECK_EQ(motion_while_right_held, 1)
	nt_in_mouseup_dm(C, nt_vp_x(4, 16), nt_vp_y(4, 16), 3)
	CHECK_EQ(nt_in_wait_event(C, "mouseup", 2), 1)
	var/enters_post = nt_in_count("mouseenter")
	nt_in_move_dm(C, nt_vp_x(2, 16), nt_vp_y(4, 16))
	CHECK_EQ(nt_in_wait_event(C, "mouseenter", enters_post + 1), 1)
	var/list/he = nt_in_last("mouseenter")
	CHECK_EQ(he ? he["src"] : null, A)

// W2-14. Threads 2546486, 2542740, 2761902, 2390734, 2238087: KEEP_TOGETHER opacity/16px coords, rotated vis-x/vis-y, oversized translated edge & rotated HUD
/proc/test_w2_hit_group_transform()
	var/client/C = nt_client

	// Part A (2546486): KEEP_TOGETHER parent with mouse_opacity=0 child layered below parent
	var/turf/T1 = nt_vp_turf(2, 4)
	var/obj/nt_w2_kt_parent/P = nt_track(new /obj/nt_w2_kt_parent(T1))
	var/obj/nt_w2_kt_child/Ch = nt_track(new /obj/nt_w2_kt_child(null))
	P.vis_contents += Ch

	// Part B (2542740): smaller 16x16 non-tile-size KEEP_TOGETHER object at (2,2)
	var/obj/nt_w2_kt_small/Sm = nt_track(new /obj/nt_w2_kt_small(nt_vp_turf(2, 2)))

	// Part C (2761902): 90-degree rotated asym object on (4,4) -> verify vis-x / vis-y
	var/obj/nt_asym/R = nt_track(new /obj/nt_asym(nt_vp_turf(4, 4)))
	R.transform = matrix(R.transform, 90, MATRIX_ROTATE)

	// Part D (2390734): oversized 96x96 object on edge tile (5,2) translated by (-32,-32) into viewport tile (4,2)
	var/obj/nt_w2_big_xform/Big = nt_track(new /obj/nt_w2_big_xform(nt_vp_turf(5, 2)))
	Big.transform = matrix(1, 0, -32, 0, 1, -32)

	// Part E (2238087): translated + rotated client.screen HUD object
	var/obj/nt_w2_hud_mark/H = nt_track(new /obj/nt_w2_hud_mark())
	H.screen_loc = "1,1"
	var/matrix/M = matrix()
	M.Turn(90)
	M.Translate(32, 0)
	H.transform = M
	C.screen += H
	nt_in_must_sync_geom(C, 1)

	// 2546486: transparent right half of P passes through mouse_opacity=0 Ch to T1
	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(2, 24), nt_vp_y(4, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 1), 1)
	nt_w23_barrier(C)
	var/list/e_thru = nt_in_find("click", 1)
	CHECK_EQ(e_thru ? e_thru["src"] : null, T1)

	// 2542740: smaller 16x16 KEEP_TOGETHER object at (2,2) reports accurate icon-x/icon-y (8, 12)
	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(2, 8), nt_vp_y(2, 12), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 1), 1)
	nt_w23_barrier(C)
	var/list/e_sm = nt_in_find("click", 1)
	CHECK_EQ(e_sm ? e_sm["src"] : null, Sm)
	if(e_sm)
		var/list/sp = params2list(e_sm["params"])
		CHECK_EQ(sp["icon-x"], "8")
		CHECK_EQ(sp["icon-y"], "12")

	// 2761902: rotated map object R at (4,4)
	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(4, 25), nt_vp_y(4, 25), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 1), 1)
	nt_w23_barrier(C)
	var/list/e_rot = nt_in_find("click", 1)
	CHECK_EQ(e_rot ? e_rot["src"] : null, R)
	if(e_rot)
		var/list/rp = params2list(e_rot["params"])
		CHECK_EQ(rp["vis-x"], "25")
		CHECK_EQ(rp["vis-y"], "25")

	// 2390734 & 2238087: oversized translated edge fixture Big at (4,2) and rotated+translated HUD object H at (2,1)
	var/icon/I = nt_in_capture_map(C, "w2_hud_xform")
	CHECK_EQ(nt_in_norm_rgb(I.GetPixel(nt_vp_x(4, 16), nt_vp_y(2, 16))), "#40c0e0")
	CHECK_EQ(nt_in_norm_rgb(I.GetPixel(nt_vp_x(2, 16), nt_vp_y(1, 16))), "#20d080")

	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(4, 16), nt_vp_y(2, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 1), 1)
	nt_w23_barrier(C)
	var/list/e_big = nt_in_find("click", 1)
	CHECK_EQ(e_big ? e_big["src"] : null, Big)

	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(2, 16), nt_vp_y(1, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 1), 1)
	nt_w23_barrier(C)
	CHECK_EQ(nt_in_count("click"), 1)
	var/list/e_hud = nt_in_find("click", 1)
	CHECK_EQ(e_hud ? e_hud["src"] : null, H)

// W2-15. Threads 2884230, 2762405: edge-anchored plane master & transformed HUD vis-y parity
/proc/test_w2_hud_visual_coords()
	var/client/C = nt_client

	// 2762405: edge-anchored PLANE_MASTER (screen_loc="LEFT,BOTTOM", mouse_opacity=1) on plane 6
	var/obj/nt_w2_plane_master/PM = nt_track(new /obj/nt_w2_plane_master())

	// 2884230: transformed edge-anchored LEFT,TOP (tile 1,5) vs numeric 2,5 on plane 6 so vis-x/vis-y are populated
	var/obj/nt_w2_hud_mark/H_edge = nt_track(new /obj/nt_w2_hud_mark())
	H_edge.plane = 6
	H_edge.screen_loc = "LEFT,TOP"
	H_edge.transform = matrix().Scale(1, 2)
	var/obj/nt_w2_hud_mark/H_num = nt_track(new /obj/nt_w2_hud_mark())
	H_num.plane = 6
	H_num.screen_loc = "2,5"
	H_num.transform = matrix().Scale(1, 2)

	// Edge-anchored RIGHT,BOTTOM (tile 5,1) on plane 6
	var/obj/nt_w2_hud_mark/H_rb = nt_track(new /obj/nt_w2_hud_mark())
	H_rb.plane = 6
	H_rb.screen_loc = "RIGHT,BOTTOM"

	// Shifted overlay on plane 6 client.screen object (2676980 withheld: plane master still reports overlay-local icon-x=16 on 516.1693)
	var/obj/nt_w2_hud_mark/H_ov = nt_track(new /obj/nt_w2_hud_mark())
	H_ov.plane = 6
	H_ov.screen_loc = "1,1"
	var/mutable_appearance/OV = new /mutable_appearance()
	OV.icon = nt_in_icon_solid("#e08020")
	OV.pixel_x = 32
	H_ov.overlays += OV

	C.screen += list(PM, H_edge, H_num, H_rb, H_ov)
	nt_in_must_sync_geom(C, 1)

	// Verify rendered pixels at LEFT,TOP (1,5), RIGHT,BOTTOM (5,1), and shifted overlay at (2,1)
	var/icon/I = nt_in_capture_map(C, "w2_hud_edge")
	CHECK_EQ(nt_in_norm_rgb(I.GetPixel(nt_vp_x(1, 16), nt_vp_y(5, 20))), "#20d080")
	CHECK_EQ(nt_in_norm_rgb(I.GetPixel(nt_vp_x(5, 16), nt_vp_y(1, 16))), "#20d080")
	CHECK_EQ(nt_in_norm_rgb(I.GetPixel(nt_vp_x(2, 16), nt_vp_y(1, 16))), "#e08020")

	// 2884230 & 2762405: click LEFT,TOP and numeric 2,5 at local_y=20 under Scale(1,2) -> populated expected vis-y ("36") matches
	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(1, 16), nt_vp_y(5, 20), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 1), 1)
	nt_in_click_dm(C, nt_vp_x(2, 16), nt_vp_y(5, 20), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 2), 1)
	nt_in_click_dm(C, nt_vp_x(5, 16), nt_vp_y(1, 12), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 3), 1)
	nt_w23_barrier(C)
	var/list/c1 = nt_in_find("click", 1)
	var/list/c2 = nt_in_find("click", 2)
	var/list/c3 = nt_in_find("click", 3)
	CHECK_EQ(c1 ? c1["src"] : null, H_edge)
	CHECK_EQ(c2 ? c2["src"] : null, H_num)
	CHECK_EQ(c3 ? c3["src"] : null, H_rb)
	if(c1 && c2)
		var/list/p1 = params2list(c1["params"])
		var/list/p2 = params2list(c2["params"])
		CHECK_EQ(p1["vis-x"], "16")
		CHECK_EQ(p2["vis-x"], "16")
		CHECK_EQ(p1["vis-y"], "36")
		CHECK_EQ(p2["vis-y"], "36")

	// Shifted overlay click at (2,1) local (16,16) hits H_ov at screen-loc 2:16,1:16
	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(2, 16), nt_vp_y(1, 16), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 1), 1)
	nt_w23_barrier(C)
	var/list/co = nt_in_find("click", 1)
	CHECK_EQ(co ? co["src"] : null, H_ov)
	if(co)
		var/list/op = params2list(co["params"])
		CHECK_EQ(op["screen-loc"], "2:16,1:16")
		CHECK_EQ(op["icon-y"], "16")

// W2-16. Threads 2527365, 2527307, 2430517: multiple maptext links, byond://winset command link, and offset maptext hitbox
/proc/test_w2_maptext_links_bounds()
	var/client/C = nt_client

	var/obj/nt_w2_maptext_obj/L1 = nt_track(new /obj/nt_w2_maptext_obj(null))
	L1.screen_loc = "1,4"
	L1.maptext_width = 128
	L1.maptext_height = 64
	L1.maptext = "<span style='font-size:12px;color:#ffff00'><a href='byond://?w2link=1'>MMMMMM</a><br><a href='byond://?w2link=2'>WWWWWW</a><br><a href='byond://winset?command=nt-w2-mark%20MTLINK'>XXXXXX</a></span>"

	// 2430517: offset maptext hitbox on a map atom
	var/obj/nt_w2_maptext_obj/B = nt_track(new /obj/nt_w2_maptext_obj(nt_vp_turf(2, 2)))
	B.icon = nt_in_icon_solid("#2060e0")
	B.maptext_x = 32
	B.maptext_y = 0
	B.maptext_width = 64
	B.maptext_height = 32
	B.maptext = "<span style='font-size:12px;color:#00ff00'>HITBOX</span>"

	C.screen += L1
	nt_in_must_sync_geom(C, 1)

	// Capture map to find exact rendered rows for the 3 link lines inside tile rows 4..5 (DM y = 97..160)
	var/icon/I = nt_in_capture_map(C, "w2_maptext")
	var/list/bands = list()
	var/in_band = 0
	var/band_start = 0
	for(var/y = 160; y >= 97; y--)
		var/has_ink = 0
		for(var/x = 2; x <= 90; x++)
			if(nt_in_norm_rgb(I.GetPixel(x, y)) != "#202020")
				has_ink = 1
				break
		if(has_ink && !in_band)
			in_band = 1
			band_start = y
		else if(!has_ink && in_band)
			in_band = 0
			bands[++bands.len] = round((band_start + y + 1) / 2)
	if(in_band)
		bands[++bands.len] = round((band_start + 97) / 2)

	CHECK_EQ(bands.len >= 3, 1)
	if(bands.len >= 3)
		var/list/xs = list()
		for(var/bi = 1 to 3)
			var/by = bands[bi]
			var/found_x = 20
			for(var/x = 2; x <= 90; x++)
				if(nt_in_norm_rgb(I.GetPixel(x, by)) != "#202020")
					found_x = x
					break
			xs += found_x

		// Link 1 (2527365)
		nt_in_arm(C)
		nt_in_click_dm(C, xs[1], bands[1], 1)
		CHECK_EQ(nt_in_wait_event(C, "topic", 1), 1)
		nt_w23_barrier(C)
		var/list/t1 = nt_in_find("topic", 1)
		CHECK_EQ(t1 ? t1["href"] : null, "w2link=1")

		// Link 2 (2527365)
		nt_in_arm(C)
		nt_in_click_dm(C, xs[2], bands[2], 1)
		CHECK_EQ(nt_in_wait_event(C, "topic", 1), 1)
		nt_w23_barrier(C)
		var/list/t2 = nt_in_find("topic", 1)
		CHECK_EQ(t2 ? t2["href"] : null, "w2link=2")

		// Link 3: byond://winset?command=... (2527307)
		nt_in_arm(C)
		nt_in_click_dm(C, xs[3], bands[3], 1)
		CHECK_EQ(nt_in_wait_event(C, "w2_mark", 1), 1)
		nt_w23_barrier(C)
		var/list/m3 = nt_in_find("w2_mark", 1)
		CHECK_EQ(m3 ? m3["tag"] : null, "MTLINK")

	// 2430517: click offset maptext on tile (3,2) where B's maptext_x=32 extends -> hits B
	nt_in_arm(C)
	nt_in_click_dm(C, nt_vp_x(3, 16), nt_vp_y(2, 12), 1)
	CHECK_EQ(nt_in_wait_event(C, "click", 1), 1)
	nt_w23_barrier(C)
	var/list/eb = nt_in_find("click", 1)
	CHECK_EQ(eb ? eb["src"] : null, B)
