/proc/register_preventive_regex_throw()
    test("text/regex/catch_throw", /proc/pw_rx_catch_throw)

var/list/pw_rx_log
var/pw_rx_cb_hits = 0
var/pw_rx_cb_arg = null

/proc/pw_rx_direct_throw()
    pw_rx_log += "enter_direct"
    throw "pw2_rx_err"

/proc/pw_rx_ok_cb(match)
    pw_rx_cb_hits++
    pw_rx_cb_arg = match
    pw_rx_log += "ok:[match]"
    return "OK"

/proc/pw_rx_throw_cb(match)
    pw_rx_cb_hits++
    pw_rx_cb_arg = match
    pw_rx_log += "cb:[match]"
    throw "pw2_rx_err"

/proc/pw_rx_catch_throw()
    // Control 1: direct throw inside try
    pw_rx_log = list()
    pw_rx_cb_hits = 0
    pw_rx_cb_arg = null
    var/d_caught = null
    var/d_count = 0
    try
        pw_rx_direct_throw()
        pw_rx_log += "after_direct"
    catch(var/e_d)
        d_count++
        d_caught = e_d
        pw_rx_log += "catch"
    pw_rx_log += "done"
    CHECK_EQ(d_count, 1)
    CHECK_EQ(d_caught, "pw2_rx_err")
    CHECK_EQ(pw_rx_log.Join(","), "enter_direct,catch,done")

    // Control 2: returning callback producing "x OK y"
    pw_rx_log = list()
    pw_rx_cb_hits = 0
    pw_rx_cb_arg = null
    var/ok_out = regex("ab").Replace("x ab y", /proc/pw_rx_ok_cb)
    CHECK_EQ(ok_out, "x OK y")
    CHECK_EQ(pw_rx_cb_hits, 1)
    CHECK_EQ(pw_rx_cb_arg, "ab")
    CHECK_EQ(pw_rx_log.Join(","), "ok:ab")

    // Trigger: fresh non-global regex.Replace() throwing callback inside try
    pw_rx_log = list()
    pw_rx_cb_hits = 0
    pw_rx_cb_arg = null
    var/t_caught = null
    var/t_count = 0
    try
        regex("ab").Replace("x ab y", /proc/pw_rx_throw_cb)
        pw_rx_log += "after_replace"
    catch(var/e_t)
        t_count++
        t_caught = e_t
        pw_rx_log += "catch"
    pw_rx_log += "done"
    CHECK_EQ(pw_rx_cb_hits, 1)
    CHECK_EQ(pw_rx_cb_arg, "ab")
    CHECK_EQ(t_count, 1)
    CHECK_EQ(t_caught, "pw2_rx_err")
    CHECK_EQ(pw_rx_log.Join(","), "cb:ab,catch,done")
    pw_rx_log = null
