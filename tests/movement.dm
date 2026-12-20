/proc/register_movement()
    test("movement/pixel/alignment", /proc/test_pixel_alignment, 2980476)
    test("movement/pixel/alignment_accum", /proc/test_pixel_alignment_accum, 2980476)
    test("movement/area/exit", /proc/test_movement_area_exit, 2988798)
    test("movement/bounds/contains", /proc/test_movement_bounds_contains)
    test("movement/path/diagonal", /proc/test_movement_path_diagonal, 2985650)
    test("movement/path/obstacle", /proc/test_movement_path_obstacle)
#if DM_BUILD >= 1648
    test("movement/vector/direction", /proc/test_movement_vector_direction, list(2967401, 2958016))
    test("movement/vector/step_direction", /proc/test_movement_vector_step_direction, 2958016)
    test("movement/vector/walk_direction", /proc/test_movement_vector_walk_direction, 2967401)
    test("movement/pixloc/bounds", /proc/test_movement_pixloc_bounds, 2957976)
    test("movement/pixloc/assign", /proc/test_movement_pixloc_assign, 2959655)
    test("movement/pixloc/normalize", /proc/test_movement_pixloc_normalize, 2969753)
    test("math/lerp/pixloc", /proc/test_math_lerp_pixloc)
#else
    unsupported("movement/vector/direction", "requires 516", list(2967401, 2958016))
    unsupported("movement/vector/step_direction", "requires 516", 2958016)
    unsupported("movement/vector/walk_direction", "requires 516", 2967401)
    unsupported("movement/pixloc/bounds", "requires 516", 2957976)
    unsupported("movement/pixloc/assign", "requires 516", 2959655)
    unsupported("movement/pixloc/normalize", "requires 516", 2969753)
    unsupported("math/lerp/pixloc", "requires 516")
#endif
#if DM_BUILD >= 1681
    test("movement/pixloc/copy", /proc/test_movement_pixloc_copy, 2986367)
#elif DM_BUILD >= 1648
    skip("movement/pixloc/copy", "unsafe copy before 516.1681", 2986367)
#else
    unsupported("movement/pixloc/copy", "requires 516", 2986367)
#endif
#if DM_BUILD >= 1679
    test("movement/turf/replace", /proc/test_movement_turf_replace, list(2985920, 2985705))
#elif DM_BUILD >= 1648
    skip("movement/turf/replace", "unsafe turf remap before 516.1679", list(2985920, 2985705))
#else
    unsupported("movement/turf/replace", "requires 516", list(2985920, 2985705))
#endif
#if DM_BUILD >= 1687
    test("movement/area/delete", /proc/test_movement_area_delete, 2990005)
#else
    skip("movement/area/delete", "null area before 516.1687", 2990005)
#endif
    test("movement/area/exit_turf", /proc/test_movement_area_exit_turf, 2988798)

/world
    maxx = 10
    maxy = 8
    maxz = 1

/area/gate
    var/exits = 0

    Uncross(atom/movable/mover)
        exits++
        return 1

/proc/test_movement_area_exit()
    var/area/gate/start = new
    var/area/end = new
    var/obj/mover = new(start)
    CHECK_EQ(mover.Move(end), 1)
    CHECK_EQ(mover.loc, end)
    CHECK_EQ(start.exits, 1)
    del mover
    del start
    del end

/proc/test_movement_area_exit_turf()
    var/turf/t1 = locate(7, 6, 1)
    var/turf/t2 = locate(8, 6, 1)
    var/area/orig1 = t1.loc
    var/area/orig2 = t2.loc
    var/area/gate/area_a = new
    var/area/gate/area_b = new
    var/area/room = new
    var/obj/mover = new
    try
        area_a.contents += t1
        area_b.contents += t2
        mover.loc = t1
        CHECK_EQ(!!mover.Move(t2), 1)
        CHECK_EQ(mover.loc, t2)
        CHECK_EQ(area_a.exits, 1)
        CHECK_EQ(area_b.exits, 0)
        var/a_after_first = area_a.exits
        CHECK_EQ(!!mover.Move(room), 1)
        CHECK_EQ(mover.loc, room)
        CHECK_EQ(area_b.exits, 1)
        CHECK_EQ(area_a.exits, a_after_first)
    catch(var/e)
        orig1.contents += t1
        orig2.contents += t2
        del mover
        del area_a
        del area_b
        del room
        throw e
    orig1.contents += t1
    orig2.contents += t2
    del mover
    del area_a
    del area_b
    del room

/proc/test_movement_bounds_contains()
    var/turf/start = locate(2, 2, 1)
    var/turf/next = locate(3, 2, 1)
    var/obj/o = new(start)
    o.bound_width = 48
    CHECK_EQ(o in start, 1)
    CHECK_EQ(next in o.locs, 1)
    CHECK_EQ(o in next, 1)
    del o

/proc/test_movement_path_diagonal()
    var/obj/mover = new(locate(1, 1, 1))
    var/turf/goal = locate(9, 8, 1)
    var/list/path = get_steps_to(mover, goal)
    CHECK_EQ(length(path) > 0, 1)
    for(var/dir in path)
        CHECK_EQ(step(mover, dir), 1)
    CHECK_EQ(mover.loc == goal, 1)
    del mover

/proc/test_movement_path_obstacle()
    var/obj/mover = new(locate(1, 1, 1))
    var/obj/block = new(locate(2, 1, 1))
    block.density = 1
    mover.density = 1
    var/turf/goal = locate(4, 1, 1)
    for(var/i = 1 to 8)
        if(mover.loc == goal)
            break
        step_to(mover, goal)
        CHECK_EQ(mover.loc == block.loc, 0)
    CHECK_EQ(mover.loc == goal, 1)
    del mover
    del block

#if DM_BUILD >= 1648
/proc/test_movement_vector_direction()
    var/obj/o = new(locate(2, 2, 1))
    for(var/i = 1 to 6)
        o.Move(vector(7, 7))
        CHECK_EQ(o.dir, NORTHEAST)
    CHECK_EQ(o.x, 3)
    CHECK_EQ(o.y, 3)
    del o

/proc/test_movement_pixloc_bounds()
    var/obj/o = new(locate(3, 3, 1))
    o.bound_x = 8
    o.bound_y = 4
    var/pixloc/base = o.pixloc
    var/pixloc/corner = bound_pixloc(o, SOUTHWEST)
    CHECK_EQ(base.step_x, corner.step_x)
    CHECK_EQ(base.step_y, corner.step_y)
    del o

/proc/test_movement_pixloc_assign()
    var/obj/o = new(locate(3, 3, 1))
    o.bound_x = 8
    o.bound_y = 4
    var/pixloc/corner = bound_pixloc(o, SOUTHWEST)
    o.loc = corner + vector(2, 3)
    CHECK_EQ(o.step_x, 2)
    CHECK_EQ(o.step_y, 3)
    del o

/proc/test_movement_pixloc_normalize()
    var/obj/o = new(locate(1, 1, 1))
    o.step_x = 16
    o.step_y = 16
    var/pixloc/p = bound_pixloc(o, NORTHWEST)
    CHECK_EQ(p.loc == locate(1, 2, 1), 1)
    CHECK_EQ(p.y, 49)
    CHECK_EQ(p.step_y, 16)
    del o

/proc/test_math_lerp_pixloc()
    var/pixloc/a = pixloc(1, 1, 1)
    var/pixloc/b = pixloc(3, 5, 1)
    var/pixloc/mid = lerp(a, b, 0.5)
    CHECK_EQ(mid.x, 2)
    CHECK_EQ(mid.y, 3)
    CHECK_EQ(mid.z, 1)
#endif

#if DM_BUILD >= 1681
/proc/test_movement_pixloc_copy()
    var/pixloc/p = pixloc(locate(2, 2, 1), 3, 4)
    var/pixloc/q = p.Copy()
    CHECK_EQ(q.loc, p.loc)
    q.step_x++
    CHECK_EQ(q.step_x, 4)
    CHECK_EQ(p.step_x, 3)
#endif

#if DM_BUILD >= 1679
/proc/test_movement_turf_replace()
    var/turf/original = locate(7, 7, 1)
    var/list/regular = list()
    var/alist/keyed = alist()
    regular[original] = "first"
    keyed[original] = "second"
    var/obj/holder = new
    holder.vis_contents += original
    var/image/picture = new
    picture.vis_contents += original
    var/turf/replacement = new /turf/changed(original)
    CHECK_EQ(regular[replacement], "first")
    CHECK_EQ(keyed[replacement], "second")
    CHECK_EQ(replacement in holder.vis_contents, 1)
    CHECK_EQ(replacement in picture.vis_contents, 1)
    del holder
    new /turf(replacement)

/turf/changed
#endif

#if DM_BUILD >= 1687
/proc/test_movement_area_delete()
    var/turf/tile = locate(1, 1, 1)
    var/area/old = tile.loc
    old.icon_state = "old"
    del old
    var/area/current = tile.loc
    CHECK_EQ(istype(current, world.area), 1)
    CHECK_EQ(current.icon_state == "old", 0)
#endif

/proc/test_pixel_alignment()
    var/obj/a = new(locate(4, 4, 1))
    var/obj/b = new
    a.step_x = 0.5
    a.step_y = 0.5
    try
        var/offset = 0.5
        for(var/i = 1 to 16)
            b.loc = locate(a.x + 1, a.y + 1, 1)
            b.step_x = a.step_x - world.icon_size
            b.step_y = a.step_y - world.icon_size
            var/d = i <= 8 ? 4.125 : -4.125
            offset += d
            a.Move(a.loc, 0, a.step_x + d, a.step_y + d)
            b.Move(b.loc, 0, b.step_x + d, b.step_y + d)
            CHECK_EQ((a.x - 4) * world.icon_size + a.step_x, offset)
            CHECK_EQ((a.y - 4) * world.icon_size + a.step_y, offset)
            CHECK_EQ((b.x - 4) * world.icon_size + b.step_x, offset)
            CHECK_EQ((b.y - 4) * world.icon_size + b.step_y, offset)
    catch(var/e)
        del a
        del b
        throw e
    del a
    del b
/proc/test_pixel_alignment_accum()
    var/obj/a = new(locate(5, 5, 1))
    var/obj/b = new(locate(6, 6, 1))
    a.step_x = 0.5
    a.step_y = 0.5
    b.step_x = 0.5 - world.icon_size
    b.step_y = 0.5 - world.icon_size
    try
        var/offset = 0.5
        for(var/i = 1 to 16)
            var/d = i <= 8 ? 4.125 : -4.125
            offset += d
            a.Move(a.loc, 0, a.step_x + d, a.step_y + d)
            b.Move(b.loc, 0, b.step_x + d, b.step_y + d)
            CHECK_EQ((a.x - 5) * world.icon_size + a.step_x, offset)
            CHECK_EQ((a.y - 5) * world.icon_size + a.step_y, offset)
            CHECK_EQ((b.x - 5) * world.icon_size + b.step_x, offset)
            CHECK_EQ((b.y - 5) * world.icon_size + b.step_y, offset)
        for(var/i = 1 to 16)
            var/d = i <= 8 ? -4.125 : 4.125
            offset += d
            a.Move(a.loc, 0, a.step_x + d, a.step_y + d)
            b.Move(b.loc, 0, b.step_x + d, b.step_y + d)
            CHECK_EQ((a.x - 5) * world.icon_size + a.step_x, offset)
            CHECK_EQ((a.y - 5) * world.icon_size + a.step_y, offset)
            CHECK_EQ((b.x - 5) * world.icon_size + b.step_x, offset)
            CHECK_EQ((b.y - 5) * world.icon_size + b.step_y, offset)
    catch(var/e)
        del a
        del b
        throw e
    del a
    del b

#if DM_BUILD >= 1648
/proc/test_movement_vector_step_direction()
    var/obj/o = new(locate(2, 2, 1))
    o.step_x = 20
    o.step_y = 4
    o.dir = SOUTH
    try
        for(var/i = 1 to 6)
            step(o, vector(8, 8))
            CHECK_EQ(o.dir, NORTHEAST)
        CHECK_EQ(o.x, 4)
        CHECK_EQ(o.y, 3)
        CHECK_EQ(o.step_x, 4)
        CHECK_EQ(o.step_y, 20)
    catch(var/e)
        del o
        throw e
    del o

/obj/vector_walker
    var/list/dirs
    var/moves = 0

    Move()
        . = ..()
        if(.)
            moves++
            dirs += dir
            if(x >= 4 && y >= 4)
                walk(src, 0)

/proc/test_movement_vector_walk_direction()
    var/obj/vector_walker/o = new(locate(2, 2, 1))
    o.dirs = list()
    o.dir = SOUTH
    try
        walk(o, vector(10, 10), 1)
        var/ticks = 0
        while(ticks < 30 && !(o.x >= 4 && o.y >= 4))
            sleep(1)
            ticks++
        walk(o, 0)
        CHECK_EQ(o.moves >= 4, 1)
        CHECK_EQ(o.x >= 4 && o.y >= 4, 1)
        var/bad_dirs = 0
        for(var/d in o.dirs)
            if(d != NORTHEAST)
                bad_dirs++
        CHECK_EQ(bad_dirs, 0)
    catch(var/e)
        walk(o, 0)
        del o
        throw e
    del o
#endif
