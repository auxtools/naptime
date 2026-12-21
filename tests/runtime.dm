/proc/register_runtime()
    test("calls/dynamic/waitfor", /proc/test_fe_call_waitfor, 2961932)
    test("types/parent/identity", /proc/check_types_parent_identity, list(1980005, 2874780))
    test("types/parent/identity_extra", /proc/check_types_parent_identity_extra, 2874780)
    test("calls/arguments/named_call_expr", /proc/check_calls_named_call_expr, 2473415)
    test("types/predicates", /proc/check_types_predicates)
    test("types/paths", /proc/check_types_paths)
    test("types/reference", /proc/check_types_reference)
    test("types/lifecycle", /proc/check_types_lifecycle)
    test("calls/dispatch", /proc/check_calls_dispatch)
    test("calls/ext/member_library", /proc/check_calls_ext_member_library, 63738)
    test("calls/arguments", /proc/check_calls_arguments)
    test("calls/pointer", /proc/check_calls_pointer)
    test("flow/exception/value", /proc/check_flow_exception_value)
    test("flow/exception/runtime", /proc/check_flow_exception_runtime)
    test("flow/jumps", /proc/check_flow_jumps)
    test("flow/scheduler/waitfor", /proc/check_flow_scheduler_waitfor)
    test("flow/scheduler/spawn", /proc/check_flow_scheduler_spawn)
    test("world/properties", /proc/check_world_properties)
    test("types/paths/relative", /proc/check_types_paths_relative)
    test("types/atom/verbs", /proc/check_types_atom_verbs)
    test("types/image/membership", /proc/check_types_image_membership)
    test("types/atom/appearance", /proc/check_types_atom_appearance)
    test("types/atom/visual_lists", /proc/check_types_atom_visual_lists)
    test("world/defaults", /proc/check_world_defaults, 2837392)
    test("world/vars/invalid_dynamic", /proc/check_world_vars_invalid_dynamic, 2798255)
    test("world/vars/exclude_cache_lifespan", /proc/check_world_vars_exclude_cache_lifespan, 2884691)
    test("world/environment", /proc/check_world_environment)
    test("types/mob/group", /proc/check_types_mob_group)
    test("calls/topic", /proc/check_calls_topic)
    test("flow/scheduler/background", /proc/check_flow_scheduler_background)
    test("appearance/filters/parameters", /proc/check_appearance_filters_parameters)
    test("types/atom/luminosity_gender", /proc/check_types_atom_luminosity_gender, 2769964)
    test("calls/arglist/new_default", /proc/check_calls_arglist_new_default, 2524183)
    test("text/split/regex_eof_zero_width", /proc/check_text_split_regex_eof_zero_width, 2546182)
    test("appearance/mutable/overlays_cut", /proc/check_appearance_mutable_overlays_cut, 2348509)
    test("calls/dispatch/underscored_names", /proc/check_calls_underscored_names, list(94164, 100645, 109617, 1473719))
    test("calls/dispatch/indexed_receiver", /proc/check_calls_indexed_receiver, 87520)
    test("calls/dispatch/inline_new_sleep", /proc/check_calls_inline_new_sleep, 2251028)
    test("calls/dispatch/cross_type_verb", /proc/check_calls_cross_type_verb, 2036060)
    test("calls/error/non_null_receiver", /proc/check_calls_non_null_receiver, 2076942)
    test("types/new/invalid_argument", /proc/check_types_new_invalid_argument, 2521435)
    test("lists/index/null_write", /proc/check_lists_null_write, 2171947)
    test("types/reference/image_path_locate", /proc/check_image_path_locate, 2130955)
    test("types/image/empty_new", /proc/check_image_empty_new, 1407161)
    test("flow/scheduler/sleep_expr_once", /proc/check_sleep_expr_once, 94042)
    test("flow/scheduler/spawn_step_ticks", /proc/check_spawn_step_ticks, 1432817)
    test("flow/recursion/depth_limit", /proc/check_recursion_depth_limit, 1410849)
    test("operators/safe/index_shortcircuit", /proc/check_safe_index_shortcircuit, 2667038)
    test("operators/output/sound_headless", /proc/check_sound_headless, 2297725)
    test("calls/arglist/single_empty_list", /proc/check_arglist_single_empty_list, 2988770)
    test("vars/const/write_rejected", /proc/check_vars_const_write_rejected, 2562598)
    test("flow/try/untaken_catch_loc", /proc/check_try_untaken_catch_loc, 1952412)
    test("calls/count/over_65534", /proc/check_calls_over_65534, 1303313)
    test("types/reference/tag_with_ref_suffix", /proc/check_tag_with_ref_suffix, 114697)
    test("types/atom/duplicate_verb_name", /proc/check_duplicate_verb_name, 96867)
    test("calls/defaults/src_member_read", /proc/check_defaults_src_member_read, 1860683)
    test("time/clock/around_zero", /proc/check_time_clock_around_zero, 2976272)
    test("types/atom/luminosity_live_gender", /proc/check_luminosity_live_gender, 1807753)
    test("flow/scheduler/spawn_block_order", /proc/check_spawn_block_order, 69462)

var/nt_scope_value = "global"

/datum/sample
    var/value = 7
    var/tmp/scratch = 8
    var/const/limit = 4
    var/list/events

    New(list/log)
        events = log
        if(log)
            log += "created"

    Del()
        if(events)
            events += "deleted"
        ..()

    proc/describe(a = "A", b = "B")
        return "[a][b]:[value]"

    proc/identity()
        return src

/datum/sample/child
    value = 9

    describe(a = "X", b = "Y")
        return ..(b, a)

/proc/sum_args(...)
    var/total = 0
    for(var/n in args)
        total += n
    return total

/proc/check_types_parent_identity()
    var/mob/m = new
    var/area/a = new
    var/datum/mob_value = m
    var/datum/area_value = a
    CHECK_EQ(mob_value.parent_type == /atom/movable, 1)
    CHECK_EQ(area_value.parent_type == /atom, 1)
    CHECK_EQ(list(/atom).Find(area_value.parent_type), 1)
    del m
    del a

/proc/check_types_parent_identity_extra()
    var/turf/t = locate(1, 1, 1)
    var/area/ar = t.loc
    var/image/im = image(null)
    var/list/lookup = list(/datum = "datum_val", /atom = "atom_val")
    CHECK_EQ(/atom::parent_type == /datum, 1)
    CHECK_EQ(lookup[/atom::parent_type], "datum_val")
    CHECK_EQ(t.parent_type == /atom, 1)
    CHECK_EQ(lookup[t.parent_type], "atom_val")
    CHECK_EQ(lookup[t.parent_type], lookup[ar.parent_type])
    CHECK_EQ(im.parent_type == /datum, 1)
    CHECK_EQ(lookup[im.parent_type], "datum_val")
    del im

/proc/named_call_expr_global(arg_name)
    return arg_name

/datum/named_call_expr_target
    proc/bar(arg_name)
        return arg_name

/proc/check_calls_named_call_expr()
    var/datum/named_call_expr_target/a = new
    var/list/items = list(a)
    CHECK_EQ(call(/proc/named_call_expr_global)(arglist(list(arg_name = "arg_value"))), "arg_value")
    CHECK_EQ(call(a, /datum/named_call_expr_target/proc/bar)(arglist(list(arg_name = "arg_value"))), "arg_value")
    CHECK_EQ(call(new /datum/named_call_expr_target, /datum/named_call_expr_target/proc/bar)(arglist(list(arg_name = "arg_value"))), "arg_value")
    CHECK_EQ(call(items[1], /datum/named_call_expr_target/proc/bar)(arglist(list(arg_name = "arg_value"))), "arg_value")

/proc/check_types_predicates()
    var/obj/o = new(locate(1, 1, 1))
    var/mob/m = new
    var/turf/t = o.loc
    CHECK_EQ(isobj(o), 1)
    CHECK_EQ(ismob(m), 1)
    CHECK_EQ(isturf(t), 1)
    CHECK_EQ(isarea(t.loc), 1)
    CHECK_EQ(ismovable(o, m), 1)
    CHECK_EQ(ismovable(t), 0)
    CHECK_EQ(isloc(o, m, t, t.loc), 1)
    CHECK_EQ(isloc(o, null), 0)
    CHECK_EQ(isobj(m), 0)
    CHECK_EQ(isnull(null), 1)
    CHECK_EQ(isnum("1"), 0)
    CHECK_EQ(istext(""), 1)
    CHECK_EQ(islist(list()), 1)
    CHECK_EQ(islist(null), 0)
    del o
    del m

/proc/check_types_paths()
    var/path = text2path("/datum/sample/child")
    var/datum/sample/s = new path()
    CHECK_EQ(s.type, path)
    CHECK_EQ(ispath(path, /datum/sample), 1)
    CHECK_EQ(ispath(s), 0)
    CHECK_EQ(istype(s, /datum/sample), 1)
    CHECK_EQ(istype(s, /obj), 0)
    CHECK_EQ(text2path("/datum/no_such_type"), null)
    CHECK_EQ(typesof(/datum/sample).len, 2)
    CHECK_EQ(s.parent_type, /datum/sample)
    CHECK_EQ(initial(s.value), 9)
    s.value = 10
    CHECK_EQ(initial(s.value), 9)
    CHECK_EQ(s.vars["value"], 10)
    CHECK_EQ(s.limit, 4)
    CHECK_EQ(issaved(s.scratch), 0)

/proc/check_types_reference()
    var/datum/sample/s = new
    s.tag = "naptime-tag"
    var/id = ref(s)
    CHECK_EQ(id, "\ref[s]")
    CHECK_EQ(locate(id), s)
    CHECK_EQ(locate("naptime-tag"), s)
    s.tag = "changed"
    CHECK_EQ(locate("naptime-tag"), null)
    CHECK_EQ(locate("changed"), s)
    del s
    CHECK_EQ(locate(id), null)
    CHECK_EQ(locate("changed"), null)

/proc/check_types_lifecycle()
    var/list/log = list()
    var/datum/sample/s = new(log)
    var/datum/alias = s
    CHECK_EQ(log.Join(), "created")
    var/n = refcount(s)
    alias = null
    CHECK_EQ(refcount(s), n - 1)
    alias = s
    del s
    CHECK_EQ(alias, null)
    CHECK_EQ(log.Join(","), "created,deleted")

/proc/check_calls_dispatch()
    var/datum/sample/a = new
    var/datum/sample/b = new /datum/sample/child
    CHECK_EQ(a.describe(), "AB:7")
    CHECK_EQ(b.describe("a", "b"), "ba:9")
    CHECK_EQ(hascall(b, "describe"), 1)
    CHECK_EQ(hascall(b, "unknown"), 0)
    CHECK_EQ(call(b, "describe")("c", "d"), "dc:9")
    CHECK_EQ(call(a, /datum/sample/proc/identity)(), a)
    CHECK_EQ(call(/proc/sum_args)(2, 3, 4), 9)
    CHECK_EQ(usr, null)

/datum/ext_lib_holder
    var/lib = "nonexistent_dir_63738/missing_lib_63738"

/proc/check_calls_ext_member_library()
    var/datum/ext_lib_holder/holder = new
    var/ext_lit = null
    var/ext_mem = null
    var/call_mem = null
    try
        call_ext("nonexistent_dir_63738/missing_lib_63738", "missing_export_63738")("hi")
    catch(var/exception/e1)
        ext_lit = trimtext(e1.name)
    try
        call_ext(holder.lib, "missing_export_63738")("hi")
    catch(var/exception/e2)
        ext_mem = trimtext(e2.name)
    try
        call(holder.lib, "missing_export_63738")("hi")
    catch(var/exception/e3)
        call_mem = trimtext(e3.name)
    CHECK_EQ(istext(ext_lit), 1)
    CHECK_EQ(ext_mem, ext_lit)
    CHECK_EQ(findtextEx(ext_mem, "Safety violation:") == 1, 1)
    CHECK_EQ(call_mem, "library call must use a constant library name or call_ext()")

/proc/check_calls_arguments()
    var/datum/sample/s = new
    CHECK_EQ(s.describe(b = "z"), "Az:7")
    CHECK_EQ(s.describe(b = "u", a = "v"), "vu:7")
    CHECK_EQ(s.describe(arglist(list("b" = "p"))), "Ap:7")
    CHECK_EQ(sum_args(arglist(list(1, 2, 3, 4))), 10)
    CHECK_EQ(sum_args(), 0)
    var/nt_scope_value = "local"
    CHECK_EQ(nt_scope_value, "local")
    CHECK_EQ(global.nt_scope_value, "global")

/proc/check_calls_pointer()
    var/n = 3
    var/p = &n
    CHECK_EQ(ispointer(p), 1)
    CHECK_EQ(ispointer(n), 0)
    CHECK_EQ(*p, 3)
    *p = 9
    CHECK_EQ(n, 9)

/proc/check_flow_exception_value()
    var/exception/caught
    try
        throw EXCEPTION("sentinel")
    catch(var/exception/e)
        caught = e
    CHECK_EQ(caught.name, "sentinel")
    CHECK_EQ(istext(caught.file), 1)
    CHECK_EQ(caught.line > 0, 1)
    var/value
    try
        throw 42
    catch(var/n)
        value = n
    CHECK_EQ(value, 42)

/proc/check_flow_exception_runtime()
    var/error
    try
        CRASH("expected")
    catch(var/exception/e)
        error = trimtext(e.name)
    CHECK_EQ(error, "expected")
    ASSERT(error == "expected")

/proc/check_flow_jumps()
    var/i = 0
    again:
    i++
    if(i < 2)
        goto again
    var/total = 0
    while(i < 8)
        i++
        if(i == 4)
            continue
        if(i == 6)
            break
        total += i
    CHECK_EQ(total, 8)
    do
        total--
    while(total > 4)
    CHECK_EQ(total, 4)

/proc/async_write(list/events)
    set waitfor = 0
    events += "start"
    sleep(1)
    events += "finish"

/proc/check_flow_scheduler_waitfor()
    var/list/events = list()
    async_write(events)
    CHECK_EQ(events.Join(), "start")
    events += "caller"
    sleep(2)
    CHECK_EQ(events.Join(","), "start,caller,finish")

/proc/check_flow_scheduler_spawn()
    var/list/events = list()
    var/start = world.time
    spawn(1)
        events += "child"
    events += "parent"
    CHECK_EQ(events.len, 1)
    sleep(2)
    CHECK_EQ(events.Join(","), "parent,child")
    CHECK_EQ(world.time > start, 1)

/proc/check_world_properties()
    CHECK_EQ(world.byond_version, DM_VERSION)
    CHECK_EQ(world.byond_build, DM_BUILD)
    CHECK_EQ(world.tick_lag > 0, 1)
    CHECK_EQ(world.fps > 0, 1)
    CHECK_EQ(world.maxx, 10)
    CHECK_EQ(world.maxy, 8)
    CHECK_EQ(world.maxz, 1)
    CHECK_EQ(world.icon_size, 32)
    CHECK_EQ(istext(world.system_type), 1)
    CHECK_EQ(islist(world.params), 1)
    CHECK_EQ(ispath(world.turf, /turf), 1)
    CHECK_EQ(ispath(world.mob, /mob), 1)
    CHECK_EQ(ispath(world.area, /area), 1)

/datum/branch_path/target

/datum/branch_path/source
    var/sibling = .target
    var/leaf = /datum/branch_path:nt_leaf

/datum/branch_path/source/nt_leaf

/obj/sample_events
    var/created
    New(loc, arg)
        ..()
        created = arg

    verb/describe(n as num)
        set hidden = 1
        return n * 2

/proc/check_types_paths_relative()
    var/datum/branch_path/source/p = new
    CHECK_EQ(p.sibling, /datum/branch_path/target)
    CHECK_EQ(p.leaf, /datum/branch_path/source/nt_leaf)
    CHECK_EQ(p.sibling <> p.leaf, 1)

/proc/check_types_atom_verbs()
    var/obj/sample_events/o = new(locate(1, 1, 1), "value")
    CHECK_EQ(o.created, "value")
    CHECK_EQ(/obj/sample_events/verb/describe in o.verbs, 1)
    CHECK_EQ(o.describe(4), 8)
    o.verbs -= /obj/sample_events/verb/describe
    CHECK_EQ(/obj/sample_events/verb/describe in o.verbs, 0)
    del o

/proc/check_types_image_membership()
    var/obj/o = new
    var/image/i = image(null, o, "badge")
    CHECK_EQ(i.loc, o)
    CHECK_EQ(o.contents.len, 0)
    CHECK_EQ(o.contents.Find(i), 0)
    var/attached = 0
    for(var/item in o.contents)
        if(item == i)
            attached++
    CHECK_EQ(attached, 0)
    CHECK_EQ(i in o.contents, 0)
    del o

/proc/check_types_atom_appearance()
    var/obj/o = new
    var/image/i = image(null, o, "badge")
    o.underlays += i
    CHECK_EQ(length(o.underlays), 1)
    CHECK_EQ(o.underlays[1]:icon_state, "badge")
    o.underlays.Cut()
    CHECK_EQ(length(o.underlays), 0)
    o.layer = 4
    o.plane = 3
    o.appearance_flags = RESET_COLOR
    o.blend_mode = BLEND_ADD
    var/matrix/t = matrix().Translate(3, 5)
    o.transform = t
    CHECK_EQ(o.appearance:layer, 4)
    CHECK_EQ(o.appearance:plane, 3)
    CHECK_EQ(o.appearance:appearance_flags & RESET_COLOR, RESET_COLOR)
    CHECK_EQ(o.appearance:blend_mode, BLEND_ADD)
    CHECK_EQ(o.transform.c, 3)
    CHECK_EQ(o.transform.f, 5)
    del o

/proc/check_types_atom_visual_lists()
    var/obj/o = new
    var/obj/child = new
    o.vis_contents += child
    CHECK_EQ(o in child.vis_locs, 1)
    CHECK_EQ(child in o.contents, 0)
    o.vis_contents -= child
    CHECK_EQ(o in child.vis_locs, 0)
    del child
    del o

/proc/check_world_defaults()
    CHECK_EQ(world.view, "10x8")
    CHECK_EQ(world.map_format, TOPDOWN_MAP)
    CHECK_EQ(world.movement_mode, LEGACY_MOVEMENT_MODE)
    CHECK_EQ(world.version, 0)
    CHECK_EQ(world.loop_checks, 1)
    CHECK_EQ(world.sleep_offline, 0)
    CHECK_EQ(world.game_state, 0)

/proc/check_world_vars_invalid_dynamic()
    var/read_err = null
    try
        var/v = world:icon
        if(v)
            read_err = "unexpected:[v]"
    catch(var/exception/e_read)
        read_err = trimtext(e_read.name)
    CHECK_EQ(istext(read_err), 1)
    if(istext(read_err))
        CHECK_EQ(findtext(read_err, "icon") > 0, 1)

    var/write_err = null
    try
        world:icon = 1
    catch(var/exception/e_write)
        write_err = trimtext(e_write.name)
    CHECK_EQ(istext(write_err), 1)
    if(istext(write_err))
        CHECK_EQ(findtext(write_err, "icon") > 0, 1)

    CHECK_EQ(world:maxx, world.maxx)
    var/prev_status = world.status
    world:status = "nt-dyn-2798255"
    CHECK_EQ(world:status, "nt-dyn-2798255")
    world:status = prev_status
    CHECK_EQ(world.status, prev_status)

/proc/check_world_vars_exclude_cache_lifespan()
    var/saw_maxx = 0
    var/saw_cache = 0
    for(var/k in world.vars)
        if(k == "maxx")
            saw_maxx = 1
        else if(k == "cache_lifespan")
            saw_cache = 1
    CHECK_EQ(saw_maxx, 1)
    CHECK_EQ(saw_cache, 0)

    var/json_text = json_encode(world.vars)
    CHECK_EQ(istext(json_text), 1)
    var/list/decoded = json_decode(json_text)
    CHECK_EQ(islist(decoded), 1)
    if(islist(decoded))
        CHECK_EQ("maxx" in decoded, 1)
        CHECK_EQ("cache_lifespan" in decoded, 0)

    var/params_text = list2params(world.vars)
    CHECK_EQ(istext(params_text), 1)
    var/list/parsed = params2list(params_text)
    CHECK_EQ(islist(parsed), 1)
    if(islist(parsed))
        CHECK_EQ("maxx" in parsed, 1)
        CHECK_EQ("cache_lifespan" in parsed, 0)

    var/datum/sink = new
    var/out_err = null
    try
        sink << world.vars
    catch(var/exception/e_out)
        out_err = trimtext(e_out.name)
    CHECK_EQ(out_err, null)
    del sink

/proc/check_world_environment()
    CHECK_EQ(isnum(world.process) || istext(world.process), 1)
    CHECK_EQ(isnum(world.port), 1)
    CHECK_EQ(world.timezone >= -12 && world.timezone <= 14, 1)

/proc/check_types_mob_group()
    var/mob/a = new
    var/mob/b = new
    CHECK_EQ(a.key, null)
    CHECK_EQ(a.client, null)
    CHECK_EQ(a.ckey, null)
    CHECK_EQ(a.group.len, 0)
    a.group += b
    CHECK_EQ(b in a.group, 1)
    CHECK_EQ(a in b.group, 0)
    del b
    CHECK_EQ(a.group.len, 0)
    del a

/datum/sample/Topic(href, list/params)
    value = text2num(params["value"])
    return href

/proc/check_calls_topic()
    var/datum/sample/s = new
    var/query = "value=25"
    CHECK_EQ(s.Topic(query, params2list(query)), query)
    CHECK_EQ(s.value, 25)

/proc/check_flow_scheduler_background()
    set background = 1
    var/sum = 0
    for(var/i = 1 to 4)
        sum += i
    CHECK_EQ(sum, 10)

/proc/check_appearance_filters_parameters()
    var/obj/o = new
    o.filters += filter(type = "alpha", x = 4)
    o.filters += filter(type = "bloom", size = 3)
    o.filters += filter(type = "color", color = "#123456")
    o.filters += filter(type = "drop_shadow", y = -2)
    o.filters += filter(type = "motion_blur", x = 5)
    o.filters += filter(type = "rays", size = 7)
    o.filters += filter(type = "ripple", radius = 8)
    o.filters += filter(type = "wave", y = 9)
    CHECK_EQ(o.filters.len, 8)
    CHECK_EQ(o.filters[1]:x, 4)
    CHECK_EQ(o.filters[2]:size, 3)
    var/list/colors = o.filters[3]:color
    CHECK_EQ(colors.len, 20)
    CHECK_EQ(round(colors[1] * 255, 1), 18)
    CHECK_EQ(round(colors[6] * 255, 1), 52)
    CHECK_EQ(round(colors[11] * 255, 1), 86)
    CHECK_EQ(o.filters[4]:y, -2)
    CHECK_EQ(o.filters[5]:x, 5)
    CHECK_EQ(o.filters[6]:size, 7)
    CHECK_EQ(o.filters[7]:radius, 8)
    CHECK_EQ(o.filters[8]:y, 9)
    del o

/datum/fe_call_target
    proc/sleep_mark(list/events, label)
        fe_sleep_helper(events, label)
        return "done:[label]"

/proc/fe_sleep_helper(list/events, label)
    sleep(1)
    events += "inner:[label]"
    return "done:[label]"

/proc/test_fe_call_waitfor()
    var/list/e1 = list()
    var/datum/fe_call_target/t = new
    var/r1 = call(t, /datum/fe_call_target/proc/sleep_mark)(e1, "var")
    e1 += "after:var"
    sleep(2)
    CHECK_EQ(r1, "done:var")
    CHECK_EQ(e1.Join(","), "inner:var,after:var")

    var/list/e2 = list()
    var/r2 = call(new /datum/fe_call_target, /datum/fe_call_target/proc/sleep_mark)(e2, "new")
    e2 += "after:new"
    sleep(2)
    CHECK_EQ(r2, "done:new")
    CHECK_EQ(e2.Join(","), "inner:new,after:new")

    var/list/e3 = list()
    var/r3 = call(t, "sleep_mark")(e3, "name")
    e3 += "after:name"
    sleep(2)
    CHECK_EQ(r3, "done:name")
    CHECK_EQ(e3.Join(","), "inner:name,after:name")

    var/list/e4 = list()
    var/r4 = call(/proc/fe_sleep_helper)(e4, "global")
    e4 += "after:global"
    sleep(2)
    CHECK_EQ(r4, "done:global")
    CHECK_EQ(e4.Join(","), "inner:global,after:global")
    del t

/mob/lum_overflow_base
    gender = NEUTER
    luminosity = 0

/mob/lum_overflow_8
    gender = NEUTER
    luminosity = 0x08

/mob/lum_overflow_16
    gender = NEUTER
    luminosity = 0x10

/mob/lum_overflow_24
    gender = NEUTER
    luminosity = 0x18

/proc/check_types_atom_luminosity_gender()
    var/mob/lum_overflow_base/m0 = new
    var/mob/lum_overflow_8/m8 = new
    var/mob/lum_overflow_16/m16 = new
    var/mob/lum_overflow_24/m24 = new
    CHECK_EQ(m0.gender, NEUTER)
    CHECK_EQ(m0.luminosity, 0)
    CHECK_EQ(m8.luminosity, 8)
    CHECK_EQ(m16.luminosity, 16)
    CHECK_EQ(m24.luminosity, 24)
    CHECK_EQ(m8.gender, NEUTER)
    CHECK_EQ(m16.gender, NEUTER)
    CHECK_EQ(m24.gender, NEUTER)
    del m0
    del m8
    del m16
    del m24

/datum/arglist_no_new

/datum/arglist_has_new
    New()
        ..()

/proc/check_calls_arglist_new_default()
    var/datum/arglist_no_new/direct = new /datum/arglist_no_new(1, 2, 3)
    CHECK_EQ(istype(direct, /datum/arglist_no_new), 1)
    var/list/nonempty = list(1, 2, 3)
    var/list/empty = list()

    var/datum/arglist_has_new/has_nonempty = new /datum/arglist_has_new(arglist(nonempty))
    CHECK_EQ(istype(has_nonempty, /datum/arglist_has_new), 1)

    var/err_emp_has = null
    try
        var/datum/arglist_has_new/d_eh = new /datum/arglist_has_new(arglist(empty))
        CHECK_EQ(istype(d_eh, /datum/arglist_has_new), 1)
    catch(var/exception/e1)
        err_emp_has = trimtext(e1.name)
    CHECK_EQ(err_emp_has, null)

    var/err_nonew_nonempty = null
    try
        var/datum/arglist_no_new/d_nn = new /datum/arglist_no_new(arglist(nonempty))
        CHECK_EQ(istype(d_nn, /datum/arglist_no_new), 1)
    catch(var/exception/e2)
        err_nonew_nonempty = trimtext(e2.name)
    CHECK_EQ(err_nonew_nonempty, null)

    var/err_nonew_empty = null
    try
        var/datum/arglist_no_new/d_ne = new /datum/arglist_no_new(arglist(empty))
        CHECK_EQ(istype(d_ne, /datum/arglist_no_new), 1)
    catch(var/exception/e3)
        err_nonew_empty = trimtext(e3.name)
    CHECK_EQ(err_nonew_empty, null)

/proc/check_text_split_regex_eof_zero_width()
    var/list/parts = splittext("Guy1|Hello\nGuy2|Hi\nGuy3|End", regex("\\||$", "m"))
    CHECK_EQ(parts.len, 7)
    if(parts.len == 7)
        CHECK_EQ(parts[1], "Guy1")
        CHECK_EQ(parts[2], "Hello")
        CHECK_EQ(parts[3], "\nGuy2")
        CHECK_EQ(parts[4], "Hi")
        CHECK_EQ(parts[5], "\nGuy3")
        CHECK_EQ(parts[6], "End")
        CHECK_EQ(parts[7], "")

/proc/check_appearance_mutable_overlays_cut()
    var/obj/o = new
    o.overlays += image(icon = null, icon_state = "a")
    var/mutable_appearance/ma = new(o)
    CHECK_EQ(ma.overlays.len, 1)
    ma.overlays.Cut()
    CHECK_EQ(ma.overlays.len, 0)
    CHECK_EQ(o.overlays.len, 1)
    o.appearance = ma
    CHECK_EQ(o.overlays.len, 0)
    del o

/mob/nt_under_mob
    var/proc_hits = 0
    var/verb_hits = 0

    proc/run_right(tag = "def")
        proc_hits++
        return "proc:[tag]"

    proc/plain(tag = "def")
        return "plain:[tag]"

    verb/walk_left(tag as text)
        verb_hits++
        return "verb:[tag]"

    verb/named_under()
        set name = "named_under"
        verb_hits++
        return "explicit"

/datum/nt_under_datum
    proc/__test()
        return "dunder"

    proc/test_name()
        return "under"

/proc/check_calls_underscored_names()
    var/mob/nt_under_mob/m = new
    CHECK_EQ(hascall(m, "run_right"), 1)
    CHECK_EQ(call(m, "run_right")("lit"), "proc:lit")
    CHECK_EQ(m.proc_hits, 1)

    var/pname = "run_right"
    CHECK_EQ(hascall(m, pname), 1)
    CHECK_EQ(call(m, pname)("var"), "proc:var")
    CHECK_EQ(m.proc_hits, 2)
    CHECK_EQ(m.run_right("dir"), "proc:dir")
    CHECK_EQ(m.proc_hits, 3)

    CHECK_EQ(hascall(m, "run right"), 1)
    CHECK_EQ(call(m, "run right")("sp"), "proc:sp")
    CHECK_EQ(m.proc_hits, 4)

    CHECK_EQ(hascall(m, "run_right"), 1)
    CHECK_EQ(call(m, "run_right")(), "proc:def")
    CHECK_EQ(m.proc_hits, 5)
    CHECK_EQ(m.verb_hits, 0)

    CHECK_EQ(hascall(m, "plain"), 1)
    CHECK_EQ(call(m, "plain")("p"), "plain:p")

    CHECK_EQ(hascall(m, "walk_left"), 1)
    CHECK_EQ(call(m, "walk_left")("v"), "verb:v")
    CHECK_EQ(hascall(m, "named_under"), 1)
    CHECK_EQ(call(m, "named_under")(), "explicit")
    CHECK_EQ(m.verb_hits, 2)

    var/datum/nt_under_datum/d = new
    CHECK_EQ(hascall(d, "__test"), 1)
    CHECK_EQ(call(d, "__test")(), "dunder")
    CHECK_EQ(hascall(d, "test_name"), 1)
    CHECK_EQ(call(d, "test_name")(), "under")
    CHECK_EQ(hascall(d, "no_such_proc_nt"), 0)

    var/missing_err = null
    try
        call(d, "no_such_proc_nt")()
    catch(var/exception/e)
        missing_err = trimtext(e.name)
    CHECK_EQ(istext(missing_err) && length(missing_err) > 0, 1)
    del m
    del d

/datum/nt_idx_target
    var/label
    var/hits = 0
    var/last_token

    New(lbl)
        label = lbl

    proc/mark(token)
        hits++
        last_token = token
        return "[label]:[token]"

/proc/check_calls_indexed_receiver()
    var/datum/nt_idx_target/a = new("alpha")
    var/datum/nt_idx_target/b = new("beta")
    var/list/items = list(a, b)
    CHECK_EQ(call(items[1], "mark")("t1"), "alpha:t1")
    CHECK_EQ(a.hits, 1)
    CHECK_EQ(a.last_token, "t1")
    CHECK_EQ(b.hits, 0)
    CHECK_EQ(call(items[2], "mark")("t2"), "beta:t2")
    CHECK_EQ(b.hits, 1)
    CHECK_EQ(b.last_token, "t2")
    CHECK_EQ(a.hits, 1)
    var/datum/nt_idx_target/local_a = items[1]
    CHECK_EQ(call(local_a, "mark")("t3"), "alpha:t3")
    CHECK_EQ(a.hits, 2)
    del a
    del b

/datum/nt_inline_sleep
    proc/sleep_one(list/events, tag)
        sleep(1)
        events += "done:[tag]"
        return 1

/proc/check_calls_inline_new_sleep()
    var/list/e1 = list()
    var/r1 = call(new /datum/nt_inline_sleep, "sleep_one")(e1, "inline")
    e1 += "after:inline"
    CHECK_EQ(r1, 1)
    CHECK_EQ(e1.Join(","), "done:inline,after:inline")

    var/list/e2 = list()
    var/datum/nt_inline_sleep/held = new
    var/r2 = call(held, "sleep_one")(e2, "held")
    e2 += "after:held"
    CHECK_EQ(r2, 1)
    CHECK_EQ(e2.Join(","), "done:held,after:held")
    del held

    var/list/e3 = list()
    var/r3 = call(new /datum/nt_inline_sleep, /datum/nt_inline_sleep/proc/sleep_one)(e3, "path")
    e3 += "after:path"
    CHECK_EQ(r3, 1)
    CHECK_EQ(e3.Join(","), "done:path,after:path")

/mob/nt_ct_mob
    var/hits = 0

    proc/nt_ct_probe()
        hits++
        return "mob_proc"

/obj/nt_ct_obj
    var/hits = 0

    verb/nt_ct_probe()
        hits++
        return "obj_verb"

/proc/nt_ct_call_dot(mob/nt_ct_mob/m)
    return m.nt_ct_probe()

/proc/nt_ct_call_colon(mob/nt_ct_mob/m)
    return m:nt_ct_probe()

/proc/nt_ct_call_name(mob/nt_ct_mob/m)
    return call(m, "nt_ct_probe")()

/proc/check_calls_cross_type_verb()
    var/mob/nt_ct_mob/m = new
    var/obj/nt_ct_obj/o = new
    CHECK_EQ(nt_ct_call_dot(m), "mob_proc")
    CHECK_EQ(nt_ct_call_colon(m), "mob_proc")
    CHECK_EQ(nt_ct_call_name(m), "mob_proc")
    CHECK_EQ(m.hits, 3)

    CHECK_EQ(o.nt_ct_probe(), "obj_verb")
    CHECK_EQ(nt_ct_call_name(o), "obj_verb")
    CHECK_EQ(o.hits, 2)

    var/colon_res = null
    var/colon_err = null
    try
        colon_res = nt_ct_call_colon(o)
    catch(var/exception/e_col)
        colon_err = trimtext(e_col.name)
    CHECK_EQ(colon_err, null)
    CHECK_EQ(colon_res, "obj_verb")

    var/dot_res = null
    var/dot_err = null
    try
        dot_res = nt_ct_call_dot(o)
    catch(var/exception/e_dot)
        dot_err = trimtext(e_dot.name)
    CHECK_EQ(istext(dot_err), 1)
    CHECK_EQ(dot_res, null)
    del m
    del o

/proc/check_calls_non_null_receiver()
    var/list/L = 5
    var/err_list = null
    try
        L.Copy()
    catch(var/exception/e1)
        err_list = trimtext(e1.name)
    CHECK_EQ(istext(err_list) && length(err_list) > 0, 1)
    CHECK_EQ(findtextEx(err_list, "null.Copy"), 0)

    var/datum/sample/d = 5
    var/err_datum = null
    try
        d.identity()
    catch(var/exception/e2)
        err_datum = trimtext(e2.name)
    CHECK_EQ(istext(err_datum) && length(err_datum) > 0, 1)
    CHECK_EQ(findtextEx(err_datum, "null.identity"), 0)

    var/datum/sample/n = null
    var/err_null = null
    try
        n.identity()
    catch(var/exception/e3)
        err_null = trimtext(e3.name)
    CHECK_EQ(istext(err_null) && findtextEx(err_null, "null.identity") > 0, 1)

/proc/check_types_new_invalid_argument()
    var/good_path = "/obj"
    var/obj/created = new good_path()
    CHECK_EQ(isobj(created), 1)
    del created

    var/bad_path = "/obj/no_such_nt_type_2521435"
    var/err_missing = null
    try
        var/x = new bad_path()
        if(x)
            del x
    catch(var/exception/e1)
        err_missing = trimtext(e1.name)
    var/missing_reported = istext(err_missing) && findtextEx(err_missing, bad_path) > 0 ? bad_path : err_missing
    CHECK_EQ(missing_reported, bad_path)

    var/datum/inst = new
    var/err_inst = null
    try
        var/y = new inst()
        if(y)
            del y
    catch(var/exception/e2)
        err_inst = trimtext(e2.name)
    CHECK_EQ(err_inst, "new() called with an object of type /datum instead of the type path itself")
    del inst

    var/null_path = null
    var/err_null = null
    try
        var/z = new null_path()
        if(z)
            del z
    catch(var/exception/e3)
        err_null = trimtext(e3.name)
    CHECK_EQ(err_null, "Cannot create objects of type null.")
    CHECK_EQ(err_inst != err_null, 1)

/proc/check_lists_null_write()
    var/list/L = null
    var/err_null = null
    try
        L[1] = null
    catch(var/exception/e1)
        err_null = trimtext(e1.name)
    var/null_reported = istext(err_null) && findtext(err_null, "null") > 0 ? "null" : err_null
    CHECK_EQ(null_reported, "null")
    CHECK_EQ(L, null)

    var/list/ok = list(0)
    ok[1] = 42
    CHECK_EQ(ok[1], 42)

    var/err_oob = null
    try
        ok[2] = 99
    catch(var/exception/e2)
        err_oob = trimtext(e2.name)
    CHECK_EQ(err_oob, "list index out of bounds")
    CHECK_EQ(ok.len, 1)

var/list/nt_img_override_log

/datum/proc/nt_img_override_probe()
    if(islist(nt_img_override_log))
        nt_img_override_log += "datum"

/image/nt_img_override_probe()
    if(islist(nt_img_override_log))
        nt_img_override_log += "image"
    ..()

/image/nt_ref_sub
    proc/nt_img_only()
        return "img_only"

/proc/check_image_path_locate()
    CHECK_EQ(locate("\ref[/datum/sample]"), /datum/sample)
    CHECK_EQ(locate(ref(/datum/sample)), /datum/sample)
    CHECK_EQ(locate("\ref[/image]"), /image)
    CHECK_EQ(locate(ref(/image)), /image)
    CHECK_EQ(locate("\ref[/image/nt_ref_sub]"), /image/nt_ref_sub)
    CHECK_EQ(locate(ref(/image/nt_ref_sub)), /image/nt_ref_sub)
    CHECK_EQ(locate("\ref[/mutable_appearance]"), /mutable_appearance)
    CHECK_EQ(locate(ref(/mutable_appearance)), /mutable_appearance)

    var/image/im = new
    var/image/nt_ref_sub/sub = new
    var/mutable_appearance/ma = new
    CHECK_EQ(locate("\ref[im]"), im)
    CHECK_EQ(locate("\ref[sub]"), sub)
    CHECK_EQ(locate("\ref[ma]"), ma)
    CHECK_EQ(sub.nt_img_only(), "img_only")
    nt_img_override_log = list()
    im.nt_img_override_probe()
    CHECK_EQ(nt_img_override_log.Join(","), "image,datum")
    nt_img_override_log = list()
    sub.nt_img_override_probe()
    CHECK_EQ(nt_img_override_log.Join(","), "image,datum")
    nt_img_override_log = null
    del im
    del sub
    del ma

/proc/check_image_empty_new()
    var/image/im = new /image()
    CHECK_EQ(istype(im, /image), 1)
    CHECK_EQ(im.icon, null)
    CHECK_EQ(im.loc, null)
    var/image/im2 = new()
    CHECK_EQ(istype(im2, /image), 1)
    CHECK_EQ(im2.icon, null)
    CHECK_EQ(im2.loc, null)
    del im
    del im2

var/nt_sleep_evals = 0

/proc/nt_sleep_delay_once(list/log)
    nt_sleep_evals++
    log += "eval"
    return 1

/datum/nt_sleep_self_del
    proc/del_and_delay(list/log)
        log += "del_src"
        del src
        return 1

/proc/check_sleep_expr_once()
    nt_sleep_evals = 0
    var/list/log_expr = list("before")
    sleep(nt_sleep_delay_once(log_expr))
    log_expr += "after"
    CHECK_EQ(nt_sleep_evals, 1)
    CHECK_EQ(log_expr.Join(","), "before,eval,after")

    nt_sleep_evals = 0
    var/list/log_saved = list("before")
    var/d = nt_sleep_delay_once(log_saved)
    sleep(d)
    log_saved += "after"
    CHECK_EQ(nt_sleep_evals, 1)
    CHECK_EQ(log_saved.Join(","), "before,eval,after")

    CHECK_CALL(sleep(null))

    var/datum/nt_sleep_self_del/victim = new
    var/list/log_del = list("start")
    sleep(victim.del_and_delay(log_del))
    log_del += "resumed"
    CHECK_EQ(victim, null)
    CHECK_EQ(log_del.Join(","), "start,del_src,resumed")

/proc/check_spawn_step_ticks()
    var/obj/spawned_mover = new(locate(2, 2, 1))
    var/list/spawn_log = list()
    var/start_x = spawned_mover.x
    spawn(0)
        for(var/step_i = 1 to 3)
            sleep(world.tick_lag)
            step(spawned_mover, EAST)
            spawn_log += "[step_i]:[spawned_mover.x - start_x]"
    sleep(6 * world.tick_lag)
    CHECK_EQ(spawn_log.Join(","), "1:1,2:2,3:3")
    CHECK_EQ(spawned_mover.x - start_x, 3)
    del spawned_mover

    var/obj/direct_mover = new(locate(2, 4, 1))
    var/list/direct_log = list()
    var/d_start_x = direct_mover.x
    for(var/step_j = 1 to 3)
        sleep(world.tick_lag)
        step(direct_mover, EAST)
        direct_log += "[step_j]:[direct_mover.x - d_start_x]"
    CHECK_EQ(direct_log.Join(","), "1:1,2:2,3:3")
    CHECK_EQ(direct_mover.x - d_start_x, 3)
    del direct_mover

/proc/nt_recurse_deep(n)
    if(n <= 0)
        return 0
    return 1 + nt_recurse_deep(n - 1)

/proc/check_recursion_depth_limit()
    CHECK_EQ(nt_recurse_deep(20), 20)
    var/err = null
    try
        nt_recurse_deep(2000)
    catch(var/exception/e)
        err = trimtext(e.name)
    CHECK_EQ(istext(err) && length(err) > 0, 1)
    CHECK_EQ(nt_recurse_deep(10), 10)

/datum/nt_safe_holder
    var/list/items = list("first", "second", "third")

/proc/nt_safe_idx(list/hits, idx)
    hits["n"]++
    return idx

/proc/check_safe_index_shortcircuit()
    var/list/hits = list("n" = 0)
    var/datum/nt_safe_holder/live = new
    CHECK_EQ(live?.items[nt_safe_idx(hits, 2)], "second")
    CHECK_EQ(hits["n"], 1)
    CHECK_EQ(live?:items[nt_safe_idx(hits, 3)], "third")
    CHECK_EQ(hits["n"], 2)
    CHECK_EQ(live?.items?[nt_safe_idx(hits, 1)], "first")
    CHECK_EQ(hits["n"], 3)

    var/datum/nt_safe_holder/missing = null
    CHECK_EQ(missing?.items[nt_safe_idx(hits, 2)], null)
    CHECK_EQ(hits["n"], 3)
    CHECK_EQ(missing?:items[nt_safe_idx(hits, 2)], null)
    CHECK_EQ(hits["n"], 3)
    CHECK_EQ(missing?.items?[nt_safe_idx(hits, 2)], null)
    CHECK_EQ(hits["n"], 3)

    live.items = null
    CHECK_EQ(live?.items?[nt_safe_idx(hits, 1)], null)
    CHECK_EQ(hits["n"], 3)
    del live

/proc/check_sound_headless()
    var/mob/m = new
    var/sound/s = sound(null, repeat = 0, wait = 0, channel = 1, volume = 50)
    var/err_sound = null
    try
        m << s
    catch(var/exception/e1)
        err_sound = trimtext(e1.name)
    CHECK_EQ(err_sound, null)

    var/err_text = null
    try
        m << "plain-sound-control"
    catch(var/exception/e2)
        err_text = trimtext(e2.name)
    CHECK_EQ(err_text, null)
    del m

/datum/nt_arg_echo
    var/arg_count = -1
    var/first_is_list = 0
    var/first_len = -1

    New(...)
        arg_count = args.len
        if(args.len >= 1)
            first_is_list = islist(args[1])
            if(islist(args[1]))
                var/list/L = args[1]
                first_len = L.len

/proc/nt_forward_single_empty(...)
    return new /datum/nt_arg_echo(arglist(args))

/proc/check_arglist_single_empty_list()
    var/datum/nt_arg_echo/d_zero = new /datum/nt_arg_echo()
    CHECK_EQ(d_zero.arg_count, 0)
    del d_zero

    var/datum/nt_arg_echo/d_direct = new /datum/nt_arg_echo(list())
    CHECK_EQ(d_direct.arg_count, 1)
    CHECK_EQ(d_direct.first_is_list, 1)
    CHECK_EQ(d_direct.first_len, 0)
    del d_direct

    if(!(world.system_type == "MS Windows" && DM_BUILD >= 1683))
        var/datum/nt_arg_echo/d_zero_fwd = null
        var/err_zero = null
        try
            d_zero_fwd = nt_forward_single_empty()
        catch(var/exception/ez)
            err_zero = trimtext(ez.name)
        CHECK_EQ(err_zero, null)
        CHECK_EQ(istype(d_zero_fwd, /datum/nt_arg_echo), 1)
        if(istype(d_zero_fwd, /datum/nt_arg_echo))
            CHECK_EQ(d_zero_fwd.arg_count, 0)
            del d_zero_fwd

    var/datum/nt_arg_echo/d_fwd = null
    var/err = null
    try
        d_fwd = nt_forward_single_empty(list())
    catch(var/exception/e)
        err = trimtext(e.name)
    CHECK_EQ(err, null)
    CHECK_EQ(istype(d_fwd, /datum/nt_arg_echo), 1)
    if(istype(d_fwd, /datum/nt_arg_echo))
        CHECK_EQ(d_fwd.arg_count, 1)
        CHECK_EQ(d_fwd.first_is_list, 1)
        CHECK_EQ(d_fwd.first_len, 0)
        del d_fwd

    var/datum/nt_arg_echo/d_multi = nt_forward_single_empty(1, 2, 3)
    CHECK_EQ(d_multi.arg_count, 3)
    del d_multi

/datum/nt_const_box
    var/const/fixed_val = 42
    var/mutable_val = 10

/proc/check_vars_const_write_rejected()
    var/datum/nt_const_box/b = new
    CHECK_EQ(b.fixed_val, 42)
    CHECK_EQ(b.vars["fixed_val"], 42)
    var/err = null
    try
        b.vars["fixed_val"] = 99
    catch(var/exception/e)
        err = trimtext(e.name)
    CHECK_EQ(err, "Cannot write to /datum/nt_const_box/var/const/fixed_val")
    CHECK_EQ(b.fixed_val, 42)
    CHECK_EQ(b.vars["fixed_val"], 42)

    b.vars["mutable_val"] = 77
    CHECK_EQ(b.mutable_val, 77)
    CHECK_EQ(b.vars["mutable_val"], 77)
    del b

/proc/check_try_untaken_catch_loc()
    var/turf/t = locate(2, 2, 1)
    var/obj/o = new(t)
    o.name = "initial_1952412"
    CHECK_EQ(o.loc == t, 1)

    // Untaken catch writing o.name must leave o.loc intact
    var/untaken_ran = 0
    try
        var/x = 1 + 1
        CHECK_EQ(x, 2)
    catch(var/exception/e1)
        untaken_ran = !!e1
        o.name = "untaken"
    CHECK_EQ(untaken_ran, 0)
    CHECK_EQ(o.name, "initial_1952412")
    CHECK_EQ(o.loc == t, 1)

    // Taken catch writing o.name also keeps o.loc intact
    var/taken_ran = 0
    try
        CRASH("taken_1952412")
    catch(var/exception/e2)
        taken_ran = !!e2
        o.name = "taken"
    CHECK_EQ(taken_ran, 1)
    CHECK_EQ(o.name, "taken")
    CHECK_EQ(o.loc == t, 1)

    // No-catch control
    o.name = "direct"
    CHECK_EQ(o.name, "direct")
    CHECK_EQ(o.loc == t, 1)
    del o

/proc/nt_count_65k_step(sentinel)
    if(args.len != 1)
        return -1
    return sentinel

/proc/check_calls_over_65534()
    var/bad = 0
    for(var/i = 1 to 65540)
        if(nt_count_65k_step(i) != i)
            bad++
            break
    CHECK_EQ(bad, 0)
    CHECK_EQ(nt_count_65k_step(65535), 65535)
    CHECK_EQ(nt_count_65k_step(65536), 65536)
    CHECK_EQ(nt_count_65k_step("sentinel-after"), "sentinel-after")

/proc/check_tag_with_ref_suffix()
    var/datum/sample/a = new
    var/datum/sample/b = new
    var/base_ref = ref(a)
    var/suffixed = "[base_ref]-suffix-114697"
    b.tag = suffixed
    CHECK_EQ(locate(base_ref), a)
    CHECK_EQ(locate(suffixed), b)
    CHECK_EQ(locate(suffixed) != a, 1)
    b.tag = null
    del b
    del a

/mob/nt_dupverb_mob
    verb/verb_alpha()
        set name = "Shared Verb 96867"
        return "alpha"

    verb/verb_beta()
        set name = "Shared Verb 96867"
        return "beta"

/proc/check_duplicate_verb_name()
    var/mob/nt_dupverb_mob/m = new
    CHECK_EQ(/mob/nt_dupverb_mob/verb/verb_alpha in m.verbs, 1)
    CHECK_EQ(/mob/nt_dupverb_mob/verb/verb_beta in m.verbs, 1)
    m.verbs -= /mob/nt_dupverb_mob/verb/verb_alpha
    CHECK_EQ(/mob/nt_dupverb_mob/verb/verb_alpha in m.verbs, 0)
    CHECK_EQ(/mob/nt_dupverb_mob/verb/verb_beta in m.verbs, 1)
    m.verbs += /mob/nt_dupverb_mob/verb/verb_alpha
    m.verbs -= /mob/nt_dupverb_mob/verb/verb_beta
    CHECK_EQ(/mob/nt_dupverb_mob/verb/verb_alpha in m.verbs, 1)
    CHECK_EQ(/mob/nt_dupverb_mob/verb/verb_beta in m.verbs, 0)
    del m

/mob/nt_def_src_mob
    var/label = "src-val-1860683"

    proc/read_proc(target = src)
        return "[target == src]|[label]"

    verb/read_verb(mob/target = src)
        return "[target == src]|[label]"

/proc/check_defaults_src_member_read()
    var/mob/nt_def_src_mob/m = new
    var/err_p = null
    var/res_p = null
    try
        res_p = m.read_proc()
    catch(var/exception/e1)
        err_p = trimtext(e1.name)
    CHECK_EQ(err_p, null)
    CHECK_EQ(res_p, "1|src-val-1860683")

    var/err_v = null
    var/res_v = null
    try
        res_v = m.read_verb()
    catch(var/exception/e2)
        err_v = trimtext(e2.name)
    CHECK_EQ(err_v, null)
    CHECK_EQ(res_v, "1|src-val-1860683")
    CHECK_EQ(m.read_proc(m), "1|src-val-1860683")
    del m

/proc/check_time_clock_around_zero()
    var/t0 = null
    var/t1 = null
    var/tm1 = null
    var/stable = 0
    for(var/attempt = 1 to 5)
        var/t_before = world.timeofday
        t0 = time2text(0, "hh:mm:ss", 0)
        t1 = time2text(1, "hh:mm:ss", 0)
        tm1 = time2text(-1, "hh:mm:ss", 0)
        var/t_after = world.timeofday
        if(t_before >= 10 && t_after >= 10 && t_after >= t_before)
            stable = 1
            break
        sleep(11)
    CHECK_EQ(stable, 1)
    if(stable)
        CHECK_EQ(t0 == "00:00:00", 1)
        CHECK_EQ(t1 == "00:00:00", 1)
        CHECK_EQ(tm1 == "00:00:00", 1)
    CHECK_EQ(time2text(10, "hh:mm:ss", 0) == "00:00:01", 1)
    CHECK_EQ(time2text(-10, "hh:mm:ss", 0) == "23:59:59", 1)

/proc/check_luminosity_live_gender()
    var/mob/m = new
    CHECK_EQ(m.gender, "neuter")
    for(var/g in list("neuter", "female", "male"))
        m.gender = g
        CHECK_EQ(m.gender, g)
        for(var/lum in list(0, 7, 8, 16, 24, 31, 0))
            m.luminosity = lum
            CHECK_EQ(m.gender, g)
    del m

/proc/check_spawn_block_order()
    var/list/ind = list()
    for(var/i = 1 to 1)
        spawn(2)
            ind += "child"
        ind += "after"
    CHECK_EQ(ind.Join(","), "after")

    var/list/inl = list()
    for(var/j = 1 to 1)
        spawn(2) inl += "child"
        inl += "after"
    CHECK_EQ(inl.Join(","), "after")

    var/list/same = list()
    for(var/k = 1 to 1)
        spawn(2)
        same += "same_indent"
        same += "sentinel"
    CHECK_EQ(same.Join(","), "sentinel")

    sleep(4)
    CHECK_EQ(ind.Join(","), "after,child")
    CHECK_EQ(inl.Join(","), "after,child")
    CHECK_EQ(same.Join(","), "sentinel,same_indent")
