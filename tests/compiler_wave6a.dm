/proc/register_compiler_wave6a()
    test("compiler/precedence/assign_before_in", /proc/w6a_test_assign_before_in, 2348410)
    test("compiler/warnings/paren_ternary_side_effect", /proc/w6a_test_paren_ternary_side_effect, 2374624)
    test("compiler/macro/string_commas_arg", /proc/w6a_test_macro_string_commas_arg, 2061007)
    test("compiler/macro/undef_after_interp", /proc/w6a_test_macro_undef_after_interp, list(2072419, 2351771))
    test("compiler/macro/override_redefine", /proc/w6a_test_macro_override_redefine, 2357979)
    test("compiler/macro/comment_apostrophe_arg", /proc/w6a_test_macro_comment_apostrophe_arg, 2387786)
    test("compiler/macro/raw_string_define_interp", /proc/w6a_test_macro_raw_string_define_interp, 2388166)
    test("compiler/macro/div_expr_arg", /proc/w6a_test_macro_div_expr_arg, 2388966)
    test("compiler/macro/trailing_slash_typepath", /proc/w6a_test_macro_trailing_slash_typepath, 2389183)
    test("compiler/macro/interp_replacetext_newline", /proc/w6a_test_macro_interp_replacetext_newline, 2586905)
    test("compiler/macro/nested_define_values", /proc/w6a_test_nested_define_values, 2845642)
    test("compiler/offsets/modified_mob_pixel_w", /proc/w6a_test_modified_mob_pixel_w, 2195233)
    test("compiler/stddef/pixel_scale_constant", /proc/w6a_test_pixel_scale_constant, 2219030)
    test("compiler/particles/generator_const_init", /proc/w6a_test_particles_generator_const_init, 2652318)
    test("compiler/particles/movable_decl_init", /proc/w6a_test_particles_movable_decl_init, 2652324)
    test("compiler/identifiers/operator_as_name", /proc/w6a_test_operator_as_name, 2299408)
    test("compiler/vars/world_vars_colon", /proc/w6a_test_world_vars_colon, 2128084)
    test("compiler/vars/repeated_const_path_values", /proc/w6a_test_repeated_const_path_values, 2130844)
    test("compiler/vars/local_output_join", /proc/w6a_test_local_output_join, 2347010)
    test("compiler/vars/param_leading_slash_var", /proc/w6a_test_param_leading_slash_var, 2830750)
    test("compiler/text/empty_interp_controls", /proc/w6a_test_empty_interp_controls, 2109783)
    test("compiler/typesof/top_level_verb", /proc/w6a_test_typesof_top_level_verb, 2128831)
    test("compiler/initial/list_init_value", /proc/w6a_test_initial_list_init_value, 2122508)
    test("compiler/initial/wrong_runtime_type", /proc/w6a_test_initial_wrong_runtime_type, 2173445)
    test("compiler/initial/modified_type_path", /proc/w6a_test_initial_modified_type_path, 2175332)
    test("compiler/initial/builtin_type_and_parent", /proc/w6a_test_initial_builtin_type_and_parent, 2274403)
    test("compiler/operators/string_prefix_concat", /proc/w6a_test_string_prefix_concat, 2321852)
    test("compiler/operators/div_null_var_interp", /proc/w6a_test_div_null_var_interp, 2317890)
    test("compiler/procs/global_override_order", /proc/w6a_test_global_override_order, 2925918)
    test("compiler/vars/debug_identifier_if", /proc/w6a_test_debug_identifier_if, 2073467)

/proc/w6a_test_assign_before_in()
    var/a = "t"
    var/list/L = list()
    var/b = "abc"
    b = a in L ? "test" : ""
    CHECK_EQ(b, "t")
    var/c = "abc"
    c += a in L ? "test" : ""
    CHECK_EQ(c, "abct")
    var/b_grouped = "abc"
    b_grouped = (a in L) ? "test" : ""
    CHECK_EQ(b_grouped, "")
    var/c_grouped = "abc"
    c_grouped += (a in L) ? "test" : ""
    CHECK_EQ(c_grouped, "abc")

/datum/w6a_tern_box
    var/hits_a = 0
    var/hits_b = 0

    proc/hit_a()
        hits_a++
        return 1

    proc/hit_b()
        hits_b++
        return 2

/proc/w6a_test_paren_ternary_side_effect()
    var/datum/w6a_tern_box/b = new
    var/flag = 1
    (flag ? b.hit_a() : b.hit_b())
    flag = 0
    (flag ? b.hit_a() : b.hit_b())
    CHECK_EQ(b.hits_a, 1)
    CHECK_EQ(b.hits_b, 1)

#define W6A_WRAP(X) "X = [X]"
#define W6A_ID(X) (X)

/proc/w6a_test_macro_string_commas_arg()
    CHECK_EQ(W6A_WRAP("a,b,c,d"), "X = a,b,c,d")
    CHECK_EQ(W6A_ID("a,b,\"c\",(d)"), "a,b,\"c\",(d)")

#define W6A_UNDEF_A 1
#define W6A_UNDEF_B 2
/proc/w6a_undef_interp_helper(pick_b)
    if(!pick_b)
        return "[W6A_UNDEF_A]"
    return "[W6A_UNDEF_B]"
#undef W6A_UNDEF_A
#undef W6A_UNDEF_B

#define W6A_REDEF_BLAH 1
/proc/w6a_redef_interp_helper()
    return "[W6A_REDEF_BLAH]"
#define W6A_REDEF_BLAH 2
/proc/w6a_redef_call_1()
    return w6a_redef_interp_helper()
#define W6A_REDEF_BLAH 3
/proc/w6a_redef_call_2()
    return w6a_redef_interp_helper()
#undef W6A_REDEF_BLAH

/proc/w6a_test_macro_undef_after_interp()
    CHECK_EQ(w6a_undef_interp_helper(0), "1")
    CHECK_EQ(w6a_undef_interp_helper(1), "2")
    CHECK_EQ(w6a_redef_call_1(), "1")
    CHECK_EQ(w6a_redef_call_2(), "1")

#define W6A_OVR_VAL "first"
#define W6A_OVR_OTHER "keep"
#define W6A_OVR_VAL "second"

/proc/w6a_test_macro_override_redefine()
    CHECK_EQ("[W6A_OVR_VAL]", "second")
    CHECK_EQ(W6A_OVR_OTHER, "keep")

#define W6A_COLLECT(X) list(X)

/proc/w6a_test_macro_comment_apostrophe_arg()
    var/list/items = W6A_COLLECT(list(
        "A", // plain comment
        "B", // aren't apostrophes ignored?
        "C", /* block comment */
        "D" /* don't break on block apostrophe */
    ))
    CHECK_EQ(items.len, 1)
    var/list/inner = items[1]
    CHECK_EQ(inner.len, 4)
    CHECK_EQ(inner.Join(","), "A,B,C,D")

#define W6A_RAW_STYLE @|<span style="font-size:8pt">|

/proc/w6a_test_macro_raw_string_define_interp()
    CHECK_EQ("[W6A_RAW_STYLE]Test", "<span style=\"font-size:8pt\">Test")

#define W6A_PERCENT(val) (round((val)*100, 0.1))

/proc/w6a_test_macro_div_expr_arg()
    var/list/counts = list("ok" = 5)
    var/total_players = 10
    CHECK_EQ(W6A_PERCENT(counts["ok"]/total_players), 50)

#define W6A_SUBTYPES(proto) (typesof(proto) - proto)

/datum/w6a_ts_base
/datum/w6a_ts_base/child

/proc/w6a_test_macro_trailing_slash_typepath()
    var/list/subs = W6A_SUBTYPES(/datum/w6a_ts_base/)
    CHECK_EQ(subs.len, 1)
    CHECK_EQ(subs[1], /datum/w6a_ts_base/child)

var/w6a_browse_captured = null

/proc/w6a_capture_browse_content(content)
    w6a_browse_captured = content
    return content

#define W6A_TO_BROWSER(target, content, title) target << browse(content, title)
#define W6A_TO_BROWSER_CAP(target, content, title) target << browse(w6a_capture_browse_content(content), title)

/proc/w6a_test_macro_interp_replacetext_newline()
    var/to_replace = "\n"
    var/replace_with = "<BR>"
    var/source_text = "some" + to_replace + "text" + to_replace + "here"
    var/mob/w6a_pix_mob/m = new
    var/staged = "[replacetext(source_text, "\n", replace_with)]"

    w6a_browse_captured = null
    W6A_TO_BROWSER_CAP(m, "[replacetext(source_text, "\n", replace_with)]", "window=w6a_inline")
    var/inline_out = w6a_browse_captured

    w6a_browse_captured = null
    W6A_TO_BROWSER_CAP(m, staged, "window=w6a_staged")
    var/staged_out = w6a_browse_captured

    w6a_browse_captured = null
    W6A_TO_BROWSER_CAP(m, "[replacetext(source_text, to_replace, replace_with)]", "window=w6a_var")
    var/var_out = w6a_browse_captured

    w6a_browse_captured = null
    W6A_TO_BROWSER(m, w6a_capture_browse_content("[replacetext(source_text, "\n", replace_with)]"), "window=w6a_direct")
    var/direct_out = w6a_browse_captured

    del m
    CHECK_EQ(inline_out, "some<BR>text<BR>here")
    CHECK_EQ(staged_out, "some<BR>text<BR>here")
    CHECK_EQ(var_out, "some<BR>text<BR>here")
    CHECK_EQ(direct_out, "some<BR>text<BR>here")
    CHECK_EQ(inline_out, staged_out)
    CHECK_EQ(inline_out, var_out)

#define W6A_DEFINE_KW #define
#define W6A_DEFINE_WITH_STMT(NAME, VALUE) \
    var/w6a_ndef_stmt = 4; \
    W6A_DEFINE_KW NAME VALUE
W6A_DEFINE_KW W6A_NDEF_A 1
W6A_DEFINE_WITH_STMT(W6A_NDEF_D, 4)

/proc/w6a_test_nested_define_values()
    CHECK_EQ(W6A_NDEF_A, 1)
    CHECK_EQ(W6A_NDEF_D, 4)
    CHECK_EQ(w6a_ndef_stmt, 4)

/mob/w6a_pix_mob

/proc/w6a_test_modified_mob_pixel_w()
    var/mob/w6a_pix_mob/m = new /mob/w6a_pix_mob { pixel_w = -32; pixel_x = 32; pixel_z = -32; pixel_y = 32 } ()
    CHECK_EQ(m.pixel_w, -32)
    CHECK_EQ(m.pixel_x, 32)
    CHECK_EQ(m.pixel_z, -32)
    CHECK_EQ(m.pixel_y, 32)
    del m

/obj/w6a_pixel_scale_obj
    appearance_flags = PIXEL_SCALE

/proc/w6a_test_pixel_scale_constant()
    CHECK_EQ(PIXEL_SCALE, 512)
    CHECK_EQ(PIXEL_SCALE & (KEEP_TOGETHER | KEEP_APART | RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM), 0)
    var/obj/w6a_pixel_scale_obj/o = new
    CHECK_EQ(o.appearance_flags, 512)
    CHECK_EQ(o.appearance_flags & PIXEL_SCALE, PIXEL_SCALE)
    var/obj/o2 = new
    o2.appearance_flags = PIXEL_SCALE | KEEP_TOGETHER
    CHECK_EQ(o2.appearance_flags & PIXEL_SCALE, PIXEL_SCALE)
    CHECK_EQ(o2.appearance_flags & KEEP_TOGETHER, KEEP_TOGETHER)
    o2.appearance_flags = KEEP_TOGETHER
    CHECK_EQ(o2.appearance_flags & PIXEL_SCALE, 0)
    del o
    del o2

/particles/w6a_snow
    width = 500
    height = 500
    count = 2500
    spawning = 3
    bound1 = list(-1000, -300, -1000)
    lifespan = 600
    fade = 50
    position = generator("box", list(-300, 250, 0), list(300, 300, 100))
    gravity = list(0, -3.2)
    friction = 0.2
    drift = generator("sphere", 0, 2)

/obj/w6a_snow_holder
    particles = new /particles/w6a_snow

/proc/w6a_test_particles_generator_const_init()
    var/particles/w6a_snow/p = new
    CHECK_EQ(istype(p, /particles/w6a_snow), 1)
    CHECK_EQ(p.width, 500)
    CHECK_EQ(p.height, 500)
    CHECK_EQ(p.count, 2500)
    CHECK_EQ(p.spawning, 3)
    CHECK_EQ(p.lifespan, 600)
    CHECK_EQ(p.fade, 50)
    CHECK_EQ(istype(p.position, /generator), 1)
    CHECK_EQ(istype(p.drift, /generator), 1)
    var/generator/pos = p.position
    var/generator/dr = p.drift
    var/ps = pos.Rand()
    var/ds = dr.Rand()
#if DM_BUILD >= 1648
    CHECK_EQ(istype(ps, /vector) && length(ps) == 3, 1)
    CHECK_EQ(istype(ds, /vector) && length(ds) == 3, 1)
#else
    CHECK_EQ(islist(ps) && length(ps) == 3, 1)
    CHECK_EQ(islist(ds) && length(ds) == 3, 1)
#endif
    CHECK_EQ(isnum(ps[1]) && isnum(ps[2]) && isnum(ps[3]), 1)
    CHECK_EQ(ps[1] >= -300.001 && ps[1] <= 300.001, 1)
    CHECK_EQ(ps[2] >= 249.999 && ps[2] <= 300.001, 1)
    CHECK_EQ(ps[3] >= -0.001 && ps[3] <= 100.001, 1)
    CHECK_EQ(isnum(ds[1]) && isnum(ds[2]) && isnum(ds[3]), 1)
    var/dr_r = sqrt(ds[1] * ds[1] + ds[2] * ds[2] + ds[3] * ds[3])
    CHECK_EQ(dr_r >= 0 && dr_r <= 2.001, 1)
    del p

/proc/w6a_test_particles_movable_decl_init()
    var/obj/w6a_snow_holder/o = new
    CHECK_EQ(istype(o.particles, /particles/w6a_snow), 1)
    del o

/operator
/operator/w6a_exp
    var/label = "exp"

/datum/w6a_operator_holder
    var/operator = "field_ok"

/proc/w6a_test_operator_as_name()
    var/operator = 7
    var/datum/w6a_operator_holder/h = new
    var/list/ops = list(new /operator/w6a_exp)
    CHECK_EQ(operator, 7)
    CHECK_EQ(h.operator, "field_ok")
    CHECK_EQ(ops.len, 1)
    CHECK_EQ(istype(ops[1], /operator/w6a_exp), 1)

/mob/w6a_colon_mob
    var/ok_field = 7

/proc/w6a_test_world_vars_colon()
    var/mob/w6a_colon_mob/m = new
    CHECK_EQ(m:ok_field, 7)
    var/caught = 0
    var/err_msg = ""
    try
        var/bad = m:len
        if(bad)
            err_msg = "unexpected_value"
    catch(var/exception/e)
        caught = 1
        err_msg = trimtext(e.name)
    CHECK_EQ(caught, 1)
    CHECK_EQ(err_msg, "undefined variable /mob/w6a_colon_mob/var/len")
    del m

var/foo/bar/var/const/w6a_rep_x = 5
var/./var/const/w6a_rep_y = 10
var/const/w6a_rep_z = 15

/proc/w6a_test_repeated_const_path_values()
    CHECK_EQ(w6a_rep_x, 5)
    CHECK_EQ(w6a_rep_y, 10)
    CHECK_EQ(w6a_rep_z, 15)

/proc/w6a_test_local_output_join()
    var/list/output = list(1, 2, 3)
    var/list/Output = list(1, 2, 3)
    var/d_low = output.Join(", ")
    var/d_cap = Output.Join(", ")
    var/i_low = "[output.Join(", ")]"
    var/i_cap = "[Output.Join(", ")]"
    CHECK_EQ(d_low, "1, 2, 3")
    CHECK_EQ(d_cap, "1, 2, 3")
    CHECK_EQ(i_low, "1, 2, 3")
    CHECK_EQ(i_cap, "1, 2, 3")

/proc/w6a_slash_param_fn(/var/w6a_leaked_2830750)
    return w6a_leaked_2830750

/proc/w6a_test_param_leading_slash_var()
    var/r = w6a_slash_param_fn(3)
    CHECK_EQ(r, 3)
    CHECK_EQ("w6a_leaked_2830750" in global.vars, 0)

/proc/w6a_test_empty_interp_controls()
    var/s = "[]"
    var/x = 1
    var/t = "[x]"
    var/e = "\[\]"
    CHECK_EQ(length(s), 2)
    CHECK_EQ(text2ascii(s, 1), 65533)
    CHECK_EQ(text2ascii(s, 2), 2)
    CHECK_EQ(t, "1")
    CHECK_EQ(length(t), 1)
    CHECK_EQ(length(e), 2)
    CHECK_EQ(text2ascii(e, 1), 91)
    CHECK_EQ(text2ascii(e, 2), 93)
    CHECK_EQ(e != s, 1)
    CHECK_EQ(text("[]", "hi"), "hi")

/verb/w6a_top_verb()
    return 1

/datum/w6a_verb_holder
    verb/w6a_sub_verb()
        return 1

/proc/w6a_test_typesof_top_level_verb()
    CHECK_EQ(/datum/w6a_verb_holder/verb/w6a_sub_verb in typesof(/datum/w6a_verb_holder/verb), 1)
    CHECK_EQ(/verb/w6a_top_verb in typesof(/verb), 1)

/datum/w6a_init_list_box
    var/mylist = list()

/proc/w6a_test_initial_list_init_value()
    var/datum/w6a_init_list_box/t = new
    var/l_dot = initial(t.mylist)
    var/l_col = initial(t:mylist)
    var/n = null
    var/e = list()
    var/err_null = ""
    var/err_empty = ""
    var/err_col = ""
    var/err_dot = ""
    try
        world << n
    catch(var/exception/ex1)
        err_null = trimtext(ex1.name)
    try
        world << e
    catch(var/exception/ex2)
        err_empty = trimtext(ex2.name)
    try
        world << l_col
    catch(var/exception/ex3)
        err_col = trimtext(ex3.name)
    try
        world << l_dot
    catch(var/exception/ex4)
        err_dot = trimtext(ex4.name)
    CHECK_EQ(err_null, "")
    CHECK_EQ(err_empty, "")
    CHECK_EQ(err_col, "")
    CHECK_EQ(err_dot, "")
    CHECK_EQ(isnull(l_dot) || islist(l_dot), 1)
    CHECK_EQ(isnull(l_col) || islist(l_col), 1)

/datum/w6a_one_field
    var/only_on_one = 1

/proc/w6a_test_initial_wrong_runtime_type()
    var/datum/w6a_one_field/o = /datum
    var/caught = 0
    var/err_msg = ""
    var/got = "unset"
    try
        got = initial(o.only_on_one)
    catch(var/exception/e)
        caught = 1
        err_msg = trimtext(e.name)
    var/expected_err = findtext(err_msg, "undefined variable") > 0 && findtext(err_msg, "only_on_one") > 0
    CHECK_EQ(caught, 1)
    CHECK_EQ(expected_err, 1)
    CHECK_EQ(got, "unset")
    var/datum/w6a_one_field/valid = /datum/w6a_one_field
    CHECK_EQ(initial(valid.only_on_one), 1)

/datum/w6a_mod_init
    var/foo = "foo"
    var/bar = "bar"

/proc/w6a_read_mod_init(datum/w6a_mod_init/d)
    return list("foo" = initial(d.foo), "bar" = initial(d.bar))

/proc/w6a_test_initial_modified_type_path()
    var/list/base = w6a_read_mod_init(/datum/w6a_mod_init)
    CHECK_EQ(base["foo"], "foo")
    CHECK_EQ(base["bar"], "bar")
    var/list/mod = w6a_read_mod_init(/datum/w6a_mod_init{foo = "changed"})
    CHECK_EQ(mod["foo"], "changed")
    CHECK_EQ(mod["bar"], "bar")

/datum/w6a_init_parent
    var/n = 4

/datum/w6a_init_parent/sub
    var/m = 5

/proc/w6a_test_initial_builtin_type_and_parent()
    var/datum/y = /datum/w6a_init_parent/sub
    var/datum/w6a_init_parent/sub/x = new
    CHECK_EQ(initial(y.type), /datum/w6a_init_parent/sub)
    CHECK_EQ(initial(y.parent_type), /datum/w6a_init_parent)
    CHECK_EQ(initial(x.type), /datum/w6a_init_parent/sub)
    CHECK_EQ(initial(x.parent_type), /datum/w6a_init_parent)

/proc/w6a_test_string_prefix_concat()
    var/s = "sometext"
    s = "  " + s
    CHECK_EQ(s, "  sometext")

/proc/w6a_test_div_null_var_interp()
    var/a = null
    var/caught = 0
    var/err_msg = ""
    try
        var/s = "[1 / a]"
        if(s)
            err_msg = "unexpected_value"
    catch(var/exception/e)
        caught = 1
        err_msg = trimtext(e.name)
    CHECK_EQ(caught, 1)
    CHECK_EQ(err_msg, "Undefined operation: 1 / null")
    var/b = 2
    var/c = 1
    CHECK_EQ("[1 / b]", "0.5")
    CHECK_EQ("[1 / c]", "1")

/proc/w6a_glob_ovr_rt()
    return "A"

/w6a_glob_ovr_rt()
    return "B"

/datum/w6a_mem_ovr_rt
    proc/marker()
        return "A"

/datum/w6a_mem_ovr_rt/marker()
    return "B"

/proc/w6a_test_global_override_order()
    var/datum/w6a_mem_ovr_rt/m = new
    CHECK_EQ(m.marker(), "B")
    CHECK_EQ(w6a_glob_ovr_rt(), "B")

/proc/w6a_test_debug_identifier_if()
    var/DEBUG = 1
    var/hit = 0
    if(DEBUG)
        hit = 1
    CHECK_EQ(hit, 1)
