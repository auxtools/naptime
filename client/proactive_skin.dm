// Proactive skin controls and queries test pack (Family 1: 01-skin-controls.md).
// Designed to be #include'd into client/skin.dme and registered via nt_proactive_skin_register().
// Relies on framework/runner.dm, framework/client.dm, and client/skins/skin.dmf.

var/nt_pro_skin_stat_calls = 0
var/nt_pro_skin_stat_err = null
var/nt_pro_skin_stat_seen_active = 0
var/nt_pro_skin_stat_seen_inactive = 0
var/nt_pro_skin_ack_tok = null
var/nt_pro_skin_ack_hits = 0
var/nt_pro_skin_ack_last = null
var/nt_pro_skin_cb_tok = null
var/nt_pro_skin_cb_hits = 0
var/nt_pro_skin_cb_last = null

/obj/nt_pro_stat_obj
	name = "ProStatObj"

/obj/nt_pro_stat_obj/Stat()
	if(!usr || !usr.client || !nt_client_is_active(usr.client))
		return
	try
		var/r_pro = statpanel("ProPanel")
		stat("ProKey", "ProVal")
		stat("", "EmptyName")
		stat("Multi", "Line1\nLine2")
		var/r_alt = statpanel("AltPanel")
		stat("AltKey", "AltVal")
		if(r_pro == 1 || r_alt == 1)
			nt_pro_skin_stat_seen_active = 1
		if(r_pro == 0 || r_alt == 0)
			nt_pro_skin_stat_seen_inactive = 1
		nt_pro_skin_stat_err = null
	catch(var/exception/e)
		nt_pro_skin_stat_err = trimtext(e.name)
	nt_pro_skin_stat_calls++

/mob/verb/nt_pro_skin_ack(raw as text)
	set name = "nt-pro-skin-ack"
	set hidden = 1
	if(!usr || !usr.client || !nt_client_is_active(usr.client))
		return
	if(!nt_pro_skin_ack_tok || raw != nt_pro_skin_ack_tok)
		return
	nt_pro_skin_ack_hits++
	nt_pro_skin_ack_last = raw

/mob/verb/nt_pro_skin_cb(raw as text)
	set name = "nt-pro-skin-cb"
	set hidden = 1
	if(!usr || !usr.client || !nt_client_is_active(usr.client))
		return
	if(!nt_pro_skin_cb_tok || raw != nt_pro_skin_cb_tok)
		return
	nt_pro_skin_cb_hits++
	nt_pro_skin_cb_last = raw

/proc/nt_proactive_skin_register()
	test("client/skin/proactive/wildcards_and_queries", /proc/test_proactive_skin_wildcards)
	test("client/skin/proactive/quoting_and_escaping", /proc/test_proactive_skin_quoting)
	test("client/skin/proactive/winshow_winexists_winclone", /proc/test_proactive_skin_window_ops)
	test("client/skin/proactive/runtime_controls_and_params", /proc/test_proactive_skin_runtime_controls)
	test("client/skin/proactive/stat_and_statpanel", /proc/test_proactive_skin_stat)
	test("client/skin/proactive/reset_and_commands", /proc/test_proactive_skin_reset_and_commands)
	test("client/skin/proactive/window_chrome_and_callbacks", /proc/test_proactive_skin_chrome_callbacks)
	test("client/skin/proactive/map_and_menu_params", /proc/test_proactive_skin_map_menu)

/proc/nt_pro_skin_cleanup_windows(client/C)
	nt_pro_skin_stat_calls = 0
	nt_pro_skin_stat_err = null
	nt_pro_skin_stat_seen_active = 0
	nt_pro_skin_stat_seen_inactive = 0
	nt_pro_skin_ack_tok = null
	nt_pro_skin_ack_hits = 0
	nt_pro_skin_ack_last = null
	nt_pro_skin_cb_tok = null
	nt_pro_skin_cb_hits = 0
	nt_pro_skin_cb_last = null
	if(!nt_client_is_active(C))
		return
	if(C.mob)
		C.statobj = C.mob
	C.show_map = 1
	C.show_verb_panel = 1
	C.show_popup_menus = 1
	C.control_freak = 0
	for(var/win_id in list("pro_clone", "pro_host", "pro_stat_win", "pro_resize_win", "pro_chrome_win", "pro_map_win", "pro_menu"))
		if(winexists(C, win_id))
			winset(C, win_id, "parent=none")
	if(winexists(C, "skin_info") == "INFO")
		winset(C, "skin_info", "is-default=true")

/proc/nt_pro_skin_sync_cmd(client/C, payload, max_ticks = 60)
	var/tok = "[nt_client_next_token()]:[payload]"
	nt_pro_skin_ack_tok = tok
	nt_pro_skin_ack_hits = 0
	nt_pro_skin_ack_last = null
	winset(C, null, list("command" = "nt-pro-skin-ack [tok]"))
	var/ticks = 0
	while(nt_pro_skin_ack_hits < 1 && ticks < max_ticks && nt_client_is_active(C))
		sleep(1)
		ticks++
	if(nt_client_is_active(C))
		winget(C, "skin_input", "text")
	nt_pro_skin_ack_tok = null
	return nt_pro_skin_ack_hits == 1 && nt_pro_skin_ack_last == tok

/proc/test_proactive_skin_wildcards()
	var/client/C = nt_client

	// Global window list: split on semicolons and verify whole window IDs
	var/wins = winget(C, null, "windows")
	CHECK_EQ(istext(wins), 1)
	var/list/win_list = splittext(wins, ";")
	CHECK_EQ("default" in win_list, 1)
	CHECK_EQ("clone_src" in win_list, 1)

	// Multi-param query on a single control
	var/list/multi = params2list(winget(C, "skin_label", "text;is-visible;type"))
	CHECK_EQ(multi["text"], "label-sentinel")
	CHECK_EQ(multi["is-visible"], "true")
	CHECK_EQ(multi["type"], "LABEL")

	// Control wildcard query across children of default window, compared against explicit multi-control query
	winset(C, "skin_label", "is-visible=false")
	var/list/child_vis = params2list(winget(C, "default.*", "is-visible"))
	var/list/explicit_vis = params2list(winget(C, "default.skin_label;default.skin_input", "is-visible"))
	CHECK_EQ(child_vis["default.skin_label.is-visible"], "false")
	CHECK_EQ(child_vis["default.skin_input.is-visible"], "true")
	CHECK_EQ(child_vis["default.skin_label.is-visible"], explicit_vis["default.skin_label.is-visible"])
	CHECK_EQ(child_vis["default.skin_input.is-visible"], explicit_vis["default.skin_input.is-visible"])
	CHECK_EQ("clone_src.is-visible" in child_vis, 0)
	winset(C, "skin_label", "is-visible=true")

	// Cross-check scalar and explicit multi-param on quotes/backslash/percent/plus
	var/special = "q \"x\" \\ y %2B + z"
	winset(C, "skin_label", list("text" = special))
	CHECK_EQ(winget(C, "skin_label", "text"), special)
	var/list/multi_sp = params2list(winget(C, "skin_label", "text;is-visible"))
	CHECK_EQ(multi_sp["text"], special)
	CHECK_EQ(multi_sp["is-visible"], "true")

	// Wildcard parameter query ("*") returns standard params (accepting documented or DMF-quoted title) and omits unlisted dpi
	winset(C, "default", list("title" = "Proactive Wildcard Title"))
	var/list/all_params = params2list(winget(C, "default", "*"))
	var/wt = all_params["title"]
	CHECK_EQ(wt == "Proactive Wildcard Title" || wt == "\"Proactive Wildcard Title\"", 1)
	CHECK_EQ(winget(C, "default", "title"), "Proactive Wildcard Title")
	CHECK_EQ(all_params["is-visible"], "true")
	winset(C, "default", list("title" = "Naptime Skin"))

	// Explicit MAIN and global dpi queries and wildcard omission on 516.1657+ (unlisted read-only param)
	if(C.byond_version > 516 || (C.byond_version == 516 && C.byond_build >= 1657))
		CHECK_EQ("dpi" in all_params, 0)
		var/win_dpi = text2num(winget(C, "default", "dpi"))
		var/glb_dpi = text2num(winget(C, null, "dpi"))
		CHECK_EQ(isnum(win_dpi) && win_dpi > 0, 1)
		CHECK_EQ(isnum(glb_dpi) && glb_dpi > 0, 1)

	// Explicit global screen-size parses two positive dimensions on 516.1674+
	if(C.byond_version > 516 || (C.byond_version == 516 && C.byond_build >= 1674))
		var/scr = winget(C, null, "screen-size")
		var/list/scr_parts = istext(scr) ? splittext(scr, "x") : list()
		var/sw = scr_parts.len >= 2 ? text2num(scr_parts[1]) : 0
		var/sh = scr_parts.len >= 2 ? text2num(scr_parts[2]) : 0
		CHECK_EQ(isnum(sw) && sw > 0 && isnum(sh) && sh > 0, 1)

	// Documented missing-control check is winexists() == ""
	CHECK_EQ(winexists(C, "nt_pro_nonexistent_ctrl"), "")

/proc/test_proactive_skin_quoting()
	var/client/C = nt_client

	// Ordinary and boundary string round-trips via associative list form
	var/list/samples = list(
		"",
		"plain ascii text",
		"semi;colon=equals&amp",
		"quotes \"double\" and 'single'",
		"backslash \\ path \\\\ end"
	)
	for(var/sample in samples)
		winset(C, "skin_input", list("text" = sample))
		CHECK_EQ(winget(C, "skin_input", "text"), sample)

	// String-form winset quoting with embedded semicolon, equals, and escaped quote
	winset(C, "skin_label", "text=\"quoted; a=1 & \\\"ok\\\"\";is-visible=false")
	var/list/res = params2list(winget(C, "skin_label", "text;is-visible"))
	CHECK_EQ(res["text"], "quoted; a=1 & \"ok\"")
	CHECK_EQ(res["is-visible"], "false")

	// Empty quoted string in string-form winset
	winset(C, "skin_label", "text=\"\";is-visible=true")
	CHECK_EQ(winget(C, "skin_label", "text"), "")
	CHECK_EQ(winget(C, "skin_label", "is-visible"), "true")

/proc/test_proactive_skin_window_ops()
	var/client/C = nt_client

	// winexists() returns uppercase control type strings on existing Wave 2 controls and "" on missing
	CHECK_EQ(winexists(C, "default"), "MAIN")
	CHECK_EQ(winexists(C, "main_map"), "MAP")
	CHECK_EQ(winexists(C, "aux_map"), "MAP")
	CHECK_EQ(winexists(C, "menu"), "MENU")
	CHECK_EQ(winexists(C, "skin_info"), "INFO")
	CHECK_EQ(winexists(C, "skin_input"), "INPUT")
	CHECK_EQ(winexists(C, "skin_label"), "LABEL")
	CHECK_EQ(winexists(C, "clone_src"), "MAIN")
	CHECK_EQ(winexists(C, "pro_missing_xyz"), "")

	// Clone template window and verify child isolation from template
	winclone(C, "clone_src", "pro_clone")
	CHECK_EQ(winexists(C, "pro_clone"), "MAIN")
	CHECK_EQ(winexists(C, "pro_clone.clone_label"), "LABEL")
	CHECK_EQ(winget(C, "pro_clone.clone_label", "text"), "clone-sentinel")

	winset(C, "pro_clone.clone_label", list("text" = "mutated-clone"))
	CHECK_EQ(winget(C, "pro_clone.clone_label", "text"), "mutated-clone")
	CHECK_EQ(winget(C, "clone_src.clone_label", "text"), "clone-sentinel")

	// winshow() toggles visibility cleanly
	winshow(C, "pro_clone", 1)
	CHECK_EQ(winget(C, "pro_clone", "is-visible"), "true")
	winshow(C, "pro_clone", 0)
	CHECK_EQ(winget(C, "pro_clone", "is-visible"), "false")

	// Removing cloned window deletes it and its children
	winset(C, "pro_clone", "parent=none")
	CHECK_EQ(winexists(C, "pro_clone"), "")
	CHECK_EQ(winexists(C, "pro_clone.clone_label"), "")

/proc/test_proactive_skin_runtime_controls()
	var/client/C = nt_client

	// Create a hidden host window so runtime controls stay isolated from default layout
	winclone(C, "clone_src", "pro_host")
	CHECK_EQ(winexists(C, "pro_host"), "MAIN")

	// BAR control: documented 0..100 endpoints, dir transitions (east -> north -> east), and width
	winset(C, "pro_bar", "type=bar;parent=pro_host;pos=0,30;size=100x20;value=42;dir=east;width=12")
	CHECK_EQ(winexists(C, "pro_bar"), "BAR")
	CHECK_EQ(winget(C, "pro_bar", "value"), "42")
	CHECK_EQ(winget(C, "pro_bar", "dir"), "east")
	CHECK_EQ(winget(C, "pro_bar", "width"), "12")
	winset(C, "pro_bar", "value=0")
	CHECK_EQ(winget(C, "pro_bar", "value"), "0")
	winset(C, "pro_bar", "value=100")
	CHECK_EQ(winget(C, "pro_bar", "value"), "100")
	winset(C, "pro_bar", "value=50;dir=north")
	CHECK_EQ(winget(C, "pro_bar", "value"), "50")
	CHECK_EQ(winget(C, "pro_bar", "dir"), "north")
	winset(C, "pro_bar", "dir=east")
	CHECK_EQ(winget(C, "pro_bar", "dir"), "east")

	// BUTTON controls: checkbox toggle, disabled flag, and radio group mutual exclusion
	winset(C, "pro_chk", "type=button;parent=pro_host;button-type=checkbox;text=\"Chk\";is-checked=false")
	CHECK_EQ(winexists(C, "pro_chk"), "BUTTON")
	CHECK_EQ(winget(C, "pro_chk", "is-checked"), "false")
	winset(C, "pro_chk", "is-checked=true;is-disabled=true")
	var/list/chk_st = params2list(winget(C, "pro_chk", "is-checked;is-disabled"))
	CHECK_EQ(chk_st["is-checked"], "true")
	CHECK_EQ(chk_st["is-disabled"], "true")

	winset(C, "pro_rad1", "type=button;parent=pro_host;button-type=radio;group=pro_rgrp;is-checked=true")
	winset(C, "pro_rad2", "type=button;parent=pro_host;button-type=radio;group=pro_rgrp;is-checked=false")
	CHECK_EQ(winget(C, "pro_rad1", "is-checked"), "true")
	CHECK_EQ(winget(C, "pro_rad2", "is-checked"), "false")
	winset(C, "pro_rad2", "is-checked=true")
	CHECK_EQ(winget(C, "pro_rad2", "is-checked"), "true")
	CHECK_EQ(winget(C, "pro_rad1", "is-checked"), "false")

	// OUTPUT control: params, output() delivery, and clear via output(null) and .output
	winset(C, "pro_out", "type=output;parent=pro_host;max-lines=5;enable-http-images=false")
	CHECK_EQ(winexists(C, "pro_out"), "OUTPUT")
	CHECK_EQ(winget(C, "pro_out", "max-lines"), "5")
	CHECK_EQ(winget(C, "pro_out", "enable-http-images"), "false")
	CHECK_CALL(C << output("line one", "pro_out"))
	CHECK_CALL(C << output("<b>line two</b>", "pro_out"))
	CHECK_CALL(C << output(null, "pro_out"))
	winset(C, null, list("command" = ".output pro_out"))
	CHECK_EQ(winexists(C, "pro_out"), "OUTPUT")

	// GRID control: cells, show-lines full enum (horizontal/vertical/none/both), output to cell, and clear
	winset(C, "pro_grid", "type=grid;parent=pro_host;cells=2x2;show-lines=horizontal")
	CHECK_EQ(winexists(C, "pro_grid"), "GRID")
	CHECK_EQ(winget(C, "pro_grid", "cells"), "2x2")
	CHECK_EQ(winget(C, "pro_grid", "show-lines"), "horizontal")
	winset(C, "pro_grid", "show-lines=vertical")
	CHECK_EQ(winget(C, "pro_grid", "show-lines"), "vertical")
	winset(C, "pro_grid", "show-lines=none")
	CHECK_EQ(winget(C, "pro_grid", "show-lines"), "none")
	winset(C, "pro_grid", "show-lines=both")
	CHECK_EQ(winget(C, "pro_grid", "show-lines"), "both")
	CHECK_CALL(C << output("cell-1-1", "pro_grid:1,1"))
	CHECK_CALL(C << output("cell-2-2", "pro_grid:2,2"))
	CHECK_CALL(C << output(null, "pro_grid"))

	// CHILD control: splitter bounds and orientation
	winset(C, "pro_child", "type=child;parent=pro_host;is-vert=true;splitter=50;lock=none")
	CHECK_EQ(winexists(C, "pro_child"), "CHILD")
	CHECK_EQ(winget(C, "pro_child", "splitter"), "50")
	CHECK_EQ(winget(C, "pro_child", "is-vert"), "true")
	winset(C, "pro_child", "splitter=25;lock=left")
	CHECK_EQ(winget(C, "pro_child", "splitter"), "25")
	CHECK_EQ(winget(C, "pro_child", "lock"), "left")

	// Deleting parent window cleans up all runtime child controls
	winset(C, "pro_host", "parent=none")
	CHECK_EQ(winexists(C, "pro_host"), "")
	CHECK_EQ(winexists(C, "pro_bar"), "")
	CHECK_EQ(winexists(C, "pro_out"), "")
	CHECK_EQ(winexists(C, "pro_grid"), "")

/proc/test_proactive_skin_stat()
	var/client/C = nt_client

	// Client UI flags read/write round-trip
	var/orig_verb_panel = C.show_verb_panel
	var/orig_popup = C.show_popup_menus
	var/orig_freak = C.control_freak
	C.show_verb_panel = 0
	CHECK_EQ(C.show_verb_panel, 0)
	C.show_verb_panel = 1
	CHECK_EQ(C.show_verb_panel, 1)
	C.show_popup_menus = 0
	CHECK_EQ(C.show_popup_menus, 0)
	C.show_popup_menus = orig_popup
	C.show_verb_panel = orig_verb_panel

	C.control_freak = CONTROL_FREAK_SKIN | CONTROL_FREAK_MACROS
	CHECK_EQ(C.control_freak, CONTROL_FREAK_SKIN | CONTROL_FREAK_MACROS)
	// Server-side winset must still succeed under CONTROL_FREAK_SKIN
	winset(C, "skin_label", list("text" = "under-freak"))
	CHECK_EQ(winget(C, "skin_label", "text"), "under-freak")
	C.control_freak = orig_freak

	// Create a temporary INFO control and toggle allow-html and multi-line both ways
	winclone(C, "clone_src", "pro_stat_win")
	winset(C, "pro_info", "type=info;parent=pro_stat_win;pos=0,30;size=240x120;allow-html=true;multi-line=true")
	CHECK_EQ(winexists(C, "pro_info"), "INFO")
	var/list/info_on = params2list(winget(C, "pro_info", "allow-html;multi-line"))
	CHECK_EQ(info_on["allow-html"], "true")
	CHECK_EQ(info_on["multi-line"], "true")
	winset(C, "pro_info", "allow-html=false;multi-line=false")
	var/list/info_off = params2list(winget(C, "pro_info", "allow-html;multi-line"))
	CHECK_EQ(info_off["allow-html"], "false")
	CHECK_EQ(info_off["multi-line"], "false")
	winset(C, "pro_info", "allow-html=true;multi-line=true")

	// Split INFO (has-stats / has-verbs) was introduced in BYOND 516.1648
	if(C.byond_version > 516 || (C.byond_version == 516 && C.byond_build >= 1648))
		winset(C, "pro_info", "has-stats=true;has-verbs=false")
		var/list/sp_st = params2list(winget(C, "pro_info", "has-stats;has-verbs"))
		CHECK_EQ(sp_st["has-stats"], "true")
		CHECK_EQ(sp_st["has-verbs"], "false")
		winset(C, "pro_info", "has-verbs=true")
		CHECK_EQ(winget(C, "pro_info", "has-verbs"), "true")

	// Explicitly transfer default INFO ownership before driving Stat() on runtime pro_info,
	// requiring both active (1) and inactive (0) returns across ProPanel/AltPanel
	winset(C, "skin_info", "is-default=false")
	winset(C, "pro_info", "is-default=true")
	var/obj/nt_pro_stat_obj/stat_target = nt_track(new /obj/nt_pro_stat_obj())
	nt_pro_skin_stat_calls = 0
	nt_pro_skin_stat_err = "not-run"
	nt_pro_skin_stat_seen_active = 0
	nt_pro_skin_stat_seen_inactive = 0
	C.statobj = stat_target
	CHECK_EQ(C.statobj, stat_target)
	winshow(C, "pro_stat_win", 1)
	var/sticks = 0
	while((nt_pro_skin_stat_calls < 1 || !nt_pro_skin_stat_seen_active || !nt_pro_skin_stat_seen_inactive) && sticks < 60 && nt_client_is_active(C))
		sleep(1)
		sticks++
	CHECK_EQ(nt_pro_skin_stat_calls >= 1, 1)
	CHECK_EQ(nt_pro_skin_stat_err, null)
	CHECK_EQ(nt_pro_skin_stat_seen_active, 1)
	CHECK_EQ(nt_pro_skin_stat_seen_inactive, 1)

	// Restore statobj, default skin_info ownership, and delete temp window
	C.statobj = C.mob
	winset(C, "pro_stat_win", "parent=none")
	winset(C, "skin_info", "is-default=true")
	CHECK_EQ(winexists(C, "pro_stat_win"), "")
	CHECK_EQ(winget(C, "skin_info", "is-default"), "true")

/proc/test_proactive_skin_reset_and_commands()
	var/client/C = nt_client

	// Client-side .winset command with conditional true/false branches, flipped condition,
	// untouched sibling verification, and no-else false branch
	winset(C, "skin_label", "is-visible=false;text=\"before\"")
	CHECK_EQ(winget(C, "skin_label", "is-visible"), "false")

	winset(C, null, list("command" = ".winset \"skin_label.is-visible=false ? skin_label.text=branch-true : skin_label.text=branch-false\""))
	CHECK_EQ(nt_pro_skin_sync_cmd(C, "cond1"), 1)
	CHECK_EQ(winget(C, "skin_label", "text"), "branch-true")
	CHECK_EQ(winget(C, "skin_input", "text"), "skin-sentinel")

	// Flip the same condition by making skin_label visible -> takes else branch
	winset(C, "skin_label", "is-visible=true")
	winset(C, null, list("command" = ".winset \"skin_label.is-visible=false ? skin_label.text=branch-true : skin_label.text=branch-else\""))
	CHECK_EQ(nt_pro_skin_sync_cmd(C, "cond2"), 1)
	CHECK_EQ(winget(C, "skin_label", "text"), "branch-else")
	CHECK_EQ(winget(C, "skin_input", "text"), "skin-sentinel")

	// False branch with no : choice2 leaves skin_label.text unchanged
	winset(C, null, list("command" = ".winset \"skin_label.is-visible=false ? skin_label.text=should-not-run\""))
	CHECK_EQ(nt_pro_skin_sync_cmd(C, "cond3"), 1)
	CHECK_EQ(winget(C, "skin_label", "text"), "branch-else")

	// != operator branch
	winset(C, null, list("command" = ".winset \"skin_label.is-visible!=false ? skin_label.text=branch-neq : skin_label.text=wrong\""))
	CHECK_EQ(nt_pro_skin_sync_cmd(C, "cond4"), 1)
	CHECK_EQ(winget(C, "skin_label", "text"), "branch-neq")

	// Read-only inner-size write is ignored without error, paired with a writable size resize control
	winclone(C, "clone_src", "pro_resize_win")
	var/inner_before = winget(C, "pro_resize_win", "inner-size")
	CHECK_EQ(istext(inner_before) && findtextEx(inner_before, "x") > 1, 1)
	CHECK_CALL(winset(C, "pro_resize_win", "inner-size=1x1"))
	CHECK_EQ(winget(C, "pro_resize_win", "inner-size"), inner_before)
	winset(C, "pro_resize_win", "size=300x200")
	CHECK_EQ(winget(C, "pro_resize_win", "size"), "300x200")
	winset(C, "pro_resize_win", "parent=none")
	CHECK_EQ(winexists(C, "pro_resize_win"), "")

	// Mutate multiple controls, then verify reset=true restores compiled .dmf defaults
	winset(C, "skin_input", list("text" = "dirty-input"))
	winset(C, "default", list("title" = "Dirty Title"))
	CHECK_EQ(winget(C, "skin_input", "text"), "dirty-input")
	CHECK_EQ(winget(C, "default", "title"), "Dirty Title")

	winset(C, null, "reset=true")
	CHECK_EQ(winget(C, "skin_input", "text"), "skin-sentinel")
	CHECK_EQ(winget(C, "skin_label", "text"), "label-sentinel")
	CHECK_EQ(winget(C, "skin_label", "is-visible"), "true")
	CHECK_EQ(winget(C, "default", "title"), "Naptime Skin")

/proc/nt_pro_skin_parse_wxh(raw)
	if(!istext(raw) || !length(raw))
		return null
	var/sep = findtextEx(raw, "x")
	if(sep <= 1 || sep >= length(raw))
		return null
	var/w = text2num(copytext(raw, 1, sep))
	var/h = text2num(copytext(raw, sep + 1))
	if(!isnum(w) || !isnum(h))
		return null
	return list(w, h)

// 7. Window chrome params (title, titlebar, statusbar, can-*, alpha, flash, saved-params)
// and lifecycle callbacks (on-show, on-hide, on-size) with token-guarded verb acks.
/proc/test_proactive_skin_chrome_callbacks()
	var/client/C = nt_client

	winclone(C, "clone_src", "pro_chrome_win")
	CHECK_EQ(winexists(C, "pro_chrome_win"), "MAIN")

	// Ordinary & boundary title, flags, alpha, saved-params, and flash
	winset(C, "pro_chrome_win", list("title" = "Pro Chrome", "titlebar" = "true", "statusbar" = "true", "can-close" = "false", "can-minimize" = "false", "can-resize" = "false", "alpha" = "128", "saved-params" = ""))
	var/list/ch1 = params2list(winget(C, "pro_chrome_win", "title;titlebar;statusbar;can-close;can-minimize;can-resize;alpha;saved-params"))
	CHECK_EQ(ch1["title"], "Pro Chrome")
	CHECK_EQ(ch1["titlebar"], "true")
	CHECK_EQ(ch1["statusbar"], "true")
	CHECK_EQ(ch1["can-close"], "false")
	CHECK_EQ(ch1["can-minimize"], "false")
	CHECK_EQ(ch1["can-resize"], "false")
	CHECK_EQ(ch1["alpha"], "128")
	CHECK_EQ(ch1["saved-params"], "")

	// Boundary title (empty, Unicode), alpha endpoints (0, 255), and non-crashing flash=0
	winset(C, "pro_chrome_win", list("title" = "", "alpha" = "0"))
	CHECK_EQ(winget(C, "pro_chrome_win", "title"), "")
	CHECK_EQ(winget(C, "pro_chrome_win", "alpha"), "0")
	winset(C, "pro_chrome_win", list("title" = "Pro Cafe OK", "alpha" = "255", "can-close" = "true", "can-resize" = "true"))
	CHECK_EQ(winget(C, "pro_chrome_win", "title"), "Pro Cafe OK")
	CHECK_EQ(winget(C, "pro_chrome_win", "alpha"), "255")
	CHECK_CALL(winset(C, "pro_chrome_win", "flash=0"))

	// Interaction: outer-size >= inner-size with chrome on vs stripped
	winshow(C, "pro_chrome_win", 1)
	var/list/in_on = nt_pro_skin_parse_wxh(winget(C, "pro_chrome_win", "inner-size"))
	var/list/out_on = nt_pro_skin_parse_wxh(winget(C, "pro_chrome_win", "outer-size"))
	CHECK_EQ(islist(in_on) && islist(out_on) && out_on[1] >= in_on[1] && out_on[2] >= in_on[2], 1)

	winset(C, "pro_chrome_win", "titlebar=false;statusbar=false")
	CHECK_EQ(winget(C, "pro_chrome_win", "titlebar"), "false")
	CHECK_EQ(winget(C, "pro_chrome_win", "statusbar"), "false")
	var/list/in_off = nt_pro_skin_parse_wxh(winget(C, "pro_chrome_win", "inner-size"))
	var/list/out_off = nt_pro_skin_parse_wxh(winget(C, "pro_chrome_win", "outer-size"))
	CHECK_EQ(islist(in_off) && islist(out_off) && out_off[1] >= in_off[1] && out_off[2] >= in_off[2], 1)
	winshow(C, "pro_chrome_win", 0)

	// Lifecycle callbacks: MAIN supports on-size/on-close/on-status (status kept separate);
	// MAP supports on-show/on-hide
	var/tok_size = "[nt_client_next_token()]:size"
	var/tok_close = "[nt_client_next_token()]:close"
	var/tok_status = "[nt_client_next_token()]:status"
	var/tok_show = "[nt_client_next_token()]:show"
	var/tok_hide = "[nt_client_next_token()]:hide"
	var/tok_tab = "[nt_client_next_token()]:tab"
	winset(C, "pro_chrome_win", list("on-size" = "nt-pro-skin-cb [tok_size]", "on-close" = "nt-pro-skin-cb [tok_close]"))
	CHECK_EQ(winget(C, "pro_chrome_win", "on-size"), "nt-pro-skin-cb [tok_size]")
	CHECK_EQ(winget(C, "pro_chrome_win", "on-close"), "nt-pro-skin-cb [tok_close]")
	winset(C, "pro_chrome_win", list("on-size" = "", "on-close" = ""))
	CHECK_EQ(winget(C, "pro_chrome_win", "on-size"), "")
	CHECK_EQ(winget(C, "pro_chrome_win", "on-close"), "")

	// MAIN on-status round-trip kept independent of on-size/on-close
	winset(C, "pro_chrome_win", list("on-status" = "nt-pro-skin-cb [tok_status]"))
	CHECK_EQ(winget(C, "pro_chrome_win", "on-status"), "nt-pro-skin-cb [tok_status]")
	winset(C, "pro_chrome_win", list("on-status" = ""))
	CHECK_EQ(winget(C, "pro_chrome_win", "on-status"), "")

	// MAP on-show / on-hide round-trip on Wave 2's real main_map control
	winset(C, "main_map", list("on-show" = "nt-pro-skin-cb [tok_show]", "on-hide" = "nt-pro-skin-cb [tok_hide]"))
	CHECK_EQ(winget(C, "main_map", "on-show"), "nt-pro-skin-cb [tok_show]")
	CHECK_EQ(winget(C, "main_map", "on-hide"), "nt-pro-skin-cb [tok_hide]")
	winset(C, "main_map", list("on-show" = "", "on-hide" = ""))
	CHECK_EQ(winget(C, "main_map", "on-show"), "")
	CHECK_EQ(winget(C, "main_map", "on-hide"), "")

	// Live INFO on-tab callback reusing default skin_info:
	// fires one exact token on switch to AltPanel, then confirms switch back to ProPanel completed before accepting silence
	var/orig_info_ontab = winget(C, "skin_info", "on-tab")
	var/obj/nt_pro_stat_obj/cb_stat = nt_track(new /obj/nt_pro_stat_obj())
	winset(C, "skin_info", list("is-default" = "true", "on-tab" = "nt-pro-skin-cb [tok_tab]"))
	CHECK_EQ(winget(C, "skin_info", "on-tab"), "nt-pro-skin-cb [tok_tab]")

	nt_pro_skin_stat_calls = 0
	nt_pro_skin_stat_seen_active = 0
	nt_pro_skin_stat_seen_inactive = 0
	nt_pro_skin_cb_tok = tok_tab
	nt_pro_skin_cb_hits = 0
	nt_pro_skin_cb_last = null
	C.statobj = cb_stat
	var/st_wait = 0
	while((nt_pro_skin_stat_calls < 2 || !nt_pro_skin_stat_seen_active || !nt_pro_skin_stat_seen_inactive) && st_wait < 60 && nt_client_is_active(C))
		sleep(1)
		st_wait++
	// Ensure ProPanel is active before switching to AltPanel so the transition is guaranteed fresh
	C.statpanel = "ProPanel"
	var/p_wait = 0
	while(C.statpanel != "ProPanel" && p_wait < 60 && nt_client_is_active(C))
		sleep(1)
		p_wait++
	CHECK_EQ(nt_pro_skin_sync_cmd(C, "pre-alt"), 1)
	CHECK_EQ(C.statpanel, "ProPanel")

	// Programmatic tab switch to AltPanel triggers exactly one matching on-tab callback
	nt_pro_skin_cb_hits = 0
	nt_pro_skin_cb_last = null
	C.statpanel = "AltPanel"
	var/a_wait = 0
	while((C.statpanel != "AltPanel" || nt_pro_skin_cb_hits < 1) && a_wait < 60 && nt_client_is_active(C))
		sleep(1)
		a_wait++
	CHECK_EQ(nt_pro_skin_sync_cmd(C, "post-alt"), 1)
	CHECK_EQ(C.statpanel, "AltPanel")
	CHECK_EQ(nt_pro_skin_cb_hits, 1)
	CHECK_EQ(nt_pro_skin_cb_last, tok_tab)

	// Clear on-tab to "", switch back to ProPanel, confirm switch completed, then verify zero callbacks fired
	winset(C, "skin_info", list("on-tab" = ""))
	CHECK_EQ(winget(C, "skin_info", "on-tab"), "")
	nt_pro_skin_cb_hits = 0
	nt_pro_skin_cb_last = null
	C.statpanel = "ProPanel"
	var/b_wait = 0
	while(C.statpanel != "ProPanel" && b_wait < 60 && nt_client_is_active(C))
		sleep(1)
		b_wait++
	CHECK_EQ(nt_pro_skin_sync_cmd(C, "cb-cleared"), 1)
	CHECK_EQ(C.statpanel, "ProPanel")
	CHECK_EQ(nt_pro_skin_cb_hits, 0)
	nt_pro_skin_cb_tok = null
	C.statobj = C.mob
	winset(C, "skin_info", list("on-tab" = orig_info_ontab))

	winset(C, "pro_chrome_win", "parent=none")
	CHECK_EQ(winexists(C, "pro_chrome_win"), "")

// 8. Map control params (Wave 2 main_map/aux_map & recreated secondary map) and dynamic menu lifecycle.
/proc/test_proactive_skin_map_menu()
	var/client/C = nt_client

	// Default and auxiliary map control queries on Wave 2's real main_map and aux_map controls
	var/list/def_map = params2list(winget(C, "main_map", "view-size;zoom;icon-size;zoom-mode;letterbox;text-mode"))
	var/list/def_vs = nt_pro_skin_parse_wxh(def_map["view-size"])
	CHECK_EQ(islist(def_vs) && def_vs[1] > 0 && def_vs[2] > 0, 1)
	CHECK_EQ(def_map["icon-size"], "32")
	CHECK_EQ(def_map["text-mode"], "false")
	var/list/aux_m = params2list(winget(C, "aux_map", "icon-size;text-mode"))
	CHECK_EQ(aux_m["icon-size"], "32")
	CHECK_EQ(aux_m["text-mode"], "false")

	// Secondary map control: params, resize, delete, and recreate (515.1609 guard)
	winclone(C, "clone_src", "pro_map_win")
	winset(C, "pro_map", "type=map;parent=pro_map_win;pos=0,0;size=160x160;zoom=0;letterbox=false;text-mode=true")
	winset(C, "pro_map", "icon-size=32")
	CHECK_EQ(winexists(C, "pro_map"), "MAP")
	var/list/pm1 = params2list(winget(C, "pro_map", "size;icon-size;zoom;letterbox;text-mode"))
	CHECK_EQ(pm1["size"], "160x160")
	CHECK_EQ(pm1["icon-size"], "32")
	// zoom=0 (auto) resolves to effective zoom ("0" or "1")
	CHECK_EQ(pm1["zoom"] == "0" || pm1["zoom"] == "1", 1)
	CHECK_EQ(pm1["letterbox"], "false")
	CHECK_EQ(pm1["text-mode"], "true")

	winset(C, "pro_map", "zoom=2;zoom-mode=distort;letterbox=true;text-mode=false;size=224x160")
	winshow(C, "pro_map_win", 1)
	var/list/pm2 = params2list(winget(C, "pro_map", "size;zoom;zoom-mode;letterbox;text-mode;view-size"))
	CHECK_EQ(pm2["size"], "224x160")
	CHECK_EQ(pm2["zoom"], "2")
	CHECK_EQ(pm2["zoom-mode"], "distort")
	CHECK_EQ(pm2["letterbox"], "true")
	CHECK_EQ(pm2["text-mode"], "false")
	var/list/pm2_vs = nt_pro_skin_parse_wxh(pm2["view-size"])
	CHECK_EQ(islist(pm2_vs) && pm2_vs[1] > 0 && pm2_vs[2] > 0, 1)

	// Delete and recreate secondary map with new size
	winset(C, "pro_map", "parent=none")
	CHECK_EQ(winexists(C, "pro_map"), "")
	winset(C, "pro_map", "type=map;parent=pro_map_win;pos=0,0;size=128x128;zoom=1")
	CHECK_EQ(winexists(C, "pro_map"), "MAP")
	CHECK_EQ(winget(C, "pro_map", "size"), "128x128")

	// Runtime menu and menu items cloned directly from Wave 2's declared MENU template
	var/orig_freak = C.control_freak
	CHECK_EQ(winexists(C, "menu"), "MENU")
	CHECK_EQ(winexists(C, "menu.menu_item"), "MENU")
	CHECK_EQ(winexists(C, "menu.menu_item_off"), "MENU")
	winclone(C, "menu", "pro_menu")
	winset(C, "pro_mitem", "type=menu;parent=pro_menu;name=\"Toggle\";can-check=true;is-checked=false;is-disabled=false")
	winset(C, "pro_mitem2", "type=menu;parent=pro_menu;name=\"Extra\"")
	CHECK_EQ(winexists(C, "pro_menu"), "MENU")
	CHECK_EQ(winexists(C, "pro_mitem"), "MENU")
	CHECK_EQ(winexists(C, "pro_mitem2"), "MENU")

	winset(C, "pro_mitem", "is-checked=true;is-disabled=true")
	var/list/mi1 = params2list(winget(C, "pro_mitem", "name;can-check;is-checked;is-disabled"))
	CHECK_EQ(mi1["name"], "Toggle")
	CHECK_EQ(mi1["can-check"], "true")
	CHECK_EQ(mi1["is-checked"], "true")
	CHECK_EQ(mi1["is-disabled"], "true")

	winset(C, "pro_mitem", "can-check=false")
	CHECK_EQ(winget(C, "pro_mitem", "can-check"), "false")
	winset(C, "pro_mitem2", "parent=none")
	CHECK_EQ(winexists(C, "pro_mitem2"), "")
	CHECK_EQ(winexists(C, "pro_mitem"), "MENU")

	// Attach cloned menu to window and confirm server winset works under CONTROL_FREAK_SKIN
	winset(C, "pro_map_win", "menu=pro_menu")
	CHECK_EQ(winget(C, "pro_map_win", "menu"), "pro_menu")
	C.control_freak = CONTROL_FREAK_SKIN
	winset(C, "pro_mitem", "is-disabled=false")
	CHECK_EQ(winget(C, "pro_mitem", "is-disabled"), "false")
	C.control_freak = orig_freak

	winset(C, "pro_map_win", "menu=\"\"")
	winset(C, "pro_menu", "parent=none")
	CHECK_EQ(winexists(C, "pro_menu"), "")

	winset(C, "pro_map_win", "parent=none")
	CHECK_EQ(winexists(C, "pro_map_win"), "")
