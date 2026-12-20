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

    test("appearance/overlays/list_add_sub", /proc/test_overlays_list_add_sub, 1714405)
    test("atoms/locs/repeated_read", /proc/test_atoms_locs_repeated_read, 1852790)
    test("compiler/scope/global_through_null", /proc/test_global_through_null, 2853662)
    test("compiler/strings/global_literal", /proc/test_global_string_literal, list(2762414, 2762861, 2766027))
#if DM_BUILD != 1691
    test("assignment/safe/nested_step_statement", /proc/test_safe_nested_step_statement, 2841585)
    test("operators/safe/expr_results", /proc/test_safe_expr_results, 2641668)
#else
    skip("assignment/safe/nested_step_statement", "unsafe safe-step on 516.1691", 2841585)
    skip("operators/safe/expr_results", "unsafe safe-step on 516.1691", 2641668)
#endif
    test("compiler/src/reassign_var_key", /proc/test_src_reassign_var_key, 2684901)
    test("operators/safe/same_name_proc", /proc/test_safe_same_name_proc, 2665357)
    test("operators/safe/mixed_index", /proc/test_safe_mixed_index, 2662224)
    test("operators/safe/computed_key_list_rhs", /proc/test_safe_computed_key_list_rhs, 2657148)
    test("compiler/preprocessor/skipped_raw_quoted", /proc/test_skipped_raw_quoted, 2640327)
    test("assignment/safe/signed_literal", /proc/test_safe_signed_literal, 2630871)
    test("compiler/macro/escaped_newline_nested", /proc/test_macro_escaped_newline_nested, 2628069)
    test("compiler/macro/raw_string_arg", /proc/test_macro_raw_string_arg, 2623036)
    test("flow/iteration/as_anything", /proc/test_for_as_anything, 2621949)
    test("compiler/lists/area_path_initializers", /proc/test_area_path_initializers, 2586072)
    test("compiler/macro/string_concat_savefile", /proc/test_macro_string_concat_savefile, 2581688)
    test("flow/iteration/index_expr_guard", /proc/test_for_index_expr_guard, 2772554)
    test("compiler/types/vis_members", /proc/test_compiler_vis_members, 2637393)
    test("compiler/macro/nested_ref_interp", /proc/test_macro_nested_ref_interp, 2561405)
    test("compiler/new/modified_type_parens", /proc/test_new_modified_type_parens, 2552663)
    test("compiler/initial/restore_and_short_circuit", /proc/test_initial_restore_and_short_circuit, 2490364)
    test("operators/bitwise/xor_and_precedence", /proc/test_bitwise_xor_and_precedence, 2472573)
    test("compiler/macro/embedded_join_comma", /proc/test_macro_embedded_join_comma, 2467472)
    test("compiler/static/inherited_proc_local", /proc/test_static_inherited_proc_local, 2404218)
    test("compiler/lists/macro_key_assoc", /proc/test_lists_macro_key_assoc, 2393451)
    test("operators/precedence/in_logical", /proc/test_precedence_in_logical, list(1605373, 1950007))
    test("operators/safe/typed_proc_dispatch", /proc/test_safe_typed_proc_dispatch, 2421598)
    test("assignment/safe/disjoint_field_rhs", /proc/test_safe_disjoint_field_rhs, 2509137)
    test("compiler/defaults/member_and_world_read", /proc/test_defaults_member_and_world_read, list(73469, 1417019, 2188467))
    test("compiler/calls/chain_list_arg_receiver", /proc/test_chain_list_arg_receiver, 2311311)
    test("compiler/defaults/gap_trailing_numeric", /proc/test_defaults_gap_trailing_numeric, 2380445)
    test("assignment/safe/src_loc_rhs", /proc/test_safe_src_loc_rhs, 2642613)
    test("compiler/calls/member_invalidated_arg", /proc/test_member_invalidated_arg, 2715614)
    test("compiler/return/dot_in_expr", /proc/test_return_dot_in_expr, 2808398)
#if DM_BUILD == 1691
    skip("assignment/safe/chained_lhs_null", "compiler hangs on 516.1691", 2818739)
#else
    test("assignment/safe/chained_lhs_null", /proc/test_safe_chained_lhs_null, 2818739)
#endif
    test("assignment/chain/list_index_sub", /proc/test_chain_list_index_sub, 2175813)
    test("assignment/chain/complex_index_step", /proc/test_chain_complex_index_step, 2297655)
    test("compiler/optimize/const_plus_cmp", /proc/test_optimize_const_plus_cmp, 2383704)
    test("compiler/savefile/dir_find", /proc/test_savefile_dir_find, 78135)
    test("compiler/init/field_new_instance", /proc/test_init_field_new_instance, 104865)
    test("types/inheritance/multilevel_cascade", /proc/test_inheritance_multilevel_cascade, 1894864)
    test("types/istype/typed_formal_list", /proc/test_istype_typed_formal_list, 1978413)
    test("compiler/newlist/modified_subtype_path", /proc/test_newlist_modified_subtype_path, 2220240)
    test("types/inheritance/override_list_with_null", /proc/test_override_list_with_null, 2379020)
    test("vars/static/read_via_vars_list", /proc/test_static_read_via_vars_list, 2381094)
    test("compiler/colon/untyped_vs_global_shadow", /proc/test_colon_untyped_vs_global_shadow, 2389955)
    test("types/typesof/multi_child_distinct", /proc/test_typesof_multi_child_distinct, 2770928)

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

/proc/test_overlays_list_add_sub()
    var/obj/o = new
    var/list/items = list(image(null, icon_state = "a"), image(null, icon_state = "b"))
    o.overlays += items
    CHECK_EQ(o.overlays.len, 2)
    o.overlays -= items
    CHECK_EQ(o.overlays.len, 0)
    del o

/proc/test_atoms_locs_repeated_read()
    var/obj/o = new(locate(1, 1, 1))
    var/ok = 1
    for(var/i = 1 to 500)
        var/list/seen = o.locs
        if(!islist(seen) || seen.len != 1 || seen[1] != locate(1, 1, 1))
            ok = 0
            break
    CHECK_EQ(ok, 1)
    del o

/datum/gtn_y
    var/z = 42

/datum/gtn_x
    var/global/datum/gtn_y/y = new

/datum/gtn_w
    var/datum/gtn_x/x

/proc/test_global_through_null()
    var/datum/gtn_w/w = new
    var/res = null
    var/err = null
    try
        res = w.x.y.z
    catch(var/exception/e)
        err = e.name
    CHECK_EQ(err, null)
    CHECK_EQ(res, 42)

var/gsl_alpha = "naptime_global_alpha"
var/gsl_beta = "naptime_global_beta"
var/gsl_brace = {"naptime_brace_text"}

/proc/gsl_static_holder(new_val)
    var/static/st_alpha = "naptime_static_alpha"
    var/prev = st_alpha
    if(new_val)
        st_alpha = new_val
    return prev

/proc/test_global_string_literal()
    var/local_alpha = "naptime_global_alpha"
    var/local_brace = {"naptime_brace_text"}
    CHECK_EQ(gsl_alpha, local_alpha)
    CHECK_EQ(gsl_beta, "naptime_global_beta")
    CHECK_EQ(gsl_brace, local_brace)
    CHECK_EQ(length(gsl_alpha), 20)
    var/first = gsl_static_holder("naptime_static_next")
    CHECK_EQ(copytext(first, 1, 2), "n")
    CHECK_EQ(first, "naptime_static_alpha")
    var/second = gsl_static_holder("naptime_static_alpha")
    CHECK_EQ(second, "naptime_static_next")

#if DM_BUILD != 1691
/datum/safe_stat_child
    var/my_stat = 0
    var/other = 7

/datum/safe_stat_holder
    var/datum/safe_stat_child/stats

    New()
        stats = new

/proc/test_safe_nested_step_statement()
    var/datum/safe_stat_holder/a = new
    var/datum/safe_stat_holder/b = new
    var/datum/safe_stat_holder/n = null
    a?.stats.my_stat++
    CHECK_EQ(a.stats.my_stat, 1)
    CHECK_EQ(a.stats.other, 7)
    b.stats.my_stat++
    CHECK_EQ(b.stats.my_stat, 1)
    CHECK_EQ(b.stats.other, 7)
    n?.stats.my_stat++
    CHECK_EQ(n, null)

/datum/safe_expr_box
    var/v = 10

    proc/marker()
        return "live"

    proc/read_self_type()
        var/t = src?.type
        return t

/proc/test_safe_expr_results()
    var/datum/safe_expr_box/b = new
    var/datum/safe_expr_box/n = null
    CHECK_EQ(b.read_self_type(), /datum/safe_expr_box)
    var/r_live = b?.marker()
    var/r_null = n?.marker()
    CHECK_EQ(r_live, "live")
    CHECK_EQ(r_null, null)
    CHECK_EQ(++b?.v, 11)
    CHECK_EQ(b.v, 11)
    CHECK_EQ(b?.v++, 11)
    CHECK_EQ(b.v, 12)
    CHECK_EQ(--b?.v, 11)
    CHECK_EQ(b.v, 11)
    CHECK_EQ(b?.v--, 11)
    CHECK_EQ(b.v, 10)
#endif

/datum/src_reassign_node
    var/id = "target"
    var/mark = "orig"

    proc/swap_var_key(list/objects)
        var/key = id
        src = objects[key]
        mark = "var_written"

    proc/swap_lit_key(list/objects)
        src = objects["target"]
        mark = "lit_written"

/proc/test_src_reassign_var_key()
    var/datum/src_reassign_node/a1 = new
    var/datum/src_reassign_node/b1 = new
    var/list/m1 = list("target" = b1)
    a1.swap_var_key(m1)
    CHECK_EQ(a1.mark, "orig")
    CHECK_EQ(b1.mark, "var_written")
    var/datum/src_reassign_node/a2 = new
    var/datum/src_reassign_node/b2 = new
    var/list/m2 = list("target" = b2)
    a2.swap_lit_key(m2)
    CHECK_EQ(a2.mark, "orig")
    CHECK_EQ(b2.mark, "lit_written")

/proc/same_name_shared_op()
    return "global"

/datum/same_name_target
    proc/same_name_shared_op()
        return "member"

/proc/test_safe_same_name_proc()
    var/datum/same_name_target/typed = new
    var/untyped = typed
    CHECK_EQ(same_name_shared_op(), "global")
    CHECK_EQ(typed?:same_name_shared_op(), "member")
    CHECK_EQ(untyped?:same_name_shared_op(), "member")
    CHECK_EQ(typed?.same_name_shared_op(), "member")
    CHECK_EQ(typed.same_name_shared_op(), "member")
    CHECK_EQ(untyped:same_name_shared_op(), "member")

/proc/test_safe_mixed_index()
    var/list/dat = list("test" = list("item" = 5))
    CHECK_EQ(dat?["test"]["item"], 5)
    CHECK_EQ(dat?["test"]?["item"], 5)

/datum/ck_holder
    var/list/items = list()

/obj/ck_caller
    layer = 4.5

    proc/assign_into(datum/ck_holder/h, key)
        h?.items["[key]_t"] = list(world.time)
        h?.items["[key]_l"] = list(src.layer)

/proc/test_safe_computed_key_list_rhs()
    var/datum/ck_holder/h = new
    var/datum/ck_holder/n = null
    var/obj/ck_caller/c = new
    var/now_t = world.time
    c.assign_into(h, "k")
    CHECK_EQ(islist(h.items["k_t"]), 1)
    CHECK_EQ(h.items["k_t"][1], now_t)
    CHECK_EQ(islist(h.items["k_l"]), 1)
    CHECK_EQ(h.items["k_l"][1], 4.5)
    CHECK_CALL(c.assign_into(n, "k"))
    CHECK_EQ(n, null)
    del c

/proc/test_skipped_raw_quoted()
    var/srq_a = "kept_a"
    var/srq_b = "kept_b"
#if 0
    srq_a = @"inactive quoted raw"
    srq_b = @(delim)inactive custom delim
#endif
    CHECK_EQ(srq_a, "kept_a")
    CHECK_EQ(srq_b, "kept_b")

/datum/signed_safe_box
    var/info = 1337
    var/list/items = list()

/proc/test_safe_signed_literal()
    var/datum/signed_safe_box/x = new
    x?.info += -1
    CHECK_EQ(x.info, 1336)
    x.info = 1337
    x?.info -= -1
    CHECK_EQ(x.info, 1338)
    x?.items += -1
    CHECK_EQ(x.items.len, 1)
    CHECK_EQ(x.items[1], -1)

#define ID_OUTER(X) X
#define ID_INNER(X) X

/proc/test_macro_escaped_newline_nested()
    var/v = ID_OUTER(ID_INNER(11 + \
20))
    CHECK_EQ(v, 31)

#define RAW_ID(X) X

/proc/test_macro_raw_string_arg()
    var/s = RAW_ID(@"hi")
    CHECK_EQ(s, "hi")
    CHECK_EQ(length(s), 2)

/obj/iter_a
/obj/iter_b

/proc/test_for_as_anything()
    var/obj/holder = new
    var/obj/iter_a/a = new(holder)
    var/obj/iter_b/b = new(holder)
    var/c_typed = 0
    for(var/obj/iter_a/o in holder)
        c_typed++
    var/c_src = 0
    for(var/obj/iter_a/o as anything in holder)
        c_src++
    var/c_cont = 0
    for(var/obj/iter_a/o as anything in holder.contents)
        c_cont++
    CHECK_EQ(c_typed, 1)
    CHECK_EQ(c_src, 2)
    CHECK_EQ(c_cont, 2)
    del a
    del b
    del holder

/area/init_a
/area/init_b

/datum/area_init_holder
    var/list/areas = list(/area/init_a, /area/init_b)
    var/list/languages = list("common", "sol")

/proc/test_area_path_initializers()
    var/datum/area_init_holder/h = new
    CHECK_EQ(h.areas.len, 2)
    CHECK_EQ(h.areas[1], /area/init_a)
    CHECK_EQ(h.areas[2], /area/init_b)
    CHECK_EQ(h.languages.Join(","), "common,sol")

#define DIR_PREFIX "data/saves/"
#define JOIN_PATH(F) DIR_PREFIX + F
#define SF_KEY(K) "prefix_" + #K

/proc/test_macro_string_concat_savefile()
    CHECK_EQ("A" + "B", "AB")
    CHECK_EQ(JOIN_PATH("slot.sav"), "data/saves/slot.sav")
    var/savefile/sf = new()
    sf[SF_KEY(entry)] << 77
    var/out
    sf[SF_KEY(entry)] >> out
    CHECK_EQ(out, 77)

/proc/test_for_index_expr_guard()
    var/list/dest = list(1, 2, 3)
    var/list/seen = list()
    var/visits = 0
    for(dest[dest == dest] in list(4, 5, 6))
        visits++
        if(visits > 3)
            break
        seen += "[dest[1]]"
    CHECK_EQ(visits, 3)
    CHECK_EQ(seen.Join(","), "4,5,6")
    CHECK_EQ(dest[1], 6)

/turf/vis_member_turf
    vis_flags = VIS_UNDERLAY

/obj/vis_member_obj
    vis_flags = VIS_UNDERLAY | VIS_INHERIT_ID

/proc/test_compiler_vis_members()
    var/turf/vis_member_turf/vt = /turf/vis_member_turf
    CHECK_EQ(initial(vt.vis_flags), VIS_UNDERLAY)
    var/turf/t = locate(1, 1, 1)
    var/saved_flags = t.vis_flags
    t.vis_flags = VIS_UNDERLAY
    CHECK_EQ(t.vis_flags, VIS_UNDERLAY)
    CHECK_EQ(islist(t.vis_locs), 1)
    t.vis_flags = saved_flags
    var/obj/vis_member_obj/o = new(t)
    CHECK_EQ(o.vis_flags, VIS_UNDERLAY | VIS_INHERIT_ID)
    CHECK_EQ(islist(o.vis_locs), 1)
    o.vis_flags = VIS_UNDERLAY
    CHECK_EQ(o.vis_flags, VIS_UNDERLAY)
    del o

#define REF_INTERP_WRAP(msg) "[msg]"

/proc/test_macro_nested_ref_interp()
    var/datum/d = new
    var/direct = "\ref[d]"
    CHECK_EQ(REF_INTERP_WRAP("\ref[d]"), direct)
    CHECK_EQ(REF_INTERP_WRAP("["\ref[d]"]"), direct)
    CHECK_EQ(REF_INTERP_WRAP("["["\ref[d]"]"]"), direct)
    CHECK_EQ("["["\ref[d]"]"]", direct)

/proc/test_new_modified_type_parens()
    var/obj/mod_o = new /obj{name = "Hello World"}()
    var/obj/plain_o = new /obj()
    CHECK_EQ(istype(mod_o, /obj), 1)
    CHECK_EQ(mod_o.name, "Hello World")
    CHECK_EQ(istype(plain_o, /obj), 1)
    CHECK_EQ(plain_o.name != "Hello World", 1)
    del mod_o
    del plain_o

/obj/init_rest_base
    var/w_class = null
    var/force = 10
    var/throwforce = 5
    var/sharp = 1

/obj/init_rest_base/sub
    w_class = 3
    force = 12
    throwforce = 7
    sharp = 0

    proc/restore_self_and_sum()
        w_class = initial(w_class)
        force = initial(force)
        throwforce = initial(throwforce) + 4
        sharp = initial(sharp)

/mob/init_rest_mob
    var/obj/handcuffed = null

/area/init_rest_area
    var/has_gravity = 1

/proc/test_initial_restore_and_short_circuit()
    var/obj/init_rest_base/sub/s = new
    s.w_class = 99
    s.w_class = initial(s.w_class)
    CHECK_EQ(s.w_class, 3)
    s.w_class = 50
    s.force = 50
    s.throwforce = 50
    s.sharp = 50
    s.restore_self_and_sum()
    CHECK_EQ(s.w_class, 3)
    CHECK_EQ(s.force, 12)
    CHECK_EQ(s.throwforce, 11)
    CHECK_EQ(s.sharp, 0)

    var/mob/init_rest_mob/m = new
    m.handcuffed = s
    CHECK_EQ(m.handcuffed, s)
    m.handcuffed = initial(m.handcuffed)
    CHECK_EQ(m.handcuffed, null)

    var/area/init_rest_area/ar = new
    ar.has_gravity = 0
    var/list/levels = list(ar.z)
    var/grav_ok = 0
    if((ar.z in levels) && initial(ar.has_gravity))
        grav_ok = 1
    CHECK_EQ(grav_ok, 1)
    del s
    del m

/proc/test_bitwise_xor_and_precedence()
    CHECK_EQ(1 ^ 4 & 4, 5)
    CHECK_EQ(1 ^ (4 & 4), 5)
    CHECK_EQ((1 ^ 4) & 4, 4)
    var/a = 1
    var/b = 4
    var/c = 4
    CHECK_EQ(a ^ b & c, 5)
    CHECK_EQ(a ^ (b & c), 5)
    CHECK_EQ((a ^ b) & c, 4)

#define EMB_JOIN_ID(s) s

/proc/test_macro_embedded_join_comma()
    var/list/items = list("a", "b", "c")
    var/via_macro = EMB_JOIN_ID("[items.Join(", ")]")
    var/direct = "[items.Join(", ")]"
    CHECK_EQ(via_macro, "a, b, c")
    CHECK_EQ(via_macro, direct)

/datum/st_inh_parent
    proc/label()
        var/static/v
        if(!v)
            v = "parent"
        return v

/datum/st_inh_parent/sub
    label()
        var/static/v
        if(!v)
            v = "child"
        return v

/proc/test_static_inherited_proc_local()
    var/datum/st_inh_parent/p = new
    var/datum/st_inh_parent/sub/c = new
    CHECK_EQ(p.label(), "parent")
    CHECK_EQ(c.label(), "child")
    CHECK_EQ(p.label(), "parent")
    CHECK_EQ(c.label(), "child")

/mob/gender_key_mob
    var/list/gender_map = list(MALE = "Male")

/proc/test_lists_macro_key_assoc()
    var/mob/gender_key_mob/m = new
    CHECK_EQ(m.gender_map[MALE], "Male")
    CHECK_EQ(m.gender_map["male"], "Male")
    var/bare_local = "other"
    var/list/lit_map = list(bare_local = "lit_val")
    CHECK_EQ(lit_map["bare_local"], "lit_val")
    CHECK_EQ(lit_map[bare_local], null)
    del m

/proc/prec_list(list/log, tag, list/target)
    log += tag
    return target

/proc/test_precedence_in_logical()
    var/list/l1 = list(1)
    var/list/l2 = list(2)
    var/list/l_zero = list(2, 0)
    var/list/log = list()

    CHECK_EQ(1 in l1, 1)
    CHECK_EQ(2 in l2, 1)
    CHECK_EQ((1 in l1) || (2 in l2), 1)
    CHECK_EQ((1 in l1) && (2 in l2), 1)
    CHECK_EQ((9 in l1) || (2 in l2), 1)
    CHECK_EQ((1 in l1) && (9 in l2), 0)

    log.Cut()
    var/or_unparen = (1 in prec_list(log, "A", l1) || prec_list(log, "B", l2))
    var/or_paren = (1 in (prec_list(log, "C", l1) || prec_list(log, "D", l2)))
    CHECK_EQ(or_unparen, or_paren)
    CHECK_EQ(or_unparen, 1)
    CHECK_EQ(log.Join(","), "A,C")

    log.Cut()
    var/and_unparen = (2 in prec_list(log, "E", l1) && prec_list(log, "F", l2))
    var/and_paren = (2 in (prec_list(log, "G", l1) && prec_list(log, "H", l2)))
    CHECK_EQ(and_unparen, and_paren)
    CHECK_EQ(and_unparen, 1)
    CHECK_EQ(log.Join(","), "E,F,G,H")

    CHECK_EQ(0 && 2 in l_zero, (0 && 2) in l_zero)
    CHECK_EQ(1 || 2 in l2, (1 || 2) in l2)
    CHECK_EQ(1 in l1 || 2 in l2, (1 in (l1 || 2)) in l2)

/datum/safe_typed_callee
    proc/marker()
        return "typed_ok"

/proc/test_safe_typed_proc_dispatch()
    var/datum/safe_typed_callee/live = new
    var/datum/safe_typed_callee/missing = null
    CHECK_EQ(live?.marker(), "typed_ok")
    CHECK_EQ(missing?.marker(), null)

/datum/disj_lhs
    var/field_a = 1

/datum/disj_rhs
    var/field_b = 2

/proc/test_safe_disjoint_field_rhs()
    var/datum/disj_lhs/a = new
    var/datum/disj_rhs/b = new
    a?.field_a = b.field_b
    CHECK_EQ(a.field_a, 2)
    CHECK_EQ(b.field_b, 2)
    var/datum/disj_lhs/none = null
    none?.field_a = b.field_b
    CHECK_EQ(none, null)
    CHECK_EQ(b.field_b, 2)

/datum/def_member_reader
    var/hand = 2
    var/hands_free = 1
    var/text_data = "abca"
    var/list/list_data = list("a", "b", "c", "a")

    proc/check_hand(val, h = src.hand)
        if(!src || !src.hands_free)
            return -1
        return val + h

    proc/check_eof(pos = hand)
        return pos > length(text_data)

    proc/check_find_unqual(needle, start = hand)
        return list(findtext(text_data, needle, start), list_data.Find(needle, start))

    proc/check_find_src(needle, start = src.hand)
        return list(findtext(text_data, needle, start), list_data.Find(needle, start))

    proc/check_view(v = world.view)
        return isnum(world.icon_size) && !isnull(v)

/proc/test_defaults_member_and_world_read()
    var/datum/def_member_reader/r = new
    CHECK_EQ(r.check_hand(10), 12)
    CHECK_EQ(r.check_hand(10, 5), 15)
    CHECK_EQ(r.check_eof(), 0)
    CHECK_EQ(r.check_eof(10), 1)
    var/list/fu_def = r.check_find_unqual("a")
    var/list/fs_def = r.check_find_src("a")
    CHECK_EQ(fu_def[1], 4)
    CHECK_EQ(fu_def[2], 4)
    CHECK_EQ(fs_def[1], 4)
    CHECK_EQ(fs_def[2], 4)
    var/list/fu_exp = r.check_find_unqual("a", 1)
    var/list/fs_exp = r.check_find_src("a", 1)
    CHECK_EQ(fu_exp[1], 1)
    CHECK_EQ(fu_exp[2], 1)
    CHECK_EQ(fs_exp[1], 1)
    CHECK_EQ(fs_exp[2], 1)
    CHECK_EQ(r.check_view(), 1)
    CHECK_EQ(r.check_view(7), 1)

/ChainChild2311
    parent_type = /datum
    var/idx = 0

    New(n)
        idx = n

    proc/who(label, other)
        return "[idx]:[label]:[other ? other:idx : 0]"

/ChainItem2311
    parent_type = /datum
    var/ChainChild2311/child

    New(n)
        child = new(n)

/proc/test_chain_list_arg_receiver()
    var/list/ChainItem2311/items = list(new /ChainItem2311(1), new /ChainItem2311(2), new /ChainItem2311(3))
    var/ChainChild2311/direct = items[3].child
    CHECK_EQ(direct.who("a", items[1].child), "3:a:1")
    CHECK_EQ(items[3].child.who("a", items[1].child), "3:a:1")
    var/i = 0
    CHECK_EQ(items[++i].child.who("b", items[++i].child), "1:b:2")
    CHECK_EQ(i, 2)

/proc/default_gap_sum(a = 1, b = 2, c = 3, d = 4)
    return a * 1000 + b * 100 + c * 10 + d

/proc/default_gap_cmp(a, b)
    return a - b

/proc/default_gap_sort_sig(list/L, cmp = /proc/default_gap_cmp, fromIndex = 1, toIndex = 0)
    return list("len" = L.len, "cmp" = cmp, "from" = fromIndex, "to" = toIndex, "from_num" = isnum(fromIndex), "to_num" = isnum(toIndex))

/proc/test_defaults_gap_trailing_numeric()
    CHECK_EQ(default_gap_sum(), 1234)
    CHECK_EQ(default_gap_sum(5), 5234)
    CHECK_EQ(default_gap_sum(5, , 7), 5274)
    CHECK_EQ(default_gap_sum(, , , 9), 1239)
    var/list/data = list(3, 1, 2)
    var/list/r1 = default_gap_sort_sig(data, /proc/default_gap_cmp)
    CHECK_EQ(r1["len"], 3)
    CHECK_EQ(r1["cmp"], /proc/default_gap_cmp)
    CHECK_EQ(r1["from"], 1)
    CHECK_EQ(r1["from_num"], 1)
    CHECK_EQ(r1["to"], 0)
    CHECK_EQ(r1["to_num"], 1)
    var/list/r_nondef = default_gap_sort_sig(data, /proc/default_gap_cmp, 2, 5)
    CHECK_EQ(r_nondef["from"], 2)
    CHECK_EQ(r_nondef["to"], 5)
    var/list/r2 = default_gap_sort_sig(data, /proc/default_gap_cmp)
    CHECK_EQ(r2["from"], 1)
    CHECK_EQ(r2["from_num"], 1)
    CHECK_EQ(r2["to"], 0)
    CHECK_EQ(r2["to_num"], 1)

/obj/safe_loc_item
    var/saved_name = ""
    var/saved_tag = ""

    proc/capture_loc()
        src?.saved_name = src.loc.name
        var/u = src
        u?:saved_tag = src.loc.name

/proc/test_safe_src_loc_rhs()
    var/turf/t = locate(1, 1, 1)
    var/obj/safe_loc_item/item = new(t)
    item.capture_loc()
    CHECK_EQ(item.saved_name, t.name)
    CHECK_EQ(item.saved_tag, t.name)
    del item

/proc/inval_echo(x)
    return x

/datum/inval_child
    var/name = "child_old"
    var/datum/inval_parent/owner

    proc/break_stuff()
        owner.t2 = null

    proc/break_replace()
        var/datum/inval_child/fresh = new
        fresh.name = "child_new"
        fresh.owner = owner
        owner.t2 = fresh

/datum/inval_parent
    var/datum/inval_child/t2

    New()
        t2 = new
        t2.owner = src

    proc/run_check()
        t2.break_stuff()
        var/caught = 0
        var/got = "none"
        try
            got = inval_echo("[t2.name]")
        catch
            caught = 1
        return list("caught" = caught, "got" = got, "is_null" = isnull(t2))

    proc/run_replace_check()
        t2.break_replace()
        var/got = inval_echo("[t2.name]")
        return list("got" = got, "actual" = t2.name)

/proc/test_member_invalidated_arg()
    var/datum/inval_parent/p = new
    var/list/res = p.run_check()
    CHECK_EQ(res["is_null"], 1)
    CHECK_EQ(res["caught"], 1)
    CHECK_EQ(res["got"], "none")
    var/datum/inval_parent/p2 = new
    var/list/r2 = p2.run_replace_check()
    CHECK_EQ(r2["actual"], "child_new")
    CHECK_EQ(r2["got"], "child_new")

/proc/dot_return_prob_100()
    . = 100
    return prob(.)

/proc/dot_return_prob_0()
    . = 0
    return prob(.)

/proc/local_return_prob_100()
    var/p = 100
    return prob(p)

/proc/dot_return_eq()
    . = 50
    return (. == 10)

/proc/dot_return_add()
    . = 0
    return (. + 7)

/proc/dot_return_gt()
    . = 100
    return (. > 50)

/proc/test_return_dot_in_expr()
    CHECK_EQ(dot_return_prob_100(), 1)
    CHECK_EQ(dot_return_prob_0(), 0)
    CHECK_EQ(local_return_prob_100(), 1)
    CHECK_EQ(dot_return_eq(), 0)
    CHECK_EQ(dot_return_add(), 7)
    CHECK_EQ(dot_return_gt(), 1)

/datum/chain_leaf
    var/v = 1

/datum/chain_mid
    var/datum/chain_leaf/leaf

/proc/chain_rhs_val(list/log, tag, val)
    log += tag
    return val

#if DM_BUILD != 1691
/proc/test_safe_chained_lhs_null()
    var/list/log = list()
    var/datum/chain_mid/null_mid = null
    CHECK_CALL(null_mid?.leaf?.v = chain_rhs_val(log, "dot_null", 5))
    CHECK_CALL(null_mid?.leaf?.v++)
    var/datum/chain_mid/empty_mid = new
    CHECK_CALL(empty_mid?.leaf?.v = chain_rhs_val(log, "dot_empty", 5))
    CHECK_CALL(empty_mid?.leaf?.v++)
    CHECK_EQ(empty_mid.leaf, null)
    CHECK_EQ(log.len, 0)
    empty_mid.leaf = new
    empty_mid?.leaf?.v = chain_rhs_val(log, "dot_live", 5)
    CHECK_EQ(empty_mid.leaf.v, 5)
    empty_mid?.leaf?.v++
    CHECK_EQ(empty_mid.leaf.v, 6)
    CHECK_EQ(log.Join(","), "dot_live")

    log.Cut()
    var/u_null = null
    CHECK_CALL(u_null?:leaf?:v = chain_rhs_val(log, "col_null", 5))
    CHECK_CALL(u_null?:leaf?:v++)
    var/u_empty = new /datum/chain_mid
    CHECK_CALL(u_empty?:leaf?:v = chain_rhs_val(log, "col_empty", 5))
    CHECK_CALL(u_empty?:leaf?:v++)
    CHECK_EQ(u_empty:leaf, null)
    CHECK_EQ(log.len, 0)
    u_empty:leaf = new /datum/chain_leaf
    u_empty?:leaf?:v = chain_rhs_val(log, "col_live", 5)
    CHECK_EQ(u_empty:leaf:v, 5)
    u_empty?:leaf?:v++
    CHECK_EQ(u_empty:leaf:v, 6)
    CHECK_EQ(log.Join(","), "col_live")
#endif

/proc/test_chain_list_index_sub()
    var/list/pool = list("a", "b", "c")
    var/list/slots = list(null, null)
    pool -= slots[1] = "b"
    CHECK_EQ(slots[1], "b")
    CHECK_EQ(pool.Join(","), "a,c")

/proc/test_chain_complex_index_step()
    var/list/b = list(10, 20)
    var/idx = 1
    var/a
    a = b[idx++] = 7
    CHECK_EQ(a, 7)
    CHECK_EQ(idx, 2)
    CHECK_EQ(b[1], 7)
    CHECK_EQ(b[2], 20)

/proc/test_optimize_const_plus_cmp()
    var/b = 4 + (1 == 1)
    CHECK_EQ(b, 5)
    CHECK_EQ("[4 + (1 == 1)]", "5")
    CHECK_EQ(4 + (1 < 2), 5)
    CHECK_EQ(4 + (1 > 2), 4)

/proc/test_savefile_dir_find()
    var/savefile/sf = new()
    sf["entry"] << 1
    var/list/d = sf.dir
    CHECK_EQ(sf.dir.Find("entry") > 0, 1)
    CHECK_EQ(sf.dir.Find("entry"), d.Find("entry"))
    CHECK_EQ(sf.dir:Find("entry"), d.Find("entry"))

/datum/init_field_child
    var/tag_num = 19

/datum/init_field_host
    var/datum/init_field_child/child = new

/obj/init_field_item
    var/label = "item_ok"

/mob/init_field_mob
    var/obj/init_field_item/held = new
    var/list/bag = list("x", "y")

/proc/test_init_field_new_instance()
    var/datum/init_field_host/h = new
    CHECK_EQ(isnull(h.child), 0)
    CHECK_EQ(!h.child, 0)
    CHECK_EQ(istype(h.child, /datum/init_field_child), 1)
    CHECK_EQ(h.child.tag_num, 19)
    var/mob/init_field_mob/m1 = new
    var/mob/init_field_mob/m2 = new
    CHECK_EQ(istype(m1.held, /obj/init_field_item), 1)
    CHECK_EQ(istype(m2.held, /obj/init_field_item), 1)
    CHECK_EQ(m1.held != m2.held, 1)
    CHECK_EQ(m1.held.label, "item_ok")
    CHECK_EQ(islist(m1.bag), 1)
    CHECK_EQ(islist(m2.bag), 1)
    CHECK_EQ(m1.bag != m2.bag, 1)
    m1.bag += "z"
    CHECK_EQ(m2.bag.len, 2)
    var/list/seen = list()
    for(var/entry in m1.bag)
        seen += entry
    CHECK_EQ(seen.Join(","), "x,y,z")
    del m1.held
    del m2.held
    del m1
    del m2

/datum/casc_root
    var/v = 1
    var/w = "root"

/datum/casc_root/mid1
    w = "mid1"

/datum/casc_root/mid1/mid2
    v = 2

/datum/casc_root/mid1/mid2/leaf

/datum/casc_root/mid1/mid2/leaf/sub
    w = "sub"

/proc/test_inheritance_multilevel_cascade()
    var/datum/casc_root/r = new
    var/datum/casc_root/mid1/m1 = new
    var/datum/casc_root/mid1/mid2/m2 = new
    var/datum/casc_root/mid1/mid2/leaf/lf = new
    var/datum/casc_root/mid1/mid2/leaf/sub/sb = new
    CHECK_EQ(r.v, 1)
    CHECK_EQ(r.w, "root")
    CHECK_EQ(m1.v, 1)
    CHECK_EQ(m1.w, "mid1")
    CHECK_EQ(m2.v, 2)
    CHECK_EQ(m2.w, "mid1")
    CHECK_EQ(lf.v, 2)
    CHECK_EQ(lf.w, "mid1")
    CHECK_EQ(sb.v, 2)
    CHECK_EQ(sb.w, "sub")

/datum/istype_formal_target

/proc/istype_formal_check(datum/istype_formal_target/t)
    return istype(t)

/proc/test_istype_typed_formal_list()
    var/datum/istype_formal_target/ok = new
    var/list/bad = list(1, 2)
    var/datum/plain = new
    CHECK_EQ(istype_formal_check(ok), 1)
    CHECK_EQ(istype_formal_check(bad), 0)
    CHECK_EQ(istype_formal_check(plain), 0)

/datum/mod_sub_path
    var/z

/proc/test_newlist_modified_subtype_path()
    var/list/made = newlist(/datum/mod_sub_path{z = /obj})
    CHECK_EQ(made.len, 1)
    CHECK_EQ(istype(made[1], /datum/mod_sub_path), 1)
    CHECK_EQ(made[1]:z, /obj)

/datum/list_init_parent
    var/foo = list(1, 2)
    var/datum/obj_field = new /datum

/datum/list_init_parent/child
    foo = null
    obj_field = null

/proc/test_override_list_with_null()
    var/datum/list_init_parent/p1 = new
    var/datum/list_init_parent/p2 = new
    var/datum/list_init_parent/child/c = new
    CHECK_EQ(islist(p1.foo), 1)
    CHECK_EQ(p1.foo:len, 2)
    CHECK_EQ(isnull(c.foo), 1)
    CHECK_EQ(istype(p1.obj_field, /datum), 1)
    CHECK_EQ(istype(p2.obj_field, /datum), 1)
    CHECK_EQ(p1.obj_field != p2.obj_field, 1)
    CHECK_EQ(isnull(c.obj_field), 1)

/datum/static_vars_reader
    var/static/foo = 42

/datum/static_vars_sibling
    var/static/foo = 16

/proc/test_static_read_via_vars_list()
    var/datum/static_vars_reader/d1 = new
    var/datum/static_vars_reader/d2 = new
    var/datum/static_vars_sibling/sib = new
    CHECK_EQ(d1.vars["foo"], 42)
    CHECK_EQ(sib.vars["foo"], 16)
    d1.foo = 89
    CHECK_EQ(d1.vars["foo"], 89)
    var/k1
    for(var/k in d1.vars)
        if(k == "foo")
            k1 = k
    var/k2
    for(var/k in d2.vars)
        if(k == "foo")
            k2 = k
    CHECK_EQ(d1.vars[k1], 89)
    CHECK_EQ(d2.vars[k2], 89)
    CHECK_EQ(sib.foo, 16)
    CHECK_EQ(sib.vars["foo"], 16)
    d1.foo = 42
    CHECK_EQ(d1.vars["foo"], 42)

var/shadow_shared_name = "global_val"

/obj/shadow_holder
    var/shadow_shared_name = "obj_val"

#pragma push
#pragma error unused_var
/proc/colon_only_read_shadow()
    var/o = new /obj/shadow_holder
    return o:shadow_shared_name
#pragma pop

/proc/test_colon_untyped_vs_global_shadow()
    var/val = colon_only_read_shadow()
    CHECK_EQ(val, "obj_val")
    CHECK_EQ(val != shadow_shared_name, 1)
    CHECK_EQ(shadow_shared_name, "global_val")

/datum/multi_tbase
/datum/multi_tbase/c1
/datum/multi_tbase/c2
/datum/multi_tbase/c3

/proc/test_typesof_multi_child_distinct()
    var/list/paths = typesof(/datum/multi_tbase) - /datum/multi_tbase
    CHECK_EQ(paths.len, 3)
    CHECK_EQ(/datum/multi_tbase/c1 in paths, 1)
    CHECK_EQ(/datum/multi_tbase/c2 in paths, 1)
    CHECK_EQ(/datum/multi_tbase/c3 in paths, 1)
