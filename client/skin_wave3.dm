// Additive Skin Wave 3 module (13 cases, 12 forum reports).
// Designed to be #include'd into client/skin.dme with:
//   - nt_skin_wave3_register() called once from /proc/nt_client_register()
//   - nt_skin_wave3_cleanup(C) called once from /proc/nt_client_reset_skin(client/C)
//   - known_failures_snippet.dm pasted verbatim before the final `return null`
//     inside /proc/known_failures(id) in client/skin.dme.

var/list/nt_w3_sz_log = list()
var/nt_w3_sz_accept = 0
var/list/nt_w3_ctx_log = list()
var/nt_w3_ctx_accept = 0
var/nt_w3_title_accept = 0
var/nt_w3_title_hits = 0
var/list/nt_w3_verb_log = list()
var/nt_w3_verb_accept = 0
var/nt_w3_panel_hits = 0
var/nt_w3_panel_accept = 0
var/nt_w3_pane_btn_hits = 0
var/nt_w3_pane_btn_accept = 0
var/nt_w3_stat_ticks = 0
var/nt_w3_ack_expected = null
var/nt_w3_ack_seen = 0

/mob/verb/nt_w3_ack(token as text)
	set name = "nt-w3-ack"
	set hidden = 1
	set instant = 1
	if(!usr || !usr.client || !nt_client_is_active(usr.client))
		return
	if(nt_w3_ack_expected && token == nt_w3_ack_expected)
		nt_w3_ack_seen = 1

/mob/verb/nt_w3_on_size(raw as command_text)
	set name = "nt-w3-on-size"
	set hidden = 1
	set instant = 1
	if(!nt_w3_sz_accept || !usr || !usr.client || !nt_client_is_active(usr.client))
		return
	nt_w3_sz_log += raw

/mob/verb/nt_w3_ctx_cap(raw as command_text)
	set name = "nt-w3-ctx-cap"
	set hidden = 1
	set instant = 1
	if(!nt_w3_ctx_accept || !usr || !usr.client || !nt_client_is_active(usr.client))
		return
	nt_w3_ctx_log += raw

/mob/verb/nt_w3_title_verb(raw as command_text)
	set name = "nt-w3-title-verb"
	set hidden = 1
	set instant = 1
	if(!nt_w3_title_accept || !usr || !usr.client || !nt_client_is_active(usr.client))
		return
	nt_w3_title_hits++
	winset(usr.client, "w3_self_ctrl", list("title" = raw))

/mob/verb/nt_w3_pane_btn()
	set name = "nt-w3-pane-btn"
	set hidden = 1
	set instant = 1
	if(!nt_w3_pane_btn_accept || !usr || !usr.client || !nt_client_is_active(usr.client))
		return
	nt_w3_pane_btn_hits++

/mob/proc/nt_w3_far_verb()
	set name = "nt-w3-far-verb"
	set category = "Wave3"
	set instant = 1
	if(!nt_w3_verb_accept || !usr || !usr.client || !nt_client_is_active(usr.client))
		return
	nt_w3_verb_log += "far"

/mob/proc/nt_w3_box_verb()
	set name = "nt-w3-box-verb"
	set category = "Wave3"
	set instant = 1
	if(!nt_w3_verb_accept || !usr || !usr.client || !nt_client_is_active(usr.client))
		return
	nt_w3_verb_log += "box"

/client/verb/nt_w3_panel_cmd()
	set name = "nt-w3-panel-cmd"
	set instant = 1
	if(!nt_w3_panel_accept || !nt_client_is_active(src))
		return
	nt_w3_panel_hits++

/obj/nt_w3_holder
	name = "W3Holder"

/obj/nt_w3_holder/proc/nt_w3_loc_verb()
	set name = "nt-w3-loc-verb"
	set category = "Wave3"
	set src = usr.loc
	set instant = 1
	if(!nt_w3_verb_accept || !usr || !usr.client || !nt_client_is_active(usr.client))
		return
	nt_w3_verb_log += "loc"

/obj/nt_w3_stat_obj
	name = "W3StatObj"

/obj/nt_w3_stat_obj/Stat()
	if(!usr || !usr.client || !nt_client_is_active(usr.client))
		return
	nt_w3_stat_ticks++
	if(statpanel("W3Panel"))
		stat("W3Tick", nt_w3_stat_ticks)

/proc/nt_w3_fence(client/C)
	if(!nt_client_is_active(C))
		return 0
	var/token = nt_client_next_token()
	nt_w3_ack_expected = token
	nt_w3_ack_seen = 0
	winset(C, null, list("command" = "nt-w3-ack [token]"))
	var/ticks = 0
	while(!nt_w3_ack_seen && ticks < 100 && nt_client_is_active(C))
		sleep(1)
		ticks++
	var/ok = nt_w3_ack_seen
	nt_w3_ack_expected = null
	nt_w3_ack_seen = 0
	return ok

/proc/nt_w3_all_have_prefix(list/events, prefix)
	if(!islist(events) || !events.len)
		return 0
	for(var/entry in events)
		if(!istext(entry) || findtextEx(entry, prefix) != 1)
			return 0
	return 1

/proc/nt_w3_parse_rsz_tail(raw, prefix)
	if(!istext(raw) || findtextEx(raw, prefix) != 1)
		return null
	var/tail = copytext(raw, length(prefix) + 1)
	var/list/parts = splittext(tail, ":")
	if(parts.len != 3)
		return null
	var/list/sz = nt_skin_parse_pair(parts[1], "x")
	if(!islist(sz) || sz[1] < 0 || sz[2] < 0)
		return null
	return list(sz[1], sz[2], parts[2], parts[3])

/proc/nt_w3_parse_fs_tail(raw, prefix)
	if(!istext(raw) || findtextEx(raw, prefix) != 1)
		return null
	var/tail = copytext(raw, length(prefix) + 1)
	var/list/parts = splittext(tail, ":")
	if(parts.len != 2)
		return null
	var/list/sz = nt_skin_parse_pair(parts[1], "x")
	if(!islist(sz) || sz[1] <= 0 || sz[2] <= 0)
		return null
	return list(sz[1], sz[2], parts[2])

/proc/nt_skin_wave3_register()
	test("client/skin/events/fullscreen_resize_count", /proc/test_w3_fullscreen_resize_count, 2970598)
	test("client/skin/window/statusbar", /proc/test_w3_window_statusbar, 2774669)
	test("client/skin/events/self_write", /proc/test_w3_events_self_write, 1686888)
	test("client/skin/verbs/visibility", /proc/test_w3_verbs_visibility, list(2018444, 119624))
	test("client/skin/embed/clone_context", /proc/test_w3_embed_clone_context, list(2767023, 2568663))
	test("client/skin/map/view_extent", /proc/test_w3_map_view_extent, 2592141)
	test("client/skin/window/resize_state", /proc/test_w3_window_resize_state, 113939)
	test("client/skin/visibility/hidden", /proc/test_w3_visibility_hidden, 65504)
	test("client/skin/output/hidden", /proc/test_w3_output_hidden)
	test("client/skin/child/fit", /proc/test_w3_child_fit, list(116956, 75885))
	test("client/skin/focus/info_and_tab", /proc/test_w3_focus_info_and_tab)
	test("client/skin/session/url", /proc/test_w3_session_url)
	test("client/skin/output/trim_and_menu", /proc/test_w3_output_trim_and_menu)

/proc/nt_skin_wave3_cleanup(client/C)
	nt_w3_sz_log.Cut()
	nt_w3_sz_accept = 0
	nt_w3_ctx_log.Cut()
	nt_w3_ctx_accept = 0
	nt_w3_title_accept = 0
	nt_w3_title_hits = 0
	nt_w3_verb_log.Cut()
	nt_w3_verb_accept = 0
	nt_w3_panel_hits = 0
	nt_w3_panel_accept = 0
	nt_w3_pane_btn_hits = 0
	nt_w3_pane_btn_accept = 0
	nt_w3_stat_ticks = 0
	nt_w3_ack_expected = null
	nt_w3_ack_seen = 0
	if(!nt_client_is_active(C))
		return
	if(C.mob)
		C.mob.verbs -= /mob/proc/nt_w3_far_verb
		C.mob.verbs -= /mob/proc/nt_w3_box_verb
		if(!isturf(C.mob.loc))
			C.mob.loc = locate(13, 13, 1)
		C.statobj = C.mob
		C.eye = C.mob
		C.perspective = MOB_PERSPECTIVE
	C.view = world.view
	var/list/open_wins = nt_skin_split_semi(winget(C, null, "windows"))
	for(var/win_id in list(
		"w3_fs_win", "w3_sb_norm", "w3_sb_max", "w3_self_ctrl", "w3_self_win",
		"w3_ctx_win", "w3_mwin", "w3_rsz_win", "w3_vis_win", "w3_out_win",
		"w3_nest_win", "w3_pane_mid", "w3_pane_leaf", "w3_pane_del",
		"w3_trim_win", "w3_menu_win"
	))
		if(win_id in open_wins)
			winset(C, win_id, "parent=none")
	if(winexists(C, "pane_b.w3_tab_out"))
		winset(C, "pane_b.w3_tab_out", "parent=none")

/proc/test_w3_fullscreen_resize_count()
	var/client/C = nt_client
	winclone(C, "clone_src", "w3_fs_win")
	winset(C, "w3_fs_win", "is-visible=true")
	CHECK_EQ(nt_w3_fence(C), 1)

	// Entering fullscreen suppresses intermediate resize callbacks on 516.1662+ (2970598)
	var/tok_on = nt_client_next_token()
	winset(C, "w3_fs_win", list("on-size" = "nt-w3-on-size fs_on:[tok_on]:\[\[width]]x\[\[height]]:\[\[is-fullscreen]]"))
	CHECK_EQ(nt_w3_fence(C), 1)
	nt_w3_sz_log.Cut()
	nt_w3_sz_accept = 1
	winset(C, "w3_fs_win", "is-fullscreen=true")
	CHECK_EQ(nt_w3_fence(C), 1)
	nt_w3_sz_accept = 0
	var/fs_on_count = nt_w3_sz_log.len
	var/list/p_fs_on = nt_skin_parse_pair(winget(C, "w3_fs_win", "inner-size"), "x")
	var/list/fs_on_ev = nt_w3_parse_fs_tail(nt_w3_sz_log.len >= 1 ? nt_w3_sz_log[nt_w3_sz_log.len] : "", "fs_on:[tok_on]:")
	CHECK_EQ(winget(C, "w3_fs_win", "is-fullscreen"), "true")
	CHECK_EQ(islist(p_fs_on) && p_fs_on[1] > 320 && p_fs_on[2] > 240, 1)
	CHECK_EQ(nt_w3_all_have_prefix(nt_w3_sz_log, "fs_on:[tok_on]:"), 1)
	CHECK_EQ(islist(fs_on_ev) && fs_on_ev[1] >= 320 && fs_on_ev[2] >= 240 && fs_on_ev[3] == "1", 1)
	CHECK_EQ(fs_on_count, 1)

	// Exiting fullscreen produces 1-2 resize callbacks on 516.1662+ (vs >2 on <= 516.1661)
	var/tok_off = nt_client_next_token()
	winset(C, "w3_fs_win", list("on-size" = "nt-w3-on-size fs_off:[tok_off]:\[\[width]]x\[\[height]]:\[\[is-fullscreen]]"))
	CHECK_EQ(nt_w3_fence(C), 1)
	nt_w3_sz_log.Cut()
	nt_w3_sz_accept = 1
	winset(C, "w3_fs_win", "is-fullscreen=false")
	CHECK_EQ(nt_w3_fence(C), 1)
	nt_w3_sz_accept = 0
	var/fs_off_count = nt_w3_sz_log.len
	var/fs_off_inner = winget(C, "w3_fs_win", "inner-size")
	var/fs_off_last = nt_w3_sz_log.len >= 1 ? nt_w3_sz_log[nt_w3_sz_log.len] : ""
	CHECK_EQ(winget(C, "w3_fs_win", "is-fullscreen"), "false")
	CHECK_EQ(nt_w3_all_have_prefix(nt_w3_sz_log, "fs_off:[tok_off]:"), 1)
	CHECK_EQ(fs_off_last, "fs_off:[tok_off]:[fs_off_inner]:0")
	CHECK_EQ(fs_off_count >= 1, 1)
	CHECK_EQ(fs_off_count <= 2, 1)
	winset(C, "w3_fs_win", "parent=none")

/proc/test_w3_window_statusbar()
	var/client/C = nt_client
	// Control: normal window with statusbar=true -> false -> true keeps anchored clone_map matched to inner-size
	winclone(C, "clone_src", "w3_sb_norm")
	winset(C, "w3_sb_norm", "statusbar=true;is-visible=true")
	CHECK_EQ(winget(C, "w3_sb_norm", "statusbar"), "true")
	var/sbn_in_on = winget(C, "w3_sb_norm", "inner-size")
	var/list/p_sbn_on = nt_skin_parse_pair(sbn_in_on, "x")
	CHECK_EQ(islist(p_sbn_on) && p_sbn_on[1] > 0 && p_sbn_on[2] > 0, 1)
	CHECK_EQ(winget(C, "w3_sb_norm.clone_map", "size"), sbn_in_on)
	winset(C, "w3_sb_norm", "statusbar=false")
	CHECK_EQ(winget(C, "w3_sb_norm", "statusbar"), "false")
	var/sbn_in_off = winget(C, "w3_sb_norm", "inner-size")
	var/list/p_sbn_off = nt_skin_parse_pair(sbn_in_off, "x")
	CHECK_EQ(islist(p_sbn_off) && p_sbn_off[1] == p_sbn_on[1] && p_sbn_off[2] > 0, 1)
	CHECK_EQ(winget(C, "w3_sb_norm.clone_map", "size"), sbn_in_off)
	winset(C, "w3_sb_norm", "statusbar=true")
	CHECK_EQ(winget(C, "w3_sb_norm", "statusbar"), "true")
	CHECK_EQ(winget(C, "w3_sb_norm", "inner-size"), sbn_in_on)
	CHECK_EQ(winget(C, "w3_sb_norm.clone_map", "size"), sbn_in_on)
	winset(C, "w3_sb_norm", "parent=none")

	// Open 2774669: maximized window toggling statusbar=false grows inner-size height while anchored clone_map keeps old extent
	winclone(C, "clone_src", "w3_sb_max")
	winset(C, "w3_sb_max", "statusbar=true;is-visible=true;is-maximized=true")
	CHECK_EQ(winget(C, "w3_sb_max", "is-maximized"), "true")
	CHECK_EQ(winget(C, "w3_sb_max", "statusbar"), "true")
	var/sbm_in_on = winget(C, "w3_sb_max", "inner-size")
	var/list/p_sbm_on = nt_skin_parse_pair(sbm_in_on, "x")
	CHECK_EQ(islist(p_sbm_on) && p_sbm_on[1] > 0 && p_sbm_on[2] > 0, 1)
	CHECK_EQ(winget(C, "w3_sb_max.clone_map", "size"), sbm_in_on)
	winset(C, "w3_sb_max", "statusbar=false")
	CHECK_EQ(winget(C, "w3_sb_max", "statusbar"), "false")
	var/sbm_in_off = winget(C, "w3_sb_max", "inner-size")
	var/sbm_map_off = winget(C, "w3_sb_max.clone_map", "size")
	var/list/p_sbm_in_off = nt_skin_parse_pair(sbm_in_off, "x")
	var/list/p_sbm_map_off = nt_skin_parse_pair(sbm_map_off, "x")
	CHECK_EQ(islist(p_sbm_in_off) && p_sbm_in_off[1] == p_sbm_on[1] && p_sbm_in_off[2] > p_sbm_on[2], 1)
	CHECK_EQ(islist(p_sbm_map_off) && p_sbm_map_off[1] == p_sbm_on[1] && p_sbm_map_off[2] > 0, 1)
	var/sbm_map_state = (islist(p_sbm_map_off) && islist(p_sbm_in_off) && islist(p_sbm_on)) \
		? (p_sbm_map_off[2] == p_sbm_in_off[2] ? "resized" : (p_sbm_map_off[2] == p_sbm_on[2] ? "old_extent" : "unexpected:[sbm_map_off]")) \
		: "unparsed"
	CHECK_EQ(sbm_map_state, "resized")
	winset(C, "w3_sb_max", "statusbar=true")
	CHECK_EQ(winget(C, "w3_sb_max", "statusbar"), "true")
	CHECK_EQ(winget(C, "w3_sb_max", "inner-size"), sbm_in_on)
	CHECK_EQ(winget(C, "w3_sb_max.clone_map", "size"), sbm_in_on)
	winset(C, "w3_sb_max", "parent=none")

/proc/test_w3_events_self_write()
	var/client/C = nt_client
	// Control: server verb invoked from on-size during an explicit deterministic resize updates the window's own title cleanly
	winclone(C, "clone_src", "w3_self_ctrl")
	var/ctrl_cmd = "nt-w3-title-verb verb-resized"
	winset(C, "w3_self_ctrl", list("on-size" = ctrl_cmd, "is-visible" = "true"))
	CHECK_EQ(nt_w3_fence(C), 1)
	CHECK_EQ(winget(C, "w3_self_ctrl", "on-size"), ctrl_cmd)
	CHECK_EQ(winget(C, "w3_self_ctrl", "title"), "Clone Source")
	var/ctrl_in_before = winget(C, "w3_self_ctrl", "inner-size")
	nt_w3_title_hits = 0
	nt_w3_title_accept = 1
	winset(C, "w3_self_ctrl", "size=360x220")
	CHECK_EQ(nt_w3_fence(C), 1)
	nt_w3_title_accept = 0
	var/ctrl_in_after = winget(C, "w3_self_ctrl", "inner-size")
	CHECK_EQ(ctrl_in_after, "360x220")
	CHECK_EQ(ctrl_in_after != ctrl_in_before, 1)
	CHECK_EQ(nt_w3_title_hits >= 1, 1)
	CHECK_EQ(winget(C, "w3_self_ctrl", "title"), "verb-resized")
	winset(C, "w3_self_ctrl", "parent=none")

	// Open 1686888: identical .winset command works standalone, then runs inside on-size during an explicit deterministic resize
	winclone(C, "clone_src", "w3_self_win")
	var/self_cmd = ".winset \"w3_self_win.title=self-resized\""
	winset(C, "w3_self_win", "is-visible=true")
	CHECK_EQ(nt_w3_fence(C), 1)
	CHECK_EQ(winget(C, "w3_self_win", "title"), "Clone Source")

	// Standalone control: exact same command updates w3_self_win.title cleanly
	winset(C, null, list("command" = self_cmd))
	CHECK_EQ(nt_w3_fence(C), 1)
	CHECK_EQ(winget(C, "w3_self_win", "title"), "self-resized")
	winset(C, "w3_self_win", list("title" = "Clone Source"))
	CHECK_EQ(winget(C, "w3_self_win", "title"), "Clone Source")

	// Install exact self_cmd on w3_self_win.on-size and add an anchored witness child confirming the resize event fires
	var/tok_obs = nt_client_next_token()
	winset(C, "w3_self_obs", list(
		"type" = "label",
		"parent" = "w3_self_win",
		"pos" = "0,0",
		"size" = "320x240",
		"anchor1" = "0,0",
		"anchor2" = "100,100",
		"on-size" = "nt-w3-on-size self_obs:[tok_obs]:\[\[width]]x\[\[height]]"
	))
	winset(C, "w3_self_win", list("on-size" = self_cmd))
	CHECK_EQ(nt_w3_fence(C), 1)
	CHECK_EQ(winget(C, "w3_self_win", "on-size"), self_cmd)
	var/self_in_before = winget(C, "w3_self_win", "inner-size")
	nt_w3_sz_log.Cut()
	nt_w3_sz_accept = 1
	winset(C, "w3_self_win", "size=360x220")
	CHECK_EQ(nt_w3_fence(C), 1)
	nt_w3_sz_accept = 0
	var/self_in_after = winget(C, "w3_self_win", "inner-size")
	var/self_obs_last = nt_w3_sz_log.len >= 1 ? nt_w3_sz_log[nt_w3_sz_log.len] : ""
	CHECK_EQ(self_in_after, "360x220")
	CHECK_EQ(self_in_after != self_in_before, 1)
	CHECK_EQ(nt_w3_all_have_prefix(nt_w3_sz_log, "self_obs:[tok_obs]:"), 1)
	CHECK_EQ(self_obs_last, "self_obs:[tok_obs]:360x220")
	CHECK_EQ(winget(C, "w3_self_win", "title"), "self-resized")
	winset(C, "w3_self_win", "parent=none")

/proc/test_w3_verbs_visibility()
	var/client/C = nt_client
	var/turf/orig_loc = C.mob.loc
	C.mob.loc = locate(20, 20, 1)
	sleep(2)
	CHECK_EQ(nt_w3_fence(C), 1)

	// 2018444 near control: adding a verb while client.eye is within 2 tiles dispatches cleanly
	nt_w3_verb_log.Cut()
	nt_w3_verb_accept = 1
	C.perspective = EYE_PERSPECTIVE
	C.eye = locate(19, 19, 1)
	CHECK_EQ(get_dist(C.mob, C.eye) <= 2, 1)
	sleep(2)
	CHECK_EQ(nt_w3_fence(C), 1)
	C.mob.verbs += /mob/proc/nt_w3_far_verb
	sleep(2)
	CHECK_EQ(nt_w3_fence(C), 1)
	winset(C, null, list("command" = "nt-w3-far-verb"))
	CHECK_EQ(nt_w3_fence(C), 1)
	var/list/near_log = nt_w3_verb_log.Copy()
	CHECK_EQ("far" in near_log, 1)
	C.mob.verbs -= /mob/proc/nt_w3_far_verb
	sleep(2)
	CHECK_EQ(nt_w3_fence(C), 1)

	// Open 2018444: adding a verb while client.eye is strictly beyond 12 tiles with EYE_PERSPECTIVE
	nt_w3_verb_log.Cut()
	C.eye = locate(1, 1, 1)
	CHECK_EQ(get_dist(C.mob, C.eye) > 12, 1)
	sleep(2)
	CHECK_EQ(nt_w3_fence(C), 1)
	C.mob.verbs += /mob/proc/nt_w3_far_verb
	sleep(2)
	CHECK_EQ(nt_w3_fence(C), 1)
	winset(C, null, list("command" = "nt-w3-far-verb"))
	CHECK_EQ(nt_w3_fence(C), 1)
	var/list/far_log = nt_w3_verb_log.Copy()
	CHECK_EQ("far" in far_log, 1)
	C.mob.verbs -= /mob/proc/nt_w3_far_verb
	C.eye = C.mob
	C.perspective = MOB_PERSPECTIVE
	C.mob.loc = orig_loc

	// Nested /obj container setup for src=usr.loc control and Deferred 119624
	var/turf/home_t = C.mob.loc
	var/obj/nt_w3_holder/outer_box = nt_track(new /obj/nt_w3_holder(home_t))
	var/obj/nt_w3_holder/inner_box = nt_track(new /obj/nt_w3_holder(outer_box))
	C.mob.loc = inner_box
	sleep(3)
	CHECK_EQ(nt_w3_fence(C), 1)

	// Control: src=usr.loc verb added to nested container dispatches while inside and stops after removal
	nt_w3_verb_log.Cut()
	inner_box.verbs += /obj/nt_w3_holder/proc/nt_w3_loc_verb
	sleep(3)
	CHECK_EQ(nt_w3_fence(C), 1)
	winset(C, null, list("command" = "nt-w3-loc-verb"))
	CHECK_EQ(nt_w3_fence(C), 1)
	CHECK_EQ("loc" in nt_w3_verb_log, 1)
	inner_box.verbs -= /obj/nt_w3_holder/proc/nt_w3_loc_verb
	sleep(3)
	CHECK_EQ(nt_w3_fence(C), 1)
	nt_w3_verb_log.Cut()
	winset(C, null, list("command" = "nt-w3-loc-verb"))
	CHECK_EQ(nt_w3_fence(C), 1)
	CHECK_EQ("loc" in nt_w3_verb_log, 0)

	// Deferred 119624: mob verb added while inside container fails to dispatch until mob exits container
	nt_w3_verb_log.Cut()
	C.mob.verbs += /mob/proc/nt_w3_box_verb
	sleep(3)
	CHECK_EQ(nt_w3_fence(C), 1)
	winset(C, null, list("command" = "nt-w3-box-verb"))
	CHECK_EQ(nt_w3_fence(C), 1)
	var/list/in_box_log = nt_w3_verb_log.Copy()
	CHECK_EQ("box" in in_box_log, 1)

	// Passing control: exiting container makes the already-added mob verb immediately callable
	nt_w3_verb_log.Cut()
	C.mob.loc = home_t
	sleep(3)
	CHECK_EQ(nt_w3_fence(C), 1)
	winset(C, null, list("command" = "nt-w3-box-verb"))
	CHECK_EQ(nt_w3_fence(C), 1)
	nt_w3_verb_accept = 0
	CHECK_EQ("box" in nt_w3_verb_log, 1)
	C.mob.verbs -= /mob/proc/nt_w3_box_verb

/proc/test_w3_embed_clone_context()
	var/client/C = nt_client
	// 2767023 & 2568663: child command resolves [[parent.id]], [[parent.size]], and [[parent.clone_input.text]] for clone
	winset(C, "clone_src.clone_input", list("text" = "orig-val"))
	winclone(C, "clone_src", "w3_ctx_win")
	winset(C, "w3_ctx_win.clone_input", list("text" = "clone-val"))
	CHECK_EQ(winget(C, "clone_src.clone_input", "text"), "orig-val")
	CHECK_EQ(winget(C, "w3_ctx_win.clone_input", "text"), "clone-val")
	winset(C, "w3_ctx_lbl", list(
		"type" = "label",
		"parent" = "w3_ctx_win",
		"pos" = "0,0",
		"size" = "320x240",
		"anchor1" = "0,0",
		"anchor2" = "100,100",
		"on-size" = "nt-w3-ctx-cap pid=\[\[parent.id]] psz=\[\[parent.size]] txt=\[\[parent.clone_input.text]]"
	))
	winset(C, "w3_ctx_win", "is-visible=true")
	CHECK_EQ(nt_w3_fence(C), 1)

	nt_w3_ctx_log.Cut()
	nt_w3_ctx_accept = 1
	winset(C, "w3_ctx_win", "size=360x220")
	CHECK_EQ(nt_w3_fence(C), 1)
	nt_w3_ctx_accept = 0
	CHECK_EQ(nt_w3_ctx_log.len >= 1, 1)
	var/ctx_last = nt_w3_ctx_log.len >= 1 ? nt_w3_ctx_log[nt_w3_ctx_log.len] : ""
	CHECK_EQ(ctx_last, "pid=\"w3_ctx_win\" psz=360 220 txt=\"clone-val\"")
	winset(C, "w3_ctx_win", "parent=none")

/proc/test_w3_map_view_extent()
	var/client/C = nt_client
	// 2592141: clipped 120x120 MAP viewport still reports full zoomed view-size
	winclone(C, "clone_src", "w3_mwin")
	winset(C, "w3_mwin", "size=120x120;is-visible=true")
	winset(C, "w3_mwin.clone_map", "size=120x120;icon-size=32;zoom=1;zoom-mode=normal")
	CHECK_EQ(winget(C, "w3_mwin.clone_map", "size"), "120x120")
	CHECK_EQ(winget(C, "w3_mwin.clone_map", "zoom"), "1")
	CHECK_EQ(winget(C, "w3_mwin.clone_map", "view-size"), "352x352")
	winset(C, "w3_mwin.clone_map", "zoom=2")
	CHECK_EQ(winget(C, "w3_mwin.clone_map", "size"), "120x120")
	CHECK_EQ(winget(C, "w3_mwin.clone_map", "zoom"), "2")
	CHECK_EQ(winget(C, "w3_mwin.clone_map", "view-size"), "704x704")
	winset(C, "w3_mwin", "parent=none")

	// Default main_map view-size tracks client.view and zoom changes proportionally
	winset(C, "main_map", "icon-size=32;zoom=1;zoom-mode=normal")
	var/list/v5 = nt_skin_parse_pair(winget(C, "main_map", "view-size"), "x")
	CHECK_EQ(islist(v5) && v5[1] > 0 && v5[1] == v5[2], 1)
	C.view = 3
	CHECK_EQ(nt_w3_fence(C), 1)
	var/list/v3_z1 = nt_skin_parse_pair(winget(C, "main_map", "view-size"), "x")
	CHECK_EQ(islist(v3_z1) && v3_z1[1] * 11 == v5[1] * 7 && v3_z1[1] == v3_z1[2], 1)
	winset(C, "main_map", "zoom=2")
	var/list/v3_z2 = nt_skin_parse_pair(winget(C, "main_map", "view-size"), "x")
	CHECK_EQ(islist(v3_z2) && v3_z2[1] == v3_z1[1] * 2 && v3_z2[2] == v3_z1[2] * 2, 1)
	C.view = world.view
	CHECK_EQ(nt_w3_fence(C), 1)

/proc/test_w3_window_resize_state()
	var/client/C = nt_client
	// 113939: phase-tagged on-size fires on minimize and restore with matching callback state and payload,
	// paired with a maximize control (no reliance on direct size= writes)
	winclone(C, "clone_src", "w3_rsz_win")
	winset(C, "w3_rsz_win", "size=400x300;is-visible=true")
	CHECK_EQ(nt_w3_fence(C), 1)
	CHECK_EQ(winget(C, "w3_rsz_win", "inner-size"), "400x300")
	CHECK_EQ(winget(C, "w3_rsz_win", "is-minimized"), "false")
	CHECK_EQ(winget(C, "w3_rsz_win", "is-maximized"), "false")

	// Minimize phase (113939)
	var/tok_min = nt_client_next_token()
	winset(C, "w3_rsz_win", list("on-size" = "nt-w3-on-size min:[tok_min]:\[\[width]]x\[\[height]]:\[\[is-minimized]]:\[\[is-maximized]]"))
	CHECK_EQ(nt_w3_fence(C), 1)
	nt_w3_sz_log.Cut()
	nt_w3_sz_accept = 1
	winset(C, "w3_rsz_win", "is-minimized=true")
	CHECK_EQ(nt_w3_fence(C), 1)
	nt_w3_sz_accept = 0
	CHECK_EQ(winget(C, "w3_rsz_win", "is-minimized"), "true")
	CHECK_EQ(winget(C, "w3_rsz_win", "is-maximized"), "false")
	CHECK_EQ(nt_w3_all_have_prefix(nt_w3_sz_log, "min:[tok_min]:"), 1)
	var/list/min_ev = nt_w3_parse_rsz_tail(nt_w3_sz_log.len >= 1 ? nt_w3_sz_log[nt_w3_sz_log.len] : "", "min:[tok_min]:")
	CHECK_EQ(islist(min_ev) && min_ev[3] == "1" && min_ev[4] == "0", 1)

	// Restore phase (113939)
	var/tok_rst = nt_client_next_token()
	winset(C, "w3_rsz_win", list("on-size" = "nt-w3-on-size rst:[tok_rst]:\[\[width]]x\[\[height]]:\[\[is-minimized]]:\[\[is-maximized]]"))
	CHECK_EQ(nt_w3_fence(C), 1)
	nt_w3_sz_log.Cut()
	nt_w3_sz_accept = 1
	winset(C, "w3_rsz_win", "is-minimized=false")
	CHECK_EQ(nt_w3_fence(C), 1)
	nt_w3_sz_accept = 0
	var/rst_last = nt_w3_sz_log.len >= 1 ? nt_w3_sz_log[nt_w3_sz_log.len] : ""
	CHECK_EQ(winget(C, "w3_rsz_win", "is-minimized"), "false")
	CHECK_EQ(winget(C, "w3_rsz_win", "is-maximized"), "false")
	CHECK_EQ(winget(C, "w3_rsz_win", "inner-size"), "400x300")
	CHECK_EQ(nt_w3_all_have_prefix(nt_w3_sz_log, "rst:[tok_rst]:"), 1)
	CHECK_EQ(rst_last, "rst:[tok_rst]:400x300:0:0")

	// Maximize control
	var/tok_max = nt_client_next_token()
	winset(C, "w3_rsz_win", list("on-size" = "nt-w3-on-size max:[tok_max]:\[\[width]]x\[\[height]]:\[\[is-minimized]]:\[\[is-maximized]]"))
	CHECK_EQ(nt_w3_fence(C), 1)
	nt_w3_sz_log.Cut()
	nt_w3_sz_accept = 1
	winset(C, "w3_rsz_win", "is-maximized=true")
	CHECK_EQ(nt_w3_fence(C), 1)
	nt_w3_sz_accept = 0
	var/rsz_max_in = winget(C, "w3_rsz_win", "inner-size")
	var/list/p_rmax = nt_skin_parse_pair(rsz_max_in, "x")
	var/list/max_ev = nt_w3_parse_rsz_tail(nt_w3_sz_log.len >= 1 ? nt_w3_sz_log[nt_w3_sz_log.len] : "", "max:[tok_max]:")
	CHECK_EQ(winget(C, "w3_rsz_win", "is-maximized"), "true")
	CHECK_EQ(winget(C, "w3_rsz_win", "is-minimized"), "false")
	CHECK_EQ(islist(p_rmax) && p_rmax[1] > 400 && p_rmax[2] > 300, 1)
	CHECK_EQ(nt_w3_all_have_prefix(nt_w3_sz_log, "max:[tok_max]:"), 1)
	CHECK_EQ(islist(max_ev) && max_ev[1] >= 400 && max_ev[2] >= 300 && max_ev[3] == "0" && max_ev[4] == "1", 1)
	winset(C, "w3_rsz_win", "parent=none")

/proc/test_w3_visibility_hidden()
	var/client/C = nt_client
	winclone(C, "clone_src", "w3_vis_win")
	winset(C, "w3_vis_win", "is-visible=true")

	// Control: disabling a hidden label preserves its is-visible=false property
	winset(C, "w3_vis_win.clone_label", "is-visible=false")
	CHECK_EQ(winget(C, "w3_vis_win.clone_label", "is-visible"), "false")
	winset(C, "w3_vis_win.clone_label", "is-disabled=true")
	CHECK_EQ(winget(C, "w3_vis_win.clone_label", "is-disabled"), "true")
	CHECK_EQ(winget(C, "w3_vis_win.clone_label", "is-visible"), "false")

	// 65504: hiding a focused input via is-visible=false and via winshow(..., 0) hides it and drops focus
	winset(C, "w3_vis_win.clone_input", "focus=true")
	CHECK_EQ(winget(C, null, "focus"), "w3_vis_win.clone_input")
	winset(C, "w3_vis_win.clone_input", "is-visible=false")
	CHECK_EQ(winget(C, "w3_vis_win.clone_input", "is-visible"), "false")
	CHECK_EQ(winget(C, null, "focus") != "w3_vis_win.clone_input", 1)

	winshow(C, "w3_vis_win.clone_input", 1)
	winset(C, "w3_vis_win.clone_input", "focus=true")
	CHECK_EQ(winget(C, null, "focus"), "w3_vis_win.clone_input")
	winshow(C, "w3_vis_win.clone_input", 0)
	CHECK_EQ(winget(C, "w3_vis_win.clone_input", "is-visible"), "false")
	CHECK_EQ(winget(C, null, "focus") != "w3_vis_win.clone_input", 1)
	winset(C, "w3_vis_win", "parent=none")

/proc/test_w3_output_hidden()
	var/client/C = nt_client
	// Control: writing to one of two hidden OUTPUT controls keeps both is-visible=false
	winclone(C, "clone_src", "w3_out_win")
	winset(C, "w3_out_win", "is-visible=true")
	winset(C, "w3_hout_a", "type=output;parent=w3_out_win;pos=0,0;size=100x40;is-visible=false")
	winset(C, "w3_hout_b", "type=output;parent=w3_out_win;pos=0,45;size=100x40;is-visible=false")
	CHECK_EQ(winget(C, "w3_out_win.w3_hout_a", "is-visible"), "false")
	CHECK_EQ(winget(C, "w3_out_win.w3_hout_b", "is-visible"), "false")
	C << output("hidden-line", "w3_out_win.w3_hout_a")
	CHECK_EQ(nt_w3_fence(C), 1)
	CHECK_EQ(winget(C, "w3_out_win.w3_hout_a", "is-visible"), "false")
	CHECK_EQ(winget(C, "w3_out_win.w3_hout_b", "is-visible"), "false")
	winset(C, "w3_out_win", "parent=none")

	// Control: double-clearing an OUTPUT on an inactive tab, selecting it, and appending keeps it visible
	CHECK_EQ(winget(C, "skin_tab", "current-tab"), "pane_a")
	winset(C, "w3_tab_out", "type=output;parent=pane_b;pos=0,25;size=140x40;is-visible=true")
	C << output("before-clear", "pane_b.w3_tab_out")
	C << output(null, "pane_b.w3_tab_out")
	C << output(null, "pane_b.w3_tab_out")
	winset(C, "skin_tab", "current-tab=pane_b")
	C << output("after-clear", "pane_b.w3_tab_out")
	CHECK_EQ(nt_w3_fence(C), 1)
	CHECK_EQ(winget(C, "skin_tab", "current-tab"), "pane_b")
	CHECK_EQ(winget(C, "pane_b.w3_tab_out", "is-visible"), "true")
	winset(C, "pane_b.w3_tab_out", "parent=none")

/proc/test_w3_child_fit()
	var/client/C = nt_client
	// 116956: outer window resize propagates through two nested anchored CHILD layers to a bottom-right edge control
	winclone(C, "clone_src", "w3_nest_win")
	winclone(C, "pane_a", "w3_pane_mid")
	winclone(C, "pane_b", "w3_pane_leaf")
	winset(C, "w3_nest_win", "is-visible=true")
	winset(C, "w3_ch_out", "type=child;parent=w3_nest_win;pos=0,0;size=320x240;anchor1=0,0;anchor2=100,100;left=w3_pane_mid;is-visible=true")
	winset(C, "w3_ch_in", "type=child;parent=w3_pane_mid;pos=0,0;size=320x240;anchor1=0,0;anchor2=100,100;left=w3_pane_leaf;is-visible=true")
	winset(C, "w3_ch_keep", "type=child;parent=w3_nest_win;pos=0,0;size=160x120;left=;is-visible=false")
	CHECK_EQ(winget(C, "w3_pane_mid", "size"), "320x240")
	CHECK_EQ(winget(C, "w3_pane_leaf", "size"), "320x240")
	winset(C, "w3_edge_lbl", "type=label;parent=w3_pane_leaf;pos=220,210;size=90x20;anchor1=100,100;anchor2=100,100;text=edge-sentinel;is-visible=true")
	var/list/edge_before = nt_skin_parse_pair(winget(C, "w3_pane_leaf.w3_edge_lbl", "pos"), ",")
	CHECK_EQ(islist(edge_before) && edge_before[1] > 0 && edge_before[2] > 0, 1)

	winset(C, "w3_nest_win", "size=420x300")
	CHECK_EQ(winget(C, "w3_nest_win.w3_ch_out", "size"), "420x300")
	CHECK_EQ(winget(C, "w3_pane_mid", "size"), "420x300")
	CHECK_EQ(winget(C, "w3_pane_mid.w3_ch_in", "size"), "420x300")
	CHECK_EQ(winget(C, "w3_pane_leaf", "size"), "420x300")
	var/list/edge_after = nt_skin_parse_pair(winget(C, "w3_pane_leaf.w3_edge_lbl", "pos"), ",")
	CHECK_EQ(islist(edge_after) && edge_after[1] == edge_before[1] + 100 && edge_after[2] == edge_before[2] + 60, 1)

	// Controls: non-scrollable pane ignores runtime pos/size overrides inside CHILD, and hidden CHILD stays hidden
	winset(C, "w3_pane_mid", "pos=50,50;size=50x50")
	CHECK_EQ(winget(C, "w3_pane_mid", "size"), "420x300")
	CHECK_EQ(winget(C, "w3_pane_mid", "pos"), "0,0")
	CHECK_EQ(winget(C, "w3_nest_win.w3_ch_keep", "is-visible"), "false")

	// Control: moving w3_pane_mid out before deleting w3_ch_out keeps it alive
	winset(C, "w3_nest_win.w3_ch_out", "left=")
	winset(C, "w3_nest_win.w3_ch_out", "parent=none")
	CHECK_EQ(winexists(C, "w3_nest_win.w3_ch_out"), "")
	CHECK_EQ(winexists(C, "w3_pane_mid"), "MAIN")
	winset(C, "w3_pane_mid.w3_ch_in", "left=")
	winset(C, "w3_pane_mid", "parent=none")
	winset(C, "w3_pane_leaf", "parent=none")

	// 75885: deleting a CHILD while its pane is STILL attached leaves the pane alive, reattachable, focusable, and clickable
	winclone(C, "pane_dock", "w3_pane_del")
	winset(C, "w3_pane_del.pane_dock_btn", list("command" = "nt-w3-pane-btn"))
	winset(C, "w3_ch_del", "type=child;parent=w3_nest_win;pos=0,0;size=160x120;left=w3_pane_del;is-visible=true")
	CHECK_EQ(winget(C, "w3_nest_win.w3_ch_del", "left"), "w3_pane_del")
	CHECK_EQ(winexists(C, "w3_pane_del"), "MAIN")
	winset(C, "w3_nest_win.w3_ch_del", "parent=none")
	CHECK_EQ(winexists(C, "w3_nest_win.w3_ch_del"), "")
	CHECK_EQ(winexists(C, "w3_pane_del"), "MAIN")
	CHECK_EQ(winexists(C, "w3_pane_del.pane_dock_btn"), "BUTTON")

	winset(C, "w3_nest_win.w3_ch_keep", "left=w3_pane_del;is-visible=true")
	CHECK_EQ(winget(C, "w3_nest_win.w3_ch_keep", "left"), "w3_pane_del")
	CHECK_EQ(winget(C, "w3_pane_del", "is-visible"), "true")
	CHECK_EQ(winget(C, "w3_pane_del", "size"), "160x120")
	CHECK_EQ(winget(C, "w3_pane_del.pane_dock_btn", "is-visible"), "true")
	winset(C, "w3_pane_del.pane_dock_btn", "focus=true")
	CHECK_EQ(winget(C, null, "focus"), "w3_pane_del.pane_dock_btn")
	nt_w3_pane_btn_hits = 0
	nt_w3_pane_btn_accept = 1
	winset(C, null, list("command" = winget(C, "w3_pane_del.pane_dock_btn", "command")))
	CHECK_EQ(nt_w3_fence(C), 1)
	nt_w3_pane_btn_accept = 0
	CHECK_EQ(nt_w3_pane_btn_hits, 1)
	winset(C, "w3_nest_win.w3_ch_keep", "left=")
	winset(C, "w3_pane_del", "parent=none")
	winset(C, "w3_nest_win", "parent=none")

/proc/test_w3_focus_info_and_tab()
	var/client/C = nt_client
	// Control: global focus resolves INFO and TAB controls alongside INPUT control
	winset(C, "default.skin_input", "focus=true")
	CHECK_EQ(winget(C, null, "focus"), "default.skin_input")
	CHECK_EQ(winget(C, "default.skin_input", "focus"), "true")

	winset(C, "default.skin_info", "focus=true")
	CHECK_EQ(winget(C, null, "focus"), "default.skin_info")
	CHECK_EQ(winget(C, "default.skin_info", "focus"), "true")
	CHECK_EQ(winget(C, "default.skin_input", "focus"), "false")

	winset(C, "default.skin_tab", "focus=true")
	CHECK_EQ(winget(C, null, "focus"), "default.skin_tab")
	CHECK_EQ(winget(C, "default.skin_tab", "focus"), "true")
	CHECK_EQ(winget(C, "default.skin_info", "focus"), "false")

/proc/test_w3_session_url()
	var/client/C = nt_client
	// Control: connected client winget(null, "url") reports the live Dream Daemon port
	var/u = winget(C, null, "url")
	CHECK_EQ(istext(u), 1)
	CHECK_EQ(u, "127.0.0.1:[world.port]")
	CHECK_EQ(world.port > 0, 1)

/proc/test_w3_output_trim_and_menu()
	var/client/C = nt_client
	// Control: small max-lines OUTPUT stays configured and responsive under burst output
	winclone(C, "clone_src", "w3_trim_win")
	winset(C, "w3_trim_win", "is-visible=true")
	winset(C, "w3_trim_out", "type=output;parent=w3_trim_win;pos=0,0;size=200x80;max-lines=5;is-visible=true")
	for(var/i = 1 to 40)
		C << output("trim-line-[i]", "w3_trim_win.w3_trim_out")
	CHECK_EQ(nt_w3_fence(C), 1)
	CHECK_EQ(winget(C, "w3_trim_win.w3_trim_out", "max-lines"), "5")
	winset(C, "w3_trim_win", "parent=none")

	// Control: maximized window with menu keeps menu attached after titlebar=false
	winclone(C, "clone_src", "w3_menu_win")
	winset(C, "w3_menu_win", "menu=menu;is-visible=true;is-maximized=true")
	CHECK_EQ(winget(C, "w3_menu_win", "menu"), "menu")
	CHECK_EQ(winget(C, "w3_menu_win", "is-maximized"), "true")
	winset(C, "w3_menu_win", "titlebar=false")
	CHECK_EQ(winget(C, "w3_menu_win", "titlebar"), "false")
	CHECK_EQ(winget(C, "w3_menu_win", "menu"), "menu")
	CHECK_EQ(winget(C, "w3_menu_win", "is-maximized"), "true")
	CHECK_EQ(winexists(C, "menu"), "MENU")
	winset(C, "w3_menu_win", "parent=none")

	// Control: transitioning from active Stat() panels back to verb-only keeps visible verb callable
	var/obj/nt_w3_stat_obj/S = nt_track(new /obj/nt_w3_stat_obj())
	nt_w3_stat_ticks = 0
	C.statobj = S
	var/ticks = 0
	while(nt_w3_stat_ticks < 2 && ticks < 60 && nt_client_is_active(C))
		sleep(1)
		ticks++
	CHECK_EQ(nt_w3_stat_ticks >= 2, 1)
	C.statobj = C.mob
	CHECK_EQ(nt_w3_fence(C), 1)
	nt_w3_panel_hits = 0
	nt_w3_panel_accept = 1
	winset(C, null, list("command" = "nt-w3-panel-cmd"))
	CHECK_EQ(nt_w3_fence(C), 1)
	nt_w3_panel_accept = 0
	CHECK_EQ(nt_w3_panel_hits, 1)
