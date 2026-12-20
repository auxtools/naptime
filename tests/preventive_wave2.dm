/proc/register_preventive_wave2()
    test("lists/member/independent_init", /proc/pw2_lists_member_independent_init)
    test("text/literals/macro_unicode_adjacent", /proc/pw2_macro_unicode_adjacent)
    test("text/unicode/copy_splice_length_invariants", /proc/pw2_unicode_copy_splice_length_invariants)
    test("text/unicode/copy_char_reversed", /proc/pw2_unicode_copy_char_reversed)
    test("text/unicode/ascii_boundaries", /proc/pw2_unicode_ascii_boundaries)
    test("text/unicode/ascii_far_past_end", /proc/pw2_unicode_ascii_far_past_end)
    test("text/search/empty_and_span_edges", /proc/pw2_search_empty_and_span_edges)
    test("text/regex/empty_matches_and_callbacks", /proc/pw2_regex_empty_matches_and_callbacks)
    test("text/compare/unicode_case_order", /proc/pw2_compare_unicode_case_order)
    test("math/rounding/sign_identities", /proc/pw2_rounding_sign_identities)
    test("math/range/lerp_clamp_edges", /proc/pw2_range_lerp_clamp_edges)
    test("math/matrix/composition_and_inverse", /proc/pw2_matrix_composition_and_inverse)
    test("math/trig_color/roundtrip_invariants", /proc/pw2_trig_color_roundtrip_invariants)
#if DM_BUILD >= 1648
    test("vector/geometry/invariants", /proc/pw2_vector_geometry_invariants)
#else
    unsupported("vector/geometry/invariants", "requires 516")
#endif

/datum/pw2_member_init
    var/list/by_new = new
    var/list/by_list = list()

/proc/pw2_lists_member_independent_init()
    var/datum/pw2_member_init/a = new
    var/datum/pw2_member_init/b = new
    CHECK_EQ(islist(a.by_new), 1)
    CHECK_EQ(islist(a.by_list), 1)
    CHECK_EQ(a.by_new == b.by_new, 0)
    CHECK_EQ(a.by_list == b.by_list, 0)
    a.by_new.Add("alpha", "beta")
    a.by_list.Add("gamma", "delta")
    CHECK_EQ(a.by_new.len, 2)
    CHECK_EQ(a.by_new.Find("beta"), 2)
    CHECK_EQ(a.by_list.len, 2)
    CHECK_EQ(a.by_list.Find("gamma"), 1)
    CHECK_EQ(b.by_new.len, 0)
    CHECK_EQ(b.by_new.Find("beta"), 0)
    CHECK_EQ(b.by_list.len, 0)
    CHECK_EQ(b.by_list.Find("gamma"), 0)
    del a
    del b

#define PW2_U8_PRE "pre-"
#define PW2_U8_SUF "-suf"
/proc/pw2_macro_unicode_adjacent()
    var/s = PW2_U8_PRE + "Привет" + PW2_U8_SUF
    var/s2 = "[PW2_U8_PRE]Привет[PW2_U8_SUF]"
    CHECK_EQ(s, "pre-Привет-suf")
    CHECK_EQ(s2, "pre-Привет-suf")
    CHECK_EQ(length_char(s), 14)
    CHECK_EQ(text2ascii_char(s, 5), 1055)
    CHECK_EQ(text2ascii_char(s, 10), 1090)
#undef PW2_U8_PRE
#undef PW2_U8_SUF

var/pw2_cb_hits = 0

/proc/pw2_opt_cb(match, g1, g2)
    return "\[[g1]|[isnull(g2) ? "NONE" : g2]\]"

/proc/pw2_num_cb(found)
    pw2_cb_hits++
    return length_char(found)

/proc/pw2_null_cb(found)
    pw2_cb_hits++
    return null

/proc/pw2_cjk_cb(found)
    pw2_cb_hits++
    return "中"

/proc/pw2_empty_cb(found)
    pw2_cb_hits++
    return (found == "") ? "|" : "BAD"

/proc/pw2_unicode_copy_splice_length_invariants()
    var/emoji = ascii2text(128512)
    var/s = "aé中[emoji]Z"
    var/n = length_char(s)
    CHECK_EQ(n, 5)
    CHECK_EQ(length(s), 11)
    for(var/k = 1 to n + 1)
        CHECK_EQ(copytext_char(s, 1, k) + copytext_char(s, k), s)
        CHECK_EQ(copytext_char(s, k, k), "")
    CHECK_EQ(copytext_char(s, -2, -2), "")
    CHECK_EQ(copytext_char(s, -10, 3), "aé")
    CHECK_EQ(copytext_char(s, -2), "[emoji]Z")
    CHECK_EQ(copytext_char(s, 2, -1), "é中[emoji]")
    CHECK_EQ(copytext("abcde", 4, 2), copytext_char("abcde", 4, 2))
    CHECK_EQ(copytext(s, 7, 2), "")

    var/spliced = splicetext_char(s, 4, 5, "")
    CHECK_EQ(spliced, "aé中Z")
    CHECK_EQ(length_char(spliced), 4)
    CHECK_EQ(length(spliced), 7)
    var/inserted = splicetext_char(spliced, 4, 4, emoji)
    CHECK_EQ(inserted, s)
    CHECK_EQ(length_char(uppertext(s)), 5)
    CHECK_EQ(length_char(lowertext(s)), 5)
    CHECK_EQ(uppertext("aéZ"), "AÉZ")
    CHECK_EQ(lowertext("AÉZ"), "aéz")
    CHECK_EQ(uppertext(splicetext_char("aé中Z", 3, 4, "")), "AÉZ")

    var/mid_cut = splicetext(s, 3, 4, "X")
    CHECK_EQ(findtextEx(mid_cut, "X") > 0, 1)
    CHECK_EQ(length(mid_cut) >= length(s), 1)

/proc/pw2_unicode_copy_char_reversed()
    var/emoji = ascii2text(128512)
    var/s = "aé中[emoji]Z"
    CHECK_EQ(copytext("abcde", 4, 2), "")
    CHECK_EQ(copytext_char("abcde", 4, 2), "")
    CHECK_EQ(copytext(s, 7, 2), "")
    var/rev = copytext_char(s, 4, 2)
    CHECK_EQ(rev, "")

/proc/pw2_unicode_ascii_boundaries()
    var/list/codes = list(127, 128, 2047, 2048, 55295, 65533, 65536, 128512)
    var/list/expected_bytes = list(1, 2, 2, 3, 3, 3, 4, 4)
    for(var/i = 1 to codes.len)
        var/ch = ascii2text(codes[i])
        CHECK_EQ(length_char(ch), 1)
        CHECK_EQ(length(ch), expected_bytes[i])
        CHECK_EQ(text2ascii(ch, 1), codes[i])
        CHECK_EQ(text2ascii_char(ch, 1), codes[i])
    var/s = "aé中"
    CHECK_EQ(text2ascii(s, 0), 97)
    CHECK_EQ(text2ascii_char(s, 0), 97)
    CHECK_EQ(text2ascii(s, -1), 65533)
    CHECK_EQ(text2ascii_char(s, -1), 20013)
    CHECK_EQ(text2ascii(s, 99), 0)
    CHECK_EQ(text2ascii_char(s, 4), 0)
    CHECK_EQ(text2ascii(s, 3), 65533)
    CHECK_EQ(ascii2text(0), "")

/proc/pw2_unicode_ascii_far_past_end()
    var/s = "aé中"
    CHECK_EQ(text2ascii(s, 99), 0)
    CHECK_EQ(text2ascii_char(s, 4), 0)
    CHECK_EQ(text2ascii_char(s, 99), 0)

/proc/pw2_search_empty_and_span_edges()
    var/s = "é中a"
    CHECK_EQ(findtext(s, ""), 1)
    CHECK_EQ(findtextEx(s, ""), 1)
    CHECK_EQ(findtext_char(s, ""), 1)
    CHECK_EQ(findtextEx_char(s, ""), 1)
    CHECK_EQ(findtext(s, "", 3), 3)
    CHECK_EQ(findtext_char(s, "", 2), 2)
    CHECK_EQ(findtext(s, "", 99), 0)
    CHECK_EQ(findtext_char(s, "", 99), 0)
    CHECK_EQ(findtext("", ""), 1)
    CHECK_EQ(findtext_char("", ""), 1)
    CHECK_EQ(findlasttext(s, ""), 7)
    CHECK_EQ(findlasttext_char(s, ""), 4)
    CHECK_EQ(findlasttext("", ""), 1)
    CHECK_EQ(findlasttext_char("", ""), 1)
    CHECK_EQ(findlasttext_char(s, "", 2), findlasttext_char("abc", "", 2))
    CHECK_EQ(findlasttext_char(s, "", 99), findlasttext_char("abc", "", 99))
    CHECK_EQ(findlasttext(s, "", 3), findlasttext("abcdef", "", 3))
    CHECK_EQ(findlasttext(s, "", 99), findlasttext("abcdef", "", 99))

    var/sp = spantext_char("é中ab", "é中")
    var/nsp = nonspantext_char("é中ab", "a")
    CHECK_EQ(sp, 2)
    CHECK_EQ(nsp, 2)
    CHECK_EQ(copytext_char("é中ab", 1, 1 + sp), "é中")
    CHECK_EQ(copytext_char("é中ab", 1, 1 + nsp), "é中")
    CHECK_EQ(spantext_char("é中ab", "a", 99), 0)
    CHECK_EQ(nonspantext_char("é中ab", "a", 99), 0)
    CHECK_EQ(spantext_char("é中ab", "é", 0), 0)
    CHECK_EQ(nonspantext_char("é中ab", "é", 0), nonspantext_char("abcd", "a", 0))
    CHECK_EQ(nonspantext_char("é中ab", "a", 0), nonspantext_char("abcd", "c", 0))

    CHECK_EQ(replacetext("", "a", "b"), "")
    CHECK_EQ(replacetext_char("", "a", "b"), "")
    CHECK_EQ(replacetext_char("é中", "", "X"), "éX中")
    pw2_cb_hits = 0
    CHECK_EQ(replacetext_char("é ab cd", "ab", /proc/pw2_num_cb), "é 2 cd")
    CHECK_EQ(pw2_cb_hits, 1)
    pw2_cb_hits = 0
    CHECK_EQ(replacetext_char("é ab cd", "ab", /proc/pw2_null_cb), "é  cd")
    CHECK_EQ(pw2_cb_hits, 1)
    pw2_cb_hits = 0
    CHECK_EQ(replacetext_char("é ab cd", "ab", /proc/pw2_cjk_cb), "é 中 cd")
    CHECK_EQ(pw2_cb_hits, 1)

#if DM_BUILD >= 1670
    var/emoji = ascii2text(128512)
    var/list/chars = splittext_char("aé中[emoji]", "")
    CHECK_EQ(chars.len, 4)
    CHECK_EQ(chars[1], "a")
    CHECK_EQ(chars[2], "é")
    CHECK_EQ(chars[3], "中")
    CHECK_EQ(chars[4], emoji)
#endif
    var/list/parts = splittext_char(":a::b:", ":")
    CHECK_EQ(parts.len, 5)
    CHECK_EQ(parts.Join("|"), "|a||b|")
    var/list/with_delim = splittext_char(":a::b:", ":", 1, 0, 1)
    CHECK_EQ(with_delim.len, 9)
    CHECK_EQ(with_delim[1], "")
    CHECK_EQ(with_delim[2], ":")
    CHECK_EQ(with_delim[3], "a")
    CHECK_EQ(with_delim[4], ":")
    CHECK_EQ(with_delim[5], "")

    var/sp_u = "é:a:b"
    CHECK_EQ(splittext_char(sp_u, ":", 2, 3).Join("|"), "é|a:b")
    CHECK_EQ(splittext(sp_u, ":", 3, 4).Join("|"), "é|a:b")
    CHECK_EQ(splittext_char(sp_u, ":", 2, 3, 1).Join("|"), "é|:|a:b")
    CHECK_EQ(splittext(sp_u, ":", 3, 4, 1).Join("|"), "é|:|a:b")

/proc/pw2_regex_empty_matches_and_callbacks()
    var/regex/r_edge = regex(@"\b", "g")
    CHECK_EQ(r_edge.Replace("a b", "|"), "|a| |b|")
    var/regex/r_star = regex("a*", "g")
    CHECK_EQ(r_star.Replace("bab", "X"), "XbXXbX")
    var/regex/r_u = regex(@"(?=中)", "g")
    CHECK_EQ(r_u.Replace_char("é中a中", "|"), "é|中a|中")

    CHECK_EQ(regex("^", "g").Replace("ab", ">"), ">ab")
    CHECK_EQ(regex("$", "g").Replace("ab", "<"), "ab<")
    CHECK_EQ(regex("^", "mg").Replace("a\nb", ">"), ">a\n>b")
    CHECK_EQ(regex("$", "mg").Replace("a\nb", "<"), "a<\nb<")

    var/regex/r_ngb = regex("x")
    CHECK_EQ(r_ngb.Replace("éxZ", "中"), "é中Z")
    CHECK_EQ(r_ngb.index, 3)
    CHECK_EQ(r_ngb.next, 6)
    var/regex/r_ngc = regex("x")
    CHECK_EQ(r_ngc.Replace_char("éxZ", "中"), "é中Z")

    var/regex/r_find = regex(@"(?=中)", "g")
    var/list/hits = list()
    var/guard = 0
    while(r_find.Find_char("é中a中") && guard < 10)
        CHECK_EQ(r_find.match, "")
        CHECK_EQ(r_find.next >= r_find.index, 1)
        hits += r_find.index
        guard++
    CHECK_EQ(hits.Join(","), "2,4")

    var/regex/r_bfind = regex(@"(?=中)", "g")
    var/list/bhits = list()
    var/bguard = 0
    while(r_bfind.Find("é中a中") && bguard < 10)
        CHECK_EQ(r_bfind.match, "")
        CHECK_EQ(r_bfind.next >= r_bfind.index, 1)
        bhits += r_bfind.index
        bguard++
    CHECK_EQ(bhits.Join(","), "3,7")

    var/regex/r_start = regex("^", "g")
    CHECK_EQ(r_start.Find("ab"), 1)
    CHECK_EQ(r_start.index, 1)
    CHECK_EQ(r_start.next >= 1, 1)
    CHECK_EQ(r_start.Find("ab"), 0)

    var/regex/r_end = regex("$", "g")
    CHECK_EQ(r_end.Find("ab"), 3)
    CHECK_EQ(r_end.index, 3)
    CHECK_EQ(r_end.next >= 3, 1)
    CHECK_EQ(r_end.Find("ab"), 0)

    var/regex/r_wb = regex(@"\b", "g")
    var/list/wb_hits = list()
    var/wb_guard = 0
    while(r_wb.Find("a b") && wb_guard < 10)
        CHECK_EQ(r_wb.match, "")
        CHECK_EQ(r_wb.next >= r_wb.index, 1)
        wb_hits += r_wb.index
        wb_guard++
    CHECK_EQ(wb_hits.Join(","), "1,2,3,4")

    var/regex/r_opt = regex(@"([a-z]+)(-[0-9]+)?", "g")
    CHECK_EQ(r_opt.Replace("ab cd-7 ef", /proc/pw2_opt_cb), "\[ab|NONE\] \[cd|-7\] \[ef|NONE\]")
    CHECK_EQ(r_opt.Replace_char("é ab cd-7", /proc/pw2_opt_cb), "é \[ab|NONE\] \[cd|-7\]")
    CHECK_EQ(regex("ab", "g").Replace("x ab y", /proc/pw2_num_cb), "x 2 y")
    CHECK_EQ(regex("ab", "g").Replace("x ab y", /proc/pw2_null_cb), "x  y")
    pw2_cb_hits = 0
    CHECK_EQ(regex(@"(?=中)", "g").Replace_char("é中", /proc/pw2_empty_cb), "é|中")
    CHECK_EQ(pw2_cb_hits, 1)

    CHECK_EQ(REGEX_QUOTE(""), "")
    CHECK_EQ(REGEX_QUOTE_REPLACEMENT(""), "")
    CHECK_EQ(regex("ab").Replace("x ab y", REGEX_QUOTE_REPLACEMENT("")), "x  y")
    var/lit = "$0$&$$$1$`$'é中"
    var/pat_src = "a.b+\né中$$"
    var/regex/rl = regex(REGEX_QUOTE(pat_src))
    CHECK_EQ(rl.Find("x [pat_src] y"), 3)
    CHECK_EQ(rl.match, pat_src)
    CHECK_EQ(rl.Replace("x [pat_src] y", REGEX_QUOTE_REPLACEMENT(lit)), "x [lit] y")

/proc/pw2_compare_unicode_case_order()
    CHECK_EQ(cmptext("é", "É"), 1)
    CHECK_EQ(cmptextEx("é", "É"), 0)
    CHECK_EQ(cmptextEx(uppertext("é"), "É"), 1)
    CHECK_EQ(cmptextEx(lowertext("É"), "é"), 1)
    CHECK_EQ(sorttext("é", "É"), 0)
    CHECK_EQ(sorttextEx("é", "É") != 0, 1)
    CHECK_EQ(sorttext("abc", "ABC"), 0)
    CHECK_EQ(sorttext("abc", "abd"), 1)
    CHECK_EQ(sorttext("abd", "abc"), -1)
    CHECK_EQ(sorttextEx("A", "a"), 1)
    CHECK_EQ(sorttextEx("a", "A"), -1)

/proc/pw2_rounding_sign_identities()
    var/list/exact_samples = list(-2.5, -1.5, -0.5, -0.125, 0, 0.125, 0.5, 1.5, 2.5)
    for(var/x in exact_samples)
        CHECK_EQ(trunc(x) + fract(x), x)
        CHECK_EQ(floor(x) <= trunc(x), 1)
        CHECK_EQ(trunc(x) <= ceil(x), 1)
        CHECK_EQ(round(x), floor(x))
        CHECK_EQ(round(x, 1) >= floor(x) && round(x, 1) <= ceil(x), 1)
        CHECK_EQ(ceil(-x), -floor(x))
        CHECK_EQ(trunc(-x), -trunc(x))
#if DM_BUILD >= 1648
        CHECK_EQ(sign(x) * abs(x), x)
#endif
    CHECK_EQ(round(-1.5), -2)
    CHECK_EQ(round(-0.5), -1)
    CHECK_EQ(round(2.5, 1), 3)
    CHECK_EQ(round(-1.5, 1), -1)
    var/tiny = -0.0001
    CHECK_EQ(floor(tiny), -1)
    CHECK_EQ(ceil(tiny), 0)
    CHECK_EQ(trunc(tiny), 0)
    CHECK_EQ(round(tiny), -1)
    CHECK_EQ(abs(trunc(tiny) + fract(tiny) - tiny) <= 0.00001, 1)
#if DM_BUILD >= 1648
    CHECK_EQ(sign(tiny), -1)
    CHECK_EQ(sign(-0), 0)
    CHECK_EQ(sign(0), 0)
    CHECK_EQ(sign(null), 0)
#endif
#if DM_VERSION != 516 || DM_BUILD != 1670
    var/pinf = 1.#INF
    var/ninf = -1.#INF
    CHECK_EQ(isinf(pinf), 1)
    CHECK_EQ(isinf(ninf), 1)
    CHECK_EQ(abs(ninf), pinf)
    CHECK_EQ(isinf(floor(pinf)) && floor(pinf) > 0, 1)
    CHECK_EQ(isinf(floor(ninf)) && floor(ninf) < 0, 1)
    CHECK_EQ(isinf(round(pinf)) && round(pinf) > 0, 1)
    CHECK_EQ(isinf(round(ninf)) && round(ninf) < 0, 1)
#if DM_BUILD >= 1648
    CHECK_EQ(sign(pinf), 1)
    CHECK_EQ(sign(ninf), -1)
#endif
#endif
#if DM_BUILD >= 1668
    var/vector/zv = vector(0, 0, 0)
    var/vector/sz = sign(zv)
    CHECK_EQ(sz.x, 0)
    CHECK_EQ(sz.y, 0)
    CHECK_EQ(sz.z, 0)
    var/vector/v2s = vector(0, -2)
    var/vector/sv2 = sign(v2s)
    CHECK_EQ(sv2.x, 0)
    CHECK_EQ(sv2.y, -1)
    CHECK_EQ(v2s.x, 0)
    CHECK_EQ(v2s.y, -2)
    var/vector/mv = vector(-2, 0, 3)
    var/vector/sm = sign(mv)
    CHECK_EQ(sm.x, -1)
    CHECK_EQ(sm.y, 0)
    CHECK_EQ(sm.z, 1)
    CHECK_EQ(mv.x, -2)
    CHECK_EQ(mv.y, 0)
    CHECK_EQ(mv.z, 3)
#endif

/proc/pw2_apply_x(matrix/m, x, y)
    return m.a * x + m.b * y + m.c

/proc/pw2_apply_y(matrix/m, x, y)
    return m.d * x + m.e * y + m.f

/proc/pw2_matrix_close(matrix/a, matrix/b, eps = 0.001)
    return abs(a.a - b.a) <= eps && abs(a.b - b.b) <= eps && abs(a.c - b.c) <= eps \
        && abs(a.d - b.d) <= eps && abs(a.e - b.e) <= eps && abs(a.f - b.f) <= eps

/proc/pw2_range_lerp_clamp_edges()
#if DM_VERSION != 516 || DM_BUILD != 1670
    var/pinf = 1.#INF
    var/ninf = -1.#INF
    CHECK_EQ(clamp(pinf, -5, 5), 5)
    CHECK_EQ(clamp(ninf, -5, 5), -5)
    CHECK_EQ(min(pinf, 3), 3)
    CHECK_EQ(min(3, pinf), 3)
    CHECK_EQ(max(ninf, -3), -3)
    CHECK_EQ(max(-3, ninf), -3)
#endif
#if DM_BUILD >= 1648
    CHECK_EQ(clamp(lerp(2, 10, -0.5), 2, 10), 2)
    CHECK_EQ(clamp(lerp(2, 10, 0), 2, 10), 2)
    CHECK_EQ(clamp(lerp(2, 10, 0.5), 2, 10), 6)
    CHECK_EQ(clamp(lerp(2, 10, 1), 2, 10), 10)
    CHECK_EQ(clamp(lerp(2, 10, 1.5), 2, 10), 10)

    var/matrix/id_m = matrix()
    var/matrix/tr_m = matrix(2, 4, MATRIX_TRANSLATE)
    var/matrix/l0 = lerp(id_m, tr_m, 0)
    var/matrix/l1 = lerp(id_m, tr_m, 1)
    var/matrix/lmid = lerp(id_m, tr_m, 0.5)
    var/matrix/imid = matrix(id_m).Interpolate(tr_m, 0.5)
    var/matrix/exp_t = matrix(1, 2, MATRIX_TRANSLATE)
    CHECK_EQ(l0 ~= id_m, 1)
    CHECK_EQ(l1 ~= tr_m, 1)
    CHECK_EQ(lmid ~= exp_t, 1)
    CHECK_EQ(imid ~= exp_t, 1)
    lmid.c = 999
    imid.c = 888
    CHECK_EQ(id_m.c, 0)
    CHECK_EQ(tr_m.c, 2)

    var/matrix/sc_m = matrix(3, 5, MATRIX_SCALE)
    var/matrix/exp_s = matrix(2, 3, MATRIX_SCALE)
    var/matrix/ls_mid = lerp(id_m, sc_m, 0.5)
    var/matrix/is_mid = matrix(id_m).Interpolate(sc_m, 0.5)
    CHECK_EQ(ls_mid ~= exp_s, 1)
    CHECK_EQ(is_mid ~= exp_s, 1)
    ls_mid.a = 99
    is_mid.a = 88
    CHECK_EQ(id_m.a, 1)
    CHECK_EQ(sc_m.a, 3)

    var/matrix/r90 = matrix(90, MATRIX_ROTATE)
    var/matrix/exp_r45 = matrix(45, MATRIX_ROTATE)
    var/matrix/lr_mid = lerp(id_m, r90, 0.5)
    var/matrix/ir_mid = matrix(id_m).Interpolate(r90, 0.5)
    CHECK_EQ(pw2_matrix_close(lr_mid, exp_r45, 0.00001), 1)
    CHECK_EQ(pw2_matrix_close(ir_mid, exp_r45, 0.00001), 1)
    lr_mid.a = 99
    ir_mid.a = 88
    CHECK_EQ(id_m.a, 1)
    CHECK_EQ(pw2_matrix_close(r90, matrix(90, MATRIX_ROTATE), 0.00001), 1)
#endif

/proc/pw2_matrix_composition_and_inverse()
    var/matrix/orig = matrix(2, 3, MATRIX_TRANSLATE)
    var/matrix/orig_alias = orig
    var/matrix/copied = matrix(orig)
    CHECK_EQ(orig ~= copied, 1)
    var/matrix/near_a = matrix()
    var/matrix/near_b = matrix()
    near_b.a = 1 + 1 / 1024
    CHECK_EQ(near_a ~! near_b, 1)
    CHECK_EQ(pw2_matrix_close(near_a, near_b, 0.001), 1)

    var/matrix/nonmod = matrix(orig, 5, 7, MATRIX_TRANSLATE)
    CHECK_EQ(nonmod.c, 7)
    CHECK_EQ(orig_alias.c, 2)
    var/matrix/mod_ret = matrix(copied, 5, 7, MATRIX_TRANSLATE | MATRIX_MODIFY)
    CHECK_EQ(mod_ret == copied, 1)
    CHECK_EQ(copied.c, 7)
    CHECK_EQ(copied.f, 10)
    CHECK_EQ(orig.c, 2)
    CHECK_EQ(orig.f, 3)
    var/matrix/mod_alias = matrix(orig_alias, 1, 2, MATRIX_TRANSLATE | MATRIX_MODIFY)
    CHECK_EQ(mod_alias == orig, 1)
    CHECK_EQ(orig.c, 3)
    CHECK_EQ(orig.f, 5)

    var/matrix/ts = matrix().Translate(4, 2).Scale(3, 5)
    var/matrix/st = matrix().Scale(3, 5).Translate(4, 2)
    CHECK_EQ(ts ~! st, 1)
    CHECK_EQ(pw2_apply_x(ts, 1, 1), 15)
    CHECK_EQ(pw2_apply_y(ts, 1, 1), 15)
    CHECK_EQ(pw2_apply_x(st, 1, 1), 7)
    CHECK_EQ(pw2_apply_y(st, 1, 1), 7)

    var/matrix/tr = matrix().Translate(3, 0).Turn(90)
    var/matrix/rt = matrix().Turn(90).Translate(3, 0)
    CHECK_EQ(tr ~! rt, 1)
    CHECK_EQ(abs(pw2_apply_x(tr, 1, 0) - 0) <= 0.001, 1)
    CHECK_EQ(abs(pw2_apply_y(tr, 1, 0) - (-4)) <= 0.001, 1)
    CHECK_EQ(abs(pw2_apply_x(rt, 1, 0) - 3) <= 0.001, 1)
    CHECK_EQ(abs(pw2_apply_y(rt, 1, 0) - (-1)) <= 0.001, 1)

    var/matrix/chained = matrix().Translate(2, -1).Scale(2, 3).Turn(30)
    var/matrix/explicit = matrix(2, -1, MATRIX_TRANSLATE) * matrix(2, 3, MATRIX_SCALE) * matrix(30, MATRIX_ROTATE)
    CHECK_EQ(pw2_matrix_close(chained, explicit), 1)

    var/matrix/a = matrix(2, 0.5, 3, -0.25, 1.5, -4)
    var/matrix/b = matrix().Turn(30).Translate(5, -2)
    var/matrix/c = matrix().Scale(0.5, 2).Translate(-1, 6)
    var/matrix/ident = matrix()
    CHECK_EQ(pw2_matrix_close(a * (~a), ident), 1)
    CHECK_EQ(pw2_matrix_close((~a) * a, ident), 1)
    CHECK_EQ(pw2_matrix_close(~(a * b), (~b) * (~a)), 1)
    CHECK_EQ(pw2_matrix_close((a * b) * c, a * (b * c)), 1)

    var/matrix/t0 = matrix()
    var/matrix/t1 = matrix(2, 4, MATRIX_TRANSLATE)
    CHECK_EQ(pw2_matrix_close(matrix(t0).Interpolate(t1, -0.5), matrix(-1, -2, MATRIX_TRANSLATE)), 1)
    CHECK_EQ(pw2_matrix_close(matrix(t0).Interpolate(t1, 0), t0), 1)
    CHECK_EQ(pw2_matrix_close(matrix(t0).Interpolate(t1, 1), t1), 1)
    CHECK_EQ(pw2_matrix_close(matrix(t0).Interpolate(t1, 1.5), matrix(3, 6, MATRIX_TRANSLATE)), 1)

    var/matrix/rot0 = matrix()
    var/matrix/rot90 = matrix(90, MATRIX_ROTATE)
    var/matrix/rot_mid = matrix(rot0).Interpolate(rot90, 0.5)
    CHECK_EQ(pw2_matrix_close(rot_mid, matrix(45, MATRIX_ROTATE), 0.00001), 1)

    var/matrix/flip = matrix(-1, 0, 0, 0, -1, 0)
    CHECK_EQ(pw2_matrix_close(matrix(rot0).Interpolate(flip, 0), rot0, 0.00001), 1)
    CHECK_EQ(pw2_matrix_close(matrix(rot0).Interpolate(flip, 0.25), matrix(0.5, 0, 0, 0, 0.5, 0), 0.00001), 1)
    CHECK_EQ(pw2_matrix_close(matrix(rot0).Interpolate(flip, 0.5), matrix(0, 0, 0, 0, 0, 0), 0.00001), 1)
    CHECK_EQ(pw2_matrix_close(matrix(rot0).Interpolate(flip, 1), flip, 0.00001), 1)

/proc/pw2_trig_color_roundtrip_invariants()
    var/list/angles = list(-150, -90, -45, 0, 30, 90, 135, 180)
    for(var/a in angles)
        var/s = sin(a)
        var/c = cos(a)
        CHECK_EQ(abs(s * s + c * c - 1) <= 0.001, 1)
        var/back = arctan(c, s)
        CHECK_EQ(abs(back - a) <= 0.01, 1)

    var/hex_rgb = rgb(34, 102, 204)
    var/list/rgb_out = rgb2num(hex_rgb, COLORSPACE_RGB)
    CHECK_EQ(rgb_out.len, 3)
    CHECK_EQ(rgb_out[1], 34)
    CHECK_EQ(rgb_out[2], 102)
    CHECK_EQ(rgb_out[3], 204)

    var/hex_rgba = rgb(34, 102, 204, 128)
    var/list/rgba_out = rgb2num(hex_rgba, COLORSPACE_RGB)
    CHECK_EQ(rgba_out.len, 4)
    CHECK_EQ(rgba_out[1], 34)
    CHECK_EQ(rgba_out[2], 102)
    CHECK_EQ(rgba_out[3], 204)
    CHECK_EQ(rgba_out[4], 128)

    var/hex_hsv = rgb(210, 50, 80, , COLORSPACE_HSV)
    var/list/hsv_out = rgb2num(hex_hsv, COLORSPACE_HSV)
    CHECK_EQ(abs(hsv_out[1] - 210) <= 2, 1)
    CHECK_EQ(abs(hsv_out[2] - 50) <= 2, 1)
    CHECK_EQ(abs(hsv_out[3] - 80) <= 2, 1)

    var/hex_hsl = rgb(120, 60, 50, , COLORSPACE_HSL)
    var/list/hsl_out = rgb2num(hex_hsl, COLORSPACE_HSL)
    CHECK_EQ(abs(hsl_out[1] - 120) <= 2, 1)
    CHECK_EQ(abs(hsl_out[2] - 60) <= 2, 1)
    CHECK_EQ(abs(hsl_out[3] - 50) <= 2, 1)

#if DM_BUILD >= 1648
/proc/pw2_vector_geometry_invariants()
    var/vector/a = vector(2, -3, 5)
    var/vector/b = vector(-1, 4, 2)
    var/vector/ab = a.Cross(b)
    var/vector/ba = b.Cross(a)
    CHECK_EQ(ab ~= -ba, 1)
    CHECK_EQ(a.Dot(ab), 0)
    CHECK_EQ(b.Dot(ab), 0)

    var/vector/v2 = vector(3, -4)
    CHECK_EQ(turn(v2, 0) ~= v2, 1)
    var/vector/v90 = turn(vector(1, 0), 90)
    CHECK_EQ(abs(v90.x) <= 0.001, 1)
    CHECK_EQ(abs(v90.y - (-1)) <= 0.001, 1)
    var/vector/rt2 = turn(turn(v2, 37), -37)
    CHECK_EQ(abs(rt2.x - v2.x) <= 0.001, 1)
    CHECK_EQ(abs(rt2.y - v2.y) <= 0.001, 1)

    var/vector/v3 = vector(3, -4, 2)
    CHECK_EQ(turn(v3, vector(0, 0, 0)) ~= v3, 1)
    var/vector/rt3 = turn(turn(v3, vector(0, 0, 37)), vector(0, 0, -37))
    CHECK_EQ(abs(rt3.x - v3.x) <= 0.001, 1)
    CHECK_EQ(abs(rt3.y - v3.y) <= 0.001, 1)
    CHECK_EQ(abs(rt3.z - v3.z) <= 0.001, 1)
#endif
