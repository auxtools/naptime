/proc/register_compiler_tail()
    test("compiler/macro/string_concat_savefile_literal", /proc/tail_test_macro_string_concat_savefile, 2581688)
    test("compiler/lists/area_path_initializers_twin", /proc/tail_test_area_path_initializers, 2586072)
    test("flow/iteration/as_anything_identities", /proc/tail_test_for_as_anything_identities, 2621949)
    test("flow/iteration/as_color_command_text", /proc/tail_test_for_as_color_command_text, 2621949)
    test("operators/safe/untyped_same_name_proc", /proc/tail_test_safe_untyped_same_name_proc, 2665357)
    test("compiler/switch/dedented_after_else", /proc/tail_test_switch_dedented_after_else, 2876217)
    test("compiler/scope/global_through_null_parent", /proc/tail_test_global_through_null_parent, 2853662)
    test("atoms/locs/locate_refcount_integrity", /proc/tail_test_atoms_locs_locate_refcount, 1852790)

#define TAIL_DIR_PREFIX "data/saves/"
#define TAIL_JOIN_PATH(F) TAIL_DIR_PREFIX + F
#define TAIL_SF_KEY(K) "prefix_" + #K

/proc/tail_test_macro_string_concat_savefile()
    CHECK_EQ("A" + "B", "AB")
    CHECK_EQ(TAIL_JOIN_PATH("slot.sav"), "data/saves/slot.sav")
    var/savefile/sf = new()
    sf[TAIL_SF_KEY(entry)] << 77
    var/macro_out
    var/lit_out
    sf[TAIL_SF_KEY(entry)] >> macro_out
    sf["prefix_entry"] >> lit_out
    CHECK_EQ(macro_out, 77)
    CHECK_EQ(lit_out, 77)

/area/tail_init_a
/area/tail_init_b

/datum/tail_area_init_only
    var/list/areas = list(/area/tail_init_a, /area/tail_init_b)

/datum/tail_area_init_with_langs
    var/list/areas = list(/area/tail_init_a, /area/tail_init_b)
    var/list/languages = list("common", "sol")

/proc/tail_test_area_path_initializers()
    var/datum/tail_area_init_only/only_h = new
    var/datum/tail_area_init_with_langs/lang_h = new
    CHECK_EQ(only_h.areas.len, 2)
    CHECK_EQ(only_h.areas[1], /area/tail_init_a)
    CHECK_EQ(only_h.areas[2], /area/tail_init_b)
    CHECK_EQ(lang_h.areas.len, 2)
    CHECK_EQ(lang_h.areas[1], /area/tail_init_a)
    CHECK_EQ(lang_h.areas[2], /area/tail_init_b)
    CHECK_EQ(lang_h.languages.Join(","), "common,sol")

/obj/tail_iter_a
/obj/tail_iter_b

/proc/tail_test_for_as_anything_identities()
    var/obj/holder = new
    var/obj/tail_iter_a/a = new(holder)
    var/obj/tail_iter_b/b = new(holder)
    var/list/seen_typed = list()
    for(var/obj/tail_iter_a/o in holder)
        seen_typed += o
    var/list/seen_holder = list()
    for(var/obj/tail_iter_a/o as anything in holder)
        seen_holder += o
    var/list/seen_contents = list()
    for(var/obj/tail_iter_a/o as anything in holder.contents)
        seen_contents += o
    CHECK_EQ(seen_typed.len, 1)
    CHECK_EQ(seen_typed[1], a)
    CHECK_EQ(seen_holder.len, 2)
    CHECK_EQ(a in seen_holder, 1)
    CHECK_EQ(b in seen_holder, 1)
    CHECK_EQ(seen_holder[1] != seen_holder[2], 1)
    CHECK_EQ(seen_contents.len, 2)
    CHECK_EQ(a in seen_contents, 1)
    CHECK_EQ(b in seen_contents, 1)
    CHECK_EQ(seen_contents[1] != seen_contents[2], 1)
    del a
    del b
    del holder

/proc/tail_test_for_as_color_command_text()
    var/obj/tail_iter_a/marker = new
    var/list/mixed = list("alpha", 7, marker, "beta")
    var/list/text_vals = list()
    for(var/x as text in mixed)
        text_vals += istext(x) ? x : (isnum(x) ? "[x]" : "obj")
    var/list/color_vals = list()
    for(var/x as color in mixed)
        color_vals += istext(x) ? x : (isnum(x) ? "[x]" : "obj")
    var/list/cmd_vals = list()
    for(var/x as command_text in mixed)
        cmd_vals += istext(x) ? x : (isnum(x) ? "[x]" : "obj")
    CHECK_EQ(text_vals.Join(","), "alpha,beta")
    CHECK_EQ(color_vals.Join(","), "alpha,beta")
    CHECK_EQ(cmd_vals.Join(","), "alpha,beta")
    del marker

/proc/tail_same_name_op()
    return "global"

/datum/proc/tail_same_name_op()
    return "member"

/proc/tail_test_safe_untyped_same_name_proc()
    var/datum/typed = new
    var/untyped = typed
    CHECK_EQ(tail_same_name_op(), "global")
    CHECK_EQ(typed?.tail_same_name_op(), "member")
    CHECK_EQ(typed?:tail_same_name_op(), "member")
    CHECK_EQ(untyped?:tail_same_name_op(), "member")
    CHECK_EQ(typed.tail_same_name_op(), "member")
    CHECK_EQ(untyped:tail_same_name_op(), "member")

/proc/tail_switch_dedented(n)
    var/out = 0
    switch(n)
        if(1)
            out = 1
        else
            out = 2
    out += 10
    return out

/proc/tail_test_switch_dedented_after_else()
    CHECK_EQ(tail_switch_dedented(1), 11)
    CHECK_EQ(tail_switch_dedented(2), 12)
    CHECK_EQ(tail_switch_dedented(0), 12)

/datum/tail_gtn_y
    var/z = 42

/datum/tail_gtn_x
    var/global/datum/tail_gtn_y/y = new

/datum/tail_gtn_w
    var/datum/tail_gtn_x/x

/proc/tail_test_global_through_null_parent()
    var/datum/tail_gtn_w/w = null
    var/y_val = null
    var/y_err = ""
    try
        y_val = w.x.y
    catch(var/exception/e1)
        y_err = trimtext(e1.name)
    CHECK_EQ(y_err, "")
    CHECK_EQ(istype(y_val, /datum/tail_gtn_y), 1)
    var/z_val = null
    var/z_err = ""
    try
        z_val = w.x.y.z
    catch(var/exception/e2)
        z_err = trimtext(e2.name)
    CHECK_EQ(z_err, "")
    CHECK_EQ(z_val, 42)
    var/datum/tail_gtn_w/w2 = new
    CHECK_EQ(w2.x.y.z, 42)

var/list/tail_locs_global_list = list(1, 2, 3)

/proc/tail_test_atoms_locs_locate_refcount()
    var/turf/home = locate(1, 1, 1)
    var/obj/o = new(home)
    var/list/l1 = o.locs
    var/list/l2 = o.locs
    CHECK_EQ(l1 != l2, 1)
    CHECK_EQ(refcount(l1), 1)
    var/ok = 1
    for(var/i = 1 to 2000)
        var/turf/found = locate(/turf) in o.locs
        if(found != home)
            ok = 0
            break
    CHECK_EQ(ok, 1)
    CHECK_EQ(refcount(l1), 1)
    CHECK_EQ(tail_locs_global_list.Join(","), "1,2,3")
    del o
