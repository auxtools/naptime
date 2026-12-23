// Shared browser transport, runtime probe, and fixture helpers for client/browser.dme.

var/nt_browser_run_id = 0
var/nt_browser_gen_seq = 0

var/nt_browser_probe_done = 0
var/nt_browser_probe_seen = 0
var/nt_browser_probe_malformed = 0
var/nt_browser_probe_token = null
var/nt_browser_probe_gen = null
var/nt_browser_probe_has_byond = 0
var/nt_browser_probe_ua = ""
var/nt_browser_probe_reason = null
var/nt_browser_probe_error = null

var/list/nt_browser_ready_map = list()
var/list/nt_browser_ready_counts = list()
var/list/nt_browser_reply_map = list()
var/list/nt_browser_reply_counts = list()
var/list/nt_browser_seq_counts = list()
var/nt_browser_unsolicited_count = 0
var/nt_browser_last_envelope = null
var/list/nt_browser_pool_ids = list()
var/nt_browser_pool_seq = 0

var/nt_browser_topic_recording = 0
var/list/nt_browser_raw_topics = list()
var/nt_browser_onshow_count = 0
var/list/nt_browser_cmd_pings = list()
var/list/nt_browser_bom_results = list()

/datum/nt_browser_target
	var/label = "target"

/datum/nt_browser_pane_guard
	var/client/owner
	var/ctrl_id

/datum/nt_browser_pane_guard/New(client/C, id)
	..()
	owner = C
	ctrl_id = id

/datum/nt_browser_pane_guard/Del()
	if(owner && ctrl_id && nt_client_is_active(owner))
		try
			winset(owner, "map", "focus=true")
			winset(owner, ctrl_id, "is-visible=false")
		catch(var/exception/e)
			e = e
	owner = null
	ctrl_id = null
	..()

/mob/verb/nt_browser_onshow()
	set name = "nt-browser-onshow"
	set hidden = 1
	if(!usr || !usr.client || !nt_client_is_active(usr.client))
		return
	nt_browser_onshow_count++

/mob/verb/nt_browser_cmd_ping(token as text)
	set name = "nt-browser-cmd-ping"
	set hidden = 1
	if(!usr || !usr.client || !nt_client_is_active(usr.client))
		return
	nt_browser_cmd_pings += token

/client/Topic(href, href_list, hsrc)
	if(!nt_client_is_active(src))
		return ..()
	if("nt_probe" in href_list)
		if(href_list["nt_probe"] == "ready" && nt_browser_probe_token && href_list["token"] == nt_browser_probe_token && href_list["gen"] == nt_browser_probe_gen)
			nt_browser_probe_seen++
			nt_browser_probe_has_byond = text2num(href_list["byond_obj"]) || 0
			nt_browser_probe_ua = href_list["ua"] || ""
		else
			nt_browser_probe_malformed++
		return
	if(href_list["nt_bom_ok"])
		var/kind = href_list["kind"] || "unknown"
		nt_browser_bom_results[kind] = list(
			"text" = href_list["nt_bom_ok"],
			"lead_bom" = text2num(href_list["lead_bom"]) || 0,
			"c0" = text2num(href_list["c0"]) || 0,
			"codes" = href_list["codes"] || "",
		)
		return
	if(href_list["nt_browser"])
		var/raw = href_list["nt_browser"]
		var/list/env = null
		try
			env = json_decode(raw)
		catch(var/exception/e)
			e = e
			env = null
		if(islist(env) && "[env["run"]]" == "[nt_browser_run_id]")
			nt_browser_last_envelope = env
			var/pane = "[env["pane"]]"
			var/gen = "[env["generation"]]"
			var/seq = "[env["seq"]]"
			var/kind = "[env["kind"]]"
			if(kind == "ready" && seq == "0")
				var/rkey = "[pane]:[gen]"
				nt_browser_ready_counts[rkey] = (nt_browser_ready_counts[rkey] || 0) + 1
				if(!(rkey in nt_browser_ready_map))
					nt_browser_ready_map[rkey] = env
			else
				nt_browser_seq_counts[seq] = (nt_browser_seq_counts[seq] || 0) + 1
				if(kind == "unsolicited")
					nt_browser_unsolicited_count++
				var/key = "[pane]:[gen]:[seq]"
				nt_browser_reply_counts[key] = (nt_browser_reply_counts[key] || 0) + 1
				if(!(key in nt_browser_reply_map))
					nt_browser_reply_map[key] = env
		return
	if(nt_browser_topic_recording)
		nt_browser_raw_topics += list(list("href" = href, "list" = href_list, "hsrc" = hsrc))
		return
	return ..()

/proc/nt_browser_make_pane(client/C, parent_id, ctrl_name, pos = "160,0", size = "240x240")
	var/full_id = "[parent_id].[ctrl_name]"
	var/actual_pos = (parent_id == "default" && pos == "160,0") ? "160,240" : pos
	if(winexists(C, full_id))
		winset(C, "map", "focus=true")
		C << browse(null, "window=[full_id]")
		nt_client_sync(C)
		sleep(2)
		winset(C, full_id, "parent=")
		nt_client_sync(C)
		sleep(1)
	winset(C, full_id, "type=browser;parent=[parent_id];pos=[actual_pos];size=[size];is-visible=true")
	nt_client_sync(C)
	sleep(5)
	nt_track(new /datum/nt_browser_pane_guard(C, full_id))
	return full_id

/proc/nt_browser_retire_popup(client/C, pop_id)
	if(!nt_client_is_active(C) || !pop_id)
		return
	try
		winset(C, "map", "focus=true")
		C << browse(null, "window=[pop_id]")
	catch(var/exception/e)
		e = e

/proc/nt_browser_get_pane(client/C, slot = "pa", pos = "160,0", size = "240x240")
	var/full_id = (slot == "pb") ? "browser_b" : "browser_a"
	winset(C, full_id, "is-visible=true")
	return full_id

/proc/nt_browser_retire_pool(client/C)
	return

/proc/nt_browser_next_gen()
	nt_browser_gen_seq++
	return "[nt_browser_gen_seq]"

/proc/nt_browser_build_harness_html(run_id, pane_id, gen_id, head_extra = "", body_extra = "")
	var/tpl = @{"<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8" />
<title>NTBrowser</title>
__HEAD_EXTRA__
<script>
window.NT_RUN = "__RUN__";
window.NT_PANE = "__PANE__";
window.NT_GEN = "__GEN__";
window.NT_DM_MARKER = "";
window.NT_RAW_CALLS = 0;
window.NT_RAW_LAST = null;
window.NT_READY_WIN = 0;
window.NT_READY_DOC = 0;
window.NT_IMG_ERRORS = {};
window.NT_PENDING_WG_SEQ = null;
window.NT_LAST_WG_SEQ = null;
window.NT_PENDING_CROSS_SEQ = null;
window.NT_LAST_CROSS_SEQ = null;

if (window.addEventListener) {
	window.addEventListener('byond-ready', function() { window.NT_READY_WIN++; });
}
if (document.addEventListener) {
	document.addEventListener('byond-ready', function() { window.NT_READY_DOC++; });
}

function ntSendEnv(seq, kind, action, data) {
	var env = {
		run: window.NT_RUN,
		pane: window.NT_PANE,
		generation: window.NT_GEN,
		seq: String(seq),
		kind: kind,
		action: action,
		data: data
	};
	if (window.BYOND && typeof window.BYOND.topic === 'function') {
		window.BYOND.topic({ nt_browser: JSON.stringify(env) });
		return;
	}
	window.location = 'byond://?nt_browser=' + encodeURIComponent(JSON.stringify(env));
}

function ntRawEcho(v) {
	window.NT_RAW_CALLS++;
	window.NT_RAW_LAST = String(v);
	var codes = [];
	for (var i = 0; i < window.NT_RAW_LAST.length; i++) {
		codes.push(window.NT_RAW_LAST.charCodeAt(i));
	}
	var el = document.getElementById('nt_echo');
	if (el) el.textContent = window.NT_RAW_LAST;
	ntSendEnv('raw_echo', 'result', 'raw_echo', {
		calls: window.NT_RAW_CALLS,
		text: window.NT_RAW_LAST,
		codes: codes.join(','),
		dom: el ? el.textContent : ''
	});
}

function ntWingetCb(data) {
	if (window.NT_PENDING_WG_SEQ) {
		var seq = window.NT_PENDING_WG_SEQ;
		window.NT_PENDING_WG_SEQ = null;
		ntSendEnv(seq, 'result', 'winget_url', data || {});
	} else if (window.NT_LAST_WG_SEQ) {
		ntSendEnv(window.NT_LAST_WG_SEQ, 'unsolicited', 'winget_url', data || {});
	} else {
		ntSendEnv('unsolicited_wg', 'unsolicited', 'winget_url', data || {});
	}
}

function ntCrossWingetCb(data) {
	if (window.NT_PENDING_CROSS_SEQ) {
		var seq = window.NT_PENDING_CROSS_SEQ;
		window.NT_PENDING_CROSS_SEQ = null;
		ntSendEnv(seq, 'result', 'cross_winget', data || {});
	} else if (window.NT_LAST_CROSS_SEQ) {
		ntSendEnv(window.NT_LAST_CROSS_SEQ, 'unsolicited', 'cross_winget', data || {});
	} else {
		ntSendEnv('unsolicited_cross_wg', 'unsolicited', 'cross_winget', data || {});
	}
}

function ntSampleImgRgb(img) {
	try {
		var c = document.createElement('canvas');
		c.width = img.naturalWidth || 1;
		c.height = img.naturalHeight || 1;
		var ctx = c.getContext('2d');
		ctx.drawImage(img, 0, 0);
		var px = ctx.getImageData(Math.floor(c.width / 2), Math.floor(c.height / 2), 1, 1).data;
		return px[0] + ',' + px[1] + ',' + px[2];
	} catch (e) {
		return 'ERR:' + e;
	}
}

function ntReceive(raw) {
	var msg;
	try {
		if (typeof raw === 'string' && raw.charAt(0) === '%') {
			raw = decodeURIComponent(raw);
		}
		msg = JSON.parse(raw);
	} catch (e) {
		ntSendEnv('parse', 'error', 'parse', { err: String(e), raw: String(raw) });
		return;
	}
	if (String(msg.run) !== window.NT_RUN || String(msg.pane) !== window.NT_PANE || String(msg.generation) !== window.NT_GEN) {
		return;
	}
	var seq = String(msg.seq);
	var action = String(msg.action);
	var data = msg.data || {};
	try {
		if (action === 'set_marker') {
			window.NT_DM_MARKER = String(data.marker || '');
			ntSendEnv(seq, 'result', action, { marker: window.NT_DM_MARKER });
		} else if (action === 'echo') {
			var el = document.getElementById('nt_echo');
			if (el) el.textContent = String(data.text || '');
			ntSendEnv(seq, 'result', action, {
				text: data.text,
				dom: el ? el.textContent : '',
				marker: window.NT_DM_MARKER
			});
		} else if (action === 'inspect_imgs') {
			var ids = data.ids || [];
			var out = {};
			for (var i = 0; i < ids.length; i++) {
				var im = document.getElementById(ids[i]);
				if (!im) {
					out[ids[i]] = { missing: 1 };
				} else {
					var info = {
						w: im.naturalWidth || 0,
						h: im.naturalHeight || 0,
						comp: im.complete ? 1 : 0,
						err: window.NT_IMG_ERRORS[ids[i]] ? 1 : 0
					};
					if (data.sample_rgb && info.w > 0 && info.h > 0) {
						info.rgb = ntSampleImgRgb(im);
					}
					out[ids[i]] = info;
				}
			}
			ntSendEnv(seq, 'result', action, out);
		} else if (action === 'inspect_env') {
			var bg = '';
			try { bg = window.getComputedStyle(document.body).backgroundColor; } catch (e) {}
			ntSendEnv(seq, 'result', action, {
				ext_js: typeof window.NT_EXT_JS === 'undefined' ? '' : String(window.NT_EXT_JS),
				ext_mjs: typeof window.NT_EXT_MJS === 'undefined' ? '' : String(window.NT_EXT_MJS),
				bg: bg,
				marker: window.NT_DM_MARKER,
				has_focus: document.hasFocus ? (document.hasFocus() ? 1 : 0) : -1,
				screen_x: typeof window.screenX === 'number' ? window.screenX : -99999,
				screen_y: typeof window.screenY === 'number' ? window.screenY : -99999,
				scroll_y: typeof window.scrollY === 'number' ? window.scrollY : (document.documentElement ? document.documentElement.scrollTop : 0),
				inner_h: window.innerHeight || 0,
				ready_win: window.NT_READY_WIN,
				ready_doc: window.NT_READY_DOC,
				has_byond: typeof window.BYOND === 'object' && window.BYOND ? 1 : 0,
				has_byond_cmd: (window.BYOND && typeof window.BYOND.command === 'function') ? 1 : 0,
				has_byond_topic: (window.BYOND && typeof window.BYOND.topic === 'function') ? 1 : 0,
				js_link: window.NT_JS_LINK || 0,
				onclick_flag: window.NT_ONCLICK || 0
			});
		} else if (action === 'attach_css') {
			var lnk = document.createElement('link');
			lnk.rel = 'stylesheet';
			lnk.href = String(data.href);
			lnk.onload = function() {
				var bg = '';
				try { bg = window.getComputedStyle(document.body).backgroundColor; } catch (e) {}
				ntSendEnv(seq, 'result', action, { loaded: 1, bg: bg, marker: window.NT_DM_MARKER });
			};
			lnk.onerror = function() {
				ntSendEnv(seq, 'result', action, { loaded: 0, bg: '', marker: window.NT_DM_MARKER });
			};
			document.head.appendChild(lnk);
		} else if (action === 'click_local') {
			// Same-document click (hash link, onclick, or javascript: link) that does not navigate away
			var target = document.getElementById(String(data.id));
			if (!target) {
				ntSendEnv(seq, 'error', action, { err: 'missing element ' + data.id });
				return;
			}
			target.click();
			setTimeout(function() {
				var sy = typeof window.scrollY === 'number' ? window.scrollY : (document.documentElement ? document.documentElement.scrollTop : 0);
				var rectTop = -9999;
				var inView = 0;
				if (data.check_el) {
					var ce = document.getElementById(String(data.check_el));
					if (ce && ce.getBoundingClientRect) {
						var r = ce.getBoundingClientRect();
						rectTop = Math.round(r.top);
						inView = (r.top >= 0 && r.top < (window.innerHeight || 0)) ? 1 : 0;
					}
				}
				ntSendEnv(seq, 'result', action, {
					clicked: 1,
					marker: window.NT_DM_MARKER,
					scroll_y: sy,
					rect_top: rectTop,
					in_view: inView,
					js_link: window.NT_JS_LINK || 0,
					onclick_flag: window.NT_ONCLICK || 0
				});
			}, 25);
		} else if (action === 'click_nav') {
			// Navigating click (byond://, bare ?, form submit, or ..); DM synchronizes via independent barrier
			var navTarget = document.getElementById(String(data.id));
			if (!navTarget) {
				ntSendEnv(seq, 'error', action, { err: 'missing element ' + data.id });
				return;
			}
			navTarget.click();
		} else if (action === 'url_winset') {
			// Navigating winset/Topic URL; DM synchronizes via winget or independent barrier
			window.location = String(data.url);
		} else if (action === 'url_winget') {
			window.NT_PENDING_WG_SEQ = seq;
			window.NT_LAST_WG_SEQ = seq;
			window.location = String(data.url);
		} else if (action === 'arm_cross_wg') {
			var cseq = String(data.seq || 'cross_wg');
			window.NT_PENDING_CROSS_SEQ = cseq;
			window.NT_LAST_CROSS_SEQ = cseq;
			ntSendEnv(seq, 'result', action, { armed: cseq });
		} else if (action === 'dup_echo') {
			ntSendEnv(seq, 'result', action, { text: String(data.first || '') });
			setTimeout(function() {
				ntSendEnv(seq, 'result', action, { text: String(data.second || '') });
			}, 40);
		} else if (action === 'wrong_action_reply') {
			ntSendEnv(seq, 'result', 'bogus_action', { ok: 1 });
		} else if (action === 'trigger_unsolicited_wg') {
			window.NT_PENDING_WG_SEQ = null;
			window.NT_LAST_WG_SEQ = null;
			ntWingetCb({ unsolicited: 1 });
		} else if (action === 'byond_bridge') {
			if (!window.BYOND) {
				ntSendEnv(seq, 'error', action, { err: 'missing BYOND object' });
				return;
			}
			window.BYOND.winset('probe_label', { text: String(data.label_text) });
			window.BYOND.winset('probe_btn', { isChecked: true });
			var outObj = {};
			window.BYOND.winget('probe_btn', 'isChecked').then(function(btnTrue) {
				outObj.true_type = typeof btnTrue['is-checked'];
				outObj.true_val = btnTrue['is-checked'] === true ? 1 : 0;
				window.BYOND.winset('probe_btn', { isChecked: false });
				return window.BYOND.winget('probe_btn', 'isChecked');
			}).then(function(btnFalse) {
				outObj.false_type = typeof btnFalse['is-checked'];
				outObj.false_val = btnFalse['is-checked'] === false ? 1 : 0;
				window.BYOND.winset('probe_btn', { isChecked: true });
				return window.BYOND.winget('probe_label', 'text');
			}).then(function(lblRes) {
				outObj.lbl_text = lblRes['text'];
				return window.BYOND.winget(null, 'windows');
			}).then(function(winRes) {
				var wins = (winRes && typeof winRes['windows'] === 'string') ? winRes['windows'].split(';') : [];
				var foundDef = 0;
				for (var wi = 0; wi < wins.length; wi++) {
					if (wins[wi] === 'default') foundDef = 1;
				}
				outObj.has_default_win = foundDef;
				ntSendEnv(seq, 'result', action, outObj);
			}).catch(function(err) {
				ntSendEnv(seq, 'error', action, { err: String(err) });
			});
		} else if (action === 'byond_command') {
			if (!window.BYOND || typeof window.BYOND.command !== 'function') {
				ntSendEnv(seq, 'error', action, { err: 'missing BYOND.command' });
				return;
			}
			window.BYOND.command(String(data.cmd));
		} else if (action === 'byond_topic') {
			if (!window.BYOND || typeof window.BYOND.topic !== 'function') {
				ntSendEnv(seq, 'error', action, { err: 'missing BYOND.topic' });
				return;
			}
			window.BYOND.topic(data.params || {});
		} else if (action === 'burst_winset') {
			var count = Number(data.count) || 50;
			var winId = String(data.win_id);
			var finalX = Number(data.final_x) || 123;
			var finalY = Number(data.final_y) || 77;
			var i = 0;
			var midReads = 0;
			function step() {
				if (i < count) {
					var px = 40 + (i % 5) * 10;
					var py = 40 + (i % 5) * 10;
					window.BYOND.winset(winId, { pos: px + ',' + py });
					i++;
					if (i === 15 || i === 35) {
						window.BYOND.winget(winId, 'pos').then(function(mr) {
							if (mr && mr.pos && typeof mr.pos.x === 'number') midReads++;
							step();
						}).catch(function(err) {
							ntSendEnv(seq, 'error', action, { err: String(err) });
						});
					} else {
						setTimeout(step, 4);
					}
				} else {
					window.BYOND.winset(winId, { pos: finalX + ',' + finalY });
					window.BYOND.winget(winId, 'pos').then(function(res) {
						var p = res && res.pos;
						ntSendEnv(seq, 'result', action, {
							count: count,
							mid_reads: midReads,
							x: p ? p.x : -1,
							y: p ? p.y : -1
						});
					}).catch(function(err) {
						ntSendEnv(seq, 'error', action, { err: String(err) });
					});
				}
			}
			step();
		} else if (action === 'storage_op') {
			var stName = String(data.store || 'serverStorage');
			var st = window[stName];
			if (!st) {
				ntSendEnv(seq, 'result', action, { present: 0 });
				return;
			}
			var op = String(data.op);
			if (op === 'set') {
				Promise.resolve(st.setItem(String(data.key), String(data.val))).then(function() {
					return Promise.resolve(st.getItem(String(data.key)));
				}).then(function(readBack) {
					ntSendEnv(seq, 'result', action, {
						present: 1,
						is_null: (readBack === null || typeof readBack === 'undefined') ? 1 : 0,
						val: (readBack === null || typeof readBack === 'undefined') ? '' : String(readBack)
					});
				}).catch(function(err) {
					ntSendEnv(seq, 'error', action, { err: String(err) });
				});
			} else if (op === 'get') {
				Promise.resolve(st.getItem(String(data.key))).then(function(readBack) {
					ntSendEnv(seq, 'result', action, {
						present: 1,
						is_null: (readBack === null || typeof readBack === 'undefined') ? 1 : 0,
						val: (readBack === null || typeof readBack === 'undefined') ? '' : String(readBack)
					});
				}).catch(function(err) {
					ntSendEnv(seq, 'error', action, { err: String(err) });
				});
			} else if (op === 'remove') {
				Promise.resolve(st.removeItem(String(data.key))).then(function() {
					ntSendEnv(seq, 'result', action, { present: 1, removed: 1 });
				}).catch(function(err) {
					ntSendEnv(seq, 'error', action, { err: String(err) });
				});
			}
		} else {
			ntSendEnv(seq, 'error', action, { err: 'unknown action ' + action });
		}
	} catch (e) {
		ntSendEnv(seq, 'error', action, { err: String(e) });
	}
}

window.NT_READY_SENT = 0;
function ntEmitReadyOnce() {
	if (window.NT_READY_SENT) return;
	window.NT_READY_SENT = 1;
	ntSendEnv(0, 'ready', 'ready', {
		has_byond: typeof window.BYOND === 'object' && window.BYOND ? 1 : 0,
		ready_win: window.NT_READY_WIN,
		ready_doc: window.NT_READY_DOC
	});
}

window.onload = function() {
	if ((typeof window.BYOND === 'object' && window.BYOND) || !window.chrome || !window.chrome.webview) {
		ntEmitReadyOnce();
		return;
	}
	var waited = 0;
	var iv = setInterval(function() {
		waited++;
		if ((typeof window.BYOND === 'object' && window.BYOND) || waited >= 25) {
			clearInterval(iv);
			ntEmitReadyOnce();
		}
	}, 20);
};
</script>
</head>
<body>
<div id="nt_echo"></div>
__BODY_EXTRA__
</body>
</html>"}
	tpl = replacetext(tpl, "__RUN__", "[run_id]")
	tpl = replacetext(tpl, "__PANE__", "[pane_id]")
	tpl = replacetext(tpl, "__GEN__", "[gen_id]")
	tpl = replacetext(tpl, "__HEAD_EXTRA__", head_extra)
	tpl = replacetext(tpl, "__BODY_EXTRA__", body_extra)
	return tpl

/proc/nt_browser_load(client/C, pane_id, browse_opts, head_extra = "", body_extra = "", max_ticks = 200)
	if(!nt_client_is_active(C))
		CRASH("client inactive before loading browser [pane_id]")
	var/gen = null
	var/key = null
	for(var/attempt = 1 to 3)
		if(attempt > 1)
			nt_client_sync(C)
			sleep(2)
		gen = nt_browser_next_gen()
		key = "[pane_id]:[gen]"
		nt_browser_ready_map.Remove(key)
		nt_browser_ready_counts.Remove(key)
		var/html = nt_browser_build_harness_html(nt_browser_run_id, pane_id, gen, head_extra, body_extra)
		if(istext(browse_opts) && length(browse_opts))
			C << browse(html, browse_opts)
		else
			C << browse(html)
		var/ticks = 0
		var/limit = (attempt == 1) ? 70 : ((attempt == 2) ? 90 : max_ticks)
		while(!(key in nt_browser_ready_map) && ticks < limit && nt_client_is_active(C))
			sleep(1)
			ticks++
		if(key in nt_browser_ready_map)
			break
	if(!(key in nt_browser_ready_map))
		CRASH("timed out waiting for ready envelope on [pane_id] gen=[gen]")
	var/list/env = nt_browser_ready_map[key]
	if(env["kind"] != "ready" || env["action"] != "ready")
		CRASH("unexpected ready envelope kind=[env["kind"]] action=[env["action"]]")
	sleep(3)
	return list("gen" = gen, "env" = env, "ready_count" = nt_browser_ready_counts[key])

/proc/nt_browser_send(client/C, ctrl_id, pane_id, gen, action, list/data = null, seq_override = null)
	if(!nt_client_is_active(C))
		CRASH("client inactive before sending browser action [action]")
	var/seq = seq_override || nt_client_next_token()
	var/list/payload = list(
		"run" = "[nt_browser_run_id]",
		"pane" = pane_id,
		"generation" = gen,
		"seq" = seq,
		"kind" = "request",
		"action" = action,
		"data" = data || list(),
	)
	C << output(url_encode(json_encode(payload)), "[ctrl_id]:ntReceive")
	return seq

/proc/nt_browser_call(client/C, ctrl_id, pane_id, gen, action, list/data = null, max_ticks = 160, expected_reply_action = null)
	if(!nt_client_is_active(C))
		CRASH("client inactive before browser call [action]")
	var/want_action = expected_reply_action || (action == "url_winget" ? "winget_url" : action)
	var/can_retry = (action == "echo" || action == "inspect_imgs" || action == "inspect_env" || action == "storage_op")
	var/max_attempts = can_retry ? 3 : 1
	var/seq = null
	var/key = null
	for(var/attempt = 1 to max_attempts)
		if(attempt > 1)
			nt_client_sync(C)
			sleep(2)
		seq = nt_client_next_token()
		key = "[pane_id]:[gen]:[seq]"
		nt_browser_reply_map.Remove(key)
		nt_browser_reply_counts.Remove(key)
		nt_browser_send(C, ctrl_id, pane_id, gen, action, data, seq)
		var/ticks = 0
		var/limit = (attempt == max_attempts) ? max_ticks : ((attempt == 1) ? 45 : 65)
		while(!(key in nt_browser_reply_map) && ticks < limit && nt_client_is_active(C))
			sleep(1)
			ticks++
		if(key in nt_browser_reply_map)
			break
	if(!(key in nt_browser_reply_map))
		CRASH("timed out waiting for reply to [action] on [pane_id] seq=[seq]")
	var/list/env = nt_browser_reply_map[key]
	if(env["kind"] == "error")
		CRASH("browser error in [action]: [json_encode(env["data"])]")
	if(env["kind"] != "result")
		CRASH("unexpected envelope kind [env["kind"]] for [action]")
	if(env["action"] != want_action)
		CRASH("unexpected reply action [env["action"]] expected [want_action]")
	sleep(1)
	return list("env" = env, "data" = env["data"], "count" = nt_browser_reply_counts[key], "seq" = seq, "key" = key)

/proc/nt_browser_wait_key(client/C, pane_id, gen, seq, expected_action, max_ticks = 100)
	var/key = "[pane_id]:[gen]:[seq]"
	var/ticks = 0
	while(!(key in nt_browser_reply_map) && ticks < max_ticks && nt_client_is_active(C))
		sleep(1)
		ticks++
	if(!(key in nt_browser_reply_map))
		CRASH("timed out waiting for reply key [key]")
	var/list/env = nt_browser_reply_map[key]
	if(env["kind"] == "error")
		CRASH("browser error for key [key]: [json_encode(env["data"])]")
	if(env["kind"] != "result" || env["action"] != expected_action)
		CRASH("unexpected envelope for key [key]: kind=[env["kind"]] action=[env["action"]]")
	return list("env" = env, "data" = env["data"], "count" = nt_browser_reply_counts[key], "key" = key)

/proc/nt_browser_set_marker(client/C, ctrl_id, pane_id, gen, marker)
	var/list/res = nt_browser_call(C, ctrl_id, pane_id, gen, "set_marker", list("marker" = marker))
	if(res["data"]["marker"] != marker)
		CRASH("failed to set JS marker on [pane_id]")
	return res

/proc/nt_browser_probe_runtime(client/C)
	if(nt_browser_probe_done)
		return
	if(!nt_client_is_active(C))
		nt_browser_probe_error = "client inactive before browser runtime probe"
		return
	nt_browser_probe_seen = 0
	nt_browser_probe_malformed = 0
	nt_browser_probe_has_byond = 0
	nt_browser_probe_ua = ""
	nt_browser_probe_reason = null
	nt_browser_probe_error = null

	// On BYOND 516 without a WebView2 runtime, instantiating any browser control
	// causes older 516 builds (including 516.1682) to hang during .quit shutdown.
	// Only confirmed 'absent' or 'disabled' host metadata short-circuits here;
	// 'present' and unknown/missing metadata still run the live probe below.
	var/p_wv2_pre = world.params["browser_webview2"]
	if(C.byond_version >= 516)
		if(p_wv2_pre == "absent")
			nt_browser_probe_reason = "WebView2 runtime absent for BYOND 516 browser"
			nt_browser_probe_done = 1
			return
		if(p_wv2_pre == "disabled")
			nt_browser_probe_reason = "WebView2 runtime disabled for BYOND 516 browser"
			nt_browser_probe_done = 1
			return

	// Lazily create browser_a and browser_b only when a live browser probe runs.
	if(!winexists(C, "browser_a"))
		winset(C, "default.browser_a", "type=browser;parent=default;pos=160,0;size=240x240;is-default=true;on-show=nt-browser-onshow;is-visible=true")
	if(!winexists(C, "browser_b"))
		winset(C, "default.browser_b", "type=browser;parent=default;pos=400,0;size=240x240;is-visible=true")
	nt_client_sync(C)
	sleep(4)

	nt_browser_probe_token = "probe_[nt_client_next_token()]"
	nt_browser_probe_gen = nt_browser_next_gen()

	var/probe_html = @{"<!DOCTYPE html>
<html><head><meta charset="utf-8" />
<script>
window.onload = function() {
	var hasByond = (typeof window.BYOND === 'object' && window.BYOND) ? 1 : 0;
	window.location = 'byond://?nt_probe=ready&token=__TOK__&gen=__GEN__&byond_obj=' + hasByond + '&ua=' + encodeURIComponent(navigator.userAgent || '');
};
</script>
</head><body>probe</body></html>"}
	probe_html = replacetext(probe_html, "__TOK__", nt_browser_probe_token)
	probe_html = replacetext(probe_html, "__GEN__", nt_browser_probe_gen)
	var/probe_win = "browser_a"
	C << browse(probe_html, "window=[probe_win]")
	var/probe_limit = (C.byond_version >= 516 && world.params["browser_webview2"] == "present") ? 240 : 140
	var/ticks = 0
	while(!nt_browser_probe_seen && !nt_browser_probe_malformed && ticks < probe_limit && nt_client_is_active(C))
		sleep(1)
		ticks++
	if(nt_client_is_active(C))
		C << browse(null, "window=[probe_win]")
	nt_browser_probe_token = null
	nt_browser_probe_gen = null

	if(!nt_client_is_active(C))
		nt_browser_probe_error = "client disconnected during browser runtime probe"
		return
	if(nt_browser_probe_malformed)
		nt_browser_probe_error = "malformed reply during browser runtime probe"
		nt_browser_probe_done = 1
		return
	if(nt_browser_probe_seen >= 1)
		nt_browser_probe_done = 1
		return

	// Probe timed out on a live Guest. Only confirmed host absence or disablement
	// yields UNAVAILABLE; unknown metadata or a silent provisioned host is an ERROR.
	var/p_wv2 = world.params["browser_webview2"]
	var/p_gecko = world.params["browser_gecko"]
	var/p_mshtml = world.params["browser_mshtml"]
	if(C.byond_version >= 516)
		if(p_wv2 == "absent")
			nt_browser_probe_reason = "WebView2 runtime absent for BYOND 516 browser"
		else if(p_wv2 == "disabled")
			nt_browser_probe_reason = "WebView2 runtime disabled for BYOND 516 browser"
		else if(p_wv2 == "present")
			nt_browser_probe_error = "provisioned WebView2 runtime did not respond to initial probe"
		else
			nt_browser_probe_error = "browser runtime probe timed out with unknown WebView2 metadata"
	else
		if(p_mshtml == "disabled")
			nt_browser_probe_reason = "Trident/mshtml disabled in Wine prefix"
		else if(p_gecko == "absent")
			nt_browser_probe_reason = "Wine Gecko runtime absent for BYOND 515 Trident browser"
		else if(p_gecko == "present" && p_mshtml == "enabled")
			nt_browser_probe_error = "provisioned Wine Gecko runtime did not respond to initial probe"
		else
			nt_browser_probe_error = "browser runtime probe timed out with unknown Trident/Gecko metadata"
	nt_browser_probe_done = 1
