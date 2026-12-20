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
