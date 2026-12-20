/proc/register_compiler()
#if DM_BUILD < 1690 || DM_BUILD >= 1693
    test("flow/labels/nested_if", /proc/test_flatest_labels_nested_if, 2993712)
#else
    skip("flow/labels/nested_if", "label rejected on 516.1690 through 516.1692", 2993712)
#endif
    test("compiler/continuation/blank_lines", /proc/test_flatest_continuation_blank_lines, 2990026)
    test("compiler/new/list_index", /proc/test_fm_new_list_index, 2971021)
#if DM_BUILD >= 1648
    test("compiler/new/alist_index", /proc/test_fm_new_alist_index, 2967453)
#else
    unsupported("compiler/new/alist_index", "requires 516", 2967453)
#endif
    test("compiler/path/world_node", /proc/test_fe_path_world_node, 2960599)
    test("compiler/division/default", /proc/test_division_default, 2993172)
    test("compiler/division/global", /proc/test_division_global, list(2993172, 2993679))
    test("compiler/division/paren_default", /proc/test_division_paren_default, 2993172)
    test("compiler/division/macro_member", /proc/test_division_macro_member, 2993172)
#if DM_BUILD >= 1690
    test("compiler/division/space_and_var_default", /proc/test_division_space_and_var_default, 2993172)
#else
    skip("compiler/division/space_and_var_default", "compiler rejects spaced and var division defaults before 516.1690", 2993172)
#endif
    test("compiler/for/global_list_control", /proc/test_for_global_list_control, 2935930)
    test("compiler/xref/split_assign", /proc/test_xref_split_assign, 2958638)
    test("compiler/path/same_root_proc", /proc/test_same_root_proc_path, 2965208)
    test("compiler/scope/cross_type_override", /proc/test_cross_type_override, 2942885)
#ifdef HAS_POWER_PRAGMA
    test("compiler/optimize/power", /proc/test_power_optimization, list(2993674, 2992985))
#else
    unsupported("compiler/optimize/power", "requires 516.1690", list(2993674, 2992985))
#endif
#ifdef SAFE_INNER_LABELS
    test("flow/labels/do", /proc/test_do_continue, 2993174)
#else
    skip("flow/labels/do", "unsafe nested labels before 516.1690", 2993174)
#endif
    test("compiler/preprocessor/skipped_raw_string", /proc/test_skipped_raw_string, 2712989)
    test("compiler/calls/static_proc", /proc/test_static_proc_call, 2148512)
#ifdef HAS_FOR_LABELS
    test("flow/labels/nested_list_continue", /proc/test_nested_list_continue, 2584323)
#else
    skip("flow/labels/nested_list_continue", "compiler rejects labeled for on 516.1690", 2584323)
#endif
    test("flow/do_while/continue_cond", /proc/test_do_while_continue_cond, 2390064)
    test("compiler/colon/builtin_proc_as_var", /proc/test_colon_builtin_proc_as_var, 2529906)
    test("calls/named_args/error_recovery", /proc/test_named_args_error_recovery, 2329701)
    test("operators/safe/null_stack_loop", /proc/test_safe_null_stack_loop, 2569765)
    test("operators/safe/assign_rhs_null", /proc/test_safe_assign_rhs_null, 2513020)
    test("operators/safe/member_list_self_var", /proc/test_safe_member_list_self_var, 2714740)
    test("vars/global_world_list", /proc/test_global_world_vars_list, 2320439)
    test("appearance/filters/missing_type_arg", /proc/test_filter_missing_type_arg, 2370795)
    test("compiler/types/return_union", /proc/test_return_type_union, 2920006)
    test("compiler/scope/const_parent_flags", /proc/test_const_parent_flags, 2902796)
    test("compiler/types/safe_istype_infer", /proc/test_safe_istype_infer, 2777389)

var/dividend = 75
var/quotient = dividend/10

/proc/default_fraction(n = dividend/10)
    return n

/proc/test_division_default()
    CHECK_EQ(default_fraction(), 7.5)
    CHECK_EQ(default_fraction(0), 0)
    CHECK_EQ(default_fraction(-1), -1)

/proc/test_division_global()
    CHECK_EQ(quotient, 7.5)
    CHECK_EQ(dividend / 10, 7.5)
    CHECK_EQ(dividend, 75)

var/div_g = 20

/datum/div_holder
    var/wait = 20

var/datum/div_holder/div_source = new
#define DIV_MEMBER (div_source.wait/10)

/proc/default_paren_nospace(n = (div_g/10))
    return n

/proc/default_paren_spaced(n = (div_g / 10))
    return n

/proc/default_macro_member(n = DIV_MEMBER)
    return n

/proc/test_division_paren_default()
    CHECK_EQ(default_paren_nospace(), 2)
    CHECK_EQ(default_paren_spaced(), 2)
    CHECK_EQ(default_paren_nospace(9), 9)

/proc/test_division_macro_member()
    CHECK_EQ(default_macro_member(), 2)
    CHECK_EQ(default_macro_member(9), 9)
    CHECK_EQ(div_source.wait, 20)

#if DM_BUILD >= 1690
var/div_d = 10

/proc/default_div_space(x = div_g/ 10)
    return x

/proc/default_div_var(x = div_source.wait/div_d)
    return x

/proc/test_division_space_and_var_default()
    CHECK_EQ(default_div_space(), 2)
    CHECK_EQ(default_div_space(9), 9)
    CHECK_EQ(default_div_var(), 2)
    CHECK_EQ(default_div_var(9), 9)
#endif

var/list/glob_for_valid = list(1, 2, 3)

/proc/test_for_global_list_control()
    var/list/seen = list()
    for(var/l in glob_for_valid)
        seen += "[l]"
    CHECK_EQ(seen.Join(","), "1,2,3")

/datum/xref_split
    var/datum/xref_split/child/held

    New()
        var/datum/xref_split/child/child
        child = new .child()
        held = child

    child
        var/tag_val = 42

        New()
            return

/proc/test_xref_split_assign()
    var/datum/xref_split/p = new
    CHECK_EQ(istype(p.held, /datum/xref_split/child), 1)
    CHECK_EQ(p.held.tag_val, 42)

/datum/proc/path_base_proc()
    return 1

/mob/proc/path_same_proc()
    return 2

/mob/path_sub/path_base_proc()
    return 3

/mob/path_sub/path_same_proc()
    return 4

/proc/test_same_root_proc_path()
    CHECK_EQ(/mob.proc/path_same_proc, /mob/proc/path_same_proc)
    CHECK_EQ(/mob/path_sub.proc/path_same_proc, /mob/proc/path_same_proc)
    CHECK_EQ(/datum.proc/path_base_proc, /datum/proc/path_base_proc)

/datum/mat_base
    var/color = "#ffffff"

/datum/mat_base/drygrass
    color = "#ffff00"

/datum/woven_item
    var/color = /datum/mat_base/drygrass::color

/proc/test_cross_type_override()
    CHECK_EQ(/datum/mat_base/drygrass::color, "#ffff00")
    CHECK_EQ(/datum/woven_item::color, "#ffff00")
    var/datum/woven_item/item = new
    CHECK_EQ(item.color, "#ffff00")

#ifdef HAS_POWER_PRAGMA
/datum/power
    proc/operator**(exponent)
        return "power"

    proc/operator*(other)
        return "multiply"

/proc/power_default(datum/power/base)
    return base ** 2

#pragma optimize ** off
/proc/power_disabled(datum/power/base)
    return base ** 2

#pragma optimize ** on
/proc/power_restored(datum/power/base)
    return base ** 2

/proc/test_power_optimization()
    var/datum/power/base = new
    var/exponent = 2
    CHECK_EQ(base ** exponent, "power")
    CHECK_EQ(base ** 3, "power")
    CHECK_EQ(power_default(base), "multiply")
    CHECK_EQ(power_disabled(base), "power")
    CHECK_EQ(power_restored(base), "multiply")
#endif

#ifdef SAFE_INNER_LABELS
/proc/test_do_continue()
    var/trace = ""
    for(var/i = 1 to 2)
        var/j = 0
        inner:
            do
                j++
                if(j == 2)
                    continue inner
                trace += "[i][j]"
            while(j < 3)
    CHECK_EQ(trace, "11132123")
#endif

/fe_plane_master
    parent_type = /obj
    plane = -10001

/proc/fe_make_world_plane()
    return new /fe_plane_master/world()

/fe_plane_master
    world
        plane = 4999
    world_plane
        plane = 4999

/proc/test_fe_path_world_node()
    var/obj/a = fe_make_world_plane()
    var/obj/b = new /fe_plane_master/world_plane()
    CHECK_EQ(b.plane, 4999)
    CHECK_EQ(a.plane, 4999)
    del a
    del b

/datum/fm_class
    var/label = ""

/datum/fm_class/alpha
    label = "alpha"

/datum/fm_class/beta
    label = "beta"

/proc/test_fm_new_list_index()
    var/list/classes = list("a" = /datum/fm_class/alpha, "b" = /datum/fm_class/beta)
    var/chosen = classes["a"]
    var/datum/fm_class/ok = new chosen
    CHECK_EQ(istype(ok, /datum/fm_class/alpha), 1)
    CHECK_EQ(ok.label, "alpha")
    del ok
    var/datum/fm_class/direct
    CHECK_CALL(direct = new classes["b"])
    CHECK_EQ(istype(direct, /datum/fm_class/beta), 1)
    del direct

#if DM_BUILD >= 1648
/proc/test_fm_new_alist_index()
    var/alist/classes = alist("a" = /datum/fm_class/alpha, "b" = /datum/fm_class/beta)
    var/chosen = classes["a"]
    var/datum/fm_class/ok = new chosen
    CHECK_EQ(istype(ok, /datum/fm_class/alpha), 1)
    CHECK_EQ(ok.label, "alpha")
    del ok
    var/datum/fm_class/direct
    CHECK_CALL(direct = new classes["b"])
    CHECK_EQ(istype(direct, /datum/fm_class/beta), 1)
    del direct
#endif

datum/flatest_cont_a/\


datum/flatest_cont_b
    var/val = 1

/proc/test_flatest_continuation_blank_lines()
    CHECK_EQ(!isnull(text2path("/datum/flatest_cont_b")), 1)
    CHECK_EQ(text2path("/datum/flatest_cont_a/datum/flatest_cont_b"), null)

#if DM_BUILD < 1690 || DM_BUILD >= 1693
/proc/test_flatest_labels_nested_if()
    var/trace = ""
    var/i = 0
    outer:
        while(i < 3)
            i++
            if(1)
                for(var/j = 1 to 2)
                    if(1)
                        if(1)
                            if(i < 3)
                                trace += "[i][j]"
                                continue outer
                            else
                                trace += "b[i][j]"
                                break outer
    CHECK_EQ(trace, "1121b31")
#endif

/proc/test_skipped_raw_string()
    var/value = "kept"
#if 0
    value = @(xyz)This is textxyz
#endif
    CHECK_EQ(value, "kept")

/datum/static_callee
    proc/static()
        return "ok"

/proc/test_static_proc_call()
    var/inst = new /datum/static_callee
    CHECK_EQ(inst:static(), "ok")

#ifdef HAS_FOR_LABELS
/proc/test_nested_list_continue()
    var/steps = 0
    for(var/outer in list(1, 2))
        middle_loop:
            for(var/mid in list(10, 20))
                for(var/inner in list(100, 200))
                    steps++
                    continue middle_loop
    CHECK_EQ(steps, 4)
#endif

/proc/test_do_while_continue_cond()
    var/count = 0
    do
        count++
        if(count >= 3)
            break
        continue
    while(0)
    CHECK_EQ(count, 1)

/proc/test_colon_builtin_proc_as_var()
    var/list/items = list(list(1, 2, 3))
    var/x = "unset"
    var/caught = 0
    try
        x = items[1]:Copy
    catch
        caught = 1
    CHECK_EQ(caught, 1)
    CHECK_EQ(x, "unset")

/proc/named_target(a = 1, b = 2)
    return a + b

/proc/test_named_args_error_recovery()
    var/caught_bad = 0
    try
        call(/proc/named_target)(arglist(list("missing_arg" = 5)))
    catch
        caught_bad = 1
    CHECK_EQ(caught_bad, 1)
    CHECK_EQ(named_target(3, 4), 7)
    var/caught_order = 0
    try
        call(/proc/named_target)(arglist(list("a" = 3, 4)))
    catch
        caught_order = 1
    CHECK_EQ(caught_order, 1)
    CHECK_EQ(named_target(5, 6), 11)

/datum/safe_loop_box
    proc/noop()
        return 1

/proc/test_safe_null_stack_loop()
    var/datum/safe_loop_box/box = null
    var/total = 0
    for(var/i in 1 to 70000)
        box?.noop()
        total++
    CHECK_EQ(total, 70000)

/datum/safe_rhs_box
    var/z = 0

/proc/test_safe_assign_rhs_null()
    var/datum/safe_rhs_box/invalid = null
    var/result = (invalid?.z = 2)
    CHECK_EQ(result, null)
    var/datum/safe_rhs_box/valid = new
    var/ok = (valid?.z = 2)
    CHECK_EQ(ok, 2)
    CHECK_EQ(valid.z, 2)

/datum/plane_holder
    var/list/alphas = list()

/datum/visor_item

/datum/visor_owner
    var/datum/visor_item/glasses
    var/datum/plane_holder/dark_plane

    New()
        glasses = new
        dark_plane = new

    proc/update_perception()
        dark_plane?.alphas[glasses] = glasses

/proc/test_safe_member_list_self_var()
    var/datum/visor_owner/owner = new
    owner.update_perception()
    CHECK_EQ(owner.dark_plane.alphas[owner.glasses], owner.glasses)

/proc/test_global_world_vars_list()
    var/list/gv = global.vars
    var/list/wv = world.vars
    CHECK_EQ(gv.len > 0, 1)
    CHECK_EQ(wv.len > 0, 1)
    CHECK_EQ(istext(gv.Join(",")), 1)
    CHECK_EQ(istext(wv.Join(",")), 1)

/proc/test_filter_missing_type_arg()
    var/result = "unset"
    var/caught = 0
    try
        result = filter("drop_shadow", x = 2, y = 2, color = "#000")
    catch
        caught = 1
    CHECK_EQ(caught == 1 || isnull(result), 1)

/proc/union_null_text(flag) as null|text
    return flag ? "ok" : null

/proc/union_num_text(flag) as num|text
    return flag ? 42 : "ok"

/proc/test_return_type_union()
    CHECK_EQ(union_null_text(1), "ok")
    CHECK_EQ(union_null_text(0), null)
    CHECK_EQ(union_num_text(1), 42)
    CHECK_EQ(union_num_text(0), "ok")

/datum/flag_parent
    var/flags = (1<<0)|(1<<1)

/datum/flag_parent/child
    flags = parent_type::flags &~ (1<<0)

/proc/test_const_parent_flags()
    var/datum/flag_parent/p = new
    var/datum/flag_parent/child/c = new
    CHECK_EQ(p.flags, 3)
    CHECK_EQ(c.flags, 2)
    CHECK_EQ(/datum/flag_parent/child::flags, 2)

/datum/istype_leaf

/datum/istype_node
    var/datum/istype_leaf/field
    var/datum/istype_node/child

/proc/test_safe_istype_infer()
    var/datum/istype_node/a = new
    CHECK_EQ(istype(a?.field), 0)
    CHECK_EQ(istype(a?.child?.field), 0)
    CHECK_EQ(istype(a.child?.field), 0)
    a.field = new
    a.child = new
    CHECK_EQ(istype(a?.field), 1)
    CHECK_EQ(istype(a?.child?.field), 0)
    CHECK_EQ(istype(a.child?.field), 0)
    a.child.field = new
    CHECK_EQ(istype(a?.child?.field), 1)
    CHECK_EQ(istype(a.child?.field), 1)
    var/datum/istype_node/none = null
    CHECK_EQ(istype(none?.field), 0)
    CHECK_EQ(istype(none?.child?.field), 0)
