/proc/register_spatial_edges()
    test("spatial/bounds/offsets", /proc/check_se_bounds_offsets, list(2410404, 2547961))
    test("spatial/bounds/overloads", /proc/check_se_bounds_overloads, 2386571)
    test("spatial/pixel/slide", /proc/check_se_pixel_slide)
    test("spatial/grid/queries", /proc/check_se_grid_queries)
    test("spatial/events/side_effects", /proc/check_se_events_side_effects)
    test("spatial/containment/map_edge", /proc/check_se_containment_map_edge)
    test("appearance/filters/early", /proc/check_se_filters_early)
    test("appearance/overlays/basic", /proc/check_se_overlays_basic, 2298763)
    test("appearance/render/targets", /proc/check_se_render_targets, list(2347845, 2405455))
    test("appearance/properties/copy", /proc/check_se_properties_copy)
    test("appearance/animate/basic", /proc/check_se_animate_basic)
    test("icons/generated/geometry", /proc/check_se_icons_geometry, 114023)
    test("icons/generated/colors", /proc/check_se_icons_colors)
    test("icons/generated/states", /proc/check_se_icons_states)
#if DM_BUILD >= 1648
    test("spatial/pixloc/constructors", /proc/check_se_pixloc_constructors)
    test("spatial/pixloc/math_and_bounds", /proc/check_se_pixloc_math_and_bounds)
    test("spatial/pixloc/fract", /proc/check_se_pixloc_fract)
    test("spatial/vector/movement", /proc/check_se_vector_movement)
    test("appearance/filters/named_remove", /proc/check_se_filters_named_remove)
    test("appearance/animate/named", /proc/check_se_animate_named)
    test("appearance/icon/offsets_copy", /proc/check_se_icon_offsets_copy)
#else
    unsupported("spatial/pixloc/constructors", "requires 516")
    unsupported("spatial/pixloc/math_and_bounds", "requires 516")
    unsupported("spatial/pixloc/fract", "requires 516")
    unsupported("spatial/vector/movement", "requires 516")
    unsupported("appearance/filters/named_remove", "requires 516")
    unsupported("appearance/animate/named", "requires 516")
    unsupported("appearance/icon/offsets_copy", "requires 516")
#endif
    register_maps_wave6_tail()

/obj/se_probe
    proc/self_bounds()
        return bounds()

/obj/se_item

/obj/se_badge
    icon_state = "badge_state"
    layer = FLOAT_LAYER - 1

/obj/se_slider
    var/atom/bumped
    var/bumps = 0
    density = 1

    Bump(atom/obstacle)
        bumps++
        bumped = obstacle

/obj/se_trace_mover
    var/list/events
    var/atom/bumped
    density = 1

    Bump(atom/obstacle)
        bumped = obstacle
        if(events)
            events += "bump:[obstacle.name]"

/obj/se_trace_box
    var/list/events
    var/allow_enter = 1
    var/allow_exit = 1

    Enter(atom/movable/o, atom/oldloc)
        if(events)
            events += "enter:[o.loc == oldloc]"
        return allow_enter

    Entered(atom/movable/o, atom/oldloc)
        if(events)
            events += "entered:[o.loc == src]:[oldloc != src]"
        ..()

    Exit(atom/movable/o, atom/newloc)
        if(events)
            events += "exit:[o.loc == src]:[newloc != src]"
        return allow_exit

    Exited(atom/movable/o, atom/newloc)
        if(events)
            events += "exited:[o.loc == newloc]"
        ..()

/obj/se_trace_gate
    var/list/events
    var/allow_cross = 1
    var/allow_uncross = 1

    Cross(atom/movable/o)
        if(events)
            events += "cross:[o.loc == loc]"
        return allow_cross

    Crossed(atom/movable/o)
        if(events)
            events += "crossed:[o.loc == loc]"
        ..()

    Uncross(atom/movable/o)
        if(events)
            events += "uncross:[o.loc == loc]"
        return allow_uncross

    Uncrossed(atom/movable/o)
        if(events)
            events += "uncrossed:[o.loc != loc]"
        ..()

/proc/se_make_icon(width, height, fill)
    var/icon/ico = icon('isolated/grid.gif')
    ico.Crop(1, 1, width, height)
    ico.DrawBox(fill, 1, 1, width, height)
    return ico

/proc/check_se_bounds_offsets()
    var/turf/home = locate(4, 4, 1)
    var/turf/east = locate(5, 4, 1)
    var/turf/north = locate(4, 5, 1)
    var/obj/o = new(home)
    CHECK_EQ(o.bound_x, 0)
    CHECK_EQ(o.bound_y, 0)
    CHECK_EQ(o.bound_width, 32)
    CHECK_EQ(o.bound_height, 32)
    CHECK_EQ(o.step_x, 0)
    CHECK_EQ(o.step_y, 0)
    CHECK_EQ(o.dir, SOUTH)
    o.bound_x = 8
    o.bound_y = 8
    o.bound_width = 16
    o.bound_height = 16
    CHECK_EQ(bounds_dist(o, east), 8)
    CHECK_EQ(bounds_dist(o, north), 8)
    CHECK_EQ(o.locs.len, 1)
    CHECK_EQ(o.locs[1], home)
    o.step_x = 8
    CHECK_EQ(bounds_dist(o, east), 0)
    CHECK_EQ(o.locs.len, 1)
    o.step_x = 12
    CHECK_EQ(bounds_dist(o, east), -4)
    CHECK_EQ(o.locs.len, 2)
    CHECK_EQ(east in o.locs, 1)
    CHECK_EQ(o.loc, home)
    o.step_x = 0
    o.step_y = 12
    CHECK_EQ(bounds_dist(o, north), -4)
    CHECK_EQ(o.locs.len, 2)
    CHECK_EQ(north in o.locs, 1)
    o.step_y = 0
    o.pixel_x = 24
    o.pixel_y = -24
    o.pixel_z = 16
    o.pixel_w = -16
    CHECK_EQ(bounds_dist(o, east), 8)
    CHECK_EQ(bounds_dist(o, north), 8)
    CHECK_EQ(o.locs.len, 1)
    CHECK_EQ(o.step_x, 0)
    CHECK_EQ(o.step_y, 0)
    var/obj/box = new(home)
    o.loc = box
    CHECK_EQ(o.locs.len, 1)
    CHECK_EQ(o.locs[1], box)
    o.loc = null
    CHECK_EQ(o.locs.len, 0)
    del box
    del o

/proc/check_se_bounds_overloads()
    var/turf/center = locate(4, 4, 1)
    var/turf/west = locate(3, 4, 1)
    var/turf/east = locate(5, 4, 1)
    var/obj/se_probe/o = new(center)
    var/obj/wobj = new(west)
    var/obj/eobj = new(east)
    o.bound_x = 8
    o.bound_y = 8
    o.bound_width = 16
    o.bound_height = 16
    var/list/self_hit = o.self_bounds()
    CHECK_EQ(o in self_hit, 1)
    CHECK_EQ(center in self_hit, 1)
    CHECK_EQ(wobj in self_hit, 0)
    CHECK_EQ(wobj in bounds(o, 8), 0)
    CHECK_EQ(wobj in bounds(o, 9), 1)
    CHECK_EQ(o in obounds(o, 9), 0)
    CHECK_EQ(wobj in obounds(o, 9), 1)
    CHECK_EQ(wobj in bounds(o, -9, 0), 1)
    CHECK_EQ(eobj in bounds(o, -9, 0), 0)
    CHECK_EQ(o in obounds(o, -9, 0), 0)
    CHECK_EQ(wobj in obounds(o, -9, 0), 1)
    CHECK_EQ(eobj in bounds(o, 0, 0, 9, 0), 1)
    CHECK_EQ(wobj in bounds(o, 0, 0, 9, 0), 0)
    var/list/by_dist = bounds(center, 12)
    var/list/by_box = bounds(center, -12, -12, 24, 24)
    CHECK_EQ(by_dist.len, by_box.len)
    CHECK_EQ(west in by_box, 1)
    CHECK_EQ(east in by_box, 1)
    var/list/abs_box = bounds(1, 1, 32, 32, 1)
    var/turf/t11 = locate(1, 1, 1)
    var/turf/t21 = locate(2, 1, 1)
    CHECK_EQ(t11 in abs_box, 1)
    CHECK_EQ(t21 in abs_box, 0)
    var/area_count = 0
    for(var/a in abs_box)
        if(isarea(a))
            area_count++
    CHECK_EQ(area_count, 0)
    del eobj
    del wobj
    del o

/proc/check_se_pixel_slide()
    var/turf/start = locate(3, 4, 1)
    var/turf/next = locate(4, 4, 1)
    var/obj/se_slider/o = new(start)
    o.step_size = 8
    CHECK_EQ(step(o, EAST), 1)
    CHECK_EQ(o.dir, EAST)
    CHECK_EQ(o.loc, start)
    CHECK_EQ(o.step_x, 8)
    CHECK_EQ(step(o, EAST, 28), 1)
    CHECK_EQ(o.loc, next)
    CHECK_EQ(o.step_x, 4)
    var/obj/wall = new(locate(5, 4, 1))
    wall.density = 1
    o.loc = next
    o.step_x = 0
    o.step_y = 0
    o.bound_x = 0
    o.bound_width = 16
    o.step_size = 24
    var/moved = o.Move(next, EAST, 24, 0)
    CHECK_EQ(moved, 16)
    CHECK_EQ(o.step_x, 16)
    CHECK_EQ(o.bumped, wall)
    CHECK_EQ(o.bumps, 1)
    CHECK_EQ(bounds_dist(o, wall), 0)
    o.loc = start
    o.step_x = 0
    o.step_y = 0
    o.bound_width = 32
    o.step_size = 8
    var/turf/goal = locate(5, 4, 1)
    CHECK_EQ(step_towards(o, goal, 8), 1)
    CHECK_EQ(o.loc, start)
    CHECK_EQ(o.step_x, 8)
    CHECK_EQ(step_away(o, goal, 5, 8), 1)
    CHECK_EQ(o.step_x, 0)
    o.loc = start
    o.appearance_flags = TILE_MOVER
    o.step_x = 12
    o.step_y = 12
    CHECK_EQ(step(o, EAST, 8), 1)
    CHECK_EQ(o.loc, next)
    CHECK_EQ(o.step_x, 0)
    CHECK_EQ(o.step_y, 0)
    del wall
    del o

/proc/check_se_grid_queries()
    var/list/b1 = block(2, 2, 1, 4, 3, 1)
    CHECK_EQ(b1.len, 6)
    var/turf/t22 = locate(2, 2, 1)
    var/turf/t43 = locate(4, 3, 1)
    CHECK_EQ(t22 in b1, 1)
    CHECK_EQ(t43 in b1, 1)
    var/list/b2 = block(2, 2, 1, 4, 3)
    CHECK_EQ(b2.len, 6)
    var/list/b3 = block(2, 2, 1)
    CHECK_EQ(b3.len, 1)
    CHECK_EQ(b3[1], t22)
    var/list/b_rev = block(t43, t22)
    CHECK_EQ(b_rev.len, 6)
    var/turf/center = locate(5, 4, 1)
    var/obj/holder = new(center)
    var/obj/se_item/inside = new(holder)
    var/obj/se_item/sibling = new(center)
    var/list/r0 = range(0, holder)
    var/list/o0 = orange(0, holder)
    CHECK_EQ(holder in r0, 1)
    CHECK_EQ(inside in r0, 1)
    CHECK_EQ(sibling in r0, 1)
    CHECK_EQ(center in r0, 1)
    CHECK_EQ(holder in o0, 0)
    CHECK_EQ(inside in o0, 0)
    CHECK_EQ(sibling in o0, 1)
    CHECK_EQ(center in o0, 1)
    var/list/rect = range("3x1", center)
    var/turf/t64 = locate(6, 4, 1)
    var/turf/t44 = locate(4, 4, 1)
    var/turf/t55 = locate(5, 5, 1)
    var/turf/t65 = locate(6, 5, 1)
    CHECK_EQ(t64 in rect, 1)
    CHECK_EQ(t44 in rect, 1)
    CHECK_EQ(t55 in rect, 0)
    var/list/rev = range(center, 1)
    CHECK_EQ(t65 in rev, 1)
    CHECK_EQ(get_dir(center, center), 0)
    CHECK_EQ(get_dir(center, locate(5, 6, 1)), NORTH)
    CHECK_EQ(get_dir(center, locate(6, 7, 1)), NORTHEAST)
    CHECK_EQ(get_dist(holder, sibling), 0)
    CHECK_EQ(get_dist(holder, locate(7, 5, 1)), 2)
    var/obj/offmap = new
    CHECK_EQ(get_dir(holder, offmap), 0)
    var/off_dist = get_dist(holder, offmap)
    CHECK_EQ(off_dist > 1000, 1)
    CHECK_EQ(off_dist == off_dist + 1, 1)
    del offmap
    CHECK_EQ(turn(NORTH, 45), NORTHWEST)
    CHECK_EQ(turn(NORTH, -45), NORTHEAST)
    CHECK_EQ(turn(NORTH, 44), NORTH)
    CHECK_EQ(turn(NORTH, 89), NORTHWEST)
    CHECK_EQ(turn(NORTH, -89), NORTHEAST)
    CHECK_EQ(turn(0, 0), 0)
    var/obj/se_item/found_direct = locate(/obj/se_item) in holder
    CHECK_EQ(found_direct, inside)
    var/obj/se_item/found_implied = locate() in holder
    CHECK_EQ(found_implied, inside)
    var/obj/se_item/not_nested = locate(/obj/se_item) in center
    CHECK_EQ(not_nested, sibling)
    CHECK_EQ(locate(0, 1, 1), null)
    CHECK_EQ(locate(1, 1, 2), null)
    CHECK_EQ(get_step(center, 0), center)
    var/obj/mover = new(locate(2, 2, 1))
    mover.density = 1
    var/turf/target = locate(5, 2, 1)
    var/list/path = get_steps_to(mover, target, 1)
    CHECK_EQ(path.len > 0, 1)
    for(var/d in path)
        CHECK_EQ(step(mover, d), 1)
    CHECK_EQ(get_dist(mover, target), 1)
    CHECK_EQ(step_to(mover, target, 1), 0)
    CHECK_EQ(step_away(mover, target, 1), 1)
    CHECK_EQ(get_dist(mover, target), 2)
    CHECK_EQ(step_away(mover, target, 1), 0)
    del mover
    del sibling
    del inside
    del holder

/proc/check_se_events_side_effects()
    var/list/log = list()
    var/obj/se_trace_box/a = new(locate(3, 3, 1))
    var/obj/se_trace_box/b = new(locate(4, 3, 1))
    a.events = log
    b.events = log
    var/obj/se_trace_mover/m = new(a)
    m.events = log
    CHECK_EQ(log.len, 0)
    CHECK_EQ(m.Move(b), 1)
    CHECK_EQ(log.Join(","), "exit:1:1,enter:1,exited:1,entered:1:1")
    log.Cut()
    b.allow_exit = 0
    CHECK_EQ(m.Move(a), 0)
    CHECK_EQ(m.loc, b)
    CHECK_EQ(log.Join(","), "exit:1:1")
    log.Cut()
    m.loc = a
    CHECK_EQ(log.len, 0)
    m.loc = locate(3, 4, 1)
    var/obj/se_trace_gate/g1 = new(locate(3, 4, 1))
    var/obj/se_trace_gate/g2 = new(locate(4, 4, 1))
    g1.events = log
    g2.events = log
    g2.name = "gate2"
    CHECK_EQ(m.Move(locate(4, 4, 1)), 32)
    CHECK_EQ(log.Join(","), "uncross:1,cross:0,uncrossed:1,crossed:1")
    log.Cut()
    g2.allow_uncross = 0
    CHECK_EQ(m.Move(locate(3, 4, 1)), 0)
    CHECK_EQ(m.loc, locate(4, 4, 1))
    CHECK_EQ(log.Join(","), "uncross:1")
    log.Cut()
    g2.allow_uncross = 1
    m.loc = locate(3, 4, 1)
    g2.allow_cross = 0
    CHECK_EQ(m.Move(locate(4, 4, 1)), 0)
    CHECK_EQ(log.Join(","), "uncross:1,cross:0,bump:turf")
    log.Cut()
    g2.bound_width = 16
    g2.bound_height = 16
    CHECK_EQ(m.Move(locate(4, 4, 1)), 0)
    CHECK_EQ(log.Join(","), "uncross:1,cross:0,bump:gate2")
    log.Cut()
    CHECK_EQ(m.Move(locate(8, 7, 1)), 1)
    CHECK_EQ(m.loc, locate(8, 7, 1))
    CHECK_EQ(log.Join(","), "uncross:1,uncrossed:1")
    log.Cut()
    m.loc = locate(3, 4, 1)
    m.step_x = 4
    m.step_y = 4
    CHECK_EQ(log.len, 0)
    var/mob/ma = new(locate(6, 4, 1))
    var/mob/mb = new(locate(7, 4, 1))
    ma.density = 1
    mb.density = 1
    mb.group += ma
    CHECK_EQ(step(ma, EAST), 0)
    CHECK_EQ(ma.loc, locate(7, 4, 1))
    CHECK_EQ(mb.loc, locate(6, 4, 1))
    del mb
    del ma
    del g2
    del g1
    del m
    del b
    del a

/proc/check_se_filters_early()
    var/obj/o = new
    var/f_ang = filter(type = "angular_blur", x = 3, y = -2, size = 4)
    var/f_rad = filter(type = "radial_blur", x = 2, y = 5, size = 0.25)
    var/f_disp = filter(type = "displace", x = 1, y = 2, size = 6, render_source = "*warp")
    var/f_out = filter(type = "outline", size = 2, color = "#ff0000", flags = OUTLINE_SHARP | OUTLINE_SQUARE)
    var/f_lay = filter(type = "layer", x = 4, y = -3, render_source = "*src", flags = FILTER_UNDERLAY, blend_mode = BLEND_ADD, color = "#112233")
    o.filters += list(f_ang, f_rad, f_disp, f_out, f_lay)
    CHECK_EQ(o.filters.len, 5)
    CHECK_EQ(o.filters[1]:x, 3)
    CHECK_EQ(o.filters[1]:y, -2)
    CHECK_EQ(o.filters[1]:size, 4)
    CHECK_EQ(o.filters[2]:x, 2)
    CHECK_EQ(o.filters[2]:y, 5)
    CHECK_EQ(o.filters[2]:size, 0.25)
    CHECK_EQ(o.filters[3]:x, 1)
    CHECK_EQ(o.filters[3]:y, 2)
    CHECK_EQ(o.filters[3]:size, 6)
    CHECK_EQ(o.filters[3]:render_source, "*warp")
    CHECK_EQ(o.filters[4]:size, 2)
    CHECK_EQ(o.filters[4]:color, "#ff0000")
    CHECK_EQ(o.filters[4]:flags, OUTLINE_SHARP | OUTLINE_SQUARE)
    CHECK_EQ(o.filters[5]:x, 4)
    CHECK_EQ(o.filters[5]:y, -3)
    CHECK_EQ(o.filters[5]:render_source, "*src")
    CHECK_EQ(o.filters[5]:flags, FILTER_UNDERLAY)
    CHECK_EQ(o.filters[5]:blend_mode, BLEND_ADD)
    f_ang:size = 9
    CHECK_EQ(o.filters[1]:size, 4)
    o.filters[1]:size = 7
    CHECK_EQ(o.filters[1]:size, 7)
    var/f_single = filter(type = "blur", size = 2)
    o.filters = f_single
    CHECK_EQ(o.filters.len, 1)
    CHECK_EQ(o.filters[1]:size, 2)
    o.filters -= o.filters[1]
    CHECK_EQ(o.filters.len, 0)
    o.filters = list(f_single, filter(type = "color", color = "#336699", space = FILTER_COLOR_HSL))
    CHECK_EQ(o.filters.len, 2)
    CHECK_EQ(o.filters[2]:space, FILTER_COLOR_HSL)
    o.filters = null
    CHECK_EQ(o.filters.len, 0)
    del o

/proc/check_se_overlays_basic()
    var/obj/o = new
    var/obj/snap = new
    snap.icon_state = "before"
    snap.layer = FLOAT_LAYER - 2
    var/image/img = image(null, null, "img_before", FLOAT_LAYER - 3, EAST)
    var/icon/ico = se_make_icon(2, 2, "#00ff00")
    o.overlays += "text_state"
    o.overlays += snap
    o.overlays += img
    o.overlays += /obj/se_badge
    o.overlays += ico
    CHECK_EQ(o.overlays.len, 5)
    snap.icon_state = "after"
    img.icon_state = "img_after"
    CHECK_EQ(o.overlays[1]:icon_state, "text_state")
    CHECK_EQ(o.overlays[2]:icon_state, "before")
    CHECK_EQ(o.overlays[2]:layer, FLOAT_LAYER - 2)
    CHECK_EQ(o.overlays[3]:icon_state, "img_before")
    CHECK_EQ(o.overlays[3]:dir, EAST)
    CHECK_EQ(o.overlays[4]:icon_state, "badge_state")
    CHECK_EQ(o.overlays[4]:layer, FLOAT_LAYER - 1)
    CHECK_EQ(isicon(o.overlays[5]:icon), 1)
    o.overlays.Remove("text_state")
    CHECK_EQ(o.overlays.len, 4)
    o.overlays.Add("added_state")
    CHECK_EQ(o.overlays.len, 5)
    o.overlays -= /obj/se_badge
    CHECK_EQ(o.overlays.len, 4)
    o.overlays.Cut()
    CHECK_EQ(o.overlays.len, 0)
    o.overlays = list("one", "two")
    CHECK_EQ(o.overlays.len, 2)
    o.overlays = null
    CHECK_EQ(o.overlays.len, 0)
    o.underlays += list("u1", /obj/se_badge)
    CHECK_EQ(o.underlays.len, 2)
    CHECK_EQ(o.underlays[1]:icon_state, "u1")
    CHECK_EQ(o.underlays[2]:layer, FLOAT_LAYER - 1)
    o.underlays = null
    CHECK_EQ(o.underlays.len, 0)
    del snap
    del o

/proc/check_se_render_targets()
    var/obj/o = new(locate(4, 4, 1))
    CHECK_EQ(o.render_target, null)
    CHECK_EQ(o.render_source, null)
    CHECK_EQ(o.vis_flags, 0)
    o.render_target = "*se_slate"
    o.render_source = "*se_slate"
    o.vis_flags = VIS_INHERIT_ICON | VIS_INHERIT_DIR | VIS_HIDE
    CHECK_EQ(o.render_target, "*se_slate")
    CHECK_EQ(o.render_source, "*se_slate")
    CHECK_EQ(o.vis_flags, VIS_INHERIT_ICON | VIS_INHERIT_DIR | VIS_HIDE)
    o.render_target = null
    o.render_source = null
    CHECK_EQ(o.render_target, null)
    CHECK_EQ(o.render_source, null)
    var/obj/p1 = new(locate(2, 2, 1))
    var/obj/p2 = new(locate(8, 6, 1))
    var/obj/child = new
    var/base_refs = refcount(child)
    p1.vis_contents += child
    CHECK_EQ(refcount(child) > base_refs, 1)
    p2.vis_contents += child
    CHECK_EQ(child.vis_locs.len, 2)
    CHECK_EQ(p1 in child.vis_locs, 1)
    CHECK_EQ(p2 in child.vis_locs, 1)
    CHECK_EQ(child in range(1, p1), 0)
    del p2
    CHECK_EQ(child.vis_locs.len, 1)
    CHECK_EQ(child.vis_locs[1], p1)
    del child
    CHECK_EQ(p1.vis_contents.len, 0)
    del p1
    del o

/proc/check_se_properties_copy()
    var/obj/src_obj = new
    src_obj.name = "custom"
    src_obj.desc = "details"
    src_obj.icon_state = "spark"
    src_obj.layer = MOB_LAYER + 1
    src_obj.plane = 4
    src_obj.alpha = 180
    src_obj.color = "#224466"
    src_obj.blend_mode = BLEND_MULTIPLY
    src_obj.appearance_flags = KEEP_TOGETHER | PIXEL_SCALE
    src_obj.pixel_x = 5
    src_obj.pixel_y = -6
    src_obj.pixel_z = 7
    src_obj.pixel_w = -8
    src_obj.invisibility = 15
    src_obj.opacity = 1
    src_obj.density = 1
    src_obj.dir = WEST
    var/obj/dst_obj = new
    dst_obj.density = 0
    dst_obj.dir = NORTH
    dst_obj.appearance = src_obj
    CHECK_EQ(dst_obj.name, "custom")
    CHECK_EQ(dst_obj.desc, "details")
    CHECK_EQ(dst_obj.icon_state, "spark")
    CHECK_EQ(dst_obj.layer, MOB_LAYER + 1)
    CHECK_EQ(dst_obj.plane, 4)
    CHECK_EQ(dst_obj.alpha, 180)
    CHECK_EQ(dst_obj.color, "#224466")
    CHECK_EQ(dst_obj.blend_mode, BLEND_MULTIPLY)
    CHECK_EQ(dst_obj.appearance_flags, KEEP_TOGETHER | PIXEL_SCALE)
    CHECK_EQ(dst_obj.pixel_x, 5)
    CHECK_EQ(dst_obj.pixel_y, -6)
    CHECK_EQ(dst_obj.pixel_z, 7)
    CHECK_EQ(dst_obj.pixel_w, -8)
    CHECK_EQ(dst_obj.invisibility, 15)
    CHECK_EQ(dst_obj.opacity, 1)
    CHECK_EQ(dst_obj.density, 0)
    CHECK_EQ(dst_obj.dir, NORTH)
    dst_obj.color = "#11223380"
    CHECK_EQ(dst_obj.alpha, 128)
    dst_obj.color = list(0.5,0.25,0, 0,1,0, 0,0,1)
    var/list/mat = dst_obj.color
    CHECK_EQ(mat.len, 20)
    CHECK_EQ(mat[1], 0.5)
    CHECK_EQ(mat[2], 0.25)
    mat[1] = 0.75
    var/list/mat2 = dst_obj.color
    CHECK_EQ(mat2[1], 0.5)
    dst_obj.transform = list(2, 0, 3, 0, 4, 5)
    var/matrix/tf = dst_obj.transform
    CHECK_EQ(tf.a, 2)
    CHECK_EQ(tf.c, 3)
    CHECK_EQ(tf.e, 4)
    CHECK_EQ(tf.f, 5)
    tf.a = 9
    CHECK_EQ(dst_obj.transform.a, 2)
    dst_obj.transform = null
    CHECK_EQ(dst_obj.transform.a, 1)
    CHECK_EQ(dst_obj.transform.c, 0)
    var/image/i1 = image(loc = dst_obj, icon_state = "named", layer = OBJ_LAYER, dir = EAST)
    CHECK_EQ(i1.loc, dst_obj)
    CHECK_EQ(i1.icon_state, "named")
    CHECK_EQ(i1.layer, OBJ_LAYER)
    CHECK_EQ(i1.dir, EAST)
    var/image/i2 = image(src_obj)
    CHECK_EQ(i2.icon_state, "spark")
    CHECK_EQ(i2.layer, MOB_LAYER + 1)
    var/icon/ico = se_make_icon(2, 2, "#ff0000")
    var/image/i3 = image(ico, "short_state")
    CHECK_EQ(isicon(i3.icon), 1)
    CHECK_EQ(i3.icon_state, "short_state")
    CHECK_EQ(i3.loc, null)
    del dst_obj
    del src_obj

/proc/check_se_animate_basic()
    var/obj/o = new
    animate(o, alpha = 100, pixel_x = 8, time = 5)
    CHECK_EQ(o.alpha, 100)
    CHECK_EQ(o.pixel_x, 8)
    animate(alpha = 60, pixel_x = 12, time = 5)
    CHECK_EQ(o.alpha, 60)
    CHECK_EQ(o.pixel_x, 12)
    animate(o, pixel_x = 4, time = 5, flags = ANIMATION_RELATIVE)
    CHECK_EQ(o.pixel_x, 16)
    animate(o, alpha = 40, time = 5, flags = ANIMATION_CONTINUE)
    CHECK_EQ(o.alpha, 40)
    animate(o)
    CHECK_EQ(o.alpha, 40)
    CHECK_EQ(o.pixel_x, 16)
    o.filters += filter(type = "blur", size = 1)
    animate(o.filters[1], size = 5, time = 5)
    CHECK_EQ(o.filters[1]:size, 5)
    del o

/proc/check_se_icons_geometry()
    var/icon/ico = se_make_icon(4, 2, "#000000")
    CHECK_EQ(isicon(ico), 1)
    CHECK_EQ(isicon("not_icon"), 0)
    CHECK_EQ(isicon(null), 0)
    CHECK_EQ(ico.Width(), 4)
    CHECK_EQ(ico.Height(), 2)
    ico.DrawBox("#ff0000", 1, 1)
    ico.DrawBox("#00ff00", 4, 2)
    ico.DrawBox("#0000ff80", 2, 1)
    ico.DrawBox(null, 3, 1)
    CHECK_EQ(ico.GetPixel(1, 1), "#ff0000")
    CHECK_EQ(ico.GetPixel(4, 2), "#00ff00")
    CHECK_EQ(ico.GetPixel(2, 1), "#0000ff80")
    CHECK_EQ(ico.GetPixel(3, 1), null)
    CHECK_EQ(ico.GetPixel(5, 1), null)
    var/icon/scaled = icon(ico)
    scaled.DrawBox("#123456", 1, 1, 4, 2)
    scaled.Scale(8, 6)
    CHECK_EQ(scaled.Width(), 8)
    CHECK_EQ(scaled.Height(), 6)
    CHECK_EQ(scaled.GetPixel(1, 1), "#123456")
    CHECK_EQ(scaled.GetPixel(8, 6), "#123456")
    scaled.Scale(2, 3)
    CHECK_EQ(scaled.Width(), 2)
    CHECK_EQ(scaled.Height(), 3)
    var/icon/padded = icon(ico)
    padded.Crop(1, 1, 5, 3)
    CHECK_EQ(padded.Width(), 5)
    CHECK_EQ(padded.Height(), 3)
    CHECK_EQ(padded.GetPixel(1, 1), "#ff0000")
    CHECK_EQ(padded.GetPixel(5, 3), null)
    var/icon/shifted = icon(ico)
    shifted.Shift(EAST, 1, 0)
    CHECK_EQ(shifted.GetPixel(1, 1), null)
    CHECK_EQ(shifted.GetPixel(2, 1), "#ff0000")
    var/icon/wrapped = icon(ico)
    wrapped.Shift(EAST, 1, 1)
    CHECK_EQ(wrapped.GetPixel(1, 2), "#00ff00")
    CHECK_EQ(wrapped.GetPixel(2, 1), "#ff0000")
    var/icon/hflip = icon(ico)
    hflip.Flip(EAST)
    CHECK_EQ(hflip.GetPixel(4, 1), "#ff0000")
    CHECK_EQ(hflip.GetPixel(1, 2), "#00ff00")
    var/icon/vflip = icon(ico)
    vflip.Flip(NORTH)
    CHECK_EQ(vflip.GetPixel(1, 2), "#ff0000")
    CHECK_EQ(vflip.GetPixel(4, 1), "#00ff00")
    var/icon/sq = se_make_icon(3, 3, "#000000")
    sq.DrawBox("#ff0000", 1, 1)
    var/icon/dflip = icon(sq)
    dflip.Flip(NORTHEAST)
    CHECK_EQ(dflip.GetPixel(3, 3), "#ff0000")
    var/icon/dflip2 = icon(sq)
    dflip2.DrawBox("#00ff00", 1, 2)
    dflip2.Flip(NORTHWEST)
    CHECK_EQ(dflip2.GetPixel(2, 1), "#00ff00")
    CHECK_EQ(dflip2.GetPixel(1, 2), "#000000")
    var/icon/rot = icon(sq)
    rot.Turn(90)
    CHECK_EQ(rot.GetPixel(1, 3), "#ff0000")
    var/icon/rot_fn = turn(sq, 90)
    CHECK_EQ(rot_fn.GetPixel(1, 3), "#ff0000")
    CHECK_EQ(sq.GetPixel(1, 1), "#ff0000")
    var/icon/nonsq = icon(ico)
    nonsq.Turn(90)
    CHECK_EQ(nonsq.Width(), 4)
    CHECK_EQ(nonsq.Height(), 2)
    CHECK_EQ(nonsq.GetPixel(1, 1), "#ff0000")

/proc/check_se_icons_colors()
    var/icon/base = se_make_icon(2, 2, null)
    base.DrawBox("#102030", 1, 1)
    base.DrawBox("#404040", 2, 1)
    var/icon/top = se_make_icon(2, 2, null)
    top.DrawBox("#050505", 1, 1)
    top.DrawBox("#00ff00", 1, 2)
    var/icon/b_add = icon(base)
    b_add.Blend(top, ICON_ADD)
    CHECK_EQ(b_add.GetPixel(1, 1), "#152535")
    CHECK_EQ(b_add.GetPixel(2, 1), null)
    CHECK_EQ(b_add.GetPixel(1, 2), null)
    var/icon/b_sub = icon(base)
    b_sub.Blend(top, ICON_SUBTRACT)
    CHECK_EQ(b_sub.GetPixel(1, 1), "#0b1b2b")
    var/icon/b_over = icon(base)
    b_over.Blend(top, ICON_OVERLAY)
    CHECK_EQ(b_over.GetPixel(1, 1), "#050505")
    CHECK_EQ(b_over.GetPixel(2, 1), "#404040")
    CHECK_EQ(b_over.GetPixel(1, 2), "#00ff00")
    var/icon/b_under = icon(base)
    b_under.Blend(top, ICON_UNDERLAY)
    CHECK_EQ(b_under.GetPixel(1, 1), "#102030")
    CHECK_EQ(b_under.GetPixel(2, 1), "#404040")
    CHECK_EQ(b_under.GetPixel(1, 2), "#00ff00")
    var/icon/b_and = icon(base)
    var/icon/mask = se_make_icon(2, 2, null)
    mask.DrawBox("#000000", 1, 1)
    mask.DrawBox("#00ff00", 1, 2)
    b_and.Blend(mask, ICON_AND)
    CHECK_EQ(b_and.GetPixel(1, 1), "#102030")
    CHECK_EQ(b_and.GetPixel(2, 1), null)
    CHECK_EQ(b_and.GetPixel(1, 2), null)
    var/icon/b_or = icon(base)
    b_or.Blend(top, ICON_OR)
    CHECK_EQ(b_or.GetPixel(1, 1), "#152535")
    CHECK_EQ(b_or.GetPixel(2, 1), "#404040")
    CHECK_EQ(b_or.GetPixel(1, 2), "#00ff00")
    var/icon/b_mul = se_make_icon(2, 2, "#804020")
    b_mul.Blend("#808080", ICON_MULTIPLY)
    CHECK_EQ(b_mul.GetPixel(1, 1), "#402010")
    var/icon/b_off = se_make_icon(3, 3, "#000000")
    var/icon/dot = se_make_icon(1, 1, "#ff0000")
    b_off.Blend(dot, ICON_OVERLAY, 3, 2)
    CHECK_EQ(b_off.GetPixel(3, 2), "#ff0000")
    CHECK_EQ(b_off.GetPixel(1, 1), "#000000")
    var/icon/arith = se_make_icon(2, 2, "#204060")
    var/icon/a_plus = arith + "#101010"
    CHECK_EQ(a_plus.GetPixel(1, 1), "#305070")
    var/icon/a_minus = arith - "#101010"
    CHECK_EQ(a_minus.GetPixel(1, 1), "#103050")
    var/icon/a_mul = arith * 0.5
    CHECK_EQ(a_mul.GetPixel(1, 1), "#102030")
    var/icon/ai_plus = base + top
    CHECK_EQ(ai_plus.GetPixel(1, 1), "#152535")
    CHECK_EQ(ai_plus.GetPixel(2, 1), null)
    var/icon/ai_minus = base - top
    CHECK_EQ(ai_minus.GetPixel(1, 1), "#0b1b2b")
    CHECK_EQ(ai_minus.GetPixel(2, 1), null)
    var/icon/si = se_make_icon(2, 2, "#404040")
    si.SetIntensity(0.5, 1, 2)
    CHECK_EQ(si.GetPixel(1, 1), "#204080")
    var/icon/sw = se_make_icon(2, 2, null)
    sw.DrawBox("#10203080", 1, 1)
    sw.DrawBox("#102030", 2, 1)
    sw.SwapColor("#10203080", "#ff000040")
    CHECK_EQ(sw.GetPixel(1, 1), "#ff000040")
    CHECK_EQ(sw.GetPixel(2, 1), "#102030")
    sw.SwapColor("#ff0000", "#00ff00")
    CHECK_EQ(sw.GetPixel(1, 1), "#00ff0040")
    sw.SwapColor("#102030", null)
    CHECK_EQ(sw.GetPixel(2, 1), null)
    sw.SwapColor(null, "#010203")
    CHECK_EQ(sw.GetPixel(2, 1), "#010203")
    var/icon/mc = se_make_icon(2, 2, "#102030")
    mc.MapColors(-1, 0, 0, 0, -1, 0, 0, 0, -1, 1, 1, 1)
    CHECK_EQ(mc.GetPixel(1, 1), "#efdfcf")
    var/icon/mc_rgb = se_make_icon(2, 2, "#ff0000")
    mc_rgb.MapColors("#0000ff", "#00ff00", "#ff0000", "#010200")
    CHECK_EQ(mc_rgb.GetPixel(1, 1), "#0102ff")
    var/icon/mca = se_make_icon(2, 2, "#808080")
    mca.MapColors(1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,0.5, 0,0,0,0)
    CHECK_EQ(mca.GetPixel(1, 1), "#80808080")

/proc/check_se_icons_states()
    var/icon/sheet = se_make_icon(2, 2, "#000000")
    var/icon/f_south = se_make_icon(2, 2, "#ff0000")
    var/icon/f_north = se_make_icon(2, 2, "#00ff00")
    var/icon/f_frame2 = se_make_icon(2, 2, "#0000ff")
    var/icon/f_move = se_make_icon(2, 2, "#ffff00")
    sheet.Insert(f_south, icon_state = "idle", dir = SOUTH, frame = 1, moving = 0, delay = 2)
    sheet.Insert(f_north, icon_state = "idle", dir = NORTH, frame = 1, moving = 0)
    sheet.Insert(f_frame2, icon_state = "idle", dir = SOUTH, frame = 2, moving = 0, delay = 3)
    sheet.Insert(f_move, icon_state = "idle", dir = SOUTH, frame = 1, moving = 1)
    var/list/states = sheet.IconStates()
    CHECK_EQ("idle" in states, 1)
    CHECK_EQ(icon_states(sheet).Join(","), states.Join(","))
    CHECK_EQ(sheet.GetPixel(1, 1, "idle", dir = SOUTH, frame = 1, moving = 0), "#ff0000")
    CHECK_EQ(sheet.GetPixel(1, 1, "idle", dir = NORTH, frame = 1, moving = 0), "#00ff00")
    CHECK_EQ(sheet.GetPixel(1, 1, "idle", dir = SOUTH, frame = 2, moving = 0), "#0000ff")
    CHECK_EQ(sheet.GetPixel(1, 1, "idle", dir = SOUTH, frame = 1, moving = 1), "#ffff00")
    var/icon/extracted_dir = icon(sheet, icon_state = "idle", dir = NORTH)
    CHECK_EQ(extracted_dir.GetPixel(1, 1), "#00ff00")
    var/icon/extracted_frame = new /icon(sheet, icon_state = "idle", dir = SOUTH, frame = 2, moving = 0)
    CHECK_EQ(extracted_frame.GetPixel(1, 1), "#0000ff")
    var/icon/extracted_move = icon(sheet, icon_state = "idle", dir = SOUTH, moving = 1)
    CHECK_EQ(extracted_move.GetPixel(1, 1), "#ffff00")
    var/icon/bigger = se_make_icon(4, 3, "#abcdef")
    sheet.Insert(bigger, icon_state = "big")
    CHECK_EQ(sheet.Width(), 4)
    CHECK_EQ(sheet.Height(), 3)
    CHECK_EQ("big" in sheet.IconStates(), 1)
    var/obj/o = new
    o.icon = sheet
    CHECK_EQ(isicon(o.icon), 1)
    del o

#if DM_BUILD >= 1648
/proc/check_se_pixloc_constructors()
    var/pixloc/p_coords = pixloc(38, 76, 1)
    CHECK_EQ(p_coords.loc, locate(2, 3, 1))
    CHECK_EQ(p_coords.step_x, 5)
    CHECK_EQ(p_coords.step_y, 11)
    CHECK_EQ(p_coords.x, 38)
    CHECK_EQ(p_coords.y, 76)
    CHECK_EQ(p_coords.z, 1)
    var/turf/t = locate(3, 4, 1)
    var/obj/o = new(t)
    o.step_x = 6
    o.step_y = 7
    var/pixloc/p_atom = pixloc(o)
    CHECK_EQ(p_atom.loc, t)
    CHECK_EQ(p_atom.step_x, 6)
    CHECK_EQ(p_atom.step_y, 7)
    var/pixloc/p_turf = pixloc(t)
    CHECK_EQ(p_turf.loc, t)
    CHECK_EQ(p_turf.step_x, 0)
    CHECK_EQ(p_turf.step_y, 0)
    var/obj/offmap = new
    CHECK_EQ(pixloc(offmap), null)
    CHECK_EQ(offmap.pixloc, null)
    CHECK_EQ(bound_pixloc(offmap, 0), null)
    var/pixloc/p_atom_xy = pixloc(o, 30, -10)
    CHECK_EQ(p_atom_xy.loc, locate(4, 3, 1))
    CHECK_EQ(p_atom_xy.step_x, 4)
    CHECK_EQ(p_atom_xy.step_y, 29)
    var/pixloc/p_atom_vec = pixloc(o, vector(30, -10))
    CHECK_EQ(p_atom_vec.x, p_atom_xy.x)
    CHECK_EQ(p_atom_vec.y, p_atom_xy.y)
    var/pixloc/p_copy = pixloc(p_atom)
    p_copy.x += 5
    CHECK_EQ(p_copy.step_x, 11)
    CHECK_EQ(p_atom.step_x, 6)
    p_copy.x = -5
    CHECK_EQ(p_copy.x, -5)
    CHECK_EQ(p_copy.loc, locate(1, 4, 1))
    CHECK_EQ(p_copy.step_x, -6)
    var/pixloc/p_px_xy = pixloc(p_atom, 4, 5)
    CHECK_EQ(p_px_xy.step_x, 10)
    CHECK_EQ(p_px_xy.step_y, 12)
    var/pixloc/p_px_vec = pixloc(p_atom, vector(4, 5))
    CHECK_EQ(p_px_vec.x, p_px_xy.x)
    CHECK_EQ(p_px_vec.y, p_px_xy.y)
    var/pixloc/snap = o.pixloc
    snap.step_x += 12
    CHECK_EQ(o.step_x, 6)
    o.pixloc += vector(12, 0)
    CHECK_EQ(o.step_x, 18)
    o.loc = locate(4, 4, 1)
    o.step_x = 0
    o.step_y = 0
    o.bound_width = 20
    o.bound_height = 10
    var/pixloc/c_sw = bound_pixloc(o, SOUTHWEST)
    var/pixloc/c_ne = bound_pixloc(o, NORTHEAST)
    var/pixloc/c_mid = bound_pixloc(o, 0)
    var/vector/span = c_ne - c_sw
    CHECK_EQ(span.x, 20)
    CHECK_EQ(span.y, 10)
    var/vector/half = c_mid - c_sw
    CHECK_EQ(half.x, 10)
    CHECK_EQ(half.y, 5)
    del offmap
    del o

/proc/check_se_pixloc_math_and_bounds()
    var/pixloc/a = pixloc(33, 65, 1)
    var/pixloc/b = pixloc(65, 97, 1)
    var/vector/diff = b - a
    CHECK_EQ(diff.x, 32)
    CHECK_EQ(diff.y, 32)
    var/pixloc/shifted = a + vector(10, 5)
    CHECK_EQ(shifted.x, 43)
    CHECK_EQ(shifted.y, 70)
    var/pixloc/back = shifted - vector(10, 5)
    CHECK_EQ(back.x, 33)
    CHECK_EQ(back.y, 65)
    var/pixloc/mn = min(pixloc(50, 20, 1), pixloc(30, 40, 1))
    CHECK_EQ(mn.x, 30)
    CHECK_EQ(mn.y, 20)
    var/pixloc/mx = max(pixloc(50, 20, 1), pixloc(30, 40, 1))
    CHECK_EQ(mx.x, 50)
    CHECK_EQ(mx.y, 40)
    var/pixloc/cl = clamp(pixloc(10, 90, 1), pixloc(20, 30, 1), pixloc(60, 70, 1))
    CHECK_EQ(cl.x, 20)
    CHECK_EQ(cl.y, 70)
    var/pixloc/frac = pixloc(35.75, 66.25, 1)
    CHECK_EQ(floor(frac).x, 35)
    CHECK_EQ(floor(frac).y, 66)
    CHECK_EQ(ceil(frac).x, 36)
    CHECK_EQ(ceil(frac).y, 67)
    CHECK_EQ(round(frac).x, 35)
    CHECK_EQ(round(frac).y, 66)
    CHECK_EQ(round(frac, 1).x, 36)
    CHECK_EQ(round(frac, 1).y, 66)
    CHECK_EQ(round(frac, vector(0.5, 0.5)).x, 36)
    CHECK_EQ(round(frac, vector(0.5, 0.5)).y, 66.5)
    CHECK_EQ(trunc(frac).x, 35)
    CHECK_EQ(trunc(frac).y, 66)
    var/vector/rem = pixloc(37, 69, 1) % 32
    CHECK_EQ(rem.x, 5)
    CHECK_EQ(rem.y, 5)
    var/vector/modv = pixloc(37, 69, 1) %% 32
    CHECK_EQ(modv.x, 5)
    CHECK_EQ(modv.y, 5)
    CHECK_EQ(get_dir(a, b), NORTHEAST)
    var/obj/o1 = new(locate(2, 2, 1))
    var/obj/o2 = new(locate(3, 3, 1))
    var/obj/o3 = new(locate(5, 5, 1))
    var/list/point_hits = bounds(pixloc(locate(2, 2, 1), 16, 16))
    CHECK_EQ(o1 in point_hits, 1)
    CHECK_EQ(o2 in point_hits, 0)
    var/list/pair_hits = bounds(pixloc(locate(2, 2, 1), 16, 16), pixloc(locate(3, 3, 1), 16, 16))
    CHECK_EQ(o1 in pair_hits, 1)
    CHECK_EQ(o2 in pair_hits, 1)
    CHECK_EQ(o3 in pair_hits, 0)
    var/list/vec_off = bounds(o1, vector(32, 32))
    CHECK_EQ(o2 in vec_off, 1)
    CHECK_EQ(o1 in vec_off, 0)
    var/list/vec_grow = bounds(o1, vector(0, 0), vector(32, 32))
    CHECK_EQ(o1 in vec_grow, 1)
    CHECK_EQ(o2 in vec_grow, 1)
    CHECK_EQ(o3 in vec_grow, 0)
    var/list/ovec_off = obounds(o1, vector(0, 0), vector(32, 32))
    CHECK_EQ(o1 in ovec_off, 0)
    CHECK_EQ(o2 in ovec_off, 1)
    del o3
    del o2
    del o1

/proc/check_se_pixloc_fract()
    var/vector/fr = fract(pixloc(35.75, 66.25, 1))
    CHECK_EQ(istype(fr, /vector), 1)
    CHECK_EQ(fr.x, 0.75)
    CHECK_EQ(fr.y, 0.25)

/proc/check_se_vector_movement()
    var/obj/se_slider/o = new(locate(2, 2, 1))
    o.step_size = 16
    CHECK_EQ(step(o, vector(10, 0)), 1)
    CHECK_EQ(o.step_x, 10)
    CHECK_EQ(o.step_y, 0)
    CHECK_EQ(o.dir, EAST)
    CHECK_EQ(step(o, vector(26, 0)), 1)
    CHECK_EQ(o.loc, locate(3, 2, 1))
    CHECK_EQ(o.step_x, 4)
    var/obj/wall = new(locate(4, 2, 1))
    wall.density = 1
    o.loc = locate(3, 2, 1)
    o.step_x = 0
    o.bound_width = 16
    CHECK_EQ(step(o, vector(24, 0)), 1)
    CHECK_EQ(o.step_x, 16)
    CHECK_EQ(o.bumped, wall)
    CHECK_EQ(bounds_dist(o, wall), 0)
    o.bound_width = 32
    var/pixloc/jump_dest = pixloc(locate(6, 5, 1), 5, 6)
    CHECK_EQ(o.Move(jump_dest), 1)
    CHECK_EQ(o.loc, locate(6, 5, 1))
    CHECK_EQ(o.step_x, 5)
    CHECK_EQ(o.step_y, 6)
    o.Move(vector(0, 8))
    CHECK_EQ(o.step_y, 14)
    CHECK_EQ(o.dir, NORTH)
    var/vector/wv = vector(16, 0)
    var/start_x = o.pixloc.x
    walk(o, wv, 1)
    wv.x = -16
    sleep(3)
    walk(o, 0)
    CHECK_EQ(o.pixloc.x > start_x, 1)
    del wall
    del o

/proc/check_se_filters_named_remove()
    var/obj/o = new
    o.filters += filter(type = "blur", size = 2, name = "soft")
    o.filters += filter(type = "outline", size = 1, name = "ring")
    CHECK_EQ(o.filters.len, 2)
    CHECK_EQ(o.filters["soft"]:size, 2)
    CHECK_EQ(o.filters["missing"], null)
    o.filters -= "soft"
    CHECK_EQ(o.filters.len, 1)
    CHECK_EQ(o.filters["soft"], null)
    CHECK_EQ(o.filters["ring"]:size, 1)
    del o

/proc/check_se_animate_named()
    var/obj/o = new
    var/mutable_appearance/target = new
    target.icon_state = "anim_state"
    target.alpha = 90
    animate(o, appearance = target, time = 5)
    CHECK_EQ(o.icon_state, "anim_state")
    CHECK_EQ(o.alpha, 90)
    animate(o, pixel_x = 10, time = 5, tag = "slide_x")
    animate(o, pixel_y = 14, time = 5, tag = "slide_y")
    CHECK_EQ(o.pixel_x, 10)
    CHECK_EQ(o.pixel_y, 14)
    animate(o, tag = "slide_x")
    CHECK_EQ(o.pixel_x, 10)
    CHECK_EQ(o.pixel_y, 14)
    del o

/proc/check_se_icon_offsets_copy()
    var/turf/home = locate(4, 4, 1)
    var/turf/east = locate(5, 4, 1)
    var/obj/a = new(home)
    a.icon_w = 6
    a.icon_z = -5
    CHECK_EQ(bounds_dist(a, east), 0)
    CHECK_EQ(a.locs.len, 1)
    var/obj/b = new(home)
    b.appearance = a
    CHECK_EQ(b.icon_w, 6)
    CHECK_EQ(b.icon_z, -5)
    CHECK_EQ(b.pixel_w, 0)
    CHECK_EQ(b.pixel_z, 0)
    del b
    del a
#endif

/proc/check_se_containment_map_edge()
    var/turf/sw = locate(1, 1, 1)
    var/turf/ne = locate(world.maxx, world.maxy, 1)
    var/list/events = list()
    var/obj/se_trace_box/box = new(sw)
    box.events = events
    var/obj/se_trace_mover/mover = new(sw)
    mover.events = events
    mover.density = 0

    CHECK_EQ(get_step(mover, WEST), null)
    CHECK_EQ(get_step(mover, SOUTH), null)
    CHECK_EQ(step(mover, WEST), 0)
    CHECK_EQ(step(mover, SOUTH), 0)
    CHECK_EQ(mover.loc, sw)
    CHECK_EQ(mover in sw.contents, 1)
    CHECK_EQ(events.len, 0)

    box.allow_enter = 0
    CHECK_EQ(mover.Move(box), 0)
    CHECK_EQ(mover.loc, sw)
    CHECK_EQ(mover in sw.contents, 1)
    CHECK_EQ(mover in box.contents, 0)
    CHECK_EQ(events.Join(","), "enter:1")

    events.Cut()
    box.allow_enter = 1
    CHECK_EQ(mover.Move(box), 1)
    CHECK_EQ(mover.loc, box)
    CHECK_EQ(mover in box.contents, 1)
    CHECK_EQ(mover in sw.contents, 0)
    CHECK_EQ(events.Join(","), "enter:1,entered:1:1")

    events.Cut()
    box.allow_exit = 0
    CHECK_EQ(mover.Move(sw), 0)
    CHECK_EQ(mover.loc, box)
    CHECK_EQ(mover in box.contents, 1)
    CHECK_EQ(mover in sw.contents, 0)
    CHECK_EQ(events.Join(","), "exit:1:1")

    events.Cut()
    box.allow_exit = 1
    CHECK_EQ(mover.Move(sw), 1)
    CHECK_EQ(mover.loc, sw)
    CHECK_EQ(mover in sw.contents, 1)
    CHECK_EQ(mover in box.contents, 0)
    CHECK_EQ(events.Join(","), "exit:1:1,exited:1")

    events.Cut()
    CHECK_EQ(mover.Move(ne), 1)
    CHECK_EQ(mover.loc, ne)
    CHECK_EQ(mover in ne.contents, 1)
    CHECK_EQ(mover in sw.contents, 0)
    CHECK_EQ(get_step(mover, EAST), null)
    CHECK_EQ(get_step(mover, NORTH), null)
    CHECK_EQ(step(mover, EAST), 0)
    CHECK_EQ(step(mover, NORTH), 0)
    CHECK_EQ(mover.loc, ne)
    CHECK_EQ(mover in ne.contents, 1)

    mover.loc = null
    CHECK_EQ(mover.loc, null)
    CHECK_EQ(mover in ne.contents, 0)
    del mover
    del box

#include "maps_wave6_tail.dm"
