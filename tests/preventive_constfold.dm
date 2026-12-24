/proc/register_preventive_constfold()
    test("compiler/constfold/null_arithmetic", /proc/cf_null_arithmetic)
    test("compiler/constfold/remainder_power", /proc/cf_remainder_power)
    test("compiler/constfold/ieee_results", /proc/cf_ieee_results)
    test("compiler/constfold/mask_complement", /proc/cf_mask_complement)
    test("compiler/constfold/wide_shifts", /proc/cf_wide_shifts)
    test("compiler/constfold/round_range", /proc/cf_round_range)
    test("compiler/constfold/degree_functions", /proc/cf_degree_functions)
    test("compiler/constfold/roots_logs", /proc/cf_roots_logs)
    test("compiler/constfold/prob_endpoints", /proc/cf_prob_endpoints)
    test("compiler/constfold/rgb_channels", /proc/cf_rgb_channels)
    test("compiler/constfold/rgb_hsv", /proc/cf_rgb_hsv)
    test("compiler/constfold/rgb_non_numeric_alpha", /proc/cf_rgb_non_numeric_alpha, 2993964)
    test("compiler/constfold/number_text", /proc/cf_number_text)
    test("compiler/constfold/text_bounds", /proc/cf_text_bounds)
    test("compiler/constfold/types_paths_strings", /proc/cf_types_paths_strings)

/datum/cf_leaf
    var/cf_marker = 1

/proc/cf_sub(a, b)
    return a - b

/proc/cf_neg_add(a, b)
    return (-a) + b

/proc/cf_mod(a, b)
    return a % b

/proc/cf_pow(a, b)
    return a ** b

/proc/cf_ieee_mul(a, b)
    return a * b

/proc/cf_ieee_add(a, b)
    return a + b

/proc/cf_ieee_sub(a, b)
    return a - b

/proc/cf_bit_and(a, b)
    return a & b

/proc/cf_bit_or(a, b)
    return a | b

/proc/cf_bit_xor(a, b)
    return a ^ b

/proc/cf_bit_not(a)
    return ~a

/proc/cf_shl(a, n)
    return a << n

/proc/cf_shr(a, n)
    return a >> n

/proc/cf_round1(a)
    return round(a)

/proc/cf_round2(a, b)
    return round(a, b)

/proc/cf_abs_neg(a)
    return abs(-a)

/proc/cf_min2(a, b)
    return min(a, b)

/proc/cf_max2(a, b)
    return max(a, b)

/proc/cf_clamp3(v, lo, hi)
    return clamp(v, lo, hi)

/proc/cf_sin(x)
    return sin(x)

/proc/cf_cos(x)
    return cos(x)

/proc/cf_tan(x)
    return tan(x)

/proc/cf_arcsin(x)
    return arcsin(x)

/proc/cf_arccos(x)
    return arccos(x)

/proc/cf_sqrt(x)
    return sqrt(x)

/proc/cf_sqrt_neg(x)
    return sqrt(-x)

/proc/cf_log2(base, x)
    return log(base, x)

/proc/cf_log1(x)
    return log(x)

/proc/cf_prob(p)
    return prob(p)

/proc/cf_rgb3(r, g, b)
    return rgb(r, g, b)

/proc/cf_rgb4(r, g, b, a)
    return rgb(r, g, b, a)

/proc/cf_rgb_named3(b, r, g)
    return rgb(blue = b, red = r, green = g)

/proc/cf_rgb_named4(a, b, r, g)
    return rgb(alpha = a, blue = b, red = r, green = g)

/proc/cf_rgb_space_pos5(h, s, v, a, sp)
    return rgb(h, s, v, a, sp)

/proc/cf_rgb_space_omit(h, s, v, sp)
    return rgb(h, s, v, space = sp)

/proc/cf_rgb_hsv_named_omit(h, s, v, sp)
    return rgb(value = v, hue = h, saturation = s, space = sp)

/proc/cf_rgb_hsv_named_alpha(h, s, v, a, sp)
    return rgb(alpha = a, value = v, hue = h, saturation = s, space = sp)

/proc/cf_text2num1(s)
    return text2num(s)

/proc/cf_text2num2(s, r)
    return text2num(s, r)

/proc/cf_num2text3(n, d, r)
    return num2text(n, d, r)

/proc/cf_length(s)
    return length(s)

/proc/cf_copytext3(s, st, en)
    return copytext(s, st, en)

/proc/cf_findtext4(hay, ndl, st, en)
    return findtext(hay, ndl, st, en)

/proc/cf_uppertext(s)
    return uppertext(s)

/proc/cf_lowertext(s)
    return lowertext(s)

/proc/cf_ckey(s)
    return ckey(s)

/proc/cf_ascii2text(n)
    return ascii2text(n)

/proc/cf_text2ascii2(s, pos)
    return text2ascii(s, pos)

/proc/cf_isnum(v)
    return isnum(v)

/proc/cf_istext(v)
    return istext(v)

/proc/cf_isnull(v)
    return isnull(v)

/proc/cf_t2p(s)
    return text2path(s)

/proc/cf_t2p_concat(prefix, leaf)
    return text2path(prefix + leaf)

/proc/cf_t2p_interp(leaf)
    return text2path("/datum/[leaf]")

/proc/cf_str_cat(a, b)
    return a + b

/proc/cf_str_tab_interp(tail)
    return "A\t[tail]"

/proc/cf_null_arithmetic()
    var/lit_sub_l = null - 3
    var/lit_sub_r = 3 - null
    var/lit_neg0_add = (-0) + null
    CHECK_EQ(lit_sub_l, -3)
    CHECK_EQ(isnull(lit_sub_l), 0)
    CHECK_EQ(lit_sub_r, 3)
    CHECK_EQ(isnull(lit_sub_r), 0)
    CHECK_EQ(lit_neg0_add, 0)
    CHECK_EQ(isnull(lit_neg0_add), 0)
    CHECK_EQ(isnum(lit_neg0_add), 1)

    var/const/c_null = null
    var/const/c_three = 3
    var/const/c_neg0 = -0
    var/con_sub_l = c_null - c_three
    var/con_sub_r = c_three - c_null
    var/con_neg0_add = c_neg0 + c_null
    CHECK_EQ(con_sub_l, -3)
    CHECK_EQ(isnull(con_sub_l), 0)
    CHECK_EQ(con_sub_r, 3)
    CHECK_EQ(isnull(con_sub_r), 0)
    CHECK_EQ(con_neg0_add, 0)
    CHECK_EQ(isnull(con_neg0_add), 0)
    CHECK_EQ(isnum(con_neg0_add), 1)

    var/rt_sub_l = cf_sub(null, 3)
    var/rt_sub_l_ctrl = cf_sub(null, 2)
    var/rt_sub_l_both = cf_sub(5, 2)
    var/rt_sub_r = cf_sub(3, null)
    var/rt_sub_r_ctrl = cf_sub(-2, null)
    var/rt_neg0_add = cf_neg_add(0, null)
    var/rt_neg0_ctrl = cf_neg_add(2, null)
    var/rt_neg0_both = cf_neg_add(2, 5)
    CHECK_EQ(rt_sub_l, -3)
    CHECK_EQ(isnull(rt_sub_l), 0)
    CHECK_EQ(rt_sub_l_ctrl, -2)
    CHECK_EQ(isnull(rt_sub_l_ctrl), 0)
    CHECK_EQ(rt_sub_l_both, 3)
    CHECK_EQ(rt_sub_r, 3)
    CHECK_EQ(isnull(rt_sub_r), 0)
    CHECK_EQ(rt_sub_r_ctrl, -2)
    CHECK_EQ(isnull(rt_sub_r_ctrl), 0)
    CHECK_EQ(rt_neg0_add, 0)
    CHECK_EQ(isnull(rt_neg0_add), 0)
    CHECK_EQ(isnum(rt_neg0_add), 1)
    CHECK_EQ(rt_neg0_ctrl, -2)
    CHECK_EQ(isnull(rt_neg0_ctrl), 0)
    CHECK_EQ(rt_neg0_both, 3)

/proc/cf_remainder_power()
    var/lit_mod_neg = (-11.75) % 4.5
    var/lit_mod_pos = 11.75 % 4.5
    var/lit_pow_even = (-3) ** 4
    var/lit_pow_odd = (-3) ** 3
    CHECK_EQ(lit_mod_neg, -3)
    CHECK_EQ(lit_mod_pos, 3)
    CHECK_EQ(lit_pow_even, 81)
    CHECK_EQ(lit_pow_odd, -27)

    var/const/c_neg_num = -11.75
    var/const/c_pos_num = 11.75
    var/const/c_den = 4.5
    var/const/c_base = -3
    var/const/c_e4 = 4
    var/const/c_e3 = 3
    var/con_mod_neg = c_neg_num % c_den
    var/con_mod_pos = c_pos_num % c_den
    var/con_pow_even = c_base ** c_e4
    var/con_pow_odd = c_base ** c_e3
    CHECK_EQ(con_mod_neg, -3)
    CHECK_EQ(con_mod_pos, 3)
    CHECK_EQ(con_pow_even, 81)
    CHECK_EQ(con_pow_odd, -27)

    var/rt_mod_neg = cf_mod(-11.75, 4.5)
    var/rt_mod_pos = cf_mod(11.75, 4.5)
    var/rt_mod_den = cf_mod(-11.75, 5.9)
    var/rt_mod_both = cf_mod(13.9, 5.2)
    var/rt_pow_even = cf_pow(-3, 4)
    var/rt_pow_odd = cf_pow(-3, 3)
    var/rt_pow_base = cf_pow(-2, 4)
    var/rt_pow_both = cf_pow(-2, 3)
    CHECK_EQ(rt_mod_neg, -3)
    CHECK_EQ(rt_mod_pos, 3)
    CHECK_EQ(rt_mod_den, -1)
    CHECK_EQ(rt_mod_both, 3)
    CHECK_EQ(rt_pow_even, 81)
    CHECK_EQ(rt_pow_odd, -27)
    CHECK_EQ(rt_pow_base, 16)
    CHECK_EQ(rt_pow_both, -8)

/proc/cf_ieee_results()
    CHECK_EQ(isinf(1.#INF * -2), 1)
    CHECK_EQ((1.#INF * -2) < 0, 1)
    CHECK_EQ(isnan(1.#INF * -2), 0)
    CHECK_EQ(isnan(1.#IND + 7), 1)
    CHECK_EQ(isinf(1.#IND + 7), 0)
    CHECK_EQ(isnan(1.#INF - 1.#INF), 1)
    CHECK_EQ(isinf(1.#INF - 1.#INF), 0)
    CHECK_EQ(isinf(5 * -2), 0)
    CHECK_EQ(isnan(5 * -2), 0)
    CHECK_EQ(5 * -2, -10)

#if DM_VERSION != 516 || DM_BUILD != 1670
    var/lit_ninf = 1.#INF * -2
    var/lit_nan_add = 1.#IND + 7
    var/lit_nan_sub = 1.#INF - 1.#INF
    var/lit_fin = 5 * -2
    CHECK_EQ(isnum(lit_ninf), 1)
    CHECK_EQ(isinf(lit_ninf), 1)
    CHECK_EQ(isnan(lit_ninf), 0)
    CHECK_EQ(lit_ninf < 0, 1)
    CHECK_EQ(isnum(lit_nan_add), 1)
    CHECK_EQ(isnan(lit_nan_add), 1)
    CHECK_EQ(isinf(lit_nan_add), 0)
    CHECK_EQ(isnum(lit_nan_sub), 1)
    CHECK_EQ(isnan(lit_nan_sub), 1)
    CHECK_EQ(isinf(lit_nan_sub), 0)
    CHECK_EQ(isnum(lit_fin), 1)
    CHECK_EQ(isinf(lit_fin), 0)
    CHECK_EQ(isnan(lit_fin), 0)
    CHECK_EQ(lit_fin, -10)

    var/const/c_inf = 1.#INF
    var/const/c_ind = 1.#IND
    var/const/c_m2 = -2
    var/const/c_7 = 7
    var/const/c_fin = 5
    var/con_ninf = c_inf * c_m2
    var/con_nan_add = c_ind + c_7
    var/con_nan_sub = c_inf - c_inf
    var/con_fin = c_fin * c_m2
    CHECK_EQ(isnum(con_ninf), 1)
    CHECK_EQ(isinf(con_ninf), 1)
    CHECK_EQ(isnan(con_ninf), 0)
    CHECK_EQ(con_ninf < 0, 1)
    CHECK_EQ(isnum(con_nan_add), 1)
    CHECK_EQ(isnan(con_nan_add), 1)
    CHECK_EQ(isinf(con_nan_add), 0)
    CHECK_EQ(isnum(con_nan_sub), 1)
    CHECK_EQ(isnan(con_nan_sub), 1)
    CHECK_EQ(isinf(con_nan_sub), 0)
    CHECK_EQ(isinf(con_fin), 0)
    CHECK_EQ(isnan(con_fin), 0)
    CHECK_EQ(con_fin, -10)

    var/rt_ninf = cf_ieee_mul(1.#INF, -2)
    var/rt_pinf = cf_ieee_mul(1.#INF, 2)
    var/rt_fin_mul = cf_ieee_mul(5, -2)
    var/rt_fin_mul2 = cf_ieee_mul(5, 3)
    var/rt_nan_add = cf_ieee_add(1.#IND, 7)
    var/rt_fin_add = cf_ieee_add(3, 7)
    var/rt_nan_sub = cf_ieee_sub(1.#INF, 1.#INF)
    var/rt_fin_sub = cf_ieee_sub(9, 4)
    CHECK_EQ(isnum(rt_ninf), 1)
    CHECK_EQ(isinf(rt_ninf), 1)
    CHECK_EQ(isnan(rt_ninf), 0)
    CHECK_EQ(rt_ninf < 0, 1)
    CHECK_EQ(isinf(rt_pinf), 1)
    CHECK_EQ(rt_pinf > 0, 1)
    CHECK_EQ(isinf(rt_fin_mul), 0)
    CHECK_EQ(isnan(rt_fin_mul), 0)
    CHECK_EQ(rt_fin_mul, -10)
    CHECK_EQ(isinf(rt_fin_mul2), 0)
    CHECK_EQ(rt_fin_mul2, 15)
    CHECK_EQ(isnum(rt_nan_add), 1)
    CHECK_EQ(isnan(rt_nan_add), 1)
    CHECK_EQ(isinf(rt_nan_add), 0)
    CHECK_EQ(isnan(rt_fin_add), 0)
    CHECK_EQ(isinf(rt_fin_add), 0)
    CHECK_EQ(rt_fin_add, 10)
    CHECK_EQ(isnum(rt_nan_sub), 1)
    CHECK_EQ(isnan(rt_nan_sub), 1)
    CHECK_EQ(isinf(rt_nan_sub), 0)
    CHECK_EQ(isnan(rt_fin_sub), 0)
    CHECK_EQ(isinf(rt_fin_sub), 0)
    CHECK_EQ(rt_fin_sub, 5)
#endif

/proc/cf_mask_complement()
    var/lit_and = 0x800005 & 3
    var/lit_or = 0x800005 | 3
    var/lit_xor = 0x800005 ^ 3
    var/lit_not = ~0x800005
    var/lit_and_null = 0x800005 & null
    var/lit_or_null = 0x800005 | null
    var/lit_xor_null = 0x800005 ^ null
    CHECK_EQ(lit_and, 1)
    CHECK_EQ(lit_or, 0x800007)
    CHECK_EQ(lit_xor, 0x800006)
    CHECK_EQ(lit_not, 0x7ffffa)
    CHECK_EQ(lit_and_null, 0)
    CHECK_EQ(isnull(lit_and_null), 0)
    CHECK_EQ(lit_or_null, 0x800005)
    CHECK_EQ(lit_xor_null, 0x800005)

    var/const/c_x = 0x800005
    var/const/c_m = 3
    var/const/c_null = null
    var/con_and = c_x & c_m
    var/con_or = c_x | c_m
    var/con_xor = c_x ^ c_m
    var/con_not = ~c_x
    var/con_and_null = c_x & c_null
    var/con_or_null = c_x | c_null
    var/con_xor_null = c_x ^ c_null
    CHECK_EQ(con_and, 1)
    CHECK_EQ(con_or, 0x800007)
    CHECK_EQ(con_xor, 0x800006)
    CHECK_EQ(con_not, 0x7ffffa)
    CHECK_EQ(con_and_null, 0)
    CHECK_EQ(isnull(con_and_null), 0)
    CHECK_EQ(con_or_null, 0x800005)
    CHECK_EQ(con_xor_null, 0x800005)

    var/rt_and = cf_bit_and(0x800005, 3)
    var/rt_and_m = cf_bit_and(0x800005, 6)
    var/rt_and_x = cf_bit_and(0x800003, 3)
    var/rt_and_both = cf_bit_and(0x80000c, 6)
    var/rt_or = cf_bit_or(0x800005, 3)
    var/rt_or_m = cf_bit_or(0x800005, 8)
    var/rt_or_both = cf_bit_or(0x400004, 2)
    var/rt_xor = cf_bit_xor(0x800005, 3)
    var/rt_xor_m = cf_bit_xor(0x800005, 7)
    var/rt_xor_both = cf_bit_xor(0x400002, 6)
    var/rt_not = cf_bit_not(0x800005)
    var/rt_not_ctrl = cf_bit_not(0x000005)
    var/rt_and_null = cf_bit_and(0x800005, null)
    var/rt_or_null = cf_bit_or(0x800005, null)
    var/rt_or_null_ctrl = cf_bit_or(0x400003, null)
    var/rt_xor_null = cf_bit_xor(0x800005, null)
    var/rt_xor_null_ctrl = cf_bit_xor(0x400003, null)
    CHECK_EQ(rt_and, 1)
    CHECK_EQ(rt_and_m, 4)
    CHECK_EQ(rt_and_x, 3)
    CHECK_EQ(rt_and_both, 4)
    CHECK_EQ(rt_or, 0x800007)
    CHECK_EQ(rt_or_m, 0x80000d)
    CHECK_EQ(rt_or_both, 0x400006)
    CHECK_EQ(rt_xor, 0x800006)
    CHECK_EQ(rt_xor_m, 0x800002)
    CHECK_EQ(rt_xor_both, 0x400004)
    CHECK_EQ(rt_not, 0x7ffffa)
    CHECK_EQ(rt_not_ctrl, 0xfffffa)
    CHECK_EQ(rt_and_null, 0)
    CHECK_EQ(isnull(rt_and_null), 0)
    CHECK_EQ(rt_or_null, 0x800005)
    CHECK_EQ(rt_or_null_ctrl, 0x400003)
    CHECK_EQ(rt_xor_null, 0x800005)
    CHECK_EQ(rt_xor_null_ctrl, 0x400003)

/proc/cf_wide_shifts()
    var/lit_shl_31 = 1 << 31
    var/lit_shl_32 = 1 << 32
    var/lit_shl_33 = 1 << 33
    var/lit_shl_null = 1 << null
    var/lit_shl_1 = 1 << 1
    var/lit_shr_31 = 0x800001 >> 31
    var/lit_shr_32 = 0x800001 >> 32
    var/lit_shr_33 = 0x800001 >> 33
    var/lit_shr_null = 0x800001 >> null
    var/lit_shr_1 = 0x800001 >> 1
    CHECK_EQ(lit_shl_31, 0)
    CHECK_EQ(lit_shl_32, 0)
    CHECK_EQ(lit_shl_33, 0)
    CHECK_EQ(lit_shl_null, 1)
    CHECK_EQ(isnull(lit_shl_null), 0)
    CHECK_EQ(lit_shl_1, 2)
    CHECK_EQ(lit_shr_31, 0)
    CHECK_EQ(lit_shr_32, 0)
    CHECK_EQ(lit_shr_33, 0)
    CHECK_EQ(lit_shr_null, 0x800001)
    CHECK_EQ(isnull(lit_shr_null), 0)
    CHECK_EQ(lit_shr_1, 0x400000)

    var/const/c_one = 1
    var/const/c_hi = 0x800001
    var/const/c_31 = 31
    var/const/c_32 = 32
    var/const/c_33 = 33
    var/const/c_null = null
    var/con_shl_31 = c_one << c_31
    var/con_shl_32 = c_one << c_32
    var/con_shl_33 = c_one << c_33
    var/con_shl_null = c_one << c_null
    var/con_shl_1 = c_one << c_one
    var/con_shr_31 = c_hi >> c_31
    var/con_shr_32 = c_hi >> c_32
    var/con_shr_33 = c_hi >> c_33
    var/con_shr_null = c_hi >> c_null
    var/con_shr_1 = c_hi >> c_one
    CHECK_EQ(con_shl_31, 0)
    CHECK_EQ(con_shl_32, 0)
    CHECK_EQ(con_shl_33, 0)
    CHECK_EQ(con_shl_null, 1)
    CHECK_EQ(isnull(con_shl_null), 0)
    CHECK_EQ(con_shl_1, 2)
    CHECK_EQ(con_shr_31, 0)
    CHECK_EQ(con_shr_32, 0)
    CHECK_EQ(con_shr_33, 0)
    CHECK_EQ(con_shr_null, 0x800001)
    CHECK_EQ(isnull(con_shr_null), 0)
    CHECK_EQ(con_shr_1, 0x400000)

    var/rt_shl_31 = cf_shl(1, 31)
    var/rt_shl_32 = cf_shl(1, 32)
    var/rt_shl_33 = cf_shl(1, 33)
    var/rt_shl_null = cf_shl(1, null)
    var/rt_shl_1 = cf_shl(1, 1)
    var/rt_shl_a = cf_shl(3, 1)
    var/rt_shl_n = cf_shl(1, 2)
    var/rt_shl_both = cf_shl(3, 2)
    var/rt_shr_31 = cf_shr(0x800001, 31)
    var/rt_shr_32 = cf_shr(0x800001, 32)
    var/rt_shr_33 = cf_shr(0x800001, 33)
    var/rt_shr_null = cf_shr(0x800001, null)
    var/rt_shr_1 = cf_shr(0x800001, 1)
    var/rt_shr_n = cf_shr(0x800001, 2)
    var/rt_shr_a = cf_shr(0x400004, 1)
    var/rt_shr_both = cf_shr(0x400004, 2)
    CHECK_EQ(rt_shl_31, 0)
    CHECK_EQ(rt_shl_32, 0)
    CHECK_EQ(rt_shl_33, 0)
    CHECK_EQ(rt_shl_null, 1)
    CHECK_EQ(isnull(rt_shl_null), 0)
    CHECK_EQ(rt_shl_1, 2)
    CHECK_EQ(rt_shl_a, 6)
    CHECK_EQ(rt_shl_n, 4)
    CHECK_EQ(rt_shl_both, 12)
    CHECK_EQ(rt_shr_31, 0)
    CHECK_EQ(rt_shr_32, 0)
    CHECK_EQ(rt_shr_33, 0)
    CHECK_EQ(rt_shr_null, 0x800001)
    CHECK_EQ(isnull(rt_shr_null), 0)
    CHECK_EQ(rt_shr_1, 0x400000)
    CHECK_EQ(rt_shr_n, 0x200000)
    CHECK_EQ(rt_shr_a, 0x200002)
    CHECK_EQ(rt_shr_both, 0x100001)

/proc/cf_round_range()
    var/lit_r1 = round(-1.25)
    var/lit_r2 = round(-1.25, 0.5)
    var/lit_abs0 = abs(-0)
    var/lit_min = min(null, -4)
    var/lit_max = max(null, 4)
    var/lit_cl_null = clamp(null, 2, 5)
    var/lit_cl_at5 = clamp(5, 2, 5)
    var/lit_cl_hi = clamp(8, 2, 5)
    CHECK_EQ(lit_r1, -2)
    CHECK_EQ(lit_r2, -1)
    CHECK_EQ(lit_abs0, 0)
    CHECK_EQ(isnum(lit_abs0), 1)
    CHECK_EQ(isnull(lit_abs0), 0)
    CHECK_EQ(lit_min, -4)
    CHECK_EQ(lit_max, 4)
    CHECK_EQ(lit_cl_null, 2)
    CHECK_EQ(lit_cl_at5, 5)
    CHECK_EQ(lit_cl_hi, 5)

    var/const/c_val = -1.25
    var/const/c_step = 0.5
    var/const/c_neg0 = -0
    var/const/c_null = null
    var/const/c_m4 = -4
    var/const/c_4 = 4
    var/const/c_lo = 2
    var/const/c_hi = 5
    var/const/c_above = 8
    var/con_r1 = round(c_val)
    var/con_r2 = round(c_val, c_step)
    var/con_abs0 = abs(c_neg0)
    var/con_min = min(c_null, c_m4)
    var/con_max = max(c_null, c_4)
    var/con_cl_null = clamp(c_null, c_lo, c_hi)
    var/con_cl_at5 = clamp(c_hi, c_lo, c_hi)
    var/con_cl_hi = clamp(c_above, c_lo, c_hi)
    CHECK_EQ(con_r1, -2)
    CHECK_EQ(con_r2, -1)
    CHECK_EQ(con_abs0, 0)
    CHECK_EQ(isnum(con_abs0), 1)
    CHECK_EQ(isnull(con_abs0), 0)
    CHECK_EQ(con_min, -4)
    CHECK_EQ(con_max, 4)
    CHECK_EQ(con_cl_null, 2)
    CHECK_EQ(con_cl_at5, 5)
    CHECK_EQ(con_cl_hi, 5)

    var/rt_r1 = cf_round1(-1.25)
    var/rt_r1_ctrl = cf_round1(1.75)
    var/rt_r2 = cf_round2(-1.25, 0.5)
    var/rt_r2_b = cf_round2(-1.25, 0.25)
    var/rt_r2_a = cf_round2(1.25, 0.5)
    var/rt_r2_both = cf_round2(1.6, 0.25)
    var/rt_abs0 = cf_abs_neg(0)
    var/rt_abs_ctrl = cf_abs_neg(3.5)
    var/rt_min = cf_min2(null, -4)
    var/rt_min_b = cf_min2(null, -9)
    var/rt_min_a = cf_min2(-7, -4)
    var/rt_min_both = cf_min2(3, -1)
    var/rt_max = cf_max2(null, 4)
    var/rt_max_b = cf_max2(null, 9)
    var/rt_max_a = cf_max2(7, 4)
    var/rt_max_both = cf_max2(-3, 2)
    var/rt_cl_null = cf_clamp3(null, 2, 5)
    var/rt_cl_at5 = cf_clamp3(5, 2, 5)
    var/rt_cl_hi = cf_clamp3(8, 2, 5)
    var/rt_cl_mid = cf_clamp3(3, 2, 5)
    var/rt_cl_lo = cf_clamp3(null, 1, 5)
    var/rt_cl_all = cf_clamp3(10, 1, 6)
    CHECK_EQ(rt_r1, -2)
    CHECK_EQ(rt_r1_ctrl, 1)
    CHECK_EQ(rt_r2, -1)
    CHECK_EQ(rt_r2_b, -1.25)
    CHECK_EQ(rt_r2_a, 1.5)
    CHECK_EQ(rt_r2_both, 1.5)
    CHECK_EQ(rt_abs0, 0)
    CHECK_EQ(isnum(rt_abs0), 1)
    CHECK_EQ(isnull(rt_abs0), 0)
    CHECK_EQ(rt_abs_ctrl, 3.5)
    CHECK_EQ(rt_min, -4)
    CHECK_EQ(rt_min_b, -9)
    CHECK_EQ(rt_min_a, -7)
    CHECK_EQ(rt_min_both, -1)
    CHECK_EQ(rt_max, 4)
    CHECK_EQ(rt_max_b, 9)
    CHECK_EQ(rt_max_a, 7)
    CHECK_EQ(rt_max_both, 2)
    CHECK_EQ(rt_cl_null, 2)
    CHECK_EQ(rt_cl_at5, 5)
    CHECK_EQ(rt_cl_hi, 5)
    CHECK_EQ(rt_cl_mid, 3)
    CHECK_EQ(rt_cl_lo, 1)
    CHECK_EQ(rt_cl_all, 6)

/proc/cf_degree_functions()
    var/const/tol = 0.0001
    var/const/c_m30 = -30
    var/const/c_120 = 120
    var/const/c_m45 = -45
    var/const/c_1 = 1
    var/const/c_m1 = -1

    var/lit_sin = sin(-30)
    var/con_sin = sin(c_m30)
    var/rt_sin = cf_sin(-30)
    var/rt_sin_ctrl = cf_sin(30)
    CHECK_EQ(isnum(lit_sin), 1)
    CHECK_EQ(abs(lit_sin - (-0.5)) <= tol, 1)
    CHECK_EQ(isnum(con_sin), 1)
    CHECK_EQ(abs(con_sin - (-0.5)) <= tol, 1)
    CHECK_EQ(isnum(rt_sin), 1)
    CHECK_EQ(abs(rt_sin - (-0.5)) <= tol, 1)
    CHECK_EQ(abs(lit_sin - con_sin) <= tol, 1)
    CHECK_EQ(abs(lit_sin - rt_sin) <= tol, 1)
    CHECK_EQ(abs(con_sin - rt_sin) <= tol, 1)
    CHECK_EQ(isnum(rt_sin_ctrl), 1)
    CHECK_EQ(abs(rt_sin_ctrl - 0.5) <= tol, 1)

    var/lit_cos = cos(120)
    var/con_cos = cos(c_120)
    var/rt_cos = cf_cos(120)
    var/rt_cos_ctrl = cf_cos(60)
    CHECK_EQ(isnum(lit_cos), 1)
    CHECK_EQ(abs(lit_cos - (-0.5)) <= tol, 1)
    CHECK_EQ(isnum(con_cos), 1)
    CHECK_EQ(abs(con_cos - (-0.5)) <= tol, 1)
    CHECK_EQ(isnum(rt_cos), 1)
    CHECK_EQ(abs(rt_cos - (-0.5)) <= tol, 1)
    CHECK_EQ(abs(lit_cos - con_cos) <= tol, 1)
    CHECK_EQ(abs(lit_cos - rt_cos) <= tol, 1)
    CHECK_EQ(abs(con_cos - rt_cos) <= tol, 1)
    CHECK_EQ(isnum(rt_cos_ctrl), 1)
    CHECK_EQ(abs(rt_cos_ctrl - 0.5) <= tol, 1)

    var/lit_tan = tan(-45)
    var/con_tan = tan(c_m45)
    var/rt_tan = cf_tan(-45)
    var/rt_tan_ctrl = cf_tan(45)
    CHECK_EQ(isnum(lit_tan), 1)
    CHECK_EQ(abs(lit_tan - (-1)) <= tol, 1)
    CHECK_EQ(isnum(con_tan), 1)
    CHECK_EQ(abs(con_tan - (-1)) <= tol, 1)
    CHECK_EQ(isnum(rt_tan), 1)
    CHECK_EQ(abs(rt_tan - (-1)) <= tol, 1)
    CHECK_EQ(abs(lit_tan - con_tan) <= tol, 1)
    CHECK_EQ(abs(lit_tan - rt_tan) <= tol, 1)
    CHECK_EQ(abs(con_tan - rt_tan) <= tol, 1)
    CHECK_EQ(isnum(rt_tan_ctrl), 1)
    CHECK_EQ(abs(rt_tan_ctrl - 1) <= tol, 1)

    var/lit_asin = arcsin(1)
    var/con_asin = arcsin(c_1)
    var/rt_asin = cf_arcsin(1)
    var/rt_asin_ctrl = cf_arcsin(-1)
    CHECK_EQ(isnum(lit_asin), 1)
    CHECK_EQ(abs(lit_asin - 90) <= tol, 1)
    CHECK_EQ(isnum(con_asin), 1)
    CHECK_EQ(abs(con_asin - 90) <= tol, 1)
    CHECK_EQ(isnum(rt_asin), 1)
    CHECK_EQ(abs(rt_asin - 90) <= tol, 1)
    CHECK_EQ(abs(lit_asin - con_asin) <= tol, 1)
    CHECK_EQ(abs(lit_asin - rt_asin) <= tol, 1)
    CHECK_EQ(abs(con_asin - rt_asin) <= tol, 1)
    CHECK_EQ(isnum(rt_asin_ctrl), 1)
    CHECK_EQ(abs(rt_asin_ctrl - (-90)) <= tol, 1)

    var/lit_acos = arccos(-1)
    var/con_acos = arccos(c_m1)
    var/rt_acos = cf_arccos(-1)
    var/rt_acos_ctrl = cf_arccos(1)
    CHECK_EQ(isnum(lit_acos), 1)
    CHECK_EQ(abs(lit_acos - 180) <= tol, 1)
    CHECK_EQ(isnum(con_acos), 1)
    CHECK_EQ(abs(con_acos - 180) <= tol, 1)
    CHECK_EQ(isnum(rt_acos), 1)
    CHECK_EQ(abs(rt_acos - 180) <= tol, 1)
    CHECK_EQ(abs(lit_acos - con_acos) <= tol, 1)
    CHECK_EQ(abs(lit_acos - rt_acos) <= tol, 1)
    CHECK_EQ(abs(con_acos - rt_acos) <= tol, 1)
    CHECK_EQ(isnum(rt_acos_ctrl), 1)
    CHECK_EQ(abs(rt_acos_ctrl - 0) <= tol, 1)

/proc/cf_roots_logs()
    var/const/tol = 0.00001
    var/const/c_sq = 2.25
    var/const/c_neg0 = -0
    var/const/c_b4 = 4
    var/const/c_half = 0.5
    var/const/c_16 = 16
    var/const/c_1 = 1

    var/lit_sq = sqrt(2.25)
    var/con_sq = sqrt(c_sq)
    var/rt_sq = cf_sqrt(2.25)
    var/rt_sq_ctrl = cf_sqrt(6.25)
    CHECK_EQ(isnum(lit_sq), 1)
    CHECK_EQ(abs(lit_sq - 1.5) <= tol, 1)
    CHECK_EQ(isnum(con_sq), 1)
    CHECK_EQ(abs(con_sq - 1.5) <= tol, 1)
    CHECK_EQ(isnum(rt_sq), 1)
    CHECK_EQ(abs(rt_sq - 1.5) <= tol, 1)
    CHECK_EQ(abs(lit_sq - con_sq) <= tol, 1)
    CHECK_EQ(abs(lit_sq - rt_sq) <= tol, 1)
    CHECK_EQ(abs(con_sq - rt_sq) <= tol, 1)
    CHECK_EQ(isnum(rt_sq_ctrl), 1)
    CHECK_EQ(abs(rt_sq_ctrl - 2.5) <= tol, 1)

    var/lit_sq0 = sqrt(-0)
    var/con_sq0 = sqrt(c_neg0)
    var/rt_sq0 = cf_sqrt_neg(0)
    var/rt_sq0_ctrl = cf_sqrt_neg(-9)
    CHECK_EQ(isnum(lit_sq0), 1)
    CHECK_EQ(isnull(lit_sq0), 0)
    CHECK_EQ(lit_sq0, 0)
    CHECK_EQ(isnum(con_sq0), 1)
    CHECK_EQ(isnull(con_sq0), 0)
    CHECK_EQ(con_sq0, 0)
    CHECK_EQ(isnum(rt_sq0), 1)
    CHECK_EQ(isnull(rt_sq0), 0)
    CHECK_EQ(rt_sq0, 0)
    CHECK_EQ(isnum(rt_sq0_ctrl), 1)
    CHECK_EQ(abs(rt_sq0_ctrl - 3) <= tol, 1)

    var/lit_log_half = log(4, 0.5)
    var/con_log_half = log(c_b4, c_half)
    var/rt_log_half = cf_log2(4, 0.5)
    var/rt_log_b = cf_log2(2, 0.5)
    var/rt_log_both = cf_log2(2, 8)
    CHECK_EQ(isnum(lit_log_half), 1)
    CHECK_EQ(abs(lit_log_half - (-0.5)) <= tol, 1)
    CHECK_EQ(isnum(con_log_half), 1)
    CHECK_EQ(abs(con_log_half - (-0.5)) <= tol, 1)
    CHECK_EQ(isnum(rt_log_half), 1)
    CHECK_EQ(abs(rt_log_half - (-0.5)) <= tol, 1)
    CHECK_EQ(abs(lit_log_half - con_log_half) <= tol, 1)
    CHECK_EQ(abs(lit_log_half - rt_log_half) <= tol, 1)
    CHECK_EQ(abs(con_log_half - rt_log_half) <= tol, 1)
    CHECK_EQ(abs(rt_log_b - (-1)) <= tol, 1)
    CHECK_EQ(abs(rt_log_both - 3) <= tol, 1)

    var/lit_log16 = log(4, 16)
    var/con_log16 = log(c_b4, c_16)
    var/rt_log16 = cf_log2(4, 16)
    CHECK_EQ(isnum(lit_log16), 1)
    CHECK_EQ(abs(lit_log16 - 2) <= tol, 1)
    CHECK_EQ(isnum(con_log16), 1)
    CHECK_EQ(abs(con_log16 - 2) <= tol, 1)
    CHECK_EQ(isnum(rt_log16), 1)
    CHECK_EQ(abs(rt_log16 - 2) <= tol, 1)
    CHECK_EQ(abs(lit_log16 - con_log16) <= tol, 1)
    CHECK_EQ(abs(lit_log16 - rt_log16) <= tol, 1)
    CHECK_EQ(abs(con_log16 - rt_log16) <= tol, 1)

    var/lit_ln1 = log(1)
    var/con_ln1 = log(c_1)
    var/rt_ln1 = cf_log1(1)
    var/rt_ln10 = cf_log1(10)
    CHECK_EQ(isnum(lit_ln1), 1)
    CHECK_EQ(abs(lit_ln1 - 0) <= tol, 1)
    CHECK_EQ(isnum(con_ln1), 1)
    CHECK_EQ(abs(con_ln1 - 0) <= tol, 1)
    CHECK_EQ(isnum(rt_ln1), 1)
    CHECK_EQ(abs(rt_ln1 - 0) <= tol, 1)
    CHECK_EQ(abs(lit_ln1 - con_ln1) <= tol, 1)
    CHECK_EQ(abs(lit_ln1 - rt_ln1) <= tol, 1)
    CHECK_EQ(abs(con_ln1 - rt_ln1) <= tol, 1)
    CHECK_EQ(isnum(rt_ln10), 1)
    CHECK_EQ(abs(rt_ln10 - 2.302585) <= tol, 1)

/proc/cf_prob_endpoints()
    var/lit_p0 = prob(0)
    var/lit_p100 = prob(100)
    CHECK_EQ(isnum(lit_p0), 1)
    CHECK_EQ(lit_p0, 0)
    CHECK_EQ(isnum(lit_p100), 1)
    CHECK_EQ(lit_p100, 1)

    var/const/c_p0 = 0
    var/const/c_p100 = 100
    var/con_p0 = prob(c_p0)
    var/con_p100 = prob(c_p100)
    CHECK_EQ(isnum(con_p0), 1)
    CHECK_EQ(con_p0, 0)
    CHECK_EQ(isnum(con_p100), 1)
    CHECK_EQ(con_p100, 1)

    var/rt_p0 = cf_prob(0)
    var/rt_p100 = cf_prob(100)
    CHECK_EQ(isnum(rt_p0), 1)
    CHECK_EQ(rt_p0, 0)
    CHECK_EQ(isnum(rt_p100), 1)
    CHECK_EQ(rt_p100, 1)

/proc/cf_rgb_channels()
    var/const/c_r = 1
    var/const/c_g = 2
    var/const/c_b = 3
    var/const/c_a0 = 0
    var/const/c_a128 = 128
    var/const/c_alo = -1
    var/const/c_ahi = 256

    var/lit_p3 = rgb(1, 2, 3)
    var/con_p3 = rgb(c_r, c_g, c_b)
    var/rt_p3 = cf_rgb3(1, 2, 3)
    var/rt_p3_r = cf_rgb3(16, 2, 3)
    var/rt_p3_g = cf_rgb3(1, 32, 3)
    var/rt_p3_b = cf_rgb3(1, 2, 48)
    var/rt_p3_all = cf_rgb3(16, 32, 48)
    CHECK_EQ(lit_p3, "#010203")
    CHECK_EQ(con_p3, "#010203")
    CHECK_EQ(rt_p3, "#010203")
    CHECK_EQ(rt_p3_r, "#100203")
    CHECK_EQ(rt_p3_g, "#012003")
    CHECK_EQ(rt_p3_b, "#010230")
    CHECK_EQ(rt_p3_all, "#102030")

    var/lit_n3 = rgb(blue = 3, red = 1, green = 2)
    var/con_n3 = rgb(blue = c_b, red = c_r, green = c_g)
    var/rt_n3 = cf_rgb_named3(3, 1, 2)
    var/rt_n3_all = cf_rgb_named3(48, 16, 32)
    CHECK_EQ(lit_n3, "#010203")
    CHECK_EQ(con_n3, "#010203")
    CHECK_EQ(rt_n3, "#010203")
    CHECK_EQ(rt_n3_all, "#102030")

    var/lit_p4_0 = rgb(1, 2, 3, 0)
    var/con_p4_0 = rgb(c_r, c_g, c_b, c_a0)
    var/rt_p4_0 = cf_rgb4(1, 2, 3, 0)
    var/lit_p4_128 = rgb(1, 2, 3, 128)
    var/con_p4_128 = rgb(c_r, c_g, c_b, c_a128)
    var/rt_p4_128 = cf_rgb4(1, 2, 3, 128)
    var/rt_p4_all = cf_rgb4(16, 32, 48, 64)
    CHECK_EQ(lit_p4_0, "#01020300")
    CHECK_EQ(con_p4_0, "#01020300")
    CHECK_EQ(rt_p4_0, "#01020300")
    CHECK_EQ(lit_p4_128, "#01020380")
    CHECK_EQ(con_p4_128, "#01020380")
    CHECK_EQ(rt_p4_128, "#01020380")
    CHECK_EQ(rt_p4_all, "#10203040")

    var/lit_n4_0 = rgb(alpha = 0, blue = 3, red = 1, green = 2)
    var/con_n4_0 = rgb(alpha = c_a0, blue = c_b, red = c_r, green = c_g)
    var/rt_n4_0 = cf_rgb_named4(0, 3, 1, 2)
    var/lit_n4_128 = rgb(alpha = 128, blue = 3, red = 1, green = 2)
    var/con_n4_128 = rgb(alpha = c_a128, blue = c_b, red = c_r, green = c_g)
    var/rt_n4_128 = cf_rgb_named4(128, 3, 1, 2)
    var/rt_n4_all = cf_rgb_named4(64, 48, 16, 32)
    CHECK_EQ(lit_n4_0, "#01020300")
    CHECK_EQ(con_n4_0, "#01020300")
    CHECK_EQ(rt_n4_0, "#01020300")
    CHECK_EQ(lit_n4_128, "#01020380")
    CHECK_EQ(con_n4_128, "#01020380")
    CHECK_EQ(rt_n4_128, "#01020380")
    CHECK_EQ(rt_n4_all, "#10203040")

    var/lit_p4_lo = rgb(1, 2, 3, -1)
    var/con_p4_lo = rgb(c_r, c_g, c_b, c_alo)
    var/rt_p4_lo = cf_rgb4(1, 2, 3, -1)
    var/lit_p4_hi = rgb(1, 2, 3, 256)
    var/con_p4_hi = rgb(c_r, c_g, c_b, c_ahi)
    var/rt_p4_hi = cf_rgb4(1, 2, 3, 256)
    var/lit_n4_lo = rgb(alpha = -1, blue = 3, red = 1, green = 2)
    var/con_n4_lo = rgb(alpha = c_alo, blue = c_b, red = c_r, green = c_g)
    var/rt_n4_lo = cf_rgb_named4(-1, 3, 1, 2)
    var/lit_n4_hi = rgb(alpha = 256, blue = 3, red = 1, green = 2)
    var/con_n4_hi = rgb(alpha = c_ahi, blue = c_b, red = c_r, green = c_g)
    var/rt_n4_hi = cf_rgb_named4(256, 3, 1, 2)
    CHECK_EQ(lit_p4_lo, "#01020300")
    CHECK_EQ(con_p4_lo, "#01020300")
    CHECK_EQ(rt_p4_lo, "#01020300")
    CHECK_EQ(lit_p4_hi, "#010203ff")
    CHECK_EQ(con_p4_hi, "#010203ff")
    CHECK_EQ(rt_p4_hi, "#010203ff")
    CHECK_EQ(lit_n4_lo, "#01020300")
    CHECK_EQ(con_n4_lo, "#01020300")
    CHECK_EQ(rt_n4_lo, "#01020300")
    CHECK_EQ(lit_n4_hi, "#010203ff")
    CHECK_EQ(con_n4_hi, "#010203ff")
    CHECK_EQ(rt_n4_hi, "#010203ff")

/proc/cf_rgb_hsv()
    var/const/c_h = 180
    var/const/c_s = 100
    var/const/c_v = 100
    var/const/c_null = null
    var/const/c_a0 = 0
    var/const/c_sp = COLORSPACE_HSV

    var/lit_pos5_null = rgb(180, 100, 100, null, COLORSPACE_HSV)
    var/con_pos5_null = rgb(c_h, c_s, c_v, c_null, c_sp)
    var/rt_pos5_null = cf_rgb_space_pos5(180, 100, 100, null, COLORSPACE_HSV)
    var/rt_pos5_mag = cf_rgb_space_pos5(300, 100, 100, null, COLORSPACE_HSV)
    CHECK_EQ(lit_pos5_null, "#00ffff")
    CHECK_EQ(con_pos5_null, "#00ffff")
    CHECK_EQ(rt_pos5_null, "#00ffff")
    CHECK_EQ(rt_pos5_mag, "#ff00ff")

    var/lit_omit = rgb(180, 100, 100, space = COLORSPACE_HSV)
    var/con_omit = rgb(c_h, c_s, c_v, space = c_sp)
    var/rt_omit = cf_rgb_space_omit(180, 100, 100, COLORSPACE_HSV)
    var/rt_omit_mag = cf_rgb_space_omit(300, 100, 100, COLORSPACE_HSV)
    var/rt_omit_white = cf_rgb_space_omit(300, 0, 100, COLORSPACE_HSV)
    CHECK_EQ(lit_omit, "#00ffff")
    CHECK_EQ(con_omit, "#00ffff")
    CHECK_EQ(rt_omit, "#00ffff")
    CHECK_EQ(rt_omit_mag, "#ff00ff")
    CHECK_EQ(rt_omit_white, "#ffffff")

    var/lit_named_omit = rgb(value = 100, hue = 180, saturation = 100, space = COLORSPACE_HSV)
    var/con_named_omit = rgb(value = c_v, hue = c_h, saturation = c_s, space = c_sp)
    var/rt_named_omit = cf_rgb_hsv_named_omit(180, 100, 100, COLORSPACE_HSV)
    var/rt_named_omit_mag = cf_rgb_hsv_named_omit(300, 100, 100, COLORSPACE_HSV)
    CHECK_EQ(lit_named_omit, "#00ffff")
    CHECK_EQ(con_named_omit, "#00ffff")
    CHECK_EQ(rt_named_omit, "#00ffff")
    CHECK_EQ(rt_named_omit_mag, "#ff00ff")

    var/lit_named_null = rgb(alpha = null, value = 100, hue = 180, saturation = 100, space = COLORSPACE_HSV)
    var/con_named_null = rgb(alpha = c_null, value = c_v, hue = c_h, saturation = c_s, space = c_sp)
    var/rt_named_null = cf_rgb_hsv_named_alpha(180, 100, 100, null, COLORSPACE_HSV)
    var/rt_named_null_mag = cf_rgb_hsv_named_alpha(300, 100, 100, null, COLORSPACE_HSV)
    CHECK_EQ(lit_named_null, "#00ffff")
    CHECK_EQ(con_named_null, "#00ffff")
    CHECK_EQ(rt_named_null, "#00ffff")
    CHECK_EQ(rt_named_null_mag, "#ff00ff")

    var/lit_pos5_a0 = rgb(180, 100, 100, 0, COLORSPACE_HSV)
    var/con_pos5_a0 = rgb(c_h, c_s, c_v, c_a0, c_sp)
    var/rt_pos5_a0 = cf_rgb_space_pos5(180, 100, 100, 0, COLORSPACE_HSV)
    var/rt_pos5_mag_a0 = cf_rgb_space_pos5(300, 100, 100, 0, COLORSPACE_HSV)
    CHECK_EQ(lit_pos5_a0, "#00ffff00")
    CHECK_EQ(con_pos5_a0, "#00ffff00")
    CHECK_EQ(rt_pos5_a0, "#00ffff00")
    CHECK_EQ(rt_pos5_mag_a0, "#ff00ff00")

    var/lit_named_a0 = rgb(alpha = 0, value = 100, hue = 180, saturation = 100, space = COLORSPACE_HSV)
    var/con_named_a0 = rgb(alpha = c_a0, value = c_v, hue = c_h, saturation = c_s, space = c_sp)
    var/rt_named_a0 = cf_rgb_hsv_named_alpha(180, 100, 100, 0, COLORSPACE_HSV)
    var/rt_named_mag_a0 = cf_rgb_hsv_named_alpha(300, 100, 100, 0, COLORSPACE_HSV)
    var/rt_named_blue_a128 = cf_rgb_hsv_named_alpha(240, 100, 100, 128, COLORSPACE_HSV)
    CHECK_EQ(lit_named_a0, "#00ffff00")
    CHECK_EQ(con_named_a0, "#00ffff00")
    CHECK_EQ(rt_named_a0, "#00ffff00")
    CHECK_EQ(rt_named_mag_a0, "#ff00ff00")
    CHECK_EQ(rt_named_blue_a128, "#0000ff80")

/proc/cf_rgb_non_numeric_alpha()
    var/const/c_str = "64"
    var/const/c_empty = ""
    var/const/c_path = /obj
    var/const/c_zero = 0

    var/lit_str = rgb(255, 0, 128, "64")
    var/con_str = rgb(255, 0, 128, c_str)
    var/rt_str = cf_rgb4(255, 0, 128, "64")
    CHECK_EQ(lit_str, "#ff0080")
    CHECK_EQ(con_str, "#ff0080")
    CHECK_EQ(rt_str, "#ff0080")

    var/lit_named_str = rgb(255, 0, 128, alpha = "64")
    var/con_named_str = rgb(255, 0, 128, alpha = c_str)
    var/rt_named_str = cf_rgb_named4("64", 128, 255, 0)
    CHECK_EQ(lit_named_str, "#ff0080")
    CHECK_EQ(con_named_str, "#ff0080")
    CHECK_EQ(rt_named_str, "#ff0080")

    var/lit_empty = rgb(255, 0, 128, "")
    var/con_empty = rgb(255, 0, 128, c_empty)
    var/rt_empty = cf_rgb4(255, 0, 128, "")
    CHECK_EQ(lit_empty, "#ff0080")
    CHECK_EQ(con_empty, "#ff0080")
    CHECK_EQ(rt_empty, "#ff0080")

    var/lit_path = rgb(255, 0, 128, /obj)
    var/con_path = rgb(255, 0, 128, c_path)
    var/rt_path = cf_rgb4(255, 0, 128, /obj)
    CHECK_EQ(lit_path, "#ff0080")
    CHECK_EQ(con_path, "#ff0080")
    CHECK_EQ(rt_path, "#ff0080")

    var/lit_space_str = rgb(255, 0, 128, "64", COLORSPACE_RGB)
    var/con_space_str = rgb(255, 0, 128, c_str, COLORSPACE_RGB)
    var/rt_space_str = cf_rgb_space_pos5(255, 0, 128, "64", COLORSPACE_RGB)
    CHECK_EQ(lit_space_str, "#ff0080")
    CHECK_EQ(con_space_str, "#ff0080")
    CHECK_EQ(rt_space_str, "#ff0080")

    var/lit_zero = rgb(255, 0, 128, 0)
    var/con_zero = rgb(255, 0, 128, c_zero)
    var/rt_zero = cf_rgb4(255, 0, 128, 0)
    CHECK_EQ(lit_zero, "#ff008000")
    CHECK_EQ(con_zero, "#ff008000")
    CHECK_EQ(rt_zero, "#ff008000")

/proc/cf_number_text()
    var/const/c_hex = "002a"
    var/const/c_r16 = 16
    var/const/c_bad = "xyz"
    var/const/c_zero = "0"
    var/const/c_dec = "137"
    var/const/c_r10 = 10
    var/const/c_n42 = 42
    var/const/c_d8 = 8
    var/const/c_r2 = 2
    var/const/c_n137 = 137
    var/const/c_d5 = 5

    var/lit_t2n_hex = text2num("002a", 16)
    var/lit_t2n_bad = text2num("xyz")
    var/lit_t2n_zero = text2num("0")
    var/lit_t2n_dec = text2num("137", 10)
    var/lit_n2t_bin = num2text(42, 8, 2)
    var/lit_n2t_dec = num2text(137, 5, 10)
    CHECK_EQ(lit_t2n_hex, 42)
    CHECK_EQ(lit_t2n_bad, null)
    CHECK_EQ(isnull(lit_t2n_bad), 1)
    CHECK_EQ(lit_t2n_zero, 0)
    CHECK_EQ(isnum(lit_t2n_zero), 1)
    CHECK_EQ(isnull(lit_t2n_zero), 0)
    CHECK_EQ(lit_t2n_dec, 137)
    CHECK_EQ(lit_n2t_bin, "00101010")
    CHECK_EQ(lit_n2t_dec, "00137")

    var/con_t2n_hex = text2num(c_hex, c_r16)
    var/con_t2n_bad = text2num(c_bad)
    var/con_t2n_zero = text2num(c_zero)
    var/con_t2n_dec = text2num(c_dec, c_r10)
    var/con_n2t_bin = num2text(c_n42, c_d8, c_r2)
    var/con_n2t_dec = num2text(c_n137, c_d5, c_r10)
    CHECK_EQ(con_t2n_hex, 42)
    CHECK_EQ(con_t2n_bad, null)
    CHECK_EQ(isnull(con_t2n_bad), 1)
    CHECK_EQ(con_t2n_zero, 0)
    CHECK_EQ(isnum(con_t2n_zero), 1)
    CHECK_EQ(isnull(con_t2n_zero), 0)
    CHECK_EQ(con_t2n_dec, 137)
    CHECK_EQ(con_n2t_bin, "00101010")
    CHECK_EQ(con_n2t_dec, "00137")

    var/rt_t2n_hex = cf_text2num2("002a", 16)
    var/rt_t2n_s = cf_text2num2("001f", 16)
    var/rt_t2n_r = cf_text2num2("002a", 10)
    var/rt_t2n_dec = cf_text2num2("137", 10)
    var/rt_t2n_bad = cf_text2num1("xyz")
    var/rt_t2n_zero = cf_text2num1("0")
    var/rt_t2n_ctrl = cf_text2num1("137")
    var/rt_n2t_bin = cf_num2text3(42, 8, 2)
    var/rt_n2t_n = cf_num2text3(5, 8, 2)
    var/rt_n2t_d = cf_num2text3(42, 6, 2)
    var/rt_n2t_r = cf_num2text3(42, 8, 10)
    var/rt_n2t_dec = cf_num2text3(137, 5, 10)
    CHECK_EQ(rt_t2n_hex, 42)
    CHECK_EQ(rt_t2n_s, 31)
    CHECK_EQ(rt_t2n_r, 2)
    CHECK_EQ(rt_t2n_dec, 137)
    CHECK_EQ(rt_t2n_bad, null)
    CHECK_EQ(isnull(rt_t2n_bad), 1)
    CHECK_EQ(rt_t2n_zero, 0)
    CHECK_EQ(isnum(rt_t2n_zero), 1)
    CHECK_EQ(isnull(rt_t2n_zero), 0)
    CHECK_EQ(rt_t2n_ctrl, 137)
    CHECK_EQ(rt_n2t_bin, "00101010")
    CHECK_EQ(rt_n2t_n, "00000101")
    CHECK_EQ(rt_n2t_d, "101010")
    CHECK_EQ(rt_n2t_r, "00000042")
    CHECK_EQ(rt_n2t_dec, "00137")

/proc/cf_text_bounds()
    var/const/c_s = "aB-A9"
    var/const/c_a = "a"
    var/const/c_2 = 2
    var/const/c_4 = 4
    var/const/c_5 = 5
    var/const/c_0 = 0
    var/const/c_66 = 66

    var/lit_len = length("aB-A9")
    var/lit_cp1 = copytext("aB-A9", 2, 5)
    var/lit_cp2 = copytext("aB-A9", 4, 0)
    var/lit_f0 = findtext("aB-A9", "a", 2, 4)
    var/lit_f4 = findtext("aB-A9", "a", 2, 5)
    var/lit_up = uppertext("aB-A9")
    var/lit_lo = lowertext("aB-A9")
    var/lit_ck = ckey("aB-A9")
    var/lit_a2t = ascii2text(66)
    var/lit_t2a = text2ascii("aB-A9", 2)
    CHECK_EQ(lit_len, 5)
    CHECK_EQ(lit_cp1, "B-A")
    CHECK_EQ(lit_cp2, "A9")
    CHECK_EQ(lit_f0, 0)
    CHECK_EQ(lit_f4, 4)
    CHECK_EQ(lit_up, "AB-A9")
    CHECK_EQ(lit_lo, "ab-a9")
    CHECK_EQ(lit_ck, "aba9")
    CHECK_EQ(lit_a2t, "B")
    CHECK_EQ(lit_t2a, 66)

    var/con_len = length(c_s)
    var/con_cp1 = copytext(c_s, c_2, c_5)
    var/con_cp2 = copytext(c_s, c_4, c_0)
    var/con_f0 = findtext(c_s, c_a, c_2, c_4)
    var/con_f4 = findtext(c_s, c_a, c_2, c_5)
    var/con_up = uppertext(c_s)
    var/con_lo = lowertext(c_s)
    var/con_ck = ckey(c_s)
    var/con_a2t = ascii2text(c_66)
    var/con_t2a = text2ascii(c_s, c_2)
    CHECK_EQ(con_len, 5)
    CHECK_EQ(con_cp1, "B-A")
    CHECK_EQ(con_cp2, "A9")
    CHECK_EQ(con_f0, 0)
    CHECK_EQ(con_f4, 4)
    CHECK_EQ(con_up, "AB-A9")
    CHECK_EQ(con_lo, "ab-a9")
    CHECK_EQ(con_ck, "aba9")
    CHECK_EQ(con_a2t, "B")
    CHECK_EQ(con_t2a, 66)

    var/rt_len = cf_length("aB-A9")
    var/rt_len_ctrl = cf_length("xY-7")
    var/rt_cp1 = cf_copytext3("aB-A9", 2, 5)
    var/rt_cp2 = cf_copytext3("aB-A9", 4, 0)
    var/rt_cp_ctrl = cf_copytext3("xY-Z1", 2, 5)
    var/rt_f0 = cf_findtext4("aB-A9", "a", 2, 4)
    var/rt_f4 = cf_findtext4("aB-A9", "a", 2, 5)
    var/rt_f_ndl = cf_findtext4("aB-A9", "b", 1, 4)
    var/rt_f_all = cf_findtext4("xY-Z1", "z", 2, 5)
    var/rt_up = cf_uppertext("aB-A9")
    var/rt_up_ctrl = cf_uppertext("xY-7")
    var/rt_lo = cf_lowertext("aB-A9")
    var/rt_lo_ctrl = cf_lowertext("xY-7")
    var/rt_ck = cf_ckey("aB-A9")
    var/rt_ck_ctrl = cf_ckey("xY-7")
    var/rt_a2t = cf_ascii2text(66)
    var/rt_a2t_ctrl = cf_ascii2text(65)
    var/rt_t2a = cf_text2ascii2("aB-A9", 2)
    var/rt_t2a_pos = cf_text2ascii2("aB-A9", 1)
    var/rt_t2a_both = cf_text2ascii2("xY-Z1", 2)
    CHECK_EQ(rt_len, 5)
    CHECK_EQ(rt_len_ctrl, 4)
    CHECK_EQ(rt_cp1, "B-A")
    CHECK_EQ(rt_cp2, "A9")
    CHECK_EQ(rt_cp_ctrl, "Y-Z")
    CHECK_EQ(rt_f0, 0)
    CHECK_EQ(rt_f4, 4)
    CHECK_EQ(rt_f_ndl, 2)
    CHECK_EQ(rt_f_all, 4)
    CHECK_EQ(rt_up, "AB-A9")
    CHECK_EQ(rt_up_ctrl, "XY-7")
    CHECK_EQ(rt_lo, "ab-a9")
    CHECK_EQ(rt_lo_ctrl, "xy-7")
    CHECK_EQ(rt_ck, "aba9")
    CHECK_EQ(rt_ck_ctrl, "xy7")
    CHECK_EQ(rt_a2t, "B")
    CHECK_EQ(rt_a2t_ctrl, "A")
    CHECK_EQ(rt_t2a, 66)
    CHECK_EQ(rt_t2a_pos, 97)
    CHECK_EQ(rt_t2a_both, 89)

/proc/cf_types_paths_strings()
    var/const/c_zero = 0
    var/const/c_str0 = "0"
    var/const/c_nil = null
    var/const/c_full = "/datum/cf_leaf"
    var/const/c_dir = "/datum/"
    var/const/c_leaf = "cf_leaf"
    var/const/c_miss = "cf_missing_sibling"
    var/const/c_head = "A\t"
    var/const/c_tail = "B"

    var/lit_num_0 = isnum(0)
    var/lit_txt_0 = istext(0)
    var/lit_nil_0 = isnull(0)
    var/lit_num_s0 = isnum("0")
    var/lit_txt_s0 = istext("0")
    var/lit_nil_s0 = isnull("0")
    var/lit_num_n = isnum(null)
    var/lit_txt_n = istext(null)
    var/lit_nil_n = isnull(null)
    CHECK_EQ(lit_num_0, 1)
    CHECK_EQ(lit_txt_0, 0)
    CHECK_EQ(lit_nil_0, 0)
    CHECK_EQ(lit_num_s0, 0)
    CHECK_EQ(lit_txt_s0, 1)
    CHECK_EQ(lit_nil_s0, 0)
    CHECK_EQ(lit_num_n, 0)
    CHECK_EQ(lit_txt_n, 0)
    CHECK_EQ(lit_nil_n, 1)

    var/con_num_0 = isnum(c_zero)
    var/con_txt_0 = istext(c_zero)
    var/con_nil_0 = isnull(c_zero)
    var/con_num_s0 = isnum(c_str0)
    var/con_txt_s0 = istext(c_str0)
    var/con_nil_s0 = isnull(c_str0)
    var/con_num_n = isnum(c_nil)
    var/con_txt_n = istext(c_nil)
    var/con_nil_n = isnull(c_nil)
    CHECK_EQ(con_num_0, 1)
    CHECK_EQ(con_txt_0, 0)
    CHECK_EQ(con_nil_0, 0)
    CHECK_EQ(con_num_s0, 0)
    CHECK_EQ(con_txt_s0, 1)
    CHECK_EQ(con_nil_s0, 0)
    CHECK_EQ(con_num_n, 0)
    CHECK_EQ(con_txt_n, 0)
    CHECK_EQ(con_nil_n, 1)

    var/rt_num_0 = cf_isnum(0)
    var/rt_txt_0 = cf_istext(0)
    var/rt_nil_0 = cf_isnull(0)
    var/rt_num_s0 = cf_isnum("0")
    var/rt_txt_s0 = cf_istext("0")
    var/rt_nil_s0 = cf_isnull("0")
    var/rt_num_n = cf_isnum(null)
    var/rt_txt_n = cf_istext(null)
    var/rt_nil_n = cf_isnull(null)
    var/rt_num_42 = cf_isnum(42)
    var/rt_txt_hi = cf_istext("hi")
    CHECK_EQ(rt_num_0, 1)
    CHECK_EQ(rt_txt_0, 0)
    CHECK_EQ(rt_nil_0, 0)
    CHECK_EQ(rt_num_s0, 0)
    CHECK_EQ(rt_txt_s0, 1)
    CHECK_EQ(rt_nil_s0, 0)
    CHECK_EQ(rt_num_n, 0)
    CHECK_EQ(rt_txt_n, 0)
    CHECK_EQ(rt_nil_n, 1)
    CHECK_EQ(rt_num_42, 1)
    CHECK_EQ(rt_txt_hi, 1)

    var/lit_p_direct = text2path("/datum/cf_leaf")
    var/lit_p_concat = text2path("/datum/" + "cf_leaf")
    var/lit_p_miss = text2path("/datum/cf_missing_sibling")
    var/lit_p_miss_cat = text2path("/datum/" + "cf_missing_sibling")
    CHECK_EQ(lit_p_direct, /datum/cf_leaf)
    CHECK_EQ(lit_p_concat, /datum/cf_leaf)
    CHECK_EQ(lit_p_miss, null)
    CHECK_EQ(lit_p_miss_cat, null)

    var/con_p_direct = text2path(c_full)
    var/con_p_concat = text2path(c_dir + c_leaf)
    var/con_p_interp = text2path("/datum/[c_leaf]")
    var/con_p_miss_cat = text2path(c_dir + c_miss)
    var/con_p_miss_interp = text2path("/datum/[c_miss]")
    CHECK_EQ(con_p_direct, /datum/cf_leaf)
    CHECK_EQ(con_p_concat, /datum/cf_leaf)
    CHECK_EQ(con_p_interp, /datum/cf_leaf)
    CHECK_EQ(con_p_miss_cat, null)
    CHECK_EQ(con_p_miss_interp, null)

    var/rt_p_direct = cf_t2p("/datum/cf_leaf")
    var/rt_p_direct_ctrl = cf_t2p("/datum")
    var/rt_p_concat = cf_t2p_concat("/datum/", "cf_leaf")
    var/rt_p_concat_ctrl = cf_t2p_concat("/dat", "um")
    var/rt_p_interp = cf_t2p_interp("cf_leaf")
    var/rt_p_miss = cf_t2p("/datum/cf_missing_sibling")
    var/rt_p_miss_cat = cf_t2p_concat("/datum/", "cf_missing_sibling")
    var/rt_p_miss_interp = cf_t2p_interp("cf_missing_sibling")
    CHECK_EQ(rt_p_direct, /datum/cf_leaf)
    CHECK_EQ(rt_p_direct_ctrl, /datum)
    CHECK_EQ(rt_p_concat, /datum/cf_leaf)
    CHECK_EQ(rt_p_concat_ctrl, /datum)
    CHECK_EQ(rt_p_interp, /datum/cf_leaf)
    CHECK_EQ(rt_p_miss, null)
    CHECK_EQ(rt_p_miss_cat, null)
    CHECK_EQ(rt_p_miss_interp, null)

    var/lit_tab = "A\t" + "B"
    var/con_tab_cat = c_head + c_tail
    var/con_tab_interp = "A\t[c_tail]"
    var/rt_tab_cat = cf_str_cat("A\t", "B")
    var/rt_tab_cat_ctrl = cf_str_cat("X\t", "Z")
    var/rt_tab_interp = cf_str_tab_interp("B")
    var/rt_tab_interp_ctrl = cf_str_tab_interp("C")
    CHECK_EQ(lit_tab, "A\tB")
    CHECK_EQ(length(lit_tab), 3)
    CHECK_EQ(text2ascii(lit_tab, 2), 9)
    CHECK_EQ(con_tab_cat, "A\tB")
    CHECK_EQ(text2ascii(con_tab_cat, 2), 9)
    CHECK_EQ(con_tab_interp, "A\tB")
    CHECK_EQ(text2ascii(con_tab_interp, 2), 9)
    CHECK_EQ(rt_tab_cat, "A\tB")
    CHECK_EQ(text2ascii(rt_tab_cat, 2), 9)
    CHECK_EQ(rt_tab_cat_ctrl, "X\tZ")
    CHECK_EQ(text2ascii(rt_tab_cat_ctrl, 2), 9)
    CHECK_EQ(rt_tab_interp, "A\tB")
    CHECK_EQ(text2ascii(rt_tab_interp, 2), 9)
    CHECK_EQ(rt_tab_interp_ctrl, "A\tC")
    CHECK_EQ(text2ascii(rt_tab_interp_ctrl, 2), 9)
