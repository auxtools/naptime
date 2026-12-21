/proc/register_lifetime()
    test("calls/missing/global_arg_release", /proc/test_flatest_missing_global_arg_release, 2991514)
    test("calls/arglist/new", /proc/test_calls_arglist_new, 2988770)
    test("calls/arglist/release", /proc/test_calls_arglist_release, 2993499)
    test("appearance/copy/release", /proc/test_appearance_copy_release, 2992948)
    test("appearance/copy/release_sources", /proc/test_appearance_copy_release_sources, 2992948)
    test("lists/cut/append_by_len_release", /proc/test_lists_cut_append_by_len_release, 1983385)
    test("calls/arguments/named_zero_arg", /proc/test_calls_arguments_named_zero_arg, 1500172)
    test("spatial/query/release_range", /proc/test_spatial_query_release_range, 2842295)
    test("spatial/query/release_view", /proc/test_spatial_query_release_view, 2842295)
    test("spatial/query/release_viewers", /proc/test_spatial_query_release_viewers, 2842295)
    test("spatial/query/release_subtract_loop", /proc/test_spatial_query_release_subtract_loop, 2842295)
#if DM_BUILD != 1678
    test("objects/delete/assoc_list", /proc/test_objects_delete_assoc_list, 2985920)
#else
    skip("objects/delete/assoc_list", "deleting an associative list key or value can crash on 516.1678", 2985920)
#endif
#if DM_BUILD >= 1653
    test("appearance/animate/command_single", /proc/test_appearance_animate_command_single)
#else
    unsupported("appearance/animate/command_single", "requires 516.1653")
#endif
#if DM_BUILD >= 1690
    test("objects/delete/circular", /proc/test_objects_delete_circular, 2993657)
    test("appearance/filters/owner", /proc/test_appearance_filters_owner, 2993175)
#else
    skip("objects/delete/circular", "unsafe circular deletion before 516.1690", 2993657)
    skip("appearance/filters/owner", "unsafe filter reference before 516.1690", 2993175)
#endif
#if DM_BUILD >= 1691
    test("appearance/copy/overlays", /proc/test_appearance_copy_overlays, 2993677)
    test("appearance/copy/clear", /proc/test_appearance_copy_clear, 2993670)
    test("appearance/animate/command", /proc/test_appearance_animate_command, 2993683)
#else
    skip("appearance/copy/overlays", "unsafe appearance copy before 516.1691", 2993677)
    skip("appearance/copy/clear", "unsafe render names before 516.1691", 2993670)
#if DM_BUILD >= 1653
    skip("appearance/animate/command", "animation can hang before 516.1691", 2993683)
#else
    unsupported("appearance/animate/command", "requires 516.1653", 2993683)
#endif
#endif
#if DM_BUILD >= 1692
    test("appearance/copy/batch", /proc/test_appearance_copy_batch, 2993700)
#else
    skip("appearance/copy/batch", "overlay crash before 516.1692", 2993700)
#endif
    test("objects/delete/image_holders", /proc/test_objects_delete_image_holders, 2539171)
    test("objects/delete/image_del_override", /proc/test_objects_delete_image_del_override, 2323352)
    test("objects/lifetime/loop_hardlist", /proc/test_objects_lifetime_loop_hardlist, 2492476)

/datum/arg_receiver
    var/list/received

    New()
        received = args.Copy()

    proc/first(value)
        return value

/proc/forward_args()
    return new /datum/arg_receiver(arglist(args))

/proc/test_calls_arglist_new()
    var/datum/arg_receiver/full = forward_args(1, 2)
    CHECK_EQ(full.received.len, 2)
    CHECK_EQ(full.received[2], 2)
    var/datum/arg_receiver/empty = forward_args()
    CHECK_EQ(empty.received.len, 0)

/proc/test_calls_arglist_release()
    var/datum/arg_receiver/receiver = new
    var/list/items = list(new /datum)
    var/n = refcount(items)
    CHECK_EQ(receiver.first(arglist(items)), items[1])
    CHECK_EQ(refcount(items), n)
    CHECK_EQ(call(receiver, /datum/arg_receiver/proc/first)(arglist(items)), items[1])
    CHECK_EQ(refcount(items), n)

/proc/test_appearance_copy_release()
    var/obj/source = new
    source.icon_state = "body"
    var/look = source.appearance
    var/n = refcount(look)
    new /mutable_appearance(source)
    CHECK_EQ(refcount(look) - n, 0)
    del source

/proc/test_appearance_copy_release_sources()
    var/image/img = new
    img.icon_state = "img_body"
    var/img_look = img.appearance
    var/img_n = refcount(img_look)
    new /mutable_appearance(img)
    CHECK_EQ(refcount(img_look) - img_n, 0)

    var/obj/raw_src = new
    raw_src.icon_state = "raw_body"
    var/raw_look = raw_src.appearance
    var/raw_n = refcount(raw_look)
    new /mutable_appearance(raw_look)
    CHECK_EQ(refcount(raw_look) - raw_n, 0)
    del raw_src

    var/mutable_appearance/ma = new
    ma.icon_state = "ma_body"
    var/ma_look = ma.appearance
    var/ma_n = refcount(ma_look)
    new /mutable_appearance(ma)
    CHECK_EQ(refcount(ma_look) - ma_n, 0)

#if DM_BUILD != 1678
/proc/test_objects_delete_assoc_list()
    var/datum/key_del = new
    var/datum/val_del = new
    var/datum/kept = new
    var/list/assoc = list()
    assoc[key_del] = "removed_key"
    assoc["val_slot"] = val_del
    assoc[kept] = "still_here"
    CHECK_EQ(assoc[key_del], "removed_key")
    CHECK_EQ(assoc["val_slot"], val_del)
    CHECK_EQ(assoc[kept], "still_here")
    del key_del
    del val_del
    CHECK_EQ(assoc[kept], "still_here")
    CHECK_EQ("val_slot" in assoc, 1)
    CHECK_EQ(assoc["val_slot"], null)
    CHECK_EQ(kept in assoc, 1)
#endif

/proc/test_lists_cut_append_by_len_release()
    var/datum/item = new
    var/n_item = refcount(item)
    var/list/sub = list("tag")
    var/n_sub = refcount(sub)
    var/list/queue = list()
    for(var/round = 1 to 2)
        for(var/i = 1 to 20)
            queue[++queue.len] = item
            queue[++queue.len] = sub
        CHECK_EQ(queue.len, 40)
        CHECK_EQ(queue[39], item)
        CHECK_EQ(queue[40], sub)
        for(var/j = 1 to 40)
            if(!queue.len)
                break
            queue.Cut(1, 2)
        CHECK_EQ(queue.len, 0)
    CHECK_EQ(refcount(item) - n_item, 0)
    CHECK_EQ(refcount(sub) - n_sub, 0)

/datum/named_zero_arg_target
    proc/no_args()
        return "ok"

/proc/test_calls_arguments_named_zero_arg()
    var/datum/named_zero_arg_target/target = new
    var/caught = 0
    for(var/i = 1 to 4)
        try
            target.no_args(extra = i)
        catch(var/exception/e)
            caught += (findtext(e.name, "bad arg") > 0)
    CHECK_EQ(caught, 4)
    CHECK_EQ(target.no_args(), "ok")

/proc/spatial_query_noop_local(turf/center, atom/movable/target)
    var/list/l = list(target)
    return (target in l)

/proc/spatial_query_range_local(turf/center, obj/target)
    var/list/l = range(1, center)
    return (target in l)

/proc/spatial_query_view_local(turf/center, obj/target)
    var/list/l = view(1, center)
    return (target in l)

/proc/spatial_query_viewers_local(turf/center, mob/target)
    var/list/l = viewers(1, center)
    return (target in l)

/proc/spatial_query_view_subtract_loop(turf/center, obj/target)
    var/seen = 0
    for(var/obj/o in view(1, center) - center)
        if(o == target)
            seen = 1
    return seen

/proc/test_spatial_query_release_range()
    var/turf/c = locate(2, 2, 1)
    var/obj/subject = new(c)
    var/base = refcount(subject)
    CHECK_EQ(spatial_query_noop_local(c, subject), 1)
    var/control_delta = refcount(subject) - base
    CHECK_EQ(control_delta, 0)
    CHECK_EQ(spatial_query_range_local(c, subject), 1)
    CHECK_EQ(refcount(subject) - base, 0)
    del subject

/proc/test_spatial_query_release_view()
    var/turf/c = locate(2, 2, 1)
    var/obj/subject = new(c)
    var/base = refcount(subject)
    CHECK_EQ(spatial_query_noop_local(c, subject), 1)
    var/control_delta = refcount(subject) - base
    CHECK_EQ(control_delta, 0)
    CHECK_EQ(spatial_query_view_local(c, subject), 1)
    CHECK_EQ(refcount(subject) - base, 0)
    del subject

/proc/test_spatial_query_release_viewers()
    var/turf/c = locate(2, 2, 1)
    var/mob/subject = new(c)
    var/base = refcount(subject)
    CHECK_EQ(spatial_query_noop_local(c, subject), 1)
    var/control_delta = refcount(subject) - base
    CHECK_EQ(control_delta, 0)
    CHECK_EQ(spatial_query_viewers_local(c, subject), 1)
    CHECK_EQ(refcount(subject) - base, 0)
    del subject

/proc/test_spatial_query_release_subtract_loop()
    var/turf/c = locate(2, 2, 1)
    var/obj/subject = new(c)
    var/base = refcount(subject)
    CHECK_EQ(spatial_query_noop_local(c, subject), 1)
    var/control_delta = refcount(subject) - base
    CHECK_EQ(control_delta, 0)
    CHECK_EQ(spatial_query_view_subtract_loop(c, subject), 1)
    CHECK_EQ(refcount(subject) - base, 0)
    del subject

#if DM_BUILD >= 1653
/proc/test_appearance_animate_command_single()
    var/obj/o = new
    animate(o, alpha = 5, time = 10, command = "cmd")
    CHECK_EQ(o.alpha, 5)
    del o
#endif

#if DM_BUILD >= 1690
/proc/test_objects_delete_circular()
    var/list/events = list()
    var/datum/owner/o = new
    o.child = new(o, events)
    del o
    CHECK_EQ(events["child"], 1)

/datum/owner
    var/datum/owned/child

/datum/owned
    var/list/events
    var/datum/owner/owner

    New(datum/owner/o, list/logs)
        owner = o
        events = logs

    Del()
        events["child"]++
        if(owner)
            owner.child = null
        ..()

/proc/test_appearance_filters_owner()
    var/obj/old = new
    var/list/held = old.filters
    old = null
    var/obj/fresh = new
    held += filter(type = "blur", size = 9)
    CHECK_EQ(length(fresh.filters), 0)
    CHECK_EQ(length(held), 1)
    var/effect = held[1]
    held = null
    var/obj/other = new
    effect:size = 3
    CHECK_EQ(length(other.filters), 0)
    CHECK_EQ(effect:size, 3)
    del fresh
    del other
#endif

#if DM_BUILD >= 1691
/proc/test_appearance_copy_overlays()
    var/mutable_appearance/source = new
    source.icon_state = "body_[world.time]"
    var/mutable_appearance/hat = new
    hat.icon_state = "hat"
    source.overlays += hat
    hat = null
    var/mutable_appearance/copy = new
    copy.appearance = source
    source = null
    CHECK_EQ(length(copy.overlays), 1)
    CHECK_EQ(copy.overlays[1]:icon_state, "hat")

/proc/test_appearance_copy_clear()
    var/obj/source = new
    var/n = world.time
    source.render_target = "target_[n]"
    source.render_source = "source_[n]"
    var/mutable_appearance/copy = new(source.appearance)
    copy.render_target = ""
    copy.render_source = ""
    CHECK_EQ(source.render_target, "target_[n]")
    CHECK_EQ(source.render_source, "source_[n]")
    del source

/proc/test_appearance_animate_command()
    var/obj/o = new
    animate(o, alpha = 5, time = 10, command = "cmd")
    for(var/i = 2 to 4)
        animate(o, alpha = 5 * i, time = 10)
    CHECK_EQ(o.alpha, 20)
    del o
#endif

#if DM_BUILD >= 1692
/proc/test_appearance_copy_batch()
    var/obj/holder = new
    var/list/made = build_overlays()
    for(var/i = 1 to made.len)
        var/mutable_appearance/ma = made[i]
        made[i] = ma.appearance
    holder.overlays += made
    CHECK_EQ(length(holder.overlays), 2)
    CHECK_EQ(holder.overlays[1]:pixel_w, 1)
    CHECK_EQ(holder.overlays[2]:pixel_w, 2)
    del holder

/proc/build_overlays()
    var/mutable_appearance/base = new
    base.icon_state = "test"
    . = list()
    for(var/i = 1 to 2)
        base.pixel_w = i
        . += new /mutable_appearance(base)
#endif

/datum/flatest_call_holder

/proc/test_flatest_missing_global_arg_release()
    var/datum/x = new
    var/datum/flatest_call_holder/holder = new
    var/before = refcount(x)
    var/caught_method = 0
    try
        call(holder, "flatest_no_such_method")(x)
    catch(var/exception/e)
        caught_method = trimtext(e.name) == "undefined proc or verb /datum/flatest_call_holder/flatest_no_such_method()."
    CHECK_EQ(caught_method, 1)
    CHECK_EQ(refcount(x) - before, 0)
    var/caught_global = 0
    for(var/i = 1 to 3)
        try
            call("flatest_no_such_global_proc")(x)
        catch(var/exception/e2)
            caught_global += (trimtext(e2.name) == "bad proc")
    CHECK_EQ(caught_global, 3)
    CHECK_EQ(refcount(x) - before, 0)

/datum/nt_img_holder
    var/image/held

/proc/test_objects_delete_image_holders()
    var/image/survivor = image(icon_state = "keep")
    var/err

    // 1. Image held only by a local variable
    var/image/local_img = image(icon_state = "local_only")
    try
        del local_img
    catch(var/exception/e1)
        err = e1
    CHECK_EQ(err, null)
    CHECK_EQ(local_img, null)

    // 2. Image held by a datum field
    var/datum/nt_img_holder/box = new
    box.held = image(icon_state = "in_field")
    try
        del box.held
    catch(var/exception/e2)
        err = e2
    CHECK_EQ(err, null)
    CHECK_EQ(box.held, null)

    // 3. Image held by plain list, associative list, overlays, and underlays
    var/obj/host = new
    var/image/img = image(loc = host, icon_state = "badge")
    var/list/refs = list(img)
    var/list/assoc = list("k" = img)
    host.overlays += img
    host.underlays += img
    CHECK_EQ(length(host.overlays), 1)
    CHECK_EQ(length(host.underlays), 1)
    try
        del img
    catch(var/exception/e3)
        err = e3
    CHECK_EQ(err, null)
    CHECK_EQ(img, null)
    CHECK_EQ(refs[1], null)
    CHECK_EQ(assoc["k"], null)

    // Unrelated image remains usable
    CHECK_EQ(istype(survivor, /image), 1)
    CHECK_EQ(survivor.icon_state, "keep")
    del host

/proc/nt_loop_hardlist_iter(datum/subject)
    var/entry = refcount(subject)
    var/list/temp = list(subject)
    var/seen = 0
    for(var/x in temp)
        if(x == subject)
            seen = 1
        x = null
    temp = null
    for(var/y in list())
        seen += 0
    CHECK_EQ(refcount(subject) - entry, 0)
    return seen

/proc/test_objects_lifetime_loop_hardlist()
    var/datum/subject = new
    var/base = refcount(subject)
    CHECK_EQ(nt_loop_hardlist_iter(subject), 1)
    CHECK_EQ(refcount(subject) - base, 0)

var/nt_img_del_hits = 0
var/nt_obj_del_hits = 0

/image/nt_del_probe
    Del()
        nt_img_del_hits++
        return ..()

/obj/nt_del_probe_obj
    Del()
        nt_obj_del_hits++
        return ..()

/proc/test_objects_delete_image_del_override()
    nt_img_del_hits = 0
    nt_obj_del_hits = 0

    var/image/nt_del_probe/direct = new
    var/alias1 = direct
    CHECK_EQ(alias1 == direct, 1)
    del direct
    CHECK_EQ(nt_img_del_hits, 1)
    CHECK_EQ(direct, null)
    CHECK_EQ(alias1, null)

    var/image/nt_del_probe/fresh = new
    var/atom/casted = fresh
    var/alias2 = fresh
    CHECK_EQ(alias2 == fresh, 1)
    del casted
    CHECK_EQ(nt_img_del_hits, 2)
    CHECK_EQ(casted, null)
    CHECK_EQ(fresh, null)
    CHECK_EQ(alias2, null)

    var/obj/nt_del_probe_obj/ctrl = new
    del ctrl
    CHECK_EQ(nt_obj_del_hits, 1)
    CHECK_EQ(ctrl, null)
