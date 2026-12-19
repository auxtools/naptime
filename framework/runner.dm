#define CHECK_EQ(actual, expected) nt_check(actual, expected, #actual, __FILE__, __LINE__)

#define CHECK_VALUE(actual, expected) if(1) { try { nt_check(actual, expected, #actual, __FILE__, __LINE__) } catch(var/exception/nt_error) { nt_call_error(nt_error, __FILE__, __LINE__) } }

#define CHECK_CALL(action) if(1) { try { action; nt_check(1, 1, #action, __FILE__, __LINE__) } catch(var/exception/nt_error) { nt_call_error(nt_error, __FILE__, __LINE__) } }

var/list/nt_ids = list()
var/list/nt_counts = list("PASS" = 0, "FAIL" = 0, "ERROR" = 0, "SKIP" = 0, "UNSUPPORTED" = 0, "UNAVAILABLE" = 0, "XFAIL" = 0, "XPASS" = 0)
var/list/nt_skips = list("UNSUPPORTED" = list(), "UNAVAILABLE" = list())
var/list/nt_failures
var/list/nt_details
var/nt_trace
var/nt_active
var/list/nt_queue
var/nt_selected = 0
var/nt_checks = 0
var/nt_mismatches = 0
var/nt_exceptions = 0

/proc/nt_start()
    nt_trace = world.params["trace"]
    nt_log("naptime  DM [DM_VERSION].[DM_BUILD]  DD [world.byond_version].[world.byond_build]  [world.system_type]")

/proc/nt_value(v)
    if(isnull(v))
        return "null"
    if(istext(v))
        return json_encode(v)
    if(isnum(v))
        return num2text(v, 12)
    if(islist(v))
        return "list([length(v)])"
    if(isturf(v))
        var/turf/t = v
        return "[t.type]([t.x],[t.y],[t.z])"
    if(istype(v, /datum))
        var/datum/d = v
        return "[d.type]"
    var/value = "[v]"
    if(findtextEx(value, "&<proc\[") == 1)
        return "pointer" + copytext(value, findtextEx(value, ">.") + 1)
    return value

/proc/nt_check(actual, expected, expr, source, line)
    nt_checks++
    var/ok = isnull(actual) == isnull(expected) && isnum(actual) == isnum(expected) && istext(actual) == istext(expected) && actual == expected
    if(nt_trace)
        nt_log("CHECK [nt_active] [source]:[line] [ok ? "PASS" : "FAIL"]")
    if(ok)
        return
    nt_mismatches++
    var/message = "[expr] expected [nt_value(expected)] got [nt_value(actual)]"
    nt_failures += message
    nt_details += "[source]:[line]  [message]"

/proc/nt_call_error(exception/e, source, line)
    nt_checks++
    nt_exceptions++
    var/message = trimtext(e.name)
    nt_failures += message
    nt_details += "[source]:[line]  [message]"
    if(nt_trace)
        nt_log("CHECK [nt_active] [source]:[line] ERROR")

/proc/nt_result(id, result, reason)
    nt_counts[result]++
    if(result in nt_skips)
        nt_skips[result][reason]++
    if(world.params["verbose"] || result == "FAIL" || result == "ERROR" || result == "XPASS" || result == "SKIP")
        nt_log("[result] [id][reason ? "  [reason]" : ""]")
        if(nt_details)
            for(var/detail in nt_details)
                nt_log("  [detail]")

/proc/skip(id, reason, report)
    test(id, null, report, reason, "SKIP")

/proc/unsupported(id, reason, report)
    test(id, null, report, reason, "UNSUPPORTED")

/proc/unavailable(id, reason, report)
    test(id, null, report, reason, "UNAVAILABLE")

/proc/test(id, target, report, reason, status)
    if(nt_ids[id])
        nt_result(id, "ERROR", "duplicate id")
        return
    nt_ids[id] = 1
    var/filter = world.params["filter"]
    if(filter && id != filter && (world.params["exact"] || findtextEx(id, "[filter]/") != 1))
        return
    nt_selected++
    if(world.params["list"])
        var/line = "[id][status ? "  [status]  [reason]" : ""]"
        if(report)
            for(var/number in (islist(report) ? report : list(report)))
                line += "  https://www.byond.com/forum/post/[num2text(number, 10)]"
        nt_log(line)
        return
    if(status)
        nt_result(id, status, reason)
        return
    if(nt_queue)
        nt_queue[id] = target
        return
    nt_run(id, target)

/proc/nt_run(id, target)
    nt_failures = list()
    nt_details = list()
    nt_active = id
    var/before = nt_checks
    var/exceptions_before = nt_exceptions
    try
        call(target)()
    catch(var/e)
        nt_exceptions++
        var/message = "threw [nt_value(e)]"
        if(istype(e, /exception))
            var/exception/ex = e
            message = trimtext(ex.name)
            nt_details += ex.file ? "[ex.file]:[ex.line]  [message]" : "[target]  [message]"
        else
            nt_details += message
        nt_failures += message
    nt_active = null
    var/list/known = known_failures(id)
    var/threw = nt_exceptions != exceptions_before
    if(!threw && nt_checks == before)
        nt_result(id, "ERROR", "no checks")
    else if(!nt_failures.len)
        nt_result(id, known ? "XPASS" : "PASS")
    else if(known && nt_matches(known))
        nt_result(id, "XFAIL")
    else
        nt_result(id, threw ? "ERROR" : "FAIL")
    nt_details = null
    nt_failures = null

/proc/nt_matches(list/known)
    if(known.len != nt_failures.len)
        return 0
    for(var/i = 1 to known.len)
        if(known[i] != nt_failures[i])
            return 0
    return 1

/proc/finish()
    if(!nt_selected)
        nt_result("selection", "ERROR", "no cases")
    if(world.params["filter"] && !world.params["verbose"])
        for(var/status in nt_skips)
            for(var/why in nt_skips[status])
                nt_log("[status] [nt_skips[status][why]]  [why]")
    var/result = "PASS"
    if(nt_counts["ERROR"])
        result = "ERROR"
    else if(nt_counts["FAIL"])
        result = "FAIL"
    else if(nt_counts["XPASS"] || nt_counts["SKIP"] || (!world.params["list"] && !nt_counts["PASS"] && !nt_counts["XFAIL"]))
        result = "NEUTRAL"
    if(world.params["list"])
        nt_log("[nt_selected] cases")
    else
        nt_log("[nt_counts["PASS"]] passed  [nt_counts["FAIL"]] failed  [nt_counts["ERROR"]] errors  [nt_counts["XFAIL"]] known  [nt_counts["XPASS"]] unexpected passes  [nt_counts["SKIP"]] skipped  [nt_counts["UNSUPPORTED"]] unsupported  [nt_counts["UNAVAILABLE"]] unavailable")
        if(world.params["verbose"])
            nt_log("[nt_checks] checks  [nt_mismatches] mismatches  [nt_exceptions] exceptions")
    nt_log("RESULT [result]")
    nt_log("DONE")

/proc/nt_log(message)
    if(world.byond_version == 516 && world.byond_build == 1665)
        text2file(message, "naptime.log")
    else
        world.log << message

#ifndef NT_CUSTOM_ERROR
/world/Error(exception/e)
    nt_world_error(e)
#endif

/proc/nt_world_error(exception/e)
    var/message = istype(e) ? trimtext(e.name) : nt_value(e)
    if(nt_active)
        nt_exceptions++
        nt_failures += "uncaught [message]"
        nt_details += "world.Error  uncaught [message]"
    else
        nt_result("world", "ERROR", message)
