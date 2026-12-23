// Shared registration-free skin world, fence, parsing, and baseline reset helpers
// used by client/skin.dme and client/skin_wave34.dme (with client/skins/skin.dmf).

/world
	name = "naptime_skin"
	maxx = 25
	maxy = 25
	maxz = 1
	view = 5

var/nt_skin_ack_expected = null
var/nt_skin_ack_seen = 0

/mob/verb/nt_skin_ack(token as text)
	set name = "nt-skin-ack"
	set hidden = 1
	set instant = 1
	if(!usr || !usr.client || !nt_client_is_active(usr.client))
		return
	if(nt_skin_ack_expected && token == nt_skin_ack_expected)
		nt_skin_ack_seen = 1

/proc/nt_skin_fence(client/C)
	if(!nt_client_is_active(C))
		return 0
	var/token = nt_client_next_token()
	nt_skin_ack_expected = token
	nt_skin_ack_seen = 0
	winset(C, null, list("command" = "nt-skin-ack [token]"))
	var/ticks = 0
	while(!nt_skin_ack_seen && ticks < 100 && nt_client_is_active(C))
		sleep(1)
		ticks++
	var/ok = nt_skin_ack_seen
	nt_skin_ack_expected = null
	nt_skin_ack_seen = 0
	return ok

/proc/nt_skin_parse_pair(pair_str, sep)
	if(!istext(pair_str) || !length(pair_str))
		return null
	var/pos = findtextEx(pair_str, sep)
	if(!pos || pos <= 1 || pos >= length(pair_str))
		return null
	var/a_str = copytext(pair_str, 1, pos)
	var/b_str = copytext(pair_str, pos + length(sep))
	var/a = text2num(a_str)
	var/b = text2num(b_str)
	if(!isnum(a) || !isnum(b))
		return null
	if("[a]" != a_str || "[b]" != b_str)
		return null
	return list(a, b)

/proc/nt_skin_split_semi(raw)
	if(!istext(raw) || !length(raw))
		return list()
	var/list/parts = splittext(raw, ";")
	var/list/out = list()
	for(var/item in parts)
		if(length(item))
			out += item
	return out

/proc/nt_skin_verify_baseline(client/C)
	nt_skin_ack_expected = null
	nt_skin_ack_seen = 0
	if(!nt_client_is_active(C))
		return 0
	C.statobj = C.mob
	if(!nt_skin_fence(C))
		return 0
	var/input_txt = winget(C, "skin_input", "text")
	var/label_txt = winget(C, "skin_label", "text")
	var/label_vis = winget(C, "skin_label", "is-visible")
	var/list/win_state = params2list(winget(C, "default", "is-maximized;is-minimized;is-visible;title"))
	if(!nt_client_is_active(C))
		return 0
	return input_txt == "skin-sentinel" \
		&& label_txt == "label-sentinel" \
		&& label_vis == "true" \
		&& win_state["is-maximized"] == "false" \
		&& win_state["is-minimized"] == "false" \
		&& win_state["is-visible"] == "true" \
		&& win_state["title"] == "Naptime Skin"
