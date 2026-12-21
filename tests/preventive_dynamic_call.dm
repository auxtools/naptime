/proc/register_preventive_dynamic_call()
    test("calls/dynamic/catch_throw", /proc/pw_dyn_call_catch_throw)
    test("calls/dynamic/catch_runtime", /proc/pw_dyn_call_catch_runtime)

/datum/pw_dyn_try_target
    var/id = "t1"

    proc/ok_with(list/log, tag, val)
        log += "ok:[id]:[tag]:[val]"
        return "ret:[id]:[tag]:[val]"

    proc/throw_with(list/log, tag, val)
        log += "enter:[id]:[tag]:[val]"
        throw "dyn_boom"

    proc/crash_with(list/log, tag, val)
        log += "enter:[id]:[tag]:[val]"
        CRASH("dyn_crash")

/proc/pw_dyn_helper_direct_throw(datum/pw_dyn_try_target/t, list/log, tag, val)
    t.throw_with(log, tag, val)
    log += "after_inner"

/proc/pw_dyn_helper_arglist_throw(datum/pw_dyn_try_target/t, list/log, tag, val)
    var/list/packed = list(log, tag, val)
    call(t, /datum/pw_dyn_try_target/proc/throw_with)(arglist(packed))
    log += "after_inner"

/proc/pw_dyn_helper_pos_throw(datum/pw_dyn_try_target/t, list/log, tag, val)
    call(t, /datum/pw_dyn_try_target/proc/throw_with)(log, tag, val)
    log += "after_inner"

/proc/pw_dyn_helper_direct_crash(datum/pw_dyn_try_target/t, list/log, tag, val)
    t.crash_with(log, tag, val)
    log += "after_inner"

/proc/pw_dyn_helper_arglist_crash(datum/pw_dyn_try_target/t, list/log, tag, val)
    var/list/packed = list(log, tag, val)
    call(t, /datum/pw_dyn_try_target/proc/crash_with)(arglist(packed))
    log += "after_inner"

/proc/pw_dyn_helper_pos_crash(datum/pw_dyn_try_target/t, list/log, tag, val)
    call(t, /datum/pw_dyn_try_target/proc/crash_with)(log, tag, val)
    log += "after_inner"

/proc/pw_dyn_call_catch_throw()
    var/datum/pw_dyn_try_target/t = new

    // Ordinary successful return controls: direct, arglist, positional
    var/list/ok_log = list()
    CHECK_EQ(t.ok_with(ok_log, "dir", 7), "ret:t1:dir:7")
    CHECK_EQ(call(t, /datum/pw_dyn_try_target/proc/ok_with)(arglist(list(ok_log, "arg", 8))), "ret:t1:arg:8")
    CHECK_EQ(call(t, /datum/pw_dyn_try_target/proc/ok_with)(ok_log, "pos", 9), "ret:t1:pos:9")
    CHECK_EQ(ok_log.Join(","), "ok:t1:dir:7,ok:t1:arg:8,ok:t1:pos:9")

    // Direct dispatch throw control
    var/list/d_log = list()
    var/d_caught = null
    var/d_count = 0
    try
        pw_dyn_helper_direct_throw(t, d_log, "dir", 1)
        d_log += "after_call"
    catch(var/e_d)
        d_count++
        d_caught = e_d
        d_log += "catch"
    d_log += "done"
    CHECK_EQ(d_count, 1)
    CHECK_EQ(d_caught, "dyn_boom")
    CHECK_EQ(d_log.Join(","), "enter:t1:dir:1,catch,done")

    // Packed arglist() dispatch throw control
    var/list/a_log = list()
    var/a_caught = null
    var/a_count = 0
    try
        pw_dyn_helper_arglist_throw(t, a_log, "arg", 2)
        a_log += "after_call"
    catch(var/e_a)
        a_count++
        a_caught = e_a
        a_log += "catch"
    a_log += "done"
    CHECK_EQ(a_count, 1)
    CHECK_EQ(a_caught, "dyn_boom")
    CHECK_EQ(a_log.Join(","), "enter:t1:arg:2,catch,done")

    // Positional member path call(t, /datum/.../proc/...)(args) throw
    var/list/p_log = list()
    var/p_caught = null
    var/p_count = 0
    try
        pw_dyn_helper_pos_throw(t, p_log, "pos", 3)
        p_log += "after_call"
    catch(var/e_p)
        p_count++
        p_caught = e_p
        p_log += "catch"
    p_log += "done"
    CHECK_EQ(p_count, 1)
    CHECK_EQ(p_caught, "dyn_boom")
    CHECK_EQ(p_log.Join(","), "enter:t1:pos:3,catch,done")

    del t

/proc/pw_dyn_call_catch_runtime()
    var/datum/pw_dyn_try_target/t = new

    // Ordinary successful return controls: direct, arglist, positional
    var/list/ok_log = list()
    CHECK_EQ(t.ok_with(ok_log, "dir", 7), "ret:t1:dir:7")
    CHECK_EQ(call(t, /datum/pw_dyn_try_target/proc/ok_with)(arglist(list(ok_log, "arg", 8))), "ret:t1:arg:8")
    CHECK_EQ(call(t, /datum/pw_dyn_try_target/proc/ok_with)(ok_log, "pos", 9), "ret:t1:pos:9")
    CHECK_EQ(ok_log.Join(","), "ok:t1:dir:7,ok:t1:arg:8,ok:t1:pos:9")

    // Direct dispatch CRASH() control
    var/list/d_log = list()
    var/d_is_exc = 0
    var/d_name = null
    var/d_count = 0
    try
        pw_dyn_helper_direct_crash(t, d_log, "dir", 1)
        d_log += "after_call"
    catch(var/exception/e_d)
        d_count++
        d_is_exc = istype(e_d, /exception)
        d_name = trimtext(e_d.name)
        d_log += "catch"
    d_log += "done"
    CHECK_EQ(d_count, 1)
    CHECK_EQ(d_is_exc, 1)
    CHECK_EQ(d_name, "dyn_crash")
    CHECK_EQ(d_log.Join(","), "enter:t1:dir:1,catch,done")

    // Packed arglist() dispatch CRASH() control
    var/list/a_log = list()
    var/a_is_exc = 0
    var/a_name = null
    var/a_count = 0
    try
        pw_dyn_helper_arglist_crash(t, a_log, "arg", 2)
        a_log += "after_call"
    catch(var/exception/e_a)
        a_count++
        a_is_exc = istype(e_a, /exception)
        a_name = trimtext(e_a.name)
        a_log += "catch"
    a_log += "done"
    CHECK_EQ(a_count, 1)
    CHECK_EQ(a_is_exc, 1)
    CHECK_EQ(a_name, "dyn_crash")
    CHECK_EQ(a_log.Join(","), "enter:t1:arg:2,catch,done")

    // Positional member path call(t, /datum/.../proc/...)(args) CRASH()
    var/list/p_log = list()
    var/p_is_exc = 0
    var/p_name = null
    var/p_count = 0
    try
        pw_dyn_helper_pos_crash(t, p_log, "pos", 3)
        p_log += "after_call"
    catch(var/exception/e_p)
        p_count++
        p_is_exc = istype(e_p, /exception)
        p_name = trimtext(e_p.name)
        p_log += "catch"
    p_log += "done"
    CHECK_EQ(p_count, 1)
    CHECK_EQ(p_is_exc, 1)
    CHECK_EQ(p_name, "dyn_crash")
    CHECK_EQ(p_log.Join(","), "enter:t1:pos:3,catch,done")

    del t
