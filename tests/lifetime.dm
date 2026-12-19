/proc/register_lifetime()
    test("calls/missing/global_arg_release", /proc/test_flatest_missing_global_arg_release, 2991514)
    test("calls/arglist/new", /proc/test_calls_arglist_new, 2988770)
    test("calls/arglist/release", /proc/test_calls_arglist_release, 2993499)
    test("appearance/copy/release", /proc/test_appearance_copy_release, 2992948)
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
