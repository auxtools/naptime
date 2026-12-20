/proc/register_numbers()
    test("math/range/minmax_null", /proc/test_fl_minmax_null, list(2816779, 2983357))
    test("math/matrix/equality", /proc/test_math_matrix_equality, 2984326)
    test("math/matrix/equality_fields", /proc/test_math_matrix_equality_fields, 2984326)
    test("math/literals/large", /proc/test_math_literals_large)
#if DM_BUILD >= 1648
    test("math/sign", /proc/test_math_sign)
    test("math/lerp/number", /proc/test_math_lerp_number)
    test("math/lerp/matrix", /proc/test_math_lerp_matrix)
    test("math/lerp/vector", /proc/test_math_lerp_vector)
    test("vector/text", /proc/test_vector_text, 2958948)
    test("vector/write", /proc/test_vector_write, 2973464)
    test("vector/write_compound", /proc/test_vector_write_compound, 2973464)
#else
    unsupported("math/sign", "requires 516")
    unsupported("math/lerp/number", "requires 516")
    unsupported("math/lerp/matrix", "requires 516")
    unsupported("math/lerp/vector", "requires 516")
    unsupported("vector/text", "requires 516", 2958948)
    unsupported("vector/write", "requires 516", 2973464)
    unsupported("vector/write_compound", "requires 516", 2973464)
#endif
    test("math/infinity/constant", /proc/test_math_inf_constant, 2983298)
#if DM_VERSION != 516 || DM_BUILD != 1670
    test("math/infinity/variable", /proc/test_math_infinity, 2983377)
#else
    skip("math/infinity/variable", "stack underflow on 516.1670", 2983377)
#endif
#if DM_BUILD >= 1681
    test("vector/copy", /proc/test_vector_copy, 2986367)
#elif DM_BUILD >= 1648
    skip("vector/copy", "unsafe copy before 516.1681", 2986367)
#else
    unsupported("vector/copy", "requires 516", 2986367)
#endif
    test("math/color/clamp", /proc/test_math_color_clamp, 2966117)
    test("math/color/hcy", /proc/test_math_color_hcy, 2966117)
    test("math/color/matrix_compile_alpha", /proc/test_math_color_matrix_compile_alpha, 2025680)
#if DM_VERSION != 516 || DM_BUILD != 1670
    test("math/color/ambiguous_hue", /proc/test_math_color_ambiguous_hue, 2661447)
#else
    skip("math/color/ambiguous_hue", "non-constant isnan() fails or crashes on 516.1670", 2661447)
#endif
    test("math/literals/large_member", /proc/test_math_literals_large_member, 2945052)
    test("math/rounding", /proc/check_math_rounding)
    test("math/range", /proc/check_math_range)
    test("math/powers", /proc/check_math_powers)
    test("math/angles", /proc/check_math_angles)
    test("math/random/limits", /proc/check_math_random_limits)
    test("math/random/seed", /proc/check_math_random_seed)
    test("math/random/hash", /proc/check_math_random_hash)
    test("operators/arithmetic", /proc/check_operators_arithmetic)
    test("operators/arithmetic/divide_null_runtime", /proc/test_operators_divide_null_runtime, 2983436)
    test("operators/bits", /proc/check_operators_bits, 1971358)
    test("operators/truth", /proc/check_operators_truth)
    test("math/color/channels", /proc/check_math_color_channels)
    test("math/color/gradient", /proc/check_math_color_gradient)
    test("math/matrix/arithmetic", /proc/check_math_matrix_arithmetic)
    test("math/matrix/inverse", /proc/check_math_matrix_inverse)
    test("math/matrix/degenerate", /proc/check_math_matrix_degenerate)
    test("math/matrix/turn", /proc/check_math_matrix_turn)
#if DM_VERSION >= 516
    test("vector/products", /proc/check_vector_products)
    test("vector/magnitude", /proc/check_vector_magnitude)
    test("vector/turn", /proc/check_vector_turn)
#else
    unsupported("vector/products", "requires 516.1648")
    unsupported("vector/magnitude", "requires 516.1648")
    unsupported("vector/turn", "requires 516.1648")
#endif
    test("math/random/generator", /proc/check_math_random_generator)
    test("operators/order", /proc/check_operators_order)

/proc/test_math_matrix_equality()
    var/matrix/a = matrix(1, 2, 3, 4, 5, 6)
    var/matrix/b = matrix(1, 2, 3, 4, 5, 6)
    CHECK_EQ(a ~= b, 1)
    CHECK_EQ(a ~! b, 0)
    b.c++
    CHECK_EQ(a ~= b, 0)
    CHECK_EQ(a ~! b, 1)

/proc/test_math_matrix_equality_fields()
    for(var/field in list("a", "b", "c", "d", "e", "f"))
        var/matrix/left = matrix(1, 2, 3, 4, 5, 6)
        var/matrix/right = matrix(1, 2, 3, 4, 5, 6)
        var/saved = right.vars[field]
        right.vars[field] = saved + 1
        CHECK_EQ(left ~= right, 0)
        CHECK_EQ(right ~= left, 0)
        CHECK_EQ(left ~! right, 1)
        CHECK_EQ(right ~! left, 1)
        right.vars[field] = saved
        CHECK_EQ(left ~= right, 1)
        CHECK_EQ(right ~= left, 1)
        CHECK_EQ(left ~! right, 0)
        CHECK_EQ(right ~! left, 0)

/proc/test_math_literals_large()
    CHECK_EQ(4294967296, 2 ** 32)
    CHECK_EQ(-4294967296, -(2 ** 32))

#if DM_BUILD >= 1648
/proc/test_math_sign()
    var/n = -2
    CHECK_EQ(sign(n), -1)
    CHECK_EQ(sign(0), 0)
    CHECK_EQ(sign(0.5), 1)

/proc/test_math_lerp_number()
    CHECK_EQ(lerp(-2, 6, 0), -2)
    CHECK_EQ(lerp(-2, 6, 1), 6)
    CHECK_EQ(lerp(-2, 6, 0.25), 0)
    CHECK_EQ(lerp(-2, 6, 1.5), 10)

/proc/test_math_lerp_matrix()
    var/matrix/start = matrix()
    var/matrix/end = matrix().Translate(6, 8)
    var/matrix/mid = lerp(start, end, 0.5)
    CHECK_EQ(mid.c, 3)
    CHECK_EQ(mid.f, 4)
    CHECK_EQ(start.c, 0)

/proc/test_math_lerp_vector()
    var/vector/mid = lerp(vector(1, 2, 3), vector(3, 6, 9), 0.5)
    CHECK_EQ(mid.x, 2)
    CHECK_EQ(mid.y, 4)
    CHECK_EQ(mid.z, 6)

/proc/test_vector_text()
    var/vector/v
    CHECK_VALUE(!isnull((v = vector("0x4"))), 1)
    if(!isnull(v))
        CHECK_EQ(v.x, 0)
        CHECK_EQ(v.y, 4)
    v = null
    CHECK_VALUE(!isnull((v = vector("2X3"))), 1)
    if(!isnull(v))
        CHECK_EQ(v.x, 2)
        CHECK_EQ(v.y, 3)

/proc/test_vector_write()
    var/vector/v = vector(1, 2, 3)
    CHECK_CALL(v.z = 9)
    CHECK_EQ(v.x, 1)
    CHECK_EQ(v.y, 2)
    CHECK_EQ(v.z, 9)

/datum/nt_vector_holder
    var/vector/velocity

    New()
        velocity = vector(1, 1, 1)

    proc/add_z(vector/other)
        CHECK_CALL(src.velocity.z += other.z)

/proc/test_vector_write_compound()
    var/vector/v = vector(1, 1, 1)
    v.x += 1
    CHECK_EQ(v.x, 2)
    CHECK_EQ(v.y, 1)
    CHECK_EQ(v.z, 1)
    v.y += 2
    CHECK_EQ(v.x, 2)
    CHECK_EQ(v.y, 3)
    CHECK_EQ(v.z, 1)
    CHECK_CALL(v.z += 3)
    CHECK_EQ(v.x, 2)
    CHECK_EQ(v.y, 3)
    CHECK_EQ(v.z, 4)
    var/datum/nt_vector_holder/body = new
    var/vector/other = vector(0, 0, 10)
    body.add_z(other)
    CHECK_EQ(body.velocity.x, 1)
    CHECK_EQ(body.velocity.y, 1)
    CHECK_EQ(body.velocity.z, 11)
    CHECK_EQ(other.x, 0)
    CHECK_EQ(other.y, 0)
    CHECK_EQ(other.z, 10)
    del body
#endif

/proc/test_math_inf_constant()
    CHECK_EQ(isinf(1.#INF), 1)
    CHECK_EQ(isnan(1.#IND), 1)

#if DM_VERSION != 516 || DM_BUILD != 1670
/proc/test_math_infinity()
    var/inf = 1.#INF
    var/nan = 1.#IND
    CHECK_EQ(isinf(inf), 1)
    CHECK_EQ(isnan(nan), 1)
    CHECK_EQ(isnan(inf), 0)
    CHECK_EQ(isinf(5), 0)
    CHECK_EQ(isnan(null), 0)
#endif

#if DM_BUILD >= 1681
/proc/test_vector_copy()
    var/vector/v = vector(3, 4)
    var/vector/copy = v.Copy().Normalize()
    CHECK_EQ(copy.x, 0.6)
    CHECK_EQ(copy.y, 0.8)
    CHECK_EQ(v.x, 3)
#endif

/proc/test_math_color_clamp()
    for(var/space in list(COLORSPACE_HSV, COLORSPACE_HSL))
        CHECK_EQ(rgb(30, 50, 150, space = space), rgb(30, 50, 100, space = space))
        CHECK_EQ(rgb(30, 50, -1, space = space), rgb(30, 50, 0, space = space))
        CHECK_EQ(rgb(30, 150, 50, space = space), rgb(30, 100, 50, space = space))
        CHECK_EQ(rgb(30, -1, 50, space = space), rgb(30, 0, 50, space = space))

/proc/test_math_color_hcy()
    var/space = COLORSPACE_HCY
    CHECK_EQ(rgb(30, 50, 150, space = space), rgb(30, 50, 100, space = space))
    CHECK_EQ(rgb(30, 50, -1, space = space), rgb(30, 50, 0, space = space))
    CHECK_EQ(rgb(30, 150, 50, space = space), rgb(30, 100, 50, space = space))
    CHECK_EQ(rgb(30, -1, 50, space = space), rgb(30, 0, 50, space = space))

/obj/nt_color_matrix_compile
    color = list(null, null, null, null, "#333")

/proc/test_math_color_matrix_compile_alpha()
    var/obj/nt_color_matrix_compile/compiled = new
    var/obj/runtime = new
    runtime.color = list(null, null, null, null, "#333")
    var/list/ct = compiled.color
    var/list/rt = runtime.color
    CHECK_EQ(islist(ct), 1)
    CHECK_EQ(ct.len, 20)
    CHECK_EQ(rt.len, 20)
    CHECK_EQ(ct[20], 0)
    CHECK_EQ(ct ~= rt, 1)
    del compiled
    del runtime

#if DM_VERSION != 516 || DM_BUILD != 1670
/proc/test_math_color_ambiguous_hue()
    for(var/space in list(COLORSPACE_HSV, COLORSPACE_HSL, COLORSPACE_HCY))
        var/list/white = rgb2num("#ffffff", space)
        CHECK_EQ(isnan(white[1]), 0)
        CHECK_EQ(white[1], 0)
        CHECK_EQ(white[2], 0)
        CHECK_EQ(white[3], 100)
        var/list/black = rgb2num("#000000", space)
        CHECK_EQ(isnan(black[1]), 0)
        CHECK_EQ(black[1], 0)
        CHECK_EQ(black[2], 0)
        CHECK_EQ(black[3], 0)
        var/list/gray = rgb2num("#808080", space)
        CHECK_EQ(isnan(gray[1]), 0)
        CHECK_EQ(gray[1], 0)
        CHECK_EQ(gray[2], 0)
#endif

/obj/nt_large_literal_member
    var/as_float = 6000000000000.0
    var/as_int = 6000000000000

/proc/test_math_literals_large_member()
    var/obj/nt_large_literal_member/holder = new
    CHECK_EQ(holder.as_int, holder.as_float)
    CHECK_EQ(holder.as_int > 2 ** 31, 1)
    CHECK_EQ(holder.as_float > 2 ** 31, 1)
    del holder

/proc/test_fl_minmax_null()
    CHECK_EQ(min(0, null), DM_VERSION == 515 ? null : 0)
    CHECK_EQ(min(null, 0), 0)
    CHECK_EQ(max(0, null), DM_VERSION == 515 ? null : 0)
    CHECK_EQ(max(null, 0), 0)
    CHECK_EQ(min(1, null), null)
    CHECK_EQ(min(null, 1), null)
    CHECK_EQ(max(-1, null), null)
    CHECK_EQ(max(null, -1), null)

/proc/check_math_rounding()
    for(var/n in list(-2.75, 0.25, 2.75, -1, 0, 5))
        CHECK_EQ(trunc(n) + fract(n), n)
        CHECK_EQ(floor(n), round(n))
        CHECK_EQ(ceil(n), -floor(-n))
    CHECK_EQ(fract(-1.75), -0.75)
    CHECK_EQ(trunc(-1.75), -1)
    CHECK_EQ(round(-1.75, 0.5), -1.5)
    CHECK_EQ(round(1.24, 0.5), 1)

/proc/check_math_range()
    var/list/values = list(5, -3, 5, 0, 2)
    CHECK_EQ(min(values), -3)
    CHECK_EQ(max(values), 5)
    CHECK_EQ(max(-5, -7, -1), -1)
    for(var/n in values)
        CHECK_EQ(clamp(n, -1, 2), min(max(n, -1), 2))
    CHECK_EQ(abs(-3.25), 3.25)
    CHECK_EQ(abs(0), 0)

/proc/check_math_powers()
    var/n = 3
    CHECK_EQ(n ** 0, 1)
    CHECK_EQ(n ** 3, 27)
    CHECK_EQ(sqrt(n ** 2), n)
    CHECK_EQ(log(2, 8), 3)
    CHECK_EQ(log(1), 0)
    CHECK_EQ(2 ** -2, 0.25)

/proc/check_math_angles()
    CHECK_EQ(round(sin(30), 0.001), 0.5)
    CHECK_EQ(round(cos(60), 0.001), 0.5)
    CHECK_EQ(round(tan(45), 0.001), 1)
    CHECK_EQ(arcsin(-1), -90)
    CHECK_EQ(arccos(0), 90)
    CHECK_EQ(arctan(1), 45)
    CHECK_EQ(arctan(-1, 1), 135)

/proc/check_math_random_limits()
    CHECK_EQ(rand(7, 7), 7)
    CHECK_EQ(prob(0), 0)
    CHECK_EQ(prob(100), 1)
    CHECK_EQ(roll(4, 1), 4)
    CHECK_EQ(roll("3d1+2"), 5)
    var/n = rand(-2, 2)
    CHECK_EQ(n >= -2 && n <= 2, 1)
    CHECK_EQ(round(n), n)

/proc/check_math_random_seed()
    rand_seed(423)
    var/list/first = list(rand(1, 1000), pick("a", "b"), roll(2, 6))
    rand_seed(423)
    CHECK_EQ(rand(1, 1000), first[1])
    CHECK_EQ(pick("a", "b"), first[2])
    CHECK_EQ(roll(2, 6), first[3])

/proc/check_math_random_hash()
    var/value = noise_hash(1, 5, -2)
    CHECK_EQ(noise_hash(list(1, 5, -2)), value)
    CHECK_EQ(value >= 0 && value < 1, 1)
    CHECK_EQ(noise_hash(1, 5, -2), value)

/proc/nt_divide_runtime(dividend, divisor)
    return dividend / divisor

/proc/test_operators_divide_null_runtime()
    CHECK_EQ(nt_divide_runtime(10, 2), 5)
    var/result
    var/error_name
    try
        result = nt_divide_runtime(10, null)
    catch(var/exception/e)
        error_name = trimtext(e.name)
    CHECK_EQ(error_name, "Undefined operation: 10 / null")
    CHECK_EQ(isnull(result), 1)

/proc/check_operators_arithmetic()
    var/n = 7
    CHECK_EQ(n % 4, 3)
    CHECK_EQ(-n % 4, -3)
    CHECK_EQ((n + 0.5) %% 2, 1.5)
    n %%= 2.5
    CHECK_EQ(n, 2)
    CHECK_EQ(2 + 3 * 4 ** 2, 50)
    CHECK_EQ((2 + 3) * 4, 20)

/proc/check_operators_bits()
    var/n = 10
    CHECK_EQ(n & 3, 2)
    CHECK_EQ(n | 3, 11)
    CHECK_EQ(n ^ 3, 9)
    CHECK_EQ(~n & 15, 5)
    CHECK_EQ((n << 3) >> 2, 20)
    CHECK_EQ((1 << 23) >> 23, 1)

/proc/check_operators_truth()
    for(var/zero in list(0, "", null))
        CHECK_EQ(!zero, 1)
        CHECK_EQ(zero || "next", "next")
        CHECK_EQ(zero && "next", zero)
    CHECK_EQ("first" || "second", "first")
    CHECK_EQ(7 && 9, 9)
    CHECK_EQ(null == 0, 0)
    CHECK_EQ(0 == "", 0)

/proc/check_math_color_channels()
    var/color = rgb(15, 32, 255, 64)
    var/list/channels = rgb2num(color)
    CHECK_EQ(channels.len, 4)
    CHECK_EQ(channels[1], 15)
    CHECK_EQ(channels[2], 32)
    CHECK_EQ(channels[3], 255)
    CHECK_EQ(channels[4], 64)
    CHECK_EQ(rgb2num("#abc")[2], 187)

/proc/check_math_color_gradient()
    var/list/stops = list(0, "#000000", 1, "#ffffff")
    CHECK_EQ(gradient(stops, 0), "#000000")
    CHECK_EQ(gradient(stops, 1), "#ffffff")
    CHECK_EQ(gradient(stops, 0.5), "#7f7f7f")
    CHECK_EQ(stops.len, 4)

/proc/check_math_matrix_arithmetic()
    var/matrix/a = matrix(1, 2, 3, 4, 5, 6)
    var/matrix/b = matrix()
    CHECK_EQ(a.Add(b), a)
    CHECK_EQ(a.a, 2)
    CHECK_EQ(a.e, 6)
    CHECK_EQ(a.Subtract(b), a)
    CHECK_EQ(a.a, 1)
    CHECK_EQ(a.Multiply(2), a)
    CHECK_EQ(a.f, 12)
    CHECK_EQ(b.a, 1)

/proc/check_math_matrix_inverse()
    var/matrix/a = matrix().Scale(2, 4).Translate(8, 16)
    var/matrix/b = matrix(a)
    CHECK_EQ(b.Invert(), b)
    CHECK_EQ(b.a, 0.5)
    CHECK_EQ(b.e, 0.25)
    a.Multiply(b)
    CHECK_EQ(a.a, 1)
    CHECK_EQ(a.c, 0)
    CHECK_EQ(a.e, 1)
    CHECK_EQ(a.f, 0)

/proc/check_math_matrix_degenerate()
    var/matrix/singular = matrix(0, 0, 0, 0, 0, 0)
    var/error
    try
        singular.Invert()
    catch(var/exception/e)
        error = trimtext(e.name)
    CHECK_EQ(error, "Invalid matrix")
    CHECK_EQ(singular.a, 0)
    CHECK_EQ(singular.e, 0)

/proc/check_math_matrix_turn()
    var/matrix/a = matrix()
    var/matrix/b = turn(a, 90)
    CHECK_EQ(a.a, 1)
    CHECK_EQ(round(b.a, 0.001), 0)
    CHECK_EQ(b.b, 1)
    CHECK_EQ(b.d, -1)
    a.Turn(90)
    CHECK_EQ(a.b, b.b)
    CHECK_EQ(a.d, b.d)
    var/matrix/mid = a.Interpolate(matrix(), 0.5)
    CHECK_EQ(round(mid.a, 0.001), 0.707)
    CHECK_EQ(round(a.a, 0.001), 0)

#if DM_BUILD >= 1648
/proc/check_vector_products()
    var/vector/x = vector(1, 0, 0)
    var/vector/y = vector(0, 1, 0)
    CHECK_EQ(x.Dot(y), 0)
    CHECK_EQ(x.Dot(x), 1)
    var/vector/z = x.Cross(y)
    CHECK_EQ(z.z, 1)
    CHECK_EQ(y.Cross(x).z, -1)
    CHECK_EQ(x.x, 1)

/proc/check_vector_magnitude()
    var/vector/v = vector(3, 4)
    CHECK_EQ(v.len, 2)
    CHECK_EQ(v.size, 5)
    CHECK_EQ(length(v), 2)
    v.size = 10
    CHECK_EQ(v.x, 6)
    CHECK_EQ(v.y, 8)
    CHECK_EQ(v.Normalize(), v)
    CHECK_EQ(v.size, 1)

/proc/check_vector_turn()
    var/vector/v = vector(2, 0)
    var/vector/copy = turn(v, 90)
    CHECK_EQ(v.x, 2)
    CHECK_EQ(round(copy.x, 0.001), 0)
    CHECK_EQ(copy.y, 2)
    v.Turn(90)
    CHECK_EQ(v.y, -copy.y)
    var/vector/mid = v.Interpolate(vector(0, 4), 0.5)
    CHECK_EQ(mid.y, (v.y + 4) / 2)
    CHECK_EQ(v.y, -2)
#endif

/proc/check_math_random_generator()
    var/generator/g = generator("num", 5, 5)
    CHECK_EQ(g.Rand(), 5)
    g = generator("num", -3, 3)
    var/n = g.Rand()
    CHECK_EQ(n >= -3 && n <= 3, 1)

/proc/check_operators_order()
    var/low = -1
    var/high = 1
    CHECK_EQ(low < high, 1)
    CHECK_EQ(high <= low, 0)
    CHECK_EQ(low <= low, 1)
    CHECK_EQ(high > high, 0)
    CHECK_EQ(high >= high, 1)
    CHECK_EQ(low >= high, 0)
    CHECK_EQ(low != high, 1)
    CHECK_EQ(low <> low, 0)
