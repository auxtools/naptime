// Proactive SoundQuery(), SOUND_UPDATE, queueing, callbacks, and hearers() test pack
// (Family 6: 06-session-sound.md).
// Split from proactive_session.dm so ci/report.py static client_catalog() assigns
// this case strictly to client/sound.dme with zero duplicate registrations.
// Relies on fixtures/sound/tone_a.wav (2.0s) and fixtures/sound/tone_b.wav (1.0s)
// plus ALSA null PCM capability gating in client/sound.dme.

var/nt_pro_sound_cb_tok = null
var/nt_pro_sound_end_hits = 0
var/nt_pro_sound_preempt_hits = 0

/client/verb/nt_pro_sound_on_end(tok as text)
	set name = "nt-pro-sound-on-end"
	set hidden = 1
	if(!nt_client_is_active(src) || !nt_pro_sound_cb_tok || tok != nt_pro_sound_cb_tok)
		return
	nt_pro_sound_end_hits++

/client/verb/nt_pro_sound_on_preempt(tok as text)
	set name = "nt-pro-sound-on-preempt"
	set hidden = 1
	if(!nt_client_is_active(src) || !nt_pro_sound_cb_tok || tok != nt_pro_sound_cb_tok)
		return
	nt_pro_sound_preempt_hits++

/proc/nt_proactive_sound_register()
	test("client/sound/proactive/channel_update_and_callbacks", /proc/test_proactive_sound_matrix)

/proc/nt_pro_sound_cleanup()
	nt_pro_sound_cb_tok = null
	nt_pro_sound_end_hits = 0
	nt_pro_sound_preempt_hits = 0

/proc/nt_pro_sound_snapshot(client/C)
	var/list/qs = C.SoundQuery()
	if(!islist(qs))
		return null
	var/list/by_ch = list()
	for(var/sound/S in qs)
		by_ch["[S.channel]"] = S
	return by_ch

/proc/nt_pro_sound_wait_ch(client/C, ch, want_present = 1, max_ticks = 25)
	var/ticks = 0
	var/key = "[ch]"
	while(ticks < max_ticks && nt_client_is_active(C))
		var/list/snap = nt_pro_sound_snapshot(C)
		if(!islist(snap))
			return want_present ? null : 0
		var/sound/found = snap[key]
		if(want_present && found)
			return found
		if(!want_present && !found)
			return 1
		sleep(1)
		ticks++
	return want_present ? null : 0

// SoundQuery() channel lifecycle, SOUND_UPDATE pause/resume with witness, wait=1 queue,
// on-preempt callback, 3D/environment send safety, and hearers()/ohearers().
/proc/test_proactive_sound_matrix()
	nt_sound_require_ready()
	var/client/C = nt_client

	// Clean slate and valid list snapshot check
	C << sound(null)
	CHECK_EQ(nt_pro_sound_wait_ch(C, 1, 0), 1)
	CHECK_EQ(islist(nt_pro_sound_snapshot(C)), 1)

	// Stopping an idle channel must not crash (515.1592 guard)
	CHECK_CALL(C << sound(null, channel = 9))

	// Play looping primary channel 1 and witness channel 3; verify both appear in ONE valid snapshot
	C << sound('fixtures/sound/tone_a.wav', repeat = 1, channel = 1, volume = 50)
	C << sound('fixtures/sound/tone_a.wav', repeat = 1, channel = 3, volume = 50)
	var/list/both = null
	var/bticks = 0
	while(bticks < 25 && nt_client_is_active(C))
		var/list/snap = nt_pro_sound_snapshot(C)
		if(islist(snap) && istype(snap["1"], /sound) && istype(snap["3"], /sound))
			both = snap
			break
		sleep(1)
		bticks++
	CHECK_EQ(islist(both), 1)
	if(!both)
		return
	var/sound/s1 = both["1"]
	var/sound/s3 = both["3"]
	CHECK_EQ(s1.channel, 1)
	CHECK_EQ(s1.repeat, 1)
	CHECK_EQ(s1.status, 0)
	CHECK_EQ(s1.len > 0, 1)
	CHECK_EQ(s3.channel, 3)
	CHECK_EQ(s3.len > 0, 1)

	// Pause channel 1 via SOUND_UPDATE | SOUND_PAUSED while preserving repeat = 1;
	// poll until SOUND_PAUSED is observed in the same snapshot as active witness channel 3
	var/sound/u_pause = sound(null, repeat = 1, channel = 1)
	u_pause.status = SOUND_UPDATE | SOUND_PAUSED
	C << u_pause
	var/sound/p1 = null
	var/sound/w_before = null
	var/pt_wait = 0
	while(pt_wait < 20 && nt_client_is_active(C))
		var/list/psnap = nt_pro_sound_snapshot(C)
		if(islist(psnap) && istype(psnap["1"], /sound) && istype(psnap["3"], /sound))
			var/sound/cand = psnap["1"]
			if(cand.status == SOUND_PAUSED)
				p1 = cand
				w_before = psnap["3"]
				break
		sleep(1)
		pt_wait++
	CHECK_EQ(istype(p1, /sound) && p1.status == SOUND_PAUSED, 1)
	CHECK_EQ(istype(w_before, /sound), 1)
	if(!p1 || !w_before)
		return
	var/paused_off = p1.offset
	var/witness_off_before = w_before.offset

	// Wait until witness channel 3 advances and confirm paused channel 1 remained frozen in that snapshot
	var/ticks = 0
	var/witness_advanced = 0
	var/sound/p2 = null
	while(ticks < 20 && nt_client_is_active(C))
		var/list/wsnap = nt_pro_sound_snapshot(C)
		if(islist(wsnap) && istype(wsnap["3"], /sound) && istype(wsnap["1"], /sound))
			var/sound/w_now = wsnap["3"]
			if(w_now.offset != witness_off_before)
				witness_advanced = 1
				p2 = wsnap["1"]
				break
		sleep(1)
		ticks++
	CHECK_EQ(witness_advanced, 1)
	CHECK_EQ(istype(p2, /sound) && p2.status == SOUND_PAUSED, 1)
	CHECK_EQ(p2 ? p2.offset : -2, paused_off)

	// Unpause channel 1, poll cleared status, and confirm offset resumes advancing
	var/sound/u_resume = sound(null, repeat = 1, channel = 1)
	u_resume.status = SOUND_UPDATE
	C << u_resume
	var/sound/r1 = null
	var/rticks = 0
	while(rticks < 20 && nt_client_is_active(C))
		var/list/rsnap = nt_pro_sound_snapshot(C)
		if(islist(rsnap) && istype(rsnap["1"], /sound))
			var/sound/rc = rsnap["1"]
			if(rc.status == 0)
				r1 = rc
				break
		sleep(1)
		rticks++
	CHECK_EQ(istype(r1, /sound) && r1.status == 0 && r1.repeat == 1, 1)
	var/resumed_off = r1 ? r1.offset : -1
	var/resumed_adv = 0
	var/aticks = 0
	while(aticks < 20 && nt_client_is_active(C))
		var/list/asnap = nt_pro_sound_snapshot(C)
		if(islist(asnap) && istype(asnap["1"], /sound))
			var/sound/r2 = asnap["1"]
			if(r2.offset != resumed_off)
				resumed_adv = 1
				break
		sleep(1)
		aticks++
	CHECK_EQ(resumed_adv, 1)

	// Selective stop removes only channel 1 while witness channel 3 remains active
	C << sound(null, channel = 1)
	CHECK_EQ(nt_pro_sound_wait_ch(C, 1, 0), 1)
	var/list/after_stop = nt_pro_sound_snapshot(C)
	CHECK_EQ(islist(after_stop) && istype(after_stop["3"], /sound), 1)

	// wait = 1 queueing on channel 2 reports positive queued wait duration
	C << sound('fixtures/sound/tone_a.wav', wait = 1, channel = 2)
	C << sound('fixtures/sound/tone_b.wav', wait = 1, channel = 2)
	var/sound/q2 = null
	var/qticks = 0
	while(qticks < 20 && nt_client_is_active(C))
		var/list/qsnap = nt_pro_sound_snapshot(C)
		if(islist(qsnap) && istype(qsnap["2"], /sound))
			var/sound/qc = qsnap["2"]
			if(qc.wait > 0)
				q2 = qc
				break
		sleep(1)
		qticks++
	CHECK_EQ(istype(q2, /sound) && q2.wait > 0, 1)

	// sound.params on-preempt callback (515.1638+) with per-attempt token correlation
	if(C.byond_version > 515 || (C.byond_version == 515 && C.byond_build >= 1638))
		var/cbtok = nt_client_next_token()
		nt_pro_sound_cb_tok = cbtok
		nt_pro_sound_end_hits = 0
		nt_pro_sound_preempt_hits = 0
		var/sound/sp = sound('fixtures/sound/tone_a.wav', repeat = 1, channel = 4)
		sp.params = list("on-end" = "nt-pro-sound-on-end [cbtok]", "on-preempt" = "nt-pro-sound-on-preempt [cbtok]")
		C << sp
		CHECK_EQ(istype(nt_pro_sound_wait_ch(C, 4, 1), /sound), 1)
		C << sound('fixtures/sound/tone_b.wav', repeat = 0, channel = 4)
		var/pticks = 0
		while(nt_pro_sound_preempt_hits < 1 && pticks < 30 && nt_client_is_active(C))
			sleep(1)
			pticks++
		// Sync via winget() so any spurious duplicate callback arrives before assertion
		winget(C, null, "windows")
		nt_pro_sound_cb_tok = null
		CHECK_EQ(nt_pro_sound_preempt_hits, 1)
		CHECK_EQ(nt_pro_sound_end_hits, 0)

	// 3D coordinates + environment disable (< -1): crash-safety send boundary only (audible acoustics are interactive_only)
	var/sound/s3d = sound('fixtures/sound/tone_b.wav', channel = 5)
	s3d.x = 2
	s3d.y = 1
	s3d.z = 0
	s3d.falloff = 1
	s3d.environment = -2
	CHECK_CALL(C << s3d)

	// hearers() includes connected client's mob; ohearers() excludes it
	CHECK_EQ(C.mob in hearers(2, C.mob), 1)
	CHECK_EQ(C.mob in ohearers(2, C.mob), 0)

	// Stop all channels cleanly and verify every fixture channel is cleared in a valid snapshot
	C << sound(null)
	CHECK_EQ(nt_pro_sound_wait_ch(C, 1, 0), 1)
	CHECK_EQ(nt_pro_sound_wait_ch(C, 2, 0), 1)
	CHECK_EQ(nt_pro_sound_wait_ch(C, 3, 0), 1)
	CHECK_EQ(nt_pro_sound_wait_ch(C, 4, 0), 1)
	CHECK_EQ(nt_pro_sound_wait_ch(C, 5, 0), 1)
