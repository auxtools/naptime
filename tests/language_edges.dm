/proc/register_language_edges()
#if DM_BUILD >= 1648
    test("compiler/pragma/math_precision", /proc/test_le_pragma_math_precision, list(2524704, 2864591))
    test("compiler/pragma/syntax_selective", /proc/test_le_pragma_syntax_selective)
#else
    unsupported("compiler/pragma/math_precision", "requires 516.1648", list(2524704, 2864591))
    unsupported("compiler/pragma/syntax_selective", "requires 516.1648")
#endif
#ifdef HAS_POWER_PRAGMA
    test("compiler/pragma/optimize_push", /proc/test_le_pragma_optimize_push, 2993674)
#else
    unsupported("compiler/pragma/optimize_push", "requires 516.1690", 2993674)
#endif
    test("compiler/macro/variadic", /proc/test_le_macro_variadic)
    test("compiler/macro/context", /proc/test_le_macro_context)
    test("compiler/implied_type/assign", /proc/test_le_implied_type_assign)
#if DM_BUILD >= 1648
    test("compiler/implied_type/astype", /proc/test_le_implied_type_astype)
    test("compiler/implied_type/astype_rhs_macro", /proc/test_le_implied_type_astype_rhs_macro)
#else
    unsupported("compiler/implied_type/astype", "requires 516")
    unsupported("compiler/implied_type/astype_rhs_macro", "requires 516")
#endif
    test("compiler/nameof/variants", /proc/test_le_nameof_variants)
    test("calls/arguments/optional", /proc/test_le_calls_arguments_optional)
    test("calls/arguments/named_errors", /proc/test_le_calls_arguments_named_errors)
    test("calls/return/recursion", /proc/test_le_calls_return_recursion)
#if DM_BUILD >= 1648
    test("calls/stack/caller_args", /proc/test_le_calls_stack_caller_args)
#else
    unsupported("calls/stack/caller_args", "requires 516.1648")
#endif
    test("types/scope/operators", /proc/test_le_types_scope_operators)
    test("types/paths/predicates", /proc/test_le_types_paths_predicates, 1878028)
    test("objects/garbage/collection", /proc/test_le_objects_garbage_collection)
    test("flow/for/numeric_and_copy", /proc/test_le_flow_for_numeric_and_copy)
    test("flow/for/upper_bound", /proc/test_le_flow_for_upper_bound)
    test("flow/switch/semantics", /proc/test_le_flow_switch_semantics)
    test("flow/exception/edges", /proc/test_le_flow_exception_edges, 1958055)
    test("flow/scheduler/edges", /proc/test_le_flow_scheduler_edges)
    test("pointers/semantics/lifecycle", /proc/test_le_pointers_semantics_lifecycle)
    test("operators/precedence/shortcircuit", /proc/test_le_operators_precedence_shortcircuit, 2894832)
    test("operators/overload/semantics", /proc/test_le_operators_overload_semantics)
    test("operators/overload/equiv_and_order", /proc/test_le_operators_overload_equiv_and_order)

var/le_gvar = 100
var/le_side_hits = 0
var/le_gc_dels = 0

/proc/le_echo(x)
    return x

/proc/le_shadowed()
    return "global"

/proc/le_bump(val)
    le_side_hits++
    return val

/datum/le_base
    var/val = 10
    var/tmp/scratch = 20
    var/const/limit = 30
    var/global/shared = 40
    var/list/log

    New(v)
        if(!isnull(v))
            val = v

#if DM_BUILD >= 1644
    proc/get_proc()
        return __PROC__
#endif

    proc/get_type()
        return __TYPE__

    proc/compute(n)
        return val + n

    proc/le_shadowed()
        return "datum"

    proc/call_global_shadowed()
        return ::le_shadowed()

    proc/chain(a, b)
        return "base:[a]:[b]"

    proc/renamed(first = 1, second = 2)
        return "[first]-[second]"

/datum/le_base/le_sub
    val = parent_type::val + 5

    get_type()
        return __TYPE__

    chain(a, b)
        return "sub1:" + ..()

    renamed(alpha = 10, beta = 20)
        return "[alpha]+[beta]"

/datum/le_base/le_sub/chain(a, b)
    return "sub2:" + ..()

/datum/le_base/le_sub/le_leaf
    val = parent_type::val + 7

/datum/le_other
    var/code = 99

/datum/le_gc_probe
    var/label
    New(l)
        label = l
    Del()
        le_gc_dels++
        ..()

/datum/le_sleep_src
    var/list/events
    New(list/e)
        events = e
    proc/wait_attached()
        set waitfor = 0
        events += "attached_start"
        sleep(2)
        events += "attached_end"
    proc/wait_detached()
        set waitfor = 0
        var/list/e = events
        e += "detached_start"
        src = null
        sleep(2)
        e += "detached_end"

/datum/le_op
    var/v
    var/log
    New(n = 0)
        v = n
    proc/operator+(other)
        return new /datum/le_op(v + (istype(other, /datum/le_op) ? other:v : other))
    proc/operator-()
        if(!args.len)
            return -v
        return v - args[1]
    proc/operator*(other)
        return v * other
    proc/operator/(other)
        return v / other
    proc/operator%(other)
        return v % other
    proc/operator%%(other)
        return v %% other
    proc/operator|(other)
        return v | other
    proc/operator&(other)
        return v & other
    proc/operator^(other)
        return v ^ other
    proc/operator~()
        return ~v
    proc/operator<<(other)
        return v << other
    proc/operator>>(other)
        return v >> other
    proc/operator<(other)
        return v < (istype(other, /datum/le_op) ? other:v : other)
    proc/operator>(other)
        return v > (istype(other, /datum/le_op) ? other:v : other)
#if DM_BUILD >= 1648
    proc/operator<=>(other)
        var/o = istype(other, /datum/le_op) ? other:v : other
        if(v < o)
            return -1
        if(v > o)
            return 1
        return 0
#endif
    proc/operator:=(other)
        v = other
    proc/operator++(post)
        log = post ? "post" : "pre"
        return v + 1
    proc/operator--(post)
        log = post ? "post" : "pre"
        return v - 1
    proc/operator""()
        return "le_op([v])"

/datum/le_op_inplace
    var/v
    var/list/store
    New(n = 0)
        v = n
        store = list("a" = 10)
    proc/operator+=(other)
        v += other
    proc/operator-=(other)
        return v - other
    proc/operator[](key)
        return store[key]
    proc/operator[]=(key, val)
        store[key] = val

#if DM_BUILD >= 1648
/proc/test_le_pragma_math_precision()
    var/deg = 90
    CHECK_EQ(cos(90), 0)
    CHECK_EQ(cos(deg), 0)
#pragma push
#pragma math fast
    CHECK_EQ(cos(90) != 0, 1)
    CHECK_EQ(abs(cos(90)) < 1e-10, 1)
    CHECK_EQ(cos(deg) != 0, 1)
    CHECK_EQ(abs(cos(deg)) < 1e-10, 1)
#pragma math accurate
    CHECK_EQ(cos(90), 0)
    CHECK_EQ(cos(deg), 0)
#pragma math fast
    CHECK_EQ(cos(90) != 0, 1)
#pragma pop
    CHECK_EQ(cos(90), 0)
    CHECK_EQ(cos(deg), 0)

#pragma push
#pragma syntax C switch
/proc/le_c_switch_dm_for(n)
    var/out = 0
    for(var/i = 0, i < 2, i++)
        switch(n + i)
            case 1 to 2:
                out += 10
                break
            case 3, 4:
                out += 100
            case 5:
                out += 1
                break
            case 6:
                out += 2
            default:
                out += 50
    return out

#pragma syntax DM switch
/proc/le_dm_switch_restored(n)
    switch(n)
        if(1)
            return "one"
        else
            return "other"

#pragma syntax C for
/proc/le_c_for_dm_switch()
    var/i, j, sum = 0
    for(i = 0, j = 10; i < 3; i++, j -= 2)
        switch(i)
            if(0)
                sum += j
            if(1, 2)
                sum += j * 2
    return sum
#pragma pop

/proc/test_le_pragma_syntax_selective()
    CHECK_EQ(le_c_switch_dm_for(1), 20)
    CHECK_EQ(le_c_switch_dm_for(3), 202)
    CHECK_EQ(le_c_switch_dm_for(6), 102)
    CHECK_EQ(le_dm_switch_restored(1), "one")
    CHECK_EQ(le_dm_switch_restored(2), "other")
    CHECK_EQ(le_c_for_dm_switch(), 38)
#endif

#ifdef HAS_POWER_PRAGMA
/datum/le_inv_power
    proc/operator**(exp)
        return "pow:[exp]"
    proc/operator*(other)
        return "mul"

#pragma push
#pragma optimize ** off
/proc/le_pow_opt_off(datum/le_inv_power/p)
    return p ** 2

#pragma pop
/proc/le_pow_opt_popped(datum/le_inv_power/p)
    return p ** 2

/proc/test_le_pragma_optimize_push()
    var/datum/le_inv_power/p = new
    CHECK_EQ(le_pow_opt_off(p), "pow:2")
    CHECK_EQ(le_pow_opt_popped(p), "mul")
    CHECK_EQ(4 ** -1, 0.25)
    CHECK_EQ(p ** -1, "pow:-1")
#endif

#define LE_NUM 7
#define LE_COLLECT(head, rest...) list(head, ##rest)
#define LE_REP3(x) 3###x
#define LE_STR(x) #x

/proc/test_le_macro_variadic()
    var/list/one = LE_COLLECT("a")
    CHECK_EQ(one.len, 1)
    CHECK_EQ(one[1], "a")
    var/list/many = LE_COLLECT("a", "b", "c")
    CHECK_EQ(many.len, 3)
    CHECK_EQ(many[3], "c")
    var/sum = 0 LE_REP3(+ 2)
    CHECK_EQ(sum, 6)
    CHECK_EQ("LE_NUM", "LE_" + "NUM")
    CHECK_EQ("[LE_NUM]", "7")
    var/LE_NUM_EXT = 42
    CHECK_EQ(LE_NUM_EXT, 42)
    var/has_rel = 0
#if fexists("repeat.dm")
    has_rel = 1
#endif
    CHECK_EQ(has_rel, 1)
    var/has_dme = 0
#if fexists("../naptime.dme")
    has_dme = 1
#endif
    CHECK_EQ(has_dme, 1)
    var/has_missing = 0
#if fexists("no_such_naptime_file.dm")
    has_missing = 1
#endif
    CHECK_EQ(has_missing, 0)

#undef LE_NUM
#undef LE_COLLECT
#undef LE_REP3
#undef LE_STR

/proc/test_le_macro_context()
    CHECK_EQ(__PROC__, /proc/test_le_macro_context)
    CHECK_EQ(__TYPE__, null)
    var/datum/le_base/b = new
    var/datum/le_base/le_sub/s = new
#if DM_BUILD >= 1644
    CHECK_EQ(b.get_proc(), /datum/le_base/proc/get_proc)
#endif
    CHECK_EQ(b.get_type(), /datum/le_base)
    CHECK_EQ(s.get_type(), /datum/le_base/le_sub)
    var/n = 1 /* outer /* inner */ still ignored */ + 4
    CHECK_EQ(n, 5)

/proc/test_le_implied_type_assign()
    var/datum/le_base/le_sub/implied = le_echo(__IMPLIED_TYPE__)
    CHECK_EQ(implied, /datum/le_base/le_sub)
    var/datum/le_base/le_sub/holder = new
    CHECK_EQ(holder.type, /datum/le_base/le_sub)
    var/datum/le_base/le_sub/typed = new /datum/le_base
    CHECK_EQ(istype(typed), 0)
    CHECK_EQ(istype(typed, __IMPLIED_TYPE__), 0)
    typed = new /datum/le_base/le_sub/le_leaf
    CHECK_EQ(istype(typed), 1)
    CHECK_EQ(istype(typed, __IMPLIED_TYPE__), 1)
    CHECK_EQ(istype(typed, holder), 1)
    var/datum/le_other/o = new
    CHECK_EQ(istype(typed, o), 0)
    typed = null
    CHECK_EQ(istype(typed), 0)

#if DM_BUILD >= 1648
/proc/test_le_implied_type_astype()
    var/datum/le_base/base_ref = new /datum/le_base/le_sub
    var/datum/le_base/le_sub/cast_ok = astype(base_ref)
    CHECK_EQ(cast_ok, base_ref)
    var/datum/le_other/cast_bad = astype(base_ref)
    CHECK_EQ(cast_bad, null)
    var/untyped_ref = base_ref
    var/datum/le_base/le_sub/untyped_ok = astype(untyped_ref)
    CHECK_EQ(untyped_ok, base_ref)
    var/datum/le_other/untyped_bad = astype(untyped_ref)
    CHECK_EQ(untyped_bad, null)
    var/datum/le_base/le_sub/wrong = new /datum/le_base
    CHECK_EQ(astype(wrong), null)
    CHECK_EQ(astype(wrong, __IMPLIED_TYPE__), null)
    wrong = new /datum/le_base/le_sub
    CHECK_EQ(astype(wrong), wrong)
    CHECK_EQ(astype(wrong, __IMPLIED_TYPE__), wrong)
    var/datum/le_base/le_sub/proto_inst = new
    CHECK_EQ(astype(base_ref, proto_inst), base_ref)
    CHECK_EQ(astype(new /datum/le_base, proto_inst), null)

/proc/test_le_implied_type_astype_rhs_macro()
    var/datum/le_base/base_ref = new /datum/le_base/le_sub
    var/datum/le_other/explicit_decl = astype(base_ref, __IMPLIED_TYPE__)
    CHECK_EQ(explicit_decl, null)
    var/datum/le_other/explicit_assign
    explicit_assign = astype(base_ref, __IMPLIED_TYPE__)
    CHECK_EQ(explicit_assign, null)
#endif

/proc/test_le_nameof_variants(param_x)
    var/local_v = 1
    var/datum/le_base/b = new
    CHECK_EQ(local_v + b.val, 11)
    CHECK_EQ(nameof(local_v), "local_v")
    CHECK_EQ(nameof(param_x), "param_x")
    CHECK_EQ(nameof(::le_gvar), "le_gvar")
    CHECK_EQ(nameof(global.le_gvar), "le_gvar")
    CHECK_EQ(nameof(b.val), "val")
    CHECK_EQ(nameof(/datum/le_base::val), "val")
    CHECK_EQ(nameof(/proc/le_echo), "le_echo")
    CHECK_EQ(nameof(/datum/le_base/proc/compute), "compute")
    CHECK_EQ(nameof(/datum/le_base::compute()), "compute")
    CHECK_EQ(nameof(__PROC__), "test_le_nameof_variants")
    CHECK_EQ(nameof(/datum/le_base/le_sub/le_leaf), "le_leaf")
    CHECK_EQ(nameof(/datum/le_base), "le_base")
    CHECK_EQ(nameof(/obj), "obj")

/proc/le_opt_args(a = 10, b = 20)
    return list(a, b, args.len)

/proc/le_plain_args(a, b)
    return list(a, b, args.len)

/proc/le_var_args()
    return args.len

/datum/le_fwd_parent
    proc/collect(a, b)
        return "[a]|[b]|[args.len]"

/datum/le_fwd_child
    parent_type = /datum/le_fwd_parent
    collect(a, b)
        args[1] = "mod"
        return ..()

/proc/test_le_calls_arguments_optional()
    var/list/r1 = le_opt_args()
    CHECK_EQ(r1[1], 10)
    CHECK_EQ(r1[2], 20)
    CHECK_EQ(r1[3], 2)
    var/list/r2 = le_opt_args(null)
    CHECK_EQ(r2[1], 10)
    CHECK_EQ(r2[2], 20)
    CHECK_EQ(r2[3], 2)
    var/list/r_zero = le_opt_args(0, "")
    CHECK_EQ(r_zero[1], 0)
    CHECK_EQ(r_zero[2], "")
    var/list/r3 = le_opt_args(1, 2, 3, 4)
    CHECK_EQ(r3[1], 1)
    CHECK_EQ(r3[2], 2)
    CHECK_EQ(r3[3], 4)
    var/list/p0 = le_plain_args()
    CHECK_EQ(p0[1], null)
    CHECK_EQ(p0[2], null)
    CHECK_EQ(p0[3], 2)
    var/list/p1 = le_plain_args(5)
    CHECK_EQ(p1[1], 5)
    CHECK_EQ(p1[2], null)
    CHECK_EQ(p1[3], 2)
    CHECK_EQ(le_var_args(), 0)
    CHECK_EQ(le_var_args(1, 2, 3), 3)
    var/datum/le_fwd_child/fc = new
    CHECK_EQ(fc.collect("orig", "keep"), "mod|keep|2")
    var/datum/le_base/le_sub/s = new
    CHECK_EQ(s.chain("x", "y"), "sub2:sub1:base:x:y")

/proc/le_three(a = 1, b = 2, c = 3)
    return "[a],[b],[c]"

/proc/test_le_calls_arguments_named_errors()
    var/datum/le_base/le_sub/s = new
    CHECK_EQ(s.renamed(beta = 9, alpha = 4), "4+9")
    var/bad_named = 0
    try
        s.renamed(first = 5)
    catch(var/exception/e1)
        bad_named = istype(e1, /exception)
    CHECK_EQ(bad_named, 1)
    var/unknown_named = 0
    try
        le_three(bogus = 1)
    catch(var/exception/e2)
        unknown_named = istype(e2, /exception)
    CHECK_EQ(unknown_named, 1)
    CHECK_EQ(le_three(arglist(list())), "1,2,3")
    CHECK_EQ(le_three(arglist(list(7, "c" = 9))), "7,2,9")
    CHECK_EQ(le_three(arglist(list("c" = 8, "a" = 5))), "5,2,8")
    var/datum/le_base/b = new
    CHECK_EQ(call(b, /datum/le_base::compute())(5), 15)
    CHECK_EQ(hascall(s, "compute"), 1)
    CHECK_EQ(hascall(s, "no_such_proc"), 0)
    CHECK_EQ(hascall(null, "compute"), 0)

/proc/le_fact(n)
    if(n <= 1)
        return 1
    return n * .(n - 1)

/proc/le_dot_default()
    var/list/tmp = list()
    tmp += 1

/proc/le_dot_implicit()
    . = 42

/proc/le_dot_bare_return()
    . = 55
    return
    . = 99

/proc/le_dot_override_return()
    . = 55
    return 77

/proc/le_make_typed_sub() as /datum/le_base/le_sub
    return new /datum/le_base/le_sub

/proc/le_make_typed_null() as /datum/le_base/le_sub
    return null

/proc/test_le_calls_return_recursion()
    CHECK_EQ(le_fact(5), 120)
    CHECK_EQ(le_fact(1), 1)
    CHECK_EQ(le_dot_default(), null)
    CHECK_EQ(le_dot_implicit(), 42)
    CHECK_EQ(le_dot_bare_return(), 55)
    CHECK_EQ(le_dot_override_return(), 77)
    CHECK_EQ(le_make_typed_sub().val, 15)
    CHECK_EQ(le_make_typed_null()?.val, null)

#if DM_BUILD >= 1648
/datum/le_stack_host
    proc/outer(x)
        var/list/info = inner()
        info["after_x"] = x
        return info

    proc/inner()
        var/list/out = list()
        out["callee_type"] = callee.type
        out["callee_src"] = callee.src
        out["caller_src"] = caller.src
        out["caller_proc"] = caller.proc
        out["before_arg"] = caller.args[1]
        caller.args[1] = "mutated"
        return out

/proc/test_le_calls_stack_caller_args()
    var/datum/le_stack_host/h = new
    var/list/info = h.outer("init")
    CHECK_EQ(info["callee_type"], /callee)
    CHECK_EQ(info["callee_src"], h)
    CHECK_EQ(info["caller_src"], h)
    CHECK_EQ(info["caller_proc"], /datum/le_stack_host/proc/outer)
    CHECK_EQ(info["before_arg"], "init")
    CHECK_EQ(info["after_x"], "mutated")
#endif

/proc/le_static_counter()
    var/global/count = 0
    count++
    return count

/proc/le_local_const()
    var/const/limit = 777
    return limit

/proc/test_le_types_scope_operators()
    var/le_gvar = 999
    CHECK_EQ(le_gvar, 999)
    CHECK_EQ(::le_gvar, 100)
    var/datum/le_base/b = new
    CHECK_EQ(b.le_shadowed(), "datum")
    CHECK_EQ(b.call_global_shadowed(), "global")
    var/shared = 1
    CHECK_EQ(shared, 1)
    CHECK_EQ(/datum/le_base::shared, 40)
    /datum/le_base::shared = 45
    CHECK_EQ(/datum/le_base::shared, 45)
    CHECK_EQ(b.shared, 45)
    /datum/le_base::shared = 40
    var/datum/le_base/le_sub/le_leaf/leaf = new
    CHECK_EQ(leaf.val, 22)
    leaf.val = 123
    CHECK_EQ(leaf::val, 22)
    CHECK_EQ(initial(leaf.val), 22)
    var/c1 = le_static_counter()
    var/c2 = le_static_counter()
    CHECK_EQ(c2, c1 + 1)
    CHECK_EQ(le_local_const(), 777)
    CHECK_EQ(b.limit, 30)
    CHECK_EQ("le_gvar" in global.vars, 1)
    CHECK_EQ(global.vars["le_gvar"], 100)
    global.vars["le_gvar"] = 105
    CHECK_EQ(::le_gvar, 105)
    global.vars["le_gvar"] = 100

/proc/test_le_types_paths_predicates()
    var/datum/le_base/le_sub/s = new
    CHECK_EQ(ispath(/datum/le_base/le_sub), 1)
    CHECK_EQ(ispath(s), 0)
    CHECK_EQ(ispath(null), 0)
    CHECK_EQ(ispath(/datum/le_base/le_sub/le_leaf, /datum/le_base), 1)
    CHECK_EQ(ispath(/datum/le_base, /datum/le_base/le_sub), 0)
    CHECK_EQ(ispath(/datum/le_base/le_sub/le_leaf, s), 1)
    var/list/both = typesof(/datum/le_base/le_sub, /datum/le_other)
    CHECK_EQ(/datum/le_base/le_sub in both, 1)
    CHECK_EQ(/datum/le_base/le_sub/le_leaf in both, 1)
    CHECK_EQ(/datum/le_other in both, 1)
    CHECK_EQ(/datum/le_base in both, 0)
    var/list/procs = typesof(/datum/le_base/proc)
    CHECK_EQ(/datum/le_base/proc/compute in procs, 1)
    CHECK_EQ(issaved(s.val), 1)
    CHECK_EQ(issaved(s.scratch), 0)
#if DM_BUILD >= 1674
    CHECK_EQ(issaved(s.limit), 0)
#endif
    CHECK_EQ(issaved(s.shared), 0)
    CHECK_EQ(istype(list(), /datum), 0)
    CHECK_EQ(istype(world, /datum), 0)
    CHECK_EQ(istype(s, /datum), 1)
#if DM_BUILD >= 1648
    CHECK_EQ(istype(vector(1, 2), /datum), 0)
    CHECK_EQ(istype(alist(), /datum), 0)
#endif

/proc/le_drop_ref()
    var/datum/le_gc_probe/p = new("auto")
    if(p.label)
        p = null

/proc/le_make_tagged(t)
    var/datum/le_gc_probe/tagged = new("tagged")
    tagged.tag = t

/proc/le_clear_tag(t)
    var/datum/le_gc_probe/found = locate(t)
    CHECK_EQ(istype(found, /datum/le_gc_probe), 1)
    found.tag = null

/proc/test_le_objects_garbage_collection()
    le_gc_dels = 0
    le_drop_ref()
    CHECK_EQ(le_gc_dels, 1)
    le_make_tagged("le-gc-immortal")
    CHECK_EQ(le_gc_dels, 1)
    le_clear_tag("le-gc-immortal")
    CHECK_EQ(le_gc_dels, 2)
    var/datum/le_gc_probe/a = new("del")
    var/datum/le_gc_probe/alias = a
    del a
    CHECK_EQ(alias, null)
    CHECK_EQ(le_gc_dels, 3)

/proc/le_count_to(upper)
    var/hits = 0
    try
        for(var/i = 1 to upper)
            hits++
    catch(var/exception/e)
        return trimtext(e.name)
    return hits

/proc/test_le_flow_for_upper_bound()
    CHECK_EQ(le_count_to(0), 0)
    CHECK_EQ(le_count_to(2.5), 2)
    CHECK_EQ(le_count_to(null), "bad number")
    CHECK_EQ(le_count_to("7"), "bad number")

/proc/test_le_flow_for_numeric_and_copy()
    var/list/down = list()
    for(var/i in 5 to 1 step -2)
        down += i
    CHECK_EQ(down.Join(","), "5,3,1")
    var/empty_hits = 0
    for(var/i in 5 to 1)
        empty_hits++
    CHECK_EQ(empty_hits, 0)
    var/list/frac = list()
    for(var/f in 0 to 1 step 0.5)
        frac += f
    CHECK_EQ(frac.Join(","), "0,0.5,1")
    var/limit = 3
    var/inc = 1
    var/list/once = list()
    for(var/n in 1 to limit step inc)
        once += n
        limit = 10
        inc = 5
    CHECK_EQ(once.Join(","), "1,2,3")
    var/list/src_list = list(10, 20, 30)
    var/list/seen = list()
    for(var/x in src_list)
        seen += x
        if(x == 10)
            src_list += 40
            src_list.Cut(2, 3)
    CHECK_EQ(seen.Join(","), "10,20,30")
    var/datum/le_base/b = new
    var/datum/le_base/le_sub/s = new
    var/obj/o_item = new
    var/mob/m_item = new
    var/list/mixed = list(null, 5, "hi", b, s, o_item, m_item)
    var/sub_count = 0
    for(var/datum/le_base/le_sub/item in mixed)
        sub_count++
        CHECK_EQ(item, s)
    CHECK_EQ(sub_count, 1)
    var/atom_count = 0
    for(var/v as obj|mob in mixed)
        atom_count++
        CHECK_EQ(ismovable(v), 1)
    CHECK_EQ(atom_count, 2)
    del o_item
    del m_item
    var/ext
    for(ext in list("p", "q"))
        if(ext == "z")
            break
    CHECK_EQ(ext, null)
    for(ext in list("p", "q", "r"))
        if(ext == "q")
            break
    CHECK_EQ(ext, "q")
    var/k = 0
    var/acc = 0
    for(, k < 5, k++)
        if(k == 2)
            continue
        acc += k
    CHECK_EQ(acc, 8)
    var/m = 0
    for(;;)
        m++
        if(m == 3)
            break
    CHECK_EQ(m, 3)

/proc/test_le_flow_switch_semantics()
    le_side_hits = 0
    var/picked = null
    switch(le_bump("beta"))
        if("alpha")
            picked = 1
        if("beta", "gamma")
            picked = 2
        else
            picked = 3
    CHECK_EQ(le_side_hits, 1)
    CHECK_EQ(picked, 2)
    var/path_hit = null
    switch(/datum/le_base/le_sub)
        if(/datum/le_base)
            path_hit = "base"
        if(/datum/le_base/le_sub)
            path_hit = "sub"
    CHECK_EQ(path_hit, "sub")

/proc/le_throw_deep(val)
    throw val

/proc/test_le_flow_exception_edges()
    var/caught_null = 0
    var/val_null = "sentinel"
    try
        throw null
    catch(var/e1)
        caught_null = 1
        val_null = e1
    CHECK_EQ(caught_null, 1)
    CHECK_EQ(val_null, null)
    var/caught_zero = 0
    var/val_zero = "sentinel"
    try
        throw 0
    catch(var/e2)
        caught_zero = 1
        val_zero = e2
    CHECK_EQ(caught_zero, 1)
    CHECK_EQ(val_zero, 0)
    var/caught_empty = 0
    var/val_empty = "sentinel"
    try
        throw ""
    catch(var/e3)
        caught_empty = 1
        val_empty = e3
    CHECK_EQ(caught_empty, 1)
    CHECK_EQ(val_empty, "")
    var/bare_ran = 0
    try
        throw "ignored"
    catch
        bare_ran = 1
    CHECK_EQ(bare_ran, 1)
    try
        throw "swallowed"
    catch
    var/rethrown = null
    try
        try
            le_throw_deep("deep")
        catch(var/inner)
            throw "re:[inner]"
    catch(var/outer)
        rethrown = outer
    CHECK_EQ(rethrown, "re:deep")
    var/assert_caught = 0
    try
        ASSERT(0)
    catch(var/exception/ae)
        assert_caught = istype(ae, /exception)
    CHECK_EQ(assert_caught, 1)
    ASSERT(1)
    var/div_caught = 0
    var/div_caught_result = "unchanged"
    try
        var/z = 0
        div_caught_result = 1 / z
    catch(var/exception/de)
        div_caught = istype(de, /exception)
    CHECK_EQ(div_caught, 1)
    CHECK_EQ(div_caught_result, "unchanged")

/proc/le_callee_sleeper(list/events)
    events += "c_before"
    sleep(1)
    events += "c_after"
    return "c_ret"

/proc/le_waitfor_mid(list/events)
    set waitfor = 0
    . = "early_dot"
    events += "b_before"
    le_callee_sleeper(events)
    events += "b_after"
    . = "late_dot"

/proc/test_le_flow_scheduler_edges()
    var/list/sp_events = list()
    var/local_v = "orig"
    spawn(-1)
        sp_events += "spawned:[local_v]"
        local_v = "fork_changed"
    sp_events += "main:[local_v]"
    sleep(1)
    CHECK_EQ(sp_events.Join(","), "spawned:orig,main:orig")
    var/list/wf_events = list()
    var/ret = le_waitfor_mid(wf_events)
    CHECK_EQ(ret, "early_dot")
    CHECK_EQ(wf_events.Join(","), "b_before,c_before")
    sleep(2)
    CHECK_EQ(wf_events.Join(","), "b_before,c_before,c_after,b_after")
    var/list/del_events = list()
    var/datum/le_sleep_src/s1 = new(del_events)
    var/datum/le_sleep_src/s2 = new(del_events)
    s1.wait_attached()
    s2.wait_detached()
    del s1
    del s2
    sleep(3)
    CHECK_EQ("attached_start" in del_events, 1)
    CHECK_EQ("attached_end" in del_events, 0)
    CHECK_EQ("detached_start" in del_events, 1)
    CHECK_EQ("detached_end" in del_events, 1)
    var/list/yield_events = list()
    spawn(0)
        yield_events += "zero"
    sleep(0)
    CHECK_EQ(yield_events.Join(","), "zero")
    sleep(-1)

/proc/le_ptr_param_and_dot(arg_v)
    var/pa = &arg_v
    var/pd = &.
    *pa += 5
    *pd = arg_v * 2

/proc/le_return_dead_local_ptr()
    var/temp = 123
    if(temp)
        return &temp

/proc/le_sleep_mutate_ptr(list/out)
    set waitfor = 0
    var/v = 10
    out["ptr"] = &v
    sleep(2)
    out["seen"] = v

/proc/le_check_ptr_rc(datum/le_base/b)
    var/rc_before = refcount(b)
    var/pf = &b.val
    CHECK_EQ(*pf, 7)
    CHECK_EQ(refcount(b) > rc_before, 1)
    pf = null

/proc/test_le_pointers_semantics_lifecycle()
    CHECK_EQ(le_ptr_param_and_dot(4), 18)
    var/datum/le_base/b = new(7)
    var/datum/le_base/pb = &b
    CHECK_EQ(pb.compute(3), 10)
    CHECK_EQ((*pb).compute(3), 10)
    var/list/L = list(10, 20, 30)
    var/list/pl = &L
    CHECK_EQ(L.len, 3)
    CHECK_EQ(pl[2], 20)
    CHECK_EQ((*pl)[2], 20)
    var/rc_out = refcount(b)
    le_check_ptr_rc(b)
    CHECK_EQ(refcount(b), rc_out)
    var/dead_local = le_return_dead_local_ptr()
    CHECK_EQ(ispointer(dead_local), 1)
    CHECK_EQ(*dead_local, null)
    *dead_local = 55
    CHECK_EQ(*dead_local, null)
    var/datum/le_base/doomed = new(88)
    var/dead_obj = &doomed.val
    del doomed
    CHECK_EQ(ispointer(dead_obj), 1)
    var/dead_obj_threw = 0
    var/dead_obj_threw_result = "unchanged"
    try
        dead_obj_threw_result = *dead_obj
    catch(var/exception/de)
        dead_obj_threw = istype(de, /exception)
    CHECK_EQ(dead_obj_threw, 1)
    CHECK_EQ(dead_obj_threw_result, "unchanged")
    var/list/shrink = list(1, 2)
    var/pe = &shrink[2]
    shrink.Cut(2)
    var/oob_threw = 0
    var/oob_threw_result = "unchanged"
    try
        oob_threw_result = *pe
    catch(var/exception/oe)
        oob_threw = istype(oe, /exception)
    CHECK_EQ(oob_threw, 1)
    CHECK_EQ(oob_threw_result, "unchanged")
    var/list/sl = list()
    le_sleep_mutate_ptr(sl)
    var/slp = sl["ptr"]
    *slp = 99
    sleep(3)
    CHECK_EQ(sl["seen"], 99)
    var/sp_val = 1
    var/sp_ptr = &sp_val
    var/list/sp_seen = list()
    spawn(0)
        sp_val = 200
        sp_seen += *sp_ptr
    *sp_ptr = 50
    sleep(1)
    CHECK_EQ(sp_val, 50)
    CHECK_EQ(sp_seen.len, 1)
    if(sp_seen.len)
        CHECK_EQ(sp_seen[1], 50)

/proc/test_le_operators_precedence_shortcircuit()
    CHECK_EQ(1 in null, 0)
    CHECK_EQ(1 in 5, 0)
    CHECK_EQ("a" in "abc", 0)
    var/obj/holder = new
    var/obj/inside = new(holder)
    CHECK_EQ(inside in holder, 1)
    CHECK_EQ(holder in inside, 0)
    del inside
    del holder
    CHECK_EQ(!0 in list(2), 0)
    CHECK_EQ(!(0 in list(2)), 1)
    var/a = 1
    var/b = 2
    var/c = 3
    a = b += c
    CHECK_EQ(a, 5)
    CHECK_EQ(b, 5)
    a = 1
    b = 2
    (a = b) += c
    CHECK_EQ(a, 5)
    CHECK_EQ(b, 2)
    le_side_hits = 0
    CHECK_EQ(0 && le_bump(1), 0)
    CHECK_EQ("" && le_bump(1), "")
    CHECK_EQ(null && le_bump(1), null)
    CHECK_EQ("ok" || le_bump(1), "ok")
    CHECK_EQ(1 ? "t" : le_bump(1), "t")
    CHECK_EQ(0 ? le_bump(1) : "f", "f")
    var/datum/le_base/none = null
    none?.val = le_bump(9)
    none?:val = le_bump(9)
    var/list/bad_list = null
    bad_list?[le_bump(1)] = le_bump(2)
    CHECK_EQ(le_side_hits, 0)
    var/list/slot = list(0, 5)
    var/idx = 0
    slot[++idx] ||= 77
    CHECK_EQ(idx, 1)
    CHECK_EQ(slot[1], 77)
    slot[++idx] &&= 88
    CHECK_EQ(idx, 2)
    CHECK_EQ(slot[2], 88)
    CHECK_EQ(null + 5, 5)
    CHECK_EQ(null * 3, 0)
    CHECK_EQ("[null]", "")
    CHECK_EQ(~0, 16777215)
    CHECK_EQ(1 << 24, 0)
    CHECK_EQ(1 << 23, 8388608)
    CHECK_EQ(5.5 % 2.5, 1)
    CHECK_EQ(5.5 %% 2.5, 0.5)
    var/matrix/m = matrix().Scale(2, 4)
    var/matrix/inv = ~m
    CHECK_EQ(inv.a, 0.5)
    CHECK_EQ(inv.e, 0.25)
    CHECK_EQ(m.a, 2)

/proc/test_le_operators_overload_semantics()
    var/datum/le_op/x = new(10)
    CHECK_EQ(-x, -10)
    CHECK_EQ(x - 3, 7)
    CHECK_EQ(x * 3, 30)
    CHECK_EQ(x / 2, 5)
    CHECK_EQ(x % 4, 2)
    CHECK_EQ(x %% 3.5, 3)
    CHECK_EQ(x | 5, 15)
    CHECK_EQ(x & 6, 2)
    CHECK_EQ(x ^ 3, 9)
    CHECK_EQ(~x & 15, 5)
    CHECK_EQ(x << 1, 20)
    CHECK_EQ(x >> 1, 5)
    CHECK_EQ(x < 12, 1)
    CHECK_EQ(x >= 12, 0)
    CHECK_EQ(x >= 10, 1)
    CHECK_EQ(x > 5, 1)
    CHECK_EQ(x <= 5, 0)
    CHECK_EQ(x <= 10, 1)
    var/datum/le_op/orig = new(4)
    var/datum/le_op/cur = orig
    cur += 6
    CHECK_EQ(cur != orig, 1)
    CHECK_EQ(cur.v, 10)
    CHECK_EQ(orig.v, 4)
    var/datum/le_op_inplace/ip = new(4)
    var/datum/le_op_inplace/ip_ref = ip
    ip += 6
    CHECK_EQ(ip, ip_ref)
    CHECK_EQ(ip.v, 10)
    ip -= 3
    CHECK_EQ(ip, 7)
    var/datum/le_op/into = new(1)
    var/datum/le_op/into_ref = into
    into := 42
    CHECK_EQ(into, into_ref)
    CHECK_EQ(into.v, 42)
    var/plain = 1
    plain := 9
    CHECK_EQ(plain, 9)
    var/datum/le_op/step1 = new(5)
    var/s1 = step1
    var/r_post = s1++
    CHECK_EQ(r_post, step1)
    CHECK_EQ(s1, 6)
    CHECK_EQ(step1.log, "post")
    var/datum/le_op/step2 = new(5)
    var/s2 = step2
    var/r_pre = ++s2
    CHECK_EQ(r_pre, 6)
    CHECK_EQ(s2, 6)
    CHECK_EQ(step2.log, "pre")
    var/datum/le_op/step3 = new(5)
    var/s3 = step3
    var/r_dpost = s3--
    CHECK_EQ(r_dpost, step3)
    CHECK_EQ(s3, 4)
    CHECK_EQ(step3.log, "post")
    var/datum/le_op/step4 = new(5)
    var/s4 = step4
    var/r_dpre = --s4
    CHECK_EQ(r_dpre, 4)
    CHECK_EQ(s4, 4)
    CHECK_EQ(step4.log, "pre")
    CHECK_EQ("[step1]", "le_op(5)")
    CHECK_EQ(json_decode(json_encode(step1)), "le_op(5)")
    var/datum/le_op_inplace/box = new
    CHECK_EQ(box["a"], 10)
    CHECK_EQ(box?["a"], 10)
    box?["a"] = 25
    CHECK_EQ(box["a"], 25)
    var/datum/le_op_inplace/null_box = null
    CHECK_EQ(null_box?["a"], null)

/proc/test_le_operators_overload_equiv_and_order()
    CHECK_EQ(list(1, 2) ~= list(1, 2), 1)
    CHECK_EQ(list(1, 2) ~! list(1, 3), 1)
    CHECK_EQ(list(list(1)) ~= list(list(1)), 0)
    var/datum/le_base/d1 = new(5)
    var/datum/le_base/d2 = new(5)
    CHECK_EQ(d1 ~= d1, 1)
    CHECK_EQ(d1 ~= d2, 0)
    CHECK_EQ(d1 ~! d2, 1)
#if DM_BUILD >= 1648
    var/datum/le_op/a = new(3)
    var/datum/le_op/b = new(8)
    CHECK_EQ(a <=> b, -1)
    CHECK_EQ(b <=> a, 1)
    CHECK_EQ(a <=> 3, 0)
    CHECK_EQ("B" <=> "a", -1)
    CHECK_EQ("a" <=> "B", 1)
    CHECK_EQ("a" <=> "a", 0)
#endif
