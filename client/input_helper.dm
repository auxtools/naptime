// Synchronized input bridge RPC, token-correlated event recorder, and geometry helpers for client/input.dme.

var/nt_in_seq = 0
var/nt_in_gen = 0
var/nt_in_armed = 0
var/client/nt_in_client = null
var/list/nt_in_events = list()
var/nt_in_win_title = "Naptime Input"
var/nt_in_active_macro = "macro_main"
var/nt_in_expect_end_tok = ""
var/nt_in_end_hits = 0
var/nt_in_stale_end_hits = 0
var/nt_in_barrier_click = 0
var/client/nt_in_barrier_client = null
var/turf/nt_in_barrier_turf = null
var/nt_in_barrier_ix = 0
var/nt_in_barrier_iy = 0
var/nt_in_barrier_toggle = 0
var/nt_in_barrier_down_hits = 0
var/nt_in_barrier_up_hits = 0
var/nt_in_prev_fail_count = 0
var/nt_in_last_case = ""
var/list/nt_in_temp_caps = list()

// Cached window and control geometry from synchronous winget() barrier
var/nt_in_inner_w = 240
var/nt_in_inner_h = 240
var/nt_in_map_x = 0
var/nt_in_map_y = 0
var/nt_in_map_w = 160
var/nt_in_map_h = 160
var/nt_in_inp_x = 0
var/nt_in_inp_y = 172
var/nt_in_inp_w = 160
var/nt_in_inp_h = 24
var/nt_in_nondrop_x = 168
var/nt_in_nondrop_y = 0
var/nt_in_nondrop_w = 64
var/nt_in_nondrop_h = 64
var/nt_in_drop_x = 168
var/nt_in_drop_y = 72
var/nt_in_drop_w = 64
var/nt_in_drop_h = 64

/proc/nt_in_parse_kv(text)
	if(!istext(text) || !length(text))
		return null
	var/list/raw_lines = splittext(replacetext(text, ascii2text(13), ""), "\n")
	var/list/lines = list()
	for(var/line in raw_lines)
		var/s = trimtext(line)
		if(length(s))
			lines += s
	if(!lines.len || lines[lines.len] != "END=1")
		return null
	var/list/out = list()
	for(var/i = 1 to lines.len - 1)
		var/s = lines[i]
		var/eq = findtextEx(s, "=")
		if(eq <= 1)
			return null
		var/k = trimtext(copytext(s, 1, eq))
		if(!length(k) || k == "END")
			return null
		out[k] = trimtext(copytext(s, eq + 1))
	return out

/proc/nt_in_parse_pair(text, sep)
	if(!istext(text) || !length(text))
		return null
	var/list/parts = splittext(text, sep)
	if(parts.len != 2)
		return null
	var/a = text2num(parts[1])
	var/b = text2num(parts[2])
	if(!isnum(a) || !isnum(b))
		return null
	return list(a, b)

/proc/nt_in_cleanup_caps()
	if(nt_in_temp_caps)
		for(var/fname in nt_in_temp_caps)
			if(fexists(fname))
				fdel(fname)
		nt_in_temp_caps.Cut()

/proc/nt_in_rpc(list/fields, timeout_ticks = 80)
	nt_in_seq++
	var/seq = "[nt_in_seq]"
	var/want_gen = "[nt_in_gen]"
	var/want_action = "[fields["action"]]"
	var/req_file = "input-req-[seq].txt"
	var/ack_file = "input-ack-[seq].txt"
	if(fexists(req_file))
		fdel(req_file)
	if(fexists(ack_file))
		fdel(ack_file)
	var/body = "seq=[seq]\ngen=[want_gen]\ntitle=[url_encode(nt_in_win_title)]\n"
	for(var/k in fields)
		body += "[k]=[fields[k]]\n"
	body += "END=1\n"
	text2file(body, req_file)

	var/waited = 0
	while(waited < timeout_ticks)
		if(fexists(ack_file))
			var/raw = file2text(ack_file)
			var/list/kv = nt_in_parse_kv(raw)
			if(kv)
				fdel(ack_file)
				if(kv["seq"] != seq || kv["gen"] != want_gen || kv["action"] != want_action)
					return list("status" = "error", "detail" = "ack_mismatch:want=[seq]/[want_gen]/[want_action],got=[kv["seq"]]/[kv["gen"]]/[kv["action"]]")
				return kv
			if(findtextEx("\n[raw]", "\nEND="))
				fdel(ack_file)
				return list("status" = "error", "detail" = "ack_malformed_terminator_seq_[seq]")
		sleep(world.tick_lag)
		waited++
	if(fexists(req_file))
		fdel(req_file)
	return list("status" = "error", "detail" = "bridge_timeout_seq_[seq]")

/proc/nt_in_must_rpc(list/fields, timeout_ticks = 80)
	var/list/ack = nt_in_rpc(fields, timeout_ticks)
	if(ack["status"] != "ok")
		CRASH("input bridge [fields["action"]] failed: [ack["detail"]]")
	return ack

/proc/nt_in_release_all()
	return nt_in_rpc(list("action" = "release_all"), 40)

/proc/nt_in_sync_geom(client/C, require_map_focus = 0)
	if(!nt_client_is_active(C))
		return 0
	var/list/win_kv = params2list(winget(C, "default", "inner-size;title;macro"))
	var/list/map_kv = params2list(winget(C, "map1", "pos;size;icon-size;zoom;focus"))
	var/list/inp_kv = params2list(winget(C, "input1", "pos;size"))
	var/list/nd_kv = params2list(winget(C, "nondrop_label", "pos;size"))
	var/list/dr_kv = params2list(winget(C, "drop_label", "pos;size"))
	if(!nt_client_is_active(C))
		return 0
	if(win_kv["title"] != nt_in_win_title)
		return 0
	if(require_map_focus && map_kv["focus"] != "true")
		return 0
	var/list/isz = nt_in_parse_pair(win_kv["inner-size"], "x")
	var/list/mpos = nt_in_parse_pair(map_kv["pos"], ",")
	var/list/msz = nt_in_parse_pair(map_kv["size"], "x")
	var/list/ipos = nt_in_parse_pair(inp_kv["pos"], ",")
	var/list/isz2 = nt_in_parse_pair(inp_kv["size"], "x")
	var/list/ndpos = nt_in_parse_pair(nd_kv["pos"], ",")
	var/list/ndsz = nt_in_parse_pair(nd_kv["size"], "x")
	var/list/drpos = nt_in_parse_pair(dr_kv["pos"], ",")
	var/list/drsz = nt_in_parse_pair(dr_kv["size"], "x")
	if(!isz || !mpos || !msz || !ipos || !isz2 || !ndpos || !ndsz || !drpos || !drsz)
		return 0
	if(isz[1] <= 0 || isz[2] <= 0 || msz[1] <= 0 || msz[2] <= 0)
		return 0
	if(mpos[1] < 0 || mpos[2] < 0 || mpos[1] + msz[1] > isz[1] || mpos[2] + msz[2] > isz[2])
		return 0
	nt_in_inner_w = isz[1]
	nt_in_inner_h = isz[2]
	nt_in_map_x = mpos[1]
	nt_in_map_y = mpos[2]
	nt_in_map_w = msz[1]
	nt_in_map_h = msz[2]
	nt_in_inp_x = ipos[1]
	nt_in_inp_y = ipos[2]
	nt_in_inp_w = isz2[1]
	nt_in_inp_h = isz2[2]
	nt_in_nondrop_x = ndpos[1]
	nt_in_nondrop_y = ndpos[2]
	nt_in_nondrop_w = ndsz[1]
	nt_in_nondrop_h = ndsz[2]
	nt_in_drop_x = drpos[1]
	nt_in_drop_y = drpos[2]
	nt_in_drop_w = drsz[1]
	nt_in_drop_h = drsz[2]
	if(istext(win_kv["macro"]) && length(win_kv["macro"]))
		nt_in_active_macro = win_kv["macro"]
	return 1

/proc/nt_in_must_sync_geom(client/C, require_map_focus = 0)
	if(!nt_in_sync_geom(C, require_map_focus))
		CRASH("input geometry/title sync failed (expected title=[nt_in_win_title], require_map_focus=[require_map_focus])")
	return 1

/proc/nt_in_describe_atom(v)
	if(isnull(v))
		return "null"
	if(isturf(v))
		var/turf/t = v
		return "[t.type]([t.x],[t.y],[t.z])"
	if(istype(v, /atom))
		var/atom/a = v
		if(isturf(a.loc))
			var/turf/lt = a.loc
			return "[a.type](\"[a.name]\"@[lt.x],[lt.y],[lt.z])"
		return "[a.type](\"[a.name]\")"
	if(istype(v, /datum))
		var/datum/d = v
		return "[d.type]"
	return "[v]"

/proc/nt_in_reset_case_log()
	nt_in_events = list()
	nt_in_stale_end_hits = 0
	nt_in_end_hits = 0
	nt_in_expect_end_tok = ""
	nt_in_barrier_click = 0
	nt_in_barrier_client = null
	nt_in_barrier_turf = null
	nt_in_barrier_ix = 0
	nt_in_barrier_iy = 0
	nt_in_barrier_down_hits = 0
	nt_in_barrier_up_hits = 0

/proc/nt_in_save_diag(case_id = "")
	var/safe_tag = "fail"
	if(istext(case_id) && length(case_id))
		safe_tag = replacetext(case_id, "/", "_")
	var/lines = list()
	lines += "case=[case_id ? case_id : nt_in_last_case]"
	lines += "gen=[nt_in_gen] end_hits=[nt_in_end_hits] stale_end_hits=[nt_in_stale_end_hits]"
	lines += "geom=inner:[nt_in_inner_w]x[nt_in_inner_h] map:[nt_in_map_x],[nt_in_map_y],[nt_in_map_w]x[nt_in_map_h]"
	lines += "caps=[jointext(nt_in_temp_caps, ",")]"
	if(nt_failures && nt_failures.len)
		for(var/fm in nt_failures)
			lines += "failure=[fm]"
	for(var/list/ev in nt_in_events)
		lines += "ev gen=[ev["gen"]] kind=[ev["kind"]] src=[ev["src_desc"]] over=[ev["over_desc"]] ctrl=[ev["ctrl"]] over_ctrl=[ev["over_ctrl"]] key=[ev["key"]] text=[ev["text"]] params=[ev["params"]]"
	var/body = jointext(lines, "\n") + "\n"
	var/list/ack = nt_in_rpc(list("action" = "save_diag", "out" = "diag_[safe_tag]_[nt_in_seq + 1].txt", "body" = url_encode(body)), 40)
	if(ack["status"] != "ok" && nt_details)
		nt_details += "input_helper.dm  save_diag failed: [ack["detail"]]"
	return ack["status"] == "ok"

/proc/nt_in_arm(client/C)
	if(nt_in_stale_end_hits > 0)
		CRASH("stale or duplicate input barrier marker detected before rearm: [nt_in_stale_end_hits]")
	nt_in_gen++
	nt_in_expect_end_tok = ""
	nt_in_end_hits = 0
	nt_in_client = C
	nt_in_last_case = nt_active
	nt_in_armed = 1

/proc/nt_in_disarm()
	nt_in_armed = 0
	nt_in_client = null
	nt_in_expect_end_tok = ""
	nt_in_barrier_click = 0
	nt_in_barrier_client = null
	nt_in_barrier_turf = null
	nt_in_barrier_ix = 0
	nt_in_barrier_iy = 0
	nt_in_barrier_down_hits = 0
	nt_in_barrier_up_hits = 0

/proc/nt_in_is_barrier_marker(list/ev)
	if(!nt_in_barrier_click || !nt_in_barrier_turf)
		return 0
	if((ev["ctrl"] != "default.map1" && ev["ctrl"] != "map1") || ev["src"] != nt_in_barrier_turf || ev["loc"] != nt_in_barrier_turf)
		return 0
	var/kind = ev["kind"]
	if(kind == "mouseenter")
		return 1
	if(kind != "click" && kind != "mousedown" && kind != "mouseup")
		return 0
	var/list/p = params2list(ev["params"])
	if(!p || p["left"] != "1" || (p["button"] && p["button"] != "left") || p["right"] || p["middle"] || p["shift"] || p["ctrl"] || p["alt"])
		return 0
	var/ix = text2num(p["icon-x"])
	var/iy = text2num(p["icon-y"])
	if(!isnum(ix) || !isnum(iy))
		return 0
	if(abs(ix - nt_in_barrier_ix) > 1 || abs(iy - nt_in_barrier_iy) > 1)
		return 0
	return 1

/proc/nt_in_record(client/C, list/ev)
	if(nt_in_barrier_click && C && C == nt_in_barrier_client && nt_client_is_active(C) && nt_in_is_barrier_marker(ev))
		var/bkind = ev["kind"]
		if(bkind == "click")
			nt_in_end_hits++
			if(nt_in_end_hits > 1)
				nt_in_stale_end_hits++
		else if(bkind == "mousedown")
			nt_in_barrier_down_hits++
			if(nt_in_barrier_down_hits > 1)
				nt_in_stale_end_hits++
		else if(bkind == "mouseup")
			nt_in_barrier_up_hits++
			if(nt_in_barrier_up_hits > 1)
				nt_in_stale_end_hits++
		return
	if(!nt_in_armed || !C || C != nt_in_client || !nt_client_is_active(C))
		return
	ev["gen"] = nt_in_gen
	ev["case_id"] = nt_active
	ev["src_desc"] = nt_in_describe_atom(ev["src"])
	ev["over_desc"] = nt_in_describe_atom(ev["over"])
	nt_in_events[++nt_in_events.len] = ev

/proc/nt_in_count(kind)
	var/n = 0
	for(var/list/ev in nt_in_events)
		if(ev["kind"] == kind && ev["gen"] == nt_in_gen)
			n++
	return n

/proc/nt_in_find(kind, idx = 1)
	var/n = 0
	for(var/list/ev in nt_in_events)
		if(ev["kind"] == kind && ev["gen"] == nt_in_gen)
			n++
			if(n == idx)
				return ev
	return null

/proc/nt_in_last(kind)
	var/list/found = null
	for(var/list/ev in nt_in_events)
		if(ev["kind"] == kind && ev["gen"] == nt_in_gen)
			found = ev
	return found

/proc/nt_in_all(kind)
	var/list/out = list()
	for(var/list/ev in nt_in_events)
		if(ev["kind"] == kind && ev["gen"] == nt_in_gen)
			out[++out.len] = ev
	return out

/proc/nt_in_wait_event(client/C, kind, min_count = 1, timeout_ticks = 60)
	var/waited = 0
	while(waited < timeout_ticks && nt_client_is_active(C))
		if(nt_in_count(kind) >= min_count)
			return 1
		sleep(world.tick_lag)
		waited++
	return nt_in_count(kind) >= min_count

/proc/nt_in_focus(client/C)
	return nt_in_must_rpc(list(
		"action" = "focus",
		"inner_w" = nt_in_inner_w,
		"inner_h" = nt_in_inner_h
	))

/proc/nt_in_click_dm(client/C, dm_x, dm_y, button = 1, mods = "", repeat = 1, nofocus = 0)
	var/list/req = list(
		"action" = "click",
		"coord" = "dm",
		"x" = dm_x,
		"y" = dm_y,
		"button" = button,
		"repeat" = repeat,
		"inner_w" = nt_in_inner_w,
		"inner_h" = nt_in_inner_h,
		"map_x" = nt_in_map_x,
		"map_y" = nt_in_map_y,
		"map_w" = nt_in_map_w,
		"map_h" = nt_in_map_h
	)
	if(length(mods))
		req["mods"] = mods
	if(nofocus)
		req["nofocus"] = 1
	return nt_in_must_rpc(req)

/proc/nt_in_click_client(client/C, cx, cy, button = 1, nofocus = 0)
	var/list/req = list(
		"action" = "click",
		"coord" = "client",
		"x" = cx,
		"y" = cy,
		"button" = button,
		"inner_w" = nt_in_inner_w,
		"inner_h" = nt_in_inner_h
	)
	if(nofocus)
		req["nofocus"] = 1
	return nt_in_must_rpc(req)

/proc/nt_in_mousedown_dm(client/C, dm_x, dm_y, button = 1, mods = "", nofocus = 0)
	var/list/req = list(
		"action" = "mousedown",
		"coord" = "dm",
		"x" = dm_x,
		"y" = dm_y,
		"button" = button,
		"inner_w" = nt_in_inner_w,
		"inner_h" = nt_in_inner_h,
		"map_x" = nt_in_map_x,
		"map_y" = nt_in_map_y,
		"map_w" = nt_in_map_w,
		"map_h" = nt_in_map_h
	)
	if(length(mods))
		req["mods"] = mods
	if(nofocus)
		req["nofocus"] = 1
	return nt_in_must_rpc(req)

/proc/nt_in_move_dm(client/C, dm_x, dm_y)
	return nt_in_must_rpc(list(
		"action" = "move",
		"coord" = "dm",
		"x" = dm_x,
		"y" = dm_y,
		"inner_w" = nt_in_inner_w,
		"inner_h" = nt_in_inner_h,
		"map_x" = nt_in_map_x,
		"map_y" = nt_in_map_y,
		"map_w" = nt_in_map_w,
		"map_h" = nt_in_map_h
	))

/proc/nt_in_move_client(client/C, cx, cy)
	return nt_in_must_rpc(list(
		"action" = "move",
		"coord" = "client",
		"x" = cx,
		"y" = cy,
		"inner_w" = nt_in_inner_w,
		"inner_h" = nt_in_inner_h
	))

/proc/nt_in_move_outside(client/C, side = "right", margin = 40)
	return nt_in_must_rpc(list(
		"action" = "move",
		"coord" = "outside",
		"side" = side,
		"margin" = margin,
		"inner_w" = nt_in_inner_w,
		"inner_h" = nt_in_inner_h
	))

/proc/nt_in_mouseup_dm(client/C, dm_x, dm_y, button = 1)
	return nt_in_must_rpc(list(
		"action" = "mouseup",
		"coord" = "dm",
		"x" = dm_x,
		"y" = dm_y,
		"button" = button,
		"inner_w" = nt_in_inner_w,
		"inner_h" = nt_in_inner_h,
		"map_x" = nt_in_map_x,
		"map_y" = nt_in_map_y,
		"map_w" = nt_in_map_w,
		"map_h" = nt_in_map_h
	))

/proc/nt_in_mouseup_client(client/C, cx, cy, button = 1)
	return nt_in_must_rpc(list(
		"action" = "mouseup",
		"coord" = "client",
		"x" = cx,
		"y" = cy,
		"button" = button,
		"inner_w" = nt_in_inner_w,
		"inner_h" = nt_in_inner_h
	))

/proc/nt_in_mouseup_outside(client/C, side = "right", margin = 40, button = 1)
	return nt_in_must_rpc(list(
		"action" = "mouseup",
		"coord" = "outside",
		"side" = side,
		"margin" = margin,
		"button" = button,
		"inner_w" = nt_in_inner_w,
		"inner_h" = nt_in_inner_h
	))

/proc/nt_in_key(client/C, key, nofocus = 0)
	var/list/req = list("action" = "key", "key" = key)
	if(nofocus)
		req["nofocus"] = 1
	return nt_in_must_rpc(req)

/proc/nt_in_popup_key(client/C, key, wait_windows = "", post_delay = "0.08")
	var/list/req = list("action" = "key", "key" = key, "nofocus" = 1, "post_delay" = post_delay)
	if(istext(wait_windows) && length(wait_windows))
		req["wait_windows"] = wait_windows
	return nt_in_must_rpc(req)

/proc/nt_in_select_popup_item(client/C, popup_wid = "", subrow = 1, subcount = 2)
	var/list/req = list("action" = "select_popup_item", "subrow" = subrow, "subcount" = subcount)
	if(istext(popup_wid) && length(popup_wid))
		req["popup_wid"] = popup_wid
	return nt_in_must_rpc(req)

/proc/nt_in_dismiss_popup(client/C, force = 0)
	var/list/req = list("action" = "dismiss_popup")
	if(force)
		req["force"] = 1
	return nt_in_rpc(req, 40)

/proc/nt_in_keydown(client/C, key, nofocus = 0)
	var/list/req = list("action" = "keydown", "key" = key)
	if(nofocus)
		req["nofocus"] = 1
	return nt_in_must_rpc(req)

/proc/nt_in_keyup(client/C, key)
	return nt_in_must_rpc(list("action" = "keyup", "key" = key))

/proc/nt_in_type(client/C, text, submit = 1, nofocus = 1)
	if(submit && istext(text) && length(text))
		// For nonempty submissions, never fall back to unchecked submit=1 and never send
		// Return unless input1 is confirmed focused with exact expected text.
		if(!nt_client_is_active(C))
			CRASH("input type failed: client inactive")
		if(winget(C, "input1", "focus") != "true")
			CRASH("input type failed: input1 not focused before typing")
		winset(C, "input1", list("text" = ""))
		winget(C, "input1", "text")
		if(winget(C, "input1", "focus") != "true")
			CRASH("input type failed: input1 lost focus after clear")
		var/list/treq = list("action" = "type", "text" = url_encode(text), "submit" = 0)
		if(nofocus)
			treq["nofocus"] = 1
		var/got_txt = ""
		var/got_focus = ""
		var/matched = 0
		for(var/attempt = 1 to 3)
			if(!nt_client_is_active(C))
				CRASH("input type failed: client inactive on attempt [attempt]")
			if(attempt > 1)
				nt_in_click_client(C, nt_in_inp_x + 40, nt_in_inp_y + round(nt_in_inp_h / 2), 1)
				winset(C, "input1", list("focus" = "true", "text" = ""))
				winget(C, "input1", "text")
			if(winget(C, "input1", "focus") != "true")
				CRASH("input type failed: input1 not focused on attempt [attempt]")
			nt_in_must_rpc(treq)
			var/wt = 0
			got_txt = ""
			got_focus = ""
			while(wt < 30 && nt_client_is_active(C))
				got_txt = winget(C, "input1", "text")
				got_focus = winget(C, "input1", "focus")
				if(got_txt == text && got_focus == "true")
					matched = 1
					break
				sleep(world.tick_lag)
				wt++
			if(matched)
				break
		if(!nt_client_is_active(C))
			CRASH("input type failed: client inactive before submit")
		if(!matched)
			if(got_focus != "true")
				CRASH("input type failed: input1 lost focus (text='[got_txt]')")
			CRASH("input type failed: input1 text mismatch after 3 attempts (expected='[text]', got='[got_txt]')")
		got_focus = winget(C, "input1", "focus")
		got_txt = winget(C, "input1", "text")
		if(got_focus != "true")
			CRASH("input type failed: input1 lost focus before submit")
		if(got_txt != text)
			CRASH("input type failed: input1 text changed before submit (expected='[text]', got='[got_txt]')")
		return nt_in_key(C, "Return", nofocus)
	var/list/req = list("action" = "type", "text" = url_encode(text), "submit" = submit)
	if(nofocus)
		req["nofocus"] = 1
	return nt_in_must_rpc(req)

/proc/nt_in_open_popup_dm(client/C, dm_x, dm_y, button = 3)
	return nt_in_must_rpc(list(
		"action" = "open_popup",
		"coord" = "dm",
		"x" = dm_x,
		"y" = dm_y,
		"button" = button,
		"inner_w" = nt_in_inner_w,
		"inner_h" = nt_in_inner_h,
		"map_x" = nt_in_map_x,
		"map_y" = nt_in_map_y,
		"map_w" = nt_in_map_w,
		"map_h" = nt_in_map_h
	))

// Verified-click popup probe: returns 1 when popup opened, 0 ONLY when click and before/after
// observations succeeded without opening a popup. Any rejected click, focus/pointer failure,
// invalid observation, or malformed acknowledgement raises a hard CRASH via nt_in_must_rpc.
/proc/nt_in_try_open_popup_dm(client/C, dm_x, dm_y, button = 3, timeout_s = "0.5")
	var/list/ack = nt_in_must_rpc(list(
		"action" = "open_popup",
		"allow_no_popup" = "1",
		"coord" = "dm",
		"x" = dm_x,
		"y" = dm_y,
		"button" = button,
		"inner_w" = nt_in_inner_w,
		"inner_h" = nt_in_inner_h,
		"map_x" = nt_in_map_x,
		"map_y" = nt_in_map_y,
		"map_w" = nt_in_map_w,
		"map_h" = nt_in_map_h,
		"timeout" = timeout_s
	))
	if(ack["clicked"] != "1" || ack["obs_valid"] != "1")
		CRASH("open_popup missing verified click/observation fields: clicked=[ack["clicked"]] obs_valid=[ack["obs_valid"]]")
	if(ack["popup_opened"] == "1")
		return 1
	if(ack["popup_opened"] == "0")
		return 0
	CRASH("open_popup missing popup_opened state: [ack["popup_opened"]]")

// Token-correlated physical F4 barrier: updates active macro F4 to carry a fresh token,
// confirms binding synchronously via winget, sends physical F4, and requires exact token match once.
/proc/nt_in_must_barrier(client/C, timeout_ticks = 60)
	if(!nt_client_is_active(C))
		CRASH("input barrier failed: client inactive")
	if(nt_in_stale_end_hits > 0)
		CRASH("input barrier rejected stale/duplicate marker before sync: [nt_in_stale_end_hits]")
	var/active_m = winget(C, "default", "macro")
	if(istext(active_m) && length(active_m))
		nt_in_active_macro = active_m
	var/tok = nt_client_next_token()
	nt_in_expect_end_tok = tok
	nt_in_end_hits = 0
	var/macro_elem = "[nt_in_active_macro].F4"
	var/want_cmd = "nt-macro-end [tok]"
	winset(C, macro_elem, list("command" = want_cmd))
	var/got_cmd = winget(C, macro_elem, "command")
	if(got_cmd != want_cmd)
		// 516.1668 (report 2980391) breaks .dmf macro readback and dispatch globally; use a
		// tightly scoped neutral corner-turf map-click barrier there while preserving all
		// unrelated callbacks and rejecting duplicate barrier markers.
		if(got_cmd == "" && C.byond_version == 516 && C.byond_build == 1668)
			if(!C.mob)
				CRASH("input barrier fallback click sync failed on 516.1668: missing client mob")
			var/zoom = max(1, round(nt_in_map_w / 160))
			nt_in_barrier_turf = locate(C.mob.x - 2, C.mob.y + 2, C.mob.z)
			if(!nt_in_barrier_turf)
				CRASH("input barrier fallback click sync failed on 516.1668: missing barrier turf")
			nt_in_barrier_client = C
			nt_in_barrier_ix = nt_in_barrier_toggle ? 4 : 12
			nt_in_barrier_iy = 29
			nt_in_barrier_toggle = !nt_in_barrier_toggle
			nt_in_barrier_down_hits = 0
			nt_in_barrier_up_hits = 0
			nt_in_end_hits = 0
			nt_in_barrier_click = 1
			var/bx = (nt_in_barrier_ix - 1) * zoom + 1
			var/by = nt_in_map_h - (32 - nt_in_barrier_iy) * zoom
			nt_in_click_dm(C, bx, by, 1)
			var/bw = 0
			while(bw < timeout_ticks && nt_client_is_active(C))
				if(nt_in_end_hits >= 1)
					break
				sleep(world.tick_lag)
				bw++
			nt_in_barrier_click = 0
			nt_in_barrier_client = null
			nt_in_barrier_turf = null
			nt_in_expect_end_tok = ""
			if(nt_in_end_hits != 1 || nt_in_barrier_down_hits > 1 || nt_in_barrier_up_hits > 1 || nt_in_stale_end_hits > 0)
				CRASH("input barrier fallback click sync failed on 516.1668: expected 1 marker, got [nt_in_end_hits] (down=[nt_in_barrier_down_hits] up=[nt_in_barrier_up_hits] stale=[nt_in_stale_end_hits])")
			return 1
		CRASH("input barrier macro update failed: expected [want_cmd], got [got_cmd]")
	nt_in_key(C, "F4")
	var/waited = 0
	while(waited < timeout_ticks && nt_client_is_active(C))
		if(nt_in_end_hits >= 1)
			break
		sleep(world.tick_lag)
		waited++
	nt_in_expect_end_tok = ""
	if(nt_in_end_hits != 1 || nt_in_stale_end_hits > 0)
		CRASH("input barrier sync failed: expected 1 ack for token [tok], got [nt_in_end_hits] (stale=[nt_in_stale_end_hits])")
	return 1

/proc/nt_in_barrier(client/C, timeout_ticks = 60)
	return nt_in_must_barrier(C, timeout_ticks)

/proc/nt_in_capture_map(client/C, tag = "cap")
	var/out_name = "[tag]_[nt_in_seq + 1].png"
	nt_in_must_rpc(list(
		"action" = "capture_map",
		"out" = out_name,
		"inner_w" = nt_in_inner_w,
		"inner_h" = nt_in_inner_h,
		"map_x" = nt_in_map_x,
		"map_y" = nt_in_map_y,
		"map_w" = nt_in_map_w,
		"map_h" = nt_in_map_h
	))
	// Preserve capture PNG until next reset so failure artifacts retain exact failing frame
	nt_in_temp_caps += out_name
	return icon(file(out_name))

/proc/nt_in_norm_rgb(p)
	if(isnull(p))
		return "#000000"
	var/s = lowertext("[p]")
	if(length(s) >= 7 && copytext(s, 1, 2) == "#")
		return copytext(s, 1, 8)
	return s

/proc/nt_in_icon_solid(hex)
	var/icon/I = icon('fixtures/blank32.png')
	I.DrawBox(hex, 1, 1, 32, 32)
	return I

// Viewport helper: 7x7 map, mob/eye centered at (4,4,1), 5x5 view covers (2,2,1)..(6,6,1)
/proc/nt_vp_turf(col, row)
	return locate(col + 1, row + 1, 1)

/proc/nt_vp_x(col, local_x = 16)
	return (col - 1) * 32 + local_x

/proc/nt_vp_y(row, local_y = 16)
	return (row - 1) * 32 + local_y
