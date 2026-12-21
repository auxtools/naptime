/proc/register_compiler_wave6c()
    test("compiler/typesof/initial_design_path", /proc/w6c_test_initial_design_path, 1772641)
    test("compiler/vars/detached_datum_vars", /proc/w6c_test_detached_datum_vars, 1772641)
    test("compiler/identifiers/block_and_animate_locals", /proc/w6c_test_block_and_animate_locals, 1852548)
    test("compiler/macro/stringify_paste_order", /proc/w6c_test_stringify_paste_order, 2400424)
    test("compiler/vars/global_vs_scoped_statics", /proc/w6c_test_global_vs_scoped_statics, 2830899)

/datum/w6c_design
    var/build_path = /datum

/datum/w6c_design/alpha
    build_path = /obj

/datum/w6c_design/beta
    build_path = /mob

/proc/w6c_test_initial_design_path()
    var/list/paths = typesof(/datum/w6c_design) - /datum/w6c_design
    var/list/live = list()
    var/list/seen_init = list()
    for(var/datum/w6c_design/d as anything in paths)
        seen_init["[d]"] = initial(d.build_path)
        var/datum/w6c_design/inst = new d
        live += inst
        var/datum/w6c_design/temp = new d
        temp.build_path = /area
        del temp
    CHECK_EQ(seen_init["/datum/w6c_design/alpha"], /obj)
    CHECK_EQ(seen_init["/datum/w6c_design/beta"], /mob)
    CHECK_EQ(live.len, 2)
    for(var/datum/w6c_design/kept in live)
        CHECK_EQ(kept.build_path, initial(kept.build_path))
    live.Cut()

/datum/w6c_vars_temp
    var/marker = "initial"

/proc/w6c_make_detached_vars()
    var/datum/w6c_vars_temp/tmp = new
    tmp.marker = "detached"
    return tmp.vars

/proc/w6c_test_detached_datum_vars()
    var/datum/w6c_vars_temp/other = new
    other.marker = "untouched"
    var/list/v = w6c_make_detached_vars()
    CHECK_EQ(v["marker"], "detached")
    v["marker"] = "mutated"
    CHECK_EQ(v["marker"], "mutated")
    CHECK_EQ(other.marker, "untouched")

/datum/w6c_named_target
    var/tag_id = ""

    New(t)
        tag_id = t

    proc/ping(suffix)
        return "[tag_id]:[suffix]"

/proc/w6c_list_named_block()
    var/list/block = list("a", "b", "c")
    var/pos = block.Find("b", 1, 0)
    block.Cut(pos, pos + 1)
    return "[pos]:[block.Join(",")]"

/proc/w6c_list_named_animate()
    var/list/animate = list("x", "y", "z")
    var/pos = animate.Find("y", 1, 0)
    animate.Cut(pos, pos + 1)
    return "[pos]:[animate.Join(",")]"

/proc/w6c_list_named_log()
    var/list/log = list("p", "q", "r")
    var/pos = log.Find("q", 1, 0)
    log.Cut(pos, pos + 1)
    return "[pos]:[log.Join(",")]"

/proc/w6c_list_named_neutral()
    var/list/lst = list("a", "b", "c")
    var/pos = lst.Find("b", 1, 0)
    lst.Cut(pos, pos + 1)
    return "[pos]:[lst.Join(",")]"

/proc/w6c_test_block_and_animate_locals()
    CHECK_EQ(w6c_list_named_block(), "2:a,c")
    CHECK_EQ(w6c_list_named_animate(), "2:x,z")
    CHECK_EQ(w6c_list_named_log(), "2:p,r")
    CHECK_EQ(w6c_list_named_neutral(), "2:a,c")

    var/datum/w6c_named_target/block = new("blk")
    var/datum/w6c_named_target/animate = new("ani")
    var/datum/w6c_named_target/log = new("log")
    var/datum/w6c_named_target/neutral = new("neu")
    CHECK_EQ(block.ping("ok"), "blk:ok")
    CHECK_EQ(animate.ping("ok"), "ani:ok")
    CHECK_EQ(log.ping("ok"), "log:ok")
    CHECK_EQ(neutral.ping("ok"), "neu:ok")

#define W6C_SAYTWICE(t) 2###t
#define W6C_TOTEXT(t) #t
#define W6C_EXPAND_TOTEXT(t) W6C_TOTEXT(t)

/proc/w6c_test_stringify_paste_order()
    CHECK_EQ(W6C_TOTEXT(W6C_SAYTWICE(hi)), "hihi")
    CHECK_EQ(W6C_EXPAND_TOTEXT(W6C_SAYTWICE(hi)), "hihi")

#undef W6C_EXPAND_TOTEXT
#undef W6C_TOTEXT
#undef W6C_SAYTWICE

var/w6c_shared_slot = "global_init"
var/w6c_true_global_only = "g_only"

/datum/w6c_static_a
    var/static/w6c_shared_slot = "type_a"
    var/static/w6c_type_only_static = "type_only"

/datum/w6c_static_b
    var/static/w6c_shared_slot = "type_b"

/proc/w6c_proc_static_read()
    var/static/w6c_shared_slot = "proc_s"
    return w6c_shared_slot

/proc/w6c_proc_only_static_val(reset_val)
    var/static/w6c_proc_only_static = "proc_only"
    if(!isnull(reset_val))
        w6c_proc_only_static = reset_val
    return w6c_proc_only_static

/proc/w6c_test_global_vs_scoped_statics()
    var/datum/w6c_static_a/a = new
    var/datum/w6c_static_b/b = new
    var/saved = w6c_shared_slot
    var/saved_g = w6c_true_global_only
    w6c_shared_slot = "global_mut"
    CHECK_EQ(w6c_shared_slot, "global_mut")
    CHECK_EQ(a.w6c_shared_slot, "type_a")
    CHECK_EQ(a.w6c_type_only_static, "type_only")
    CHECK_EQ(b.w6c_shared_slot, "type_b")
    CHECK_EQ(w6c_proc_static_read(), "proc_s")
    CHECK_EQ(w6c_proc_only_static_val(), "proc_only")
    var/count_in_global = 0
    for(var/k in global.vars)
        if(k == "w6c_shared_slot")
            count_in_global++
    CHECK_EQ(count_in_global, 1)
    CHECK_EQ("w6c_type_only_static" in global.vars, 0)
    CHECK_EQ("w6c_proc_only_static" in global.vars, 0)
    global.vars["w6c_true_global_only"] = "g_via_gvars"
    CHECK_EQ(w6c_true_global_only, "g_via_gvars")
    global.vars["w6c_type_only_static"] = "via_gvars_type"
    CHECK_EQ(a.w6c_type_only_static, "type_only")
    global.vars["w6c_proc_only_static"] = "via_gvars_proc"
    CHECK_EQ(w6c_proc_only_static_val(), "proc_only")
    a.w6c_type_only_static = "type_only"
    w6c_proc_only_static_val("proc_only")
    w6c_true_global_only = saved_g
    w6c_shared_slot = saved
