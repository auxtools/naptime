/proc/register_operators()
    test("operators/io/error_arg_release", /proc/test_flatest_io_error_arg_release, 2993734)
#if DM_BUILD >= 1652
    test("operators/io/infix_error_release", /proc/test_io_infix_error_release, 2993734)
#else
    skip("operators/io/infix_error_release", "unsafe output overload before 516.1652", 2993734)
#endif
    test("operators/output/value_error", /proc/test_output_value_error, 2993781)
    test("operators/eval/shortcircuit_counts", /proc/test_eval_shortcircuit_counts)
    test("operators/compare/instance_rhs", /proc/test_fl_compare_instance, list(2983414, 2989336))
    test("operators/assign/shift", /proc/test_shift_assign, 2992876)
    test("operators/assign/shift_left_fallback", /proc/test_shift_left_fallback, 2992876)
    test("operators/assign/shift_right_fallback", /proc/test_shift_right_fallback, 2992876)
    test("operators/compare/equivalence", /proc/test_equivalence, 2992793)
    test("operators/compare/equivalence_dispatch", /proc/test_equivalence_dispatch, 2992793)
    test("operators/turn", /proc/test_turn, 2992545)
    test("operators/turn/mob_area", /proc/test_turn_mob_area, 2992545)
    test("operators/throw", /proc/test_operator_throw, 2992875)
    test("operators/step/statement", /proc/test_step_statement, list(2992876, 2993671))
    test("operators/step/statement_datum", /proc/test_step_statement_datum, 2992876)
    test("operators/overload/mob_add", /proc/test_overload_mob_add, 2297934)
    test("operators/overload/datum_shift_and_add_assign", /proc/test_overload_datum_shift_and_add_assign, 2304873)
    test("operators/overload/mod_datum", /proc/test_overload_mod_datum, 2323056)
    test("operators/overload/pow_datum", /proc/test_overload_pow_datum, 2323078)
    test("operators/overload/equiv_self_identity", /proc/test_overload_equiv_self_identity, 2374996)
#ifdef SAFE_PREFIX_REFERENCE
    test("operators/step/reference", /proc/test_step_reference, list(2857111, 2993672))
#else
    skip("operators/step/reference", "bad prefix references on 516.1690", list(2857111, 2993672))
#endif

/datum/operand
    var/value

    New(n)
        value = n

    proc/operator+=(other)
        return value + other

    proc/operator<<=(other)
        return value << other

    proc/operator>>=(other)
        return value >> other

    proc/operator~=(other)
        return value == other

    proc/operator~!(other)
        return value != other

    proc/operator_turn(angle)
        return value + angle

    proc/operator+(other)
        throw "sum"

    proc/operator++()
        return value + 1

    proc/operator--()
        return value - 1

/proc/test_shift_assign()
    var/datum/operand/original = new(6)
    var/a = original
    var/b = original
    var/c = original
    CHECK_EQ((a <<= 2), 24)
    CHECK_EQ(a, 24)
    CHECK_EQ((b >>= 1), 3)
    CHECK_EQ(b, 3)
    CHECK_EQ((c += 3), 9)
    CHECK_EQ(c, 9)
    CHECK_EQ(original.value, 6)

/datum/shift_box
    var/offset

    New(n = 0)
        offset = n

    proc/operator<<(amount)
        return new /datum/shift_box(offset - amount)

    proc/operator>>(amount)
        return new /datum/shift_box(offset + amount)

/proc/test_shift_left_fallback()
    var/datum/shift_box/original = new(10)
    var/datum/shift_box/cur = original
    cur <<= 3
    CHECK_EQ(cur != original, 1)
    CHECK_EQ(cur.offset, 7)
    CHECK_EQ(original.offset, 10)

/proc/test_shift_right_fallback()
    var/datum/shift_box/original = new(10)
    var/datum/shift_box/cur = original
    cur >>= 5
    CHECK_EQ(cur != original, 1)
    CHECK_EQ(cur.offset, 15)
    CHECK_EQ(original.offset, 10)

/proc/test_equivalence()
    var/datum/operand/a = new(3)
    CHECK_EQ(a ~= 3, 1)
    CHECK_EQ(a ~= 5, 0)
    CHECK_EQ(a ~! 3, 0)
    CHECK_EQ(a ~! 5, 1)

/datum/equiv_only
    var/result
    var/calls = 0

    New(r)
        result = r

    proc/operator~=(other)
        calls++
        return result

/datum/inequiv_only
    var/result
    var/calls = 0

    New(r)
        result = r

    proc/operator~!(other)
        calls++
        return result

/datum/equiv_both
    var/eq_result
    var/neq_result
    var/trace = ""

    New(eq_r, neq_r)
        eq_result = eq_r
        neq_result = neq_r

    proc/operator~=(other)
        trace += "E"
        return eq_result

    proc/operator~!(other)
        trace += "N"
        return neq_result

/proc/test_equivalence_dispatch()
    var/datum/equiv_only/eq_t = new(1)
    CHECK_EQ(eq_t ~= 3, 1)
    CHECK_EQ(eq_t.calls, 1)
    CHECK_EQ(eq_t ~! 3, 0)
    CHECK_EQ(eq_t.calls, 2)

    var/datum/equiv_only/eq_f = new(0)
    CHECK_EQ(eq_f ~= 3, 0)
    CHECK_EQ(eq_f.calls, 1)
    CHECK_EQ(eq_f ~! 3, 1)
    CHECK_EQ(eq_f.calls, 2)

    var/datum/inequiv_only/neq_t = new(1)
    CHECK_EQ(neq_t ~! 3, 1)
    CHECK_EQ(neq_t.calls, 1)
    CHECK_EQ(neq_t ~= 3, 0)
    CHECK_EQ(neq_t.calls, 2)

    var/datum/inequiv_only/neq_f = new(0)
    CHECK_EQ(neq_f ~! 3, 0)
    CHECK_EQ(neq_f.calls, 1)
    CHECK_EQ(neq_f ~= 3, 1)
    CHECK_EQ(neq_f.calls, 2)

    var/datum/equiv_both/both_one = new(1, 1)
    CHECK_EQ(both_one ~= 3, 1)
    CHECK_EQ(both_one.trace, "E")
    CHECK_EQ(both_one ~! 3, 1)
    CHECK_EQ(both_one.trace, "EN")

    var/datum/equiv_both/both_zero = new(0, 0)
    CHECK_EQ(both_zero ~= 3, 0)
    CHECK_EQ(both_zero.trace, "E")
    CHECK_EQ(both_zero ~! 3, 0)
    CHECK_EQ(both_zero.trace, "EN")

/proc/test_turn()
    var/datum/operand/a = new(3)
    CHECK_VALUE(turn(a, 90), 93)
    CHECK_VALUE(turn(a, -45), -42)
    CHECK_EQ(a.value, 3)

/mob/turn_mob
    var/calls = 0

    proc/operator_turn(angle)
        calls++
        return angle + 100

/area/turn_area
    var/calls = 0

    proc/operator_turn(angle)
        calls++
        return angle + 200

/proc/test_turn_mob_area()
    var/mob/turn_mob/m = new
    var/area/turn_area/a = new
    CHECK_VALUE(turn(m, 10), 110)
    CHECK_EQ(m.calls, 1)
    CHECK_EQ(a.calls, 0)
    CHECK_VALUE(turn(a, 10), 210)
    CHECK_EQ(m.calls, 1)
    CHECK_EQ(a.calls, 1)
    del m
    del a

/proc/test_operator_throw()
    var/datum/operand/a = new(3)
    var/result
    try
        result = a + 1
    catch(var/error)
        result = error
    CHECK_EQ(result, "sum")

/proc/test_step_statement()
    var/datum/operand/original = new(3)
    var/a = original
    var/b = original
    var/c = original
    var/d = original
    a++
    --b
    ++c
    d--
    CHECK_EQ(a == 4, 1)
    CHECK_EQ(b == 2, 1)
    CHECK_EQ(c == 4, 1)
    CHECK_EQ(d == 2, 1)
    CHECK_EQ(original.value, 3)

/proc/test_step_statement_datum()
    var/datum/operand/step/original = new(3)
    var/datum/operand/step/cur = original
    cur++
    CHECK_EQ(istype(cur, /datum/operand/step), 1)
    CHECK_EQ(cur != original, 1)
    var/next_val = istype(cur, /datum/operand/step) ? cur.value : null
    CHECK_EQ(next_val, 4)
    CHECK_EQ(original.value, 3)

/datum/operand/step
    operator++()
        return new /datum/operand/step(value + 1)

    operator--()
        return new /datum/operand/step(value - 1)

/proc/test_step_reference()
    var/datum/operand/step/a = new(3)
    var/datum/operand/step/b = ++a
    CHECK_EQ(a, b)
    a = null
    CHECK_EQ(b.value, 4)
    var/datum/operand/step/c = --b
    CHECK_EQ(b, c)
    b = null
    CHECK_EQ(c.value, 3)

/proc/fl_expect_cmp_error(lhs, rhs, op)
    var/threw = 0
    var/res = "sentinel"
    try
        switch(op)
            if("<")
                res = (lhs < rhs)
            if(">")
                res = (lhs > rhs)
            if("<=")
                res = (lhs <= rhs)
            if(">=")
                res = (lhs >= rhs)
#if DM_BUILD >= 1648
            if("<=>")
                res = (lhs <=> rhs)
#endif
    catch(var/exception/e)
        threw = istype(e, /exception)
    return threw ? "ERR" : "VAL:[nt_value(res)]"

/proc/test_fl_compare_instance()
    var/list/empty = list()
    var/list/assoc = list("foo" = 1)
    var/matrix/m = matrix()
    var/datum/d = new
    CHECK_EQ(fl_expect_cmp_error(empty, 3, ">"), "ERR")
    CHECK_EQ(fl_expect_cmp_error(empty, -1, ">"), "ERR")
    CHECK_EQ(fl_expect_cmp_error(d, 3, "<"), "ERR")
    CHECK_EQ(fl_expect_cmp_error(3, empty, "<"), "ERR")
    CHECK_EQ(fl_expect_cmp_error(-1, empty, "<"), "ERR")
    CHECK_EQ(fl_expect_cmp_error(3, empty, ">"), "ERR")
    CHECK_EQ(fl_expect_cmp_error(3, empty, "<="), "ERR")
    CHECK_EQ(fl_expect_cmp_error(3, empty, ">="), "ERR")
    CHECK_EQ(fl_expect_cmp_error(3, assoc, "<"), "ERR")
    CHECK_EQ(fl_expect_cmp_error(3, m, "<"), "ERR")
    CHECK_EQ(fl_expect_cmp_error(3, d, "<"), "ERR")
    CHECK_EQ(fl_expect_cmp_error("abc", empty, "<"), "ERR")
    CHECK_EQ(fl_expect_cmp_error("abc", d, ">"), "ERR")
#if DM_BUILD >= 1648
    var/alist/al = alist("foo" = 1)
    CHECK_EQ(fl_expect_cmp_error(al, 3, ">"), "ERR")
    CHECK_EQ(fl_expect_cmp_error(3, al, "<"), "ERR")
    CHECK_EQ(fl_expect_cmp_error(3, empty, "<=>"), "ERR")
    CHECK_EQ(fl_expect_cmp_error("abc", d, "<=>"), "ERR")
#endif
    del d

/datum/flatest_io_reader
    proc/operator>>(x, source)
        return ..(x, source)

/proc/test_flatest_io_error_arg_release()
    var/datum/flatest_io_reader/r = new
    var/datum/a = new
    var/datum/b = new
    var/before_a = refcount(a)
    var/before_b = refcount(b)
    var/caught = 0
    for(var/i = 1 to 3)
        try
            r.operator>>(a, b)
        catch(var/exception/e)
            caught += (trimtext(e.name) == "bad input src")
    CHECK_EQ(caught, 3)
    CHECK_EQ(refcount(a) - before_a, 0)
    CHECK_EQ(refcount(b) - before_b, 0)

#if DM_BUILD >= 1652
/datum/flatest_io_writer
    proc/operator<<(value, target)
        return ..(world, value)

/proc/test_io_infix_error_release()
    var/datum/flatest_io_writer/writer = new
    var/list/sink = list(world.log)
    var/before_sink = refcount(sink)
    var/after_first_writer = 0
    var/caught = 0
    for(var/i = 1 to 3)
        try
            writer << sink
        catch(var/exception/e)
            if(trimtext(e.name) == "bad output value")
                caught++
        if(i == 1)
            after_first_writer = refcount(writer)
    CHECK_EQ(caught, 3)
    CHECK_EQ(refcount(writer) - after_first_writer, 0)
    CHECK_EQ(refcount(sink) - before_sink, 0)
#if DM_BUILD >= 1693
    var/datum/flatest_io_reader/reader = new
    var/datum/held = new
    var/value = held
    var/before_reader = refcount(reader)
    var/before_held = refcount(held)
    var/caught_in = 0
    for(var/i = 1 to 3)
        try
            reader >> value
        catch(var/exception/e2)
            if(trimtext(e2.name) == "bad input src")
                caught_in++
    CHECK_EQ(caught_in, 3)
    CHECK_EQ(value, held)
    CHECK_EQ(refcount(reader) - before_reader, 0)
    CHECK_EQ(refcount(held) - before_held, 0)
#endif
#endif

/proc/test_output_value_error()
    var/list/control_null = list(world.log)
    var/before_null = refcount(control_null)
    var/message_null = null
    try
        control_null << output(null, "window")
    catch(var/exception/e_null)
        message_null = trimtext(e_null.name)
    CHECK_EQ(message_null, null)
    CHECK_EQ(refcount(control_null) - before_null, 0)

    var/datum/control_text = new
    var/before_text = refcount(control_text)
    var/message_text = null
    try
        control_text << output("ok", "window")
    catch(var/exception/e_text)
        message_text = trimtext(e_text.name)
    CHECK_EQ(message_text, null)
    CHECK_EQ(refcount(control_text) - before_text, 0)

    var/list/target = list(world.log)
    var/before = refcount(target)
    var/message = null
    try
        target << output(world, "window")
    catch(var/exception/e)
        message = trimtext(e.name)
    CHECK_EQ(message, "bad output value")
    CHECK_EQ(refcount(target) - before, 0)

/datum/eval_counter_box
    var/val = 0

/proc/eval_count_val(list/log, tag, ret)
    log += tag
    return ret

/proc/eval_count_box(list/log, tag, datum/eval_counter_box/box)
    log += tag
    return box

/proc/eval_count_list(list/log, tag, list/target)
    log += tag
    return target

/proc/test_eval_shortcircuit_counts()
    var/list/log = list()
    var/zero = 0
    var/one = 1

    CHECK_EQ(0 && eval_count_val(log, "and_const_f", 9), 0)
    CHECK_EQ(zero && eval_count_val(log, "and_rt_f", 9), 0)
    CHECK_EQ(1 && eval_count_val(log, "and_const_t", 7), 7)
    CHECK_EQ(one && eval_count_val(log, "and_rt_t", 8), 8)
    CHECK_EQ(log.Join(","), "and_const_t,and_rt_t")

    log.Cut()
    CHECK_EQ(5 || eval_count_val(log, "or_const_t", 9), 5)
    var/five = 5
    CHECK_EQ(five || eval_count_val(log, "or_rt_t", 9), 5)
    CHECK_EQ(0 || eval_count_val(log, "or_const_f", 11), 11)
    CHECK_EQ(zero || eval_count_val(log, "or_rt_f", 12), 12)
    CHECK_EQ(log.Join(","), "or_const_f,or_rt_f")

    log.Cut()
    CHECK_EQ(1 ? eval_count_val(log, "tc_t", "A") : eval_count_val(log, "tc_f", "B"), "A")
    CHECK_EQ(0 ? eval_count_val(log, "fc_t", "A") : eval_count_val(log, "fc_f", "B"), "B")
    CHECK_EQ(one ? eval_count_val(log, "tr_t", "C") : eval_count_val(log, "tr_f", "D"), "C")
    CHECK_EQ(zero ? eval_count_val(log, "fr_t", "C") : eval_count_val(log, "fr_f", "D"), "D")
    CHECK_EQ(log.Join(","), "tc_t,fc_f,tr_t,fr_f")

    var/datum/eval_counter_box/b = new
    b.val = 10
    log.Cut()
    eval_count_box(log, "or_skip_recv", b).val ||= eval_count_val(log, "or_skip_rhs", 20)
    CHECK_EQ(b.val, 10)
    CHECK_EQ(log.Join(","), "or_skip_recv")

    b.val = 0
    log.Cut()
    eval_count_box(log, "or_write_recv", b).val ||= eval_count_val(log, "or_write_rhs", 25)
    CHECK_EQ(b.val, 25)
    CHECK_EQ(log.Join(","), "or_write_recv,or_write_rhs")

    log.Cut()
    eval_count_box(log, "and_write_recv", b).val &&= eval_count_val(log, "and_write_rhs", 30)
    CHECK_EQ(b.val, 30)
    CHECK_EQ(log.Join(","), "and_write_recv,and_write_rhs")

    b.val = 0
    log.Cut()
    eval_count_box(log, "and_skip_recv", b).val &&= eval_count_val(log, "and_skip_rhs", 35)
    CHECK_EQ(b.val, 0)
    CHECK_EQ(log.Join(","), "and_skip_recv")

    var/list/items = list(0, 40)
    log.Cut()
    eval_count_list(log, "l_or_w", items)[eval_count_val(log, "i_or_w", 1)] ||= eval_count_val(log, "r_or_w", 15)
    CHECK_EQ(items[1], 15)
    CHECK_EQ(log.Join(","), "l_or_w,i_or_w,r_or_w")

    log.Cut()
    eval_count_list(log, "l_or_s", items)[eval_count_val(log, "i_or_s", 2)] ||= eval_count_val(log, "r_or_s", 99)
    CHECK_EQ(items[2], 40)
    CHECK_EQ(log.Join(","), "l_or_s,i_or_s")

    var/datum/eval_counter_box/missing = null
    log.Cut()
    CHECK_EQ(eval_count_box(log, "safe_null", missing)?.val, null)
    b.val = 42
    CHECK_EQ(eval_count_box(log, "safe_hit", b)?.val, 42)
    CHECK_EQ(log.Join(","), "safe_null,safe_hit")

    var/list/nolist = null
    log.Cut()
    CHECK_EQ(eval_count_list(log, "si_null", nolist)?[eval_count_val(log, "si_idx_skip", 1)], null)
    CHECK_EQ(eval_count_list(log, "si_hit", items)?[eval_count_val(log, "si_idx_hit", 2)], 40)
    CHECK_EQ(log.Join(","), "si_null,si_hit,si_idx_hit")
    del b

/mob/add_mob
    proc/operator+(mob/add_mob/m)
        return "[name]+[m.name]"

/proc/test_overload_mob_add()
    var/mob/add_mob/a = new
    var/mob/add_mob/b = new
    a.name = "alpha"
    b.name = "beta"
    CHECK_EQ(a + b, "alpha+beta")
    del a
    del b

/datum/op_plain_datum
    var/a = 0
    var/seen = ""

    New(n = 0)
        a = n

    proc/operator+=(v)
        if(isnum(v))
            a += v
        return src

    proc/operator<<(msg)
        seen += "[msg]"
        return src

/mob/op_index_mob
    var/list/bag = list()

    proc/operator[](k)
        return bag[k]

    proc/operator[]=(k, v)
        bag[k] = v

/proc/test_overload_datum_shift_and_add_assign()
    var/datum/op_plain_datum/d = new(5)
    d += 3
    CHECK_EQ(d.a, 8)
    d << "ok"
    CHECK_EQ(d.seen, "ok")
    var/mob/op_index_mob/m = new
    var/datum/k1 = new
    var/datum/k2 = new
    var/datum/k_absent = new
    m[k1] = "first"
    m[k2] = "second"
    CHECK_EQ(m[k1], "first")
    CHECK_EQ(m[k2], "second")
    CHECK_EQ(m[k_absent], null)
    del m

/datum/mod_box
    var/val = 0

    New(n)
        val = n

    proc/operator%(datum/mod_box/other)
        return val % other.val

/proc/test_overload_mod_datum()
    var/datum/mod_box/a = new(17)
    var/datum/mod_box/b = new(5)
    CHECK_EQ(a % b, 2)

/datum/pow_box
    var/val = 0
    var/list/ops = list()

    New(n)
        val = n

    proc/operator**(exp)
        ops += "pow:[exp]"
        return val * 10 + exp

#ifdef HAS_POWER_PRAGMA
#pragma push
#pragma optimize ** off
/proc/pow_box_lit2(datum/pow_box/b)
    return b ** 2
#pragma pop
#endif

/proc/test_overload_pow_datum()
    var/datum/pow_box/b = new(4)
    var/exp = 2
    CHECK_EQ(b ** exp, 42)
    CHECK_EQ(b ** 3, 43)
#ifdef HAS_POWER_PRAGMA
    CHECK_EQ(pow_box_lit2(b), 42)
    CHECK_EQ(b.ops.Join(","), "pow:2,pow:3,pow:2")
#else
    CHECK_EQ(b.ops.Join(","), "pow:2,pow:3")
#endif

/datum/equiv_self_box
    var/val = 1

    proc/operator~=(datum/equiv_self_box/other)
        return src == other

    proc/operator~!(datum/equiv_self_box/other)
        return src != other

/obj/equiv_self_atom
    var/val = 1

    proc/operator~=(obj/equiv_self_atom/other)
        return src == other

    proc/operator~!(obj/equiv_self_atom/other)
        return src != other

/proc/test_overload_equiv_self_identity()
    var/datum/equiv_self_box/t1 = new
    var/datum/equiv_self_box/t2 = new
    CHECK_EQ(t1 ~= t1, 1)
    CHECK_EQ(t1 ~! t1, 0)
    CHECK_EQ(t1 ~= t2, 0)
    CHECK_EQ(t1 ~! t2, 1)
    var/obj/equiv_self_atom/a1 = new
    var/obj/equiv_self_atom/a2 = new
    CHECK_EQ(a1 ~= a1, 1)
    CHECK_EQ(a1 ~! a1, 0)
    CHECK_EQ(a1 ~= a2, 0)
    CHECK_EQ(a1 ~! a2, 1)
    del a1
    del a2
