#include "maps_wave4.dm"

/proc/register_spatial()
    register_maps_wave4()
    test("movement/grid/edges", /proc/check_movement_grid_edges)
    test("movement/grid/regions", /proc/check_movement_grid_regions)
    test("movement/grid/visibility", /proc/check_movement_grid_visibility)
    test("movement/grid/steps", /proc/check_movement_grid_steps)
    test("movement/grid/random", /proc/check_movement_grid_random, 92832)
    test("movement/grid/contents", /proc/check_movement_grid_contents)
    test("movement/bounds/query", /proc/check_movement_bounds_query)
    test("movement/events/cross", /proc/check_movement_events_cross, 791527)
    test("movement/grid/walk", /proc/check_movement_grid_walk)
    test("movement/grid/paths", /proc/check_movement_grid_paths)
    test("movement/grid/walk_random", /proc/check_movement_grid_walk_random, 118074)
    test("movement/grid/walk_random_default", /proc/check_movement_grid_walk_random_default, 118074)
    test("movement/events/enter", /proc/check_movement_events_enter)
    test("movement/grid/opacity", /proc/check_movement_grid_opacity)

/proc/check_movement_grid_edges()
    var/turf/t = locate(1, 1, 1)
    CHECK_EQ(get_step(t, SOUTH), null)
    CHECK_EQ(get_step(t, WEST), null)
    CHECK_EQ(get_step(t, NORTHEAST), locate(2, 2, 1))
    CHECK_EQ(get_dir(t, locate(4, 3, 1)), NORTHEAST)
    CHECK_EQ(get_dist(t, locate(4, 3, 1)), 3)
    CHECK_EQ(get_dist(t, t), -1)
    CHECK_EQ(turn(NORTH, 90), WEST)
    CHECK_EQ(turn(SOUTHWEST, 180), NORTHEAST)
    CHECK_EQ(locate(11, 1, 1), null)

/proc/check_movement_grid_regions()
    var/turf/center = locate(4, 4, 1)
    var/list/tiles = block(locate(3, 3, 1), locate(5, 5, 1))
    CHECK_EQ(tiles.len, 9)
    CHECK_EQ(center in tiles, 1)
    CHECK_EQ(center in range(1, center), 1)
    CHECK_EQ(center in orange(1, center), 0)
    var/turf/near = locate(5, 5, 1)
    var/turf/far = locate(6, 6, 1)
    CHECK_EQ(near in orange(1, center), 1)
    CHECK_EQ(far in range(1, center), 0)
    CHECK_EQ(center in view(1, center), 1)
    CHECK_EQ(center in oview(1, center), 0)

/proc/check_movement_grid_visibility()
    var/mob/m = new(locate(4, 4, 1))
    var/mob/other = new(locate(5, 4, 1))
    CHECK_EQ(m in viewers(1, m), 1)
    CHECK_EQ(m in oviewers(1, m), 0)
    CHECK_EQ(other in oviewers(1, m), 1)
    CHECK_EQ(other in viewers(0, m), 0)
    del m
    del other

/proc/check_movement_grid_steps()
    var/turf/start = locate(4, 4, 1)
    var/turf/goal = locate(7, 4, 1)
    var/obj/o = new(start)
    CHECK_EQ(get_step_towards(o, goal), locate(5, 4, 1))
    CHECK_EQ(get_step_to(o, goal), locate(5, 4, 1))
    CHECK_EQ(o.loc, start)
    CHECK_EQ(step_towards(o, goal), 1)
    CHECK_EQ(o.loc, locate(5, 4, 1))
    CHECK_EQ(!get_step_away(o, goal, 1), 1)
    CHECK_EQ(step_away(o, goal, 5), 1)
    CHECK_EQ(get_dist(o, goal), 3)
    del o

/proc/check_movement_grid_random()
    var/turf/t = locate(5, 5, 1)
    var/obj/o = new(t)
    CHECK_EQ(get_dist(t, get_step_rand(o)), 1)
    CHECK_EQ(o.loc == t, 1)
    CHECK_EQ(step_rand(o), 1)
    CHECK_EQ(get_dist(t, o), 1)
    del o

/proc/check_movement_grid_contents()
    var/turf/t = locate(4, 5, 1)
    var/obj/box = new(t)
    var/obj/item = new(box)
    CHECK_EQ(box in world.contents, 1)
    CHECK_EQ(box in t.contents, 1)
    CHECK_EQ(item in box.contents, 1)
    CHECK_EQ(item in t.contents, 0)
    CHECK_EQ(item.x, 0)
    CHECK_EQ(item.y, 0)
    CHECK_EQ(item.z, 0)
    item.loc = t
    CHECK_EQ(item.x, t.x)
    CHECK_EQ(item.y, t.y)
    CHECK_EQ(item.z, t.z)
    CHECK_EQ(item in box.contents, 0)
    CHECK_EQ(item in t.contents, 1)
    del item
    del box

/proc/check_movement_bounds_query()
    var/obj/o = new(locate(4, 4, 1))
    var/obj/a = new(o.loc)
    var/obj/b = new(locate(6, 4, 1))
    CHECK_EQ(o in bounds(o), 1)
    CHECK_EQ(o in obounds(o), 0)
    CHECK_EQ(a in obounds(o), 1)
    CHECK_EQ(b in bounds(o), 0)
    CHECK_EQ(bounds_dist(o, b), 32)
    o.bound_width = 64
    CHECK_EQ(bounds_dist(o, b), 0)
    CHECK_EQ(o.bound_height, 32)
    del a
    del b
    del o

/obj/walker
    var/atom/hit
    var/steps = 0

    Move()
        . = ..()
        steps += !!.

    Bump(atom/obstacle)
        hit = obstacle

/obj/barrier
    var/crossing = 0
    var/leaving = 0
    var/left = 0
    var/arrived = 0

    Cross(atom/movable/mover)
        crossing++
        return ..()

    Crossed(atom/movable/mover)
        arrived++
        ..()

    Uncross(atom/movable/mover)
        leaving++
        return ..()

    Uncrossed(atom/movable/mover)
        left++
        ..()

/proc/check_movement_events_cross()
    var/obj/walker/o = new(locate(4, 4, 1))
    var/obj/barrier/b = new(locate(5, 4, 1))
    o.density = 1
    b.density = 1
    CHECK_EQ(step(o, EAST), 0)
    CHECK_EQ(o.hit, b)
    CHECK_EQ(o.steps, 0)
    CHECK_EQ(b.arrived, 0)
    b.density = 0
    CHECK_EQ(step(o, EAST), 1)
    CHECK_EQ(step(o, WEST), 1)
    CHECK_EQ(o.steps, 2)
    CHECK_EQ(b.crossing, 2)
    CHECK_EQ(b.arrived, 1)
    CHECK_EQ(b.leaving, 1)
    CHECK_EQ(b.left, 1)
    del b
    del o

/proc/check_movement_grid_walk()
    var/turf/t = locate(5, 4, 1)
    var/obj/o = new(t)
    walk(o, EAST, 1)
    sleep(2)
    walk(o, 0)
    CHECK_EQ(o.x > t.x, 1)
    var/x = o.x
    sleep(2)
    CHECK_EQ(o.x, x)
    del o

/proc/check_movement_grid_paths()
    var/turf/t = locate(4, 4, 1)
    var/turf/goal = locate(6, 4, 1)
    var/obj/o = new(t)
    walk_towards(o, goal, 1)
    sleep(4)
    walk(o, 0)
    CHECK_EQ(o.loc, goal)
    walk_away(o, t, 3, 1)
    sleep(3)
    walk(o, 0)
    CHECK_EQ(get_dist(o, t) >= 3, 1)
    walk_to(o, t, 0, 1)
    sleep(8)
    walk(o, 0)
    CHECK_EQ(o.loc == t, 1)
    del o

/proc/check_movement_grid_walk_random()
    var/obj/walker/o = new(locate(5, 4, 1))
    walk_rand(o, 1)
    sleep(3)
    walk(o, 0)
    CHECK_EQ(o.steps > 0, 1)
    del o

/proc/check_movement_grid_walk_random_default()
    var/obj/walker/o = new(locate(5, 4, 1))
    try
        walk_rand(o)
        sleep(3)
        walk(o, 0)
        CHECK_EQ(o.steps > 0, 1)
    catch(var/e)
        walk(o, 0)
        del o
        throw e
    del o

/obj/container
    var/allow = 0
    var/entered = 0
    var/exited = 0

    Enter()
        return allow

    Entered()
        entered++
        ..()

    Exit()
        return allow

    Exited()
        exited++
        ..()

/proc/check_movement_events_enter()
    var/obj/container/box = new
    var/obj/o = new
    var/turf/t = locate(3, 2, 1)
    CHECK_EQ(o.Move(box), 0)
    CHECK_EQ(box.entered, 0)
    box.allow = 1
    CHECK_EQ(o.Move(box), 1)
    CHECK_EQ(box.entered, 1)
    box.allow = 0
    CHECK_EQ(o.Move(t), 0)
    CHECK_EQ(box.exited, 0)
    box.allow = 1
    CHECK_EQ(o.Move(t), 1)
    CHECK_EQ(box.exited, 1)
    del o
    del box

/proc/check_movement_grid_opacity()
    var/obj/o = new(locate(4, 4, 1))
    var/turf/wall = locate(5, 4, 1)
    var/turf/beyond = locate(6, 4, 1)
    CHECK_EQ(o.step_size, world.icon_size)
    CHECK_EQ(beyond in view(2, o), 1)
    wall.opacity = 1
    CHECK_EQ(wall in view(2, o), 1)
    CHECK_EQ(beyond in view(2, o), 0)
    CHECK_EQ(beyond in range(2, o), 1)
    wall.opacity = 0
    CHECK_EQ(beyond in view(2, o), 1)
    del o
