#ifndef CHECK_EQ
#include "runner.dm"
#endif

var/client/nt_client = null
var/nt_client_ref = null
var/nt_client_ready = 0
var/nt_client_seen = 0
var/nt_client_running = 0
var/nt_client_finished = 0
var/nt_client_shutting_down = 0
var/nt_client_disconnected = 0
var/nt_client_extra = 0
var/nt_client_seq = 0
var/nt_client_failure_captured_case = null
var/list/nt_temp_datums = list()
var/list/nt_initial_movables = list()
var/list/nt_open_browsers = list()

#ifndef NT_CUSTOM_CLIENT_UNAVAILABLE
/proc/nt_client_unavailable_reason(id, client/C)
	return null
#endif

/proc/nt_client_timeout_sec()
	var/raw = world.params["client_timeout"]
	if(istext(raw) && length(raw))
		var/n = text2num(raw)
		if(isnum(n) && n > 0)
			return n
	return 45

/proc/nt_client_next_token()
	nt_client_seq++
	return "[nt_client_seq]"

/proc/nt_client_is_active(client/C)
	return C && C == nt_client && !nt_client_disconnected && !nt_client_extra && !nt_client_shutting_down

/proc/nt_track(datum/D)
	if(D)
		nt_temp_datums += D
	return D

/proc/nt_track_browser(window_id)
	if(istext(window_id) && length(window_id) && !(window_id in nt_open_browsers))
		nt_open_browsers += window_id
	return window_id

/proc/nt_clear_temp()
	if(nt_temp_datums)
		for(var/datum/D in nt_temp_datums)
			if(D)
				del(D)
		nt_temp_datums.Cut()

/proc/nt_client_snapshot_movables()
	nt_initial_movables = list()
	for(var/atom/movable/AM in world)
		nt_initial_movables[AM] = 1

/proc/nt_client_clear_world_changes(mob/keep_mob)
	for(var/atom/movable/AM in world)
		if(AM == keep_mob)
			continue
		if(AM in nt_initial_movables)
			continue
		del(AM)

/proc/nt_client_sync(client/C)
	if(!nt_client_is_active(C))
		return null
	var/windows = winget(C, null, "windows")
	if(!nt_client_is_active(C))
		return null
	return windows

/proc/nt_client_capture_failure_context(client/C, case_id)
	if(!nt_client_is_active(C))
		return
	if(case_id && nt_client_failure_captured_case == case_id)
		return
	nt_client_failure_captured_case = case_id
	try
		fdel("client-failure-capture-ack.txt")
		var/windows = winget(C, null, "windows")
		var/focus = winget(C, null, "focus")
		var/lines = "case_id=[case_id]\nwindows=[windows]\nfocus=[focus]\n"
		if(istext(windows) && length(windows))
			for(var/win_id in splittext(windows, ";"))
				var/trimmed = trimtext(win_id)
				if(!length(trimmed))
					continue
				var/state = winget(C, trimmed, "pos;size;is-visible;is-minimized;is-maximized;title")
				lines += "window.[trimmed]=[state]\n"
		lines += "---\n"
		fdel("client-failure-skin.txt")
		text2file(lines, "client-failure-skin.txt")
		if(nt_client_is_active(C))
			winset(C, null, list("command" = ".screenshot auto"))
			nt_client_sync(C)
		var/ack_ticks = 0
		while(!fexists("client-failure-capture-ack.txt") && ack_ticks < 20 && nt_client_is_active(C))
			sleep(1)
			ack_ticks++
	catch(var/exception/e)
		// Never alter test assertions or crash teardown during failure capture.
		e = e

/proc/nt_client_reset_mob(client/C)
	if(!nt_client_is_active(C))
		return 0
	var/mob/old_mob = C.mob
	var/mob/fresh_mob = new world.mob()
	if(world.maxx > 0 && world.maxy > 0 && world.maxz > 0)
		var/tx = max(1, round((world.maxx + 1) / 2))
		var/ty = max(1, round((world.maxy + 1) / 2))
		fresh_mob.loc = locate(tx, ty, 1)
	fresh_mob.overlays.Cut()
	fresh_mob.underlays.Cut()
	fresh_mob.filters = null
	fresh_mob.color = null
	fresh_mob.pixel_x = 0
	fresh_mob.pixel_y = 0
	fresh_mob.pixel_w = 0
	fresh_mob.pixel_z = 0
	C.mob = fresh_mob
	if(old_mob && old_mob != fresh_mob)
		del(old_mob)
	return C.mob == fresh_mob

/proc/nt_client_reset(client/C)
	nt_client_seq++
	nt_clear_temp()
	if(!nt_client_is_active(C))
		return 0
	if(!nt_client_reset_mob(C))
		return 0
	nt_client_clear_world_changes(C.mob)
	if(islist(C.screen))
		C.screen.Cut()
	if(islist(C.images))
		C.images.Cut()
	animate(C, time = 0)
	C.color = null
	C.pixel_x = 0
	C.pixel_y = 0
	C.pixel_w = 0
	C.pixel_z = 0
	C.view = world.view
	C.eye = C.mob
	C.perspective = MOB_PERSPECTIVE
	C.dir = NORTH
	C.mouse_pointer_icon = null
	C.control_freak = 0
	C << sound(null)
	C << browse(null)
	if(nt_open_browsers)
		for(var/win_id in nt_open_browsers)
			C << browse(null, "window=[win_id]")
		nt_open_browsers.Cut()
#ifndef NT_CLIENT_NO_FULL_SKIN_RESET
	winset(C, null, "reset=true")
#endif
	var/windows = nt_client_sync(C)
	if(!istext(windows) || !length(windows) || !nt_client_is_active(C))
		return 0
	var/skin_ok = nt_client_reset_skin(C)
	if(!skin_ok || !nt_client_is_active(C))
		return 0
	return 1

/proc/nt_client_verify(client/C)
	if(!nt_client_is_active(C))
		nt_result("client/connect", "ERROR", "missing active client")
		return 0
	var/wait_ticks = 0
	while(!C.mob && wait_ticks < 20 && nt_client_is_active(C))
		sleep(1)
		wait_ticks++
	if(!nt_client_is_active(C))
		nt_result("client/connect", "ERROR", "client disconnected during attach")
		return 0
	if(!istype(C.mob, /mob))
		nt_result("client/connect", "ERROR", "client failed to attach a mob")
		return 0
	if(!istext(C.key) || findtextEx(C.key, "Guest") != 1)
		nt_result("client/connect", "ERROR", "expected Guest client got [nt_value(C.key)]")
		return 0
	var/actual = "[C.byond_version].[C.byond_build]"
	var/daemon_ver = "[world.byond_version].[world.byond_build]"
	var/compiler_ver = "[DM_VERSION].[DM_BUILD]"
	if(actual != daemon_ver || actual != compiler_ver)
		nt_result("client/version", "ERROR", "client [actual] does not match DM [compiler_ver] / DD [daemon_ver]")
		return 0
	var/expect_build = world.params["expect_build"]
	if(istext(expect_build) && length(expect_build) && actual != expect_build)
		nt_result("client/version", "ERROR", "client [actual] does not match expected [expect_build]")
		return 0
	var/windows = nt_client_sync(C)
	if(!istext(windows) || !length(windows))
		nt_result("client/connect", "ERROR", "skin readiness query failed")
		return 0
	return 1

/proc/nt_client_dispatch()
	if(nt_client_running || nt_client_finished)
		return
	nt_client_running = 1
	var/client/C = nt_client
	if(!nt_client_verify(C))
		nt_client_capture_failure_context(nt_client, "client/connect")
		nt_client_finish_and_exit()
		return
	nt_client_snapshot_movables()
	var/list/queue = nt_queue
	nt_queue = null
	for(var/id in queue)
		if(nt_client_extra)
			nt_result(id, "ERROR", "unexpected extra client")
			break
		if(!nt_client_is_active(nt_client))
			nt_result(id, "ERROR", "client disconnected")
			break
		var/checks_before = nt_checks
		var/reset_ok = 0
		var/reset_err = null
		try
			reset_ok = nt_client_reset(nt_client)
		catch(var/exception/e)
			reset_err = trimtext(e.name)
		if(nt_checks != checks_before)
			nt_result(id, "ERROR", "setup recorded assertions")
			nt_client_capture_failure_context(nt_client, id)
			break
		if(reset_err)
			nt_result(id, "ERROR", "client reset threw [reset_err]")
			nt_client_capture_failure_context(nt_client, id)
			break
		if(!reset_ok)
			nt_result(id, "ERROR", "client reset failed")
			nt_client_capture_failure_context(nt_client, id)
			break
		if(nt_client_extra)
			nt_result(id, "ERROR", "unexpected extra client")
			break
		if(!nt_client_is_active(nt_client))
			nt_result(id, "ERROR", "client disconnected")
			break
		var/probe_checks_before = nt_checks
		var/unavail = null
		var/probe_err = null
		try
			unavail = nt_client_unavailable_reason(id, nt_client)
		catch(var/exception/probe_e)
			probe_err = trimtext(probe_e.name)
		if(nt_checks != probe_checks_before)
			nt_result(id, "ERROR", "availability probe recorded assertions")
			nt_client_capture_failure_context(nt_client, id)
			break
		if(probe_err)
			nt_result(id, "ERROR", "availability probe threw [probe_err]")
			nt_client_capture_failure_context(nt_client, id)
			break
		if(!isnull(unavail) && !istext(unavail))
			nt_result(id, "ERROR", "availability probe returned non-text result")
			nt_client_capture_failure_context(nt_client, id)
			break
		if(nt_client_extra)
			nt_result(id, "ERROR", "unexpected extra client during availability probe")
			break
		if(!nt_client_is_active(nt_client))
			nt_result(id, "ERROR", "client disconnected during availability probe")
			break
		if(istext(unavail) && length(unavail))
			nt_result(id, "UNAVAILABLE", unavail)
			continue
		var/fails_before = nt_counts["FAIL"]
		var/errors_before = nt_counts["ERROR"]
		nt_client_failure_captured_case = null
		nt_run(id, queue[id])
		if((nt_counts["FAIL"] > fails_before || nt_counts["ERROR"] > errors_before) && nt_client_is_active(nt_client))
			nt_client_capture_failure_context(nt_client, id)
		if(nt_client_extra)
			break
		if(nt_client_disconnected && !nt_client_shutting_down)
			break
	nt_clear_temp()
	if(!nt_client_disconnected && !nt_client_extra)
		var/final_ack = nt_client_is_active(nt_client) ? nt_client_sync(nt_client) : null
		if(!istext(final_ack) || !length(final_ack) || !nt_client_is_active(nt_client))
			if(!nt_client_disconnected)
				nt_result("client/disconnect", "ERROR", "client lost before shutdown acknowledgement")
	nt_client_finish_and_exit()

/proc/nt_client_finish_and_exit()
	if(nt_client_finished)
		return
	nt_client_finished = 1
	nt_queue = null
	finish()
	var/client/C = nt_client
	if(C && !nt_client_disconnected)
		fdel("client-quit-requested.txt")
		text2file("1", "client-quit-requested.txt")
		nt_client_shutting_down = 1
		try
			winset(C, null, "command=.quit")
		catch(var/exception/e)
			fdel("client-quit-failed.txt")
			text2file(trimtext(e.name), "client-quit-failed.txt")
		world.nt_client_schedule_shutdown()
	else
		nt_client_shutting_down = 1
		world.nt_client_schedule_shutdown_now()

/proc/nt_client_on_new(client/C)
	if(!C)
		return
	if(nt_client_shutting_down || nt_client_finished)
		try
			winset(C, null, "command=.quit")
		catch(var/exception/e)
			e = e
		return
	if(nt_client_seen)
		nt_client_extra = 1
		if(nt_active)
			nt_exceptions++
			nt_failures += "unexpected extra client"
			nt_details += "client.New  unexpected extra client [C.key]"
		else
			nt_result("client/extra", "ERROR", "unexpected extra client [C.key]")
		try
			winset(C, null, "command=.quit")
		catch(var/exception/e)
			e = e
		if(!nt_client_running)
			nt_client_finish_and_exit()
		return
	nt_client_seen = 1
	nt_client = C
	nt_client_ref = "\ref[C]"
	if(nt_client_ready)
		world.nt_client_begin_dispatch()

/proc/nt_client_on_del(client/C)
	if(!C)
		return
	if(C != nt_client && "\ref[C]" != nt_client_ref)
		return
	nt_client_disconnected = 1
	nt_client = null
	nt_client_ref = null
	if(nt_client_shutting_down)
		return
	if(nt_active)
		nt_exceptions++
		nt_failures += "client disconnected"
		nt_details += "client.Del  client disconnected"
	else if(!nt_client_finished)
		nt_result("client/disconnect", "ERROR", "client disconnected unexpectedly")

/world/proc/nt_client_begin_dispatch()
	spawn(0)
		nt_client_dispatch()

/world/proc/nt_client_signal_ready()
	spawn(0)
		var/wait_ticks = 0
		while(!world.port && wait_ticks < 50 && !nt_client_finished)
			sleep(1)
			wait_ticks++
		if(nt_client_finished)
			return
		if(!world.port || world.port <= 0)
			nt_result("client/connect", "ERROR", "world is not listening on a port")
			nt_client_finish_and_exit()
			return
		fdel("client-ready.txt")
		text2file("[world.port]", "client-ready.txt")

/world/proc/nt_client_watch_timeout(timeout_sec)
	spawn(0)
		var/deadline = world.time + timeout_sec * 10
		var/max_ticks = timeout_sec * 10 + 50
		var/ticks = 0
		while(!nt_client_seen && !nt_client_running && !nt_client_finished)
			if(world.time >= deadline || ticks >= max_ticks)
				nt_result("client/connect", "ERROR", "timed out waiting for client after [timeout_sec]s")
				nt_client_finish_and_exit()
				return
			sleep(1)
			ticks++

/world/proc/nt_client_schedule_shutdown()
	spawn(0)
		var/wait_ticks = 0
		while(!nt_client_disconnected && wait_ticks < 30)
			sleep(1)
			wait_ticks++
		if(!nt_client_disconnected)
			fdel("client-quit-timeout.txt")
			text2file("1", "client-quit-timeout.txt")
		del(world)

/world/proc/nt_client_schedule_shutdown_now()
	spawn(0)
		del(world)

#ifndef NT_CUSTOM_WORLD_NEW
/world/New()
	world.visibility = 0
	world.sleep_offline = 0
	nt_client = null
	nt_client_ref = null
	nt_client_ready = 0
	nt_client_seen = 0
	nt_client_running = 0
	nt_client_finished = 0
	nt_client_shutting_down = 0
	nt_client_disconnected = 0
	nt_client_extra = 0
	nt_client_seq = 0
	nt_temp_datums = list()
	nt_open_browsers = list()
	nt_start()
	nt_queue = list()
	nt_client_register()
	if(world.params["list"] || !nt_queue.len)
		nt_client_finished = 1
		nt_client_shutting_down = 1
		nt_queue = null
		finish()
		del(world)
		return
	..()
	nt_client_ready = 1
	world.nt_client_signal_ready()
	if(nt_client)
		world.nt_client_begin_dispatch()
		return
	world.nt_client_watch_timeout(nt_client_timeout_sec())
#endif

#ifndef NT_CUSTOM_CLIENT_NEW
/client/New()
	..()
	nt_client_on_new(src)
#endif

#ifndef NT_CUSTOM_CLIENT_DEL
/client/Del()
	nt_client_on_del(src)
	return ..()
#endif
