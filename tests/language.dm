/proc/register_language()
    test("types/final/typesof", /proc/test_flatest_final_typesof, 2992317)
    test("types/disambiguate/proc_subtype", /proc/test_flatest_disambiguate_proc_subtype, 2992612)
    test("types/parent", /proc/test_types_parent, 1980005)
    test("types/index", /proc/test_types_index)
#if DM_BUILD >= 1641
    test("compiler/assignment/declaration", /proc/test_compiler_assignment_declaration, 2932286)
    test("compiler/assignment/declaration_typed", /proc/test_compiler_assignment_declaration_typed, 2932286)
#else
    skip("compiler/assignment/declaration", "compiler rejects chained declaration assignment before 515.1641", 2932286)
    skip("compiler/assignment/declaration_typed", "compiler rejects chained declaration assignment before 515.1641", 2932286)
#endif
#if DM_BUILD >= 1644
    test("compiler/macro/proc", /proc/test_compiler_macro_proc, 2946317)
    test("compiler/macro/proc_after_world", /proc/test_compiler_macro_proc_after_world, 2946317)
#else
    skip("compiler/macro/proc", "compiler rejects __PROC__ macro before 515.1644", 2946317)
    skip("compiler/macro/proc_after_world", "compiler rejects __PROC__ macro before 515.1644", 2946317)
#endif
#if DM_BUILD >= 1646
    test("compiler/ternary/colon", /proc/test_compiler_ternary_colon, 2950238)
    test("compiler/ternary/colon_index", /proc/test_compiler_ternary_colon_index, 2950238)
#else
    skip("compiler/ternary/colon", "compiler rejects parenthesized ternary colon before 515.1646", 2950238)
    skip("compiler/ternary/colon_index", "compiler rejects indexed ternary colon before 515.1646", 2950238)
#endif
#if DM_BUILD >= 1648
    test("types/astype", /proc/test_types_astype)
    test("operators/compare/order", /proc/test_operators_compare_order)
    test("compiler/syntax/c", /proc/test_compiler_syntax_c)
#else
    unsupported("types/astype", "requires 516")
    unsupported("operators/compare/order", "requires 516")
    unsupported("compiler/syntax/c", "requires 516")
#endif
#if DM_BUILD >= 1649
    test("compiler/return/subtract", /proc/test_compiler_return_subtract, 2957146)
#else
    skip("compiler/return/subtract", "compiler rejects .-1 before 516.1649", 2957146)
#endif
#if DM_BUILD >= 1661
    test("calls/stack/proc", /proc/test_calls_stack_proc, 2969833)
#elif DM_BUILD >= 1648
    skip("calls/stack/proc", "compiler rejects proc.type before 516.1661", 2969833)
#else
    unsupported("calls/stack/proc", "requires 516", 2969833)
#endif
#if DM_BUILD >= 1668
    test("calls/stack/sleep", /proc/test_calls_stack_sleep, 2976782)
    test("calls/stack/sleep_child", /proc/test_calls_stack_sleep_child, 2976782)
#elif DM_BUILD >= 1648
    skip("calls/stack/sleep", "unsafe caller chain before 516.1668", 2976782)
    skip("calls/stack/sleep_child", "unsafe caller chain before 516.1668", 2976782)
#else
    unsupported("calls/stack/sleep", "requires 516", 2976782)
    unsupported("calls/stack/sleep_child", "requires 516", 2976782)
#endif
#if DM_BUILD >= 1670
    test("compiler/nameof/builtins", /proc/test_compiler_nameof_builtins, 2983340)
#elif DM_BUILD >= 1648
    skip("compiler/nameof/builtins", "compiler rejects nameof on builtins before 516.1670", 2983340)
#else
    unsupported("compiler/nameof/builtins", "requires 516", 2983340)
#endif
#if DM_BUILD >= 1673
    test("pointers/list/nested", /proc/test_pointers_list_nested, 2983437)
#else
    skip("pointers/list/nested", POINTER_SKIP, 2983437)
#endif
#if DM_BUILD >= 1674
    test("compiler/issaved/type", /proc/test_compiler_issaved_type, 2983295)
#else
    skip("compiler/issaved/type", "compiler rejects issaved(type) before 516.1674", 2983295)
#endif
#if DM_BUILD != 1682
    test("flow/iteration/as", /proc/test_flow_iteration_as, 2989137)
#else
    skip("flow/iteration/as", "516.1682 compiler rejects as()", 2989137)
#endif
    test("compiler/scope/inheritance", /proc/test_compiler_scope_inheritance, 2989394)
    test("assignment/safe/list_copy", /proc/test_assignment_safe_list_copy, 2989502)
    test("compiler/scope/list", /proc/test_compiler_scope_list, 2989567)
#if DM_BUILD != 1691
    test("assignment/safe/receiver", /proc/test_assignment_safe_receiver, list(2993171, 2993673))
#else
    skip("assignment/safe/receiver", "compiler hang on 516.1691", list(2993171, 2993673))
#endif
#if DM_BUILD >= 1644
    test("flow/iteration/catch", /proc/test_flow_iteration_catch, 2947412)
    test("flow/iteration/catch_arith_range", /proc/test_flow_iteration_catch_arith_range, 2947412)
    test("flow/iteration/catch_arith_clause", /proc/test_flow_iteration_catch_arith_clause, 2947412)
#else
    skip("flow/iteration/catch", "corrupt stack before 515.1644", 2947412)
    skip("flow/iteration/catch_arith_range", "corrupt stack before 515.1644", 2947412)
    skip("flow/iteration/catch_arith_clause", "corrupt stack before 515.1644", 2947412)
#endif
#if DM_BUILD < 1690 || DM_BUILD >= 1692
    test("flow/labels/outer", /proc/test_flow_labels_outer, list(2993676, 2993697))
#else
    skip("flow/labels/outer", "label rejected on 516.1690 and 516.1691", list(2993676, 2993697))
#endif
#if DM_BUILD >= 1646
    test("flow/sleep/large", /proc/test_flow_sleep_large, 2950020)
#else
    skip("flow/sleep/large", "unsafe delay before 515.1646", 2950020)
#endif
#if DM_BUILD != 1691
    test("assignment/safe/right_call", /proc/test_assignment_safe_right_call, 2993171)
    test("assignment/safe/right_list", /proc/test_assignment_safe_right_list, 2993171)
#else
    skip("assignment/safe/right_call", "compiler hang on 516.1691", 2993171)
    skip("assignment/safe/right_list", "compiler hang on 516.1691", 2993171)
#endif
    test("compiler/stddef/easing_constants", /proc/test_stddef_easing_constants, 2652280)
    test("compiler/lists/paren_len", /proc/test_lists_paren_len, 2393765)
    test("compiler/strings/raw_first_interp", /proc/test_strings_raw_first_interp, 2390908)

#define PROC_NAME __PROC__
/datum/language
    var/value = 2
    var/list/data = list(1)
    var/list/pair = list(1, 2)

    proc/self(arg)
        return src

/proc/test_types_parent()
    var/obj/o = new
    CHECK_EQ(o.parent_type, /atom/movable)
    CHECK_EQ(/atom::parent_type, /datum)
    CHECK_EQ(text2path("/datum/language"), /datum/language)
    del o

/proc/test_types_index()
    var/thing = new /datum/language
    var/rejected = 0
    try
        var/result = thing["value"]
        CHECK_EQ(result, null)
    catch
        rejected = 1
    CHECK_EQ(rejected, 1)

#if DM_BUILD >= 1641
/proc/test_compiler_assignment_declaration()
    var/other
    var/value = other = 3
    CHECK_EQ(value, 3)
    CHECK_EQ(other, 3)

/proc/test_compiler_assignment_declaration_typed()
    var/list/other
    var/list/items = other = list()
    items += "a"
    CHECK_EQ(items == other, 1)
    CHECK_EQ(other.len, 1)
    CHECK_EQ(other[1], "a")
    var/list/other_ctrl
    var/list/ctrl = (other_ctrl = list())
    ctrl += "b"
    CHECK_EQ(ctrl == other_ctrl, 1)
    CHECK_EQ(other_ctrl.len, 1)
    CHECK_EQ(other_ctrl[1], "b")
#endif

#if DM_BUILD >= 1644
/proc/test_compiler_macro_proc()
    CHECK_EQ(PROC_NAME, /proc/test_compiler_macro_proc)
    CHECK_EQ(other_name(), /proc/other_name)

/proc/other_name()
    return PROC_NAME

/world

/proc/proc_after_world_interp()
    return "[__PROC__]"

/proc/test_compiler_macro_proc_after_world()
    CHECK_EQ(proc_after_world_interp(), "/proc/proc_after_world_interp")
#endif

#if DM_BUILD >= 1646
/datum/ternary_pair
    var/four = 4
    var/five = 5

/proc/test_compiler_ternary_colon()
    var/thing = new /datum/language
    CHECK_EQ(thing ? (thing:value) : 0, 2)
    CHECK_EQ(!thing ? 0 : (thing:value), 2)

/proc/test_compiler_ternary_colon_index()
    var/list/items = list(new /datum/ternary_pair)
    var/pick_true = 1
    var/pick_false = 0
    CHECK_EQ(pick_true ? (items[1]:four) : (items[1]:five), 4)
    CHECK_EQ(pick_false ? (items[1]:four) : (items[1]:five), 5)
#endif

#if DM_BUILD >= 1648
/proc/test_types_astype()
    var/thing = new /datum/language
    CHECK_EQ(astype(thing, /datum/language), thing)
    CHECK_EQ(astype(thing, /obj), null)
    CHECK_EQ(astype(null, /datum), null)
    CHECK_EQ(astype(thing, /datum/language)?.value, 2)

/proc/test_operators_compare_order()
    var/a = -2
    var/b = 3
    CHECK_EQ((a <=> b) < 0, 1)
    CHECK_EQ((b <=> a) > 0, 1)
    CHECK_EQ(a <=> a, 0)
    CHECK_EQ(("a" <=> "z") < 0, 1)

/proc/test_compiler_syntax_c()
    CHECK_EQ(c_style(1), 13)
    CHECK_EQ(c_style(2), 12)
    CHECK_EQ(c_style(3), 14)
    var/result = 0
    switch(1)
        if(1)
            result++
        if(2)
            result++
    CHECK_EQ(result, 1)

#pragma push
#pragma syntax C
/proc/c_style(n)
    var/value = 0
    switch(n)
        case 1:
            value++
        case 2:
            value += 2
            break
        default:
            value = 4
    var/i, j
    for(i = 0, j = 1; i < 4; i++, j++)
        value += j
    return value
#pragma pop
#endif

#if DM_BUILD >= 1649
/proc/test_compiler_return_subtract()
    CHECK_EQ(clear_bit(7), 6)
    CHECK_EQ(clear_bit(8), 0)

/proc/clear_bit(n)
    . = n
    . = .&(.-1)
#endif

#if DM_BUILD >= 1661
/proc/test_calls_stack_proc()
    var/callee/frame = callee
    CHECK_EQ(frame.proc.type, "/proc/test_calls_stack_proc")
    CHECK_EQ(frame.caller.proc.type, "/proc/nt_run")
#endif

#if DM_VERSION >= 516
/proc/test_calls_stack_end()
    var/callee/frame = caller
    CHECK_EQ(isnull(frame), 0)
    var/steps = 0
    while(frame && steps < 12)
        frame = frame.caller
        steps++
    CHECK_EQ(frame, null)
#endif

#if DM_BUILD >= 1668
/proc/test_calls_stack_sleep()
    var/list/results = list()
    sleep_parent(results)
    sleep(2)
    CHECK_EQ(results["finished"], 1)
    CHECK_EQ(results["cycle"], 0)

/proc/sleep_parent(list/results)
    set waitfor = 0
    sleep(1)
    var/callee/frame = callee
    var/count = 0
    while(frame && count < 10)
        frame = frame.caller
        count++
    results["cycle"] = !isnull(frame)
    results["finished"] = 1

/proc/test_calls_stack_sleep_child()
    var/list/results = list("wakes" = 0, "child_counts" = list(), "holder_counts" = list(), "terminated" = list())
    sleep_child_holder(results)
    sleep(4)
    CHECK_EQ(results["finished"], 1)
    CHECK_EQ(results["wakes"], 2)
    var/list/cc = results["child_counts"]
    var/list/hc = results["holder_counts"]
    var/list/term = results["terminated"]
    CHECK_EQ(cc.len, 2)
    CHECK_EQ(hc.len, 2)
    CHECK_EQ(term.len, 2)
    if(cc.len == 2 && hc.len == 2 && term.len == 2)
        CHECK_EQ(cc[1], 1)
        CHECK_EQ(cc[2], 1)
        CHECK_EQ(hc[1], 1)
        CHECK_EQ(hc[2], 1)
        CHECK_EQ(term[1], 1)
        CHECK_EQ(term[2], 1)

/proc/sleep_child_holder(list/results)
    set waitfor = 0
    sleep_child_loop(results)
    results["finished"] = 1

/proc/sleep_child_loop(list/results)
    for(var/iter in 1 to 2)
        sleep(1)
        results["wakes"]++
        var/callee/frame = callee
        var/steps = 0
        var/child_seen = 0
        var/holder_seen = 0
        while(frame && steps < 12)
            var/pname = "[frame.proc]"
            if(pname == "/proc/sleep_child_loop")
                child_seen++
            else if(pname == "/proc/sleep_child_holder")
                holder_seen++
            frame = frame.caller
            steps++
        results["child_counts"] += child_seen
        results["holder_counts"] += holder_seen
        results["terminated"] += isnull(frame)
#endif

#if DM_BUILD >= 1670
/proc/test_compiler_nameof_builtins()
    CHECK_EQ(nameof(world), "world")
    CHECK_EQ(nameof(caller), "caller")
    CHECK_EQ(nameof(callee), "callee")
#endif

#if DM_BUILD >= 1673
/proc/test_pointers_list_nested()
    var/datum/language/thing = new
    var/datum/language/holder = new
    holder.data = list("ptr" = &thing.value)
    var/list/items = list(holder)
    *(items[1].data["ptr"]) = 7
    CHECK_EQ(thing.value, 7)
    CHECK_EQ(*items[1].data["ptr"], 7)
#endif

#if DM_BUILD >= 1674
/proc/test_compiler_issaved_type()
    var/datum/language/thing = new
    CHECK_EQ(issaved(thing.type), 0)
    CHECK_EQ(issaved(thing.value), 1)
#endif

#if DM_BUILD != 1682
/proc/test_flow_iteration_as()
    var/sum = 0
    for(var/value as() in list(1, 2, 3))
        sum += value
    CHECK_EQ(sum, 6)
#endif

/proc/test_compiler_scope_inheritance()
    var/datum/inherited_copy/copy = new
    CHECK_EQ(copy.value, 3)
    CHECK_EQ(copy.leaf, 4)

/datum/inherited_copy
    var/value = /datum/derived/child::value
    var/leaf = /datum/derived/child/leaf::value

/datum/derived/child/leaf
    value = 4

/datum/derived/child
    other = 2

/datum/derived
    parent_type = /datum/language
    var/other = 1
    value = 3

/datum/derived/child/leaf
    other = 5

/proc/test_assignment_safe_list_copy()
    var/list/empty = list()
    var/datum/language/thing = new
    thing.data[1] = null
    CHECK_CALL(thing?.data[1] += empty.Copy())
    CHECK_EQ(islist(thing.data[1]), 1)
    if(islist(thing.data[1]))
        CHECK_EQ(length(thing.data[1]), 0)

/proc/test_compiler_scope_list()
    var/list/single = /datum/language::data
    var/list/pair = /datum/language::pair
    CHECK_EQ(islist(single), 1)
    if(islist(single))
        CHECK_EQ(single[1], 1)
    CHECK_EQ(pair.len, 2)

#if DM_BUILD != 1691
/proc/test_assignment_safe_receiver()
    var/datum/language/a = new
    var/datum/language/b = new
    a.value = 1
    a?.self(b.value).value = 9
    CHECK_EQ(a.value, 9)
    CHECK_EQ(b.value, 2)
    a.value = 1
    a?.self().value += b.value
    CHECK_EQ(a.value, 3)
    CHECK_EQ(b.value, 2)
#endif

#if DM_BUILD >= 1644
/proc/test_flow_iteration_catch()
    var/total = 0
    for(var/i in 1 to 3)
        try
            for(var/j in 1 to 2)
                throw j
        catch(var/n)
            total += i * n
    CHECK_EQ(total, 6)

/proc/test_flow_iteration_catch_arith_range()
    var/catches = 0
    var/list/seen = list()
    for(var/i in 1 to 5)
        seen += "[i]"
        try
            var/d = i - 1
            var/q = 1 / d
            if(q == -999)
                catches += 99
        catch
            catches++
    CHECK_EQ(catches, 1)
    CHECK_EQ(seen.Join(","), "1,2,3,4,5")

/proc/test_flow_iteration_catch_arith_clause()
    var/catches = 0
    var/list/seen = list()
    for(var/i = 1, i <= 5, i++)
        seen += "[i]"
        try
            var/d = i - 1
            var/q = 1 / d
            if(q == -999)
                catches += 99
        catch
            catches++
    CHECK_EQ(catches, 1)
    CHECK_EQ(seen.Join(","), "1,2,3,4,5")
#endif

#if DM_BUILD < 1690 || DM_BUILD >= 1692
/proc/test_flow_labels_outer()
    var/count = 0
    outer:
        while(1)
            for(var/i = 1 to 2)
                count++
                CHECK_EQ(i, 1)
                if(count == 3)
                    return
                continue outer
#endif

#if DM_BUILD >= 1646
/proc/test_flow_sleep_large()
    var/list/events = list()
    schedule_later(events)
    sleep(1)
    CHECK_EQ(events.len, 0)

/proc/schedule_later(list/events)
    set waitfor = 0
    sleep(1e12)
    events += "early"
#endif

#if DM_BUILD != 1691
/proc/test_assignment_safe_right_call()
    var/datum/language/a = new
    var/datum/language/b = new
    a.value = 1
    a?.self().value = b.five()
    CHECK_EQ(a.value, 5)
    CHECK_EQ(b.value, 2)

/datum/language/proc/five()
    return 5

/datum/language_item
    var/x = 1

/datum/language_holder
    var/list/items
    var/calls = 0

    New(initial_x = 1)
        var/datum/language_item/item = new
        item.x = initial_x
        items = list(item)

    proc/five()
        calls++
        return 5

/proc/test_assignment_safe_right_list()
    var/datum/language_holder/a = new(1)
    var/datum/language_holder/b = new(2)
    a?.items[1].x = b.five()
    var/datum/language_item/ai = a.items[1]
    var/datum/language_item/bi = b.items[1]
    CHECK_EQ(ai.x, 5)
    CHECK_EQ(bi.x, 2)
    CHECK_EQ(b.calls, 1)
#endif

/datum/flatest_final_a/proc/bar()
    return 1

/datum/flatest_final_a/final/bar()

/datum/flatest_final_b/proc/final/bar()
    return 10

/proc/test_flatest_final_typesof()
    CHECK_EQ(typesof(/datum/flatest_final_a).len, 1)
    CHECK_EQ(text2path("/datum/flatest_final_a/final"), null)
    CHECK_EQ(typesof(/datum/flatest_final_b).len, 1)
    CHECK_EQ(text2path("/datum/flatest_final_b/final"), null)
    var/datum/flatest_final_b/b = new
    CHECK_EQ(b.bar(), 10)

/datum/flatest_disambig_base
    var/opened = 0

    proc/open()
        opened = 1

/datum/flatest_disambig_base/sub

/datum/flatest_disambig_base/sub/open()
    opened = 2

/datum/flatest_disambig_base/sub/open
    opened = 3

/datum/flatest_disambig_ctrl
    var/opened = 0

    proc/open()
        opened = 1

/datum/flatest_disambig_ctrl/sub

/datum/flatest_disambig_ctrl/sub/open
    opened = 3

/proc/test_flatest_disambiguate_proc_subtype()
    var/ctrl_path = text2path("/datum/flatest_disambig_ctrl/sub/open")
    CHECK_EQ(!isnull(ctrl_path), 1)
    var/datum/flatest_disambig_ctrl/ctrl_inst = new ctrl_path
    CHECK_EQ(ctrl_inst.opened, 3)
    var/sub_path = text2path("/datum/flatest_disambig_base/sub/open")
    CHECK_EQ(!isnull(sub_path), 1)
    CHECK_EQ(typesof(/datum/flatest_disambig_base/sub).len, 2)
    var/datum/flatest_disambig_base/inst = sub_path ? new sub_path : null
    CHECK_EQ(!isnull(inst), 1)
    CHECK_EQ(inst ? inst.opened : null, 3)

/proc/register_stack_start()
#if DM_VERSION >= 516
    test("calls/stack/end", /proc/test_calls_stack_end, 2969837)
#else
    unsupported("calls/stack/end", "requires 516", 2969837)
#endif

/proc/test_stddef_easing_constants()
    CHECK_EQ(BACK_EASING, 6)
    CHECK_EQ(QUAD_EASING, 7)
    CHECK_EQ(JUMP_EASING, 8)
    CHECK_EQ(QUAD_EASING != JUMP_EASING, 1)

/proc/test_lists_paren_len()
    var/list/items = list()
    CHECK_EQ((items).len, 0)
    CHECK_EQ((items).len, items.len)
    items += "a"
    items += "b"
    CHECK_EQ((items).len, 2)
    CHECK_EQ((items).len, items.len)

/proc/test_strings_raw_first_interp()
    var/raw_first = "[@"A"]["B"]\nC"
    var/norm_first = "["A"]["B"]\nC"
    CHECK_EQ(raw_first, "AB\nC")
    CHECK_EQ(raw_first, norm_first)
