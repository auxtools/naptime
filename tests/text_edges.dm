/proc/register_text_edges()
    test("text/unicode/search_char", /proc/check_te_unicode_search_char)
    test("text/unicode/span_char", /proc/check_te_unicode_span_char, 2763239)
    test("text/unicode/span_char_offset", /proc/check_te_unicode_span_char_offset)
    test("text/unicode/replace_char", /proc/check_te_unicode_replace_char)
    test("text/replace/start_past_end", /proc/check_te_replace_start_past_end, 2645392)
    test("text/replace/empty_needle", /proc/check_te_replace_empty_needle, 2646684)
    test("text/replace/cyrillic_case", /proc/check_te_replace_cyrillic_case, 2775421)
    test("text/bounds/find_replace_exact", /proc/check_te_bounds_find_replace_exact, 2651039)
    test("text/unicode/utf8_bounds", /proc/check_te_unicode_utf8_bounds, list(2518994, 2519009, 2775064))
    test("text/unicode/four_byte_slice", /proc/check_te_unicode_four_byte_slice, 2519752)
    test("text/unicode/partial_utf8_neighbors", /proc/check_te_unicode_partial_utf8_neighbors, 2519337)
    test("text/unicode/cedilla_ascii", /proc/check_te_unicode_cedilla_ascii, 2519007)
    test("text/unicode/splice_reversed", /proc/check_te_unicode_splice_reversed)
    test("text/intern/high_bytes", /proc/check_te_intern_high_bytes, 2502930)
    test("text/regex/replace_char", /proc/check_te_regex_replace_char, 2520089)
    test("text/regex/replace_char_state", /proc/check_te_regex_replace_char_state)
    test("text/regex/replacement_forms", /proc/check_te_regex_replacement_forms)
    test("text/regex/replace_callback_usr", /proc/check_te_regex_replace_callback_usr, 2785246)
    test("text/regex/features", /proc/check_te_regex_features, 2340645)
    test("text/regex/zero_width_global", /proc/check_te_regex_zero_width_global, 2051705)
    test("text/regex/lookbehind_escape", /proc/check_te_regex_lookbehind_escape, 2291810)
    test("text/regex/case_unicode_alternation", /proc/check_te_regex_case_unicode_alternation, 2776427)
    test("text/regex/global_find_start", /proc/check_te_regex_global_find_start, 2885674)
    test("text/regex/latin1_range", /proc/check_te_regex_latin1_range, 2578488)
    test("text/regex/quantifier_lookahead_case", /proc/check_te_regex_quantifier_lookahead_case, 2472413)
    test("text/regex/anchored_alternation", /proc/check_te_regex_anchored_alternation, 2338673)
    test("text/regex/noncapturing_nested_plus", /proc/check_te_regex_noncapturing_nested_plus, 2338289)
    test("text/regex/group_list_type", /proc/check_te_regex_group_list_type, 2233113)
    test("text/regex/replace_text_return", /proc/check_te_regex_replace_text_return, 2027070)
    test("text/regex/negated_class_newline", /proc/check_te_regex_negated_class_newline, 2046718)
    test("text/replace/empty_and_md5_needle", /proc/check_te_replace_empty_and_md5_needle, 2525611)
    test("text/split/regex_nested_group", /proc/check_te_split_regex_nested_group, 2554601)
    test("text/split/empty_delimiter", /proc/check_te_split_empty_delimiter, 2553696)
    test("text/split/empty_regex", /proc/check_te_split_empty_regex, 2553696)
    test("text/format/jointext_bounds", /proc/check_te_format_jointext_bounds, 2449459)
    test("text/convert/numbers", /proc/check_te_convert_numbers)
    test("text/convert/text2path_builtins", /proc/check_te_convert_text2path_builtins, 2336738)
    test("text/compare/edges", /proc/check_te_compare_edges, 2539498)
    test("text/compare/cyrillic_sort", /proc/check_te_compare_cyrillic_sort, 2526713)
    test("text/encoding/html_edges", /proc/check_te_encoding_html_edges)
    test("text/encoding/html_nontext", /proc/check_te_encoding_html_nontext, 2359834)
    test("text/encoding/url_params", /proc/check_te_encoding_url_params)
    test("text/encoding/url_period", /proc/check_te_encoding_url_period, 2702498)
    test("text/encoding/url_macros", /proc/check_te_encoding_url_macros, 2359097)
    test("text/encoding/digests_file", /proc/check_te_encoding_digests_file, list(2526118, 2662996))
    test("json/flags", /proc/check_te_json_flags, 2520870)
    test("json/strict_special_numbers", /proc/check_te_json_strict_special_numbers)
    test("json/edges", /proc/check_te_json_edges)
    test("json/duplicate_keys", /proc/check_te_json_duplicate_keys, list(2520870, 2693272))
    test("json/unicode/cyrillic", /proc/check_te_json_unicode_cyrillic, 2648073)
    test("json/unicode/codepoints_roundtrip", /proc/check_te_json_unicode_codepoints_roundtrip, 2517569)
    test("json/encode/mixed_numeric_keys", /proc/check_te_json_encode_mixed_numeric_keys, 2459160)
    test("json/encode/mixed_null_key", /proc/check_te_json_encode_mixed_null_key, 2459160)
    test("json/encode/vars_object", /proc/check_te_json_encode_vars_object, 2370368)
    test("json/encode/nested_depth", /proc/check_te_json_encode_nested_depth, 2988195)
    test("json/decode/trailing_whitespace", /proc/check_te_json_decode_trailing_whitespace, 2305098)
    test("json/encode/unicode_valid", /proc/check_te_json_encode_unicode_valid, list(2124748, 2215619))
    test("json/decode/single_quotes_in_string", /proc/check_te_json_decode_single_quotes_in_string, 2100053)
    test("json/decode/strict_vs_permissive", /proc/check_te_json_decode_strict_vs_permissive, 2301891)

/datum/te_named
    var/name = "widget"

/proc/te_replace_text_cb(found)
    return "([found])"

/proc/te_replace_regex_cb(match, g1, g2)
    return "[g2]:[g1]:[match]"

var/te_regex_cb_seen_usr

/proc/te_replace_regex_usr_cb(match)
    te_regex_cb_seen_usr = usr
    return "OK"

/proc/check_te_unicode_search_char()
    var/emoji = ascii2text(128512)
    var/s = "é中[emoji]aBÉab"
    CHECK_EQ(findtextEx(s, "ab"), 14)
    CHECK_EQ(findtextEx_char(s, "ab"), 7)
    CHECK_EQ(findtextEx_char(s, "aB"), 4)
    CHECK_EQ(findtextEx_char(s, "é", 2), 0)
    CHECK_EQ(findtextEx_char(s, "É", 2), 6)
    CHECK_EQ(findtextEx_char(s, "ab", 1, 8), 0)
    CHECK_EQ(findtextEx_char(s, "ab", 1, 9), 7)
    CHECK_EQ(findtextEx_char(s, "ab", -2), 7)
    CHECK_EQ(findtextEx_char(s, "aB", 1, -3), 4)
    CHECK_EQ(findtextEx_char(s, "aB", 1, -4), 0)
    CHECK_EQ(findtext_char(s, "é", 2), 6)
    CHECK_EQ(findtext_char(s, "ab", 5), 7)
    CHECK_EQ(findtext_char(s, regex(@"[A-Z]")), 5)
    CHECK_EQ(findtextEx_char(s, regex(@"[a-z]+"), 4), 4)

    var/s2 = "é中aBÉabé"
    CHECK_EQ(findlasttext(s2, "ab"), 10)
    CHECK_EQ(findlasttext_char(s2, "ab"), 6)
    CHECK_EQ(findlasttext_char(s2, "ab", 6), 6)
    CHECK_EQ(findlasttext_char(s2, "ab", 5), 3)
    CHECK_EQ(findlasttext_char(s2, "ab", -3), 6)
    CHECK_EQ(findlasttext_char(s2, "ab", -4), 3)
    CHECK_EQ(findlasttext_char(s2, "ab", 0, 7), 0)
    CHECK_EQ(findlasttext_char(s2, "ab", 0, 6), 6)
    CHECK_EQ(findlasttext_char(s2, "é"), 8)
    CHECK_EQ(findlasttext_char(s2, "é", 7), 5)
    CHECK_EQ(findlasttext_char(s2, "é", -2, 2), 5)
    CHECK_EQ(findlasttext_char(s2, "é", -5, 2), 0)

    CHECK_EQ(findlasttextEx(s2, "ab"), 10)
    CHECK_EQ(findlasttextEx_char(s2, "ab"), 6)
    CHECK_EQ(findlasttextEx_char(s2, "aB"), 3)
    CHECK_EQ(findlasttextEx_char(s2, "ab", 6), 6)
    CHECK_EQ(findlasttextEx_char(s2, "ab", 5), 0)
    CHECK_EQ(findlasttextEx_char(s2, "é"), 8)
    CHECK_EQ(findlasttextEx_char(s2, "é", 7), 1)
    CHECK_EQ(findlasttextEx_char(s2, "É"), 5)
    CHECK_EQ(findlasttextEx_char(s2, "É", 0, 6), 0)
    CHECK_EQ(findlasttextEx_char(s2, "É", -3, -5), 5)
    CHECK_EQ(findlasttextEx_char(s2, "ab", -1, -3), 6)

/proc/check_te_unicode_span_char()
    var/emoji = ascii2text(128512)
    var/s = "é中[emoji]aÉb"
    CHECK_EQ(spantext(s, "é中[emoji]"), 9)
    CHECK_EQ(spantext_char(s, "é中[emoji]"), 3)
    CHECK_EQ(spantext_char(s, "é中[emoji]a"), 4)
    CHECK_EQ(spantext_char(s, "é中[emoji]aé"), 4)
    CHECK_EQ(spantext_char(s, "É中"), 0)
    CHECK_EQ(spantext_char(s, ""), 0)

    CHECK_EQ(nonspantext(s, "aÉ"), 9)
    CHECK_EQ(nonspantext_char(s, "aÉ"), 3)
    CHECK_EQ(nonspantext_char(s, "AÉ"), 4)
    CHECK_EQ(nonspantext_char(s, "é"), 0)
    CHECK_EQ(nonspantext_char(s, "É"), 4)
    CHECK_EQ(nonspantext_char(s, ""), 6)

    CHECK_EQ(spantext_char("aaBBc", "B", 3), 2)
    CHECK_EQ(spantext_char("aaBBc", "b", 3), 0)
    CHECK_EQ(spantext_char("aaBBc", "Bc", -3), 3)
    CHECK_EQ(nonspantext_char("aaBBc", "c", 3), 2)
    CHECK_EQ(nonspantext_char("aaBBc", "C", -3), 3)
    var/branch_hit = 0
    if(spantext_char("a", "b", -3))
        branch_hit = 1
    CHECK_EQ(branch_hit, 0)

/proc/check_te_unicode_span_char_offset()
    CHECK_EQ(spantext_char("é中abcd", "abcd", 3), 4)
    CHECK_EQ(nonspantext_char("é中abcd", "z", 3), 4)
    CHECK_EQ(spantext_char("abé中", "é中", 3), 2)
    CHECK_EQ(nonspantext_char("abé中", "z", 3), 2)
    CHECK_EQ(spantext_char("é中aÉb", "aÉb", -3), 3)
    CHECK_EQ(nonspantext_char("é中aÉb", "Z", -3), 3)

/proc/check_te_unicode_replace_char()
    var/s = "é中abABab"
    CHECK_EQ(replacetext(s, "ab", "x", 6, 10), "é中xXab")
    CHECK_EQ(replacetext_char(s, "ab", "x", 3, 7), "é中xXab")
    CHECK_EQ(replacetext_char(s, "ab", "x", 5), "é中abXx")
    CHECK_EQ(replacetext_char(s, "ab", "x", -4, -2), "é中abXab")
    CHECK_EQ(replacetext_char("é中Éé", "é", "z", 3), "é中Zz")
    CHECK_EQ(replacetext_char(s, "ab", /proc/te_replace_text_cb, 3, 7), "é中(ab)(AB)ab")

    CHECK_EQ(replacetextEx(s, "ab", "x", 6, 10), "é中xABab")
    CHECK_EQ(replacetextEx_char(s, "ab", "x", 3, 7), "é中xABab")
    CHECK_EQ(replacetextEx_char(s, "ab", "x", 5), "é中abABx")
    CHECK_EQ(replacetextEx_char(s, "AB", "x", -4, -2), "é中abxab")
    CHECK_EQ(replacetextEx_char("é中Éé", "é", "z", 3), "é中Éz")
    CHECK_EQ(replacetextEx_char("é中Éé", "É", "z", 1, 4), "é中zé")
    CHECK_EQ(replacetextEx_char(s, "AB", /proc/te_replace_text_cb, 3, 7), "é中ab(AB)ab")

/proc/check_te_replace_start_past_end()
    CHECK_EQ(replacetext("aaabbb", "bbb", "aaa", 8), "aaabbb")
    CHECK_EQ(replacetext("aaabbb", "bbb", "aaa", 7), "aaabbb")
    CHECK_EQ(replacetext("aaabbb", "bbb", "aaa", 4), "aaaaaa")
    CHECK_EQ(replacetextEx("aaabbb", "bbb", "aaa", 8), "aaabbb")
    CHECK_EQ(replacetext_char("é中ab", "ab", "x", 8), "é中ab")
    CHECK_EQ(replacetextEx_char("é中ab", "ab", "x", 8), "é中ab")

/proc/check_te_unicode_utf8_bounds()
    var/emoji = ascii2text(128512)
    var/s = "aé中[emoji]"
    CHECK_EQ(length(s), 10)
    CHECK_EQ(length_char(s), 4)
    CHECK_EQ(text2ascii(s, 1), 97)
    CHECK_EQ(text2ascii(s, 2), 233)
    CHECK_EQ(text2ascii(s, 4), 20013)
    CHECK_EQ(text2ascii(s, 7), 128512)
    CHECK_EQ(text2ascii_char(s, 1), 97)
    CHECK_EQ(text2ascii_char(s, 2), 233)
    CHECK_EQ(text2ascii_char(s, 3), 20013)
    CHECK_EQ(text2ascii_char(s, 4), 128512)
    CHECK_EQ(text2ascii_char(s, 5), 0)
    CHECK_EQ(text2ascii(s, 11), 0)

    CHECK_EQ(s[1], "a")
    CHECK_EQ(s[2], "é")
    CHECK_EQ(text2ascii(s[3]), 65533)
    CHECK_EQ(text2ascii(copytext(s, 2, 3)), 65533)
    CHECK_EQ(text2ascii(copytext(s, 5, 7)), 65533)

    CHECK_EQ(splicetext("abcdef", -2, 0, "!"), "abcd!")
    CHECK_EQ(splicetext("abcdef", 2, 5), "aef")
    CHECK_EQ(splicetext("abc", 10, 20, "!"), "abc!")
    CHECK_EQ(splicetext("abc", -20, -10, "!"), "!abc")
    CHECK_EQ(splicetext_char("é中ab", -2, -1), "é中b")
    CHECK_EQ(splicetext_char("é中ab", 2, 3), "éab")
    CHECK_EQ(splicetext_char("é中ab", 10, 20, "!"), "é中ab!")
    CHECK_EQ(splicetext_char("é中ab", -20, -10, "!"), "!é中ab")

    CHECK_EQ(splittext_char("é中a:b:c", ":", 4, 5).Join("|"), "é中a|b:c")
    CHECK_EQ(splittext_char("é中a:b:c", ":", -4, -3, 1).Join("|"), "é中a|:|b:c")
    CHECK_EQ(splittext_char("é中a:b:c", ":", 4, 7).Join("|"), "é中a|b|c")
    CHECK_EQ(splittext_char("", ":").len, 0)

/proc/check_te_unicode_splice_reversed()
    var/out
    CHECK_CALL(out = splicetext("abcdef", 4, 2, "!"))
    CHECK_EQ(out, "a!def")
    CHECK_EQ(splicetext_char("é中ab", 4, 2, "!"), "é!b")

/proc/check_te_regex_replace_char()
    var/s = "é中ab中ab"
    var/regex/rg = regex("ab", "g")
    CHECK_EQ(rg.Replace(s, "X", 6, 9), "é中X中ab")
    CHECK_EQ(rg.Replace_char(s, "X", 3, 6), "é中X中ab")
    CHECK_EQ(rg.Replace(s, "X", 6, 7), "é中X中ab")
    CHECK_EQ(rg.Replace_char(s, "X", 3, 4), "é中X中ab")
    CHECK_EQ(rg.Replace_char(s, "X", 4, 7), "é中ab中X")
    CHECK_EQ(rg.Replace_char(s, "X", 4, 6), "é中ab中ab")
    CHECK_EQ(rg.Replace_char(s, "X", -2), "é中ab中X")

    var/regex/r1 = regex("ab")
    var/out1 = r1.Replace(s, "123")
    CHECK_EQ(out1, "é中123中ab")
    CHECK_EQ(r1.index, 6)
    CHECK_EQ(r1.next, 9)
    CHECK_EQ(r1.text, out1)
    CHECK_EQ(r1.match, null)

    var/regex/rfg = regex("ab", "g")
    CHECK_EQ(rfg.Find_char(s), 3)
    CHECK_EQ(rfg.index, 3)
    CHECK_EQ(rfg.next, 5)
    CHECK_EQ(rfg.match, "ab")
    CHECK_EQ(rfg.Find_char(s), 6)
    CHECK_EQ(rfg.index, 6)
    CHECK_EQ(rfg.next, 8)

/proc/check_te_regex_replace_char_state()
    var/s = "é中ab中ab"
    var/regex/r = regex("ab")
    var/out = r.Replace_char(s, "123")
    CHECK_EQ(out, "é中123中ab")
    CHECK_EQ(r.text, out)
    CHECK_EQ(r.index, 3)
    CHECK_EQ(r.next, 6)

/proc/check_te_regex_replacement_forms()
    var/regex/r = regex(@"([a-z]+)-([0-9]+)")
    var/tok = @"[$0|$&|$`|$'|$$|$2=$1]"
    CHECK_EQ(r.Replace("pre a-7 post", tok), @"pre [a-7|a-7|pre | post|$|7=a] post")
    CHECK_EQ(r.Replace("pre a-7 post", /proc/te_replace_regex_cb), "pre 7:a:a-7 post")
    var/regex/rg = regex(@"([a-z]+)-([0-9]+)", "g")
    CHECK_EQ(rg.Replace_char("é a-1 b-2", /proc/te_replace_regex_cb, 3, 8), "é 1:a:a-1 2:b:b-2")

    CHECK_EQ(replacetext("One ONE one", "one", "two"), "Two TWO two")
    CHECK_EQ(replacetext("One ONE one", "One", "two"), "two two two")
    CHECK_EQ(replacetext("One ONE one", "one", /proc/te_replace_text_cb), "(One) (ONE) (one)")
    CHECK_EQ(replacetextEx("One ONE one", "one", /proc/te_replace_text_cb), "One ONE (one)")
    CHECK_EQ(replacetext("aB ab", regex("ab"), "X"), "aB X")
    CHECK_EQ(replacetextEx("aB ab", regex("ab", "ig"), "X"), "X X")

    var/meta = @/^$.*+?()[]{}|\/
    CHECK_EQ(REGEX_QUOTE("a.b+"), @"a\.b\+")
    var/regex/q = regex(REGEX_QUOTE(meta))
    CHECK_EQ(q.Find("x[meta]y"), 2)
    CHECK_EQ(q.match, meta)
    CHECK_EQ(q.Replace("x[meta]y", REGEX_QUOTE_REPLACEMENT("$0$&$$$1")), "x$0$&$$$1y")

/proc/check_te_regex_replace_callback_usr()
    var/mob/actor = new
    var/prev = usr
    te_regex_cb_seen_usr = null
    usr = actor
    var/regex/r = regex("x")
    var/out = r.Replace("axb", /proc/te_replace_regex_usr_cb)
    usr = prev
    CHECK_EQ(out, "aOKb")
    CHECK_EQ(te_regex_cb_seen_usr == actor, 1)
    te_regex_cb_seen_usr = null
    del actor

/proc/check_te_regex_features()
    var/ml = "abc\ndef\nghi"
    var/regex/rm = regex("^def$", "m")
    var/regex/rnom = regex("^def$")
    CHECK_EQ(rm.Find(ml), 5)
    CHECK_EQ(rnom.Find(ml), 0)
    CHECK_EQ(regex(@"\Adef", "m").Find(ml), 0)
    CHECK_EQ(regex(@"def\Z", "m").Find(ml), 0)
    CHECK_EQ(regex(@"\Aabc", "m").Find(ml), 1)
    CHECK_EQ(regex(@"ghi\Z", "m").Find(ml), 9)

    var/regex/greedy = regex("<.+>")
    var/regex/lazy = regex("<.+?>")
    CHECK_EQ(greedy.Find("<a><b>"), 1)
    CHECK_EQ(greedy.match, "<a><b>")
    CHECK_EQ(lazy.Find("<a><b>"), 1)
    CHECK_EQ(lazy.match, "<a>")

    var/regex/backref = regex(@"(?:a|b)(\w)\1")
    CHECK_EQ(backref.Find("axxb"), 1)
    CHECK_EQ(backref.group.len, 1)
    CHECK_EQ(backref.group[1], "x")

    CHECK_EQ(regex("foo(?=bar)").Find("foobaz foobar"), 8)
    CHECK_EQ(regex("foo(?!bar)").Find("foobar foobaz"), 8)
    CHECK_EQ(regex("(?<=pre)hit").Find("nohit prehit"), 10)

    CHECK_EQ(regex(@"\b\l+\b").Find("123 abc 456"), 5)
    CHECK_EQ(regex(@"\x41\u00e9").Find("zAéz"), 2)

    var/regex/rg = regex(@"[a-z]+", "g")
    CHECK_EQ(rg.Find("aa bb"), 1)
    CHECK_EQ(rg.Find("aa bb"), 4)
    CHECK_EQ(rg.Find("cc dd"), 1)
    CHECK_EQ(rg.Find("cc dd", 4), 4)
    rg.name = "zzz"
    rg.flags = ""
    CHECK_EQ(rg.Find("ee ff"), 1)
    CHECK_EQ(rg.Find("ee ff"), 4)

    var/list/parts = splittext("a1b2c", regex(@"(\d)(x)?"))
    CHECK_EQ(parts.len, 7)
    CHECK_EQ(parts[1], "a")
    CHECK_EQ(parts[2], "1")
    CHECK_EQ(parts[3], null)
    CHECK_EQ(parts[4], "b")
    CHECK_EQ(parts[5], "2")
    CHECK_EQ(parts[6], null)
    CHECK_EQ(parts[7], "c")

    var/list/parts2 = splittext("a1b", regex(@"(\d)"), 1, 0, 1)
    CHECK_EQ(parts2.len, 4)
    CHECK_EQ(parts2[1], "a")
    CHECK_EQ(parts2[2], "1")
    CHECK_EQ(parts2[3], "1")
    CHECK_EQ(parts2[4], "b")

    var/bad_rejected = 0
    var/bad_res
    try
        bad_res = regex(@"[unclosed")
    catch(var/exception/e)
        bad_rejected = istype(e)
    CHECK_EQ(bad_res, null)
    CHECK_EQ(bad_rejected, 1)

/proc/check_te_regex_zero_width_global()
    CHECK_EQ(replacetext("aaaaaaaa", regex(""), "N"), "Naaaaaaaa")
    CHECK_EQ(replacetext("Hello_World", regex("_*", "g"), ""), "HelloWorld")
    CHECK_EQ(replacetext("aaaaaaaa", regex("()", "g"), "N"), "NaNaNaNaNaNaNaNaN")
    var/regex/r = regex("()", "g")
    var/list/positions = list()
    var/steps = 0
    while(steps < 10 && r.Find("hi"))
        positions += r.index
        steps++
    CHECK_EQ(positions.Join(","), "1,2,3")

/proc/check_te_regex_lookbehind_escape()
    var/regex/r = regex(@"(?<!\\)\*(.*?)(?<!\\)\*", "g")
    CHECK_EQ(r.Replace(@"a *hi* \*no\* *ok*", @"[$1]"), @"a [hi] \*no\* [ok]")

/proc/check_te_regex_case_unicode_alternation()
    var/regex/r = regex("(tbh|tfw)", "i")
    CHECK_EQ(r.Find("try to keep it with ö"), 0)
    CHECK_EQ(r.Find("keep TBH with ö"), 6)

/proc/check_te_regex_global_find_start()
    var/regex/explicit_r = regex(@"[a-z]+", "g")
    var/first_match = explicit_r.Find("aa bb", 1)
    CHECK_EQ(first_match, 1)
    CHECK_EQ(explicit_r.Find("aa bb", 1), 1)
    var/regex/auto_r = regex(@"[a-z]+", "g")
    CHECK_EQ(auto_r.Find("aa bb"), 1)
    CHECK_EQ(auto_r.Find("aa bb"), 4)
    auto_r.next = 1
    CHECK_EQ(auto_r.Find("aa bb"), 1)

/proc/check_te_convert_numbers()
    var/sci1 = num2text(12, 1)
    CHECK_EQ(findtext(sci1, "e+") > 0, 1)
    CHECK_EQ(text2num(sci1), 10)
    var/sci6 = num2text(1234567)
    CHECK_EQ(findtext(sci6, "1.23457e+") == 1, 1)
    CHECK_EQ(num2text(1234567, 7), "1234567")
    CHECK_EQ(num2text(0), "0")
    CHECK_EQ(num2text(-42), "-42")
    CHECK_EQ(num2text(15.9, 4, 16), "000f")
    CHECK_EQ(num2text(35, 2, 36), "0z")
    CHECK_EQ(num2text(8, 3, 8), "010")

    CHECK_EQ(text2num("  -3.5e2x"), -350)
    CHECK_EQ(text2num("+12"), 12)
    CHECK_EQ(text2num("10110", 2), 22)
    CHECK_EQ(text2num("z", 36), 35)
    CHECK_EQ(text2num("Z", 36), 35)
    CHECK_EQ(text2num("1fG", 16), 31)
    CHECK_EQ(text2num(""), null)
    CHECK_EQ(text2num("   "), null)
    CHECK_EQ(text2num("g", 16), null)

    var/bad_radix = 0
    var/bad_num
    try
        bad_num = text2num("10", 1)
    catch(var/exception/e1)
        bad_radix = istype(e1)
    CHECK_EQ(bad_num, null)
    CHECK_EQ(bad_radix, 1)

    var/bad_radix2 = 0
    try
        bad_num = text2num("10", 37)
    catch(var/exception/e2)
        bad_radix2 = istype(e2)
    CHECK_EQ(bad_radix2, 1)

    CHECK_EQ(text2path("/datum"), /datum)
    CHECK_EQ(text2path("/datum/te_named"), /datum/te_named)
    CHECK_EQ(text2path(""), null)
    CHECK_EQ(text2path("datum"), null)
    CHECK_EQ(text2path("/datum/no_such_te_type"), null)


/proc/check_te_compare_edges()
    CHECK_EQ(cmptext("\proper Alice", "alice"), 1)
    CHECK_EQ(cmptext("\improper Box", "box"), 1)
    CHECK_EQ(cmptextEx("\proper Alice", "Alice"), 0)
    CHECK_EQ(cmptext("a", "A", "b"), 0)
    CHECK_EQ(cmptextEx("a", "a", "A"), 0)

    CHECK_EQ(sorttext("a", "A"), 0)
    CHECK_EQ(sorttextEx("a", "a"), 0)
    CHECK_EQ(sorttextEx("Z", "a"), 1)
    CHECK_EQ(sorttext("c", "B", "a"), -1)
    CHECK_EQ(sorttext("a", "c", "b"), 0)

    CHECK_EQ(uppertext("éñпривет"), "ÉÑПРИВЕТ")
    CHECK_EQ(lowertext("ÉÑПРИВЕТ"), "éñпривет")

    var/nbsp = ascii2text(160)
    var/emspace = ascii2text(8195)
    var/ideospace = ascii2text(12288)
    CHECK_EQ(trimtext("[nbsp][emspace]a b[ideospace]"), "a b")

    CHECK_EQ(ckey("A_b-C 1!"), "abc1")
    CHECK_EQ(ckeyEx("A_b-C 1!"), "A_b-C1")

    var/list/vals = list(1, null, "x", 4)
    CHECK_EQ(jointext(vals, ",", -2), "x,4")
    CHECK_EQ(jointext(vals, ",", 1, -1), "1,,x")
    CHECK_EQ(jointext(list(), ","), "")
    CHECK_EQ(jointext(list(7), ","), "7")
    CHECK_EQ(vals.Join("-"), jointext(vals, "-"))

    CHECK_EQ(text("[]\th []\s", 3, 2), "3rd 2s")
    CHECK_EQ(addtext("", 1, "b", null), "b")

/proc/check_te_encoding_html_edges()
    CHECK_EQ(html_encode("\red <b>\"a&b\" 'c'</b>"), "&lt;b&gt;&#34;a&amp;b&#34; &#39;c&#39;&lt;/b&gt;")

    var/url_enc = html_encode("visit http://example.com/?a=1&b=2 & <ok>")
    CHECK_EQ(findtextEx(url_enc, "http://example.com/?a=1&b=2") > 0, 1)
    CHECK_EQ(findtextEx(url_enc, "&amp; &lt;ok&gt;") > 0, 1)

    CHECK_EQ(html_decode("&amp;&lt;&gt;&quot;&copy;"), "&<>\"©")
    CHECK_EQ(html_decode("&#38;&#169;&#254;"), "&©þ")
    CHECK_EQ(html_decode("&#x26;&#xE9;"), "&é")
    CHECK_EQ(html_decode("&amp;lt;"), "&lt;")
    CHECK_EQ(html_decode("&notanentity;"), "&notanentity;")

/proc/check_te_encoding_url_params()
    CHECK_EQ(url_encode("a b/c?d=1&e=2"), "a+b%2fc%3fd%3d1%26e%3d2")
    CHECK_EQ(url_encode("http://example.com/a b?x=1&y=%20", 1), "http://example.com/a%20b?x=1&y=%20")
    CHECK_EQ(url_decode("a+b%20%2b%2B%c3%a9"), "a b ++é")

    var/list/p = params2list("flag&empty=&plus=a%2Bb+c")
    CHECK_EQ("flag" in p, 1)
    CHECK_EQ(p["flag"], "")
    CHECK_EQ("empty" in p, 1)
    CHECK_EQ(p["empty"], "")
    CHECK_EQ(p["plus"], "a+b c")

    var/datum/te_named/obj = new
    CHECK_EQ(list2params(list("a" = "x y", "b" = "1&2")), "a=x+y&b=1%262")
    var/encoded = list2params(list("obj" = obj, "u" = "é&="))
    var/list/decoded = params2list(encoded)
    CHECK_EQ(locate(decoded["obj"]), obj)
    CHECK_EQ(decoded["u"], "é&=")
    del obj

/proc/check_te_encoding_digests_file()
    var/path = "naptime_digest_[world.process].tmp"
    var/exists = fexists(path)
    CHECK_EQ(exists, 0)
    if(exists)
        return
    text2file("abc", path)
    var/f = file(path)
    var/windows = world.system_type == "MS Windows"
    CHECK_EQ(md5(f), windows ? "c13b6afecf97ea6b38d21a8f5167fa1e" : "0bee89b07a248e27c83fc3d5951213c1")
    CHECK_EQ(sha1(f), windows ? "34d4150adc3347f1dd8ce19fdf65b74d971ab602" : "03cfd743661f07975fa2f1220c5194cbaff48451")
    CHECK_EQ(md5(f) != md5(path), 1)
    CHECK_EQ(sha1(f) != sha1(path), 1)
    CHECK_EQ(fdel(path), 1)
    CHECK_EQ(md5(file(path)), null)
    CHECK_EQ(sha1(file(path)), null)
    CHECK_EQ(md5(123), null)
    CHECK_EQ(sha1(123), null)
    CHECK_EQ(md5(null), null)
    CHECK_EQ(sha1(list()), null)
    CHECK_EQ(md5("é"), "66ddcd97cfdeabb2f6fb8a999b4bc76f")
    CHECK_EQ(sha1("é"), "bf15be717ac1b080b4f1c456692825891ff5073d")

/proc/check_te_json_flags()
    var/pretty = json_encode(list("a" = list(1, 2), "b" = list()), JSON_PRETTY_PRINT)
    CHECK_EQ(findtextEx(pretty, "\n\t") > 0, 1)
    CHECK_EQ(findtextEx(pretty, "\[\]") > 0, 1)
    CHECK_EQ(json_decode(pretty)["a"][2], 2)

    var/list/lenient = json_decode("{a:1, 2:\"two\", /* c */ \"b\":Infinity, \"c\":-Infinity, \"d\":NaN} // end")
    CHECK_EQ(lenient["a"], 1)
    CHECK_EQ(lenient["2"], "two")
    CHECK_EQ(isnum(lenient["b"]), 1)
    CHECK_EQ(json_encode(lenient["b"]), "{\"__number__\":\"Infinity\"}")
    CHECK_EQ(isnum(lenient["c"]), 1)
    CHECK_EQ(json_encode(lenient["c"]), "{\"__number__\":\"-Infinity\"}")
    CHECK_EQ(isnum(lenient["d"]), 1)
    CHECK_EQ(json_encode(lenient["d"]), "{\"__number__\":\"NaN\"}")

    var/num_inf = json_decode("{\"__number__\":\"Infinity\"}")
    var/num_nan = json_decode("{\"__number__\":\"NaN\"}")
    CHECK_EQ(isnum(num_inf), 1)
    CHECK_EQ(json_encode(num_inf), "{\"__number__\":\"Infinity\"}")
    CHECK_EQ(isnum(num_nan), 1)
    CHECK_EQ(json_encode(num_nan), "{\"__number__\":\"NaN\"}")

    var/ignored
    var/strict_unquoted = 0
    try
        ignored = json_decode("{a:1}", JSON_STRICT)
    catch(var/exception/e1)
        strict_unquoted = istype(e1)
    CHECK_EQ(ignored, null)
    CHECK_EQ(strict_unquoted, 1)

    var/strict_inf = 0
    try
        ignored = json_decode("Infinity", JSON_STRICT)
    catch(var/exception/e2)
        strict_inf = istype(e2)
    CHECK_EQ(strict_inf, 1)

    var/strict_numkey = 0
    try
        ignored = json_decode("{1:2}", JSON_STRICT)
    catch(var/exception/e3)
        strict_numkey = istype(e3)
    CHECK_EQ(strict_numkey, 1)

    var/strict_comment = 0
    try
        ignored = json_decode("/* c */ {\"a\":1}", JSON_STRICT)
    catch(var/exception/e4)
        strict_comment = istype(e4)
    CHECK_EQ(strict_comment, 1)

    var/list/strict_with_comments = json_decode("/* c */ {\"a\":1} // end", JSON_STRICT | JSON_ALLOW_COMMENTS)
    CHECK_EQ(strict_with_comments["a"], 1)

/proc/check_te_json_strict_special_numbers()
    var/inf_val = json_decode("{\"__number__\":\"Infinity\"}", JSON_STRICT)
    var/nan_val = json_decode("{\"__number__\":\"NaN\"}", JSON_STRICT)
    CHECK_EQ(isnum(inf_val), 1)
    CHECK_EQ(islist(inf_val), 0)
    CHECK_EQ(isnum(nan_val), 1)
    CHECK_EQ(islist(nan_val), 0)

/proc/check_te_json_edges()
    var/list/direct = list(1)
    direct += list(direct)
    CHECK_EQ(json_encode(direct), "\[1,null\]")

    var/list/nested = list(1)
    var/list/inner = list(nested)
    nested += list(inner)
    CHECK_EQ(json_encode(nested), "\[1,\[null\]\]")

    var/matrix/m = matrix(1, 2, 3, 4, 5, 6)
    CHECK_EQ(json_encode(m), "\[1,2,3,4,5,6\]")
    CHECK_EQ(json_encode(m, JSON_PRETTY_PRINT), "\[1, 2, 3, 4, 5, 6\]")

    var/datum/te_named/d = new
    CHECK_EQ(json_encode(d), "\"widget\"")
    CHECK_EQ(json_encode("\red hi"), "\"hi\"")
    del d

    var/emoji = ascii2text(128512)
    CHECK_EQ(json_decode("\"\\u00e9\\u4e2d\\uD83D\\uDE00\""), "é中[emoji]")

    CHECK_EQ(json_decode("{\"a\":1} extra"), null)
    CHECK_EQ(json_decode("{\"a\":1} extra", JSON_STRICT), null)

/proc/check_te_replace_empty_needle()
    CHECK_EQ(replacetext("aaabbbccc", , "ZZZ", 7), "aaabbbZZZcZZZcZZZc")
    CHECK_EQ(replacetext("aaabbbccc", "", "ZZZ", 7), "aaabbbZZZcZZZcZZZc")

/proc/check_te_replace_cyrillic_case()
    CHECK_EQ(replacetext("Работа робота", "р", "хс"), "Хсабота хсобота")
    CHECK_EQ(replacetext_char("Работа робота", "р", "хс"), "Хсабота хсобота")

/proc/check_te_bounds_find_replace_exact()
    CHECK_EQ(replacetext("abcdefg", "cde", "___", 3, 6), "ab___fg")
    CHECK_EQ(replacetext("abcdefg", "cde", "___", 3, 5), "abcdefg")
    CHECK_EQ(replacetext("abcdefg", "cde", "___", -5, -2), "ab___fg")
    CHECK_EQ(replacetext("abcde", "cde", "___", 1, 6), "ab___")
    CHECK_EQ(replacetext("abcde", "cde", "___", 1, 0), "ab___")
    CHECK_EQ(replacetext("abcdefg", regex("cde"), "___", 4), "abcdefg")
    CHECK_EQ(replacetext("abcdefg", regex("cde"), "___", 1, 4), "ab___fg")
    CHECK_EQ(findtext("abcdefg", regex("cde"), 1, 3), 0)
    CHECK_EQ(findtext("abcdefg", regex("cde"), 1, 4), 3)
    CHECK_EQ(findtext("abcdefg", "cde", 1, 5), 0)
    CHECK_EQ(findtext("abcdefg", "cde", 1, 6), 3)

/proc/check_te_unicode_four_byte_slice()
    var/pile = ascii2text(128169)
    var/part = copytext(pile, 1, 2)
    CHECK_EQ(length(part) > 0, 1)
    CHECK_EQ(text2ascii(part), 65533)

/proc/check_te_unicode_partial_utf8_neighbors()
    var/left = copytext("Aé", 1, 3)
    CHECK_EQ(left[1], "A")
    CHECK_EQ(text2ascii_char(left, 2), 65533)
    var/right = copytext("¡B", 2)
    CHECK_EQ(text2ascii_char(right, 1), 65533)
    CHECK_EQ(copytext_char(right, 2, 3), "B")

/proc/check_te_unicode_cedilla_ascii()
    var/lower = "ç"
    var/upper = "Ç"
    CHECK_EQ(text2ascii("ç"), 231)
    CHECK_EQ(text2ascii("ç", 1), 231)
    CHECK_EQ(text2ascii(lower), 231)
    CHECK_EQ(text2ascii(lower, 1), 231)
    CHECK_EQ(text2ascii("Ç"), 199)
    CHECK_EQ(text2ascii("Ç", 1), 199)
    CHECK_EQ(text2ascii(upper), 199)
    CHECK_EQ(text2ascii(upper, 1), 199)

/proc/check_te_intern_high_bytes()
    var/list/pool = list()
    var/list/assoc = list()
    var/list/tags = list("alpha", "lightreplacer0", "lightreplacer1", ascii2text(233), ascii2text(1056), ascii2text(128512))
    for(var/i in 1 to tags.len)
        var/s = "hb_[tags[i]]_[i]"
        pool += s
        assoc[s] = i
    for(var/i in 1 to tags.len)
        var/rebuilt = "hb_" + tags[i] + "_[i]"
        CHECK_EQ(rebuilt == pool[i], 1)
        CHECK_EQ(rebuilt in pool, 1)
        CHECK_EQ(assoc[rebuilt], i)

/proc/check_te_regex_latin1_range()
    var/body = ""
    for(var/c in 161 to 255)
        body += ascii2text(c)
    var/wrapped = "\[[body]\]"
    var/regex/r = regex(@"[¡-ÿ]", "g")
    CHECK_EQ(r.Replace(wrapped, ""), "\[\]")

/proc/check_te_regex_quantifier_lookahead_case()
    var/pat = @"[ck]+[\W_]{0,4}[a]+[\W_]{0,4}[t]+(?:s|z)(?!up)"
    CHECK_EQ(regex(pat, "ig").Find("c.a.ts") > 0, 1)
    CHECK_EQ(regex(pat, "ig").Find("C.A.TS") > 0, 1)
    CHECK_EQ(regex(pat, "ig").Find("C.A.TZ") > 0, 1)
    CHECK_EQ(regex(pat, "ig").Find("C.A.TZUP"), 0)
    CHECK_EQ(regex(pat, "g").Find("C.A.TS"), 0)

/proc/check_te_split_regex_nested_group()
    var/list/parts = splittext("XabXabX", regex("a((b))"))
    CHECK_EQ(parts.len, 7)
    CHECK_EQ(parts.Join(","), "X,b,b,X,b,b,X")

/proc/check_te_split_empty_delimiter()
    var/list/parts = splittext("Hello", "")
    CHECK_EQ(parts.len, 5)
    CHECK_EQ(parts.Join(","), "H,e,l,l,o")

/proc/check_te_split_empty_regex()
    var/list/parts = splittext("Hello", regex(""))
    CHECK_EQ(parts.len, 6)
    CHECK_EQ(parts.Join("|"), "H|e|l|l|o|")
    var/list/parts_g = splittext("Hello", regex("", "g"))
    CHECK_EQ(parts_g.len, 6)
    CHECK_EQ(parts_g.Join("|"), "H|e|l|l|o|")

/proc/check_te_format_jointext_bounds()
    var/list/items = list("A", "B", "C")
    CHECK_EQ(jointext(items, "-", 2), "B-C")
    CHECK_EQ(jointext(items, "-", 2, 0), "B-C")
    CHECK_EQ(jointext(items, "-", 2, items.len + 1), "B-C")
    CHECK_EQ(jointext(items, "-", 1), "A-B-C")

/proc/check_te_compare_cyrillic_sort()
    CHECK_EQ(sorttext("я", "Я"), 0)
    CHECK_EQ(sorttext("а", "Б"), 1)
    CHECK_EQ(sorttext("Б", "а"), -1)
    CHECK_EQ(sorttext("ё", "а"), 1)

/proc/check_te_encoding_url_period()
    CHECK_EQ(url_encode("a.b"), "a.b")

/proc/check_te_json_duplicate_keys()
    var/list/decoded = json_decode("{\"key1\":\"value1\",\"key1\":\"value2\"}")
    var/seen = 0
    for(var/k in decoded)
        if(k == "key1")
            seen++
    CHECK_EQ(seen, 1)
    CHECK_EQ(decoded["key1"], "value2")
    CHECK_EQ(json_encode(decoded), "{\"key1\":\"value2\"}")

/proc/check_te_json_unicode_cyrillic()
    var/raw = "{\"msg\":\"Hello Привет\"}"
    var/list/direct = json_decode(raw)
    CHECK_EQ(direct["msg"], "Hello Привет")
    var/list/roundtrip = json_decode(json_encode(list("msg" = "Hello Привет")))
    CHECK_EQ(roundtrip["msg"], "Hello Привет")

/proc/check_te_json_unicode_codepoints_roundtrip()
    var/sample = "[ascii2text(3061)][ascii2text(1769)][ascii2text(269)][ascii2text(237)]"
    var/encoded = json_encode(list(sample))
    var/list/decoded = json_decode(encoded, JSON_STRICT)
    CHECK_EQ(decoded.len, 1)
    CHECK_EQ(length_char(decoded[1]), 4)
    CHECK_EQ(text2ascii_char(decoded[1], 1), 3061)
    CHECK_EQ(text2ascii_char(decoded[1], 2), 1769)
    CHECK_EQ(text2ascii_char(decoded[1], 3), 269)
    CHECK_EQ(text2ascii_char(decoded[1], 4), 237)
    var/list/escaped = json_decode("\[\"\\u0bf5\\u06e9\\u010d\\u00ed\"\]", JSON_STRICT)
    CHECK_EQ(decoded[1], escaped[1])

/proc/check_te_json_encode_mixed_numeric_keys()
    var/list/mixed = list("test" = 123, 2)
    var/encoded = json_encode(mixed)
    CHECK_EQ(encoded, "{\"test\":123,\"2\":null}")
    var/list/text_ctrl = json_decode(json_encode(list("test" = 123, "2" = null)), JSON_STRICT)
    CHECK_EQ(text_ctrl["test"], 123)
    CHECK_EQ("2" in text_ctrl, 1)

/proc/check_te_json_encode_mixed_null_key()
    var/list/mixed = list("test" = 123, null)
    var/encoded = json_encode(mixed)
    CHECK_EQ(copytext(encoded, 1, 2), "{")
    CHECK_EQ(findtext(encoded, "null:"), 0)
    var/list/decoded = json_decode(encoded, JSON_STRICT)
    CHECK_EQ(islist(decoded), 1)
    CHECK_EQ(decoded["test"], 123)

/mob/te_json_vars_mob
    var/custom_score = 73

/proc/check_te_json_encode_vars_object()
    var/mob/te_json_vars_mob/m = new
    var/raw = json_encode(m.vars)
    CHECK_EQ(copytext(raw, 1, 2), "{")
    var/list/decoded = json_decode(raw)
    CHECK_EQ(islist(decoded), 1)
    CHECK_EQ(decoded["custom_score"], 73)
    var/list/copied = m.vars.Copy()
    m.custom_score = 99
    var/list/decoded_copy = json_decode(json_encode(copied))
    CHECK_EQ(islist(decoded_copy), 1)
    CHECK_EQ(decoded_copy["custom_score"], 73)
    copied = null
    m = null

/proc/check_te_encoding_html_nontext()
    var/wrapped = "([html_encode(50)])"
    CHECK_EQ(wrapped, "(50)")
    CHECK_EQ(length(wrapped), 4)
    var/other1 = html_encode(999)
    var/other2 = html_encode("a<b")
    CHECK_EQ(other1, "999")
    CHECK_EQ(other2, "a&lt;b")
    CHECK_EQ(wrapped, "(50)")
    CHECK_EQ(length(wrapped), 4)
    var/base = html_encode(50)
    var/combined = "[base]_field"
    CHECK_EQ(combined, "50_field")

/proc/check_te_encoding_url_macros()
    CHECK_EQ(url_encode("\a Test"), "Test")
    CHECK_EQ(url_encode("\the Test"), "Test")
    CHECK_EQ(url_decode(url_encode("\a Test")), "Test")
    CHECK_EQ(url_decode(url_encode("\the Test")), "Test")

/proc/check_te_regex_anchored_alternation()
    var/regex/trim_q = regex({"^\[\\s\n\]+"?|"?\[\\s\n\]+$|^"|"$"}, "g")
    var/trimmed = trim_q.Replace(" \"name\" ", "")
    CHECK_EQ(trimmed, "name")
    var/datum/te_named/d = new
    d.vars[trimmed] = "updated_name"
    CHECK_EQ(d.name, "updated_name")
    del d

    var/regex/path_rx = regex(@"^(?:\x2F(?:_|\l)\w*)+$", "gm")
    var/phrase = "/obj\n/obj/some\n/obj/some/thing"
    var/list/matches = list()
    for(var/i in 1 to 4)
        if(path_rx.Find(phrase))
            matches += path_rx.match
        else
            matches += "NONE"
    CHECK_EQ(matches.Join("|"), "/obj|/obj/some|/obj/some/thing|NONE")

/proc/check_te_regex_noncapturing_nested_plus()
    var/regex/noncap = regex("(?:.+)+")
    CHECK_EQ(noncap.Find("abc"), 1)
    CHECK_EQ(noncap.match, "abc")
    var/regex/cap = regex("(.+)+")
    CHECK_EQ(cap.Find("abc"), 1)
    CHECK_EQ(cap.match, "abc")

/proc/check_te_json_decode_trailing_whitespace()
    var/list/variants = list(
        "none" = "{\"test\":42}",
        "lf" = "{\"test\":42}\n",
        "crlf" = "{\"test\":42}[ascii2text(13)]\n",
        "space" = "{\"test\":42}  "
    )
    var/path = "naptime-json-ws-[world.process].json"
    if(fexists(path))
        fdel(path)
    var/err
    try
        for(var/label in variants)
            var/list/direct = json_decode(variants[label])
            CHECK_EQ(islist(direct), 1)
            CHECK_EQ(direct["test"], 42)
            if(fexists(path))
                fdel(path)
            CHECK_EQ(text2file(variants[label], path), 1)
            var/content = file2text(path)
            var/list/decoded = json_decode(content)
            CHECK_EQ(islist(decoded), 1)
            CHECK_EQ(decoded["test"], 42)
    catch(var/e)
        err = e
    if(fexists(path))
        fdel(path)
    CHECK_EQ(fexists(path), 0)
    if(err)
        throw err

/proc/check_te_regex_group_list_type()
    var/regex/r = regex("(foo)-(bar)")
    CHECK_EQ(r.Find("foo-bar"), 1)
    CHECK_EQ(r.group.len, 2)
    var/list/copied = r.group.Copy()
    CHECK_EQ(copied.len, 2)
    CHECK_EQ(copied[1], "foo")
    CHECK_EQ(copied[2], "bar")
    copied[1] = "mutated"
    CHECK_EQ(r.group[1], "foo")

/proc/check_te_json_encode_unicode_valid()
    var/latin = json_encode(list("foo" = "Toupé"))
    CHECK_EQ(findtext(latin, "\\x"), 0)
    var/list/latin_back = json_decode(latin, JSON_STRICT)
    CHECK_EQ(latin_back["foo"], "Toupé")
    var/cyr_word = "[ascii2text(1055)][ascii2text(1088)][ascii2text(1080)][ascii2text(1074)][ascii2text(1077)][ascii2text(1090)]"
    var/cyr = json_encode(list("msg" = cyr_word))
    CHECK_EQ(findtext(cyr, "\\x"), 0)
    var/list/cyr_back = json_decode(cyr, JSON_STRICT)
    CHECK_EQ(cyr_back["msg"], cyr_word)

/proc/check_te_json_decode_single_quotes_in_string()
    var/expected = "<h1 style='color:green'>Hey</h1>"
    var/raw = "{\"ReturnData\":\"<h1 style='color:green'>Hey</h1>\"}"
    var/list/decoded = json_decode(raw)
    CHECK_EQ(islist(decoded), 1)
    CHECK_EQ(decoded["ReturnData"], expected)
    var/list/roundtrip = json_decode(json_encode(decoded))
    CHECK_EQ(roundtrip["ReturnData"], expected)

/proc/check_te_regex_replace_text_return()
    var/input = "the Ses in this string should look all hissey"
    var/expected = "the Sesss in thisss ssstring ssshould look all hisssey"
    var/regex/r = regex("s{1,2}(?!s)", "g")
    var/via_method = r.Replace(input, "sss")
    CHECK_EQ(istext(via_method), 1)
    CHECK_EQ(via_method, expected)
    var/via_proc = replacetext(input, regex("s{1,2}(?!s)", "g"), "sss")
    CHECK_EQ(istext(via_proc), 1)
    CHECK_EQ(via_proc, expected)
    var/regex/ctrl = regex("b+")
    CHECK_EQ(ctrl.Replace("abbbc", "d"), "adc")

/proc/check_te_json_encode_nested_depth()
    var/list/cur = list("leaf" = "deep_sentinel")
    var/expected = "{\"leaf\":\"deep_sentinel\"}"
    for(var/d in 1 to 8)
        cur = list("l[d]" = cur)
        expected = "{\"l[d]\":[expected]}"
    CHECK_EQ(json_encode(cur), expected)

/proc/check_te_regex_negated_class_newline()
    var/cr = ascii2text(13)
    CHECK_EQ(findtext("X Y", regex("X \[^Z\]")), 1)
    CHECK_EQ(findtext("X \n", regex("X \[^Z\]")), 1)
    CHECK_EQ(findtext("X [cr]", regex("X \[^Z\]")), 1)
    CHECK_EQ(findtext("X Z", regex("X \[^Z\]")), 0)
    CHECK_EQ(findtext("X Y", regex("X (?!Z)")), 1)
    CHECK_EQ(findtext("X \n", regex("X (?!Z)")), 1)
    CHECK_EQ(findtext("X [cr]", regex("X (?!Z)")), 1)
    CHECK_EQ(findtext("X Z", regex("X (?!Z)")), 0)
    CHECK_EQ(findtext("X Y", regex("X \[^Z\]", "m")), 1)
    CHECK_EQ(findtext("X \n", regex("X \[^Z\]", "m")), 0)
    CHECK_EQ(findtext("X [cr]", regex("X \[^Z\]", "m")), 0)
    CHECK_EQ(findtext("X Z", regex("X \[^Z\]", "m")), 0)

/proc/check_te_replace_empty_and_md5_needle()
    var/h1 = md5("1")
    var/h2 = md5("12")
    CHECK_EQ(replacetext("a", md5("1"), "b"), "a")
    CHECK_EQ(replacetext("a", h1, "b"), "a")
    CHECK_EQ(replacetext("a", md5("12"), "b"), "a")
    CHECK_EQ(replacetext("a", h2, "b"), "a")
    var/stored_foo = md5("foo")
    CHECK_EQ("[md5("foo")]", stored_foo)
    CHECK_EQ(replacetext("a", "", "b"), "a")
    CHECK_EQ(replacetext("ab", "", "X"), "aXb")

/proc/check_te_convert_text2path_builtins()
    var/s_list = "/list"
    var/s_world = "/world"
    var/s_datum = "/datum"
    var/s_bad = "/nonexistent_type_xyz"
    CHECK_EQ(text2path(s_datum), /datum)
    CHECK_EQ(text2path(s_bad), null)
    CHECK_EQ(text2path(s_world), null)
    CHECK_EQ(text2path(s_list), /list)

/proc/te_json_err_check(raw, flags)
    try
        var/v = isnull(flags) ? json_decode(raw) : json_decode(raw, flags)
        return isnull(v) ? "NULL" : "OK"
    catch(var/exception/e)
        return istype(e) ? "ERR" : "NOEXC"

/proc/check_te_json_decode_strict_vs_permissive()
    var/list/valid_ctrl = json_decode("\[1,true\]", JSON_STRICT)
    CHECK_EQ(islist(valid_ctrl) && valid_ctrl.len == 2 && valid_ctrl[1] == 1 && valid_ctrl[2] == 1, 1)
    CHECK_EQ(te_json_err_check("\[1,2}", null), "ERR")
    CHECK_EQ(te_json_err_check("\[1,2}", JSON_STRICT), "ERR")
    CHECK_EQ(te_json_err_check("\[1 true\]", null), "ERR")
    CHECK_EQ(te_json_err_check("\[1 true\]", JSON_STRICT), "ERR")
    CHECK_EQ(te_json_err_check("\[1,\]", null), "ERR")
    CHECK_EQ(te_json_err_check("\[1,\]", JSON_STRICT), "ERR")
    CHECK_EQ(te_json_err_check("\[1,,2\]", null), "ERR")
    CHECK_EQ(te_json_err_check("\[1,,2\]", JSON_STRICT), "ERR")
    CHECK_EQ(te_json_err_check("\[`a`\]", null), "ERR")
    CHECK_EQ(te_json_err_check("\[`a`\]", JSON_STRICT), "ERR")
    CHECK_EQ(te_json_err_check("\"ok\" junk", null), "NULL")
    CHECK_EQ(te_json_err_check("\"ok\" junk", JSON_STRICT), "NULL")
    var/list/nan_l = json_decode("\[NaN\]")
    CHECK_EQ(islist(nan_l) && nan_l.len == 1 && isnum(nan_l[1]) && nan_l[1] != nan_l[1], 1)
    CHECK_EQ(te_json_err_check("\[NaN\]", JSON_STRICT), "ERR")
    var/list/pinf_l = json_decode("\[Infinity\]")
    CHECK_EQ(islist(pinf_l) && pinf_l.len == 1 && isnum(pinf_l[1]), 1)
#if DM_VERSION != 516 || DM_BUILD != 1670
    CHECK_EQ(isinf(pinf_l[1]) && pinf_l[1] > 0, 1)
#else
    CHECK_EQ(pinf_l[1] > 1e30, 1)
#endif
    CHECK_EQ(te_json_err_check("\[Infinity\]", JSON_STRICT), "ERR")
    var/list/ninf_l = json_decode("\[-Infinity\]")
    CHECK_EQ(islist(ninf_l) && ninf_l.len == 1 && isnum(ninf_l[1]), 1)
#if DM_VERSION != 516 || DM_BUILD != 1670
    CHECK_EQ(isinf(ninf_l[1]) && ninf_l[1] < 0, 1)
#else
    CHECK_EQ(ninf_l[1] < -1e30, 1)
#endif
    CHECK_EQ(te_json_err_check("\[-Infinity\]", JSON_STRICT), "ERR")
    var/list/sq_l = json_decode("\['a'\]")
    CHECK_EQ(islist(sq_l) && sq_l.len == 1 && sq_l[1] == "a", 1)
    CHECK_EQ(te_json_err_check("\['a'\]", JSON_STRICT), "ERR")
