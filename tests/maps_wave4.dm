/proc/register_maps_wave4()
    test("movement/bounds/overhang_contents", /proc/test_mw4_overhang_contents, 2937893)
    test("appearance/overlays/cut_duplicate", /proc/test_mw4_overlays_cut_duplicate, 2888142)
    test("appearance/mutable/invisibility_copy", /proc/test_mw4_mutable_invisibility_copy, 2807286)
    test("appearance/initial/render_fields", /proc/test_mw4_initial_render_fields, 2644974)
    test("movement/events/uncross_veto", /proc/test_mw4_uncross_veto, 2579133)
    test("movement/events/bump_target", /proc/test_mw4_bump_target, 2385885)
    test("appearance/vars/vis_unique", /proc/test_mw4_vars_vis_unique, 2298103)
    test("appearance/color/animate_zero_alpha", /proc/test_mw4_animate_zero_alpha, 1376236)
    test("icons/insert/unfilled_dirs", /proc/test_mw4_insert_unfilled_dirs, 1115925)
    test("movement/path/walk_obstacle", /proc/test_mw4_walk_obstacle, 121120)
    test("icons/scale/after_swapcolor", /proc/test_mw4_scale_after_swapcolor, 114439)
    test("movement/flags/preserve_tile_mover", /proc/test_mw4_preserve_tile_mover, 2717579)
    test("movement/decls/compile_time_fields", /proc/test_mw4_compile_time_fields, list(2728621, 2706859, 2652827))
    test("appearance/filters/default_null_icon", /proc/test_mw4_filters_default_null_icon, 2539157)
    test("appearance/filters/parallel_offsets", /proc/test_mw4_filters_parallel_offsets, 2537487)
    test("appearance/filters/layer_offsets", /proc/test_mw4_filters_layer_offsets, 2535542)
    test("appearance/filters/iterate_untyped", /proc/test_mw4_filters_iterate_untyped, 2534466)
    test("appearance/filters/abstract_edit", /proc/test_mw4_filters_abstract_edit, 2516588)
    test("appearance/drag_pointer/constants", /proc/test_mw4_drag_pointer_constants, 2449484)
    test("appearance/snapshot/lists", /proc/test_mw4_snapshot_lists, 2431459)
    test("perception/oview/null_loc_zero", /proc/test_mw4_oview_null_zero, 2221407)
    test("perception/oview/null_loc_one", /proc/test_mw4_oview_null_one, 2273994)
    test("appearance/color/null_matrix_rows", /proc/test_mw4_color_null_matrix_rows, 2123169)
    test("appearance/mutable/dir_apply", /proc/test_mw4_mutable_dir_apply, 2117214)
    test("appearance/mutable/null_icon", /proc/test_mw4_mutable_null_icon, 2116953)
    test("appearance/initial/flags_ncc", /proc/test_mw4_initial_flags_ncc, 2080853)
    test("movement/locate/area_and_movable", /proc/test_mw4_locate_area_and_movable, list(2007448, 117909))
    test("movement/locate/wide_area_span", /proc/test_mw4_locate_wide_area_span, 2016671)
    test("appearance/image/named_layer", /proc/test_mw4_image_named_layer, 114506)
    test("spatial/bounds/null_loc_safe", /proc/test_mw4_bounds_null_loc_safe, 1613098)
    test("appearance/animate/image_finite", /proc/test_mw4_animate_image_finite, 2665761)
#if DM_VERSION == 516 && DM_BUILD >= 1665 && DM_BUILD <= 1668
    skip("appearance/mutable/vars_iterate", "mutable_appearance.vars pixloc error on 516.1665-1668", 2116980)
#else
    test("appearance/mutable/vars_iterate", /proc/test_mw4_mutable_vars_iterate, 2116980)
#endif
    test("appearance/initial/mouse_opacity", /proc/test_mw4_initial_mouse_opacity, 90626)
    test("movement/grid/step_from_turf", /proc/test_mw4_step_from_turf, 97054)
    test("perception/view/null_and_room", /proc/test_mw4_view_null_and_room, list(78610, 78202))
    test("appearance/overlay/replace_index", /proc/test_mw4_overlay_replace_index, 1904203)
    test("movement/events/cross_mob", /proc/test_mw4_cross_mob, 791527)

/obj/mw4_vis_sample
    render_target = "*mw4_rt_init"
    render_source = "*mw4_rs_init"
    vis_flags = VIS_HIDE

/obj/mw4_uncross_gate
    density = 0
    var/allow = 0
    var/list/seen

    Uncross(atom/movable/mover)
        if(seen)
            seen += mover
        return allow

/obj/mw4_bumper
    density = 1
    var/list/hits

    Bump(atom/obstacle)
        if(hits)
            hits += obstacle
        ..()

/mob/mw4_glide_zero
    glide_size = 0

/obj/mw4_half_step
    step_size = 1.5

/obj/mw4_tm_only
    appearance_flags = TILE_MOVER

/obj/mw4_tm_combo
    appearance_flags = TILE_MOVER | KEEP_TOGETHER

/obj/mw4_ncc
    appearance_flags = NO_CLIENT_COLOR

/area/mw4_zone_a
/area/mw4_zone_b

/obj/mw4_probe_item
/obj/mw4_wide64
    bound_width = 64
    bound_height = 32

/obj/mw4_mo_default
/obj/mw4_mo_two
    mouse_opacity = 2
/obj/mw4_mo_zero
    mouse_opacity = 0
/obj/mw4_mo_child
    New()
        mouse_opacity = 0
        ..()

/obj/mw4_walk_recorder
    density = 1
    var/list/visited

    Move()
        . = ..()
        if(. && visited)
            visited += loc

/proc/test_mw4_overhang_contents()
    var/turf/start = locate(2, 2, 1)
    var/turf/next = locate(3, 2, 1)
    var/turf/away = locate(5, 5, 1)
    var/obj/o = new(start)
    try
        o.bound_width = 48
        CHECK_EQ(next in o.locs, 1)
        CHECK_EQ(o in next, 1)
        CHECK_EQ(o in next.contents, 1)
        o.loc = away
        CHECK_EQ(next in o.locs, 0)
        CHECK_EQ(o in next, 0)
        CHECK_EQ(o in next.contents, 0)
    catch(var/e)
        del o
        throw e
    del o

/proc/test_mw4_overlays_cut_duplicate()
    var/obj/o = new
    var/image/a = image(icon = null, layer = 1)
    var/image/b = image(icon = null, layer = 2)
    try
        o.overlays += a
        o.overlays += b
        o.overlays += a
        o.overlays.Cut(1, 2)
        var/list/ov = list()
        for(var/x in o.overlays)
            ov += x:layer
        CHECK_EQ(ov.Join(","), "2,1")

        o.underlays += a
        o.underlays += b
        o.underlays += a
        o.underlays.Cut(1, 2)
        var/list/un = list()
        for(var/x in o.underlays)
            un += x:layer
        CHECK_EQ(un.Join(","), "2,1")
    catch(var/e)
        del o
        throw e
    del o

/proc/test_mw4_mutable_invisibility_copy()
    var/obj/zero_o = new
    var/obj/nz_o = new
    var/obj/rec = new
    try
        zero_o.invisibility = 0
        var/mutable_appearance/z_atom = new(zero_o)
        var/mutable_appearance/z_raw = new(zero_o.appearance)
        CHECK_EQ(z_atom.invisibility, 0)
        CHECK_EQ(z_atom.vars["invisibility"], 0)
        CHECK_EQ(z_raw.invisibility, 0)
        CHECK_EQ(z_raw.vars["invisibility"], 0)

        nz_o.invisibility = 31
        var/mutable_appearance/nz_atom = new(nz_o)
        var/mutable_appearance/nz_raw = new(nz_o.appearance)
        CHECK_EQ(nz_atom.invisibility, 31)
        CHECK_EQ(nz_atom.vars["invisibility"], 31)
        CHECK_EQ(nz_raw.invisibility, 31)
        CHECK_EQ(nz_raw.vars["invisibility"], 31)

        // Explicit zero reset and deprecated visibility comparison when present in vars
        nz_atom.invisibility = 0
        CHECK_EQ(nz_atom.invisibility, 0)
        if(("visibility" in zero_o.vars) && ("visibility" in z_atom.vars))
            CHECK_EQ(z_atom.vars["visibility"], zero_o.vars["visibility"])
            CHECK_EQ(z_raw.vars["visibility"], zero_o.vars["visibility"])

        rec.appearance = nz_raw
        CHECK_EQ(rec.invisibility, 31)
        rec.appearance = z_atom
        CHECK_EQ(rec.invisibility, 0)
    catch(var/e)
        del zero_o
        del nz_o
        del rec
        throw e
    del zero_o
    del nz_o
    del rec

/proc/test_mw4_initial_render_fields()
    var/obj/mw4_vis_sample/T = /obj/mw4_vis_sample
    var/obj/mw4_vis_sample/o = new
    try
        CHECK_EQ(initial(T.render_target), "*mw4_rt_init")
        CHECK_EQ(initial(T.render_source), "*mw4_rs_init")
        CHECK_EQ(initial(T.vis_flags), VIS_HIDE)
        CHECK_EQ(initial(o.render_target), "*mw4_rt_init")
        CHECK_EQ(initial(o.render_source), "*mw4_rs_init")
        CHECK_EQ(initial(o.vis_flags), VIS_HIDE)
    catch(var/e)
        del o
        throw e
    del o

/proc/test_mw4_uncross_veto()
    var/turf/start = locate(4, 4, 1)
    var/turf/east_t = locate(5, 4, 1)
    var/turf/ne_t = locate(5, 5, 1)
    var/obj/mw4_uncross_gate/gate = new(start)
    var/obj/mover = new(start)
    gate.seen = list()
    try
        gate.allow = 0
        CHECK_EQ(mover.Move(east_t), 0)
        CHECK_EQ(mover.loc, start)
        CHECK_EQ(gate.seen.len, 1)
        CHECK_EQ(gate.seen[1], mover)

        gate.seen = list()
        CHECK_EQ(mover.Move(ne_t), 0)
        CHECK_EQ(mover.loc, start)
        CHECK_EQ(gate.seen.len, 1)
        CHECK_EQ(gate.seen[1], mover)

        gate.seen = list()
        gate.allow = 1
        CHECK_EQ(!!mover.Move(east_t), 1)
        CHECK_EQ(mover.loc, east_t)
        CHECK_EQ(gate.seen.len, 1)
        CHECK_EQ(gate.seen[1], mover)
    catch(var/e)
        del mover
        del gate
        throw e
    del mover
    del gate

/proc/test_mw4_bump_target()
    var/turf/center = locate(5, 5, 1)
    var/turf/west_t = locate(4, 5, 1)
    var/turf/south_t = locate(5, 4, 1)
    var/turf/east_t = locate(6, 5, 1)
    var/orig_w = west_t.density
    var/orig_s = south_t.density
    var/orig_e = east_t.density
    var/obj/mw4_bumper/m = new(center)
    var/obj/blocker = new(west_t)
    blocker.density = 1
    try
        // Dense turf obstacles west, south, east
        blocker.loc = null
        west_t.density = 1
        m.hits = list()
        CHECK_EQ(step(m, WEST), 0)
        CHECK_EQ(m.loc, center)
        CHECK_EQ(m.hits.len, 1)
        CHECK_EQ(m.hits[1], west_t)
        west_t.density = 0

        south_t.density = 1
        m.hits = list()
        CHECK_EQ(step(m, SOUTH), 0)
        CHECK_EQ(m.loc, center)
        CHECK_EQ(m.hits.len, 1)
        CHECK_EQ(m.hits[1], south_t)
        south_t.density = 0

        east_t.density = 1
        m.hits = list()
        CHECK_EQ(step(m, EAST), 0)
        CHECK_EQ(m.loc, center)
        CHECK_EQ(m.hits.len, 1)
        CHECK_EQ(m.hits[1], east_t)
        east_t.density = 0

        // Dense smaller object flush on entry edge (west & south)
        blocker.bound_width = 16
        blocker.bound_height = 16
        blocker.loc = west_t
        blocker.step_x = 16
        m.hits = list()
        CHECK_EQ(step(m, WEST), 0)
        CHECK_EQ(m.loc, center)
        CHECK_EQ(m.hits.len, 1)
        CHECK_EQ(m.hits[1], blocker)

        blocker.loc = south_t
        blocker.step_x = 0
        blocker.step_y = 16
        m.hits = list()
        CHECK_EQ(step(m, SOUTH), 0)
        CHECK_EQ(m.loc, center)
        CHECK_EQ(m.hits.len, 1)
        CHECK_EQ(m.hits[1], blocker)
    catch(var/e)
        west_t.density = orig_w
        south_t.density = orig_s
        east_t.density = orig_e
        del blocker
        del m
        throw e
    west_t.density = orig_w
    south_t.density = orig_s
    east_t.density = orig_e
    del blocker
    del m

/proc/test_mw4_vars_vis_unique()
    var/turf/t = locate(2, 2, 1)
    var/obj/o = new(t)
    try
        var/t_vc = 0
        var/t_vl = 0
        for(var/v in t.vars)
            if(v == "vis_contents")
                t_vc++
            if(v == "vis_locs")
                t_vl++
        CHECK_EQ(t_vc, 1)
        CHECK_EQ(t_vl, 1)
        CHECK_EQ(t.vars["vis_contents"] == t.vis_contents, 1)
        CHECK_EQ(t.vars["vis_locs"] == t.vis_locs, 1)

        var/o_vc = 0
        var/o_vl = 0
        for(var/v in o.vars)
            if(v == "vis_contents")
                o_vc++
            if(v == "vis_locs")
                o_vl++
        CHECK_EQ(o_vc, 1)
        CHECK_EQ(o_vl, 1)
        CHECK_EQ(o.vars["vis_contents"] == o.vis_contents, 1)
        CHECK_EQ(o.vars["vis_locs"] == o.vis_locs, 1)
    catch(var/e)
        del o
        throw e
    del o

/proc/test_mw4_animate_zero_alpha()
    var/obj/a = new
    var/obj/b = new
    try
        a.alpha = 255
        b.alpha = 255
        animate(a, color = "#204060", alpha = 0, time = 0)
        animate(b, color = "#204060", alpha = 1, time = 0)
        CHECK_EQ(a.alpha, 0)
        CHECK_EQ(b.alpha, 1)
        a.alpha = 255
        b.alpha = 255
        CHECK_EQ(a.color, "#204060")
        CHECK_EQ(b.color, "#204060")
    catch(var/e)
        del a
        del b
        throw e
    del a
    del b

/proc/test_mw4_insert_unfilled_dirs()
    var/icon/base = icon('isolated/grid.gif')
    var/icon/north_f = icon('isolated/grid.gif')
    north_f.DrawBox("#ff0000", 1, 1, 2, 3)
    var/icon/south_f = icon('isolated/grid.gif')
    south_f.DrawBox("#00ff00", 1, 1, 2, 3)
    var/icon/east_f = icon('isolated/grid.gif')
    east_f.DrawBox("#0000ff", 1, 1, 2, 3)
    base.Insert(north_f, "partial", NORTH, 1)
    base.Insert(south_f, "partial", SOUTH, 1)
    CHECK_EQ(base.GetPixel(1, 1, "partial", NORTH, 1), "#ff0000")
    CHECK_EQ(base.GetPixel(1, 1, "partial", SOUTH, 1), "#00ff00")
    CHECK_EQ(base.GetPixel(1, 1, "partial", EAST, 1), null)
    CHECK_EQ(base.GetPixel(2, 3, "partial", EAST, 1), null)
    CHECK_EQ(base.GetPixel(1, 1, "partial", WEST, 1), null)
    CHECK_EQ(base.GetPixel(2, 3, "partial", WEST, 1), null)
    base.Insert(east_f, "partial", EAST, 1)
    CHECK_EQ(base.GetPixel(1, 1, "partial", EAST, 1), "#0000ff")
    CHECK_EQ(base.GetPixel(1, 1, "partial", WEST, 1), null)

/proc/test_mw4_walk_obstacle()
    var/turf/start = locate(2, 4, 1)
    var/turf/block_t = locate(4, 4, 1)
    var/turf/goal = locate(6, 4, 1)
    var/obj/mw4_walk_recorder/m = new(start)
    var/obj/wall = new(block_t)
    wall.density = 1
    m.visited = list()
    try
        walk_to(m, goal, 0, 1)
        var/ticks = 0
        while(ticks < 20 && m.loc != goal)
            sleep(1)
            ticks++
        walk(m, 0)
        CHECK_EQ(m.loc, goal)
        CHECK_EQ(block_t in m.visited, 0)
    catch(var/e)
        walk(m, 0)
        del wall
        del m
        throw e
    del wall
    del m

/proc/test_mw4_scale_after_swapcolor()
    var/icon/ico = icon('isolated/grid.gif')
    ico.DrawBox("#102030", 1, 1, 2, 3)
    ico.SwapColor("#102030", "#405060")
    ico.Scale(8, 4)
    CHECK_EQ(ico.Width(), 8)
    CHECK_EQ(ico.Height(), 4)
    CHECK_EQ(ico.GetPixel(8, 4), "#405060")
    ico.Scale(3, 6)
    CHECK_EQ(ico.Width(), 3)
    CHECK_EQ(ico.Height(), 6)
    CHECK_EQ(ico.GetPixel(3, 6), "#405060")

/proc/test_mw4_preserve_tile_mover()
    var/obj/o = new
    var/obj/plain = new
    try
        o.appearance_flags = TILE_MOVER | KEEP_TOGETHER
        var/expected = o.appearance_flags
        o.gender = NEUTER
        CHECK_EQ(o.appearance_flags, expected)
        o.gender = FEMALE
        CHECK_EQ(o.appearance_flags, expected)
        o.density = 1
        CHECK_EQ(o.appearance_flags, expected)
        o.density = 0
        CHECK_EQ(o.appearance_flags, expected)
        plain.gender = FEMALE
        CHECK_EQ(plain.appearance_flags, 0)
    catch(var/e)
        del o
        del plain
        throw e
    del o
    del plain

/proc/test_mw4_compile_time_fields()
    var/mob/mw4_glide_zero/m = new
    var/obj/mw4_half_step/s = new
    var/obj/mw4_tm_only/t1 = new
    var/obj/mw4_tm_combo/t2 = new
    try
        CHECK_EQ(m.glide_size, 0)
        CHECK_EQ(s.step_size, 1.5)
        CHECK_EQ(t1.appearance_flags, TILE_MOVER)
        CHECK_EQ(t2.appearance_flags, TILE_MOVER | KEEP_TOGETHER)
    catch(var/e)
        del m
        del s
        del t1
        del t2
        throw e
    del m
    del s
    del t1
    del t2

/proc/test_mw4_filters_default_null_icon()
    var/fa = filter(type = "alpha")
    var/fd = filter(type = "displace")
    var/fl = filter(type = "layer")
    var/fa_n = filter(type = "alpha", icon = null)
    var/fa_g = filter(type = "alpha", icon = 'isolated/grid.gif')
    var/obj/o = new
    try
        CHECK_EQ(isnull(fa:icon), 1)
        CHECK_EQ(isnull(fd:icon), 1)
        CHECK_EQ(isnull(fl:icon), 1)
        CHECK_EQ(isnull(fa_n:icon), 1)
        CHECK_EQ(isicon(fa_g:icon), 1)
        o.filters += fa
        o.filters += fd
        o.filters += fl
        o.filters += fa_n
        o.filters += fa_g
        CHECK_EQ(isnull(o.filters[1]:icon), 1)
        CHECK_EQ(isnull(o.filters[2]:icon), 1)
        CHECK_EQ(isnull(o.filters[3]:icon), 1)
        CHECK_EQ(isnull(o.filters[4]:icon), 1)
        CHECK_EQ(isicon(o.filters[5]:icon), 1)
    catch(var/e)
        del o
        throw e
    del o

/proc/test_mw4_filters_parallel_offsets()
    var/obj/o = new
    try
        o.filters += filter(type = "drop_shadow", x = 1, y = 2, size = 1)
        o.filters += filter(type = "drop_shadow", x = 3, y = 4, size = 1)
        var/f1 = o.filters[1]
        var/f2 = o.filters[2]
        animate(f1, x = 10, time = 5)
        animate(f2, x = -10, time = 5, flags = ANIMATION_PARALLEL)
        CHECK_EQ(o.filters[1]:x, 10)
        CHECK_EQ(o.filters[1]:y, 2)
        CHECK_EQ(o.filters[2]:x, -10)
        CHECK_EQ(o.filters[2]:y, 4)
        animate(f1)
        animate(f2)
    catch(var/e)
        del o
        throw e
    del o

/proc/test_mw4_filters_layer_offsets()
    var/obj/o = new
    try
        var/fl = filter(type = "layer", x = 3, y = -5)
        CHECK_EQ(fl:x, 3)
        CHECK_EQ(fl:y, -5)
        o.filters += fl
        var/af = o.filters[1]
        CHECK_EQ(af:x, 3)
        CHECK_EQ(af:y, -5)
        af:x = -7
        CHECK_EQ(o.filters[1]:x, -7)
        CHECK_EQ(o.filters[1]:y, -5)
        af:y = 9
        CHECK_EQ(o.filters[1]:x, -7)
        CHECK_EQ(o.filters[1]:y, 9)
    catch(var/e)
        del o
        throw e
    del o

/proc/test_mw4_filters_iterate_untyped()
    var/obj/o = new
    try
        o.filters += filter(type = "blur", size = 2)
        o.filters += filter(type = "outline", size = 1)
        var/list/seen = list()
        for(var/f in o.filters)
            seen += f:type
        CHECK_EQ(seen.len, 2)
        CHECK_EQ(seen[1], o.filters[1]:type)
        CHECK_EQ(seen[2], o.filters[2]:type)
        CHECK_EQ(seen.Join(","), "blur,outline")
    catch(var/e)
        del o
        throw e
    del o

/proc/test_mw4_filters_abstract_edit()
    var/obj/o = new
    var/obj/ctrl = new
    try
        // Typed standalone filter edited before attachment, then after installation
        var/dm_filter/f = filter(type = "drop_shadow", size = 2)
        CHECK_EQ(f.size, 2)
        f.size = 4
        CHECK_EQ(f.size, 4)
        o.filters += f
        var/dm_filter/installed = o.filters[1]
        CHECK_EQ(installed.size, 4)
        installed.size = 6
        CHECK_EQ(installed.size, 6)
        CHECK_EQ(o.filters[1]:size, 6)

        // Attached control: second typed filter edited only after attachment
        var/dm_filter/f2 = filter(type = "drop_shadow", size = 2)
        CHECK_EQ(f2.size, 2)
        ctrl.filters += f2
        var/dm_filter/attached = ctrl.filters[1]
        CHECK_EQ(attached.size, 2)
        attached.size = 6
        CHECK_EQ(attached.size, 6)
        CHECK_EQ(ctrl.filters[1]:size, 6)
    catch(var/e)
        del o
        del ctrl
        throw e
    del o
    del ctrl

/proc/test_mw4_drag_pointer_constants()
    var/mob/m = new
    try
        m.mouse_drag_pointer = MOUSE_ACTIVE_POINTER
        CHECK_EQ(isnum(m.mouse_drag_pointer), 1)
        CHECK_EQ(m.mouse_drag_pointer, MOUSE_ACTIVE_POINTER)
        CHECK_EQ(json_encode(m.mouse_drag_pointer), "1")
        m.mouse_drag_pointer = MOUSE_INACTIVE_POINTER
        CHECK_EQ(isnum(m.mouse_drag_pointer), 1)
        CHECK_EQ(m.mouse_drag_pointer, MOUSE_INACTIVE_POINTER)
        CHECK_EQ(json_encode(m.mouse_drag_pointer), "0")
        m.mouse_drag_pointer = MOUSE_ACTIVE_POINTER
        CHECK_EQ(json_encode(m.mouse_drag_pointer), "1")
    catch(var/e)
        del m
        throw e
    del m

/proc/test_mw4_snapshot_lists()
    var/obj/o = new
    var/obj/holder = new
    try
        o.overlays += image(icon = null, icon_state = "ov_mark")
        o.underlays += image(icon = null, icon_state = "un_mark")
        var/image/snap = o.appearance
        CHECK_EQ(length(snap.overlays), 1)
        CHECK_EQ(snap.overlays[1]:icon_state, "ov_mark")
        CHECK_EQ(length(snap.underlays), 1)
        CHECK_EQ(snap.underlays[1]:icon_state, "un_mark")
        CHECK_EQ(length(snap.verbs), 0)

        holder.overlays += o
        var/imm = holder.overlays[1]
        CHECK_EQ(length(imm:overlays), 1)
        CHECK_EQ(length(imm:underlays), 1)
        CHECK_EQ(length(imm:verbs), 0)
    catch(var/e)
        del o
        del holder
        throw e
    del o
    del holder

/proc/test_mw4_oview_null_zero()
    var/mob/m = new(null)
    try
        CHECK_EQ(m in view(0, m), 1)
        CHECK_EQ(m in oview(0, m), 0)
        m.loc = locate(4, 4, 1)
        CHECK_EQ(m in view(0, m), 1)
        CHECK_EQ(m in oview(0, m), 0)
        m.loc = null
        CHECK_EQ(m in view(0, m), 1)
        CHECK_EQ(m in oview(0, m), 0)
    catch(var/e)
        del m
        throw e
    del m

/proc/test_mw4_oview_null_one()
    var/mob/m = new(null)
    var/obj/mark = new(locate(5, 4, 1))
    try
        CHECK_EQ(m in oview(1, m), 0)
        m.loc = locate(4, 4, 1)
        CHECK_EQ(mark in oview(1, m), 1)
        CHECK_EQ(m in oview(1, m), 0)
        m.loc = null
        CHECK_EQ(m in oview(1, m), 0)
    catch(var/e)
        del mark
        del m
        throw e
    del mark
    del m

/proc/test_mw4_color_null_matrix_rows()
    var/obj/o = new
    try
        o.color = list(2,0,0,0, 0,2,0,0, 0,0,2,0, 0,0,0,2, 0,0,0,0)
        o.color = list(null, null, null, "#0000", "#000f")
        var/list/c = o.color
        CHECK_EQ(islist(c), 1)
        CHECK_EQ(c.len, 20)
        CHECK_EQ(c.Join(","), "1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,0,0,0,0,1")
    catch(var/e)
        del o
        throw e
    del o

/proc/test_mw4_mutable_dir_apply()
    var/obj/o = new
    try
        o.dir = EAST
        var/mutable_appearance/ma = new(o)
        var/imm = o.appearance
        CHECK_EQ(ma.dir, EAST)
        o.dir = SOUTH
        o.appearance = imm
        CHECK_EQ(o.dir, SOUTH)
        o.appearance = ma
        CHECK_EQ(o.dir, EAST)
        CHECK_EQ(o.appearance:dir, EAST)
    catch(var/e)
        del o
        throw e
    del o

/proc/test_mw4_mutable_null_icon()
    var/icon/unused = 'isolated/grid.gif'
    var/mob/m = new
    var/obj/rec = new
    try
        var/mutable_appearance/ma = new(m)
        CHECK_EQ(isnull(ma.icon), 1)
        ma.icon = unused
        CHECK_EQ(isicon(ma.icon), 1)
        ma.icon = null
        CHECK_EQ(isnull(ma.icon), 1)
        rec.icon = unused
        rec.appearance = ma
        CHECK_EQ(isnull(rec.icon), 1)
    catch(var/e)
        del m
        del rec
        throw e
    del m
    del rec

/proc/test_mw4_initial_flags_ncc()
    var/obj/mw4_ncc/o = new
    try
        CHECK_EQ(o.appearance_flags, NO_CLIENT_COLOR)
        CHECK_EQ(initial(o.appearance_flags), NO_CLIENT_COLOR)
        o.appearance_flags = 0
        CHECK_EQ(o.appearance_flags, 0)
        CHECK_EQ(initial(o.appearance_flags), NO_CLIENT_COLOR)
    catch(var/e)
        del o
        throw e
    del o

/proc/test_mw4_locate_area_and_movable()
    var/turf/t = locate(8, 2, 1)
    var/turf/t2 = locate(9, 2, 1)
    var/area/orig = t.loc
    var/area/mw4_zone_a/a = new
    var/obj/mw4_probe_item/o
    var/mob/m
    var/obj/o2
    try
        a.contents += t
        o = new(t)
        CHECK_EQ(locate(/obj/mw4_probe_item) in a, o)
        CHECK_EQ(locate(/obj/mw4_probe_item) in t, o)
        CHECK_EQ(locate(/obj/mw4_probe_item) in world, o)
        var/found = null
        for(var/obj/mw4_probe_item/x in a)
            found = x
        CHECK_EQ(found, o)

        m = new(t2)
        CHECK_EQ(locate(/atom/movable) in t2, m)
        CHECK_EQ(locate(/obj) in t2, null)
        del m
        o2 = new(t2)
        CHECK_EQ(locate(/atom/movable) in t2, o2)
    catch(var/e)
        orig.contents += t
        del o
        del m
        del o2
        del a
        throw e
    orig.contents += t
    del o
    del m
    del o2
    del a

/proc/test_mw4_locate_wide_area_span()
    var/turf/ta = locate(7, 3, 1)
    var/turf/tb = locate(8, 3, 1)
    var/turf/tc = locate(6, 3, 1)
    var/area/orig_a = ta.loc
    var/area/orig_b = tb.loc
    var/area/orig_c = tc.loc
    var/area/mw4_zone_a/aa = new
    var/area/mw4_zone_b/ab = new
    var/obj/mw4_wide64/o
    try
        aa.contents += tc
        aa.contents += ta
        ab.contents += tb
        o = new(ta)
        CHECK_EQ(o.loc.loc, aa)
        CHECK_EQ(tb in o.locs, 1)
        CHECK_EQ(locate(/obj/mw4_wide64) in ab, o)
        var/loop_cnt = 0
        for(var/obj/mw4_wide64/x in ab)
            if(x == o)
                loop_cnt++
        CHECK_EQ(loop_cnt, 1)
        o.loc = tc
        CHECK_EQ(locate(/obj/mw4_wide64) in ab, null)
        loop_cnt = 0
        for(var/obj/mw4_wide64/x in ab)
            if(x == o)
                loop_cnt++
        CHECK_EQ(loop_cnt, 0)
    catch(var/e)
        orig_c.contents += tc
        orig_a.contents += ta
        orig_b.contents += tb
        del o
        del aa
        del ab
        throw e
    orig_c.contents += tc
    orig_a.contents += ta
    orig_b.contents += tb
    del o
    del aa
    del ab

/proc/test_mw4_image_named_layer()
    var/image/i1 = image('isolated/grid.gif', "idle", layer = 5)
    var/image/i2 = image('isolated/grid.gif', null, "idle", 5)
    CHECK_EQ(i1.icon_state, "idle")
    CHECK_EQ(i1.layer, 5)
    CHECK_EQ(isnull(i1.loc), 1)
    CHECK_EQ(i2.icon_state, "idle")
    CHECK_EQ(i2.layer, 5)
    CHECK_EQ(isnull(i2.loc), 1)

/proc/test_mw4_bounds_null_loc_safe()
    var/obj/o = new(null)
    try
        var/ok_b = 0
        var/ok_ob = 0
        try
            var/b1 = bounds(o)
            ok_b = (isnull(b1) || (islist(b1) && length(b1) == 0))
        catch(var/exception/e1)
            ok_b = (DM_BUILD >= 1648 && trimtext(e1.name) == "invalid bounds")
        try
            var/b2 = obounds(o)
            ok_ob = (isnull(b2) || (islist(b2) && length(b2) == 0))
        catch(var/exception/e2)
            ok_ob = (DM_BUILD >= 1648 && trimtext(e2.name) == "invalid bounds")
        CHECK_EQ(ok_b, 1)
        CHECK_EQ(ok_ob, 1)
        o.loc = locate(4, 4, 1)
        CHECK_EQ(o in bounds(o), 1)
        CHECK_EQ(o in obounds(o), 0)
    catch(var/e)
        del o
        throw e
    del o

/proc/test_mw4_animate_image_finite()
    var/image/img = image(icon = null, loc = locate(2, 2, 1))
    var/image/ctrl = image(icon = null, loc = locate(2, 2, 1))
    animate(img, alpha = 128, time = 3)
    animate(img, alpha = 64, time = 2)
    CHECK_EQ(img.alpha, 64)
    CHECK_EQ(ctrl.alpha, 255)
    animate(img)

/proc/test_mw4_mutable_vars_iterate()
    var/mutable_appearance/ma = new
    var/obj/o = new
    try
        var/seen = 0
        for(var/v in ma.vars)
            var/val = ma.vars[v]
            if(!isnull(val))
                seen++
        CHECK_EQ(seen > 0, 1)
        ma.pixel_x = 12
        o.appearance = ma
        CHECK_EQ(o.pixel_x, 12)
    catch(var/e)
        del o
        throw e
    del o

/proc/test_mw4_initial_mouse_opacity()
    var/obj/mw4_mo_default/d = new
    var/obj/mw4_mo_two/t = new
    var/obj/mw4_mo_zero/z = new
    var/obj/mw4_mo_child/c = new
    try
        CHECK_EQ(initial(d.mouse_opacity), 1)
        CHECK_EQ(initial(t.mouse_opacity), 2)
        CHECK_EQ(initial(z.mouse_opacity), 0)
        CHECK_EQ(isnum(initial(z.mouse_opacity)), 1)
        CHECK_EQ(c.mouse_opacity, 0)
        CHECK_EQ(initial(c.mouse_opacity), 1)
    catch(var/e)
        del d
        del t
        del z
        del c
        throw e
    del d
    del t
    del z
    del c

/proc/test_mw4_step_from_turf()
    var/turf/start = locate(2, 6, 1)
    var/turf/mid = locate(3, 6, 1)
    var/turf/goal = locate(5, 6, 1)
    var/obj/wall = new(mid)
    wall.density = 0
    var/mob/m
    try
        CHECK_EQ(get_step_to(start, goal), mid)
        m = new(start)
        m.density = 1
        CHECK_EQ(get_step_to(m, goal), mid)
        wall.density = 1
        var/turf/around = get_step_to(m, goal)
        CHECK_EQ(istype(around, /turf) && around != mid, 1)
    catch(var/e)
        del wall
        del m
        throw e
    del wall
    del m

/proc/test_mw4_view_null_and_room()
    var/mob/m = new(null)
    var/obj/inside = new(m)
    var/obj/o_ctr = new(null)
    var/obj/o_in = new(o_ctr)
    var/area/room = new
    var/area/other = new
    var/mob/m2 = new(room)
    try
        var/list/v0 = view(0, m)
        var/cm = 0
        var/ci = 0
        for(var/x in v0)
            if(x == m)
                cm++
            if(x == inside)
                ci++
        CHECK_EQ(cm, 1)
        CHECK_EQ(ci, 1)

        var/list/vo = view(0, o_ctr)
        var/co = 0
        var/coi = 0
        for(var/x in vo)
            if(x == o_ctr)
                co++
            if(x == o_in)
                coi++
        CHECK_EQ(co, 1)
        CHECK_EQ(coi, 1)

        CHECK_EQ(m2.loc, room)
        CHECK_EQ(room in view(0, m2), 1)
        CHECK_EQ(room in oview(0, m2), 1)
        CHECK_EQ(room in range(0, m2), 1)
        CHECK_EQ(room in orange(0, m2), 1)
        CHECK_EQ(other in view(0, m2), 0)
    catch(var/e)
        del inside
        del m
        del o_in
        del o_ctr
        del m2
        del room
        del other
        throw e
    del inside
    del m
    del o_in
    del o_ctr
    del m2
    del room
    del other

/proc/test_mw4_overlay_replace_index()
    var/obj/o = new
    try
        var/image/a = image(icon = null, icon_state = "A")
        var/image/b = image(icon = null, icon_state = "B")
        var/image/c = image(icon = null, icon_state = "C")
        var/image/d = image(icon = null, icon_state = "D")
        o.overlays += a
        o.overlays += b
        o.overlays += c

        // Direct indexed replacement (1904203): expected to succeed and yield A, D, C
        CHECK_CALL(o.overlays[2] = d)
        CHECK_EQ(o.overlays.len, 3)
        var/direct_s1 = o.overlays[1]:icon_state
        var/direct_s2 = o.overlays[2]:icon_state
        var/direct_s3 = o.overlays[3]:icon_state
        CHECK_EQ(direct_s1, "A")
        CHECK_EQ(direct_s2, "D")
        CHECK_EQ(direct_s3, "C")

        // Separate copied-list workaround control with source mutation independence
        var/list/copy = o.overlays.Copy()
        copy[2] = d
        o.overlays = copy
        d.icon_state = "MUTATED"
        CHECK_EQ(o.overlays.len, 3)
        CHECK_EQ(o.overlays[1]:icon_state, "A")
        CHECK_EQ(o.overlays[2]:icon_state, "D")
        CHECK_EQ(o.overlays[3]:icon_state, "C")
    catch(var/e)
        del o
        throw e
    del o

/obj/mw4_cross_sensor
    density = 0
    var/cross_cnt = 0
    var/crossed = 0
    var/uncrossed = 0
    var/atom/movable/last_cross
    var/atom/movable/last_crossed
    var/atom/movable/last_uncrossed

    Cross(atom/movable/o)
        cross_cnt++
        last_cross = o
        return 1

    Crossed(atom/movable/o)
        crossed++
        last_crossed = o
        ..()

    Uncrossed(atom/movable/o)
        uncrossed++
        last_uncrossed = o
        ..()

/mob/mw4_cross_mob_sensor
    density = 0
    var/cross_cnt = 0
    var/crossed = 0
    var/uncrossed = 0
    var/atom/movable/last_cross
    var/atom/movable/last_crossed
    var/atom/movable/last_uncrossed

    Cross(atom/movable/o)
        cross_cnt++
        last_cross = o
        return 1

    Crossed(atom/movable/o)
        crossed++
        last_crossed = o
        ..()

    Uncrossed(atom/movable/o)
        uncrossed++
        last_uncrossed = o
        ..()

/mob/mw4_cross_mob_sensor/stepped
    step_size = 32

/obj/mw4_cross_mover
    density = 1

/obj/mw4_cross_mover_stepped
    density = 1
    step_size = 32

/mob/mw4_default_mob
    density = 1

/mob/mw4_stepped_mob
    density = 1
    step_size = 32

/proc/test_mw4_cross_mob()
    var/turf/t1 = locate(3, 5, 1)
    var/turf/t2 = locate(4, 5, 1)
    var/turf/t3 = locate(5, 5, 1)
    var/obj/mw4_cross_sensor/s = new(t2)
    var/mob/mw4_default_mob/m_def = new(t1)
    var/mob/mw4_stepped_mob/m_step = new(null)
    var/mob/mw4_cross_mob_sensor/ms_def = new(null)
    var/mob/mw4_cross_mob_sensor/stepped/ms_step = new(null)
    var/obj/mw4_cross_mover/o_def = new(null)
    var/obj/mw4_cross_mover_stepped/o_step = new(null)
    try
        // Object control crossed by default and explicitly stepped mobs
        CHECK_EQ(step(m_def, EAST), 1)
        CHECK_EQ(m_def.loc, t2)
        CHECK_EQ(s.cross_cnt, 1)
        CHECK_EQ(s.last_cross, m_def)
        CHECK_EQ(s.crossed, 1)
        CHECK_EQ(s.last_crossed, m_def)
        CHECK_EQ(s.uncrossed, 0)
        CHECK_EQ(step(m_def, EAST), 1)
        CHECK_EQ(m_def.loc, t3)
        CHECK_EQ(s.crossed, 1)
        CHECK_EQ(s.uncrossed, 1)
        CHECK_EQ(s.last_uncrossed, m_def)
        m_def.loc = null

        s.cross_cnt = 0
        s.crossed = 0
        s.uncrossed = 0
        s.last_cross = null
        s.last_crossed = null
        s.last_uncrossed = null
        m_step.loc = t1
        CHECK_EQ(step(m_step, EAST), 1)
        CHECK_EQ(m_step.loc, t2)
        CHECK_EQ(s.cross_cnt, 1)
        CHECK_EQ(s.last_cross, m_step)
        CHECK_EQ(s.crossed, 1)
        CHECK_EQ(s.last_crossed, m_step)
        CHECK_EQ(s.uncrossed, 0)
        CHECK_EQ(step(m_step, EAST), 1)
        CHECK_EQ(m_step.loc, t3)
        CHECK_EQ(s.crossed, 1)
        CHECK_EQ(s.uncrossed, 1)
        CHECK_EQ(s.last_uncrossed, m_step)
        m_step.loc = null
        s.loc = null

        // Stationary non-dense mob (step_size unset) receiving Cross/Crossed/Uncrossed
        ms_def.loc = t2
        o_def.loc = t1
        CHECK_EQ(step(o_def, EAST), 1)
        CHECK_EQ(o_def.loc, t2)
        CHECK_EQ(ms_def.cross_cnt, 1)
        CHECK_EQ(ms_def.last_cross, o_def)
        CHECK_EQ(ms_def.crossed, 1)
        CHECK_EQ(ms_def.last_crossed, o_def)
        CHECK_EQ(ms_def.uncrossed, 0)
        CHECK_EQ(step(o_def, EAST), 1)
        CHECK_EQ(o_def.loc, t3)
        CHECK_EQ(ms_def.crossed, 1)
        CHECK_EQ(ms_def.uncrossed, 1)
        CHECK_EQ(ms_def.last_uncrossed, o_def)
        o_def.loc = null
        ms_def.loc = null

        // Contrast: stationary non-dense mob with explicit step_size = 32
        ms_step.loc = t2
        o_step.loc = t1
        CHECK_EQ(step(o_step, EAST), 1)
        CHECK_EQ(o_step.loc, t2)
        CHECK_EQ(ms_step.cross_cnt, 1)
        CHECK_EQ(ms_step.last_cross, o_step)
        CHECK_EQ(ms_step.crossed, 1)
        CHECK_EQ(ms_step.last_crossed, o_step)
        CHECK_EQ(ms_step.uncrossed, 0)
        CHECK_EQ(step(o_step, EAST), 1)
        CHECK_EQ(o_step.loc, t3)
        CHECK_EQ(ms_step.crossed, 1)
        CHECK_EQ(ms_step.uncrossed, 1)
        CHECK_EQ(ms_step.last_uncrossed, o_step)
    catch(var/e)
        del m_def
        del m_step
        del ms_def
        del ms_step
        del o_def
        del o_step
        del s
        throw e
    del m_def
    del m_step
    del ms_def
    del ms_step
    del o_def
    del o_step
    del s
