#include "maps_wave5_b.dm"

/proc/register_perception()
    register_maps_wave5_b()
    test("perception/visibility/luminosity", /proc/test_perception_luminosity)
    test("perception/visibility/see_in_dark", /proc/test_perception_see_in_dark)
    test("perception/visibility/infrared", /proc/test_perception_infrared)
    test("perception/visibility/invisibility", /proc/test_perception_invisibility)
    test("perception/visibility/sight", /proc/test_perception_sight)
    test("perception/visibility/view_queries", /proc/test_perception_view_queries)
    test("perception/verbs/arguments", /proc/test_perception_verb_arguments)
    test("perception/verbs/context", /proc/test_perception_verb_context)
    test("perception/verbs/return_slot", /proc/test_perception_verb_return)
    test("perception/text/icon_macro", /proc/test_perception_icon_macro, 80935)

/area/perception_dark
    luminosity = 0

    verb/area_ctx()
        set hidden = 1
        return list("src" = src, "usr" = usr)

/proc/perception_set_wall(x, value)
    for(var/y = 1 to world.maxy)
        var/turf/t = locate(x, y, 1)
        t.opacity = value

/proc/test_perception_luminosity()
    var/turf/t1 = locate(1, 4, 1)
    var/turf/t2 = locate(2, 4, 1)
    var/turf/t3 = locate(3, 4, 1)
    var/turf/t4 = locate(4, 4, 1)
    var/turf/t6 = locate(6, 4, 1)
    var/turf/t7 = locate(7, 4, 1)
    var/turf/d1 = locate(2, 5, 1)
    var/turf/d2 = locate(3, 6, 1)
    var/area/orig = t1.loc
    var/orig_lum = orig.luminosity
    var/mob/viewer = new(locate(5, 4, 1))
    var/obj/lamp = new(t1)
    var/obj/same = new(t1)
    var/obj/at1 = new(t2)
    var/obj/at2 = new(t3)
    var/obj/at5 = new(t6)
    var/obj/at6 = new(t7)
    var/obj/diag1 = new(d1)
    var/obj/diag2 = new(d2)
    var/area/perception_dark/dark_area
    var/list/failure
    try
        CHECK_EQ(orig.luminosity, 1)
        CHECK_EQ(t1.luminosity, 0)
        CHECK_EQ(lamp.luminosity, 0)
        CHECK_EQ(viewer.luminosity, 0)

        orig.luminosity = 0
        viewer.see_in_dark = 0
        CHECK_EQ(lamp in view(8, viewer), 0)
        CHECK_EQ(same in view(8, viewer), 0)
        CHECK_EQ(viewer in viewers(8, lamp), 0)

        lamp.luminosity = 1
        CHECK_EQ(lamp in view(8, viewer), 1)
        CHECK_EQ(same in view(8, viewer), 1)
        CHECK_EQ(t1 in view(8, viewer), 1)
        CHECK_EQ(at1 in view(8, viewer), 0)
        CHECK_EQ(diag1 in view(8, viewer), 0)
        CHECK_EQ(viewer in viewers(8, same), 1)
        CHECK_EQ(viewer in viewers(8, at1), 0)

        lamp.luminosity = 2
        CHECK_EQ(at1 in view(8, viewer), 1)
        CHECK_EQ(diag1 in view(8, viewer), 1)
        CHECK_EQ(at2 in view(8, viewer), 0)
        CHECK_EQ(diag2 in view(8, viewer), 0)

        lamp.luminosity = 3
        CHECK_EQ(at2 in view(8, viewer), 1)
        CHECK_EQ(diag2 in view(8, viewer), 1)
        CHECK_EQ(at5 in view(8, viewer), 0)

        lamp.luminosity = 6
        CHECK_EQ(at5 in view(8, viewer), 1)
        CHECK_EQ(at6 in view(8, viewer), 0)

        lamp.luminosity = 0
        CHECK_EQ(lamp in view(8, viewer), 0)
        CHECK_EQ(at5 in view(8, viewer), 0)
        CHECK_EQ(viewer in viewers(8, lamp), 0)

        lamp.luminosity = 5
        perception_set_wall(3, 1)
        CHECK_EQ(t4 in view(8, viewer), 0)
        CHECK_EQ(viewer in viewers(8, t4), 0)
        t3.opacity = 0
        CHECK_EQ(t4 in view(8, viewer), 1)
        CHECK_EQ(viewer in viewers(8, t4), 1)
        perception_set_wall(3, 0)
        lamp.luminosity = 0

        orig.luminosity = 2
        CHECK_EQ(at6 in view(8, viewer), 1)
        orig.luminosity = 0
        CHECK_EQ(at6 in view(8, viewer), 0)
        orig.luminosity = 1
        CHECK_EQ(at6 in view(8, viewer), 1)

        dark_area = new
        dark_area.contents += t2
        dark_area.contents += t3
        CHECK_EQ(same in view(8, viewer), 1)
        CHECK_EQ(at1 in view(8, viewer), 0)
        CHECK_EQ(at2 in view(8, viewer), 0)
        at1.luminosity = 1
        CHECK_EQ(at1 in view(8, viewer), 1)
        CHECK_EQ(at2 in view(8, viewer), 0)
        at1.luminosity = 0
        orig.contents += t2
        orig.contents += t3
        del dark_area
        CHECK_EQ(t2.loc, orig)
        CHECK_EQ(at1 in view(8, viewer), 1)
    catch(var/e)
        failure = list(e)
        orig.contents += t2
        orig.contents += t3
        if(dark_area)
            del dark_area
    perception_set_wall(3, 0)
    orig.luminosity = orig_lum
    del diag2
    del diag1
    del at6
    del at5
    del at2
    del at1
    del same
    del lamp
    del viewer
    if(failure)
        throw failure[1]

/proc/test_perception_see_in_dark()
    var/turf/origin = locate(2, 3, 1)
    var/turf/near = locate(3, 3, 1)
    var/turf/diag1_t = locate(3, 4, 1)
    var/turf/mid = locate(4, 3, 1)
    var/turf/diag2_t = locate(4, 5, 1)
    var/turf/far = locate(5, 3, 1)
    var/area/orig = origin.loc
    var/orig_lum = orig.luminosity
    var/mob/viewer = new(origin)
    var/mob/bystander = new(origin)
    var/obj/o_same = new(origin)
    var/obj/o_near = new(near)
    var/obj/o_diag1 = new(diag1_t)
    var/obj/o_mid = new(mid)
    var/obj/o_diag2 = new(diag2_t)
    var/obj/o_far = new(far)
    var/list/failure
    try
        CHECK_EQ(viewer.see_in_dark, 2)
        viewer.see_in_dark = 0

        orig.luminosity = 0
        bystander.see_in_dark = 0

        CHECK_EQ(viewer in view(5, viewer), 0)
        CHECK_EQ(o_same in view(5, viewer), 0)
        CHECK_EQ(o_near in view(5, viewer), 0)
        CHECK_EQ(viewer in viewers(5, o_same), 0)

        viewer.see_in_dark = 1
        CHECK_EQ(viewer in view(5, viewer), 1)
        CHECK_EQ(o_same in view(5, viewer), 1)
        CHECK_EQ(o_near in view(5, viewer), 0)
        CHECK_EQ(o_diag1 in view(5, viewer), 0)
        CHECK_EQ(viewer in viewers(5, o_same), 1)
        CHECK_EQ(viewer in viewers(5, o_near), 0)

        viewer.see_in_dark = 2
        CHECK_EQ(o_near in view(5, viewer), 1)
        CHECK_EQ(o_diag1 in view(5, viewer), 1)
        CHECK_EQ(o_mid in view(5, viewer), 0)
        CHECK_EQ(o_diag2 in view(5, viewer), 0)
        CHECK_EQ(o_near in view(5, origin), 0)

        viewer.see_in_dark = 3
        CHECK_EQ(o_mid in view(5, viewer), 1)
        CHECK_EQ(o_diag2 in view(5, viewer), 1)
        CHECK_EQ(o_far in view(5, viewer), 0)
        CHECK_EQ(viewer in viewers(5, o_mid), 1)
        CHECK_EQ(viewer in oviewers(5, o_mid), 1)
        CHECK_EQ(bystander in viewers(5, o_mid), 0)
        CHECK_EQ(o_mid in view(5, bystander), 0)
        CHECK_EQ(o_same in view(5, bystander), 0)

        bystander.see_in_dark = 2
        CHECK_EQ(bystander in viewers(5, o_mid), 0)
        CHECK_EQ(bystander in viewers(5, o_near), 1)
    catch(var/e)
        failure = list(e)
    orig.luminosity = orig_lum
    del o_far
    del o_diag2
    del o_mid
    del o_diag1
    del o_near
    del o_same
    del bystander
    del viewer
    if(failure)
        throw failure[1]

/proc/test_perception_infrared()
    var/turf/t1 = locate(2, 4, 1)
    var/turf/t2 = locate(3, 4, 1)
    var/turf/t3 = locate(4, 4, 1)
    var/turf/t4 = locate(5, 4, 1)
    var/turf/d1 = locate(3, 5, 1)
    var/turf/d2 = locate(4, 6, 1)
    var/area/orig = t1.loc
    var/orig_lum = orig.luminosity
    var/mob/viewer = new(t1)
    var/obj/ir_same = new(t1)
    var/obj/ir_near = new(t2)
    var/obj/ir_mid = new(t3)
    var/obj/plain_mid = new(t3)
    var/obj/ir_far = new(t4)
    var/obj/ir_diag1 = new(d1)
    var/obj/ir_diag2 = new(d2)
    var/list/failure
    try
        CHECK_EQ(ir_mid.infra_luminosity, 0)
        CHECK_EQ(viewer.see_infrared, 0)

        orig.luminosity = 0
        viewer.see_in_dark = 0
        ir_same.infra_luminosity = 1
        ir_near.infra_luminosity = 2
        ir_mid.infra_luminosity = 3
        ir_far.infra_luminosity = 3
        ir_diag1.infra_luminosity = 2
        ir_diag2.infra_luminosity = 3

        CHECK_EQ(ir_same in view(6, viewer), 0)
        CHECK_EQ(ir_mid in view(6, viewer), 0)
        CHECK_EQ(plain_mid in view(6, viewer), 0)
        CHECK_EQ(viewer in viewers(6, ir_mid), 0)

        viewer.see_infrared = 1
        CHECK_EQ(ir_same in view(6, viewer), 1)
        CHECK_EQ(ir_near in view(6, viewer), 1)
        CHECK_EQ(ir_diag1 in view(6, viewer), 1)
        CHECK_EQ(ir_mid in view(6, viewer), 1)
        CHECK_EQ(ir_diag2 in view(6, viewer), 1)
        CHECK_EQ(ir_far in view(6, viewer), 0)
        CHECK_EQ(plain_mid in view(6, viewer), 0)
        CHECK_EQ(t3 in view(6, viewer), 0)
        CHECK_EQ(viewer in viewers(6, ir_mid), 1)
        CHECK_EQ(viewer in oviewers(6, ir_mid), 1)
        CHECK_EQ(viewer in viewers(6, plain_mid), 0)
        CHECK_EQ(viewer in viewers(6, ir_far), 0)

        ir_mid.infra_luminosity = 2
        CHECK_EQ(ir_mid in view(6, viewer), 0)
        CHECK_EQ(viewer in viewers(6, ir_mid), 0)
        ir_mid.infra_luminosity = 3
        CHECK_EQ(ir_mid in view(6, viewer), 1)

        perception_set_wall(3, 1)
        CHECK_EQ(ir_mid in view(6, viewer), 0)
        CHECK_EQ(viewer in viewers(6, ir_mid), 0)
        viewer.sight = SEE_THRU
        CHECK_EQ(ir_mid in view(6, viewer), 1)
        viewer.sight = 0
        perception_set_wall(3, 0)

        viewer.see_infrared = 0
        CHECK_EQ(ir_mid in view(6, viewer), 0)
        viewer.sight = SEE_INFRA
        CHECK_EQ(ir_mid in view(6, viewer), 1)
        CHECK_EQ(viewer in viewers(6, ir_mid), 1)
        viewer.sight = 0
    catch(var/e)
        failure = list(e)
    perception_set_wall(3, 0)
    orig.luminosity = orig_lum
    del ir_diag2
    del ir_diag1
    del ir_far
    del plain_mid
    del ir_mid
    del ir_near
    del ir_same
    del viewer
    if(failure)
        throw failure[1]

/proc/test_perception_invisibility()
    var/turf/t1 = locate(2, 2, 1)
    var/turf/t2 = locate(3, 2, 1)
    var/mob/viewer = new(t1)
    var/obj/target_obj = new(t2)
    var/mob/target_mob = new(t2)
    var/list/failure
    try
        CHECK_EQ(target_obj.invisibility, 0)
        CHECK_EQ(viewer.see_invisible, 0)

        target_obj.invisibility = 10
        target_mob.invisibility = 10

        viewer.see_invisible = 9
        CHECK_EQ(target_obj in view(4, viewer), 0)
        CHECK_EQ(target_obj in oview(4, viewer), 0)
        CHECK_EQ(target_mob in view(4, viewer), 0)
        CHECK_EQ(viewer in viewers(4, target_obj), 0)
        CHECK_EQ(viewer in oviewers(4, target_mob), 0)

        viewer.see_invisible = 10
        CHECK_EQ(target_obj in view(4, viewer), 1)
        CHECK_EQ(target_obj in oview(4, viewer), 1)
        CHECK_EQ(target_mob in view(4, viewer), 1)
        CHECK_EQ(viewer in viewers(4, target_obj), 1)
        CHECK_EQ(viewer in oviewers(4, target_mob), 1)

        viewer.see_invisible = 11
        CHECK_EQ(target_obj in view(4, viewer), 1)
        CHECK_EQ(target_mob in view(4, viewer), 1)
        CHECK_EQ(viewer in viewers(4, target_obj), 1)

        viewer.see_invisible = 0
        target_obj.invisibility = 50
        CHECK_EQ(target_obj in view(4, viewer), 0)
        CHECK_EQ(target_obj in view(4, t1), 1)

        target_obj.invisibility = 101
        viewer.see_invisible = 100
        CHECK_EQ(target_obj in view(4, viewer), 0)
        CHECK_EQ(viewer in viewers(4, target_obj), 0)
        CHECK_EQ(target_obj in view(4, t1), 0)

        viewer.see_invisible = 101
        CHECK_EQ(target_obj in view(4, viewer), 0)
        CHECK_EQ(viewer in viewers(4, target_obj), 0)

        viewer.invisibility = 50
        viewer.see_invisible = 0
        CHECK_EQ(viewer in view(4, viewer), 0)
        CHECK_EQ(viewer in viewers(4, viewer), 0)
        viewer.see_invisible = 50
        CHECK_EQ(viewer in view(4, viewer), 1)
        CHECK_EQ(viewer in viewers(4, viewer), 1)
    catch(var/e)
        failure = list(e)
    del target_mob
    del target_obj
    del viewer
    if(failure)
        throw failure[1]

/proc/test_perception_sight()
    var/turf/t1 = locate(2, 4, 1)
    var/turf/wall_t = locate(3, 4, 1)
    var/turf/t3 = locate(4, 4, 1)
    var/area/orig = t1.loc
    var/orig_lum = orig.luminosity
    var/mob/viewer = new(t1)
    var/obj/target_obj = new(t3)
    var/mob/target_mob = new(t3)
    var/obj/blocker = new(wall_t)
    var/list/failure
    try
        CHECK_EQ(viewer.sight, 0)
        CHECK_EQ(blocker.opacity, 0)

        viewer.sight |= BLIND
        CHECK_EQ(viewer in view(4, viewer), 0)
        CHECK_EQ(t1 in view(4, viewer), 0)
        CHECK_EQ(target_obj in view(4, viewer), 0)
        CHECK_EQ(viewer in viewers(4, target_obj), 0)
        CHECK_EQ(viewer in oviewers(4, target_mob), 0)

        viewer.sight |= SEE_SELF | SEE_OBJS | SEE_THRU
        CHECK_EQ(viewer in view(4, viewer), 0)
        CHECK_EQ(target_obj in view(4, viewer), 0)
        CHECK_EQ(viewer in viewers(4, target_obj), 0)

        viewer.sight &= ~BLIND
        CHECK_EQ(viewer in view(4, viewer), 1)
        CHECK_EQ(target_obj in view(4, viewer), 1)
        viewer.sight = 0

        blocker.opacity = 1
        CHECK_EQ(blocker in view(4, viewer), 1)
        CHECK_EQ(t3 in view(4, viewer), 0)
        CHECK_EQ(target_obj in view(4, viewer), 0)
        CHECK_EQ(viewer in viewers(4, target_obj), 0)
        blocker.opacity = 0
        CHECK_EQ(target_obj in view(4, viewer), 1)
        CHECK_EQ(viewer in viewers(4, target_obj), 1)

        perception_set_wall(3, 1)
        CHECK_EQ(t3 in view(4, viewer), 0)
        CHECK_EQ(target_obj in view(4, viewer), 0)
        CHECK_EQ(target_mob in view(4, viewer), 0)
        CHECK_EQ(viewer in viewers(4, target_obj), 0)
        CHECK_EQ(viewer in viewers(4, target_mob), 0)
        CHECK_EQ(viewer in viewers(4, t3), 0)

        viewer.sight = SEE_THRU
        CHECK_EQ(t3 in view(4, viewer), 1)
        CHECK_EQ(target_obj in view(4, viewer), 1)
        CHECK_EQ(target_mob in view(4, viewer), 1)

        viewer.sight = SEE_OBJS
        CHECK_EQ(viewer in viewers(4, target_obj), 1)
        CHECK_EQ(viewer in viewers(4, target_mob), 0)
        CHECK_EQ(viewer in viewers(4, t3), 0)

        viewer.sight = SEE_MOBS
        CHECK_EQ(viewer in viewers(4, target_obj), 0)
        CHECK_EQ(viewer in viewers(4, target_mob), 1)
        CHECK_EQ(viewer in viewers(4, t3), 0)

        viewer.sight = SEE_TURFS
        CHECK_EQ(viewer in viewers(4, target_obj), 0)
        CHECK_EQ(viewer in viewers(4, target_mob), 0)
        CHECK_EQ(viewer in viewers(4, t3), 1)

        orig.luminosity = 0
        viewer.see_in_dark = 0
        viewer.sight = SEE_THRU
        CHECK_EQ(t3 in view(4, viewer), 0)
        CHECK_EQ(target_obj in view(4, viewer), 0)
        viewer.sight = SEE_SELF
        CHECK_EQ(viewer in viewers(4, viewer), 1)
        CHECK_EQ(viewer in viewers(4, target_obj), 0)
        orig.luminosity = orig_lum
        perception_set_wall(3, 0)

        target_obj.invisibility = 50
        target_mob.invisibility = 50
        t3.invisibility = 50
        viewer.see_invisible = 0
        viewer.sight = 0
        CHECK_EQ(target_obj in view(4, viewer), 0)
        CHECK_EQ(target_mob in view(4, viewer), 0)
        CHECK_EQ(t3 in view(4, viewer), 0)

        viewer.sight = SEE_OBJS
        CHECK_EQ(target_obj in view(4, viewer), 1)
        CHECK_EQ(target_mob in view(4, viewer), 0)
        CHECK_EQ(t3 in view(4, viewer), 0)
        CHECK_EQ(viewer in viewers(4, target_obj), 1)

        viewer.sight = SEE_MOBS
        CHECK_EQ(target_obj in view(4, viewer), 0)
        CHECK_EQ(target_mob in view(4, viewer), 1)
        CHECK_EQ(t3 in view(4, viewer), 0)
        CHECK_EQ(viewer in viewers(4, target_mob), 1)

        viewer.sight = SEE_TURFS
        CHECK_EQ(target_obj in view(4, viewer), 0)
        CHECK_EQ(target_mob in view(4, viewer), 0)
        CHECK_EQ(t3 in view(4, viewer), 1)
        CHECK_EQ(viewer in viewers(4, t3), 1)

        viewer.invisibility = 50
        viewer.sight = 0
        CHECK_EQ(viewer in view(4, viewer), 0)
        viewer.sight = SEE_SELF
        CHECK_EQ(viewer in view(4, viewer), 1)
    catch(var/e)
        failure = list(e)
    t3.invisibility = 0
    perception_set_wall(3, 0)
    orig.luminosity = orig_lum
    del blocker
    del target_mob
    del target_obj
    del viewer
    if(failure)
        throw failure[1]

/proc/perception_view_with_usr(mob/actor)
    usr = actor
    return list("v" = view(1), "ov" = oview(1), "vs" = viewers(1), "ovs" = oviewers(1))

/proc/test_perception_view_queries()
    var/turf/c = locate(5, 4, 1)
    var/mob/m = new(c)
    var/obj/held = new(m)
    var/obj/floor_obj = new(c)
    var/mob/inside = new(m)
    var/mob/east1 = new(locate(6, 4, 1))
    var/obj/east2 = new(locate(7, 4, 1))
    var/obj/north2 = new(locate(5, 6, 1))
    var/list/failure
    try
        CHECK_EQ(m in view(0, m), 1)
        CHECK_EQ(held in view(0, m), 1)
        CHECK_EQ(c in view(0, m), 1)
        CHECK_EQ(floor_obj in view(0, m), 1)
        CHECK_EQ(east1 in view(0, m), 0)

        CHECK_EQ(m in oview(0, m), 0)
        CHECK_EQ(held in oview(0, m), 0)
        CHECK_EQ(c in oview(0, m), 1)
        CHECK_EQ(floor_obj in oview(0, m), 1)

        CHECK_EQ(east1 in view(1, m), 1)
        CHECK_EQ(east1 in view(m, 1), 1)
        CHECK_EQ(east2 in view(m, 1), 0)

        CHECK_EQ(east2 in view("5x3", m), 1)
        CHECK_EQ(north2 in view("5x3", m), 0)

        CHECK_EQ(m in viewers(1, m), 1)
        CHECK_EQ(inside in viewers(1, m), 0)
        CHECK_EQ(east1 in viewers(1, m), 1)
        CHECK_EQ(m in oviewers(1, m), 0)
        CHECK_EQ(inside in oviewers(1, m), 0)
        CHECK_EQ(east1 in oviewers(1, m), 1)

        var/list/res = perception_view_with_usr(m)
        CHECK_EQ(m in res["v"], 1)
        CHECK_EQ(east1 in res["v"], 1)
        CHECK_EQ(east2 in res["v"], 0)
        CHECK_EQ(m in res["ov"], 0)
        CHECK_EQ(east1 in res["ov"], 1)
        CHECK_EQ(m in res["vs"], 1)
        CHECK_EQ(east1 in res["vs"], 1)
        CHECK_EQ(m in res["ovs"], 0)
        CHECK_EQ(east1 in res["ovs"], 1)
        CHECK_EQ(usr, null)
    catch(var/e)
        failure = list(e)
    del north2
    del east2
    del east1
    del inside
    del floor_obj
    del held
    del m
    if(failure)
        throw failure[1]

/obj/perception_verb_host
    verb/defaults_check(a = 10 as num, b = "def" as text, mob/target = null as null|mob in view(), mode = "on" as null|anything in list("on", "off"))
        set hidden = 1
        return list("a" = a, "b" = b, "target" = target, "mode" = mode, "len" = args.len, "extra" = args.len >= 5 ? args[5] : null)

    verb/variadic_sum()
        set hidden = 1
        var/total = 0
        for(var/v in args)
            total += v
        return list("len" = args.len, "total" = total)

    verb/mutate_arg(n = 1 as num)
        set hidden = 1
        args[1] = n + 5
        return list("n" = n, "a1" = args[1])

    verb/read_ctx()
        set hidden = 1
        return list("src" = src, "usr" = usr)

    verb/no_return()
        set hidden = 1
        name = "called"

    verb/dot_fallthrough(x = 4 as num)
        set hidden = 1
        . = x * 3

    verb/dot_bare_return(x = 4 as num)
        set hidden = 1
        . = x + 2
        return
        . = 999

    verb/dot_override(x = 4 as num)
        set hidden = 1
        . = 100
        return x * 5

/obj/perception_verb_host/sub
    mutate_arg(n = 1 as num)
        args[1] = n * 2
        var/list/parent_res = ..()
        parent_res["child_n"] = n
        return parent_res

    read_ctx()
        . = ..()
        .["sub"] = 1

    dot_fallthrough(x = 4 as num)
        . = ..()
        . += 1

/mob/perception_verb_mob
    verb/mob_ctx(mob/swap = null as null|mob)
        set hidden = 1
        var/before = usr
        if(swap)
            usr = swap
        return list("src" = src, "before" = before, "after" = usr)

/proc/perception_call_verb_as(mob/actor, mob/perception_verb_mob/target, mob/other)
    usr = actor
    var/list/res = target.mob_ctx(other)
    res["caller_after"] = usr
    return res

/proc/perception_call_obj_verb_as(mob/actor, obj/perception_verb_host/target)
    usr = actor
    return target.read_ctx()

/proc/test_perception_verb_arguments()
    var/obj/perception_verb_host/o = new(locate(2, 2, 1))
    var/obj/perception_verb_host/sub/s = new(locate(3, 2, 1))
    var/mob/m = new(locate(4, 2, 1))
    var/list/failure
    try
        var/list/r1 = o.defaults_check()
        CHECK_EQ(r1["a"], 10)
        CHECK_EQ(r1["b"], "def")
        CHECK_EQ(r1["target"], null)
        CHECK_EQ(r1["mode"], "on")
        CHECK_EQ(r1["len"], 4)

        var/list/r2 = o.defaults_check(null, "set", m, "off", "tail")
        CHECK_EQ(r2["a"], 10)
        CHECK_EQ(r2["b"], "set")
        CHECK_EQ(r2["target"], m)
        CHECK_EQ(r2["mode"], "off")
        CHECK_EQ(r2["len"], 5)
        CHECK_EQ(r2["extra"], "tail")

        var/list/r3 = o.defaults_check(mode = "off", a = 7)
        CHECK_EQ(r3["a"], 7)
        CHECK_EQ(r3["b"], "def")
        CHECK_EQ(r3["mode"], "off")

        var/list/r4 = o.defaults_check(arglist(list(3, "arg", m, "custom")))
        CHECK_EQ(r4["a"], 3)
        CHECK_EQ(r4["b"], "arg")
        CHECK_EQ(r4["target"], m)
        CHECK_EQ(r4["mode"], "custom")

        var/list/v0 = o.variadic_sum()
        CHECK_EQ(v0["len"], 0)
        CHECK_EQ(v0["total"], 0)
        var/list/v4 = o.variadic_sum(2, 4, 6, 8)
        CHECK_EQ(v4["len"], 4)
        CHECK_EQ(v4["total"], 20)

        var/list/m1 = o.mutate_arg(4)
        CHECK_EQ(m1["n"], 9)
        CHECK_EQ(m1["a1"], 9)
        var/list/m2 = s.mutate_arg(3)
        CHECK_EQ(m2["child_n"], 6)
        CHECK_EQ(m2["n"], 11)
        CHECK_EQ(m2["a1"], 11)
    catch(var/e)
        failure = list(e)
    del m
    del s
    del o
    if(failure)
        throw failure[1]

/proc/test_perception_verb_context()
    var/obj/perception_verb_host/o = new(locate(2, 2, 1))
    var/obj/perception_verb_host/sub/s = new(locate(3, 2, 1))
    var/mob/perception_verb_mob/m1 = new(locate(4, 2, 1))
    var/mob/perception_verb_mob/m2 = new(locate(5, 2, 1))
    var/area/perception_dark/a = new
    var/obj/holder = new
    var/turf/tile = locate(6, 2, 1)
    var/list/failure
    try
        var/list/ro = o.read_ctx()
        CHECK_EQ(ro["src"], o)
        CHECK_EQ(ro["usr"], null)

        var/list/rs = s.read_ctx()
        CHECK_EQ(rs["src"], s)
        CHECK_EQ(rs["usr"], null)
        CHECK_EQ(rs["sub"], 1)

        var/list/rm = m1.mob_ctx()
        CHECK_EQ(rm["src"], m1)
        CHECK_EQ(rm["before"], null)
        CHECK_EQ(rm["after"], null)

        var/list/ra = a.area_ctx()
        CHECK_EQ(ra["src"], a)
        CHECK_EQ(ra["usr"], null)

        var/list/ri = perception_call_obj_verb_as(m1, o)
        CHECK_EQ(ri["src"], o)
        CHECK_EQ(ri["usr"], m1)

        var/list/rmut = perception_call_verb_as(m1, m2, m2)
        CHECK_EQ(rmut["src"], m2)
        CHECK_EQ(rmut["before"], m1)
        CHECK_EQ(rmut["after"], m2)
        CHECK_EQ(rmut["caller_after"], m1)
        CHECK_EQ(usr, null)

        new /obj/perception_verb_host/verb/read_ctx(holder, "CopiedCtx", "Copied desc")
        CHECK_EQ(holder.verbs.len, 1)
        var/list/rdyn = call(holder, holder.verbs[1])()
        CHECK_EQ(rdyn["src"], holder)
        CHECK_EQ(rdyn["usr"], null)

        tile.verbs += /obj/perception_verb_host/verb/read_ctx
        CHECK_EQ(/obj/perception_verb_host/verb/read_ctx in tile.verbs, 1)
        var/list/rturf = call(tile, /obj/perception_verb_host/verb/read_ctx)()
        CHECK_EQ(rturf["src"], tile)
        CHECK_EQ(rturf["usr"], null)
        tile.verbs -= /obj/perception_verb_host/verb/read_ctx
        CHECK_EQ(/obj/perception_verb_host/verb/read_ctx in tile.verbs, 0)
    catch(var/e)
        failure = list(e)
    tile.verbs -= /obj/perception_verb_host/verb/read_ctx
    del holder
    del a
    del m2
    del m1
    del s
    del o
    if(failure)
        throw failure[1]

/proc/test_perception_verb_return()
    var/obj/perception_verb_host/o = new
    var/obj/perception_verb_host/sub/s = new
    var/list/failure
    try
        CHECK_EQ(o.no_return(), null)
        CHECK_EQ(o.name, "called")
        CHECK_EQ(o.dot_fallthrough(), 12)
        CHECK_EQ(o.dot_fallthrough(5), 15)
        CHECK_EQ(o.dot_bare_return(), 6)
        CHECK_EQ(o.dot_bare_return(7), 9)
        CHECK_EQ(o.dot_override(6), 30)
        CHECK_EQ(s.dot_fallthrough(5), 16)
    catch(var/e)
        failure = list(e)
    del s
    del o
    if(failure)
        throw failure[1]

/proc/test_perception_icon_macro()
    var/icon/ic = icon()
    var/obj/with_icon = new
    var/obj/without_icon = new
    var/list/failure
    try
        var/s_icon = "\icon[ic]"
        CHECK_EQ(findtextEx(s_icon, "<IMG CLASS=icon SRC=\[0x"), 1)
        CHECK_EQ(copytext(s_icon, -2), "]>")
        CHECK_EQ(findtextEx(s_icon, "ICONSTATE"), 0)
        CHECK_EQ(s_icon == "<IMG CLASS=icon SRC=\[0x0]>", 0)
        var/prefix = copytext(s_icon, 1, length(s_icon))

        with_icon.icon = ic
        CHECK_EQ("\icon[with_icon]", s_icon)

        with_icon.icon_state = "glow"
        CHECK_EQ("\icon[with_icon]", "[prefix] ICONSTATE='glow'>")
        CHECK_EQ("pre \icon[with_icon] post", "pre [prefix] ICONSTATE='glow'> post")

        with_icon.icon_state = "a'b\"c<d>&e"
        CHECK_EQ("\icon[with_icon]", "[prefix] ICONSTATE='a&#39;b&#34;c&lt;d&gt;&amp;e'>")

        var/image/img = image(ic, with_icon, "img_state")
        CHECK_EQ("\icon[img]", "[prefix] ICONSTATE='img_state'>")

        var/mutable_appearance/ma = new
        ma.icon = ic
        ma.icon_state = "ma_state"
        CHECK_EQ("\icon[ma]", "[prefix] ICONSTATE='ma_state'>")

        CHECK_EQ("\icon[null]", "<IMG CLASS=icon SRC=\[0x0]>")
        CHECK_EQ("\icon[42]", "<IMG CLASS=icon SRC=\[0x0]>")
        CHECK_EQ("\icon[without_icon]", "<IMG CLASS=icon SRC=\[0x0]>")
        CHECK_EQ("\icon["abc"]", "<IMG CLASS=icon SRC=\[0x0] ICONSTATE='abc'>")
    catch(var/e)
        failure = list(e)
    del without_icon
    del with_icon
    if(failure)
        throw failure[1]
