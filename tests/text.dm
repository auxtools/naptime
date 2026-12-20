/proc/register_text()
    test("text/encoding/url_newline", /proc/test_fl_url_newline, 2989601)
    test("text/convert/nan_null", /proc/test_fl_text2num_nan, list(2910985, 2983379))
    test("text/index/bounds", /proc/test_fm_text_index_bounds, 2970629)
    test("text/article/proper", /proc/test_text_article_proper, 2983668)
    test("text/article/gender", /proc/test_text_article_gender, 2983317)
    test("text/article/proper_datum", /proc/test_text_article_proper_datum, 2983317)
    test("text/article/unicode_proper", /proc/test_text_article_unicode_proper, 2771136)
    test("text/utf8/split", /proc/test_text_utf8_split, 2980765)
    test("text/utf8/case", /proc/test_text_utf8_case)
    test("text/utf8/regex_case", /proc/test_text_utf8_regex_case)
    test("text/utf8/regex_alternation", /proc/test_text_utf8_regex_alternation, 2937196)
    test("text/regex/lookbehind", /proc/test_text_regex_lookbehind, 2987146)
    test("time/clock/timezone", /proc/test_time_clock_timezone)
    test("time/clock/calendar", /proc/test_time_clock_calendar)
    test("time/clock/negative_utc", /proc/test_time_clock_negative_utc, list(2893707, 2916778))
    test("time/clock/zero", /proc/test_time_clock_zero, 2976272)
    test("time/clock/subsecond", /proc/test_time_clock_subsecond, 2976272)
    test("time/clock/week_cutoff", /proc/test_time_clock_week_cutoff, 2025598)
    test("time/clock/date", /proc/test_time_clock_date, 2936687)
    test("time/clock/day", /proc/test_time_clock_day, list(1558895, 2922387))
    test("time/clock/realtime", /proc/test_time_clock_realtime, 2981407)
#if DM_BUILD >= 1670
    test("text/roman/limit", /proc/test_text_roman_limit, 2983302)
#else
    skip("text/roman/limit", "large numeral can hang before 516.1670", 2983302)
#endif
    test("text/index/bytes", /proc/check_text_index_bytes, 2518994)
    test("text/index/search", /proc/check_text_index_search)
    test("text/index/replace", /proc/check_text_index_replace)
    test("text/compare/order", /proc/check_text_compare_order, 2539498)
    test("text/format/join", /proc/check_text_format_join)
    test("text/split/bounded_plain", /proc/check_text_split_bounded_plain, 2904976)
    test("text/split/bounded_plain_end", /proc/check_text_split_bounded_plain_end, 2904976)
    test("text/split/bounded_regex", /proc/check_text_split_bounded_regex, 2904976)
    test("text/split/trailing_comma", /proc/check_text_split_trailing_comma, 2519783)
    test("text/unicode/ascii2text_loop", /proc/check_text_unicode_ascii2text_loop, 2517504)
    test("text/format/numbers", /proc/check_text_format_numbers)
    test("text/format/key", /proc/check_text_format_key)
    test("text/format/ckey_accented", /proc/check_text_format_ckey_accented, 67422)
    test("text/encoding/html", /proc/check_text_encoding_html)
    test("text/encoding/url", /proc/check_text_encoding_url)
    test("text/encoding/digests", /proc/check_text_encoding_digests, list(2526118, 2662996))
    test("json/values", /proc/check_json_values, 2049269)
    test("json/invalid", /proc/check_json_invalid)
    test("text/regex/captures", /proc/check_text_regex_captures, 2520089)
    test("text/regex/replace", /proc/check_text_regex_replace)

/obj/named_proper
    name = "\proper thing"

/obj/named_common
    name = "\improper thing"

/datum/named_proper
    var/name = "\proper thing"

/datum/noun
    var/name = "things"
    var/gender = PLURAL

/proc/test_text_article_proper()
    var/obj/a = new /obj/named_proper
    var/obj/b = new /obj/named_common
    CHECK_EQ("\a [a]" == "thing", 1)
    CHECK_EQ("\a [b]" == "a thing", 1)
    del a
    del b

/proc/test_text_article_proper_datum()
    var/datum/named_proper/item = new
    CHECK_EQ("\a [item]" == "thing", 1)

/proc/test_text_article_unicode_proper()
    var/obj/en_u = new
    en_u.name = "Alice"
    var/obj/en_l = new
    en_l.name = "apple"
    var/obj/fr_u = new
    fr_u.name = "Émile"
    var/obj/fr_l = new
    fr_l.name = "école"
    var/obj/ru_u = new
    ru_u.name = "Иван"
    var/obj/ru_l = new
    ru_l.name = "дом"
    CHECK_EQ("\the [en_u]", "Alice")
    CHECK_EQ("\the [en_l]", "the apple")
    CHECK_EQ("\the [fr_u]", "Émile")
    CHECK_EQ("\the [fr_l]", "the école")
    CHECK_EQ("\the [ru_u]", "Иван")
    CHECK_EQ("\the [ru_l]", "the дом")
    del en_u
    del en_l
    del fr_u
    del fr_l
    del ru_u
    del ru_l

/proc/test_text_article_gender()
    var/datum/noun/thing = new
    CHECK_EQ("\a [thing]", "some things")
    thing.gender = NEUTER
    thing.name = "apple"
    CHECK_EQ("\a [thing]", "an apple")

/proc/test_text_utf8_split()
    var/list/parts = splittext_char("яёx", "")
    CHECK_EQ(parts.len, 3)
    CHECK_EQ(parts[1], "я")
    CHECK_EQ(parts[2], "ё")
    CHECK_EQ(parts[3], "x")

/proc/test_text_utf8_case()
    CHECK_EQ(findtext("Ångström", "ång"), 1)
    CHECK_EQ(replacetext("ПРИВЕТ", "привет", "ok"), "OK")
    CHECK_EQ(findtextEx("É", "é"), 0)
    var/value = "aÅbåÅ"
    CHECK_EQ(findtext(value, "å", 3), 5)
    CHECK_EQ(findtext_char(value, "å", 3), 4)
    CHECK_EQ(findlasttext(value, "å"), 7)
    CHECK_EQ(replacetext(value, "å", "-"), "a-b--")
    CHECK_EQ(replacetextEx(value, "å", "-"), "aÅb-Å")

/proc/test_text_utf8_regex_case()
    var/upper = ascii2text(201)
    var/lower = ascii2text(233)
    var/sample = "a[upper]b[lower]c"
    var/regex/exact = regex(lower)
    CHECK_EQ(exact.Find(sample), 5)
    CHECK_EQ(exact.Find_char(sample), 4)
    var/regex/folded = regex(lower, "i")
    CHECK_EQ(folded.Find(sample), 2)
    CHECK_EQ(folded.Find_char(sample), 2)
    CHECK_EQ(text2ascii(folded.match), 201)
    var/regex/both = regex(lower, "ig")
    CHECK_EQ(both.Replace(sample, "X"), "aXbXc")
    CHECK_EQ(both.Replace_char(sample, "X"), "aXbXc")
    var/regex/pair = regex(@"(.)\1", "i")
    var/cyrillic = ascii2text(1056) + ascii2text(1088)
    CHECK_EQ(pair.Find(cyrillic), 1)

/proc/test_text_utf8_regex_alternation()
    var/regex/folded = regex("(привет|пока)", "ig")
    var/regex/exact = regex("(привет|пока)", "g")
    CHECK_EQ(folded.Replace("привет", "#"), "#")
    folded.next = 1
    CHECK_EQ(folded.Replace("пРиВет", "#"), "#")
    folded.next = 1
    CHECK_EQ(folded.Replace("привет.", "#"), "#.")
    folded.next = 1
    CHECK_EQ(folded.Replace("пРиВет.", "#"), "#.")
    CHECK_EQ(exact.Replace("привет.", "#"), "#.")
    exact.next = 1
    CHECK_EQ(exact.Replace("пРиВет.", "#"), "пРиВет.")

/proc/test_text_regex_lookbehind()
    var/regex/pattern = regex(@"(?<![a-zA-Zа-яёА-ЯЁ])ерп")
    CHECK_EQ(pattern.Find_char("серп"), 0)
    CHECK_EQ(pattern.Find_char("sерп"), 0)
    CHECK_EQ(pattern.Find_char("!ерп"), 2)

/proc/test_time_clock_zero()
    if(world.timeofday < 10)
        sleep(11)
    CHECK_EQ(time2text(0, "hh:mm:ss", 0) == "00:00:00", 1)

/proc/test_time_clock_subsecond()
    if(world.timeofday < 10)
        sleep(11)
    CHECK_EQ(time2text(1, "hh:mm:ss", 0) == "00:00:00", 1)
    CHECK_EQ(time2text(5, "hh:mm:ss", 0) == "00:00:00", 1)
    CHECK_EQ(time2text(9, "hh:mm:ss", 0) == "00:00:00", 1)
    CHECK_EQ(time2text(-1, "hh:mm:ss", 0) == "00:00:00", 1)
    CHECK_EQ(time2text(-5, "hh:mm:ss", 0) == "00:00:00", 1)
    CHECK_EQ(time2text(10, "hh:mm:ss", 0), "00:00:01")

/proc/test_time_clock_week_cutoff()
    CHECK_EQ(clock_epoch(863999, 0), "today")
    CHECK_EQ(clock_epoch(864000, 0), "today")
    CHECK_EQ(clock_epoch(864001, 0), "today")
    CHECK_EQ(clock_epoch(1000000, 0), "today")
    CHECK_EQ(clock_epoch(6047999, 0), "today")
    CHECK_EQ(clock_epoch(6048000, 0), "2000-01-01")
    CHECK_EQ(time2text(6048000, "hh:mm:ss", 0), "00:00:00")
    if(!(world.system_type == "MS Windows" && (DM_BUILD in 1668 to 1669)))
        CHECK_EQ(time2text(6048000, "YYYY-MM-DD hh:mm:ss", 0), "2000-01-08 00:00:00")
    var/tod = world.timeofday
    CHECK_EQ(clock_epoch(tod + (864000 - tod), 0), "today")
    CHECK_EQ(clock_epoch(tod + (6048000 - tod), 0), "2000-01-01")

/proc/test_time_clock_date()
    CHECK_EQ(time2text(0, "YYYY-MM-DD", 0) == time2text(null, "YYYY-MM-DD", 0), 1)

/proc/test_time_clock_day()
    var/now = world.timeofday
    if(now >= 10)
        CHECK_EQ(text2num(time2text(now, "hh", 0)), round(now / 36000))
        CHECK_EQ(text2num(time2text(now, "mm", 0)), round(now / 600) % 60)
        CHECK_EQ(text2num(time2text(now, "ss", 0)), round(now / 10) % 60)
    CHECK_EQ(time2text(10, "hh:mm:ss", 0), "00:00:01")
    CHECK_EQ(time2text(431999, "hh:mm:ss", 0), "11:59:59")
    CHECK_EQ(time2text(863999, "hh:mm:ss", 0), "23:59:59")

/proc/clock_day(date)
    var/year = text2num(copytext(date, 1, 5))
    var/month = text2num(copytext(date, 6, 8))
    var/day = text2num(copytext(date, 9))
    if(month < 3)
        year--
        month += 12
    return 365 * year + round(year / 4) - round(year / 100) + round(year / 400) + round((153 * (month - 3) + 2) / 5) + day

/proc/clock_epoch(value, zone)
    var/date = time2text(value, "YYYY-MM-DD", zone)
    var/epoch = clock_day(date) - round((value / 36000 + zone) / 24)
    if(epoch == clock_day("2000-01-01"))
        return "2000-01-01"
    if(epoch == clock_day(time2text(null, "YYYY-MM-DD", 0)))
        return "today"
    return date

/proc/test_time_clock_realtime()
    var/year = time2text(null, "YYYY", 0)
    var/current = time2text(world.realtime, "YYYY", 0)
    CHECK_EQ(abs(text2num(current) - text2num(year)) <= 1, 1)
    if(world.system_type == "MS Windows" && (DM_BUILD in 1668 to 1669))
        CHECK_EQ(clock_epoch(9468144 * 1000, 0), "2000-01-01")
        return
    var/date = time2text(9468144 * 1000, "YYYY-MM-DD", 0)
    if(DM_BUILD in 1668 to 1669)
        var/today = time2text(null, "YYYY-MM-DD", 0)
        var/wrapped = round((946814400 - 2 ** 32) / 86400)
        if(clock_day(date) - clock_day(today) == wrapped)
            date = "wrapped from today"
    CHECK_EQ(date, "2030-01-01")

#if DM_BUILD >= 1670
/proc/test_text_roman_limit()
    var/value = 1.#INF
    CHECK_EQ("\roman[value]", "[value]")
    CHECK_EQ("\Roman[value]", "[value]")
    CHECK_EQ("\Roman[9]", "IX")
#endif

/proc/test_time_clock_timezone()
    CHECK_EQ(time2text(432000, "hh:mm:ss", 0), "12:00:00")
    CHECK_EQ(time2text(432000, "hh:mm:ss", 5), "17:00:00")
    CHECK_EQ(time2text(432000, "hh:mm:ss", -5), "07:00:00")
    CHECK_EQ(time2text(432000, "hh:mm:ss", 11), "23:00:00")
    CHECK_EQ(time2text(432000, "hh:mm:ss", -11), "01:00:00")
    CHECK_EQ(time2text(792000, "hh:mm:ss", 4), "02:00:00")
    CHECK_EQ(time2text(72000, "hh:mm:ss", -4), "22:00:00")
    CHECK_EQ(time2text(432000, "hh:mm:ss"), time2text(432000, "hh:mm:ss", world.timezone))

/proc/test_time_clock_calendar()
    if(world.system_type == "MS Windows" && (DM_BUILD in 1668 to 1669))
        CHECK_EQ(clock_epoch(51458720, 0), "2000-01-01")
        CHECK_EQ(clock_epoch(51804000, 2), "2000-01-01")
        CHECK_EQ(clock_epoch(316224000, -2), "2000-01-01")
        CHECK_EQ(clock_epoch(439476800, 0), "2000-01-01")
        CHECK_EQ(time2text(51458720, "T=hh:mm:ssZ", 0), "T=13:24:32Z")
        return
    CHECK_EQ(time2text(51458720, "YYYY-YY-MM-DD", 0), "2000-00-02-29")
    CHECK_EQ(time2text(51458720, "Day/DDD Month/MMM", 0), "Tuesday/Tue February/Feb")
    CHECK_EQ(time2text(51458720, "T=hh:mm:ssZ", 0), "T=13:24:32Z")
    CHECK_EQ(time2text(51804000, "YYYY-MM-DD hh:mm:ss Day", 0), "2000-02-29 23:00:00 Tuesday")
    CHECK_EQ(time2text(51804000, "YYYY-MM-DD hh:mm:ss Day", 2), "2000-03-01 01:00:00 Wednesday")
    CHECK_EQ(time2text(316152000, "YYYY-YY-MM-DD hh:mm:ss", 0), "2000-00-12-31 22:00:00")
    CHECK_EQ(time2text(316152000, "YYYY-YY-MM-DD hh:mm:ss", 3), "2001-01-01-01 01:00:00")
    CHECK_EQ(time2text(316224000, "YYYY-YY-MM-DD hh:mm:ss", -2), "2000-00-12-31 22:00:00")
    CHECK_EQ(time2text(439476800, "Day, Month DD, YYYY (YY) hh:mm:ss", 0), "Wednesday, May 23, 2001 (01) 15:41:20")
    var/default_local = time2text(439476800)
    CHECK_EQ(findtextEx(default_local, "May") > 0, 1)
    CHECK_EQ(findtextEx(default_local, "2001") > 0, 1)
    CHECK_EQ(findtextEx(default_local, ":20") > 0, 1)

/proc/test_time_clock_negative_utc()
    CHECK_EQ(time2text(-90, "hh:mm:ss", 0), "23:59:51")
    CHECK_EQ(time2text(-80, "hh:mm:ss", 0), "23:59:52")
    CHECK_EQ(time2text(-10, "hh:mm:ss", 0), "23:59:59")
    CHECK_EQ(time2text(-720000, "hh:mm:ss", 0), "04:00:00")
    CHECK_EQ(clock_epoch(-720000, 0), "2000-01-01")
    var/default_neg = time2text(-720000, null, 0)
    var/def_has_1999 = findtextEx(default_neg, "Dec 31") > 0 && findtextEx(default_neg, "1999") > 0
    CHECK_EQ(def_has_1999, 1)
    CHECK_EQ(findtextEx(default_neg, "04:00:00") > 0, 1)

/proc/test_fm_text_index_bounds()
    var/s = "str"
    CHECK_EQ(s[1], "s")
    CHECK_EQ(s[3], "r")
    CHECK_EQ(copytext(s, 4, 5), "")
    var/oob_high = 0
    try
        var/ch = s[4]
        if(ch)
            oob_high = -1
    catch
        oob_high = 1
    CHECK_EQ(oob_high, 1)
    var/oob_zero = 0
    try
        var/ch0 = s[0]
        if(ch0)
            oob_zero = -1
    catch
        oob_zero = 1
    CHECK_EQ(oob_zero, 1)

/proc/test_fl_text2num_nan()
    CHECK_EQ(text2num("nan"), null)
    CHECK_EQ(text2num("NaN"), null)
    CHECK_EQ(text2num("-nan"), null)
    CHECK_EQ(text2num(" -nansomething"), null)
    CHECK_EQ(text2num("inf"), null)
    CHECK_EQ(text2num("-infinity"), null)
    CHECK_EQ(text2num("0"), 0)
    CHECK_EQ(text2num(" -42.5x"), -42.5)

/proc/test_fl_url_newline()
    CHECK_EQ(url_encode("\n"), "%0d%0a")
    CHECK_EQ(url_encode("\n", 1), "%0a")
    CHECK_EQ(list2params(list("\n")), "%0d%0a")
    CHECK_EQ(list2params(list("a" = "x\ny")), "a=x%0d%0ay")
    var/list/decoded = params2list(list2params(list("a" = "x\ny")))
    CHECK_EQ(decoded["a"], "x\ny")

/proc/check_text_index_bytes()
    var/s = "aé中z"
    CHECK_EQ(length(s), 7)
    CHECK_EQ(length_char(s), 4)
    CHECK_EQ(copytext(s, 2, 4), "é")
    CHECK_EQ(copytext(s, -1), "z")
    CHECK_EQ(copytext_char(s, 2, -1), "é中")
    CHECK_EQ(findtext(s, "z"), 7)
    CHECK_EQ(findtext_char(s, "z"), 4)
    CHECK_EQ(text2ascii_char(s, 3), 20013)
    CHECK_EQ(ascii2text(20013), "中")

/proc/check_text_index_search()
    var/s = "AbababA"
    CHECK_EQ(findtext(s, "ab", 2), 3)
    CHECK_EQ(findtextEx(s, "ab", 1, 4), 0)
    CHECK_EQ(findlasttext(s, "ba"), 6)
    CHECK_EQ(findlasttextEx(s, "ba"), 4)
    CHECK_EQ(findtext(s, "no"), 0)
    CHECK_EQ(spantext("aabba", "ba"), 5)
    CHECK_EQ(nonspantext("ab,cd", ","), 2)
    CHECK_EQ(nonspantext("ab,cd", ",", 3), 0)

/proc/check_text_index_replace()
    var/s = "aBaBc"
    CHECK_EQ(replacetext(s, "b", "x"), "aXaXc")
    CHECK_EQ(replacetextEx(s, "B", "x", 3), "aBaxc")
    CHECK_EQ(splicetext(s, 2, 4, "!"), "a!Bc")
    CHECK_EQ(splicetext(s, 1, 1, "+"), "+aBaBc")
    CHECK_EQ(splicetext_char("xéz", 2, 3, "中"), "x中z")
    CHECK_EQ(s, "aBaBc")

/proc/check_text_compare_order()
    CHECK_EQ(cmptext("Hi", "HI", "hi"), 1)
    CHECK_EQ(cmptextEx("Hi", "hi"), 0)
    CHECK_EQ(cmptextEx("hi", "hi"), 1)
    CHECK_EQ(sorttext("a", "B", "c"), 1)
    CHECK_EQ(sorttext("z", "a"), -1)
    CHECK_EQ(sorttextEx("a", "B"), -1)
    CHECK_EQ(sorttext("a", "z", "a"), 0)
    CHECK_EQ(uppertext("Ab.c"), "AB.C")
    CHECK_EQ(lowertext("Ab.c"), "ab.c")

/proc/check_text_format_join()
    var/list/items = splittext("a::b:", ":")
    CHECK_EQ(items.len, 4)
    CHECK_EQ(items[2], "")
    CHECK_EQ(items[4], "")
    CHECK_EQ(jointext(items, "-"), "a--b-")
    CHECK_EQ(jointext(items, "+", 2, 4), "+b")
    CHECK_EQ(addtext("a", "b", "c"), "abc")
    CHECK_EQ(text("[] = []", "x", 4), "x = 4")

/proc/check_text_split_bounded_plain()
    var/list/parts = splittext("aa:bb:cc:dd", ":", 4, 8)
    CHECK_EQ(parts.len, 2)
    CHECK_EQ(parts[1], "aa:bb")
    CHECK_EQ(parts[2], "cc:dd")

/proc/check_text_split_bounded_plain_end()
    var/list/parts = splittext("a,b,c,d", ",", 4, 6)
    CHECK_EQ(parts.len, 2)
    CHECK_EQ(parts[1], "a,b")
    CHECK_EQ(parts[2], "c,d")

/proc/check_text_split_bounded_regex()
    var/list/parts = splittext("a1b2c3d", regex(@"\d"), 4, 6)
    CHECK_EQ(parts.len, 2)
    CHECK_EQ(parts[1], "a1b")
    CHECK_EQ(parts[2], "c3d")

/proc/check_text_split_trailing_comma()
    var/list/plain = splittext("blah,hah,heh,hoh", ",")
    CHECK_EQ(plain.len, 4)
    CHECK_EQ(plain[1], "blah")
    CHECK_EQ(plain[4], "hoh")
    var/list/trailing = splittext("blah,hah,heh,hoh,", ",")
    CHECK_EQ(trailing.len, 5)
    CHECK_EQ(trailing[4], "hoh")
    CHECK_EQ(trailing[5], "")

/proc/check_text_unicode_ascii2text_loop()
    var/list/codes = list(65, 233, 256, 1024)
    var/list/expected = list("A", "é", "Ā", "Ѐ")
    for(var/i in 1 to codes.len)
        var/code = codes[i]
        var/ch = ascii2text(code)
        CHECK_EQ(ch, expected[i])
        CHECK_EQ(text2ascii(ch), code)

/proc/check_text_format_numbers()
    CHECK_EQ(text2num("42 things"), 42)
    CHECK_EQ(text2num("none"), null)
    CHECK_EQ(text2num("-1.25"), -1.25)
    CHECK_EQ(text2num("ff", 16), 255)
    CHECK_EQ(lowertext(num2text(255, 4, 16)), "00ff")
    CHECK_EQ(num2text(10, 0, 2), "1010")
    CHECK_EQ(text2num(num2text(0.125, 6)), 0.125)

/proc/check_text_format_key()
    CHECK_EQ(ckey("A b-c_D.9"), "abcd9")
    CHECK_EQ(ckeyEx("A b-c_D.9"), "Ab-c_D9")
    CHECK_EQ(ckey(" . "), "")
    CHECK_EQ(ckey(ckey("A b-c")), "abc")

/proc/check_text_format_ckey_accented()
    var/accented = "Wórd"
    CHECK_EQ(length(accented), 5)
    CHECK_EQ(length_char(accented), 4)
    CHECK_EQ(text2ascii_char(accented, 2), 243)
    CHECK_EQ(ckey(accented), "wrd")
    CHECK_EQ(ckey("Word"), "word")

/proc/check_text_encoding_html()
    var/s = "<tag a=\"&\">é</tag>"
    var/encoded = html_encode(s)
    CHECK_EQ(findtextEx(encoded, "<"), 0)
    CHECK_EQ(findtextEx(encoded, "&amp;") > 0, 1)
    CHECK_EQ(html_decode(encoded), s)
    CHECK_EQ(html_decode("&lt;&gt;&#65;"), "<>A")

/proc/check_text_encoding_url()
    var/s = "a + b&c=é/%"
    CHECK_EQ(url_decode(url_encode(s)), s)
    CHECK_EQ(url_decode("a%2Bb"), "a+b")
    var/list/pairs = list("q" = s, "a b" = "x;y")
    var/list/back = params2list(list2params(pairs))
    CHECK_EQ(back["q"], s)
    CHECK_EQ(back["a b"], "x;y")
    CHECK_EQ(params2list("a=b&c=d")["c"], "d")

/proc/check_text_encoding_digests()
    CHECK_EQ(md5(""), "d41d8cd98f00b204e9800998ecf8427e")
    CHECK_EQ(md5("abc"), "900150983cd24fb0d6963f7d28e17f72")
    CHECK_EQ(sha1("abc"), "a9993e364706816aba3e25717850c26c9cd0d89d")

/proc/check_json_values()
    var/list/object = json_decode("{\"a\":\[1,true,false,null\],\"b\":\"x\"}")
    var/list/items = object["a"]
    CHECK_EQ(items.len, 4)
    CHECK_EQ(items[1], 1)
    CHECK_EQ(items[2], 1)
    CHECK_EQ(items[3], 0)
    CHECK_EQ(items[4], null)
    CHECK_EQ(json_decode(json_encode(object))["b"], "x")
    CHECK_EQ(json_encode(list()), "\[\]")
    CHECK_EQ(json_encode(null), "null")
    var/list/nested = json_decode("{\"outer\":{\"key\":\"inner\"},\"key\":\"sibling\"}")
    CHECK_EQ(nested.len, 2)
    CHECK_EQ("outer" in nested, 1)
    CHECK_EQ("key" in nested, 1)
    var/list/inner = nested["outer"]
    CHECK_EQ(islist(inner), 1)
    CHECK_EQ(inner.len, 1)
    CHECK_EQ("key" in inner, 1)
    CHECK_EQ(inner["key"], "inner")
    CHECK_EQ(nested["key"], "sibling")
    CHECK_EQ(inner["key"], "inner")

/proc/check_json_invalid()
    var/result
    var/rejected = 0
    try
        result = json_decode("{bad")
    catch(var/exception/e)
        rejected = istype(e)
    CHECK_EQ(result, null)
    CHECK_EQ(rejected, 1)
    CHECK_EQ(json_decode("12"), 12)

/proc/check_text_regex_captures()
    var/regex/r = regex(@"([a-z]+)-([0-9]+)", "ig")
    var/s = "A-12 b-3"
    CHECK_EQ(r.Find(s), 1)
    CHECK_EQ(r.index, 1)
    CHECK_EQ(r.match, "A-12")
    CHECK_EQ(r.group[1], "A")
    CHECK_EQ(r.group[2], "12")
    CHECK_EQ(r.name, @"([a-z]+)-([0-9]+)")
    CHECK_EQ(r.text, s)
    CHECK_EQ(r.next, 5)
    CHECK_EQ(r.Find(s), 6)
    CHECK_EQ(r.match, "b-3")
    CHECK_EQ(r.Find(s), 0)

/proc/check_text_regex_replace()
    var/regex/r = new(@"([a-z]+):([0-9]+)", "g")
    CHECK_EQ(r.Replace("a:2 b:3", "$2=$1"), "2=a 3=b")
    var/regex/copy = regex(r)
    CHECK_EQ(copy.flags, "g")
    CHECK_EQ(copy == r, 0)
    var/regex/literal = regex(REGEX_QUOTE("a.b"))
    CHECK_EQ(literal.Find("axb"), 0)
    CHECK_EQ(literal.Replace("a.b", REGEX_QUOTE_REPLACEMENT("$1")), "$1")
