// Proactive MeasureText() and connected /client session test pack
// (Families 3 & 6: 03-maptext-text-measurement.md, 06-session-sound.md).
// Split from proactive_sound.dm so ci/report.py static client_catalog() assigns
// each case strictly to client/session.dme with zero duplicate registrations.

var/nt_pro_sess_active_tok = null
var/nt_pro_sess_login_hits = 0
var/nt_pro_sess_logout_hits = 0
var/nt_pro_sess_verb_tok = null
var/nt_pro_sess_verb_hits = 0
var/nt_pro_sess_verb_arg = null
var/nt_pro_sess_op_tok = null
var/nt_pro_sess_op_hits = 0
var/nt_pro_sess_arg_text = null
var/nt_pro_sess_arg_num = null
var/obj/nt_pro_sess_arg_obj = null
var/nt_pro_sess_arg_list = null
var/nt_pro_sess_arg_null_hits = 0
var/obj/nt_pro_sess_arg_null_val = null
var/nt_pro_sess_arg_m_num = null
var/nt_pro_sess_arg_m_txt = null

#if DM_VERSION >= 516
/client/proc/operator<<(msg, target, window)
	if(nt_pro_sess_op_tok && nt_client_is_active(src) && istext(msg) && findtextEx(msg, nt_pro_sess_op_tok))
		nt_pro_sess_op_hits++
	..()
#endif

/obj/nt_pro_arg_item
	name = "pro_arg_widget"

/client/verb/nt_pro_arg_text(txt as text)
	set name = "nt-pro-arg-text"
	set hidden = 1
	if(!nt_client_is_active(src))
		return
	nt_pro_sess_arg_text = txt

/client/verb/nt_pro_arg_num(n as num)
	set name = "nt-pro-arg-num"
	set hidden = 1
	if(!nt_client_is_active(src))
		return
	nt_pro_sess_arg_num = n

/client/verb/nt_pro_arg_obj(obj/O as obj in view(src))
	set name = "nt-pro-arg-obj"
	set hidden = 1
	if(!nt_client_is_active(src))
		return
	nt_pro_sess_arg_obj = O

/mob/verb/nt_pro_arg_list(choice in list("alpha", "beta", "gamma"))
	set name = "nt-pro-arg-list"
	set hidden = 1
	if(!usr || !usr.client || !nt_client_is_active(usr.client))
		return
	nt_pro_sess_arg_list = choice

/client/verb/nt_pro_arg_null(obj/O = null as null|obj in view(src))
	set name = "nt-pro-arg-null"
	set hidden = 1
	if(!nt_client_is_active(src))
		return
	nt_pro_sess_arg_null_hits++
	nt_pro_sess_arg_null_val = O

/client/verb/nt_pro_arg_multi(n as num, txt as text)
	set name = "nt-pro-arg-multi"
	set hidden = 1
	if(!nt_client_is_active(src))
		return
	nt_pro_sess_arg_m_num = n
	nt_pro_sess_arg_m_txt = txt

/mob/nt_pro_swap_mob
	Login()
		..()
		if(client && nt_client_is_active(client) && nt_pro_sess_active_tok)
			nt_pro_sess_login_hits++
	Logout()
		if(nt_pro_sess_active_tok && nt_client_is_active(nt_client))
			nt_pro_sess_logout_hits++
		return ..()

/client/verb/nt_pro_session_echo(raw as text)
	set name = "nt-pro-session-echo"
	set hidden = 1
	if(!nt_client_is_active(src) || !nt_pro_sess_verb_tok || raw != nt_pro_sess_verb_tok)
		return
	nt_pro_sess_verb_hits++
	nt_pro_sess_verb_arg = raw

/proc/nt_proactive_session_register()
	test("client/session/proactive/measure_text_matrix", /proc/test_proactive_measure_text_matrix)
	test("client/session/proactive/identity_mob_swap_and_verbs", /proc/test_proactive_session_lifecycle)
	test("client/session/proactive/operator_output_and_verb_args", /proc/test_proactive_session_operator_and_args)

/proc/nt_pro_session_cleanup(client/C)
	nt_pro_sess_active_tok = null
	nt_pro_sess_login_hits = 0
	nt_pro_sess_logout_hits = 0
	nt_pro_sess_verb_tok = null
	nt_pro_sess_verb_hits = 0
	nt_pro_sess_verb_arg = null
	nt_pro_sess_op_tok = null
	nt_pro_sess_op_hits = 0
	nt_pro_sess_arg_text = null
	nt_pro_sess_arg_num = null
	nt_pro_sess_arg_obj = null
	nt_pro_sess_arg_list = null
	nt_pro_sess_arg_null_hits = 0
	nt_pro_sess_arg_null_val = null
	nt_pro_sess_arg_m_num = null
	nt_pro_sess_arg_m_txt = null
	if(nt_client_is_active(C))
		C.default_verb_category = initial(C.default_verb_category)

/proc/nt_pro_parse_wxh(raw)
	if(!istext(raw) || !length(raw))
		return list(0, 0)
	var/sep = findtextEx(raw, "x")
	if(sep <= 1 || sep >= length(raw))
		return list(0, 0)
	var/w = text2num(copytext(raw, 1, sep))
	var/h = text2num(copytext(raw, sep + 1))
	return list(isnum(w) ? w : 0, isnum(h) ? h : 0)

// 1. MeasureText() ordinary, boundary, DM-CSS, entity, nowrap, and embedded icon matrix
/proc/test_proactive_measure_text_matrix()
	var/client/C = nt_client

	// Ordinary deterministic measurement and repeatability
	var/m1 = C.MeasureText("Hello", null, 0)
	var/m2 = C.MeasureText("Hello", null, 0)
	CHECK_EQ(m1, m2)
	var/list/d_hello = nt_pro_parse_wxh(m1)
	CHECK_EQ(d_hello[1] > 0 && d_hello[2] > 0, 1)

	// Empty string boundary (typed null observed on 515.1637 and 516.1693)
	var/m_empty = C.MeasureText("", null, 0)
	CHECK_EQ(isnull(m_empty), 1)

	// Multiline height monotonicity (\n and <br>)
	var/list/d_plain_a = nt_pro_parse_wxh(C.MeasureText("A", null, 0))
	var/list/d_nl = nt_pro_parse_wxh(C.MeasureText("A\nB", null, 0))
	var/list/d_br = nt_pro_parse_wxh(C.MeasureText("A<br>B", null, 0))
	CHECK_EQ(d_plain_a[1] > 0 && d_plain_a[2] > 0, 1)
	CHECK_EQ(d_nl[1] > 0 && d_nl[2] > d_plain_a[2], 1)
	CHECK_EQ(d_br[1] > 0 && d_br[2] > d_plain_a[2], 1)

	// Width wrapping forces narrower width and taller height
	var/sentence = "The quick brown fox jumps over the lazy dog repeatedly to force multi line wrapping."
	var/list/d_unwrapped = nt_pro_parse_wxh(C.MeasureText(sentence, null, 0))
	var/list/d_wrap80 = nt_pro_parse_wxh(C.MeasureText(sentence, null, 80))
	var/list/d_wrap40 = nt_pro_parse_wxh(C.MeasureText(sentence, null, 40))
	CHECK_EQ(d_unwrapped[1] > 80 && d_unwrapped[2] > 0, 1)
	CHECK_EQ(d_wrap80[1] > 0 && d_wrap80[1] <= 80 && d_wrap80[2] > d_unwrapped[2], 1)
	CHECK_EQ(d_wrap40[1] > 0 && d_wrap40[1] <= 40 && d_wrap40[2] > d_wrap80[2], 1)

	// Inline style vs stylesheet class selector font-size monotonicity
	var/list/d_small = nt_pro_parse_wxh(C.MeasureText("<span style='font-size: 8px'>Hello</span>", null, 0))
	var/list/d_large = nt_pro_parse_wxh(C.MeasureText("<span style='font-size: 24px'>Hello</span>", null, 0))
	var/list/d_css = nt_pro_parse_wxh(C.MeasureText("<span class='probig'>Hello</span>", ".probig { font-size: 24px; }", 0))
	CHECK_EQ(d_small[1] > 0 && d_small[2] > 0, 1)
	CHECK_EQ(d_large[1] > d_small[1] && d_large[2] > d_small[2], 1)
	CHECK_EQ(d_css[1], d_large[1])
	CHECK_EQ(d_css[2], d_large[2])

	// HTML entities match equivalent numeric entities and measure narrower than literal escaped entity text
	var/list/d_ent = nt_pro_parse_wxh(C.MeasureText("&amp;&lt;&gt;", null, 0))
	var/list/d_num = nt_pro_parse_wxh(C.MeasureText("&#38;&#60;&#62;", null, 0))
	var/list/d_esc = nt_pro_parse_wxh(C.MeasureText("&amp;amp;&amp;lt;&amp;gt;", null, 0))
	CHECK_EQ(d_ent[1] > 0 && d_ent[2] > 0, 1)
	CHECK_EQ(d_ent[1], d_num[1])
	CHECK_EQ(d_ent[1] < d_esc[1], 1)

	// Separate valid quoted CSS keyword (516.1676+) from unknown-property recovery (516.1677+ after hotfix)
	// Note: 516.1670 white-space: nowrap applies to rendered maptext (tested in proactive_rendering.dm), not MeasureText().
	if(C.byond_version > 516 || (C.byond_version == 516 && C.byond_build >= 1676))
		var/list/d_qkw = nt_pro_parse_wxh(C.MeasureText("<span style='vertical-align: \"middle\"; font-size: 24px'>Hello</span>", null, 0))
		CHECK_EQ(d_qkw[1], d_large[1])
		CHECK_EQ(d_qkw[2], d_large[2])
	if(C.byond_version > 516 || (C.byond_version == 516 && C.byond_build >= 1677))
		var/list/d_unk = nt_pro_parse_wxh(C.MeasureText("<span style='bogus-prop: 1; font-size: 24px'>Hello</span>", null, 0))
		CHECK_EQ(d_unk[1], d_large[1])
		CHECK_EQ(d_unk[2], d_large[2])

	// Embedded static 32x32 resource icon increases measured height above plain single-line "A"
	var/list/d_ico = nt_pro_parse_wxh(C.MeasureText("\icon['fixtures/session/measure32.png']A", null, 0))
	CHECK_EQ(d_ico[1] > d_plain_a[1] && d_ico[2] > d_plain_a[2], 1)

// 2. Connected /client identity, mob swap lifecycle, verb dispatch, and large output boundary
/proc/test_proactive_session_lifecycle()
	var/client/C = nt_client

	// Core identity and connection metadata (avoid launcher-specific address or Guest literal)
	CHECK_EQ(C.byond_version, world.byond_version)
	CHECK_EQ(C.byond_build, world.byond_build)
	CHECK_EQ(istext(C.address) && length(C.address) > 0, 1)
	CHECK_EQ(C.connection, "seeker")
	CHECK_EQ(istext(C.key) && length(C.key) > 0, 1)
	CHECK_EQ(istext(C.ckey) && length(C.ckey) > 0, 1)
	CHECK_EQ(istext(C.computer_id) && length(C.computer_id) > 0, 1)
	CHECK_EQ("byond_version" in C.vars, 1)
	CHECK_EQ("mob" in C.vars, 1)

	// default_verb_category read/write round-trip
	var/orig_cat = C.default_verb_category
	C.default_verb_category = "ProCat"
	CHECK_EQ(C.default_verb_category, "ProCat")
	C.default_verb_category = orig_cat

	// Mob swap triggers Login() on new mob and Logout() on outgoing mob (guarded by active token)
	var/mob/orig_mob = C.mob
	var/mob/nt_pro_swap_mob/swap_mob = nt_track(new /mob/nt_pro_swap_mob(orig_mob.loc))
	nt_pro_sess_active_tok = nt_client_next_token()
	nt_pro_sess_login_hits = 0
	nt_pro_sess_logout_hits = 0
	C.mob = swap_mob
	CHECK_EQ(C.mob, swap_mob)
	CHECK_EQ(swap_mob.client, C)
	CHECK_EQ(orig_mob.client, null)
	CHECK_EQ(nt_pro_sess_login_hits, 1)

	C.mob = orig_mob
	nt_pro_sess_active_tok = null
	CHECK_EQ(C.mob, orig_mob)
	CHECK_EQ(nt_pro_sess_logout_hits, 1)

	// Hidden client verb execution via command dispatch with per-attempt single-arg token ack
	var/vpayload = "[nt_client_next_token()]:pro-ok"
	nt_pro_sess_verb_tok = vpayload
	nt_pro_sess_verb_hits = 0
	nt_pro_sess_verb_arg = null
	winset(C, null, list("command" = "nt-pro-session-echo [vpayload]"))
	var/ticks = 0
	while(nt_pro_sess_verb_hits < 1 && ticks < 60 && nt_client_is_active(C))
		sleep(1)
		ticks++
	nt_pro_sess_verb_tok = null
	CHECK_EQ(nt_pro_sess_verb_hits, 1)
	CHECK_EQ(nt_pro_sess_verb_arg, vpayload)

	// Large incompressible output payload boundary must not disconnect client
	var/chunk = "0123456789abcdef"
	var/big = ""
	for(var/i = 1 to 256)
		big += "[i]:[chunk];"
	CHECK_CALL(C << big)
	var/alive = winget(C, null, "windows")
	CHECK_EQ(istext(alive) && length(alive) > 0, 1)

/proc/nt_pro_sess_sync_echo(client/C, tag)
	var/vpayload = "[nt_client_next_token()]:[tag]"
	nt_pro_sess_verb_tok = vpayload
	nt_pro_sess_verb_hits = 0
	nt_pro_sess_verb_arg = null
	winset(C, null, list("command" = "nt-pro-session-echo [vpayload]"))
	var/ticks = 0
	while(nt_pro_sess_verb_hits < 1 && ticks < 60 && nt_client_is_active(C))
		sleep(1)
		ticks++
	nt_pro_sess_verb_tok = null
	return nt_pro_sess_verb_hits == 1 && nt_pro_sess_verb_arg == vpayload

// 3. /client/operator<< routing (516.1665+) and typed/expanding verb arguments.
/proc/test_proactive_session_operator_and_args()
	var/client/C = nt_client

	// /client/operator<<: on 516.1665+, both C << and world << route through each connected client's operator<<
	var/op_tok = "nt_pro_op_[nt_client_next_token()]"
	nt_pro_sess_op_tok = op_tok
	nt_pro_sess_op_hits = 0
	C << "direct:[op_tok]"
	world << "world:[op_tok]"
	if(C.byond_version > 516 || (C.byond_version == 516 && C.byond_build >= 1665))
		CHECK_EQ(nt_pro_sess_op_hits, 2)
	nt_pro_sess_op_tok = null

	// Typed verb arguments: quoted text, negative num, obj in view(), constant list choice,
	// optional null|obj default, and multi-argument typed parsing
	nt_pro_sess_arg_text = null
	nt_pro_sess_arg_num = null
	nt_pro_sess_arg_obj = null
	nt_pro_sess_arg_list = null
	nt_pro_sess_arg_null_hits = 0
	nt_pro_sess_arg_null_val = null
	nt_pro_sess_arg_m_num = null
	nt_pro_sess_arg_m_txt = null

	var/obj/nt_pro_arg_item/widget = nt_track(new /obj/nt_pro_arg_item(C.mob.loc))
	nt_client_sync(C)

	// Dispatch each verb with a sync barrier so queued non-instant verbs never hit Dream Seeker's burst limit
	winset(C, null, list("command" = "nt-pro-arg-text \"hello world\""))
	CHECK_EQ(nt_pro_sess_sync_echo(C, "arg-text"), 1)
	CHECK_EQ(nt_pro_sess_arg_text, "hello world")

	winset(C, null, list("command" = "nt-pro-arg-num -42"))
	CHECK_EQ(nt_pro_sess_sync_echo(C, "arg-num"), 1)
	CHECK_EQ(nt_pro_sess_arg_num, -42)

	winset(C, null, list("command" = "nt-pro-arg-obj pro_arg_widget"))
	CHECK_EQ(nt_pro_sess_sync_echo(C, "arg-obj"), 1)
	CHECK_EQ(nt_pro_sess_arg_obj, widget)

	winset(C, null, list("command" = "nt-pro-arg-list beta"))
	CHECK_EQ(nt_pro_sess_sync_echo(C, "arg-list"), 1)
	CHECK_EQ(nt_pro_sess_arg_list, "beta")

	winset(C, null, list("command" = "nt-pro-arg-multi 7 \"two words\""))
	CHECK_EQ(nt_pro_sess_sync_echo(C, "arg-multi"), 1)
	CHECK_EQ(nt_pro_sess_arg_m_num, 7)
	CHECK_EQ(nt_pro_sess_arg_m_txt, "two words")

	winset(C, null, list("command" = "nt-pro-arg-null pro_arg_widget"))
	CHECK_EQ(nt_pro_sess_sync_echo(C, "arg-null"), 1)
	CHECK_EQ(nt_pro_sess_arg_null_hits, 1)
	CHECK_EQ(nt_pro_sess_arg_null_val, widget)
