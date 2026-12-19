/proc/register_operators()
    test("operators/io/error_arg_release", /proc/test_flatest_io_error_arg_release, 2993734)
    test("operators/compare/instance_rhs", /proc/test_fl_compare_instance, list(2983414, 2989336))
    test("operators/assign/shift", /proc/test_shift_assign, 2992876)
    test("operators/compare/equivalence", /proc/test_equivalence, 2992793)
    test("operators/turn", /proc/test_turn, 2992545)
    test("operators/throw", /proc/test_operator_throw, 2992875)
    test("operators/step/statement", /proc/test_step_statement, 2993671)
#ifdef SAFE_PREFIX_REFERENCE
    test("operators/step/reference", /proc/test_step_reference, 2993672)
#else
    skip("operators/step/reference", "bad prefix references on 516.1690", 2993672)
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

/proc/test_equivalence()
    var/datum/operand/a = new(3)
    CHECK_EQ(a ~= 3, 1)
    CHECK_EQ(a ~= 5, 0)
    CHECK_EQ(a ~! 3, 0)
    CHECK_EQ(a ~! 5, 1)

/proc/test_turn()
    var/datum/operand/a = new(3)
    CHECK_VALUE(turn(a, 90), 93)
    CHECK_VALUE(turn(a, -45), -42)
    CHECK_EQ(a.value, 3)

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
    CHECK_EQ(fl_expect_cmp_error(d, 3, "<"), "ERR")
    CHECK_EQ(fl_expect_cmp_error(3, empty, "<"), "ERR")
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
