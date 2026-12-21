/proc/register_maps_wave5_b()
#if DM_BUILD >= 1648
    test("movement/pixloc/move_vector_bounds", /proc/test_mw5b_pixloc_move_vector_bounds, 2959655)
    test("movement/pixloc/assign_and_new_bounds", /proc/test_mw5b_pixloc_assign_and_new_bounds, 2957976)
#else
    unsupported("movement/pixloc/move_vector_bounds", "requires 516", 2959655)
    unsupported("movement/pixloc/assign_and_new_bounds", "requires 516", 2957976)
#endif
    test("movement/path/occupied_then_empty", /proc/test_mw5b_occupied_then_empty, 2804579)
    test("perception/light/opaque_luminous_turf", /proc/test_mw5b_opaque_luminous_turf, 100277)
    test("perception/view/typed_boundary_four", /proc/test_mw5b_typed_boundary_four, 1279099)

/area/mw5b_dark
    luminosity = 0

/obj/mw5b_view_mark

/obj/mw5b_offset_box
    bound_x = 6
    bound_y = 4
    bound_width = 16
    bound_height = 16

/obj/mw5b_path_mover
    density = 1
    var/list/bumps

    Bump(atom/obstacle)
        if(bumps)
            bumps += obstacle
        ..()

#if DM_BUILD >= 1648
/proc/test_mw5b_pixloc_move_vector_bounds()
    var/obj/mw5b_offset_box/a = new(locate(3, 3, 1))
    var/obj/mw5b_offset_box/b = new(locate(3, 3, 1))
    var/obj/mw5b_offset_box/c = new(locate(3, 3, 1))
    try
        a.step_x = 5
        a.step_y = 7
        b.step_x = 5
        b.step_y = 7
        c.step_x = 5
        c.step_y = 7
        var/pixloc/start_p = a.pixloc
        var/pixloc/bound_p = bound_pixloc(c, SOUTHWEST)
        var/vector/delta = vector(14, 11)
        CHECK_EQ(!!a.Move(start_p + delta), 1)
        CHECK_EQ(!!b.Move(b.loc, 0, b.step_x + 14, b.step_y + 11), 1)
        CHECK_EQ(!!c.Move(bound_p + delta), 1)
        var/ax = (a.x - 1) * world.icon_size + a.step_x
        var/ay = (a.y - 1) * world.icon_size + a.step_y
        var/bx = (b.x - 1) * world.icon_size + b.step_x
        var/by = (b.y - 1) * world.icon_size + b.step_y
        var/cx = (c.x - 1) * world.icon_size + c.step_x
        var/cy = (c.y - 1) * world.icon_size + c.step_y
        CHECK_EQ(bx, 83)
        CHECK_EQ(by, 82)
        CHECK_EQ(ax, bx)
        CHECK_EQ(ay, by)
        CHECK_EQ(cx, bx)
        CHECK_EQ(cy, by)
    catch(var/e)
        del a
        del b
        del c
        throw e
    del a
    del b
    del c

/proc/test_mw5b_pixloc_assign_and_new_bounds()
    var/obj/mw5b_offset_box/src_o = new(locate(4, 4, 1))
    var/obj/dst_o = new(locate(2, 2, 1))
    var/obj/mw5b_offset_box/born
    try
        src_o.step_x = 10
        src_o.step_y = 12
        var/pixloc/src_p = src_o.pixloc
        dst_o.pixloc = src_p
        var/src_sw_x = (src_o.x - 1) * world.icon_size + src_o.step_x + src_o.bound_x
        var/src_sw_y = (src_o.y - 1) * world.icon_size + src_o.step_y + src_o.bound_y
        var/dst_sw_x = (dst_o.x - 1) * world.icon_size + dst_o.step_x + dst_o.bound_x
        var/dst_sw_y = (dst_o.y - 1) * world.icon_size + dst_o.step_y + dst_o.bound_y
        CHECK_EQ(src_sw_x, 112)
        CHECK_EQ(src_sw_y, 112)
        CHECK_EQ(dst_sw_x, src_sw_x)
        CHECK_EQ(dst_sw_y, src_sw_y)

        born = new /obj/mw5b_offset_box(src_p)
        var/born_sw_x = (born.x - 1) * world.icon_size + born.step_x + born.bound_x
        var/born_sw_y = (born.y - 1) * world.icon_size + born.step_y + born.bound_y
        CHECK_EQ(born_sw_x, src_sw_x)
        CHECK_EQ(born_sw_y, src_sw_y)
    catch(var/e)
        del born
        del src_o
        del dst_o
        throw e
    del born
    del src_o
    del dst_o
#endif

/proc/test_mw5b_occupied_then_empty()
    var/turf/start = locate(2, 4, 1)
    var/turf/goal_t = locate(6, 4, 1)
    var/turf/wall_t = locate(4, 4, 1)
    var/obj/wall = new(wall_t)
    wall.density = 1
    var/obj/occ = new(null)
    occ.density = 0
    var/obj/mw5b_path_mover/m = new(start)
    try
        // Repeat all four phases from reset start for both step_to and walk_to:
        // 1) empty goal turf, 2) occupied goal targeted as turf,
        // 3) occupied goal targeted by occupant, 4) empty goal turf again.
        for(var/mode in list("step", "walk"))
            for(var/phase in 1 to 4)
                m.loc = start
                m.bumps = list()
                var/atom/trg = goal_t
                if(phase == 1 || phase == 4)
                    occ.loc = null
                    trg = goal_t
                else if(phase == 2)
                    occ.loc = goal_t
                    trg = goal_t
                else
                    occ.loc = goal_t
                    trg = occ
                var/hit_wall = 0
                if(mode == "step")
                    for(var/i in 1 to 12)
                        if(m.loc == goal_t)
                            break
                        step_to(m, trg, 0)
                        if(m.loc == wall_t)
                            hit_wall = 1
                else
                    walk_to(m, trg, 0, 1)
                    var/ticks = 0
                    while(ticks < 16 && m.loc != goal_t)
                        sleep(1)
                        ticks++
                        if(m.loc == wall_t)
                            hit_wall = 1
                    walk(m, 0)
                CHECK_EQ(m.loc, goal_t)
                CHECK_EQ(hit_wall, 0)
                CHECK_EQ(m.bumps.len, 0)
    catch(var/e)
        walk(m, 0)
        del wall
        del occ
        del m
        throw e
    del wall
    del occ
    del m

/proc/test_mw5b_opaque_luminous_turf()
    var/list/saved_areas = list()
    var/list/region = block(locate(2, 2, 1), locate(7, 6, 1))
    var/area/mw5b_dark/dark = new
    var/turf/lamp_t = locate(4, 4, 1)
    var/turf/target_t = locate(5, 4, 1)
    var/orig_op = lamp_t.opacity
    var/orig_lum = lamp_t.luminosity
    var/mob/viewer = new(locate(6, 4, 1))
    viewer.see_in_dark = 0
    var/obj/mw5b_view_mark/mark = new(target_t)
    try
        for(var/turf/t in region)
            saved_areas[t] = t.loc
            dark.contents += t
        // Opaque luminous tile with adjacent target on viewer's side
        lamp_t.opacity = 1
        lamp_t.luminosity = 3
        CHECK_EQ(mark in view(5, viewer), 1)
        viewer.loc = locate(5, 5, 1)
        CHECK_EQ(mark in view(5, viewer), 1)

        // Turning lamp off hides target in dark area
        lamp_t.luminosity = 0
        CHECK_EQ(mark in view(5, viewer), 0)

        // Restoring lamp restores visibility
        lamp_t.luminosity = 3
        CHECK_EQ(mark in view(5, viewer), 1)

        // Transparent source control
        lamp_t.opacity = 0
        CHECK_EQ(mark in view(5, viewer), 1)
    catch(var/e)
        lamp_t.opacity = orig_op
        lamp_t.luminosity = orig_lum
        for(var/turf/t in saved_areas)
            var/area/orig_a = saved_areas[t]
            orig_a.contents += t
        del mark
        del viewer
        del dark
        throw e
    lamp_t.opacity = orig_op
    lamp_t.luminosity = orig_lum
    for(var/turf/t in saved_areas)
        var/area/orig_a = saved_areas[t]
        orig_a.contents += t
    del mark
    del viewer
    del dark

/proc/test_mw5b_typed_boundary_four()
    var/turf/origin = locate(2, 4, 1)
    var/turf/at_four = locate(6, 4, 1)
    var/turf/at_five = locate(7, 4, 1)
    var/obj/center = new(origin)
    var/obj/mw5b_view_mark/in_b = new(at_four)
    var/obj/mw5b_view_mark/out_b = new(at_five)
    try
        var/list/from_loc = list()
        for(var/obj/mw5b_view_mark/x in view(4, center.loc))
            from_loc += x
        var/list/from_obj = list()
        for(var/obj/mw5b_view_mark/x in view(4, center))
            from_obj += x
        CHECK_EQ(in_b in from_loc, 1)
        CHECK_EQ(out_b in from_loc, 0)
        CHECK_EQ(in_b in from_obj, 1)
        CHECK_EQ(out_b in from_obj, 0)
        CHECK_EQ(from_loc.len, from_obj.len)
    catch(var/e)
        del in_b
        del out_b
        del center
        throw e
    del in_b
    del out_b
    del center
