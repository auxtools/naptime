/proc/register_literals()
    test("text/literals/raw_and_doc", /proc/lit_text_raw_and_doc)
    test("text/literals/escapes", /proc/lit_text_escapes)
    test("text/macros/pronouns", /proc/lit_macros_pronouns)
    test("text/macros/format", /proc/lit_macros_format)
    test("text/entities/boundaries", /proc/lit_entities_boundaries)
    test("text/regex/escapes_and_bounds", /proc/lit_regex_escapes_and_bounds, 2520089)
    test("math/format/radix_and_literals", /proc/lit_format_radix_and_literals, 2960272)
    test("math/format/radix_unsigned", /proc/lit_format_radix_unsigned)
    test("math/format/radix_leading_space_neg", /proc/lit_format_radix_leading_space_neg)
    test("math/color/named_and_bounds", /proc/lit_color_named_and_bounds)
    test("math/color/rgb_null_alpha", /proc/lit_color_rgb_null_alpha)
    test("math/color/gradient_gaps", /proc/lit_color_gradient_gaps)
    test("math/color/gradient_omitted_color", /proc/lit_color_gradient_omitted_color)
    test("math/color/gradient_loop_negative", /proc/lit_color_gradient_loop_negative)
    test("math/random/generator_edges", /proc/lit_generator_edges)
    test("math/ieee/comparisons", /proc/lit_ieee_comparisons)
    test("math/domain/boundaries", /proc/lit_math_domain_boundaries, 2524704)
    test("math/random/deterministic_edges", /proc/lit_random_deterministic_edges)

/obj/lit_actor
    name = "cat"
    gender = NEUTER

/obj/lit_actor/New(loc, n, g)
    ..()
    if(n != null)
        name = n
    if(g != null)
        gender = g

/datum/lit_custom_str
    var/label = "custom"

/datum/lit_custom_str/proc/operator""()
    return label

/proc/lit_text_raw_and_doc()
    var/x = 42
    var/doc = {"line1 "quoted" [x]
line2\t\\\[ok]"}
    CHECK_EQ(doc, "line1 \"quoted\" 42\nline2\t\\\[ok]")

    var/raw_dq = @"a\nb'c[x]\\d"
    CHECK_EQ(raw_dq, "a\\nb'c\[x]\\\\d")
    var/raw_hash = @#say "hi" \n [x]#
    CHECK_EQ(raw_hash, "say \"hi\" \\n \[x]")
    var/raw_slash = @/(\d+)\s+[x]/
    CHECK_EQ(raw_slash, "(\\d+)\\s+\[x]")

    var/raw_brace = @{"
alpha "q" [x] \n
beta
"}
    CHECK_EQ(raw_brace, "alpha \"q\" \[x] \\n\nbeta")

    var/raw_brace_pad = @{"

padded

"}
    CHECK_EQ(raw_brace_pad, "\npadded\n")

    var/raw_delim = @(~~~)
first "quote" "} [x] \t
second
~~~
    CHECK_EQ(raw_delim, "first \"quote\" \"} \[x] \\t\nsecond")

    var/raw_delim_inline = @(!!)no breaks "here" [x]!!
    CHECK_EQ(raw_delim_inline, "no breaks \"here\" \[x]")

    var/raw_delim_pad = @(END)

kept

END
    CHECK_EQ(raw_delim_pad, "\nkept\n")

    var/obj/lit_actor/cat = new(null, "cat", NEUTER)
    var/obj/lit_actor/bill = new(null, "Bill", MALE)
    CHECK_EQ("[cat]: hi", "The cat: hi")
    CHECK_EQ("see [cat]", "see the cat")
    CHECK_EQ("[bill]: hi", "Bill: hi")
    CHECK_EQ("see [bill]", "see Bill")
    var/datum/lit_custom_str/cs = new
    CHECK_EQ({"val=[cs]"}, "val=custom")
    CHECK_EQ("[cs]", "custom")
    del cat
    del bill
    del cs

/proc/lit_text_escapes()
    CHECK_EQ(text2ascii("\t"), 9)
    CHECK_EQ(text2ascii("\n"), 10)
    CHECK_EQ("\"", @#"#)
    CHECK_EQ("\\", @#\+#[1])
    CHECK_EQ("\[x]", @"[x]")
    CHECK_EQ("\<", "&lt;")
    CHECK_EQ("\>", "&gt;")
    CHECK_EQ("a\ b", "ab")
    CHECK_EQ("a\   b", "ab")
    var/cont = "foo\
    bar"
    CHECK_EQ(cont, "foobar")

    CHECK_EQ("\x41\x7a", "Az")
    CHECK_EQ("\xe9", "é")
    CHECK_EQ("\u0041\u00e9\u4e2d\u4E2D", "Aé中中")
    var/emoji = ascii2text(128512)
    CHECK_EQ("\U01f600", emoji)
    CHECK_EQ("\U01F600", emoji)
    CHECK_EQ("\U000041\U004e2d", "A中")
    CHECK_EQ(length("\U01f600"), 4)
    CHECK_EQ(length_char("\U01f600"), 1)

    var/sup = "abc\..."
    CHECK_EQ(length(sup) > 3, 1)
    CHECK_EQ(findtextEx(sup, "abc"), 1)

/proc/lit_macros_pronouns()
    var/obj/lit_actor/m = new(null, "Bob", MALE)
    var/obj/lit_actor/f = new(null, "Alice", FEMALE)
    var/obj/lit_actor/n = new(null, "robot", NEUTER)
    var/obj/lit_actor/p = new(null, "guards", PLURAL)

    CHECK_EQ("[m]: \he/\He/\she/\She/\his/\His/\him/\himself/\herself/\hers", "Bob: he/He/he/He/his/His/him/himself/himself/his")
    CHECK_EQ("[f]: \he/\He/\she/\She/\his/\His/\him/\himself/\herself/\hers", "Alice: she/She/she/She/her/Her/her/herself/herself/hers")
    CHECK_EQ("[n]: \he/\He/\she/\She/\his/\His/\him/\himself/\herself/\hers", "The robot: it/It/it/It/its/Its/it/itself/itself/its")
    CHECK_EQ("[p]: \he/\He/\she/\She/\his/\His/\him/\himself/\herself/\hers", "The guards: they/They/they/They/their/Their/them/themselves/themselves/theirs")

    CHECK_EQ("[m] met [f] and \he asked \him about \his hat", "Bob met Alice and she asked her about her hat")
    CHECK_EQ("[f] saw \herself; [m] saw \himself", "Alice saw herself; Bob saw himself")

    del m
    del f
    del n
    del p

/proc/lit_macros_format()
    var/obj/lit_actor/cat = new(null, "cat", NEUTER)
    var/obj/lit_actor/apple = new(null, "apple", NEUTER)
    var/obj/lit_actor/alice = new(null, "Alice", FEMALE)
    var/obj/lit_actor/dogs = new(null, "dogs", PLURAL)

    CHECK_EQ("\the [cat] and \The [cat]", "the cat and The cat")
    CHECK_EQ("\a [cat], \A [cat], \an [cat], \An [cat]", "a cat, A cat, a cat, A cat")
    CHECK_EQ("\a [apple], \A [apple], \an [apple], \An [apple]", "an apple, An apple, an apple, An apple")
    CHECK_EQ("\the [alice], \The [alice], \a [alice], \A [alice]", "Alice, Alice, Alice, Alice")
    CHECK_EQ("\the [dogs], \The [dogs]", "the dogs, The dogs")

    CHECK_EQ("[0]\th [1]\th [2]\th [3]\th [4]\th", "0th 1st 2nd 3rd 4th")
    CHECK_EQ("[11]\th [12]\th [13]\th [14]\th", "11th 12th 13th 14th")
    CHECK_EQ("[21]\th [22]\th [23]\th [100]\th [111]\th [112]\th [113]\th [121]\th", "21st 22nd 23rd 100th 111th 112th 113th 121st")

    CHECK_EQ("[0] cat\s, [1] cat\s, [2] cat\s, [-1] cat\s", "0 cats, 1 cat, 2 cats, -1 cats")
    CHECK_EQ("\The [cat] and \the [dogs]", "The cat and the dogs")

    CHECK_EQ("\roman[1] \roman[4] \roman[9] \roman[14] \roman[42] \roman[99]", "i iv ix xiv xlii xcix")
    CHECK_EQ("\Roman[1] \Roman[4] \Roman[9] \Roman[400] \Roman[944] \Roman[1999] \Roman[3999]", "I IV IX CD CMXLIV MCMXCIX MMMCMXCIX")
    CHECK_EQ("\roman[0] \Roman[0]", " ")
    CHECK_EQ("\roman[-5]", "-v")

    CHECK_EQ(text("\The [] ate \an [] on the []\th day (book \Roman[])", cat, apple, 21, 4), "The cat ate an apple on the 21st day (book IV)")
    CHECK_EQ(text("[] saw \himself and [] item\s", alice, 2), "Alice saw herself and 2 items")

    del cat
    del apple
    del alice
    del dogs

/proc/lit_entities_boundaries()
    CHECK_EQ(html_decode("&#34;&#39;&#65;&#0065;&#254;&#xFE;&#x0026;"), "\"'AAþþ&")
    CHECK_EQ(html_decode("&amp; &lt; &gt; &quot; &copy;"), "& < > \" ©")
    CHECK_EQ(html_decode("&amp"), "&amp")
    CHECK_EQ(html_decode("&#;"), "&#;")
    CHECK_EQ(html_decode("&#x;"), "&#x;")
    CHECK_EQ(html_decode("&;"), "&;")
    CHECK_EQ(html_decode("&unknown;"), "&unknown;")
    var/sample = "<a href=\"x\">'&'</a>"
    CHECK_EQ(html_decode(html_encode(sample)), sample)

/proc/lit_regex_escapes_and_bounds()
    var/emoji = ascii2text(128512)
    var/s = "é[emoji]中[emoji]z"
    var/regex/ru = regex(@"\U01F600", "g")
    CHECK_EQ(ru.Find(s), 3)
    CHECK_EQ(ru.match, emoji)
    CHECK_EQ(ru.Find(s), 10)
    CHECK_EQ(ru.match, emoji)
    CHECK_EQ(ru.Find(s), 0)

    var/regex/ru_char = regex(@"\U01f600", "g")
    CHECK_EQ(ru_char.Find_char(s), 2)
    CHECK_EQ(ru_char.Find_char(s), 4)
    CHECK_EQ(ru_char.Find_char(s), 0)
    CHECK_EQ(regex(@"\U01F600", "g").Replace_char(s, "!"), "é!中!z")

    var/regex/q_exact = regex(@"a{3}")
    CHECK_EQ(q_exact.Find("aa aaa aaaa"), 4)
    CHECK_EQ(q_exact.match, "aaa")
    var/regex/q_range = regex(@"a{2,3}")
    CHECK_EQ(q_range.Find("a aaaa"), 3)
    CHECK_EQ(q_range.match, "aaa")
    var/regex/q_lazy = regex(@"a{2,4}?")
    CHECK_EQ(q_lazy.Find("a aaaa"), 3)
    CHECK_EQ(q_lazy.match, "aa")
    var/regex/q_star_lazy = regex(@"x.*?y")
    CHECK_EQ(q_star_lazy.Find("x1y2y"), 1)
    CHECK_EQ(q_star_lazy.match, "x1y")
    var/regex/q_opt_lazy = regex(@"ab??")
    CHECK_EQ(q_opt_lazy.Find("ab"), 1)
    CHECK_EQ(q_opt_lazy.match, "a")

    CHECK_EQ(regex(@"[^a-z]+").Find("abc123def"), 4)
    CHECK_EQ(regex(@"\D+").Find("123ab4"), 4)
    CHECK_EQ(regex(@"\L+").Find("ab12cd"), 3)
    CHECK_EQ(regex(@"\W+").Find("a_1!@#b"), 4)
    CHECK_EQ(regex(@"\s+").Find("ab \tcd"), 3)
    CHECK_EQ(regex(@"\S+").Find("  hi  "), 3)
    CHECK_EQ(regex(@"\Bcat\B").Find("cat scatter"), 6)

    var/regex/rb = regex(@"ab")
    CHECK_EQ(rb.Find("xxabxxab", 1, 5), 3)
    CHECK_EQ(rb.Find("xxabxxab", 1, 4), 3)
    CHECK_EQ(rb.Find("xxabxxab", 1, 3), 0)
    CHECK_EQ(rb.Find("xxabxxab", 4, 9), 7)
    CHECK_EQ(rb.Find("xxabxxab", -2), 7)
    CHECK_EQ(rb.Find_char("é中ab中ab", 1, 5), 3)
    CHECK_EQ(rb.Find_char("é中ab中ab", 1, 4), 3)
    CHECK_EQ(rb.Find_char("é中ab中ab", 1, 3), 0)
    CHECK_EQ(rb.Find_char("é中ab中ab", -2), 6)

    var/regex/opt = regex(@"(a)(b)?")
    CHECK_EQ(opt.Replace("a", @"[$1:$2]"), @"[a:]")

/proc/lit_format_radix_and_literals()
    CHECK_EQ(num2text(10, 4), "10")
    CHECK_EQ(0x0, 0)
    CHECK_EQ(0xff, 255)
    CHECK_EQ(0xFF, 255)
    CHECK_EQ(0x1000000, 16777216)
    CHECK_EQ(-0x10, -16)
    CHECK_EQ(1e6, 1000000)
    CHECK_EQ(1.5e-2, 0.015)
    CHECK_EQ(2E+3, 2000)
    CHECK_EQ(1e0, 1)

    var/nexact = -16777216
    CHECK_EQ(nexact + 1, -16777215)
    CHECK_EQ(nexact - 1, nexact)
    CHECK_EQ(0.5 + 0.25, 0.75)
    CHECK_EQ(2 ** -10, 0.0009765625)
    CHECK_EQ(isnum(2 ** 127), 1)
    CHECK_EQ(2 ** 127 > 0, 1)

    CHECK_EQ(lowertext(num2text(2147483648, 8, 16)), "80000000")
    CHECK_EQ(num2text(2147483648, 32, 2), "10000000000000000000000000000000")
    CHECK_EQ(num2text(0, 4, 16), "0000")
    CHECK_EQ(num2text(0, 1, 2), "0")
    CHECK_EQ(num2text(0, 1, 10), "0")
    CHECK_EQ(lowertext(num2text(255, 1, 16)), "ff")

    var/bad_r1 = 0
    try
        bad_r1 = num2text(10, 1, 1)
    catch(var/exception/e1)
        bad_r1 = trimtext(e1.name) == "bad radix"
    CHECK_EQ(bad_r1, 1)

    var/bad_r2 = 0
    try
        bad_r2 = num2text(10, 1, 37)
    catch(var/exception/e2)
        bad_r2 = trimtext(e2.name) == "bad radix"
    CHECK_EQ(bad_r2, 1)

    CHECK_EQ(text2num("077"), 77)
    CHECK_EQ(text2num("077", 8), 63)
    CHECK_EQ(text2num("  ff", 16), 255)
    CHECK_EQ(text2num("  +101", 2), 5)
    CHECK_EQ(text2num("ff.8", 16), 255.5)
    CHECK_EQ(text2num("1.1", 2), 1.5)
    CHECK_EQ(text2num(null), null)
    CHECK_EQ(text2num(123), 123)
    CHECK_EQ(text2num(list()), null)

/proc/lit_format_radix_unsigned()
    CHECK_EQ(lowertext(num2text(4294967040, 8, 16)), "ffffff00")

/proc/lit_format_radix_leading_space_neg()
    CHECK_EQ(text2num("  -ff", 16), -255)

/proc/lit_color_named_and_bounds()
    CHECK_EQ(rgb(red = 16, green = 32, blue = 48), "#102030")
    CHECK_EQ(rgb(red = 16, green = 32, blue = 48, alpha = 64), "#10203040")
    CHECK_EQ(rgb(16, 32, 48, space = COLORSPACE_RGB), "#102030")
    CHECK_EQ(rgb(10, 20, 30, -5), "#0a141e00")
    CHECK_EQ(rgb(10, 20, 30, 300), "#0a141eff")

    CHECK_EQ(rgb(h = 360, s = 100, l = 50), "#ff0000")
    CHECK_EQ(rgb(h = -120, s = 100, l = 50), "#0000ff")
    CHECK_EQ(rgb(h = 480, s = 100, v = 100, space = COLORSPACE_HSV), "#00ff00")
    CHECK_EQ(rgb(h = 120, s = 100, v = 0, space = COLORSPACE_HSV), "#000000")
    CHECK_EQ(rgb(h = 120, s = 0, v = 100, space = COLORSPACE_HSV), "#ffffff")
    CHECK_EQ(rgb(h = 120, s = 100, l = 0, space = COLORSPACE_HSL), "#000000")
    CHECK_EQ(rgb(h = 120, s = 100, l = 100, space = COLORSPACE_HSL), "#ffffff")
    CHECK_EQ(rgb(h = 120, s = 0, l = 50, space = COLORSPACE_HSL), "#808080")
    CHECK_EQ(rgb(hue = 0, chroma = 0, y = 0, space = COLORSPACE_HCY), "#000000")
    CHECK_EQ(rgb(h = 0, c = 0, y = 100, space = COLORSPACE_HCY), "#ffffff")
    CHECK_EQ(rgb(h = 0, c = 0, y = 50, space = COLORSPACE_HCY), "#808080")

    var/list/up = rgb2num("#FF8000")
    CHECK_EQ(up.len, 3)
    CHECK_EQ(up[1], 255)
    CHECK_EQ(up[2], 128)
    CHECK_EQ(up[3], 0)
    var/list/hsva = rgb2num("#ff000040", COLORSPACE_HSV)
    CHECK_EQ(hsva.len, 4)
    CHECK_EQ(hsva[1], 0)
    CHECK_EQ(hsva[2], 100)
    CHECK_EQ(hsva[3], 100)
    CHECK_EQ(hsva[4], 64)
    var/list/hcya = rgb2num("#80808040", COLORSPACE_HCY)
    CHECK_EQ(hcya.len, 4)
    CHECK_EQ(hcya[2], 0)
    CHECK_EQ(hcya[4], 64)

    CHECK_EQ(rgb2num("black").Join(","), "0,0,0")
    CHECK_EQ(rgb2num("white").Join(","), "255,255,255")
    CHECK_EQ(rgb2num("blue").Join(","), "0,0,255")
    CHECK_EQ(rgb2num("yellow").Join(","), "255,255,0")
    CHECK_EQ(rgb2num("magenta").Join(","), "255,0,255")
    CHECK_EQ(rgb2num("fuchsia").Join(","), "255,0,255")
    CHECK_EQ(rgb2num("silver").Join(","), "192,192,192")
    CHECK_EQ(rgb2num("maroon").Join(","), "128,0,0")
    CHECK_EQ(rgb2num("olive").Join(","), "128,128,0")
    CHECK_EQ(rgb2num("purple").Join(","), "128,0,128")
    CHECK_EQ(rgb2num("navy").Join(","), "0,0,128")
    CHECK_EQ(rgb2num("teal").Join(","), "0,128,128")

/proc/lit_color_rgb_null_alpha()
    CHECK_EQ(rgb(0, 100, 50, null, COLORSPACE_HSL), "#ff0000")

/proc/lit_color_gradient_gaps()
    var/list/wide = list(-10, "#000000", 10, "#ffffff")
    CHECK_EQ(gradient(wide, -20), "#000000")
    CHECK_EQ(gradient(wide, 0), "#7f7f7f")
    CHECK_EQ(gradient(wide, 20), "#ffffff")

    var/list/loop_start = list("loop", 0, "#ff0000", 1, "#00ff00")
    CHECK_EQ(gradient(loop_start, 1.5), gradient(loop_start, 0.5))

    var/hsv_mid = gradient(list(0, "#ff0000", 1, "#00ff00", "space" = COLORSPACE_HSV), 0.5)
    CHECK_EQ(hsv_mid, "#ffff00")
    var/hcy_mid = gradient(list(0, "#000000", 1, "#ffffff", "space" = COLORSPACE_HCY), 0.5)
    CHECK_EQ(hcy_mid, "#808080")

    CHECK_EQ(gradient(list(0, "#f000", 1, "#f00f"), 0.5), "#ff00007f")
    CHECK_EQ(gradient(list(0.25, "#ff0000", 0.75, "#0000ff"), 0), "#ff0000")
    CHECK_EQ(gradient(list(0.25, "#ff0000", 0.75, "#0000ff"), 1), "#0000ff")

/proc/lit_color_gradient_omitted_color()
    var/list/bands = list(0.1, "#f00", 0.3, "#ff0", 0.4, 0.6, "#008000", 0.7, 0.9, "#00f")
    CHECK_EQ(gradient(bands, 0.35), "#ffff00")
    CHECK_EQ(gradient(bands, 0.4), "#ffff00")
    CHECK_EQ(gradient(bands, 0.65), "#008000")
    CHECK_EQ(gradient(bands, 0.7), "#008000")

/proc/lit_color_gradient_loop_negative()
    var/list/looped = list(0, "#ff0000", 1, "#00ff00", "loop")
    CHECK_EQ(gradient(looped, -0.25), gradient(looped, 0.75))

/proc/lit_generator_edges()
    var/generator/g4 = generator("num", 4, 4)
    var/generator/g2 = generator("num", 2, 2)
    CHECK_EQ((g4 - 1).Rand(), 3)
    CHECK_EQ((g4 / 4).Rand(), 1)
    CHECK_EQ(((g4 + g2) * 2 - 1).Rand(), 11)
    CHECK_EQ((-(g4 + g2)).Rand(), -6)

    CHECK_VALUE((g4 / g2)?.Rand(), 2)

    var/lhs_err = 0
    var/lhs_res
    try
        lhs_res = 5 + g4
    catch(var/exception/e)
        lhs_err = istype(e)
    CHECK_EQ(lhs_err, 1)
    CHECK_EQ(lhs_res, null)

    var/generator/rev = generator("num", 5, 1)
    var/rv = rev.Rand()
    CHECK_EQ(rv >= 1 && rv <= 5, 1)

    var/generator/gca = generator("color", "#10203040", "#10203040")
    CHECK_EQ(gca.Rand(), "#10203040")

    var/generator/gc0 = generator("circle", 0, 0)
    var/c0 = gc0.Rand()
    CHECK_EQ(c0[1], 0)
    CHECK_EQ(c0[2], 0)

    var/generator/gs0 = generator("sphere", 0, 0)
    var/s0 = gs0.Rand()
    CHECK_EQ(s0[1], 0)
    CHECK_EQ(s0[2], 0)
    CHECK_EQ(s0[3], 0)

    var/generator/gsq0 = generator("square", 0, 0)
    var/sq0 = gsq0.Rand()
    CHECK_EQ(sq0[1], 0)
    CHECK_EQ(sq0[2], 0)

    var/generator/gcb0 = generator("cube", 0, 0)
    var/cb0 = gcb0.Rand()
    CHECK_EQ(cb0[1], 0)
    CHECK_EQ(cb0[2], 0)
    CHECK_EQ(cb0[3], 0)

    var/generator/gc5 = generator("circle", 5, 5)
    var/c5 = gc5.Rand()
    CHECK_EQ(round(sqrt(c5[1] * c5[1] + c5[2] * c5[2]), 0.0625), 5)

    var/generator/gs4 = generator("sphere", 4, 4)
    var/s4 = gs4.Rand()
    CHECK_EQ(round(sqrt(s4[1] * s4[1] + s4[2] * s4[2] + s4[3] * s4[3]), 0.0625), 4)

    var/generator/gsq = generator("square", 2, 5)
    var/sq = gsq.Rand()
    var/sq_m = max(abs(sq[1]), abs(sq[2]))
    CHECK_EQ(sq_m >= 1.999 && sq_m <= 5.001, 1)

    var/generator/gcb = generator("cube", 1, 3)
    var/cb = gcb.Rand()
    var/cb_m = max(abs(cb[1]), abs(cb[2]), abs(cb[3]))
    CHECK_EQ(cb_m >= 0.999 && cb_m <= 3.001, 1)

#if DM_BUILD >= 1648
    var/generator/gb_eq = generator("box", vector(2, -3, 4), vector(2, -3, 4))
    var/vector/vb = gb_eq.Rand()
    CHECK_EQ(istype(vb, /vector), 1)
    CHECK_EQ(vb.x, 2)
    CHECK_EQ(vb.y, -3)
    CHECK_EQ(vb.z, 4)

    var/generator/gtr = generator("vector", vector(1, 2), vector(1, 2)) * matrix(3, 4, MATRIX_TRANSLATE)
    var/vector/vtr = gtr.Rand()
    CHECK_EQ(vtr.x, 4)
    CHECK_EQ(vtr.y, 6)

#else
    var/generator/gb_eq = generator("box", list(2, -3, 4), list(2, -3, 4))
    var/list/vb = gb_eq.Rand()
    CHECK_EQ(islist(vb), 1)
    CHECK_EQ(vb[1], 2)
    CHECK_EQ(vb[2], -3)
    CHECK_EQ(vb[3], 4)

    var/generator/gtr = generator("vector", list(1, 2, 0), list(1, 2, 0)) * matrix(3, 4, MATRIX_TRANSLATE)
    var/list/vtr = gtr.Rand()
    CHECK_EQ(vtr[1], 4)
    CHECK_EQ(vtr[2], 6)


    var/list/cm3 = list(2,0,0,0, 0,3,0,0, 0,0,4,0, 0,0,0,1, 1,2,3,0)
    var/generator/gm3 = generator("vector", list(1, 2, 3), list(1, 2, 3)) * cm3
    var/list/vm3 = gm3.Rand()
    CHECK_EQ(vm3[1], 3)
    CHECK_EQ(vm3[2], 8)
    CHECK_EQ(vm3[3], 15)
#endif

/proc/lit_ieee_comparisons()
    var/pinf = 1.#INF
    var/ninf = -1.#INF
    var/nan = 1.#IND
    CHECK_EQ(isnum(pinf), 1)
    CHECK_EQ(isnum(ninf), 1)
    CHECK_EQ(isnum(nan), 1)
    CHECK_EQ(nan == nan, 0)
    CHECK_EQ(nan != nan, 1)
    CHECK_EQ(nan < 0, 0)
    CHECK_EQ(nan > 0, 0)
    CHECK_EQ(nan <= 0, 0)
    CHECK_EQ(nan >= 0, 0)
    CHECK_EQ(nan < pinf, 0)
    CHECK_EQ(nan > ninf, 0)
    CHECK_EQ(pinf == pinf, 1)
    CHECK_EQ(ninf == ninf, 1)
    CHECK_EQ(pinf != ninf, 1)
    CHECK_EQ(ninf < 0, 1)
    CHECK_EQ(pinf > 0, 1)
    CHECK_EQ(ninf < pinf, 1)
#if DM_VERSION >= 516
    CHECK_EQ(sign(pinf), 1)
    CHECK_EQ(sign(ninf), -1)
#endif

/proc/lit_math_domain_boundaries()
    CHECK_EQ(0 ** 0, 1)
    CHECK_EQ(0 ** 2, 0)
    CHECK_EQ((-2) ** 3, -8)
    CHECK_EQ((-2) ** 2, 4)
    CHECK_EQ(4 ** 0.5, 2)
    CHECK_EQ(log(10, 1), 0)
    CHECK_EQ(log(2, 2), 1)
    CHECK_EQ(sqrt(1), 1)
    CHECK_EQ(abs(-1.#INF), 1.#INF)
    CHECK_EQ(abs(1.#INF), 1.#INF)

    CHECK_EQ(round(0.5, 1), 1)
    CHECK_EQ(round(-0.5, 1), 0)
    CHECK_EQ(round(-2.5, 1), -2)
    CHECK_EQ(round(-7, 4), -8)
    CHECK_EQ(round(-7, -4), -8)
    CHECK_EQ(round(0, 5), 0)

    CHECK_EQ(floor(0), 0)
    CHECK_EQ(ceil(0), 0)
    CHECK_EQ(trunc(0), 0)
    CHECK_EQ(fract(0), 0)
    CHECK_EQ(floor(-0.5), -1)
    CHECK_EQ(ceil(-0.5), 0)
    CHECK_EQ(trunc(-0.5), 0)
    CHECK_EQ(fract(-0.5), -0.5)

    CHECK_EQ(round(sin(0), 0.0625), 0)
    CHECK_EQ(round(sin(90), 0.0625), 1)
    CHECK_EQ(round(sin(180), 0.0625), 0)
    CHECK_EQ(round(sin(270), 0.0625), -1)
    CHECK_EQ(round(sin(360), 0.0625), 0)
    CHECK_EQ(round(cos(0), 0.0625), 1)
    CHECK_EQ(round(cos(90), 0.0625), 0)
    CHECK_EQ(round(cos(270), 0.0625), 0)
    CHECK_EQ(round(cos(360), 0.0625), 1)
    CHECK_EQ(round(tan(0), 0.0625), 0)
    CHECK_EQ(round(tan(180), 0.0625), 0)

    CHECK_EQ(min(list()), null)
    CHECK_EQ(max(list()), null)
    CHECK_EQ(min(5), 5)
    CHECK_EQ(max(-3), -3)
    CHECK_EQ(min(null, null), null)
    CHECK_EQ(max(null, null), null)
    CHECK_EQ(min("a", "Z"), "Z")
    CHECK_EQ(max("a", "Z"), "a")
    CHECK_EQ(min(-1.#INF, 0), -1.#INF)
    CHECK_EQ(max(1.#INF, 0), 1.#INF)

    var/list/empty = list()
    CHECK_EQ(clamp(empty, 0, 10) == empty, 1)
    CHECK_EQ(empty.len, 0)
    CHECK_EQ(clamp(1, 1, 5), 1)
    CHECK_EQ(clamp(5, 1, 5), 5)

    var/matrix/id = matrix()
    CHECK_EQ(id.a, 1)
    CHECK_EQ(id.b, 0)
    CHECK_EQ(id.c, 0)
    CHECK_EQ(id.d, 0)
    CHECK_EQ(id.e, 1)
    CHECK_EQ(id.f, 0)

/proc/lit_random_deterministic_edges()
    CHECK_EQ(roll("1d1"), 1)
    CHECK_EQ(roll("0d6"), 0)
    CHECK_EQ(roll("2d1+0"), 2)
    CHECK_EQ(roll("2d1-5"), -3)
    CHECK_EQ(roll(0, 6), 0)
    CHECK_EQ(rand(-5, -5), -5)
    CHECK_EQ(rand(5, 5), 5)
    CHECK_EQ(pick(42), 42)

    var/empty_pick_err = 0
    var/empty_pick_val
    try
        empty_pick_val = pick(list())
    catch(var/exception/e)
        empty_pick_err = istype(e)
    CHECK_EQ(empty_pick_err, 1)
    CHECK_EQ(empty_pick_val, null)

    var/h1 = noise_hash(1, 2)
    var/h2 = noise_hash(2, 1)
    CHECK_EQ(h1 >= 0 && h1 < 1, 1)
    CHECK_EQ(h1 != h2, 1)
    var/hf = noise_hash(-3.5, 0.25)
    CHECK_EQ(noise_hash(list(-3.5, 0.25)), hf)
    CHECK_EQ(noise_hash(3.5) >= 0 && noise_hash(3.5) < 1, 1)
