// Proactive embedded browser and resource test pack (Family 4: 04-browser-resources.md).
// Included directly by client/browser.dme and registered via nt_proactive_browser_register().

/proc/nt_proactive_browser_register()
	test("client/browser/proactive/browse_lifecycle_and_attrs", /proc/test_proactive_browser_lifecycle)
	test("client/browser/proactive/resources_and_topic_encoding", /proc/test_proactive_browser_resources_topic)
	test("client/browser/proactive/skin_bridge_and_options", /proc/test_proactive_browser_skin_bridge)
	test("client/browser/proactive/load_resource_and_preload", /proc/test_proactive_browser_load_resource)

// 1. Named skin pane, popup lifecycle, skin browser attrs, and popup close isolation
/proc/test_proactive_browser_lifecycle()
	nt_browser_require_ready()
	var/client/C = nt_client

	CHECK_EQ(winexists(C, "browser_a"), "BROWSER")
	var/list/loaded = nt_browser_load(C, "browser_a", "window=browser_a")
	var/gen = loaded["gen"]
	var/marker = "pro_life_[nt_client_next_token()]"
	nt_browser_set_marker(C, "browser_a", "browser_a", gen, marker)
	var/list/echo1 = nt_browser_call(C, "browser_a", "browser_a", gen, "echo", list("text" = "pro-pane-alive"))
	CHECK_EQ(echo1["count"], 1)
	CHECK_EQ(echo1["data"]["dom"], "pro-pane-alive")
	CHECK_EQ(echo1["data"]["marker"], marker)

	// Toggle standard browser skin attributes and confirm round-trip via winget()
	winset(C, "browser_a", "show-url=true;show-history=true;auto-format=false")
	var/list/b_attrs = params2list(winget(C, "browser_a", "show-url;show-history;auto-format"))
	CHECK_EQ(b_attrs["show-url"], "true")
	CHECK_EQ(b_attrs["show-history"], "true")
	CHECK_EQ(b_attrs["auto-format"], "false")
	winset(C, "browser_a", "show-url=false;show-history=false")

	// BYOND 516.1680+ inner-background-color and both is-transparent states
	if(C.byond_version > 516 || (C.byond_version == 516 && C.byond_build >= 1680))
		winset(C, "browser_a", "inner-background-color=#112233;is-transparent=true")
		CHECK_EQ(lowertext(winget(C, "browser_a", "inner-background-color")), "#112233")
		CHECK_EQ(winget(C, "browser_a", "is-transparent"), "true")
		winset(C, "browser_a", "is-transparent=false")
		CHECK_EQ(winget(C, "browser_a", "is-transparent"), "false")

	// Prove browser_a on-show responds to default browse() after hiding before checking popup silence
	var/list/ctrl_b = nt_browser_load(C, "browser_b", "window=browser_b")
	C << browse(null)
	winset(C, "browser_a", "is-visible=false")
	nt_browser_call(C, "browser_b", "browser_b", ctrl_b["gen"], "echo", list("text" = "onshow_hide_sync"))
	var/onshow_before_def = nt_browser_onshow_count
	loaded = nt_browser_load(C, "browser_a", null)
	gen = loaded["gen"]
	nt_browser_set_marker(C, "browser_a", "browser_a", gen, marker)
	nt_browser_call(C, "browser_b", "browser_b", ctrl_b["gen"], "echo", list("text" = "onshow_sync"))
	CHECK_EQ(nt_browser_onshow_count > onshow_before_def, 1)

	// Open popup with explicit options, verify creation attrs, close popup, check silence after barrier
	var/onshow_before_pop = nt_browser_onshow_count
	nt_track_browser("pro_pop")
	var/list/pop = nt_browser_load(C, "pro_pop", "window=pro_pop;size=280x200;can_resize=0")
	var/pop_gen = pop["gen"]
	CHECK_EQ(winexists(C, "pro_pop"), "MAIN")
	CHECK_EQ(winexists(C, "pro_pop.browser"), "BROWSER")
	CHECK_EQ(winget(C, "pro_pop", "is-visible"), "true")
	var/list/pop_attrs = params2list(winget(C, "pro_pop", "can-resize;size"))
	CHECK_EQ(pop_attrs["can-resize"], "false")
	var/list/pop_echo = nt_browser_call(C, "pro_pop.browser", "pro_pop", pop_gen, "echo", list("text" = "pro-pop-ok"))
	CHECK_EQ(pop_echo["count"], 1)
	CHECK_EQ(pop_echo["data"]["dom"], "pro-pop-ok")

	C << browse(null, "window=pro_pop")
	nt_browser_call(C, "browser_b", "browser_b", ctrl_b["gen"], "echo", list("text" = "close_barrier"))
	CHECK_EQ(winget(C, "pro_pop", "is-visible"), "false")
	CHECK_EQ(nt_browser_onshow_count, onshow_before_pop)

	var/list/echo2 = nt_browser_call(C, "browser_a", "browser_a", gen, "echo", list("text" = "pro-still-alive"))
	CHECK_EQ(echo2["count"], 1)
	CHECK_EQ(echo2["data"]["marker"], marker)
	nt_browser_retire_popup(C, "pro_pop")

// 2. browse_rsc() distinct flat aliases (including nested source asset), real missing-image error event, and Topic() encoding + hsrc
/proc/test_proactive_browser_resources_topic()
	nt_browser_require_ready()
	var/client/C = nt_client
	var/tok = nt_client_next_token()
	var/sub_alias = "pro_sub_[tok].png"
	var/probe_alias = "pro_probe_[tok].png"
	var/miss_alias = "missing_404_[tok].png"

	C << browse_rsc('fixtures/browser/sub/sub_icon.png', sub_alias)
	C << browse_rsc('fixtures/browser/probe.png', probe_alias)
	var/body = {"<img id='pro_sub' src='[sub_alias]' />
<img id='pro_probe' src='[probe_alias]' />
<img id='pro_miss' src='[miss_alias]' onerror="window.NT_IMG_ERRORS.pro_miss=1" />"}
	var/list/loaded = nt_browser_load(C, "browser_a", "window=browser_a", "", body)
	var/gen = loaded["gen"]

	var/list/imgs = nt_browser_call(C, "browser_a", "browser_a", gen, "inspect_imgs", list("ids" = list("pro_sub", "pro_probe", "pro_miss"), "sample_rgb" = 1))
	CHECK_EQ(imgs["data"]["pro_sub"]["comp"], 1)
	CHECK_EQ(imgs["data"]["pro_sub"]["w"], 16)
	CHECK_EQ(imgs["data"]["pro_sub"]["h"], 10)
	CHECK_EQ(imgs["data"]["pro_sub"]["rgb"], "0,0,255")
	CHECK_EQ(imgs["data"]["pro_probe"]["comp"], 1)
	CHECK_EQ(imgs["data"]["pro_probe"]["w"], 12)
	CHECK_EQ(imgs["data"]["pro_probe"]["h"], 8)
	CHECK_EQ(imgs["data"]["pro_probe"]["rgb"], "255,0,0")
	CHECK_EQ(imgs["data"]["pro_miss"]["w"], 0)
	CHECK_EQ(imgs["data"]["pro_miss"]["h"], 0)
	CHECK_EQ(imgs["data"]["pro_miss"]["err"], 1)

	// Topic() round-trip with URL-encoded special characters and hsrc \ref[datum], synchronized via browser_b
	var/list/ctrl_b = nt_browser_load(C, "browser_b", "window=browser_b")
	var/datum/nt_browser_target/target = nt_track(new /datum/nt_browser_target())
	target.label = "pro-topic-target"
	nt_browser_raw_topics.Cut()
	nt_browser_topic_recording = 1
	var/topic_url = "byond://?src=\ref[target]&pro_key=a%20b%26c%3Dd&pro_flag=1"
	nt_browser_send(C, "browser_a", "browser_a", gen, "url_winset", list("url" = topic_url))
	var/ticks = 0
	while(nt_browser_raw_topics.len < 1 && ticks < 60 && nt_client_is_active(C))
		sleep(1)
		ticks++
	nt_browser_call(C, "browser_b", "browser_b", ctrl_b["gen"], "echo", list("text" = "pro_topic_fence"))
	nt_browser_topic_recording = 0

	CHECK_EQ(nt_browser_raw_topics.len, 1)
	if(nt_browser_raw_topics.len >= 1)
		var/list/rec = nt_browser_raw_topics[1]
		var/list/hl = rec["list"]
		CHECK_EQ(hl["pro_key"], "a b&c=d")
		CHECK_EQ(hl["pro_flag"], "1")
		CHECK_EQ(rec["hsrc"], target)

	var/list/after_echo = nt_browser_call(C, "browser_a", "browser_a", gen, "echo", list("text" = "post-topic-ok"))
	CHECK_EQ(after_echo["count"], 1)
	CHECK_EQ(after_echo["data"]["dom"], "post-topic-ok")

// 3. Legacy byond://winset/winget URL bridge + 516 WebView2 BYOND API & serverStorage
/proc/test_proactive_browser_skin_bridge()
	nt_browser_require_ready()
	var/client/C = nt_client
	var/v = C.byond_version
	var/b = C.byond_build

	if(v >= 516)
		winset(C, null, list("browser-options" = "+byondstorage"))
		nt_client_sync(C)

	var/pa = nt_browser_get_pane(C, "pa", "160,0", "240x240")
	var/list/loaded = nt_browser_load(C, "nt_pa", "window=[pa]")
	var/gen = loaded["gen"]

	nt_browser_send(C, pa, "nt_pa", gen, "url_winset", list("url" = "byond://winset?id=probe_label&text=pro-url-val"))
	nt_browser_call(C, pa, "nt_pa", gen, "echo", list("text" = "ws_sync"))
	CHECK_EQ(winget(C, "probe_label", "text"), "pro-url-val")

	var/list/wg = nt_browser_call(C, pa, "nt_pa", gen, "url_winget", list("url" = "byond://winget?callback=ntWingetCb&id=probe_label&property=text"))
	nt_browser_call(C, pa, "nt_pa", gen, "echo", list("text" = "wg_recheck_fence"))
	CHECK_EQ(nt_browser_reply_counts[wg["key"]], 1)
	CHECK_EQ(nt_browser_unsolicited_count, 0)
	CHECK_EQ(wg["data"]["text"], "pro-url-val")

	if(v >= 516)
		var/list/br = nt_browser_call(C, pa, "nt_pa", gen, "byond_bridge", list("label_text" = "pro-byond-obj"))
		CHECK_EQ(br["count"], 1)
		CHECK_EQ(br["data"]["true_type"], "boolean")
		CHECK_EQ(br["data"]["true_val"], 1)
		CHECK_EQ(br["data"]["false_type"], "boolean")
		CHECK_EQ(br["data"]["false_val"], 1)
		CHECK_EQ(br["data"]["lbl_text"], "pro-byond-obj")
		CHECK_EQ(br["data"]["has_default_win"], 1)
		CHECK_EQ(winget(C, "probe_label", "text"), "pro-byond-obj")

		if(v > 516 || b >= 1661)
			var/ctok = "pro_cmd_[nt_client_next_token()]"
			nt_browser_cmd_pings.Cut()
			nt_browser_send(C, pa, "nt_pa", gen, "byond_command", list("cmd" = "nt-browser-cmd-ping [ctok]"))
			var/cticks = 0
			while(nt_browser_cmd_pings.len < 1 && cticks < 60 && nt_client_is_active(C))
				sleep(1)
				cticks++
			nt_browser_call(C, pa, "nt_pa", gen, "echo", list("text" = "cmd_fence"))
			CHECK_EQ(nt_browser_cmd_pings.len, 1)
			CHECK_EQ(nt_browser_cmd_pings.len >= 1 ? nt_browser_cmd_pings[1] : null, ctok)

		if(v > 516 || b >= 1680)
			nt_browser_raw_topics.Cut()
			nt_browser_topic_recording = 1
			nt_browser_send(C, pa, "nt_pa", gen, "byond_topic", list("params" = list("pro_bt" = "yes", "num" = "42")))
			var/tticks = 0
			while(nt_browser_raw_topics.len < 1 && tticks < 60 && nt_client_is_active(C))
				sleep(1)
				tticks++
			nt_browser_call(C, pa, "nt_pa", gen, "echo", list("text" = "bt_fence"))
			nt_browser_topic_recording = 0
			CHECK_EQ(nt_browser_raw_topics.len, 1)
			if(nt_browser_raw_topics.len >= 1)
				CHECK_EQ(nt_browser_raw_topics[1]["list"]["pro_bt"], "yes")
				CHECK_EQ(nt_browser_raw_topics[1]["list"]["num"], "42")

		// serverStorage set / empty-string / remove / null distinction with unique key
		var/skey = "pro_st_[nt_client_next_token()]"
		try
			var/list/st_set = nt_browser_call(C, pa, "nt_pa", gen, "storage_op", list("store" = "serverStorage", "op" = "set", "key" = skey, "val" = "pro_v"))
			CHECK_EQ(st_set["data"]["present"], 1)
			CHECK_EQ(st_set["data"]["is_null"], 0)
			CHECK_EQ(st_set["data"]["val"], "pro_v")
			var/list/st_empty = nt_browser_call(C, pa, "nt_pa", gen, "storage_op", list("store" = "serverStorage", "op" = "set", "key" = skey, "val" = ""))
			CHECK_EQ(st_empty["data"]["is_null"], 0)
			CHECK_EQ(st_empty["data"]["val"], "")
			var/list/st_rem = nt_browser_call(C, pa, "nt_pa", gen, "storage_op", list("store" = "serverStorage", "op" = "remove", "key" = skey))
			CHECK_EQ(st_rem["data"]["removed"], 1)
			var/list/st_get = nt_browser_call(C, pa, "nt_pa", gen, "storage_op", list("store" = "serverStorage", "op" = "get", "key" = skey))
			CHECK_EQ(st_get["data"]["is_null"], 1)
		catch(var/exception/e)
			try
				nt_browser_call(C, pa, "nt_pa", gen, "storage_op", list("store" = "serverStorage", "op" = "remove", "key" = skey))
			catch(var/exception/ignored)
				ignored = ignored
			winset(C, null, list("browser-options" = "-byondstorage"))
			throw e

		winset(C, null, list("browser-options" = "-byondstorage"))

// 4. load_resource() and client.preload_rsc boundary checks (DM-only path works even without browser JS)
/proc/test_proactive_browser_load_resource()
	var/client/C = nt_client

	var/orig_preload = C.preload_rsc
	C.preload_rsc = 0
	CHECK_EQ(C.preload_rsc, 0)
	C.preload_rsc = 1
	CHECK_EQ(C.preload_rsc, 1)
	C.preload_rsc = 2
	CHECK_EQ(C.preload_rsc, 2)
	C.preload_rsc = orig_preload

	// Use a distinct asset not referenced by the skin (red16.png), independent of browser JS
	CHECK_CALL(C << load_resource('fixtures/browser/red16.png', 0))
	CHECK_CALL(C << load_resource('fixtures/browser/red16.png', -1))
	CHECK_CALL(C << load_resource('fixtures/browser/red16.png', 5))
	CHECK_EQ(winget(C, "probe_label", "text"), "browser-sentinel")
