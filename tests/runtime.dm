/proc/register_runtime()
    test("calls/dynamic/waitfor", /proc/test_fe_call_waitfor, 2961932)
    test("types/parent/identity", /proc/check_types_parent_identity, 1980005)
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
