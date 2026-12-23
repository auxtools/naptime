// Dedicated modal-dialog typing helper for client/input_wave23.dme.
// Keeps PR #13's nt_in_type() strictly enforcing focused default.input1 while giving
// modal Win32 input()/verb dialogs a verified owning-window typing path.

/proc/nt_in_prompt_parse_single_wid(windows_str)
	if(!istext(windows_str) || !length(windows_str))
		return ""
	if(findtext(windows_str, ";"))
		return ""
	var/colon = findtext(windows_str, ":")
	if(colon <= 1)
		return ""
	var/wid = copytext(windows_str, 1, colon)
	for(var/i = 1 to length(wid))
		var/ch = text2ascii(wid, i)
		if(ch < 48 || ch > 57)
			return ""
	return wid

/proc/nt_in_prompt_type(client/C, text, submit = 1, pattern = "")
	if(!nt_client_is_active(C))
		CRASH("prompt type failed: client inactive")
	if(!istext(pattern) || !length(trimtext(pattern)))
		CRASH("prompt type failed: missing dialog pattern")
	var/enc_pat = url_encode(pattern)
	var/list/lw = nt_in_rpc(list("action" = "list_windows", "pattern" = enc_pat, "owned" = "1"), 20)
	if(lw["status"] != "ok")
		CRASH("prompt type failed: dialog lookup failed for '[pattern]' ([lw["detail"]])")
	var/cnt = text2num(lw["count"])
	if(cnt != 1)
		CRASH("prompt type failed: expected 1 owned visible dialog for '[pattern]', got [cnt] (windows=[lw["windows"]])")
	var/dlg_wid = nt_in_prompt_parse_single_wid("[lw["windows"]]")
	if(!length(dlg_wid))
		CRASH("prompt type failed: invalid dialog window entry '[lw["windows"]]'")
	if(istext(lw["owner_wid"]) && length(lw["owner_wid"]) && dlg_wid == lw["owner_wid"])
		CRASH("prompt type failed: matched main client window [dlg_wid] instead of dialog '[pattern]'")
	var/list/req = list(
		"action" = "prompt_type",
		"pattern" = enc_pat,
		"prompt_wid" = dlg_wid,
		"text" = url_encode(text),
		"submit" = submit
	)
	var/list/ack = nt_in_must_rpc(req)
	if(ack["prompt_wid"] != dlg_wid)
		CRASH("prompt type failed: echoed prompt_wid mismatch (expected=[dlg_wid], got=[ack["prompt_wid"]])")
	if(!istext(ack["focus_wid"]) || !length(ack["focus_wid"]))
		CRASH("prompt type failed: missing owning focus_wid after typing")
	if(ack["focus_wid"] != dlg_wid && ack["focus_wid"] != ack["wid"])
		CRASH("prompt type failed: focus_wid [ack["focus_wid"]] is neither dialog [dlg_wid] nor owner [ack["wid"]]")
	return ack

// Verified non-pointer command barrier for input_wave23 phases where 516.1668's
// corner-click fallback would hit a shifted eye, held mouse button, or corner HUD/maptext.
// On all other builds, delegates directly to the strict physical F4 token barrier.
var/nt_w23_sync_expect = ""
var/nt_w23_sync_hits = 0
var/nt_w23_sync_stale = 0

/proc/nt_w23_reset_sync()
	nt_w23_sync_expect = ""
	nt_w23_sync_hits = 0
	nt_w23_sync_stale = 0

/client/verb/nt_w23_sync(tok as command_text)
	set name = "nt-w23-sync"
	set hidden = 1
	set instant = 1
	if(src == nt_client && nt_client_is_active(src))
		var/val = trimtext("[tok]")
		if(val == nt_w23_sync_expect && length(nt_w23_sync_expect))
			nt_w23_sync_hits++
		else
			nt_w23_sync_stale++

/proc/nt_w23_barrier(client/C, timeout_ticks = 60)
	if(!nt_client_is_active(C))
		CRASH("input wave23 barrier failed: client inactive")
	if(C.byond_version != 516 || C.byond_build != 1668)
		return nt_in_must_barrier(C, timeout_ticks)
	if(nt_w23_sync_stale > 0)
		CRASH("input wave23 barrier rejected stale/duplicate sync before sync: [nt_w23_sync_stale]")
	var/tok = nt_client_next_token()
	nt_w23_sync_expect = tok
	nt_w23_sync_hits = 0
	// Let any just-injected X11 input enter Dream Seeker's message queue, confirm UI
	// responsiveness, then run a tokenized client command round-trip that leaves the
	// pointer, held buttons, eye, and screen overlays untouched.
	sleep(world.tick_lag)
	winget(C, "default", "title")
	winset(C, null, list("command" = "nt-w23-sync [tok]"))
	var/waited = 0
	while(waited < timeout_ticks && nt_client_is_active(C))
		if(nt_w23_sync_hits >= 1)
			break
		sleep(world.tick_lag)
		waited++
	nt_w23_sync_expect = ""
	if(nt_w23_sync_hits != 1 || nt_w23_sync_stale > 0)
		CRASH("input wave23 barrier sync failed on 516.1668: expected 1 ack for token [tok], got [nt_w23_sync_hits] (stale=[nt_w23_sync_stale])")
	return 1
