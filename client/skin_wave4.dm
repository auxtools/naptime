// Additive Skin Wave 4 module (13 cases, 3 forum reports + 10 proactive control cases).
// Designed to be #include'd into client/skin.dme alongside proactive_skin.dm and skin_wave3.dm:
//   - nt_skin_wave4_register() called once from /proc/nt_client_register()
//   - nt_skin_wave4_cleanup(C) called once from /proc/nt_client_reset_skin(client/C)
//   - No known_failures(id) branches required on 515.1637-516.1693.

var/nt_w4_ack_expected = null
var/nt_w4_ack_seen = 0
var/nt_w4_nl_hits = 0
var/nt_w4_nl_accept = 0
var/nt_w4_tr_hits = 0
var/nt_w4_tr_accept = 0
var/nt_w4_stat_ticks = 0
var/nt_w4_stat_html_rows = 0
var/nt_w4_stat_mode = 0

/mob/verb/nt_w4_ack(token as text)
	set name = "nt-w4-ack"
	set hidden = 1
	set instant = 1
	if(!usr || !usr.client || !nt_client_is_active(usr.client))
		return
	if(nt_w4_ack_expected && token == nt_w4_ack_expected)
		nt_w4_ack_seen = 1

/mob/proc/nt_w4_nl_verb()
	set name = "nt-w4-nl-verb"
	set category = "Wave4"
	set desc = "Line one\n\nLine two\n\nLine three"
	set instant = 1
	if(!nt_w4_nl_accept || !usr || !usr.client || !nt_client_is_active(usr.client))
		return
	nt_w4_nl_hits++

/mob/verb/nt_w4_tr_ping()
	set name = "nt-w4-tr-ping"
	set hidden = 1
	set instant = 1
	if(!nt_w4_tr_accept || !usr || !usr.client || !nt_client_is_active(usr.client))
		return
	nt_w4_tr_hits++

/obj/nt_w4_cell_obj
	name = "W4CellObj"

/obj/nt_w4_stat_obj
	name = "W4StatObj"

/obj/nt_w4_stat_obj/Stat()
	if(!usr || !usr.client || !nt_client_is_active(usr.client))
		return
	nt_w4_stat_ticks++
	if(nt_w4_stat_mode == 1)
		if(statpanel("W4HtmlPanel"))
			stat("Markup", "<b>bold-stat</b>")
			nt_w4_stat_html_rows++
	else if(nt_w4_stat_mode == 2)
		for(var/nm in list(
			"Long Stat Panel One", "Long Stat Panel Two", "Long Stat Panel Three",
			"Long Stat Panel Four", "Long Stat Panel Five", "Long Stat Panel Six"
		))
			if(statpanel(nm))
				stat("Tick", nt_w4_stat_ticks)

/proc/nt_w4_fence(client/C)
	if(!nt_client_is_active(C))
		return 0
	var/token = nt_client_next_token()
	nt_w4_ack_expected = token
	nt_w4_ack_seen = 0
	winset(C, null, list("command" = "nt-w4-ack [token]"))
	var/ticks = 0
	while(!nt_w4_ack_seen && ticks < 100 && nt_client_is_active(C))
		sleep(1)
		ticks++
	var/ok = nt_w4_ack_seen
	nt_w4_ack_expected = null
	nt_w4_ack_seen = 0
	return ok

/proc/nt_w4_stray_clones(client/C)
	var/list/open_wins = nt_skin_split_semi(winget(C, null, "windows"))
	var/list/stray = list()
	for(var/win_id in list(
		"w4_sp_win", "w4_out_win", "w4_title_win", "w4_css_win",
		"w4_scr_win", "w4_scr_pane", "w4_tr_win", "w4_plain_win",
		"w4_big_win", "w4_lbl_win", "w4_sec_win", "w4_pop_win",
		"w4_grid_win", "w4_bar_win", "w4_prof_win"
	))
		if(win_id in open_wins)
			stray += win_id
	return jointext(stray, ";")

/proc/nt_skin_wave4_register()
	test("client/skin/child/splitter_color", /proc/test_w4_child_splitter_color, 2156860)
	test("client/skin/output/input_command", /proc/test_w4_output_input_command)
	test("client/skin/info/allow_html_toggle", /proc/test_w4_info_allow_html_toggle)
	test("client/skin/window/title_override", /proc/test_w4_window_title_override, 1946158)
	test("client/skin/output/long_css_class", /proc/test_w4_output_long_css_class, 92672)
	test("client/skin/verbs/double_newline_desc", /proc/test_w4_verbs_double_newline_desc)
	test("client/skin/pane/scrollable_pos", /proc/test_w4_pane_scrollable_pos)
	test("client/skin/window/transparent_color", /proc/test_w4_window_transparent_color)
	test("client/skin/window/oversized_fit", /proc/test_w4_window_oversized_fit)
	test("client/skin/label/multiline_props", /proc/test_w4_label_multiline_props)
	test("client/skin/window/secondary_popup", /proc/test_w4_window_secondary_popup)
	test("client/skin/grid/autosize_and_resize", /proc/test_w4_grid_autosize_and_resize)
	test("client/skin/info/multirow_and_slider_profile", /proc/test_w4_info_multirow_and_slider_profile)

/proc/nt_skin_wave4_cleanup(client/C)
	nt_w4_ack_expected = null
	nt_w4_ack_seen = 0
	nt_w4_nl_hits = 0
	nt_w4_nl_accept = 0
	nt_w4_tr_hits = 0
	nt_w4_tr_accept = 0
	nt_w4_stat_ticks = 0
	nt_w4_stat_html_rows = 0
	nt_w4_stat_mode = 0
	if(!nt_client_is_active(C))
		return
	if(C.mob)
		C.mob.verbs -= /mob/proc/nt_w4_nl_verb
		C.statobj = C.mob
	C.control_freak = 0
	if(world.name != "naptime_skin")
		world.name = "naptime_skin"
	var/list/open_wins = nt_skin_split_semi(winget(C, null, "windows"))
	if("w4_scr_win" in open_wins && winexists(C, "w4_scr_win.w4_scr_ch"))
		winset(C, "w4_scr_win.w4_scr_ch", "left=")
	if("w4_sp_win" in open_wins && winexists(C, "w4_sp_win.w4_sp_ch"))
		winset(C, "w4_sp_win.w4_sp_ch", "left=;right=")
	for(var/win_id in list(
		"w4_scr_pane", "w4_sp_win", "w4_out_win", "w4_title_win", "w4_css_win",
		"w4_scr_win", "w4_tr_win", "w4_plain_win",
		"w4_big_win", "w4_lbl_win", "w4_sec_win", "w4_pop_win",
		"w4_grid_win", "w4_bar_win", "w4_prof_win"
	))
		if(win_id in open_wins)
			winset(C, win_id, "is-visible=false;parent=none")

/proc/test_w4_child_splitter_color()
	var/client/C = nt_client
	// 2156860: moving divider away from initial configured splitter percentage and recoloring preserves splitter and both pane widths
	winclone(C, "clone_src", "w4_sp_win")
	winset(C, "w4_sp_win", "is-visible=true")
	winset(C, "w4_sp_ch", "type=child;parent=w4_sp_win;pos=0,0;size=300x200;is-vert=true;left=pane_a;right=pane_b;splitter=50")
	CHECK_EQ(winget(C, "w4_sp_win.w4_sp_ch", "is-vert"), "true")
	CHECK_EQ(winget(C, "w4_sp_win.w4_sp_ch", "splitter"), "50")
	var/list/pa_50 = nt_skin_parse_pair(winget(C, "pane_a", "size"), "x")
	var/list/pb_50 = nt_skin_parse_pair(winget(C, "pane_b", "size"), "x")
	CHECK_EQ(islist(pa_50) && islist(pb_50) && pa_50[1] > 0 && pb_50[1] > 0, 1)

	// Move divider away from initial 50% to 25%, verify pane widths, then recolor splitter
	winset(C, "w4_sp_win.w4_sp_ch", "splitter=25")
	CHECK_EQ(winget(C, "w4_sp_win.w4_sp_ch", "splitter"), "25")
	var/list/pa_25 = nt_skin_parse_pair(winget(C, "pane_a", "size"), "x")
	var/list/pb_25 = nt_skin_parse_pair(winget(C, "pane_b", "size"), "x")
	CHECK_EQ(islist(pa_25) && islist(pb_25) && pa_25[1] > 0 && pb_25[1] > 0 && pa_25[1] < pb_25[1], 1)

	winset(C, "w4_sp_win.w4_sp_ch", "background-color=#336699")
	CHECK_EQ(winget(C, "w4_sp_win.w4_sp_ch", "background-color"), "#336699")
	CHECK_EQ(winget(C, "w4_sp_win.w4_sp_ch", "splitter"), "25")
	var/list/pa_25c = nt_skin_parse_pair(winget(C, "pane_a", "size"), "x")
	var/list/pb_25c = nt_skin_parse_pair(winget(C, "pane_b", "size"), "x")
	CHECK_EQ(islist(pa_25c) && islist(pb_25c) && pa_25c[1] == pa_25[1] && pb_25c[1] == pb_25[1], 1)

	// Move divider to 75%, verify flipped pane widths, then recolor again
	winset(C, "w4_sp_win.w4_sp_ch", "splitter=75")
	CHECK_EQ(winget(C, "w4_sp_win.w4_sp_ch", "splitter"), "75")
	var/list/pa_75 = nt_skin_parse_pair(winget(C, "pane_a", "size"), "x")
	var/list/pb_75 = nt_skin_parse_pair(winget(C, "pane_b", "size"), "x")
	CHECK_EQ(islist(pa_75) && islist(pb_75) && pa_75[1] > 0 && pb_75[1] > 0 && pa_75[1] > pb_75[1], 1)

	winset(C, "w4_sp_win.w4_sp_ch", "background-color=#996633")
	CHECK_EQ(winget(C, "w4_sp_win.w4_sp_ch", "background-color"), "#996633")
	CHECK_EQ(winget(C, "w4_sp_win.w4_sp_ch", "splitter"), "75")
	var/list/pa_75c = nt_skin_parse_pair(winget(C, "pane_a", "size"), "x")
	var/list/pb_75c = nt_skin_parse_pair(winget(C, "pane_b", "size"), "x")
	CHECK_EQ(islist(pa_75c) && islist(pb_75c) && pa_75c[1] == pa_75[1] && pb_75c[1] == pb_75[1], 1)

	winset(C, "w4_sp_win.w4_sp_ch", "left=;right=")
	winset(C, "w4_sp_win", "parent=none")

/proc/test_w4_output_input_command()
	var/client/C = nt_client
	// Proactive control: .output command parameter round-trip on INPUT and window-qualified output() dispatch
	winclone(C, "clone_src", "w4_out_win")
	winset(C, "w4_out_win", "is-visible=true")
	winset(C, "w4_out_ctrl", "type=output;parent=w4_out_win;pos=0,0;size=220x80;is-visible=true")
	winset(C, "w4_out_in", "type=input;parent=w4_out_win;pos=0,90;size=220x24;command=\".output\"")
	CHECK_EQ(winget(C, "w4_out_win.w4_out_in", "command"), ".output")
	winset(C, "w4_out_win.w4_out_in", "command=\".output w4_out_win.w4_out_ctrl\"")
	CHECK_EQ(winget(C, "w4_out_win.w4_out_in", "command"), ".output w4_out_win.w4_out_ctrl")

	C << output("qualified-marker", "w4_out_win.w4_out_ctrl")
	winset(C, null, list("command" = ".output w4_out_win.w4_out_ctrl client-marker"))
	winset(C, null, list("command" = ".output w4_out_win.w4_out_ctrl"))
	CHECK_EQ(nt_w4_fence(C), 1)
	CHECK_EQ(winexists(C, "w4_out_win.w4_out_ctrl"), "OUTPUT")
	winset(C, "w4_out_win", "parent=none")

/proc/test_w4_info_allow_html_toggle()
	var/client/C = nt_client
	// Proactive control: INFO allow-html toggles cleanly between false and true while selected HTML stat rows emit
	var/obj/nt_w4_stat_obj/S = nt_track(new /obj/nt_w4_stat_obj())
	nt_w4_stat_ticks = 0
	nt_w4_stat_html_rows = 0
	nt_w4_stat_mode = 1
	C.statobj = S
	C.statpanel = "W4HtmlPanel"
	winset(C, "skin_info", "allow-html=false")
	CHECK_EQ(winget(C, "skin_info", "allow-html"), "false")
	var/ticks = 0
	while(nt_w4_stat_html_rows < 2 && ticks < 60 && nt_client_is_active(C))
		sleep(1)
		ticks++
	CHECK_EQ(nt_w4_stat_html_rows >= 2, 1)
	winset(C, "skin_info", "allow-html=true")
	CHECK_EQ(winget(C, "skin_info", "allow-html"), "true")
	var/r0 = nt_w4_stat_html_rows
	ticks = 0
	while(nt_w4_stat_html_rows < r0 + 2 && ticks < 60 && nt_client_is_active(C))
		sleep(1)
		ticks++
	CHECK_EQ(nt_w4_stat_html_rows >= r0 + 2, 1)
	C.statobj = C.mob
	nt_w4_stat_mode = 0
	CHECK_EQ(nt_w4_fence(C), 1)

/proc/test_w4_window_title_override()
	var/client/C = nt_client
	// 1946158: explicit main title survives world.name changes; runtime title writes take effect
	var/orig_name = world.name
	CHECK_EQ(winget(C, "default", "title"), "Naptime Skin")
	world.name = "W4 Runtime Name"
	CHECK_EQ(nt_w4_fence(C), 1)
	CHECK_EQ(winget(C, "default", "title"), "Naptime Skin")
	world.name = orig_name

	winclone(C, "clone_src", "w4_title_win")
	winset(C, "w4_title_win", "is-visible=true")
	CHECK_EQ(winget(C, "w4_title_win", "title"), "Clone Source")
	winset(C, "w4_title_win", list("title" = "W4 Custom Caption"))
	CHECK_EQ(winget(C, "w4_title_win", "title"), "W4 Custom Caption")
	winset(C, "w4_title_win", "parent=none")

/proc/test_w4_output_long_css_class()
	var/client/C = nt_client
	// 92672: long (>50 char) CSS class and ID names in HTML output keep client responsive
	winclone(C, "clone_src", "w4_css_win")
	winset(C, "w4_css_win", "is-visible=true")
	winset(C, "w4_css_out", "type=output;parent=w4_css_win;pos=0,0;size=240x100;is-visible=true")
	var/long_cls = "nt_w4_very_long_css_class_name_over_fifty_characters_long_012345"
	var/long_id = "nt_w4_very_long_html_id_name_over_fifty_characters_long_67890"
	winset(C, "w4_css_win.w4_css_out", list("style" = ".[long_cls] { color: #336699; font-weight: bold; }"))
	for(var/i = 1 to 10)
		C << output("<span class=\"[long_cls]\" id=\"[long_id]_[i]\">css-msg-[i]</span>", "w4_css_win.w4_css_out")
	winset(C, "w4_css_win.clone_label", list("text" = "after-long-css"))
	CHECK_EQ(nt_w4_fence(C), 1)
	CHECK_EQ(winget(C, "w4_css_win.clone_label", "text"), "after-long-css")
	CHECK_EQ(winexists(C, "w4_css_win.w4_css_out"), "OUTPUT")
	winset(C, "w4_css_win", "parent=none")

/proc/test_w4_verbs_double_newline_desc()
	var/client/C = nt_client
	// Proactive control: verb with double-newline sequence in desc stays responsive and callable
	nt_w4_nl_hits = 0
	nt_w4_nl_accept = 1
	C.mob.verbs += /mob/proc/nt_w4_nl_verb
	sleep(2)
	CHECK_EQ(nt_w4_fence(C), 1)
	winset(C, null, list("command" = "nt-w4-nl-verb"))
	CHECK_EQ(nt_w4_fence(C), 1)
	nt_w4_nl_accept = 0
	C.mob.verbs -= /mob/proc/nt_w4_nl_verb
	CHECK_EQ(nt_w4_nl_hits, 1)
	CHECK_EQ(winget(C, "skin_input", "text"), "skin-sentinel")

/proc/test_w4_pane_scrollable_pos()
	var/client/C = nt_client
	// Proactive control: scrollable pane retains logical size and runtime child pos across container resize
	winclone(C, "pane_a", "w4_scr_pane")
	winset(C, "w4_scr_pane", "can-scroll=both;size=400x400")
	CHECK_EQ(winget(C, "w4_scr_pane", "can-scroll"), "both")
	winclone(C, "clone_src", "w4_scr_win")
	winset(C, "w4_scr_win", "is-visible=true")
	winset(C, "w4_scr_ch", "type=child;parent=w4_scr_win;pos=0,0;size=140x140;anchor1=0,0;anchor2=100,100;left=w4_scr_pane;is-visible=true")
	winset(C, "w4_scrl1", "type=label;parent=w4_scr_pane;pos=15,25;size=80x20;text=L1")
	winset(C, "w4_scrl2", "type=label;parent=w4_scr_pane;pos=260,280;size=80x20;text=L2")
	CHECK_EQ(winget(C, "w4_scr_pane.w4_scrl1", "pos"), "15,25")
	CHECK_EQ(winget(C, "w4_scr_pane.w4_scrl2", "pos"), "260,280")
	CHECK_EQ(winget(C, "w4_scr_pane.w4_scrl2", "size"), "80x20")

	// Resizing outer container preserves logical child coordinates inside scrollable pane
	winset(C, "w4_scr_win", "size=220x180")
	CHECK_EQ(winget(C, "w4_scr_pane.w4_scrl1", "pos"), "15,25")
	CHECK_EQ(winget(C, "w4_scr_pane.w4_scrl2", "pos"), "260,280")
	winset(C, "w4_scr_win.w4_scr_ch", "left=")
	winset(C, "w4_scr_pane", "parent=none")
	winset(C, "w4_scr_win", "parent=none")

/proc/test_w4_window_transparent_color()
	var/client/C = nt_client
	// Proactive control: color-keyed transparent window vs plain twin property round-trip with OUTPUT and button command
	winclone(C, "clone_src", "w4_tr_win")
	winclone(C, "clone_src", "w4_plain_win")
	winset(C, "w4_tr_win", "transparent-color=#ff00ff;is-visible=true")
	winset(C, "w4_plain_win", "is-visible=true")
	CHECK_EQ(winget(C, "w4_tr_win", "transparent-color"), "#ff00ff")
	CHECK_EQ(winget(C, "w4_plain_win", "transparent-color"), "none")

	winset(C, "w4_tr_out", "type=output;parent=w4_tr_win;pos=0,0;size=160x60;is-visible=true")
	winset(C, "w4_tr_btn", "type=button;parent=w4_tr_win;pos=0,70;size=80x24;text=Go;command=nt-w4-tr-ping")
	C << output("transparent-output-line", "w4_tr_win.w4_tr_out")
	var/bcmd = winget(C, "w4_tr_win.w4_tr_btn", "command")
	CHECK_EQ(bcmd, "nt-w4-tr-ping")
	nt_w4_tr_hits = 0
	nt_w4_tr_accept = 1
	winset(C, null, list("command" = bcmd))
	CHECK_EQ(nt_w4_fence(C), 1)
	nt_w4_tr_accept = 0
	CHECK_EQ(nt_w4_tr_hits, 1)
	winset(C, "w4_tr_win", "parent=none")
	winset(C, "w4_plain_win", "parent=none")

/proc/test_w4_window_oversized_fit()
	var/client/C = nt_client
	// Proactive control: window requested larger than screen clamps cleanly with usable inner client area
	var/list/scr = nt_skin_parse_pair(winget(C, "default", "screen-size"), "x")
	CHECK_EQ(islist(scr) && scr[1] >= 640 && scr[2] >= 480, 1)
	winclone(C, "clone_src", "w4_big_win")
	winset(C, "w4_big_win", "size=1400x1000;is-visible=true")
	var/list/big_in = nt_skin_parse_pair(winget(C, "w4_big_win", "inner-size"), "x")
	var/list/big_out = nt_skin_parse_pair(winget(C, "w4_big_win", "outer-size"), "x")
	CHECK_EQ(islist(big_in) && big_in[1] >= 640 && big_in[2] >= 480, 1)
	CHECK_EQ(islist(big_out) && big_out[1] <= scr[1] && big_out[2] <= scr[2], 1)
	winset(C, "w4_big_win", "size=400x300")
	CHECK_EQ(winget(C, "w4_big_win", "inner-size"), "400x300")
	winset(C, "w4_big_win", "parent=none")

/proc/test_w4_label_multiline_props()
	var/client/C = nt_client
	// Proactive control: centered word-wrapped multiline label + disabled single/multiline label property updates
	winclone(C, "clone_src", "w4_lbl_win")
	winset(C, "w4_lbl_win", "is-visible=true")
	winset(C, "w4_ml_lbl", "type=label;parent=w4_lbl_win;pos=0,0;size=160x60;align=center;text-wrap=true;text=Single")
	winset(C, "w4_sl_lbl", "type=label;parent=w4_lbl_win;pos=0,70;size=160x24;align=center;text=Solo")
	CHECK_EQ(winget(C, "w4_lbl_win.w4_ml_lbl", "align"), "center")
	CHECK_EQ(winget(C, "w4_lbl_win.w4_ml_lbl", "text-wrap"), "true")

	winset(C, "w4_lbl_win.w4_ml_lbl", list("text" = "Line1\nLine2"))
	var/ml_txt = winget(C, "w4_lbl_win.w4_ml_lbl", "text")
	CHECK_EQ(winget(C, "w4_lbl_win.w4_ml_lbl", "align"), "center")
	CHECK_EQ(winget(C, "w4_lbl_win.w4_ml_lbl", "text-wrap"), "true")
	CHECK_EQ(ml_txt == "Line1[ascii2text(13)]\nLine2" || ml_txt == "Line1\nLine2", 1)

	winset(C, "w4_lbl_win.w4_sl_lbl", "is-disabled=true")
	winset(C, "w4_lbl_win.w4_ml_lbl", "is-disabled=true")
	winset(C, "w4_lbl_win.w4_sl_lbl", list("text" = "Disabled-Solo"))
	winset(C, "w4_lbl_win.w4_ml_lbl", list("text" = "Disabled1\nDisabled2"))
	CHECK_EQ(winget(C, "w4_lbl_win.w4_sl_lbl", "is-disabled"), "true")
	CHECK_EQ(winget(C, "w4_lbl_win.w4_ml_lbl", "is-disabled"), "true")
	CHECK_EQ(winget(C, "w4_lbl_win.w4_sl_lbl", "text"), "Disabled-Solo")
	var/dis_ml = winget(C, "w4_lbl_win.w4_ml_lbl", "text")
	CHECK_EQ(dis_ml == "Disabled1[ascii2text(13)]\nDisabled2" || dis_ml == "Disabled1\nDisabled2", 1)
	winset(C, "w4_lbl_win.w4_ml_lbl", "is-disabled=false")
	CHECK_EQ(winget(C, "w4_lbl_win.w4_ml_lbl", "is-disabled"), "false")
	winset(C, "w4_lbl_win", "parent=none")

/proc/test_w4_window_secondary_popup()
	var/client/C = nt_client
	// Proactive control: opening and closing two secondary MAIN skin windows, plus direct cleanup verification
	winclone(C, "clone_src", "w4_sec_win")
	winset(C, "w4_sec_win", "is-visible=true")
	CHECK_EQ(winexists(C, "w4_sec_win"), "MAIN")
	CHECK_EQ(winget(C, "w4_sec_win", "is-visible"), "true")
	winclone(C, "clone_src", "w4_pop_win")
	winset(C, "w4_pop_win", "size=240x160;is-visible=true")
	CHECK_EQ(nt_w4_fence(C), 1)
	CHECK_EQ(winexists(C, "w4_pop_win"), "MAIN")

	winset(C, "w4_sec_win", "is-visible=false;parent=none")
	winset(C, "w4_pop_win", "is-visible=false;parent=none")
	CHECK_EQ(nt_w4_fence(C), 1)
	CHECK_EQ(winexists(C, "w4_sec_win"), "")
	var/pop_closed = winexists(C, "w4_pop_win")
	CHECK_EQ(pop_closed == "" || winget(C, "w4_pop_win", "is-visible") == "false", 1)

	// Exercise nt_skin_wave4_cleanup(C) directly while a scrollable pane is still docked and secondary windows are still open
	winclone(C, "pane_a", "w4_scr_pane")
	winclone(C, "clone_src", "w4_scr_win")
	winset(C, "w4_scr_win", "is-visible=true")
	winset(C, "w4_scr_ch", "type=child;parent=w4_scr_win;pos=0,0;size=140x140;left=w4_scr_pane;is-visible=true")
	winclone(C, "clone_src", "w4_sec_win")
	winset(C, "w4_sec_win", "is-visible=true")
	winclone(C, "clone_src", "w4_pop_win")
	winset(C, "w4_pop_win", "size=240x160;is-visible=true")
	CHECK_EQ(nt_w4_fence(C), 1)
	CHECK_EQ(winexists(C, "w4_scr_pane"), "MAIN")
	CHECK_EQ(winget(C, "w4_pop_win", "is-visible"), "true")
	CHECK_EQ(winget(C, "w4_pop_win", "inner-size"), "240x160")
	nt_skin_wave4_cleanup(C)
	CHECK_EQ(nt_w4_fence(C), 1)
	CHECK_EQ(nt_w4_stray_clones(C), "")
	var/pop_after = winexists(C, "w4_pop_win")
	CHECK_EQ(pop_after == "" || winget(C, "w4_pop_win", "is-visible") == "false", 1)
	CHECK_EQ(winget(C, "default", "is-visible"), "true")
	CHECK_EQ(winget(C, "skin_input", "text"), "skin-sentinel")

/proc/test_w4_grid_autosize_and_resize()
	var/client/C = nt_client
	// Proactive control: anchored GRID populated with objects and long text tracks parent resize and maximize
	winclone(C, "clone_src", "w4_grid_win")
	winset(C, "w4_grid_win", "is-visible=true")
	winset(C, "w4_grid", "type=grid;parent=w4_grid_win;pos=0,0;size=320x240;anchor1=0,0;anchor2=100,100;cells=2x2;is-visible=true")
	var/obj/nt_w4_cell_obj/O = nt_track(new /obj/nt_w4_cell_obj())
	C << output(O, "w4_grid_win.w4_grid:1,1")
	C << output("Long text entry spanning grid cell for resize check", "w4_grid_win.w4_grid:2,1")
	C << output("Row two alpha", "w4_grid_win.w4_grid:1,2")
	C << output("Row two beta", "w4_grid_win.w4_grid:2,2")
	CHECK_EQ(winget(C, "w4_grid_win.w4_grid", "cells"), "2x2")
	CHECK_EQ(winget(C, "w4_grid_win.w4_grid", "size"), "320x240")

	winset(C, "w4_grid_win", "size=440x320")
	CHECK_EQ(winget(C, "w4_grid_win.w4_grid", "size"), "440x320")
	winset(C, "w4_grid_win", "is-maximized=true")
	CHECK_EQ(winget(C, "w4_grid_win", "is-maximized"), "true")
	var/max_in = winget(C, "w4_grid_win", "inner-size")
	CHECK_EQ(winget(C, "w4_grid_win.w4_grid", "size"), max_in)
	C << output(null, "w4_grid_win.w4_grid")
	CHECK_EQ(nt_w4_fence(C), 1)
	CHECK_EQ(winget(C, "w4_grid_win.w4_grid", "cells"), "2x2")
	winset(C, "w4_grid_win", "parent=none")

/proc/test_w4_info_multirow_and_slider_profile()
	var/client/C = nt_client
	// Proactive control: INFO multi-line toggle across 6 long-titled stat panels
	var/obj/nt_w4_stat_obj/S = nt_track(new /obj/nt_w4_stat_obj())
	nt_w4_stat_ticks = 0
	nt_w4_stat_mode = 2
	C.statobj = S
	winset(C, "skin_info", "multi-line=true")
	CHECK_EQ(winget(C, "skin_info", "multi-line"), "true")
	var/ticks = 0
	while(nt_w4_stat_ticks < 2 && ticks < 60 && nt_client_is_active(C))
		sleep(1)
		ticks++
	CHECK_EQ(nt_w4_stat_ticks >= 2, 1)
	C.statpanel = "Long Stat Panel Six"
	CHECK_EQ(C.statpanel, "Long Stat Panel Six")
	winset(C, "skin_info", "multi-line=false")
	CHECK_EQ(winget(C, "skin_info", "multi-line"), "false")
	C.statpanel = "Long Stat Panel One"
	CHECK_EQ(C.statpanel, "Long Stat Panel One")
	C.statobj = C.mob
	nt_w4_stat_mode = 0

	// Proactive control: BAR slider mode with configured border styles and full value range
	winclone(C, "clone_src", "w4_bar_win")
	winset(C, "w4_bar_win", "is-visible=true")
	winset(C, "w4_sl_none", "type=bar;parent=w4_bar_win;pos=0,0;size=140x20;is-slider=true;border=none;value=0")
	winset(C, "w4_sl_line", "type=bar;parent=w4_bar_win;pos=0,30;size=140x20;is-slider=true;border=line;value=50")
	CHECK_EQ(winget(C, "w4_bar_win.w4_sl_none", "is-slider"), "true")
	CHECK_EQ(winget(C, "w4_bar_win.w4_sl_line", "is-slider"), "true")
	CHECK_EQ(winget(C, "w4_bar_win.w4_sl_none", "border"), "none")
	winset(C, "w4_bar_win.w4_sl_none", "value=100")
	CHECK_EQ(winget(C, "w4_bar_win.w4_sl_none", "value"), "100")
	CHECK_EQ(winget(C, "w4_bar_win.w4_sl_line", "value"), "50")
	winset(C, "w4_bar_win", "parent=none")

	// Proactive control: saved-params editing with CONTROL_FREAK_SKIN set and restored
	winclone(C, "clone_src", "w4_prof_win")
	winset(C, "w4_prof_win", "saved-params=\"pos;size\";is-visible=true")
	CHECK_EQ(winget(C, "w4_prof_win", "saved-params"), "pos;size")
	C.control_freak = CONTROL_FREAK_SKIN
	CHECK_EQ(C.control_freak, CONTROL_FREAK_SKIN)
	winset(C, "w4_prof_win", "saved-params=\"size\"")
	CHECK_EQ(winget(C, "w4_prof_win", "saved-params"), "size")
	C.control_freak = 0
	CHECK_EQ(C.control_freak, 0)
	winset(C, "w4_prof_win", "parent=none")

	// Final post-fence inventory: zero stray Wave 4 clones and popup hidden or absent
	CHECK_EQ(nt_w4_fence(C), 1)
	CHECK_EQ(nt_w4_stray_clones(C), "")
	var/final_pop = winexists(C, "w4_pop_win")
	CHECK_EQ(final_pop == "" || winget(C, "w4_pop_win", "is-visible") == "false", 1)
