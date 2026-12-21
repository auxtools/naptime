#define CW6_ID(x) x
#define CW6_WRAP(a, b) list(list2params(list(a)), b)
#define CW6_HASH_DOC(x) {"#5 [x]"}
#define CW6_HASH_SPAN(msg) {"<span style="color:#800">[msg]</span>"}
#define CW6_N15 999999999999999
#define CW6_N16 1000000000000000

/proc/register_compiler_wave6b()
    test("compiler/initial/global_and_local", /proc/cw6_initial_global_and_local, 72219)
    test("compiler/macro/doc_string_arg", /proc/cw6_macro_doc_string_arg, 72383)
    test("compiler/macro/assert_list_index", /proc/cw6_macro_assert_list_index, 80701)
    test("compiler/macro/hash_number_raw", /proc/cw6_macro_hash_number_raw, 86021)
    test("flow/switch/null_vs_zero", /proc/cw6_switch_null_vs_zero, 95320)
    test("compiler/comments/line_backslash", /proc/cw6_comments_line_backslash, 105733)
    test("compiler/vars/override_interaction", /proc/cw6_vars_override_interaction, 113773)
    test("compiler/vars/datum_color_member_call", /proc/cw6_vars_datum_color_member_call, 1028703)
    test("compiler/vars/local_builtin_name", /proc/cw6_vars_local_builtin_name, 1223583)
    test("compiler/vars/empty_icon_state", /proc/cw6_vars_empty_icon_state, 1390287)
    test("compiler/colon/m_prefix_vars", /proc/cw6_colon_m_prefix_vars, 1511113)
    test("compiler/paths/text2path_proc_verb", /proc/cw6_paths_text2path_proc_verb, 1622291)
    test("compiler/macro/large_decimal_literal", /proc/cw6_macro_large_decimal_literal, 1761487)
    test("compiler/vars/list_viewers_member", /proc/cw6_vars_list_viewers_member, 1829625)
    test("compiler/vars/path_declared_var", /proc/cw6_vars_path_declared_var, 1844695)

var/cw6_global_text = "orig"
var/cw6_global_num = 5

/mob/cw6_init_mob
    var/my_text = "orig"
    var/my_num = 5

/proc/cw6_initial_global_and_local()
    var/mob/cw6_init_mob/m = new
    var/local_num = 5
    cw6_global_text = "changed"
    cw6_global_num = 3
    m.my_text = "changed"
    m.my_num = 3
    local_num -= 2
    var/init_gt = initial(cw6_global_text)
    var/init_gn = initial(cw6_global_num)
    var/init_mt = initial(m.my_text)
    var/init_mn = initial(m.my_num)
    var/live_gt = cw6_global_text
    var/live_gn = cw6_global_num
    cw6_global_text = "orig"
    cw6_global_num = 5
    CHECK_EQ(live_gt, "changed")
    CHECK_EQ(live_gn, 3)
    CHECK_EQ(m.my_text, "changed")
    CHECK_EQ(m.my_num, 3)
    CHECK_EQ(local_num, 3)
    CHECK_EQ(init_mt, "orig")
    CHECK_EQ(init_mn, 5)
    CHECK_EQ(init_gt, "orig")
    CHECK_EQ(init_gn, 5)
    del m

/proc/cw6_macro_doc_string_arg()
    var/bare = CW6_ID({"a "quoted" value"})
    var/paren = (CW6_ID({"a "quoted" value"}))
    var/expected = "a \"quoted\" value"
    CHECK_EQ(bare, expected)
    CHECK_EQ(paren, expected)
    var/list/wrapped = CW6_WRAP({"<tag k="v">"}, "second_arg")
    CHECK_EQ(wrapped.len, 2)
    CHECK_EQ(wrapped[2], "second_arg")
    var/list/decoded = params2list(wrapped[1])
    CHECK_EQ(decoded.len, 1)
    CHECK_EQ(decoded[1], "<tag k=\"v\">")

/proc/cw6_macro_assert_list_index()
    var/list/keys = list("alpha", "beta", "gamma")
    for(var/i in 1 to keys.len)
        ASSERT(keys[i])
    var/list/nums = list(10, 20, 30)
    for(var/i in 1 to nums.len)
        ASSERT(isnum(nums[i]))
        nums[i]++
    CHECK_EQ(nums.Join(","), "11,21,31")

/proc/cw6_macro_hash_number_raw()
    CHECK_EQ(CW6_HASH_DOC("ok"), "#5 ok")
    CHECK_EQ(CW6_HASH_SPAN("hi"), "<span style=\"color:#800\">hi</span>")

/proc/cw6_switch_null_first(v)
    switch(v)
        if(null)
            return "null"
        if(0)
            return "zero"
        else
            return "default"

/proc/cw6_switch_zero_first(v)
    switch(v)
        if(0)
            return "zero"
        if(null)
            return "null"
        else
            return "default"

/proc/cw6_switch_null_vs_zero()
    CHECK_EQ(cw6_switch_null_first(null), "null")
    CHECK_EQ(cw6_switch_null_first(0), "zero")
    CHECK_EQ(cw6_switch_null_first(1), "default")
    CHECK_EQ(cw6_switch_zero_first(null), "null")
    CHECK_EQ(cw6_switch_zero_first(0), "zero")
    CHECK_EQ(cw6_switch_zero_first(1), "default")
    var/lit_null_first = "unset"
    switch(null)
        if(0)
            lit_null_first = "zero"
        if(null)
            lit_null_first = "null"
    CHECK_EQ(lit_null_first, "null")
    var/lit_zero_first = "unset"
    switch(0)
        if(null)
            lit_zero_first = "null"
        if(0)
            lit_zero_first = "zero"
    CHECK_EQ(lit_zero_first, "zero")

/proc/cw6_comments_line_backslash()
    var/single_ran = 0
    // trailing single backslash continues onto next line \
    single_ran = 1
    var/double_ran = 0
    // trailing double backslash in line comment \\
    double_ran = 1
    var/plain_ran = 0
    // plain comment does not continue
    plain_ran = 1
    var/explicit_ran = 0
    // explicit_ran = 1
    CHECK_EQ(single_ran, 0)
    CHECK_EQ(plain_ran, 1)
    CHECK_EQ(explicit_ran, 0)
    CHECK_EQ(double_ran, 0)

/mob/cw6_cake_mob
    var/cake = "frosting"
    var/count = 7

/proc/cw6_vars_override_interaction()
    var/mob/cw6_cake_mob/m = new
    CHECK_EQ(m.cake, "frosting")
    CHECK_EQ(initial(m.cake), "frosting")
    CHECK_EQ(m.vars["cake"], "frosting")
    CHECK_EQ(m.count, 7)
    CHECK_EQ(initial(m.count), 7)
    CHECK_EQ(m.vars["count"], 7)
    var/image/img = image(loc = m)
    img.override = 0
    CHECK_EQ(img.override, 0)
    img.override = 1
    CHECK_EQ(img.override, 1)
    CHECK_EQ(m.cake, "frosting")
    CHECK_EQ(initial(m.cake), "frosting")
    CHECK_EQ(m.vars["cake"], "frosting")
    CHECK_EQ(m.count, 7)
    CHECK_EQ(initial(m.count), 7)
    CHECK_EQ(m.vars["count"], 7)
    del img
    del m

/datum/cw6_color_obj
    var/red = 0xFF
    var/green = 0xFF
    var/blue = 0xFF
    New(r = 0xFF, g = 0xFF, b = 0xFF)
        red = r
        green = g
        blue = b
    proc/SetColor(r, g, b)
        red = r
        green = g
        blue = b

/datum/cw6_color_bare
    var/datum/cw6_color_obj/color = new()
    New()
        color.SetColor(1, 1, 1)

/datum/cw6_color_src
    var/datum/cw6_color_obj/color = new()
    New()
        src.color.SetColor(1, 1, 1)

/datum/cw6_color_palette
    var/datum/cw6_color_obj/palette = new()
    New()
        palette.SetColor(1, 1, 1)

/proc/cw6_vars_datum_color_member_call()
    var/datum/cw6_color_obj/base = new
    CHECK_EQ(base.red, 0xFF)
    CHECK_EQ(base.green, 0xFF)
    CHECK_EQ(base.blue, 0xFF)
    var/datum/cw6_color_bare/bare = new
    CHECK_EQ(bare.color.red, 1)
    CHECK_EQ(bare.color.green, 1)
    CHECK_EQ(bare.color.blue, 1)
    var/datum/cw6_color_src/scoped = new
    CHECK_EQ(scoped.color.red, 1)
    CHECK_EQ(scoped.color.green, 1)
    CHECK_EQ(scoped.color.blue, 1)
    var/datum/cw6_color_palette/renamed = new
    CHECK_EQ(renamed.palette.red, 1)
    CHECK_EQ(renamed.palette.green, 1)
    CHECK_EQ(renamed.palette.blue, 1)
    del base
    del bare
    del scoped
    del renamed

/datum/cw6_link_box
    proc/ping()
        return 7

/proc/cw6_vars_local_builtin_name()
    var/datum/cw6_link_box/link = new
    CHECK_EQ(link.ping(), 7)
    del link

/mob/cw6_empty_state
    icon_state = ""

/mob/cw6_rt_empty_state

/proc/cw6_vars_empty_icon_state()
    var/icon/src_ico = icon('isolated/grid.gif')
    src_ico.DrawBox("#ff0000", 1, 1, 2, 3)
    var/icon/other_ico = icon('isolated/grid.gif')
    other_ico.DrawBox("#00ff00", 1, 1, 2, 3)
    var/icon/other2_ico = icon('isolated/grid.gif')
    other2_ico.DrawBox("#0000ff", 1, 1, 2, 3)
    src_ico.Insert(other_ico, "Other")
    src_ico.Insert(other2_ico, "Other2")
    var/list/src_states = icon_states(src_ico)
    CHECK_EQ(src_states.len, 3)
    CHECK_EQ("" in src_states, 1)
    CHECK_EQ("Other" in src_states, 1)
    CHECK_EQ("Other2" in src_states, 1)

    var/icon/direct_null = icon(src_ico, null)
    var/list/direct_null_states = icon_states(direct_null)
    CHECK_EQ(direct_null_states.len, 3)
    var/icon/direct_empty = icon(src_ico, "")
    var/list/direct_empty_states = icon_states(direct_empty)
    CHECK_EQ(direct_empty_states.len, 1)
    CHECK_EQ(direct_empty.GetPixel(1, 1), "#ff0000")

    var/mob/cw6_empty_state/m_decl = new
    m_decl.icon = src_ico
    var/decl_state = m_decl.icon_state
    var/decl_is_null = isnull(decl_state)
    var/decl_is_text = istext(decl_state)
    var/icon/decl_extracted = icon(m_decl.icon, m_decl.icon_state)
    var/list/decl_states = icon_states(decl_extracted)

    var/mob/cw6_rt_empty_state/m_rt = new
    m_rt.icon = src_ico
    m_rt.icon_state = "Other"
    CHECK_EQ(m_rt.icon_state, "Other")
    var/icon/rt_other = icon(m_rt.icon, m_rt.icon_state)
    var/list/rt_other_states = icon_states(rt_other)
    CHECK_EQ(rt_other_states.len, 1)
    CHECK_EQ(rt_other.GetPixel(1, 1), "#00ff00")

    m_rt.icon_state = ""
    CHECK_EQ(isnull(m_rt.icon_state), 0)
    CHECK_EQ(istext(m_rt.icon_state), 1)
    CHECK_EQ(m_rt.icon_state, "")
    var/icon/rt_extracted = icon(m_rt.icon, m_rt.icon_state)
    var/list/rt_states = icon_states(rt_extracted)
    CHECK_EQ(rt_states.len, 1)
    CHECK_EQ(rt_extracted.GetPixel(1, 1), "#ff0000")

    CHECK_EQ(decl_is_null, 0)
    CHECK_EQ(decl_is_text, 1)
    CHECK_EQ(decl_state, "")
    CHECK_EQ(decl_states.len, 1)
    del m_decl
    del m_rt

/datum/cw6_m_vars
    var/m = "m_init"
    var/my_atom = "my_init"
    var/Mfield = "M_init"
    var/other_val = "other_init"

/proc/cw6_colon_m_prefix_vars()
    var/u = new /datum/cw6_m_vars
    CHECK_EQ(u:m, "m_init")
    CHECK_EQ(u:my_atom, "my_init")
    CHECK_EQ(u:Mfield, "M_init")
    CHECK_EQ(u:other_val, "other_init")
    u:m = "m_next"
    u:my_atom = "my_next"
    u:Mfield = "M_next"
    u:other_val = "other_next"
    CHECK_EQ(u:m, "m_next")
    CHECK_EQ(u:my_atom, "my_next")
    CHECK_EQ(u:Mfield, "M_next")
    CHECK_EQ(u:other_val, "other_next")
    del u

/mob/cw6_pv
    proc/ping()
        return "pong"
    verb/shout()
        return "hi"

/proc/cw6_paths_text2path_proc_verb()
    CHECK_EQ(text2path("/mob/cw6_pv/proc/ping"), /mob/cw6_pv/proc/ping)
    CHECK_EQ(text2path("/mob/cw6_pv/verb/shout"), /mob/cw6_pv/verb/shout)
    var/list/lit_procs = typesof(/mob/cw6_pv/proc)
    var/list/lit_verbs = typesof(/mob/cw6_pv/verb)
    CHECK_EQ(/mob/cw6_pv/proc/ping in lit_procs, 1)
    CHECK_EQ(/mob/cw6_pv/verb/shout in lit_verbs, 1)
    var/proc_container = text2path("/mob/cw6_pv/proc")
    var/verb_container = text2path("/mob/cw6_pv/verb")
    CHECK_EQ(proc_container, /mob/cw6_pv/proc)
    CHECK_EQ(verb_container, /mob/cw6_pv/verb)

/proc/cw6_macro_large_decimal_literal()
    var/expected_n15 = 1e15
    CHECK_EQ(CW6_N15 > 2147483647, 1)
    CHECK_EQ(CW6_N15 == expected_n15, 1)
    CHECK_EQ(CW6_N16 == 1e15, 1)
    CHECK_EQ(1e15 > 2147483647, 1)

/datum/cw6_viewers_holder
    var/list/viewers = list()
    proc/add_one()
        viewers.Add(1)
        return viewers.len

/proc/cw6_vars_list_viewers_member()
    var/datum/cw6_viewers_holder/h = new
    CHECK_EQ(h.add_one(), 1)
    CHECK_EQ(h.viewers.len, 1)
    CHECK_EQ(h.viewers[1], 1)
    del h

/obj/cw6_path_myobj/var/myvar = "Impossible!"

/proc/cw6_vars_path_declared_var()
    var/obj/cw6_path_myobj/o = new
    CHECK_EQ(o.myvar, "Impossible!")
    CHECK_EQ(o:myvar, "Impossible!")
    CHECK_EQ(o.vars["myvar"], "Impossible!")
    CHECK_EQ(o:vars["myvar"], "Impossible!")
    del o

#undef CW6_ID
#undef CW6_WRAP
#undef CW6_HASH_DOC
#undef CW6_HASH_SPAN
#undef CW6_N15
#undef CW6_N16
