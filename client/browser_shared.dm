// Shared world, runtime availability probe, and skin reset helpers for the 5 browser suites.
#define FILE_DIR .
#define NT_CUSTOM_CLIENT_UNAVAILABLE
#define NT_CLIENT_NO_FULL_SKIN_RESET
#include "skins/browser.dmf"
#include "../framework/runner.dm"
#include "../framework/client.dm"
#include "browser_helper.dm"

/world
	name = "naptime_browser"
	hub = "Naptime.BrowserTest"
	fps = 20
	maxx = 5
	maxy = 5
	maxz = 1

/proc/nt_client_unavailable_reason(id, client/C)
	if(!nt_client_is_active(C))
		return null
	// Pure DM load_resource/preload_rsc case runs independently of browser JS availability
	if(id == "client/browser/proactive/load_resource_and_preload")
		return null
	nt_browser_probe_runtime(C)
	if(nt_browser_probe_reason)
		return nt_browser_probe_reason
	return null

/proc/nt_client_reset_skin(client/C)
	nt_browser_run_id++
	nt_browser_topic_recording = 0
	nt_browser_raw_topics.Cut()
	nt_browser_onshow_count = 0
	nt_browser_cmd_pings.Cut()
	nt_browser_ready_map.Cut()
	nt_browser_ready_counts.Cut()
	nt_browser_reply_map.Cut()
	nt_browser_reply_counts.Cut()
	nt_browser_seq_counts.Cut()
	nt_browser_unsolicited_count = 0
	nt_browser_last_envelope = null
	nt_browser_bom_results.Cut()
	if(!nt_client_is_active(C))
		return 0
	var/enc_win = html_encode("pop<1>")
	if(winexists(C, enc_win))
		C << browse(null, list2params(list("window" = enc_win)))
	winset(C, "map", "focus=true")
	if(winexists(C, "default.dyn_browser"))
		winset(C, "default.dyn_browser", "parent=")
	if(winexists(C, "browser_a"))
		winset(C, "browser_a", "is-visible=true;show-url=false;show-history=false;auto-format=true")
	if(winexists(C, "browser_b"))
		winset(C, "browser_b", "is-visible=true")
	winset(C, "aux_win", "is-visible=false")
	winset(C, "probe_label", "text=browser-sentinel;is-visible=true")
	winset(C, "probe_btn", "is-checked=false")
	winset(C, "embed_lbl_id", "text=init-id")
	winset(C, "embed_lbl_parent", "text=init-parent")
	winset(C, "hide_target", "is-visible=true")
	if(C.byond_version >= 516 && nt_browser_probe_seen)
		winset(C, null, list("browser-options" = "-byondstorage,-refresh,-find,-devtools,-zoom"))
	var/lbl = winget(C, "probe_label", "text")
	var/hide_vis = winget(C, "hide_target", "is-visible")
	var/btn_chk = winget(C, "probe_btn", "is-checked")
	if(!nt_client_is_active(C))
		return 0
	return lbl == "browser-sentinel" && hide_vis == "true" && btn_chk == "false"

/proc/nt_browser_require_ready()
	if(nt_browser_probe_error)
		CRASH(nt_browser_probe_error)
	if(!nt_browser_probe_seen)
		CRASH("browser runtime probe did not establish readiness")
