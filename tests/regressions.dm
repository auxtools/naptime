/proc/register_regressions()
#ifdef HAS_ICON_SIZE
    test("icons/size/empty", /proc/test_empty_icon_size, 2993746)
#else
    unsupported("icons/size/empty", "requires 516.1690", 2993746)
#endif
    test("text/trim/empty", /proc/test_trim_empty, 2952641)
    test("text/trim/boundaries", /proc/test_trim_boundaries, 2952641)
#ifdef HAS_FOR_LABELS
    test("flow/labels/continue", /proc/test_label_continue, 2993676)
#else
    skip("flow/labels/continue", "compiler rejects labeled for on 516.1690", 2993676)
#endif
    test("json/control_characters", /proc/test_json_controls, 2993023)
    test("json/control_characters/escape", /proc/test_json_control_escape, 2993023)
#ifdef SAFE_NESTED_ITERATION
    test("flow/iteration/throw", /proc/test_nested_iteration, 2993173)
#else
    skip("flow/iteration/throw", "nested iteration can hang before 516.1690", 2993173)
#endif
    test("vars/membership", /proc/test_vars_membership, 2970007)

#ifdef HAS_ICON_SIZE
/proc/test_empty_icon_size()
    var/icon/i = icon()
    var/vector/size = i.Size()
    CHECK_EQ(size.x, 0)
    CHECK_EQ(isnull(world.log), 0)
    var/height
    CHECK_CALL(height = size.y)
    CHECK_EQ(height, 0)
#endif

/datum/membership
    var/meow = "meow"

/proc/test_vars_membership()
    var/datum/membership/d = new
    CHECK_EQ("meow" in d.vars, 1)
    CHECK_EQ(d.vars.Find("meow") > 0, 1)
    CHECK_EQ("missing_field" in d.vars, 0)
    CHECK_EQ(d.vars.Find("missing_field"), 0)
    var/obj/o = new
    CHECK_EQ("name" in o.vars, 1)
    CHECK_EQ(o.vars.Find("name") > 0, 1)
    del o

/proc/test_json_controls()
    for(var/code = 1 to 31)
        var/raw = ascii2text(code)
        var/encoded = json_encode(raw)
        CHECK_EQ(findtextEx(encoded, raw), 0)
        CHECK_EQ(text2ascii(json_decode(encoded)), code)
    var/mixed = "a\n\t[ascii2text(13)]\"\\b"
    CHECK_EQ(json_decode(json_encode(list(mixed)))[1], mixed)

/proc/test_json_control_escape()
    var/encoded = json_encode(ascii2text(27))
    CHECK_EQ(encoded, "\"\\u001b\"")

/proc/test_nested_iteration()
    var/trace = ""
    var/iterations = 0
    for(var/i in list(1, 2, 3))
        if(++iterations > 3)
            break
        try
            for(var/j in list("a", "b"))
                trace += "[i][j]"
                if(j == "a")
                    throw j
        catch(var/letter)
            CHECK_EQ(letter, "a")
    CHECK_EQ(iterations, 3)
    CHECK_EQ(trace, "1a2a3a")

/proc/test_trim_empty()
    CHECK_EQ(trimtext(""), "")
    CHECK_EQ(trimtext("   "), "")
    CHECK_EQ(trimtext("\n\t"), "")

/proc/test_trim_boundaries()
    CHECK_EQ(trimtext(" leading"), "leading")
    CHECK_EQ(trimtext("trailing "), "trailing")
    CHECK_EQ(trimtext("\t a  b \n"), "a  b")
    CHECK_EQ(trimtext("é"), "é")

#ifdef HAS_FOR_LABELS
/proc/test_label_continue()
    var/trace = ""
    outer:
        for(var/i = 1 to 3)
            for(var/j = 1 to 2)
                trace += "[i][j]"
                if(i == 2)
                    continue outer
            trace += "."
    CHECK_EQ(trace, "1112.213132.")
#endif
