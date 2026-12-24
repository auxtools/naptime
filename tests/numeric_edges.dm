/proc/register_numeric_edges()
    test("math/range/clamp_bounds", /proc/ne_clamp_bounds, 2518448)
    test("math/range/clamp_list", /proc/ne_clamp_list)
    test("math/range/minmax_types", /proc/ne_minmax_types)
    test("math/range/minmax_single_scalar", /proc/ne_minmax_single_scalar, 2177902)
#if DM_BUILD >= 1648
    test("math/range/vector_pixloc", /proc/ne_range_vector_pixloc)
#else
    unsupported("math/range/vector_pixloc", "requires 516")
#endif
    test("math/rounding/edges", /proc/ne_rounding_edges)
    test("math/ieee/negative_zero", /proc/ne_ieee_negative_zero, 116326)
    test("math/ieee/decimal_accumulation", /proc/ne_ieee_decimal_accumulation, 1244330)
    test("math/matrix/interpolate_scale_flip", /proc/ne_matrix_interpolate_scale_flip, 1389933)
    test("math/matrix/inline_arithmetic", /proc/ne_matrix_inline_arithmetic, 1604941)
    test("operators/assign/null_lhs", /proc/ne_assign_null_lhs, 1760184)
    test("operators/bits/mask_constant_fold", /proc/ne_bits_mask_constant_fold, 1959790)
#if DM_VERSION != 516 || DM_BUILD != 1670
    test("math/infinity/nan_literals", /proc/ne_infinity_nan_literals, 2010793)
#else
    skip("math/infinity/nan_literals", "stack underflow on 516.1670", 2010793)
#endif
    test("operators/bits/assign_null_rhs", /proc/ne_bits_assign_null_rhs, 2327546)
    test("math/color/gradient_hue_interior", /proc/ne_color_gradient_hue_interior, 2830649)
    test("math/turn/generator_angle", /proc/ne_turn_generator_angle, 2880913)
    test("math/color/rgb2num_typepath_null", /proc/ne_color_rgb2num_typepath_null, 2661833)
    test("math/color/rgb_null_alpha_runtime", /proc/ne_color_rgb_null_alpha_runtime, 2993823)
    test("operators/arithmetic/null_div_zero_runtime", /proc/ne_null_div_zero_runtime, 2947411)
#if DM_BUILD >= 1648
    test("math/rounding/vector", /proc/ne_rounding_vector)
    test("math/rounding/pixloc", /proc/ne_rounding_pixloc)
#else
    unsupported("math/rounding/vector", "requires 516")
    unsupported("math/rounding/pixloc", "requires 516")
#endif
#if DM_BUILD >= 1668
    test("math/sign/vector", /proc/ne_sign_vector)
#else
    unsupported("math/sign/vector", "requires 516.1668")
#endif
    test("math/angles/arctan_polar", /proc/ne_arctan_polar, 2918604)
#if DM_BUILD >= 1648
    test("math/angles/arctan_vector", /proc/ne_arctan_vector)
#else
    unsupported("math/angles/arctan_vector", "requires 516")
#endif
    test("math/powers/edges", /proc/ne_powers_edges)
    test("operators/arithmetic/variable_binary", /proc/ne_variable_binary, 2304548)
    test("operators/arithmetic/zero_div_null", /proc/ne_zero_div_null, 2415946)
#if DM_BUILD == 1670
    skip("operators/arithmetic/grouping_order", "unsafe on 516.1670", 2382013)
#else
    test("operators/arithmetic/grouping_order", /proc/ne_grouping_order, 2382013)
#endif
    test("operators/bits/width_24bit", /proc/ne_bits_width_24bit, 2378903)
    test("operators/bits/non_numeric_lhs", /proc/ne_bits_non_numeric_lhs, 2135540)
#if DM_VERSION != 516 || DM_BUILD != 1670
    test("math/infinity/edges", /proc/ne_infinity_edges)
#else
    skip("math/infinity/edges", "stack underflow on 516.1670")
#endif
    test("math/turn/dir_edges", /proc/ne_turn_dir_edges)
#if DM_BUILD >= 1648
    test("math/turn/vector_3d", /proc/ne_turn_vector_3d)
#else
    unsupported("math/turn/vector_3d", "requires 516")
#endif
    test("math/turn/generator", /proc/ne_turn_generator)
    test("math/turn/generator_proc", /proc/ne_turn_generator_proc)
    test("math/matrix/constructors", /proc/ne_matrix_constructors)
    test("math/matrix/operators", /proc/ne_matrix_operators)
    test("math/matrix/interpolate", /proc/ne_matrix_interpolate)
    test("math/matrix/divide_constant", /proc/ne_matrix_divide_constant, 2818385)
#if DM_BUILD >= 1648
    test("vector/constructors", /proc/ne_vector_constructors)
    test("vector/arithmetic", /proc/ne_vector_arithmetic)
    test("vector/sequence", /proc/ne_vector_sequence)
    test("vector/iterate", /proc/ne_vector_iterate)
    test("vector/index_write", /proc/ne_vector_index_write)
    test("vector/degenerate", /proc/ne_vector_degenerate)
    test("math/pixloc/arithmetic", /proc/ne_pixloc_arithmetic)
    test("math/lerp/edges", /proc/ne_lerp_edges)
#else
    unsupported("vector/constructors", "requires 516")
    unsupported("vector/arithmetic", "requires 516")
    unsupported("vector/sequence", "requires 516")
    unsupported("vector/iterate", "requires 516")
    unsupported("vector/index_write", "requires 516")
    unsupported("vector/degenerate", "requires 516")
    unsupported("math/pixloc/arithmetic", "requires 516")
    unsupported("math/lerp/edges", "requires 516")
#endif
    test("math/color/spaces", /proc/ne_color_spaces, 2840215)
    test("math/color/gradient_modes", /proc/ne_color_gradient_modes)
    test("math/color/gradient_var_list", /proc/ne_color_gradient_var_list, 2830747)
    test("math/color/rgb2num_nonstring", /proc/ne_color_rgb2num_nonstring, 2661833)
    test("math/color/matrix_excess_elements", /proc/ne_color_matrix_excess_elements, 1998801)
    test("math/random/overloads", /proc/ne_random_overloads)
    test("math/random/generator_ops", /proc/ne_generator_ops, 2652386)
    test("math/random/generator_color_text", /proc/ne_generator_color_text, 2750928)
    test("math/random/generator_color_rand", /proc/ne_generator_color_rand, 2749548)
    test("math/random/generator_circle_text", /proc/ne_generator_circle_text, 2748779)
    test("math/random/generator_box_vector", /proc/ne_generator_box_vector, 2716407)
#if DM_BUILD >= 1648
    test("math/random/generator_shapes", /proc/ne_generator_shapes)
#else
    unsupported("math/random/generator_shapes", "requires 516")
#endif
    test("math/format/numbers_edges", /proc/ne_format_numbers_edges)
    test("math/format/num2text_high_precision", /proc/ne_num2text_high_precision, 2331913)
    test("math/color/rgb2num_runtime_list", /proc/ne_color_rgb2num_runtime_list, 2660264)
    test("math/matrix/inverse_zero_pivot", /proc/ne_matrix_inverse_zero_pivot, 2154983)
    test("math/matrix/interpolate_linear", /proc/ne_matrix_interpolate_linear, 1892738)
#if DM_BUILD == 1670
    skip("math/random/roll_large_count", "unsafe on 516.1670", 97975)
#else
    test("math/random/roll_large_count", /proc/ne_roll_large_count, 97975)
#endif
    test("math/literals/large_hex", /proc/ne_literals_large_hex, 1959798)
#if DM_BUILD >= 1648
    test("lists/values/edges", /proc/ne_values_edges)
#else
    unsupported("lists/values/edges", "requires 516")
#endif

/proc/ne_clamp_bounds()
    CHECK_EQ(clamp(5, 2, -1), 2)
    CHECK_EQ(clamp(-5, 2, -1), -1)
    CHECK_EQ(clamp(0, 2, -1), 0)
    CHECK_EQ(clamp(5, 3, 3), 3)
    CHECK_EQ(clamp(-2, 3, 3), 3)
    var/none = null
    CHECK_EQ(clamp(none, 1, 5), 1)
    CHECK_EQ(clamp(none, -5, -1), -1)
    CHECK_EQ(clamp(none, -2, 2) + 0, 0)
#if DM_BUILD >= 1648
    CHECK_EQ(clamp("m", "b", "d"), "d")
    CHECK_EQ(clamp("a", "d", "b"), "b")
    CHECK_EQ(clamp("c", "d", "b"), "c")
#endif

/proc/ne_clamp_list()
    var/list/vals = list(-4, 0, null, 3, 9)
    var/list/res = clamp(vals, 1, 5)
    CHECK_EQ(res == vals, 1)
    CHECK_EQ(vals.len, 5)
    CHECK_EQ(vals[1], 1)
    CHECK_EQ(vals[2], 1)
    CHECK_EQ(vals[3], 1)
    CHECK_EQ(vals[4], 3)
    CHECK_EQ(vals[5], 5)
    var/list/rev = list(-3, 2, 10)
    CHECK_EQ(clamp(rev, 4, 0) == rev, 1)
    CHECK_EQ(rev[1], 0)
    CHECK_EQ(rev[2], 2)
    CHECK_EQ(rev[3], 4)
    var/list/orig = list(-5, 5)
    var/list/copied = clamp(orig.Copy(), 0, 2)
    CHECK_EQ(orig[1], -5)
    CHECK_EQ(orig[2], 5)
    CHECK_EQ(copied[1], 0)
    CHECK_EQ(copied[2], 2)
#if DM_BUILD >= 1648
    var/list/words = list("a", "z", "c")
    CHECK_EQ(clamp(words, "d", "b") == words, 1)
    CHECK_EQ(words[1], "b")
    CHECK_EQ(words[2], "d")
    CHECK_EQ(words[3], "c")
    var/vector/v1 = vector(-2, 5)
    var/list/vecs = list(v1, vector(4, -1))
    CHECK_EQ(clamp(vecs, vector(0, 0), vector(3, 3)) == vecs, 1)
    var/vector/cv1 = vecs[1]
    var/vector/cv2 = vecs[2]
    CHECK_EQ(cv1.x, 0)
    CHECK_EQ(cv1.y, 3)
    CHECK_EQ(cv2.x, 3)
    CHECK_EQ(cv2.y, 0)
    CHECK_EQ(v1.x, -2)
#endif

/proc/ne_minmax_types()
    CHECK_EQ(min("beta", "alpha", "gamma"), "alpha")
    CHECK_EQ(max("beta", "alpha", "gamma"), "gamma")
    CHECK_EQ(min(list("b", "a", "c")), "a")
    CHECK_EQ(max(list("b", "a", "c")), "c")
    CHECK_EQ(min(5, null, 2), null)
    CHECK_EQ(max(-5, null, -2), null)
    CHECK_EQ(min(-5, null, -2), -5)
    CHECK_EQ(max(5, null, 2), 5)
    CHECK_EQ(min("b", null, "a"), null)
    CHECK_EQ(max("b", null, "a"), "b")
    CHECK_EQ(min(list(7)), 7)
    CHECK_EQ(max(list(7)), 7)
    var/err_min = 0
    var/sink
    try
        sink = min(1, "a")
    catch(var/exception/e1)
        err_min = !!length(e1.name)
    CHECK_EQ(err_min, 1)
    var/err_max = 0
    try
        sink = max(1, "a")
    catch(var/exception/e2)
        err_max = !!length(e2.name)
    CHECK_EQ(err_max, 1)
    CHECK_EQ(isnull(sink), 1)

#if DM_BUILD >= 1648
/proc/ne_range_vector_pixloc()
    var/vector/a = vector(1, 5, -2)
    var/vector/b = vector(4, 2, 3)
    var/vector/lo = min(a, b)
    var/vector/hi = max(a, b)
    CHECK_EQ(lo.x, 1)
    CHECK_EQ(lo.y, 2)
    CHECK_EQ(lo.z, -2)
    CHECK_EQ(hi.x, 4)
    CHECK_EQ(hi.y, 5)
    CHECK_EQ(hi.z, 3)
    lo.x = 99
    hi.y = -99
    CHECK_EQ(a.x, 1)
    CHECK_EQ(a.y, 5)
    CHECK_EQ(b.x, 4)
    CHECK_EQ(b.y, 2)
    var/vector/src_v = vector(-3, 4, 10)
    var/vector/c1 = clamp(src_v, vector(0, 6, 5), vector(2, 1, -1))
    CHECK_EQ(c1.x, 0)
    CHECK_EQ(c1.y, 4)
    CHECK_EQ(c1.z, 5)
    c1.x = 77
    CHECK_EQ(src_v.x, -3)
    var/list/vlist = list(vector(-2, 8), vector(5, -1))
    var/vector/vlist_min = min(vlist)
    var/vector/vlist_max = max(vlist)
    CHECK_EQ(vlist_min.x, -2)
    CHECK_EQ(vlist_min.y, -1)
    CHECK_EQ(vlist_max.x, 5)
    CHECK_EQ(vlist_max.y, 8)
    var/turf/t1 = locate(2, 6, 1)
    var/turf/t2 = locate(5, 2, 1)
    var/pixloc/p1 = t1.pixloc
    var/pixloc/p2 = t2.pixloc
    var/pixloc/pmin = min(p1, p2)
    var/pixloc/pmax = max(p1, p2)
    CHECK_EQ(pmin.x, p1.x)
    CHECK_EQ(pmin.y, p2.y)
    CHECK_EQ(pmax.x, p2.x)
    CHECK_EQ(pmax.y, p1.y)
    pmin.x += 10
    pmax.y -= 10
    CHECK_EQ(p1.x, t1.pixloc.x)
    CHECK_EQ(p1.y, t1.pixloc.y)
    CHECK_EQ(p2.x, t2.pixloc.x)
    CHECK_EQ(p2.y, t2.pixloc.y)
    var/pixloc/pcur = locate(1, 7, 1).pixloc
    var/pixloc/pc = clamp(pcur, p2, p1)
    CHECK_EQ(pc.x, p1.x)
    CHECK_EQ(pc.y, p1.y)
    pc.x += 5
    CHECK_EQ(pcur.x, locate(1, 7, 1).pixloc.x)
#endif

/proc/ne_rounding_edges()
    CHECK_EQ(ceil(-1.25), -1)
    CHECK_EQ(floor(-1.25), -2)
    CHECK_EQ(trunc(-1.25), -1)
    CHECK_EQ(fract(-1.25), -0.25)
    CHECK_EQ(fract(2.75), 0.75)
    CHECK_EQ(ceil(3), 3)
    CHECK_EQ(floor(3), 3)
    CHECK_EQ(trunc(3), 3)
    CHECK_EQ(fract(3), 0)
    CHECK_EQ(round(2.5, 1), 3)
    CHECK_EQ(round(1.5, 1), 2)
    CHECK_EQ(round(-1.5, 1), -1)
    CHECK_EQ(round(7, 4), 8)
    CHECK_EQ(round(5, 4), 4)
    var/zero = 0
    var/err_zero = 0
    var/rz
    try
        rz = round(7, zero)
    catch(var/exception/ez)
        err_zero = !!length(ez.name)
    CHECK_EQ(err_zero, 1)
    CHECK_EQ(isnull(rz), 1)
    CHECK_EQ(round(7, -4), 8)

#if DM_BUILD >= 1648
/proc/ne_rounding_vector()
    var/vector/v = vector(-2.75, 1.25, 3.5)
    var/vector/vf = floor(v)
    var/vector/vc = ceil(v)
    var/vector/vt = trunc(v)
    var/vector/vfr = fract(v)
    var/vector/vr = round(v)
    var/vector/vrs = round(v, 0.5)
    var/vector/vrv = round(v, vector(1, 0.5, 2))
    CHECK_EQ(vf.x, -3)
    CHECK_EQ(vf.y, 1)
    CHECK_EQ(vf.z, 3)
    CHECK_EQ(vc.x, -2)
    CHECK_EQ(vc.y, 2)
    CHECK_EQ(vc.z, 4)
    CHECK_EQ(vt.x, -2)
    CHECK_EQ(vt.y, 1)
    CHECK_EQ(vt.z, 3)
    CHECK_EQ(vfr.x, -0.75)
    CHECK_EQ(vfr.y, 0.25)
    CHECK_EQ(vfr.z, 0.5)
    CHECK_EQ(vr.x, -3)
    CHECK_EQ(vr.y, 1)
    CHECK_EQ(vr.z, 3)
    CHECK_EQ(vrs.x, -2.5)
    CHECK_EQ(vrs.y, 1.5)
    CHECK_EQ(vrs.z, 3.5)
    CHECK_EQ(vrv.x, -3)
    CHECK_EQ(vrv.y, 1.5)
    CHECK_EQ(vrv.z, 4)
    vf.x = 50
    CHECK_EQ(v.x, -2.75)

/proc/ne_rounding_pixloc()
    var/pixloc/base = locate(2, 2, 1).pixloc
    var/pixloc/p = base + vector(1.75, 2.25)
    var/bx = base.x
    var/by = base.y
    var/pixloc/pf = floor(p)
    var/pixloc/pc = ceil(p)
    var/pixloc/pt = trunc(p)
    var/pixloc/pr = round(p)
    var/pixloc/prs = round(p, 0.5)
    var/pixloc/prv = round(p, vector(2, 0.5))
    CHECK_EQ(pf.x, bx + 1)
    CHECK_EQ(pf.y, by + 2)
    CHECK_EQ(pf.z, 1)
    CHECK_EQ(pc.x, bx + 2)
    CHECK_EQ(pc.y, by + 3)
    CHECK_EQ(pt.x, bx + 1)
    CHECK_EQ(pt.y, by + 2)
    CHECK_EQ(pr.x, bx + 1)
    CHECK_EQ(pr.y, by + 2)
    CHECK_EQ(prs.x, bx + 2)
    CHECK_EQ(prs.y, by + 2.5)
    CHECK_EQ(prv.x, round(bx + 1.75, 2))
    CHECK_EQ(prv.y, by + 2.5)
    pf.x = 1
    CHECK_EQ(p.x, bx + 1.75)

/proc/ne_sign_vector()
    var/vector/v = vector(-3.5, 0, 2.25)
    var/vector/s = sign(v)
    CHECK_EQ(s.len, 3)
    CHECK_EQ(s.x, -1)
    CHECK_EQ(s.y, 0)
    CHECK_EQ(s.z, 1)
    s.x = 9
    CHECK_EQ(v.x, -3.5)
    var/vector/v2 = vector(0, -0.25)
    var/vector/s2 = sign(v2)
    CHECK_EQ(s2.len, 2)
    CHECK_EQ(s2.x, 0)
    CHECK_EQ(s2.y, -1)
#endif

/proc/ne_arctan_polar()
    CHECK_EQ(arctan(0), 0)
    CHECK_EQ(arctan(-1), -45)
    CHECK_EQ(arctan(1, 0), 0)
    CHECK_EQ(arctan(0, 1), 90)
    CHECK_EQ(arctan(-1, 0), 180)
    CHECK_EQ(arctan(0, -1), -90)
    CHECK_EQ(arctan(-1, -1), -135)
    CHECK_EQ(arctan(1, -1), -45)
    CHECK_EQ(arctan(0, 0), 0)
    CHECK_EQ(arcsin(0), 0)
    CHECK_EQ(arcsin(1), 90)
    CHECK_EQ(arccos(1), 0)
    CHECK_EQ(arccos(-1), 180)
    CHECK_EQ(round(sin(-30), 0.0625), -0.5)
    CHECK_EQ(round(cos(180), 0.0625), -1)
    CHECK_EQ(round(tan(-45), 0.0625), -1)

#if DM_BUILD >= 1648
/proc/ne_arctan_vector()
    CHECK_EQ(arctan(vector(1, 0)), 0)
    CHECK_EQ(arctan(vector(0, 1)), 90)
    CHECK_EQ(arctan(vector(-1, 0)), 180)
    CHECK_EQ(arctan(vector(0, -1)), -90)
    CHECK_EQ(arctan(vector(0, 0)), 0)
    CHECK_EQ(arctan(vector(-1, 1)), 135)
    CHECK_EQ(arctan(vector(1, 1, 999)), 45)
    CHECK_EQ(arctan(vector(0, 0, 5)), 0)
#endif

/proc/ne_powers_edges()
    CHECK_EQ(round(log(2.7182818), 0.0625), 1)
    CHECK_EQ(round(log(10, 1000), 0.0625), 3)
    CHECK_EQ(log(2, 0.25), -2)
    CHECK_EQ(round(3 ** log(3, 5), 0.0625), 5)
    CHECK_EQ(sqrt(0), 0)
    CHECK_EQ(sqrt(0.25), 0.5)
    CHECK_EQ(abs(-0), 0)
    CHECK_EQ(abs(4.5), 4.5)

#if DM_VERSION != 516 || DM_BUILD != 1670
/proc/ne_infinity_edges()
    var/ninf = -1.#INF
    var/nan = 1.#IND
    CHECK_EQ(isinf(ninf), 1)
    CHECK_EQ(isnan(ninf), 0)
    CHECK_EQ(isinf(nan), 0)
    CHECK_EQ(isinf(null), 0)
    CHECK_EQ(isinf("1.#INF"), 0)
    CHECK_EQ(isnan("1.#IND"), 0)
#endif

/proc/ne_turn_dir_edges()
    CHECK_EQ(turn(NORTH, 45), NORTHWEST)
    CHECK_EQ(turn(NORTH, -45), NORTHEAST)
    CHECK_EQ(turn(NORTH, -90), EAST)
    CHECK_EQ(turn(EAST, 360), EAST)
    CHECK_EQ(turn(EAST, 405), NORTHEAST)
    CHECK_EQ(turn(NORTH, 44), NORTH)
    CHECK_EQ(turn(NORTH, 89), NORTHWEST)
    CHECK_EQ(turn(NORTH, -44), NORTH)
    CHECK_EQ(turn(NORTH, -89), NORTHEAST)
    CHECK_EQ(turn(0, 0), 0)
    CHECK_EQ(turn(UP, 0), UP)
    CHECK_EQ(turn(DOWN, 0), DOWN)
    var/list/cardinals = list(NORTH, SOUTH, EAST, WEST, NORTHEAST, NORTHWEST, SOUTHEAST, SOUTHWEST)
    CHECK_EQ(turn(0, 90) in cardinals, 1)
    CHECK_EQ(turn(UP, 45) in cardinals, 1)

#if DM_BUILD >= 1648
/proc/ne_turn_vector_3d()
    var/vector/a = vector(1, 0, 0)
    var/vector/axis = vector(0, 0, 90)
    var/vector/rot_fn = turn(a, axis)
    CHECK_EQ(a.x, 1)
    CHECK_EQ(a.y, 0)
    CHECK_EQ(round(rot_fn.x, 0.0625), 0)
    CHECK_EQ(round(rot_fn.y, 0.0625), -1)
    CHECK_EQ(round(rot_fn.z, 0.0625), 0)
    var/vector/rot_m = vector(1, 0, 0)
    CHECK_EQ(rot_m.Turn(axis) == rot_m, 1)
    CHECK_EQ(round(rot_m.x, 0.0625), 0)
    CHECK_EQ(round(rot_m.y, 0.0625), 1)
    CHECK_EQ(round(rot_m.z, 0.0625), 0)
    var/vector/y_rot = turn(vector(0, 0, 1), vector(0, 90, 0))
    CHECK_EQ(round(y_rot.x, 0.0625), -1)
    CHECK_EQ(round(y_rot.y, 0.0625), 0)
    CHECK_EQ(round(y_rot.z, 0.0625), 0)
    var/vector/zero = turn(a, vector(0, 0, 0))
    CHECK_EQ(zero.x, 1)
    zero.x = 5
    CHECK_EQ(a.x, 1)
    var/vector/v2 = vector(2, 0)
    var/vector/c2 = turn(v2, 0)
    c2.x = 9
    CHECK_EQ(v2.x, 2)
#endif

/proc/ne_turn_generator()
#if DM_BUILD >= 1648
    var/generator/g = generator("vector", vector(2, 0), vector(2, 0))
    CHECK_EQ(g.Turn(90) == g, 1)
    var/vector/mut = g.Rand()
    CHECK_EQ(round(mut.x, 0.0625), 0)
    CHECK_EQ(round(mut.y, 0.0625), -2)
#else
    var/generator/g = generator("vector", list(2, 0, 0), list(2, 0, 0))
    CHECK_EQ(g.Turn(90) == g, 1)
    var/list/mut = g.Rand()
    CHECK_EQ(round(mut[1], 0.0625), 0)
    CHECK_EQ(round(mut[2], 0.0625), -2)
#endif

/proc/ne_turn_generator_proc()
#if DM_BUILD >= 1648
    var/generator/g = generator("vector", vector(2, 0), vector(2, 0))
#else
    var/generator/g = generator("vector", list(2, 0, 0), list(2, 0, 0))
#endif
    var/generator/t
    CHECK_VALUE(!isnull((t = turn(g, 90))), 1)
    var/orig = g.Rand()
    CHECK_EQ(orig[1], 2)
    CHECK_EQ(orig[2], 0)
    if(!isnull(t))
        var/rot = t.Rand()
        CHECK_EQ(round(rot[1], 0.0625), 0)
        CHECK_EQ(round(rot[2], 0.0625), -2)

/proc/ne_ieee_negative_zero()
    var/list/grid = list(list(0, -4, -5), list(4, 0, -6), list(5, 6, 0))
    var/x = 5 * (1 - 1)
    var/y = -(5 * (1 - 1))
    CHECK_EQ(x == y, 1)
    CHECK_EQ(x == -y, 1)
    CHECK_EQ(x != y, 0)
    CHECK_EQ(x != -y, 0)
    CHECK_EQ(grid[1][1] == -grid[1][1], 1)
    CHECK_EQ(grid[1][1] != -grid[1][1], 0)
    var/parsed = text2num("-0")
    CHECK_EQ(parsed == 0, 1)
    CHECK_EQ(parsed != 0, 0)
    CHECK_EQ("[y]", "0")

/proc/ne_ieee_decimal_accumulation()
    var/first = 0
    var/list/check_a = list()
    var/list/text_a = list()
    for(var/i = 1 to 100)
        first += 0.01
        if(i == 10 || i == 25 || i == 50 || i == 75 || i == 100)
            check_a += first
            text_a += num2text(first, 10)
    var/second = 0
    var/list/check_b = list()
    var/list/text_b = list()
    for(var/j = 1 to 100)
        second += 0.01
        if(j == 10 || j == 25 || j == 50 || j == 75 || j == 100)
            check_b += second
            text_b += num2text(second, 10)
    CHECK_EQ(check_a.len, 5)
    for(var/k = 1 to check_a.len)
        CHECK_EQ(check_a[k], check_b[k])
        CHECK_EQ(text_a[k], text_b[k])
    CHECK_EQ(first, second)
    CHECK_EQ(num2text(first, 10), num2text(second, 10))
    CHECK_EQ(abs(first - 1) < 0.00001, 1)
    CHECK_EQ(round(first, 0.01), 1)

/proc/ne_matrix_interpolate_scale_flip()
    var/matrix/m1 = matrix()
    var/matrix/m2 = matrix()
    m2.Scale(-1, -1)
    var/matrix/m0 = m1.Interpolate(m2, 0)
    CHECK_EQ(m0.a, 1)
    CHECK_EQ(m0.e, 1)
    var/matrix/m_end = m1.Interpolate(m2, 1)
    CHECK_EQ(m_end.a, -1)
    CHECK_EQ(m_end.e, -1)
    var/matrix/mid = m1.Interpolate(m2, 0.5)
    CHECK_EQ(round(mid.a, 0.001), 0)
    CHECK_EQ(round(mid.b, 0.001), 0)
    CHECK_EQ(round(mid.c, 0.001), 0)
    CHECK_EQ(round(mid.d, 0.001), 0)
    CHECK_EQ(round(mid.e, 0.001), 0)
    CHECK_EQ(round(mid.f, 0.001), 0)

/proc/ne_matrix_inline_arithmetic()
    var/matrix/scaled = matrix(1, 2, 3, 4, 5, 6) * 3
    var/matrix/ctrl = matrix(1, 2, 3, 4, 5, 6)
    ctrl *= 3
    CHECK_EQ(scaled.a, ctrl.a)
    CHECK_EQ(scaled.b, ctrl.b)
    CHECK_EQ(scaled.c, ctrl.c)
    CHECK_EQ(scaled.d, ctrl.d)
    CHECK_EQ(scaled.e, ctrl.e)
    CHECK_EQ(scaled.f, ctrl.f)
    CHECK_EQ(scaled.a, 3)
    CHECK_EQ(scaled.f, 18)
    var/matrix/sum = matrix(1, 2, 3, 0, 0, 0) + matrix(0, 0, 0, 4, 5, 6)
    CHECK_EQ(sum.a, 1)
    CHECK_EQ(sum.b, 2)
    CHECK_EQ(sum.c, 3)
    CHECK_EQ(sum.d, 4)
    CHECK_EQ(sum.e, 5)
    CHECK_EQ(sum.f, 6)
    var/matrix/combo = matrix() + matrix(1, 2, 3, 4, 5, 6) * 3
    CHECK_EQ(combo.a, 4)
    CHECK_EQ(combo.b, 6)
    CHECK_EQ(combo.c, 9)
    CHECK_EQ(combo.d, 12)
    CHECK_EQ(combo.e, 16)
    CHECK_EQ(combo.f, 18)
    var/matrix/thirds = matrix(1, 2, 3, 4, 5, 6) * (1 / 3)
    CHECK_EQ(abs(thirds.a - 1 / 3) < 0.0001, 1)
    CHECK_EQ(abs(thirds.b - 2 / 3) < 0.0001, 1)
    CHECK_EQ(abs(thirds.c - 1) < 0.0001, 1)
    CHECK_EQ(abs(thirds.d - 4 / 3) < 0.0001, 1)
    CHECK_EQ(abs(thirds.e - 5 / 3) < 0.0001, 1)
    CHECK_EQ(abs(thirds.f - 2) < 0.0001, 1)

/proc/ne_assign_null_lhs()
    var/k = 1
    var/n = null
    n *= k
    CHECK_EQ(isnull(n), 0)
    CHECK_EQ(n, 0)
    n = null
    n /= k
    CHECK_EQ(isnull(n), 0)
    CHECK_EQ(n, 0)
    n = null
    n |= k
    CHECK_EQ(isnull(n), 0)
    CHECK_EQ(n, 1)
    n = null
    n &= k
    CHECK_EQ(isnull(n), 0)
    CHECK_EQ(n, 0)
    n = null
    n ^= k
    CHECK_EQ(isnull(n), 0)
    CHECK_EQ(n, 1)
    n = null
    var/prod = n * k
    var/quot = n / k
    CHECK_EQ(isnull(prod), 0)
    CHECK_EQ(prod, 0)
    CHECK_EQ(isnull(quot), 0)
    CHECK_EQ(quot, 0)

/proc/ne_bits_mask_constant_fold()
    var/a = 0x10000
    var/b = 0xFFFF
    var/const/ca = 0x10000
    var/const/cb = 0xFFFF
    CHECK_EQ(0xFFFF & 0x10000, 0)
    CHECK_EQ(0xFFFF & a, 0)
    CHECK_EQ(0xFFFF & ca, 0)
    CHECK_EQ(b & 0x10000, 0)
    CHECK_EQ(cb & 0x10000, 0)
    CHECK_EQ(a & b, 0)
    CHECK_EQ(a & cb, 0)
    CHECK_EQ(ca & b, 0)
    CHECK_EQ(ca & cb, 0)
    var/hi = 0x1000000
    CHECK_EQ(hi & 0xFFFFFF, 0)
    CHECK_EQ(hi | 0, 0)
    CHECK_EQ(hi ^ 0, 0)

#if DM_VERSION != 516 || DM_BUILD != 1670
/proc/ne_infinity_nan_literals()
    var/nan = -(1.#INF / 1.#INF)
    CHECK_EQ(isnan(nan), 1)
    CHECK_EQ(isnan(1.#IND), 1)
    CHECK_EQ(isnan(-1.#IND), 1)
    CHECK_EQ(nan == 0, 0)
    CHECK_EQ(nan == 1.#IND, 0)
    CHECK_EQ(nan == nan, 0)
    CHECK_EQ(1.#IND == 0, 0)
    CHECK_EQ(-1.#IND == 0, 0)
    CHECK_EQ(1.#IND == 1.#IND, 0)
    CHECK_EQ(-1.#IND == -1.#IND, 0)
#endif

/proc/ne_bits_assign_null_rhs()
    var/foo = 4
    foo |= null
    CHECK_EQ(foo, 4)
    CHECK_EQ(foo, 4 | null)
    var/baz = 4
    baz ^= null
    CHECK_EQ(baz, 4)
    CHECK_EQ(baz, 4 ^ null)
    var/list/keys = list("w" = 1)
    var/dir = 4
    dir |= keys["missing"]
    CHECK_EQ(dir, 4)
    dir ^= keys["missing"]
    CHECK_EQ(dir, 4)

/proc/ne_color_gradient_hue_interior()
    CHECK_EQ(lowertext(gradient(list(0, "#ff0000", 1, "#00ff00", space = COLORSPACE_HSL), 0)), "#ff0000")
    CHECK_EQ(lowertext(gradient(list(0, "#ff0000", 1, "#00ff00", space = COLORSPACE_HSL), 1)), "#00ff00")
    CHECK_EQ(lowertext(gradient(list(0, "#ff0000", 1, "#00ff00", space = COLORSPACE_HSV), 0)), "#ff0000")
    CHECK_EQ(lowertext(gradient(list(0, "#ff0000", 1, "#00ff00", space = COLORSPACE_HSV), 1)), "#00ff00")
    var/hsl_mid = gradient(list(0, "#ff0000", 1, "#00ff00", space = COLORSPACE_HSL), 0.5)
    var/hsv_mid = gradient(list(0, "#ff0000", 1, "#00ff00", space = COLORSPACE_HSV), 0.5)
    CHECK_EQ(lowertext(hsl_mid), "#ffff00")
    CHECK_EQ(lowertext(hsv_mid), "#ffff00")
    var/list/hsl_q1 = rgb2num(gradient(list(0, "#ff0000", 1, "#00ff00", space = COLORSPACE_HSL), 0.25), COLORSPACE_HSV)
    var/list/hsl_q3 = rgb2num(gradient(list(0, "#ff0000", 1, "#00ff00", space = COLORSPACE_HSL), 0.75), COLORSPACE_HSV)
    CHECK_EQ(round(hsl_q1[1], 1), 30)
    CHECK_EQ(round(hsl_q3[1], 1), 90)
    var/list/hsv_q1 = rgb2num(gradient(list(0, "#ff0000", 1, "#00ff00", space = COLORSPACE_HSV), 0.25), COLORSPACE_HSV)
    var/list/hsv_q3 = rgb2num(gradient(list(0, "#ff0000", 1, "#00ff00", space = COLORSPACE_HSV), 0.75), COLORSPACE_HSV)
    CHECK_EQ(round(hsv_q1[1], 1), 30)
    CHECK_EQ(round(hsv_q3[1], 1), 90)

/proc/ne_turn_generator_angle()
    rand_seed(42)
#if DM_BUILD >= 1648
    var/generator/fixed = generator("vector", vector(0, 6, 0), vector(0, 6, 0), UNIFORM_RAND)
    var/generator/fresh = generator("vector", vector(0, 6, 0), vector(0, 6, 0), UNIFORM_RAND)
    var/generator/mut = generator("vector", vector(1, 6, 0), vector(-1, 6, 0), UNIFORM_RAND)
#else
    var/generator/fixed = generator("vector", list(0, 6, 0), list(0, 6, 0), UNIFORM_RAND)
    var/generator/fresh = generator("vector", list(0, 6, 0), list(0, 6, 0), UNIFORM_RAND)
    var/generator/mut = generator("vector", list(1, 6, 0), list(-1, 6, 0), UNIFORM_RAND)
#endif
    CHECK_EQ(fixed.Turn(45) == fixed, 1)
    var/p = fixed.Rand()
    CHECK_EQ(round(sqrt(p[1] * p[1] + p[2] * p[2]), 0.01), 6)
    CHECK_EQ(round(p[1], 0.01), 4.24)
    CHECK_EQ(round(p[2], 0.01), 4.24)

    var/particles/ps = new
    ps.velocity = fixed
    var/generator/pv = ps.velocity
    CHECK_EQ(pv == fixed, 1)
    var/pp = pv.Rand()
    CHECK_EQ(round(pp[1], 0.01), round(p[1], 0.01))
    CHECK_EQ(round(pp[2], 0.01), round(p[2], 0.01))
    del ps

    var/generator/ret = mut.Turn(45)
    CHECK_EQ(ret == mut, 1)
    var/pm = mut.Rand()
    CHECK_EQ(sqrt(pm[1] * pm[1] + pm[2] * pm[2]) > 5.5, 1)

    var/generator/turned
    CHECK_VALUE(!isnull((turned = turn(fresh, 45))), 1)
    var/orig = fresh.Rand()
    CHECK_EQ(orig[1], 0)
    CHECK_EQ(orig[2], 6)
    if(!isnull(turned))
        var/tp = turned.Rand()
        CHECK_EQ(round(tp[1], 0.01), 4.24)
        CHECK_EQ(round(tp[2], 0.01), 4.24)

/proc/ne_color_rgb2num_typepath_null()
    var/list/null_res = rgb2num(null)
    CHECK_EQ(islist(null_res), 1)
    CHECK_EQ(null_res.len, 3)
    CHECK_EQ(null_res[1], 255)
    CHECK_EQ(null_res[2], 255)
    CHECK_EQ(null_res[3], 255)
    var/err_path
    var/res_path
    try
        res_path = rgb2num(/datum)
    catch(var/exception/e)
        err_path = trimtext(e.name)
    CHECK_EQ(err_path, "bad color")
    CHECK_EQ(isnull(res_path), 1)

/proc/ne_color_rgb_null_alpha_runtime()
    CHECK_EQ(rgb(255, 0, 0), "#ff0000")
    CHECK_EQ(rgb(255, 0, 0, 0), "#ff000000")
    CHECK_EQ(rgb(255, 0, 0, 255), "#ff0000ff")
    CHECK_EQ(rgb(255, 0, 0, null), "#ff0000")
    CHECK_EQ(rgb(255, 0, 0, alpha = null), "#ff0000")
    var/a = null
    var/r = 255
    CHECK_EQ(rgb(255, 0, 0, a), "#ff0000")
    CHECK_EQ(rgb(255, 0, 0, alpha = a), "#ff0000")
    CHECK_EQ(rgb(r, 0, 0, null), "#ff0000")
    CHECK_EQ(rgb(r, 0, 0, alpha = null), "#ff0000")
    CHECK_EQ(rgb(255, 0, 0, a, COLORSPACE_RGB), "#ff0000")

/proc/ne_div_zero_helper(a, b)
    return a / b

/proc/ne_null_div_zero_runtime()
    CHECK_EQ(ne_div_zero_helper(null, 2), 0)
    var/res_zero = "unset"
    var/err_zero = null
    try
        res_zero = ne_div_zero_helper(0, 0)
    catch(var/exception/e1)
        err_zero = trimtext(e1.name)
    CHECK_EQ(err_zero, "Division by zero")
    CHECK_EQ(res_zero, "unset")
    var/res_null = "unset"
    var/err_null = null
    try
        res_null = ne_div_zero_helper(null, 0)
    catch(var/exception/e2)
        err_null = trimtext(e2.name)
    CHECK_EQ(err_null, "Division by zero")
    CHECK_EQ(res_null, "unset")

/proc/ne_matrix_constructors()
    var/matrix/s2 = matrix(2, 3, MATRIX_SCALE)
    CHECK_EQ(s2.a, 2)
    CHECK_EQ(s2.b, 0)
    CHECK_EQ(s2.c, 0)
    CHECK_EQ(s2.d, 0)
    CHECK_EQ(s2.e, 3)
    CHECK_EQ(s2.f, 0)
    var/matrix/s1 = matrix(4, MATRIX_SCALE)
    CHECK_EQ(s1.a, 4)
    CHECK_EQ(s1.e, 4)
    var/matrix/r = matrix(90, MATRIX_ROTATE)
    var/matrix/r_ref = matrix().Turn(90)
    CHECK_EQ(r ~= r_ref, 1)
    var/matrix/r_neg = turn(matrix(), -90)
    CHECK_EQ(round(r_neg.a, 0.0625), 0)
    CHECK_EQ(r_neg.b, -r.b)
    CHECK_EQ(r_neg.d, -r.d)
    var/matrix/tr = matrix(5, -7, MATRIX_TRANSLATE)
    CHECK_EQ(tr.a, 1)
    CHECK_EQ(tr.c, 5)
    CHECK_EQ(tr.e, 1)
    CHECK_EQ(tr.f, -7)
    var/matrix/t0 = turn(tr, 0)
    t0.c = 42
    CHECK_EQ(tr.c, 5)
    var/matrix/copy = matrix(tr)
    copy.c = 99
    CHECK_EQ(tr.c, 5)
    var/matrix/su = matrix().Scale(3)
    CHECK_EQ(su.a, 3)
    CHECK_EQ(su.e, 3)
    var/matrix/tu = matrix().Translate(6)
    CHECK_EQ(tu.c, 6)
    CHECK_EQ(tu.f, 6)

/proc/ne_matrix_operators()
    var/matrix/a = matrix(1, 2, 3, 4, 5, 6)
    var/matrix/b = matrix(2, 0, 1, 0, 3, 2)
    var/matrix/sum = a + b
    CHECK_EQ(sum.a, 3)
    CHECK_EQ(sum.c, 4)
    CHECK_EQ(sum.e, 8)
    CHECK_EQ(a.a, 1)
    var/matrix/diff = a - b
    CHECK_EQ(diff.a, -1)
    CHECK_EQ(diff.e, 2)
    CHECK_EQ(a.a, 1)
    var/matrix/scaled = a * 2
    CHECK_EQ(scaled.a, 2)
    CHECK_EQ(scaled.f, 12)
    CHECK_EQ(a.f, 6)
    var/matrix/divd = scaled / 2
    CHECK_EQ(divd ~= a, 1)
    var/matrix/s = matrix(2, 3, MATRIX_SCALE)
    var/matrix/t = matrix(5, 7, MATRIX_TRANSLATE)
    var/matrix/st = s * t
    var/matrix/ts = t * s
    CHECK_EQ(st.c, 5)
    CHECK_EQ(st.f, 7)
    CHECK_EQ(ts.c, 10)
    CHECK_EQ(ts.f, 21)
    var/matrix/inv = ~st
    CHECK_EQ(st.a, 2)
    var/matrix/prod = st * inv
    CHECK_EQ(round(prod.a, 0.0625), 1)
    CHECK_EQ(round(prod.c, 0.0625), 0)
    CHECK_EQ(round(prod.e, 0.0625), 1)
    CHECK_EQ(round(prod.f, 0.0625), 0)
    var/matrix/m = matrix(a)
    m += b
    CHECK_EQ(m ~= sum, 1)
    m -= b
    CHECK_EQ(m ~= a, 1)
    m *= 2
    CHECK_EQ(m ~= scaled, 1)
    m /= 2
    CHECK_EQ(m ~= a, 1)

/proc/ne_matrix_interpolate()
    var/matrix/start = matrix()
    var/matrix/end = matrix(4, 6, MATRIX_TRANSLATE)
    var/matrix/i0 = start.Interpolate(end, 0)
    var/matrix/i1 = start.Interpolate(end, 1)
    var/matrix/i2 = start.Interpolate(end, 2)
    var/matrix/in1 = start.Interpolate(end, -0.5)
    CHECK_EQ(i0.c, 0)
    CHECK_EQ(i1.c, 4)
    CHECK_EQ(i1.f, 6)
    CHECK_EQ(i2.c, 8)
    CHECK_EQ(i2.f, 12)
    CHECK_EQ(in1.c, -2)
    CHECK_EQ(in1.f, -3)
    i0.c = 50
    i1.c = 60
    CHECK_EQ(start.c, 0)
    CHECK_EQ(end.c, 4)
    var/matrix/flip = matrix(180, MATRIX_ROTATE)
    var/matrix/mid_flip = start.Interpolate(flip, 0.5)
    CHECK_EQ(round(mid_flip.a, 0.0625), 0)
    CHECK_EQ(round(mid_flip.b, 0.0625), 0)
    CHECK_EQ(round(mid_flip.d, 0.0625), 0)
    CHECK_EQ(round(mid_flip.e, 0.0625), 0)

#if DM_BUILD >= 1648
/proc/ne_vector_constructors()
    var/vector/vs = vector("1.5, -2.5, 3")
    CHECK_EQ(vs.len, 3)
    CHECK_EQ(vs.x, 1.5)
    CHECK_EQ(vs.y, -2.5)
    CHECK_EQ(vs.z, 3)
    var/vector/vs2 = vector("4,5")
    CHECK_EQ(vs2.len, 2)
    CHECK_EQ(vs2.x, 4)
    CHECK_EQ(vs2.y, 5)
    var/vector/vl2 = vector(list(2, 3))
    CHECK_EQ(vl2.len, 2)
    CHECK_EQ(vl2.x, 2)
    CHECK_EQ(vl2.y, 3)
    var/vector/vl3 = vector(list(1, 2, 3))
    CHECK_EQ(vl3.len, 3)
    CHECK_EQ(vl3.z, 3)
    var/vector/vc = vector(vl3)
    vc.x = 99
    CHECK_EQ(vl3.x, 1)
    var/pixloc/p = locate(2, 3, 1).pixloc
    var/vector/vp = vector(p)
    CHECK_EQ(vp.x, p.x)
    CHECK_EQ(vp.y, p.y)
    CHECK_EQ(vp.z, p.z)

/proc/ne_vector_arithmetic()
    var/vector/a = vector(2, 6)
    var/vector/b = vector(3, 2, 5)
    var/vector/sum = a + b
    CHECK_EQ(sum.len, 3)
    CHECK_EQ(sum.x, 5)
    CHECK_EQ(sum.y, 8)
    CHECK_EQ(sum.z, 5)
    var/vector/diff = b - a
    CHECK_EQ(diff.len, 3)
    CHECK_EQ(diff.x, 1)
    CHECK_EQ(diff.y, -4)
    CHECK_EQ(diff.z, 5)
    var/vector/mul = a * b
    CHECK_EQ(mul.len, 3)
    CHECK_EQ(mul.x, 6)
    CHECK_EQ(mul.y, 12)
    CHECK_EQ(mul.z, 0)
    var/vector/div = a / vector(2, 3)
    CHECK_EQ(div.x, 1)
    CHECK_EQ(div.y, 2)
    var/vector/neg = -a
    CHECK_EQ(neg.x, -2)
    CHECK_EQ(neg.y, -6)
    CHECK_EQ(a.x, 2)
    var/vector/m = vector(4, 8)
    m *= 0.5
    CHECK_EQ(m.x, 2)
    CHECK_EQ(m.y, 4)
    m /= 2
    CHECK_EQ(m.x, 1)
    CHECK_EQ(m.y, 2)
    m += vector(3, 4)
    CHECK_EQ(m.x, 4)
    CHECK_EQ(m.y, 6)
    m -= vector(1, 2)
    CHECK_EQ(m.x, 3)
    CHECK_EQ(m.y, 4)
    CHECK_EQ(vector(1, 2) ~= vector(1, 2), 1)
    CHECK_EQ(vector(1, 2) ~! vector(1, 3), 1)
    CHECK_EQ(a.Dot(b), 18)
    var/vector/c2d = vector(1, 0).Cross(vector(0, 1))
    CHECK_EQ(c2d.len, 3)
    CHECK_EQ(c2d.x, 0)
    CHECK_EQ(c2d.y, 0)
    CHECK_EQ(c2d.z, 1)

/proc/ne_vector_sequence()
    var/vector/v = vector(7, 8, 9)
    CHECK_EQ(v[1], 7)
    CHECK_EQ(v[2], 8)
    CHECK_EQ(v[3], 9)
    v.len = 2
    CHECK_EQ(v.len, 2)
    CHECK_EQ(v.x, 7)
    CHECK_EQ(v.y, 8)
    v.len = 3
    CHECK_EQ(v.len, 3)
    CHECK_EQ(v.z, 0)

/proc/ne_vector_iterate()
    var/vector/v = vector(7, 8, 9)
    var/list/seen = list()
    for(var/c in v)
        seen += c
    CHECK_EQ(seen.len, 3)
    CHECK_EQ(seen.Join(","), "7,8,9")

/proc/ne_vector_index_write()
    var/vector/v = vector(7, 8, 9)
    CHECK_CALL(v[2] = 12)
    CHECK_EQ(v.y, 12)

/proc/ne_vector_degenerate()
    var/vector/z2 = vector(0, 0)
    CHECK_EQ(z2.size, 0)
    z2.size = 5
    CHECK_EQ(z2.size, 0)
    CHECK_EQ(z2.x, 0)
    CHECK_EQ(z2.y, 0)
    CHECK_EQ(z2.Normalize() == z2, 1)
    CHECK_EQ(z2.size, 0)
    var/vector/v = vector(3, 4)
    v.size = 0
    CHECK_EQ(v.x, 0)
    CHECK_EQ(v.y, 0)
    var/vector/a = vector(1, 2)
    var/vector/b = vector(5, 10)
    var/vector/i0 = a.Interpolate(b, 0)
    var/vector/i1 = a.Interpolate(b, 1)
    var/vector/i2 = a.Interpolate(b, 2)
    CHECK_EQ(i0.x, 1)
    CHECK_EQ(i1.x, 5)
    CHECK_EQ(i1.y, 10)
    CHECK_EQ(i2.x, 9)
    CHECK_EQ(i2.y, 18)
    i0.x = 77
    i1.x = 88
    CHECK_EQ(a.x, 1)
    CHECK_EQ(b.x, 5)

/proc/ne_pixloc_arithmetic()
    var/pixloc/p = locate(2, 2, 1).pixloc
    var/x0 = p.x
    var/y0 = p.y
    var/pixloc/p2 = p + vector(35, -4)
    CHECK_EQ(p.x, x0)
    CHECK_EQ(p.y, y0)
    CHECK_EQ(p2.x, x0 + 35)
    CHECK_EQ(p2.y, y0 - 4)
    CHECK_EQ(p2.loc == locate(3, 1, 1), 1)
    CHECK_EQ(p2.step_x, 3)
    CHECK_EQ(p2.step_y, 28)
    var/vector/delta = p2 - p
    CHECK_EQ(istype(delta, /vector), 1)
    CHECK_EQ(delta.x, 35)
    CHECK_EQ(delta.y, -4)
    var/pixloc/p3 = p2 - vector(35, -4)
    CHECK_EQ(p3.x, x0)
    CHECK_EQ(p3.y, y0)
    var/pixloc/pm = locate(2, 2, 1).pixloc
    pm += vector(5, 6)
    CHECK_EQ(pm.x, x0 + 5)
    CHECK_EQ(pm.y, y0 + 6)
    pm -= vector(2, 3)
    CHECK_EQ(pm.x, x0 + 3)
    CHECK_EQ(pm.y, y0 + 3)
    var/vector/m1 = pm % 10
    var/vector/m2 = pm %% 10
    CHECK_EQ(istype(m1, /vector), 1)
    CHECK_EQ(istype(m2, /vector), 1)
    CHECK_EQ(m1.x, pm.x % 10)
    CHECK_EQ(m1.y, pm.y % 10)
    CHECK_EQ(m2.x, pm.x %% 10)
    CHECK_EQ(m2.y, pm.y %% 10)
    var/vector/mv = pm % vector(8, 10)
    CHECK_EQ(mv.x, pm.x % 8)
    CHECK_EQ(mv.y, pm.y % 10)
    pm.x = -5
    CHECK_EQ(pm.x, -5)

/proc/ne_lerp_edges()
    var/turf/ta = locate(1, 1, 1)
    var/turf/tb = locate(3, 5, 1)
    var/pixloc/tm = lerp(ta, tb, 0.5)
    CHECK_EQ(istype(tm, /pixloc), 1)
    CHECK_EQ(tm.x, (ta.pixloc.x + tb.pixloc.x) / 2)
    CHECK_EQ(tm.y, (ta.pixloc.y + tb.pixloc.y) / 2)
    var/vector/v1 = vector(1, 2)
    var/vector/v2 = vector(5, 6)
    var/vector/vl0 = lerp(v1, v2, 0)
    var/vector/vl1 = lerp(v1, v2, 1)
    vl0.x = 99
    vl1.x = 88
    CHECK_EQ(v1.x, 1)
    CHECK_EQ(v2.x, 5)
    var/pixloc/p1 = ta.pixloc
    var/pixloc/p2 = tb.pixloc
    var/pixloc/pl0 = lerp(p1, p2, 0)
    pl0.x += 10
    CHECK_EQ(p1.x, ta.pixloc.x)
    var/matrix/m1 = matrix()
    var/matrix/m2 = matrix(4, 8, MATRIX_TRANSLATE)
    var/matrix/ml0 = lerp(m1, m2, 0)
    ml0.c = 50
    CHECK_EQ(m1.c, 0)
    var/err = 0
    var/lsink
    try
        lsink = lerp(1, vector(1, 2), 0.5)
    catch(var/exception/e)
        err = !!length(e.name)
    CHECK_EQ(err, 1)
    CHECK_EQ(isnull(lsink), 1)
#endif

/proc/ne_color_spaces()
    CHECK_EQ(rgb(-10, 300, 128), "#00ff80")
    CHECK_EQ(rgb(0, 100, 50, , COLORSPACE_HSL), "#ff0000")
    CHECK_EQ(rgb(0, 100, 50, 128, COLORSPACE_HSL), "#ff000080")
    CHECK_EQ(rgb(h = 0, s = 100, l = 50), "#ff0000")
    CHECK_EQ(rgb(hue = 120, saturation = 100, luminance = 50, space = COLORSPACE_HSL), "#00ff00")
    CHECK_EQ(rgb(h = 240, s = 100, v = 100, space = COLORSPACE_HSV), "#0000ff")
    CHECK_EQ(rgb(r = 16, g = 32, b = 48, a = 64), "#10203040")
    var/list/hsv = rgb2num("#ff0000", COLORSPACE_HSV)
    CHECK_EQ(hsv.len, 3)
    CHECK_EQ(hsv[1], 0)
    CHECK_EQ(hsv[2], 100)
    CHECK_EQ(hsv[3], 100)
    var/list/hsl = rgb2num("#00ff0080", COLORSPACE_HSL)
    CHECK_EQ(hsl.len, 4)
    CHECK_EQ(hsl[1], 120)
    CHECK_EQ(hsl[2], 100)
    CHECK_EQ(hsl[3], 50)
    CHECK_EQ(hsl[4], 128)
    var/list/hcy = rgb2num("#808080", COLORSPACE_HCY)
    CHECK_EQ(hcy.len, 3)
    CHECK_EQ(hcy[2], 0)
    CHECK_EQ(round(hcy[3], 1), 50)
    var/list/short_a = rgb2num("#f08c")
    CHECK_EQ(short_a.len, 4)
    CHECK_EQ(short_a[1], 255)
    CHECK_EQ(short_a[2], 0)
    CHECK_EQ(short_a[3], 136)
    CHECK_EQ(short_a[4], 204)
    CHECK_EQ(rgb2num("red")[1], 255)
    CHECK_EQ(rgb2num("green")[2], 192)
    CHECK_EQ(rgb2num("lime")[2], 255)
    CHECK_EQ(rgb2num("cyan")[2], 255)
    CHECK_EQ(rgb2num("aqua")[3], 255)
    CHECK_EQ(rgb2num("grey")[1], 128)
    CHECK_EQ(rgb2num("gray")[1], 128)
    CHECK_EQ(rgb2num("gold")[1], 128)
    var/list/nc = rgb2num(null)
    CHECK_EQ(nc.len, 3)
    CHECK_EQ(nc[1], 255)
    CHECK_EQ(nc[2], 255)
    CHECK_EQ(nc[3], 255)

/proc/ne_color_gradient_modes()
    CHECK_EQ(gradient("#ff0000", "#000000", 0.2), "#cc0000")
    CHECK_EQ(gradient("#ff0000", "#000000", index = 0.2), "#cc0000")
    CHECK_EQ(gradient(list("red", "white"), 0), "#ff0000")
    CHECK_EQ(gradient(list("red", "white"), 1), "#ffffff")
    CHECK_EQ(gradient(list("red", "white"), -0.5), "#ff0000")
    CHECK_EQ(gradient(list("red", "white"), 1.5), "#ffffff")
    var/list/looped = list(0, "#ff0000", 1, "#00ff00", "loop")
    CHECK_EQ(gradient(looped, 1.5), gradient(looped, 0.5))
    CHECK_EQ(gradient(looped, 2.25), gradient(looped, 0.25))
    var/list/wheel = list(0, "#f00", 2, "#0f0", 4, "#00f", 6, "#f00", "loop", "space" = COLORSPACE_HSL)
    CHECK_EQ(gradient(wheel, 10), "#0000ff")
    CHECK_EQ(gradient(0, "#f00", 2, "#0f0", 4, "#00f", 6, "#f00", "loop", space = COLORSPACE_HSL, index = 10), "#0000ff")
    CHECK_EQ(gradient(list(0, "#ff0000", 1, "#0000ff", "space" = COLORSPACE_HSL), 0.5) != gradient(list(0, "#ff0000", 1, "#0000ff"), 0.5), 1)
    var/list/stepped = list(0.5, "#ff0000", 0.5, "#0000ff")
    CHECK_EQ(gradient(stepped, 0.4), "#ff0000")
    CHECK_EQ(gradient(stepped, 0.6), "#0000ff")
    var/list/alpha_g = list(0, "#ff000000", 1, "#ff0000ff")
    CHECK_EQ(gradient(alpha_g, 0), "#ff000000")
    CHECK_EQ(gradient(alpha_g, 0.5), "#ff00007f")
    CHECK_EQ(gradient(alpha_g, 1), "#ff0000")

/proc/ne_random_overloads()
    var/f = rand()
    CHECK_EQ(f >= 0 && f < 1, 1)
    CHECK_EQ(rand(0), 0)
    var/i = rand(4)
    CHECK_EQ(i >= 0 && i <= 4 && round(i) == i, 1)
    CHECK_EQ(roll(1), 1)
    CHECK_EQ(roll("2d1-1"), 1)
    CHECK_EQ(prob(-10), 0)
    CHECK_EQ(prob(150), 1)
    CHECK_EQ(pick(list("only")), "only")
    var/weight = 0
    var/w1 = pick(weight; "never", 100; "always")
    var/w2 = pick(prob(weight); "no", prob(100); "yes")
    CHECK_EQ(w1, "always")
    CHECK_EQ(w2, "yes")
    var/h = noise_hash(1, 5, -2)
    CHECK_EQ(noise_hash("default", 1, 5, -2), h)
    CHECK_EQ(noise_hash("default", list(1, 5, -2)), h)

/proc/ne_generator_ops()
    for(var/mode in list(UNIFORM_RAND, NORMAL_RAND, LINEAR_RAND, SQUARE_RAND))
        var/generator/gn = generator("num", 3, 3, mode)
        CHECK_EQ(gn.Rand(), 3)
    var/generator/g1 = generator("num", 4, 4)
    var/generator/g2 = generator("num", 2, 2)
    CHECK_EQ((g1 + g2).Rand(), 6)
    CHECK_EQ((g1 - g2).Rand(), 2)
    CHECK_EQ((g1 * g2).Rand(), 8)
    CHECK_EQ((g1 / 2).Rand(), 2)
    CHECK_EQ((-g1).Rand(), -4)
    CHECK_EQ((g1 + 5).Rand(), 9)
    CHECK_EQ((g1 * 3).Rand(), 12)
    var/generator/gc = generator("color", "#102030", "#102030")
    CHECK_EQ(gc.Rand(), "#102030")
    var/list/cm = list(1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1, 0,0,0,0)
    var/generator/gcm = generator("color", cm, cm)
    var/list/cm_res = gcm.Rand()
    CHECK_EQ(islist(cm_res), 1)
    CHECK_EQ(cm_res.len, 20)
    CHECK_EQ(cm_res[1], 1)

#if DM_BUILD >= 1648
/proc/ne_generator_shapes()
    var/generator/gv = generator("vector", vector(1, 2, 3), vector(1, 2, 3))
    var/vector/v = gv.Rand()
    CHECK_EQ(istype(v, /vector), 1)
    CHECK_EQ(v.x, 1)
    CHECK_EQ(v.y, 2)
    CHECK_EQ(v.z, 3)
    var/generator/gb = generator("box", vector(-1, 2, 0), vector(3, 5, 4))
    var/vector/vb = gb.Rand()
    CHECK_EQ(vb.x >= -1 && vb.x <= 3, 1)
    CHECK_EQ(vb.y >= 2 && vb.y <= 5, 1)
    CHECK_EQ(vb.z >= 0 && vb.z <= 4, 1)
    var/generator/gc = generator("circle", 5, 5)
    var/vector/vc = gc.Rand()
    CHECK_EQ(vc.len, 2)
    CHECK_EQ(round(vc.size, 0.0625), 5)
    var/generator/gs = generator("sphere", 4, 4)
    var/vector/vs = gs.Rand()
    CHECK_EQ(vs.len, 3)
    CHECK_EQ(round(vs.size, 0.0625), 4)
    var/generator/gsq = generator("square", 2, 5)
    var/vector/vsq = gsq.Rand()
    CHECK_EQ(vsq.len, 2)
    var/square_radius = round(max(abs(vsq.x), abs(vsq.y)), 0.00001)
    CHECK_EQ(square_radius >= 2 && square_radius <= 5, 1)
    var/generator/gcb = generator("cube", 1, 3)
    var/vector/vcb = gcb.Rand()
    CHECK_EQ(vcb.len, 3)
    var/cube_radius = round(max(abs(vcb.x), abs(vcb.y), abs(vcb.z)), 0.00001)
    CHECK_EQ(cube_radius >= 1 && cube_radius <= 3, 1)
    var/generator/gm = generator("vector", vector(1, 2), vector(1, 2)) * matrix(2, 3, MATRIX_SCALE)
    var/vector/vm = gm.Rand()
    CHECK_EQ(vm.x, 2)
    CHECK_EQ(vm.y, 6)
    var/list/cm3 = list(2,0,0,0, 0,3,0,0, 0,0,4,0, 0,0,0,1, 1,2,3,0)
    var/generator/gm3 = generator("vector", vector(1, 2, 3), vector(1, 2, 3)) * cm3
    var/vector/vm3 = gm3.Rand()
    CHECK_EQ(vm3.x, 3)
    CHECK_EQ(vm3.y, 8)
    CHECK_EQ(vm3.z, 15)
#endif

/proc/ne_format_numbers_edges()
    CHECK_EQ(num2text(12), "12")
    var/scientific = lowertext(num2text(123, 2))
    CHECK_EQ(findtextEx(scientific, "1.2e+"), 1)
    CHECK_EQ(text2num(copytext(scientific, 6)), 2)
    CHECK_EQ(text2num(num2text(12, 1)), 10)
    CHECK_EQ(lowertext(num2text(35, 1, 36)), "z")
    CHECK_EQ(num2text(10.9, 1, 10), "10")
    CHECK_EQ(num2text(5, 4, 10), "0005")
    CHECK_EQ(text2num("z", 36), 35)
    CHECK_EQ(text2num("1011", 2), 11)
    CHECK_EQ(text2num("-ff", 16), -255)
    CHECK_EQ(text2num("102", 2), 2)
    CHECK_EQ(text2num(""), null)
    var/exact = 16777216
    CHECK_EQ(exact - 1, 16777215)
    CHECK_EQ(exact + 1, exact)

/proc/ne_minmax_single_scalar()
    CHECK_EQ(min("hi"), "hi")
    CHECK_EQ(max("hi"), "hi")
    CHECK_EQ(min(7), 7)
    CHECK_EQ(max(7), 7)
    CHECK_EQ(min(list("hi")), "hi")
    CHECK_EQ(max(list("hi")), "hi")
    CHECK_EQ(min(list(7)), 7)
    CHECK_EQ(max(list(7)), 7)

/proc/ne_variable_binary()
    var/a = 2
    var/b = 3
    CHECK_EQ(a ** b, 8)
    CHECK_EQ(a ** b, 2 ** 3)
    var/c = 7
    var/d = 3
    CHECK_EQ(c % d, 1)
    var/e = 3
    var/f = 2
    CHECK_EQ(e << f, 12)
    var/g = 12
    CHECK_EQ(g >> f, 3)

/proc/ne_div_helper(a, b)
    return a / b

/proc/ne_zero_div_null()
    var/res_expr
    var/err_expr
    try
        res_expr = (0 + null) / null
    catch(var/exception/e1)
        err_expr = trimtext(e1.name)
    CHECK_EQ(isnull(res_expr), 1)
    CHECK_EQ(err_expr, "Undefined operation: 0 / null")
    var/res_dyn
    var/err_dyn
    try
        res_dyn = ne_div_helper(0, null)
    catch(var/exception/e2)
        err_dyn = trimtext(e2.name)
    CHECK_EQ(isnull(res_dyn), 1)
    CHECK_EQ(err_dyn, "Undefined operation: 0 / null")
    CHECK_EQ(ne_div_helper(0, 2), 0)
#if DM_VERSION < 516 || (DM_VERSION == 516 && DM_BUILD < 1673)
    var/res_lit
    var/err_lit
    try
        res_lit = 0 / null
    catch(var/exception/e_lit)
        err_lit = trimtext(e_lit.name)
    CHECK_EQ(res_lit, res_dyn)
    CHECK_EQ(isnum(res_lit), isnum(res_dyn))
    CHECK_EQ(err_lit, err_dyn)
#endif
    var/n = null
    var/z = 0
    CHECK_EQ(n < z, 0)
    CHECK_EQ(z < n, 0)
    CHECK_EQ(n > z, 0)
    CHECK_EQ(z > n, 0)
    CHECK_EQ(n <= z, 1)
    CHECK_EQ(z <= n, 1)
    CHECK_EQ(n >= z, 1)
    CHECK_EQ(z >= n, 1)
    var/s = ""
    var/res_n_lt_s
    var/err_n_lt_s
    try
        res_n_lt_s = (n < s)
    catch(var/exception/e3)
        err_n_lt_s = trimtext(e3.name)
    var/res_s_gt_n
    var/err_s_gt_n
    try
        res_s_gt_n = (s > n)
    catch(var/exception/e4)
        err_s_gt_n = trimtext(e4.name)
    CHECK_EQ(res_n_lt_s, res_s_gt_n)
    CHECK_EQ(err_n_lt_s, err_s_gt_n)
    var/res_n_gt_s
    var/err_n_gt_s
    try
        res_n_gt_s = (n > s)
    catch(var/exception/e5)
        err_n_gt_s = trimtext(e5.name)
    var/res_s_lt_n
    var/err_s_lt_n
    try
        res_s_lt_n = (s < n)
    catch(var/exception/e6)
        err_s_lt_n = trimtext(e6.name)
    CHECK_EQ(res_n_gt_s, res_s_lt_n)
    CHECK_EQ(err_n_gt_s, err_s_lt_n)
    var/res_n_le_s
    var/err_n_le_s
    try
        res_n_le_s = (n <= s)
    catch(var/exception/e7)
        err_n_le_s = trimtext(e7.name)
    var/res_s_ge_n
    var/err_s_ge_n
    try
        res_s_ge_n = (s >= n)
    catch(var/exception/e8)
        err_s_ge_n = trimtext(e8.name)
    CHECK_EQ(res_n_le_s, res_s_ge_n)
    CHECK_EQ(err_n_le_s, err_s_ge_n)
    var/res_n_ge_s
    var/err_n_ge_s
    try
        res_n_ge_s = (n >= s)
    catch(var/exception/e9)
        err_n_ge_s = trimtext(e9.name)
    var/res_s_le_n
    var/err_s_le_n
    try
        res_s_le_n = (s <= n)
    catch(var/exception/e10)
        err_s_le_n = trimtext(e10.name)
    CHECK_EQ(res_n_ge_s, res_s_le_n)
    CHECK_EQ(err_n_ge_s, err_s_le_n)

/proc/ne_bits_width_24bit()
    var/x = 1
    var/shifted = x << 16
    CHECK_EQ(shifted, 65536)
    CHECK_EQ(shifted >> 16, 1)
    var/zero = 0
    CHECK_EQ(~zero, 16777215)

/proc/ne_bits_non_numeric_lhs()
    var/a = 3
    var/b = 32
    var/s = 3
    CHECK_EQ(a << s, 24)
    CHECK_EQ(b >> s, 4)
    var/t = "foo"
    var/err_t_shl
    try
        var/r1 = t << s
        err_t_shl = "unexpected:[r1]"
    catch(var/exception/e1)
        err_t_shl = trimtext(e1.name)
    CHECK_EQ(findtext(err_t_shl, "type mismatch") > 0, 1)
    var/err_t_shr
    try
        var/r2 = t >> s
        err_t_shr = "unexpected:[r2]"
    catch(var/exception/e2)
        err_t_shr = trimtext(e2.name)
    CHECK_EQ(findtext(err_t_shr, "type mismatch") > 0, 1)
    var/p1 = /obj
    var/p2 = /mob
    var/err_p_shl
    try
        var/r3 = p1 << p2
        err_p_shl = "unexpected:[r3]"
    catch(var/exception/e3)
        err_p_shl = trimtext(e3.name)
    CHECK_EQ(findtext(err_p_shl, "type mismatch") > 0, 1)
    var/err_p_shr
    try
        var/r4 = p1 >> p2
        err_p_shr = "unexpected:[r4]"
    catch(var/exception/e4)
        err_p_shr = trimtext(e4.name)
    CHECK_EQ(findtext(err_p_shr, "type mismatch") > 0, 1)

/proc/ne_num2text_high_precision()
    var/p = 1
    var/p57_100
    var/p57_5000
    var/p70_100
    var/p70_5000
    for(var/j = 0 to 70)
        if(j == 57)
            p57_100 = num2text(p, 100)
            p57_5000 = num2text(p, 5000)
        if(j == 70)
            p70_100 = num2text(p, 100)
            p70_5000 = num2text(p, 5000)
        p *= 2
    CHECK_EQ(p57_100, "144115188075855872")
    CHECK_EQ(p57_5000, "144115188075855872")
    CHECK_EQ(p70_100, "1180591620717411303424")
    CHECK_EQ(p70_5000, "1180591620717411303424")

/proc/ne_color_rgb2num_runtime_list()
    var/values[] = list(153, 234, 51)
    var/from_space = COLORSPACE_RGB
    var/to_space = COLORSPACE_HSV
    var/from_color = rgb(values[1], values[2], values[3], space = from_space)
    CHECK_EQ(lowertext(from_color), "#99ea33")
    var/to_color[] = rgb2num(from_color, to_space)
    var/list/lit_color = rgb2num("#99ea33", to_space)
    CHECK_EQ(islist(to_color), 1)
    CHECK_EQ(to_color.len, 3)
    CHECK_EQ(lit_color.len, 3)
    CHECK_EQ(to_color[1], lit_color[1])
    CHECK_EQ(to_color[2], lit_color[2])
    CHECK_EQ(to_color[3], lit_color[3])

/proc/ne_matrix_inverse_zero_pivot()
    var/matrix/r90 = turn(matrix(), 90)
    var/matrix/ir90 = ~r90
    var/matrix/p90 = r90 * ir90
    CHECK_EQ(round(p90.a, 0.001), 1)
    CHECK_EQ(round(p90.b, 0.001), 0)
    CHECK_EQ(round(p90.c, 0.001), 0)
    CHECK_EQ(round(p90.d, 0.001), 0)
    CHECK_EQ(round(p90.e, 0.001), 1)
    CHECK_EQ(round(p90.f, 0.001), 0)
    var/matrix/r90_mut = turn(matrix(), 90)
    CHECK_EQ(r90_mut.Invert(), r90_mut)
    var/matrix/p90_mut = r90 * r90_mut
    CHECK_EQ(round(p90_mut.a, 0.001), 1)
    CHECK_EQ(round(p90_mut.e, 0.001), 1)

    var/matrix/r270 = turn(matrix(), 270)
    var/matrix/ir270 = ~r270
    var/matrix/p270 = r270 * ir270
    CHECK_EQ(round(p270.a, 0.001), 1)
    CHECK_EQ(round(p270.b, 0.001), 0)
    CHECK_EQ(round(p270.d, 0.001), 0)
    CHECK_EQ(round(p270.e, 0.001), 1)
    var/matrix/r270_mut = turn(matrix(), 270)
    CHECK_EQ(r270_mut.Invert(), r270_mut)
    var/matrix/p270_mut = r270 * r270_mut
    CHECK_EQ(round(p270_mut.a, 0.001), 1)
    CHECK_EQ(round(p270_mut.e, 0.001), 1)

    var/matrix/ma = matrix(0, 1, 0, -1, 0, 0)
    var/matrix/ima = ~ma
    CHECK_EQ(ima.a, 0)
    CHECK_EQ(ima.b, -1)
    CHECK_EQ(ima.c, 0)
    CHECK_EQ(ima.d, 1)
    CHECK_EQ(ima.e, 0)
    CHECK_EQ(ima.f, 0)
    var/matrix/pma = ma * ima
    CHECK_EQ(pma.a, 1)
    CHECK_EQ(pma.b, 0)
    CHECK_EQ(pma.d, 0)
    CHECK_EQ(pma.e, 1)
    var/matrix/ma_mut = matrix(0, 1, 0, -1, 0, 0)
    CHECK_EQ(ma_mut.Invert(), ma_mut)
    CHECK_EQ(ma_mut.a, 0)
    CHECK_EQ(ma_mut.b, -1)
    CHECK_EQ(ma_mut.c, 0)
    CHECK_EQ(ma_mut.d, 1)
    CHECK_EQ(ma_mut.e, 0)
    CHECK_EQ(ma_mut.f, 0)

/proc/ne_grouping_order()
    var/a = 16777216
    var/b = 1
    var/c = 1
    CHECK_EQ(num2text(a + b + c, 10), "16777216")
    CHECK_EQ(num2text(a + (b + c), 10), "16777218")
    CHECK_EQ(num2text((b + c) + a, 10), "16777218")
    var/x = 1.0e38
    var/y = 1.0e38
    var/z = 1.0e-38
    CHECK_EQ(isinf(x * y * z), 1)
    var/grouped = x * (y * z)
    var/reordered = (y * z) * x
    CHECK_EQ(isinf(grouped), 0)
    CHECK_EQ(grouped, reordered)
    var/m1 = 1
    var/m2 = "foo"
    var/m3 = 2
    var/mix_err
    try
        var/bad = m1 + (m2 + m3)
        mix_err = "unexpected:[bad]"
    catch(var/exception/e)
        mix_err = trimtext(e.name)
    CHECK_EQ(findtext(mix_err, "\"foo\" + 2") > 0, 1)

/proc/ne_matrix_interpolate_linear()
    var/matrix/m1 = matrix(1, 0, 2, 0, 2, 4)
    var/matrix/m2 = matrix(3, 0, 6, 0, 4, 8)
    var/matrix/m0 = m1.Interpolate(m2, 0)
    CHECK_EQ(m0.a, 1)
    CHECK_EQ(m0.b, 0)
    CHECK_EQ(m0.c, 2)
    CHECK_EQ(m0.d, 0)
    CHECK_EQ(m0.e, 2)
    CHECK_EQ(m0.f, 4)
    var/matrix/m_end = m1.Interpolate(m2, 1)
    CHECK_EQ(m_end.a, 3)
    CHECK_EQ(m_end.b, 0)
    CHECK_EQ(m_end.c, 6)
    CHECK_EQ(m_end.d, 0)
    CHECK_EQ(m_end.e, 4)
    CHECK_EQ(m_end.f, 8)
    var/matrix/mid = m1.Interpolate(m2, 0.5)
    CHECK_EQ(mid.a, 2)
    CHECK_EQ(mid.b, 0)
    CHECK_EQ(mid.c, 4)
    CHECK_EQ(mid.d, 0)
    CHECK_EQ(mid.e, 3)
    CHECK_EQ(mid.f, 6)
    var/matrix/rev = m2.Interpolate(m1, 0.5)
    CHECK_EQ(rev.a, 2)
    CHECK_EQ(rev.b, 0)
    CHECK_EQ(rev.c, 4)
    CHECK_EQ(rev.d, 0)
    CHECK_EQ(rev.e, 3)
    CHECK_EQ(rev.f, 6)

/proc/ne_roll_large_count()
    rand_seed(42)
    var/r_str = roll("1000000d6")
    var/r_num = roll(1000000, 6)
    CHECK_EQ(isnum(r_str), 1)
    CHECK_EQ(r_str >= 1000000 && r_str <= 6000000, 1)
    CHECK_EQ(isnum(r_num), 1)
    CHECK_EQ(r_num >= 1000000 && r_num <= 6000000, 1)
    var/r_huge = roll("2323232132d56567655")
    CHECK_EQ(isnum(r_huge), 1)
    CHECK_EQ(isinf(r_huge), 0)
    CHECK_EQ(isnan(r_huge), 0)
    CHECK_EQ(roll("3d1+2"), 5)

/proc/ne_literals_large_hex()
    CHECK_EQ(10000000000, 10000000000.0)
    CHECK_EQ(-10000000000, -10000000000.0)
    CHECK_EQ(0x100000000, 2 ** 32)
    CHECK_EQ(-0x100000000, -(2 ** 32))

#if DM_BUILD >= 1648
/proc/ne_values_edges()
    var/alist/a = alist("x" = 2, "y" = -3, "v" = vector(5, 6), "s" = "skip")
    CHECK_EQ(values_sum(a), -1)
    CHECK_EQ(values_product(a), -6)
    CHECK_EQ(values_dot(a, alist("x" = 4, "y" = 2, "z" = 9)), 2)
    var/alist/b = alist("low" = -2, "eq" = 0, "hi" = 5, "txt" = "no", "vec" = vector(1, 2))
    CHECK_EQ(values_cut_over(b, 0), 3)
    CHECK_EQ(b.len, 2)
    CHECK_EQ(b["low"], -2)
    CHECK_EQ(b["eq"], 0)
    CHECK_EQ(values_cut_under(b, 0, 1), 2)
    CHECK_EQ(b.len, 0)
    var/alist/c = alist("ok" = 1, "nan" = 1.#IND)
    CHECK_EQ(values_cut_over(c, 10), 1)
    CHECK_EQ(c.len, 1)
    CHECK_EQ(c["ok"], 1)
    var/alist/d = alist("ok" = 1, "nan" = 1.#IND)
    CHECK_EQ(values_cut_under(d, -10), 1)
    CHECK_EQ(d.len, 1)
    CHECK_EQ(d["ok"], 1)
    var/list/plain = list(1, 2, 3)
    CHECK_EQ(values_sum(plain), 0)
    CHECK_EQ(values_product(plain), 1)
    CHECK_EQ(values_cut_over(null, 0), 0)
    CHECK_EQ(values_cut_under(null, 0), 0)
#endif

/proc/ne_matrix_divide_constant()
    var/matrix/divided = matrix() / 2
    var/matrix/scaled = matrix() * 0.5
    CHECK_EQ(istype(divided, /matrix), 1)
    CHECK_EQ(istype(scaled, /matrix), 1)
    CHECK_EQ(divided.a, scaled.a)
    CHECK_EQ(divided.b, scaled.b)
    CHECK_EQ(divided.c, scaled.c)
    CHECK_EQ(divided.d, scaled.d)
    CHECK_EQ(divided.e, scaled.e)
    CHECK_EQ(divided.f, scaled.f)
    CHECK_EQ(divided.a, 0.5)
    CHECK_EQ(divided.e, 0.5)

/proc/ne_color_gradient_var_list()
    var/list/stops = list(0, "#f00", 1, "#0f0", space = COLORSPACE_HSL)
    var/literal_mid = gradient(list(0, "#f00", 1, "#0f0", space = COLORSPACE_HSL), 0.5)
    var/var_mid
    CHECK_VALUE((var_mid = gradient(stops, 0.5)), "#ffff00")
    CHECK_EQ(var_mid, literal_mid)
    CHECK_EQ(stops.len, 5)

/proc/ne_color_rgb2num_nonstring()
    var/err_num
    var/res_num
    try
        res_num = rgb2num(3)
    catch(var/exception/e1)
        err_num = trimtext(e1.name)
    CHECK_EQ(err_num, "bad color")
    CHECK_EQ(isnull(res_num), 1)
    var/err_datum
    var/res_datum
    try
        res_datum = rgb2num(new /datum)
    catch(var/exception/e2)
        err_datum = trimtext(e2.name)
    CHECK_EQ(err_datum, "bad color")
    CHECK_EQ(isnull(res_datum), 1)

/proc/ne_color_matrix_excess_elements()
    var/obj/o = new
    CHECK_CALL(o.color = list(1,0,0,0,0, 2,0,0,0,0, 3,0,0,0,0, 4,0,0,0,0, 5,0,0,0,0))
    var/list/cm = o.color
    CHECK_EQ(islist(cm), 1)
    CHECK_EQ(cm.len, 20)
    CHECK_EQ(cm[1], 1)
    CHECK_EQ(cm[6], 2)
    CHECK_EQ(cm[11], 3)
    CHECK_EQ(cm[16], 4)
    del o

/proc/ne_generator_color_text()
    var/generator/g = generator("color", "#000", "#FFF", UNIFORM_RAND)
    var/text = lowertext("[g]")
    CHECK_EQ(findtext(text, "#02x"), 0)
    var/first = findtext(text, "#000000")
    var/second = findtext(text, "#ffffff")
    CHECK_EQ(first > 0, 1)
    CHECK_EQ(second > first, 1)

/proc/ne_generator_color_rand()
    rand_seed(42)
    var/generator/g = generator("color", "#F00", "#FFF")
    for(var/i = 1 to 16)
        var/col = g.Rand()
        CHECK_EQ(istext(col), 1)
        CHECK_EQ(length(col), 7)
        CHECK_EQ(copytext(col, 1, 2), "#")
        var/list/ch = rgb2num(col)
        CHECK_EQ(islist(ch), 1)
        CHECK_EQ(ch.len, 3)
        CHECK_EQ(ch[1], 255)
        CHECK_EQ(ch[2], ch[3])
        CHECK_EQ(ch[2] >= 0 && ch[2] <= 255, 1)

/proc/ne_generator_circle_text()
    var/generator/g = generator("circle", 0, 5, NORMAL_RAND)
    var/text = "[g]"
    CHECK_EQ(findtextEx(text, "NORMAL_RAND") > 0, 1)
    CHECK_EQ(copytext(text, length(text)), ")")

/proc/ne_generator_box_vector()
    rand_seed(42)
    var/generator/gvec = generator("vector", list(-16, 16), list(16, 0))
    var/generator/gbox = generator("box", list(-16, 16), list(16, 0))
    var/vec_ok = 1
    var/box_in_bounds = 1
    var/box_off_line = 0
    for(var/i = 1 to 20)
        var/list/pv = gvec.Rand()
        if(abs(pv[1] + 2 * pv[2] - 16) > 0.01)
            vec_ok = 0
        var/list/pb = gbox.Rand()
        if(pb[1] < -16 || pb[1] > 16 || pb[2] < 0 || pb[2] > 16)
            box_in_bounds = 0
        if(abs(pb[1] + 2 * pb[2] - 16) > 0.5)
            box_off_line = 1
    CHECK_EQ(vec_ok, 1)
    CHECK_EQ(box_in_bounds, 1)
    CHECK_EQ(box_off_line, 1)
