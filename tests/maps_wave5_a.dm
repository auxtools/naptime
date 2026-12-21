// Maps Sub-Wave A: 33 main-world appearance, color-matrix, animation, filter, and icon tests.
// Hooked from tests/appearance.dm via #include "maps_wave5_a.dm" and register_maps_wave5_a().

/obj/ma_rgb_10
    color = list(1, 0, 0,  0, 1, 0,  0, 0, 1,  0.25)

/obj/ma_rgb_11
    color = list(1, 0, 0,  0, 1, 0,  0, 0, 1,  0.25, 0.5)

/obj/ma_rgb_12
    color = list(1, 0, 0,  0, 1, 0,  0, 0, 1,  0.25, 0.5, 0.75)

/proc/register_maps_wave5_a()
    // Snapshot edits
    test("appearance/maptext/overlay_independent", /proc/ma_maptext_overlay_independent, 1376226)
    test("appearance/overlays/remove_modified_appearance", /proc/ma_overlays_remove_modified_appearance, 2909701)

    // Color and matrices
    test("appearance/color/rgb_matrix_compile", /proc/ma_color_rgb_matrix_compile, 1971204)

    // Animation targets
    test("appearance/animate/parallel_zero_time_image", /proc/ma_animate_parallel_zero_time_image, 2662779)
    test("appearance/animate/transform_copy_once", /proc/ma_animate_transform_copy_once, 2661580)
    test("appearance/animate/parallel_loop_offset", /proc/ma_animate_parallel_loop_offset, 2550874)
    test("appearance/animate/parallel_transform_scale", /proc/ma_animate_parallel_transform_scale, 2213996)
    test("appearance/animate/color_preserves_offsets", /proc/ma_animate_color_preserves_offsets, 2184873)
    test("appearance/animate/parallel_alpha_offset", /proc/ma_animate_parallel_alpha_offset, 2150412)
    test("appearance/animate/loop_color_immediate_offset", /proc/ma_animate_loop_color_immediate_offset, 2142978)
    test("appearance/animate/loop_transform_parallel_offset", /proc/ma_animate_loop_transform_parallel_offset, 2117299)
    test("appearance/animate/chained_positional_time", /proc/ma_animate_chained_positional_time, 2001341)
    test("appearance/animate/unrelated_zero_offsets", /proc/ma_animate_unrelated_zero_offsets, 1435303)

    // Attached and detached filters
    test("appearance/filters/parallel_same_filter", /proc/ma_filters_parallel_same_filter, 2498272)
    test("appearance/filters/remove_animated_replace", /proc/ma_filters_remove_animated_replace, 2487117)

    // Insert, scale and export
    test("icons/file/repeated_load", /proc/ma_icons_file_repeated_load, 2404565)
    test("icons/scale/blank_draw_insert", /proc/ma_icons_scale_blank_draw_insert, 114217)
    test("icons/empty/insert_fcopy_rsc", /proc/ma_icons_empty_insert_fcopy_rsc, 113716)
    test("icons/large/alternate_states", /proc/ma_icons_large_alternate_states, 97186)
    test("icons/large/swapcolor_repeated", /proc/ma_icons_large_swapcolor_repeated, 90498)
    test("icons/empty/insert_multiple_large", /proc/ma_icons_empty_insert_multiple_large, 86837)
    test("icons/insert/loop_multiframe_delay", /proc/ma_icons_insert_loop_multiframe_delay, 1461609)
    test("icons/states/remove_blanks_size", /proc/ma_icons_states_remove_blanks_size, 1348685)
    test("icons/insert/multidir_preserve", /proc/ma_icons_insert_multidir_preserve, 120441)
    test("icons/scale/independent_dimensions", /proc/ma_icons_scale_independent_dimensions, 99380)

    // State and frame selection
    test("icons/states/new_icon_dmi", /proc/ma_icons_states_new_icon_dmi, 2915004)
    test("icons/gif/disposal_background", /proc/ma_icons_gif_disposal_background, 2142933)
    test("icons/states/accented_name", /proc/ma_icons_states_accented_name, 2520163)
    test("icons/extract/single_dir_composed", /proc/ma_icons_extract_single_dir_composed, 2065076)
    test("icons/states/duplicate_named_order", /proc/ma_icons_states_duplicate_named_order, 656178)
    test("icons/extract/missing_state_frame", /proc/ma_icons_extract_missing_state_frame, 2777216)
    test("icons/extract/missing_state_no_default", /proc/ma_icons_extract_missing_state_no_default, 2611357)
    test("icons/file/jpeg_dimensions", /proc/ma_icons_file_jpeg_dimensions, 2396931)
    test("icons/crop_scale/topdown_delay", /proc/ma_icons_crop_scale_topdown_delay, 87708)

/proc/ma_make_solid_icon(w, h, color)
    var/icon/ico = icon('isolated/grid.gif')
    ico.Scale(w, h)
    ico.DrawBox(color, 1, 1, w, h)
    return ico

// 1376226: overlay, underlay and owner maptext remain independent after mutating owner
/proc/ma_maptext_overlay_independent()
    var/obj/owner = new
    owner.maptext = "owner_init"
    var/mutable_appearance/ov = new
    ov.maptext = "ov_text"
    var/mutable_appearance/un = new
    un.maptext = "un_text"
    owner.overlays += ov
    owner.underlays += un
    owner.maptext = "owner_changed"
    CHECK_EQ(owner.maptext, "owner_changed")
    CHECK_EQ(owner.overlays.len, 1)
    CHECK_EQ(owner.underlays.len, 1)
    CHECK_EQ(owner.overlays[1]:maptext, "ov_text")
    CHECK_EQ(owner.underlays[1]:maptext, "un_text")
    owner.maptext = null
    CHECK_EQ(owner.overlays[1]:maptext, "ov_text")
    CHECK_EQ(owner.underlays[1]:maptext, "un_text")
    del owner

// 2909701: subtracting a modified source appearance preserves snapshot while exact saved snapshot removes it
/proc/ma_overlays_remove_modified_appearance()
    var/obj/dst = new
    // Case A: initial appearance source
    var/obj/src_init = new
    var/snap_init = src_init.appearance
    dst.overlays += snap_init
    dst.underlays += snap_init
    src_init.icon_state = "changed_a"
    dst.overlays -= src_init.appearance
    dst.underlays -= src_init.appearance
    CHECK_EQ(dst.overlays.len, 1)
    CHECK_EQ(dst.underlays.len, 1)
    dst.overlays -= snap_init
    dst.underlays -= snap_init
    CHECK_EQ(dst.overlays.len, 0)
    CHECK_EQ(dst.underlays.len, 0)

    // Case B: pre-modified source
    var/obj/src_mod = new
    src_mod.icon_state = "before_b"
    var/snap_mod = src_mod.appearance
    dst.overlays += snap_mod
    dst.underlays += snap_mod
    src_mod.icon_state = "after_b"
    dst.overlays -= src_mod.appearance
    dst.underlays -= src_mod.appearance
    CHECK_EQ(dst.overlays.len, 1)
    CHECK_EQ(dst.underlays.len, 1)
    dst.overlays -= snap_mod
    dst.underlays -= snap_mod
    CHECK_EQ(dst.overlays.len, 0)
    CHECK_EQ(dst.underlays.len, 0)

    // Control: unchanged image variant
    var/image/img = image(icon_state = "img_ctrl")
    dst.overlays += img
    CHECK_EQ(dst.overlays.len, 1)
    dst.overlays -= img
    CHECK_EQ(dst.overlays.len, 0)
    del src_init
    del src_mod
    del dst

// 1971204: 10-, 11-, and 12-element compile-time RGB color matrices normalize constant row correctly
/proc/ma_color_rgb_matrix_compile()
    var/obj/ma_rgb_10/o10 = new
    var/obj/ma_rgb_11/o11 = new
    var/obj/ma_rgb_12/o12 = new
    var/obj/rt12 = new
    rt12.color = list(1, 0, 0,  0, 1, 0,  0, 0, 1,  0.25, 0.5, 0.75)

    var/list/c10 = o10.color
    var/list/c11 = o11.color
    var/list/c12 = o12.color
    var/list/cr12 = rt12.color
    CHECK_EQ(islist(c10), 1)
    CHECK_EQ(islist(c11), 1)
    CHECK_EQ(islist(c12), 1)
    CHECK_EQ(c10.len, 20)
    CHECK_EQ(c11.len, 20)
    CHECK_EQ(c12.len, 20)
    // Identity alpha row (indices 13..16 => 0,0,0,1)
    CHECK_EQ(c10[13], 0)
    CHECK_EQ(c10[14], 0)
    CHECK_EQ(c10[15], 0)
    CHECK_EQ(c10[16], 1)
    CHECK_EQ(c11[16], 1)
    CHECK_EQ(c12[16], 1)
    // Constant offsets at 17..20 (omitted channels zero-filled)
    CHECK_EQ(c10[17], 0.25)
    CHECK_EQ(c10[18], 0)
    CHECK_EQ(c10[19], 0)
    CHECK_EQ(c10[20], 0)
    CHECK_EQ(c11[17], 0.25)
    CHECK_EQ(c11[18], 0.5)
    CHECK_EQ(c11[19], 0)
    CHECK_EQ(c11[20], 0)
    CHECK_EQ(c12[17], 0.25)
    CHECK_EQ(c12[18], 0.5)
    CHECK_EQ(c12[19], 0.75)
    CHECK_EQ(c12[20], 0)
    // Parity with runtime assignment
    CHECK_EQ(c12[16], cr12[16])
    CHECK_EQ(c12[17], cr12[17])
    CHECK_EQ(c12[18], cr12[18])
    CHECK_EQ(c12[19], cr12[19])
    CHECK_EQ(c12[20], cr12[20])
    del o10
    del o11
    del o12
    del rt12

// 2662779: image finite alpha stage + time=0 ANIMATION_PARALLEL motion retains both targets
/proc/ma_animate_parallel_zero_time_image()
    var/image/img = image(null)
    img.alpha = 255
    img.pixel_x = 0
    animate(img, alpha = 100, time = 5)
    animate(img, pixel_x = 12, time = 0, flags = ANIMATION_PARALLEL)
    CHECK_EQ(img.alpha, 100)
    CHECK_EQ(img.pixel_x, 12)
    animate(img)
    CHECK_EQ(img.alpha, 100)
    CHECK_EQ(img.pixel_x, 12)

// 2661580: copying an animated 90-degree rotated appearance to an image does not double the transform
/proc/ma_animate_transform_copy_once()
    var/obj/o = new
    animate(o, transform = turn(o.transform, 90), time = 2)
    var/image/i = image(loc = o)
    i.appearance = o.appearance
    var/matrix/single_rot = turn(matrix(), 90)
    var/matrix/double_rot = turn(matrix(), 180)
    var/matrix/it = i.transform
    CHECK_EQ(round(it.a, 0.001), round(single_rot.a, 0.001))
    CHECK_EQ(round(it.b, 0.001), round(single_rot.b, 0.001))
    CHECK_EQ(round(it.c, 0.001), round(single_rot.c, 0.001))
    CHECK_EQ(round(it.d, 0.001), round(single_rot.d, 0.001))
    CHECK_EQ(round(it.e, 0.001), round(single_rot.e, 0.001))
    CHECK_EQ(round(it.f, 0.001), round(single_rot.f, 0.001))
    CHECK_EQ(round(it.a, 0.001) != round(double_rot.a, 0.001), 1)
    animate(o)
    del o

// 2550874: looping alpha fade + parallel +10 pixel_y keeps original x and applies exactly one y increment
/proc/ma_animate_parallel_loop_offset()
    var/obj/o = new
    o.pixel_x = 7
    o.pixel_y = 5
    animate(o, alpha = 0, time = 5, loop = -1)
    animate(alpha = 255, time = 5)
    animate(o, pixel_y = o.pixel_y + 10, time = 5, flags = ANIMATION_PARALLEL)
    CHECK_EQ(o.pixel_x, 7)
    CHECK_EQ(o.pixel_y, 15)
    var/image/snap = image(null)
    snap.appearance = o.appearance
    CHECK_EQ(snap.pixel_x, 7)
    CHECK_EQ(snap.pixel_y, 15)
    animate(o)
    del o

// 2213996: parallel transform scale with y=16 does not double translation; rotation + parallel alpha preserves both
/proc/ma_animate_parallel_transform_scale()
    var/obj/rot_obj = new
    animate(rot_obj, transform = turn(matrix(), 90), time = 3)
    animate(rot_obj, alpha = 0, time = 3, flags = ANIMATION_PARALLEL)
    CHECK_EQ(rot_obj.alpha, 0)
    CHECK_EQ(round(rot_obj.transform.b, 0.001), 1)
    CHECK_EQ(round(rot_obj.transform.d, 0.001), -1)
    animate(rot_obj)
    del rot_obj

    var/obj/o = new
    var/matrix/m1 = matrix()
    m1.Translate(0, 16)
    animate(o, transform = m1, time = 4)
    var/matrix/m2 = matrix()
    m2.Scale(0.1)
    m2.Translate(0, 16)
    animate(o, transform = m2, time = 4, flags = ANIMATION_PARALLEL)
    var/matrix/got = o.transform
    CHECK_EQ(round(got.a, 0.001), 0.1)
    CHECK_EQ(round(got.e, 0.001), 0.1)
    CHECK_EQ(round(got.f, 0.001), 16)
    CHECK_EQ(round(got.f, 0.001) != 32, 1)
    animate(o)
    del o

/proc/ma_check_offsets_and_transform(atom/o, px, py, a, b, c, d, e, f)
    CHECK_EQ(o.pixel_x, px)
    CHECK_EQ(o.pixel_y, py)
    var/matrix/m = o.transform
    CHECK_EQ(m.a, a)
    CHECK_EQ(m.b, b)
    CHECK_EQ(m.c, c)
    CHECK_EQ(m.d, d)
    CHECK_EQ(m.e, e)
    CHECK_EQ(m.f, f)
    var/image/snap = image(null)
    snap.appearance = o.appearance
    CHECK_EQ(snap.pixel_x, px)
    CHECK_EQ(snap.pixel_y, py)
    var/matrix/sm = snap.transform
    CHECK_EQ(sm.a, a)
    CHECK_EQ(sm.b, b)
    CHECK_EQ(sm.c, c)
    CHECK_EQ(sm.d, d)
    CHECK_EQ(sm.e, e)
    CHECK_EQ(sm.f, f)

// 2184873: animating color via short/full matrix or rgb() preserves server offsets and all six transform entries
// during and after completion (client-only visual rendering shifts remain outside headless server scope)
/proc/ma_animate_color_preserves_offsets()
    var/obj/o = new
    o.pixel_x = 11
    o.pixel_y = -7
    o.transform = matrix(2, 0.5, 3, -0.5, 2, 4)

    // Reported 12-element short color matrix
    var/list/short_gray = list(0.3, 0.3, 0.3,  0.59, 0.59, 0.59,  0.11, 0.11, 0.11,  -0.1, -0.1, -0.1)
    animate(o, color = short_gray, time = 2)
    ma_check_offsets_and_transform(o, 11, -7, 2, 0.5, 3, -0.5, 2, 4)
    sleep(1)
    ma_check_offsets_and_transform(o, 11, -7, 2, 0.5, 3, -0.5, 2, 4)
    sleep(2)
    ma_check_offsets_and_transform(o, 11, -7, 2, 0.5, 3, -0.5, 2, 4)
    CHECK_EQ(islist(o.color), 1)
    CHECK_EQ(length(o.color), 20)

    // Full 20-element color matrix
    var/list/full_gray = list(0.3, 0.3, 0.3, 0,  0.59, 0.59, 0.59, 0,  0.11, 0.11, 0.11, 0,  0, 0, 0, 1,  -0.1, -0.1, -0.1, 0)
    animate(o, color = full_gray, time = 2)
    sleep(1)
    ma_check_offsets_and_transform(o, 11, -7, 2, 0.5, 3, -0.5, 2, 4)
    sleep(2)
    ma_check_offsets_and_transform(o, 11, -7, 2, 0.5, 3, -0.5, 2, 4)

    // Explicit rgb() color animation
    animate(o, color = rgb(51, 102, 153), time = 2)
    sleep(1)
    ma_check_offsets_and_transform(o, 11, -7, 2, 0.5, 3, -0.5, 2, 4)
    sleep(2)
    ma_check_offsets_and_transform(o, 11, -7, 2, 0.5, 3, -0.5, 2, 4)
    CHECK_EQ(lowertext(o.color), "#336699")
    del o

// 2150412: one-shot alpha 255 + longer parallel pixel_y=-16 preserves pixel_x=-48
/proc/ma_animate_parallel_alpha_offset()
    var/obj/o = new
    o.pixel_x = -48
    o.pixel_y = 416
    o.alpha = 0
    animate(o, alpha = 255, time = 2)
    animate(o, pixel_y = -16, time = 6, flags = ANIMATION_PARALLEL)
    CHECK_EQ(o.pixel_x, -48)
    CHECK_EQ(o.pixel_y, -16)
    CHECK_EQ(o.alpha, 255)
    animate(o)
    del o

// 2142978: immediate pixel_y=32 write during looping color animation persists after yielding and across a full cycle
/proc/ma_animate_loop_color_immediate_offset()
    var/obj/o = new
    animate(o, color = "#ff0000", time = 2, loop = -1)
    animate(color = "#00ff00", time = 2)
    o.pixel_y = 32
    CHECK_EQ(o.pixel_y, 32)
    var/image/snap = image(null)
    snap.appearance = o.appearance
    CHECK_EQ(snap.pixel_y, 32)
    sleep(1)
    CHECK_EQ(o.pixel_y, 32)
    var/image/snap_mid = image(null)
    snap_mid.appearance = o.appearance
    CHECK_EQ(snap_mid.pixel_y, 32)
    sleep(4)
    CHECK_EQ(o.pixel_y, 32)
    var/image/snap_cyc = image(null)
    snap_cyc.appearance = o.appearance
    CHECK_EQ(snap_cyc.pixel_y, 32)
    animate(o)

    // Delayed assignment control (reported 2-tick workaround)
    var/obj/delayed = new
    animate(delayed, color = "#ff0000", time = 2, loop = -1)
    animate(color = "#00ff00", time = 2)
    sleep(2)
    delayed.pixel_y = 32
    sleep(2)
    CHECK_EQ(delayed.pixel_y, 32)
    var/image/snap_del = image(null)
    snap_del.appearance = delayed.appearance
    CHECK_EQ(snap_del.pixel_y, 32)
    animate(delayed)
    del o
    del delayed

// 2117299: parallel offset change started after transform loop advances persists across a loop boundary
/proc/ma_animate_loop_transform_parallel_offset()
    var/obj/o = new
    animate(o, transform = turn(matrix(), 90), time = 2, loop = -1)
    animate(transform = matrix(), time = 2)
    sleep(1)
    animate(o, pixel_x = 9, pixel_y = -11, time = 2, flags = ANIMATION_PARALLEL)
    CHECK_EQ(o.pixel_x, 9)
    CHECK_EQ(o.pixel_y, -11)
    var/image/snap = image(null)
    snap.appearance = o.appearance
    CHECK_EQ(snap.pixel_x, 9)
    CHECK_EQ(snap.pixel_y, -11)
    sleep(5)
    CHECK_EQ(o.pixel_x, 9)
    CHECK_EQ(o.pixel_y, -11)
    var/image/snap_after = image(null)
    snap_after.appearance = o.appearance
    CHECK_EQ(snap_after.pixel_x, 9)
    CHECK_EQ(snap_after.pixel_y, -11)
    animate(o)
    del o

// 2001341: objectless chained animate() with positional time after named arg matches named-time control
/proc/ma_animate_chained_positional_time()
    var/obj/o1 = new
    CHECK_CALL(animate(o1, pixel_x = 4, time = 2))
    CHECK_CALL(animate(pixel_x = 8, 2))
    CHECK_EQ(o1.pixel_x, 8)
    animate(o1)

    var/obj/o2 = new
    animate(o2, pixel_x = 4, time = 2)
    animate(pixel_x = 8, time = 2)
    CHECK_EQ(o2.pixel_x, 8)
    animate(o2)

    var/obj/o3 = new
    animate(o3, pixel_x = 4, time = 2)
    animate(o3, pixel_x = 8, time = 2)
    CHECK_EQ(o3.pixel_x, 8)
    animate(o3)
    del o1
    del o2
    del o3

// 1435303: recycled appearances after offset animations do not leak nonzero pixel offsets onto state-only or color-animated fixtures
/proc/ma_animate_unrelated_zero_offsets()
    var/turf/unrelated = locate(2, 2, 1)
    var/orig_x = unrelated.pixel_x
    var/orig_y = unrelated.pixel_y
    for(var/i = 1 to 6)
        var/obj/tmp_o = new
        tmp_o.pixel_x = 12 + i
        tmp_o.pixel_y = -8 - i
        animate(tmp_o, pixel_x = 0, pixel_y = 0, time = 2)
        animate(tmp_o)
        tmp_o.appearance = null
        del tmp_o

    // Fixture 1: state-only changes after appearance recycling
    var/obj/door = new
    door.appearance = null
    door.icon_state = "open"
    CHECK_EQ(door.pixel_x, 0)
    CHECK_EQ(door.pixel_y, 0)
    door.icon_state = "closed"
    CHECK_EQ(door.pixel_x, 0)
    CHECK_EQ(door.pixel_y, 0)
    CHECK_EQ(unrelated.pixel_x, orig_x)
    CHECK_EQ(unrelated.pixel_y, orig_y)

    // Fixture 2: actual color-only animation on a fresh object
    var/obj/color_obj = new
    animate(color_obj, color = rgb(255, 0, 0), time = 2)
    sleep(1)
    CHECK_EQ(color_obj.pixel_x, 0)
    CHECK_EQ(color_obj.pixel_y, 0)
    animate(color_obj, color = rgb(0, 255, 0), time = 2)
    sleep(3)
    CHECK_EQ(color_obj.pixel_x, 0)
    CHECK_EQ(color_obj.pixel_y, 0)
    var/image/csnap = image(null)
    csnap.appearance = color_obj.appearance
    CHECK_EQ(csnap.pixel_x, 0)
    CHECK_EQ(csnap.pixel_y, 0)
    CHECK_EQ(door.pixel_x, 0)
    CHECK_EQ(door.pixel_y, 0)
    CHECK_EQ(unrelated.pixel_x, orig_x)
    CHECK_EQ(unrelated.pixel_y, orig_y)
    del door
    del color_obj

// 2498272: parallel animations on two different fields of the same installed filter preserve both targets
/proc/ma_filters_parallel_same_filter()
    var/obj/o1 = new
    o1.filters += filter(type = "drop_shadow", x = 1, y = 1, size = 2)
    animate(o1.filters[1], x = 6, time = 4)
    animate(o1.filters[1], size = 5, time = 4, flags = ANIMATION_PARALLEL)
    CHECK_EQ(o1.filters[1]:x, 6)
    CHECK_EQ(o1.filters[1]:size, 5)
    animate(o1.filters[1])

    // Reversed order on x and y
    var/obj/o2 = new
    o2.filters += filter(type = "drop_shadow", x = 1, y = 1, size = 2)
    animate(o2.filters[1], y = -4, time = 4)
    animate(o2.filters[1], x = 7, time = 4, flags = ANIMATION_PARALLEL)
    CHECK_EQ(o2.filters[1]:x, 7)
    CHECK_EQ(o2.filters[1]:y, -4)
    animate(o2.filters[1])

    // Control: single combined call
    var/obj/ctrl = new
    ctrl.filters += filter(type = "drop_shadow", x = 1, y = 1, size = 2)
    animate(ctrl.filters[1], x = 7, y = -4, time = 4)
    CHECK_EQ(ctrl.filters[1]:x, 7)
    CHECK_EQ(ctrl.filters[1]:y, -4)
    animate(ctrl.filters[1])
    del o1
    del o2
    del ctrl

// 2487117: removing an infinitely animated outline filter and installing a replacement preserves only the replacement
/proc/ma_filters_remove_animated_replace()
    var/obj/o = new
    o.filters += filter(type = "outline", size = 2, color = "#ac323299")
    var/old_handle = o.filters[1]
    animate(old_handle, size = 1, time = 5, loop = -1)
    animate(size = 2, time = 5)
    o.filters = null
    CHECK_EQ(length(o.filters), 0)
    o.filters += filter(type = "blur", size = 3)
    CHECK_EQ(length(o.filters), 1)
    CHECK_EQ(o.filters[1]:type, "blur")
    CHECK_EQ(o.filters[1]:size, 3)
    animate(old_handle)
    CHECK_EQ(length(o.filters), 1)
    CHECK_EQ(o.filters[1]:type, "blur")
    CHECK_EQ(o.filters[1]:size, 3)
    del o

// 2404565: repeatedly loading icons from recomputed file() references succeeds without error
/proc/ma_icons_file_repeated_load()
    var/icon/src_a = ma_make_solid_icon(8, 6, "#11aa22")
    var/icon/src_b = ma_make_solid_icon(8, 6, "#2211aa")
    var/f1 = "tmp_ma_2404565_1.dmi"
    var/f2 = "tmp_ma_2404565_2.dmi"
    fcopy(src_a, f1)
    fcopy(src_b, f2)
    for(var/i = 1 to 6)
        var/idx = (i % 2) ? 1 : 2
        var/path = "tmp_ma_2404565_[idx].dmi"
        var/icon/loaded
        CHECK_CALL(loaded = icon(file(path)))
        CHECK_EQ(isicon(loaded), 1)
        CHECK_EQ(loaded.Width(), 8)
        CHECK_EQ(loaded.Height(), 6)
        CHECK_EQ(loaded.GetPixel(1, 1), idx == 1 ? "#11aa22" : "#2211aa")
    fdel(f1)
    fdel(f2)

// 114217: scale 128x128 blank to 100x100, draw green box past upper edge, insert into empty icon and export
/proc/ma_icons_scale_blank_draw_insert()
    var/icon/canvas = ma_make_solid_icon(128, 128, null)
    canvas.Scale(100, 100)
    CHECK_EQ(canvas.Width(), 100)
    CHECK_EQ(canvas.Height(), 100)
    canvas.DrawBox("#00ff00", 1, 90, 100, 110)
    var/icon/dst = new /icon()
    dst.Insert(canvas, "scaled")
    CHECK_EQ(dst.GetPixel(1, 100, "scaled"), "#00ff00")
    CHECK_EQ(dst.GetPixel(100, 100, "scaled"), "#00ff00")
    var/path = "tmp_ma_114217.dmi"
    fcopy(dst, path)
    var/icon/reloaded = icon(file(path))
    CHECK_EQ(reloaded.Width(), 100)
    CHECK_EQ(reloaded.Height(), 100)
    CHECK_EQ(reloaded.GetPixel(1, 100, "scaled"), "#00ff00")
    CHECK_EQ(reloaded.GetPixel(100, 100, "scaled"), "#00ff00")
    fdel(path)

// 113716: mirrored asymmetric two-color state inserted into new /icon() survives fcopy_rsc and icon()
/proc/ma_icons_empty_insert_fcopy_rsc()
    var/icon/tile = ma_make_solid_icon(4, 4, null)
    tile.DrawBox("#ff0000", 1, 1, 1, 1)
    tile.DrawBox("#0000ff", 4, 4, 4, 4)
    tile.Flip(EAST)
    var/icon/dst = new /icon()
    dst.Insert(tile, "mir")
    var/rsc = fcopy_rsc(dst)
    var/icon/reloaded = icon(rsc)
    CHECK_EQ("mir" in icon_states(reloaded), 1)
    CHECK_EQ(reloaded.GetPixel(4, 1, "mir"), "#ff0000")
    CHECK_EQ(reloaded.GetPixel(1, 4, "mir"), "#0000ff")
    CHECK_EQ(reloaded.GetPixel(1, 1, "mir"), null)

// 97186: alternating operations on large multistate icons preserves dimensions and corner pixels
/proc/ma_icons_large_alternate_states()
    var/icon/s1 = ma_make_solid_icon(64, 64, "#102030")
    s1.DrawBox("#ff0000", 1, 1, 1, 1)
    s1.DrawBox("#00ff00", 64, 64, 64, 64)
    var/icon/s2 = ma_make_solid_icon(64, 64, "#302010")
    s2.DrawBox("#0000ff", 1, 64, 1, 64)
    var/icon/multi = new /icon()
    multi.Insert(s1, "st_a")
    multi.Insert(s2, "st_b")
    var/p_multi = "tmp_ma_97186_m.dmi"
    var/p_a2 = "tmp_ma_97186_a2.dmi"
    var/p_crop = "tmp_ma_97186_crop.dmi"
    fcopy(multi, p_multi)
    var/icon/disk = icon(file(p_multi))
    CHECK_EQ(disk.Width(), 64)
    CHECK_EQ(disk.Height(), 64)

    var/icon/a1 = icon(disk, "st_a")
    var/icon/a_crop = icon(a1)
    a_crop.Crop(1, 1, 32, 32)
    var/icon/b1 = icon(disk, "st_b")
    b1.Flip(NORTH)
    var/icon/a2 = icon(disk, "st_a")
    CHECK_EQ(a2.GetPixel(1, 1), "#ff0000")
    CHECK_EQ(a2.GetPixel(64, 64), "#00ff00")
    CHECK_EQ(a_crop.GetPixel(1, 1), "#ff0000")
    CHECK_EQ(a_crop.GetPixel(32, 32), "#102030")
    fcopy(a2, p_a2)
    fcopy(a_crop, p_crop)
    var/icon/re_a2 = icon(file(p_a2))
    var/icon/re_crop = icon(file(p_crop))
    CHECK_EQ(re_a2.Width(), 64)
    CHECK_EQ(re_a2.Height(), 64)
    CHECK_EQ(re_crop.Width(), 32)
    CHECK_EQ(re_crop.Height(), 32)
    fdel(p_multi)
    fdel(p_a2)
    fdel(p_crop)

// 90498: repeated SwapColor on non-tile-multiple large icons preserves geometry, state inventory, and pixels across export
/proc/ma_icons_large_swapcolor_repeated()
    var/icon/base = ma_make_solid_icon(50, 40, "#112233")
    base.DrawBox("#445566", 40, 30, 50, 40)
    var/list/base_states = icon_states(base)
    var/base_inv = base_states.Join(",")
    var/list/palette = list("#aa0000", "#00aa00", "#0000aa", "#aaaa00", "#00aaaa", "#aa00aa")
    var/path = "tmp_ma_90498.dmi"
    for(var/col in palette)
        var/icon/c = icon(base)
        c.SwapColor("#112233", col)
        CHECK_EQ(c.Width(), 50)
        CHECK_EQ(c.Height(), 40)
        CHECK_EQ(c.GetPixel(1, 1), col)
        CHECK_EQ(c.GetPixel(50, 40), "#445566")
        fcopy(c, path)
        var/icon/re = icon(file(path))
        var/list/re_states = icon_states(re)
        CHECK_EQ(re_states.len, base_states.len)
        CHECK_EQ(re_states.Join(","), base_inv)
        CHECK_EQ(re.Width(), 50)
        CHECK_EQ(re.Height(), 40)
        CHECK_EQ(re.GetPixel(1, 1), col)
        CHECK_EQ(re.GetPixel(50, 40), "#445566")
    CHECK_EQ(base.GetPixel(1, 1), "#112233")
    fdel(path)

// 86837: inserting multiple distinct narrow-striped large icons into new /icon() matches seeded control without resampling
/proc/ma_icons_empty_insert_multiple_large()
    var/list/colors = list("0" = "#ff0000", "90" = "#00ff00", "180" = "#0000ff", "270" = "#ffff00")
    var/list/stripe_x = list("0" = 11, "90" = 17, "180" = 23, "270" = 29)
    var/icon/from_empty = new /icon()
    var/icon/seeded = ma_make_solid_icon(48, 48, null)
    for(var/st in colors)
        var/sx = stripe_x[st]
        var/icon/p = ma_make_solid_icon(48, 48, "#101010")
        // 1px vertical stripe + 1px horizontal stripe expose any downscale/upscale resampling
        p.DrawBox(colors[st], sx, 1, sx, 48)
        p.DrawBox(colors[st], 1, sx, 48, sx)
        from_empty.Insert(p, st)
        seeded.Insert(p, st)
    CHECK_EQ(from_empty.Width(), 48)
    CHECK_EQ(from_empty.Height(), 48)
    for(var/st in colors)
        var/sx = stripe_x[st]
        CHECK_EQ(st in icon_states(from_empty), 1)
        CHECK_EQ(from_empty.GetPixel(sx - 1, 24, st), "#101010")
        CHECK_EQ(from_empty.GetPixel(sx, 24, st), colors[st])
        CHECK_EQ(from_empty.GetPixel(sx + 1, 24, st), "#101010")
        CHECK_EQ(from_empty.GetPixel(sx - 1, 24, st), seeded.GetPixel(sx - 1, 24, st))
        CHECK_EQ(from_empty.GetPixel(sx, 24, st), seeded.GetPixel(sx, 24, st))
        CHECK_EQ(from_empty.GetPixel(sx + 1, 24, st), seeded.GetPixel(sx + 1, 24, st))
        CHECK_EQ(from_empty.GetPixel(24, sx - 1, st), "#101010")
        CHECK_EQ(from_empty.GetPixel(24, sx, st), colors[st])
        CHECK_EQ(from_empty.GetPixel(24, sx + 1, st), "#101010")

// 1461609: looping multiple icon.Insert() calls across 3 states and 2 frames including delay=999
/proc/ma_icons_insert_loop_multiframe_delay()
    var/icon/dst = ma_make_solid_icon(4, 4, null)
    var/list/f1_cols = list("s1" = "#ff0000", "s2" = "#00ff00", "s3" = "#0000ff")
    var/list/f2_cols = list("s1" = "#880000", "s2" = "#008800", "s3" = "#000088")
    for(var/frame = 1 to 2)
        var/delay = (frame == 1) ? 2 : 999
        var/list/cols = (frame == 1) ? f1_cols : f2_cols
        for(var/st in cols)
            var/icon/src_ico = ma_make_solid_icon(4, 4, cols[st])
            CHECK_CALL(dst.Insert(src_ico, st, SOUTH, frame, 0, delay))
    for(var/st in f1_cols)
        CHECK_EQ(st in icon_states(dst), 1)
        var/icon/fr1 = icon(dst, st, SOUTH, 1)
        var/icon/fr2 = icon(dst, st, SOUTH, 2)
        CHECK_EQ(fr1.GetPixel(1, 1), f1_cols[st])
        CHECK_EQ(fr2.GetPixel(1, 1), f2_cols[st])

// 1348685: copying moving and stationary states into icon() preserves width, height, and pixel for single state
/proc/ma_icons_states_remove_blanks_size()
    var/icon/src_ico = ma_make_solid_icon(8, 8, "#333333")
    var/icon/idle_ico = ma_make_solid_icon(8, 8, "#00cc44")
    var/icon/walk_ico = ma_make_solid_icon(8, 8, "#cc4400")
    src_ico.Insert(idle_ico, "idle", moving = 0)
    src_ico.Insert(walk_ico, "walk", moving = 1)

    var/icon/cleaned = icon()
    var/icon/m_view = icon(src_ico, moving = 1)
    var/icon/s_view = icon(src_ico, moving = 0)
    for(var/st in icon_states(m_view))
        if(st != "")
            cleaned.Insert(icon(m_view, st), st, moving = 1)
    for(var/st in icon_states(s_view))
        if(st != "")
            cleaned.Insert(icon(s_view, st), st, moving = 0)
    CHECK_EQ(cleaned.Width(), 8)
    CHECK_EQ(cleaned.Height(), 8)
    CHECK_EQ(cleaned.GetPixel(1, 1, "idle"), "#00cc44")

    // Single retained stationary state only
    var/icon/single = icon()
    single.Insert(icon(s_view, "idle"), "idle", moving = 0)
    CHECK_EQ(single.Width(), 8)
    CHECK_EQ(single.Height(), 8)
    CHECK_EQ(single.GetPixel(1, 1, "idle"), "#00cc44")

// 120441: inserting one direction in a multidir icon preserves unrelated directions across fcopy reload
/proc/ma_icons_insert_multidir_preserve()
    var/icon/md = new /icon()
    md.Insert(ma_make_solid_icon(4, 4, "#ff0000"), "card", NORTH)
    md.Insert(ma_make_solid_icon(4, 4, "#00ff00"), "card", SOUTH)
    md.Insert(ma_make_solid_icon(4, 4, "#0000ff"), "card", EAST)
    md.Insert(ma_make_solid_icon(4, 4, "#ffff00"), "card", WEST)
    md.Insert(ma_make_solid_icon(4, 4, "#ff00ff"), "card", SOUTH)
    var/path = "tmp_ma_120441.dmi"
    fcopy(md, path)
    var/icon/re = icon(file(path))
    CHECK_EQ(re.GetPixel(1, 1, "card", NORTH), "#ff0000")
    CHECK_EQ(re.GetPixel(1, 1, "card", SOUTH), "#ff00ff")
    CHECK_EQ(re.GetPixel(1, 1, "card", EAST), "#0000ff")
    CHECK_EQ(re.GetPixel(1, 1, "card", WEST), "#ffff00")

    // Extending a SOUTH-only state with NORTH preserves both
    var/icon/two = new /icon()
    two.Insert(ma_make_solid_icon(4, 4, "#112233"), "pair", SOUTH)
    two.Insert(ma_make_solid_icon(4, 4, "#445566"), "pair", NORTH)
    fcopy(two, path)
    var/icon/re2 = icon(file(path))
    CHECK_EQ(re2.GetPixel(1, 1, "pair", SOUTH), "#112233")
    CHECK_EQ(re2.GetPixel(1, 1, "pair", NORTH), "#445566")
    fdel(path)

// 99380: scaling another icon does not corrupt Width()/Height() of a subsequently loaded non-square icon
/proc/ma_icons_scale_independent_dimensions()
    var/icon/ns = ma_make_solid_icon(24, 12, "#2266aa")
    var/path = "tmp_ma_99380.dmi"
    fcopy(ns, path)
    var/icon/ctrl = icon(file(path))
    CHECK_EQ(ctrl.Width(), 24)
    CHECK_EQ(ctrl.Height(), 12)

    var/icon/other = ma_make_solid_icon(16, 16, "#aa6622")
    other.Scale(128, 128)
    other.Scale(16, 16)
    var/icon/after = icon(file(path))
    CHECK_EQ(after.Width(), 24)
    CHECK_EQ(after.Height(), 12)
    CHECK_EQ(after.GetPixel(24, 12), "#2266aa")
    fdel(path)

// 2915004: icon_states() on new /icon(file) matches icon(file) for a named DMI
/proc/ma_icons_states_new_icon_dmi()
    var/icon/src_ico = new /icon()
    src_ico.Insert(ma_make_solid_icon(4, 4, "#ff0000"), "alpha")
    src_ico.Insert(ma_make_solid_icon(4, 4, "#00ff00"), "beta")
    var/path = "tmp_ma_2915004.dmi"
    fcopy(src_ico, path)
    var/icon/via_new = new /icon(file(path))
    var/icon/via_proc = icon(file(path))
    var/list/s_new = icon_states(via_new)
    var/list/s_proc = icon_states(via_proc)
    CHECK_EQ(s_new.len, 2)
    CHECK_EQ(s_proc.len, 2)
    CHECK_EQ("alpha" in s_new, 1)
    CHECK_EQ("beta" in s_new, 1)
    CHECK_EQ(s_new.Join(","), s_proc.Join(","))
    fdel(path)

// 2142933: 3-frame GIF with partial frame 2 disposal=2 (restore to background) decodes frame 3 properly
/proc/ma_icons_gif_disposal_background()
    var/icon/gif = icon(file("isolated/assets/maps_a_disposal.gif"))
    CHECK_EQ(gif.Width(), 4)
    CHECK_EQ(gif.Height(), 4)
    var/icon/f1 = icon(gif, "", frame = 1)
    var/icon/f2 = icon(gif, "", frame = 2)
    var/icon/f3 = icon(gif, "", frame = 3)
    // Frame 1: full red
    CHECK_EQ(f1.GetPixel(1, 4), "#ff0000")
    CHECK_EQ(f1.GetPixel(4, 1), "#ff0000")
    // Frame 2: top-left 2x2 patch green (x=1..2, y=3..4 in BYOND coords)
    CHECK_EQ(f2.GetPixel(1, 4), "#00ff00")
    // Frame 3: top-left restored to transparent/background (not green!), untouched (4,4) stays red, bottom-right (4,1) blue
    CHECK_EQ(f3.GetPixel(1, 4) != "#00ff00", 1)
    CHECK_EQ(f3.GetPixel(4, 4), "#ff0000")
    CHECK_EQ(f3.GetPixel(4, 1), "#0000ff")

// 2520163: accented icon state name Flabébé loads cleanly via icon() and new /icon()
/proc/ma_icons_states_accented_name()
    var/accented = "Flab\u00e9b\u00e9"
    var/icon/src_ico = new /icon()
    src_ico.Insert(ma_make_solid_icon(4, 4, "#ff0088"), accented)
    src_ico.Insert(ma_make_solid_icon(4, 4, "#00aa55"), "Plain")
    var/path = "tmp_ma_2520163.dmi"
    fcopy(src_ico, path)
    var/icon/all_ico = icon(file(path))
    CHECK_EQ(accented in icon_states(all_ico), 1)
    CHECK_EQ("Plain" in icon_states(all_ico), 1)
    var/icon/p_acc = icon(file(path), accented)
    var/icon/n_acc = new /icon(file(path), accented)
    var/icon/p_pln = icon(file(path), "Plain")
    var/icon/n_pln = new /icon(file(path), "Plain")
    CHECK_EQ(p_acc.GetPixel(1, 1), "#ff0088")
    CHECK_EQ(n_acc.GetPixel(1, 1), "#ff0088")
    CHECK_EQ(p_pln.GetPixel(1, 1), "#00aa55")
    CHECK_EQ(n_pln.GetPixel(1, 1), "#00aa55")
    fdel(path)

// 2065076: extracting SOUTH frame 1 after directional overlay/underlay composition retains only SOUTH
/proc/ma_icons_extract_single_dir_composed()
    var/icon/base = new /icon()
    base.Insert(ma_make_solid_icon(4, 4, "#110000"), "body", NORTH)
    base.Insert(ma_make_solid_icon(4, 4, "#001100"), "body", SOUTH)
    base.Insert(ma_make_solid_icon(4, 4, "#000011"), "body", EAST)
    base.Insert(ma_make_solid_icon(4, 4, "#111100"), "body", WEST)
    var/icon/ov = new /icon()
    var/icon/ov_s = ma_make_solid_icon(4, 4, null)
    ov_s.DrawBox("#00ff00", 1, 1, 1, 1)
    ov.Insert(ov_s, "body", SOUTH)
    var/icon/ov_n = ma_make_solid_icon(4, 4, null)
    ov_n.DrawBox("#ff0000", 1, 1, 1, 1)
    ov.Insert(ov_n, "body", NORTH)
    base.Blend(ov, ICON_OVERLAY)
    var/icon/un = ma_make_solid_icon(4, 4, "#222222")
    base.Blend(un, ICON_UNDERLAY)

    CHECK_EQ(base.GetPixel(1, 1, "body", NORTH), "#ff0000")
    CHECK_EQ(base.GetPixel(4, 4, "body", NORTH), "#110000")
    var/icon/only_s = icon(base, "body", SOUTH, 1)
    CHECK_EQ(only_s.GetPixel(1, 1), "#00ff00")
    CHECK_EQ(only_s.GetPixel(4, 4), "#001100")
    // Single-dir SOUTH extraction must not retain NORTH, EAST, or WEST frames
    CHECK_EQ(only_s.GetPixel(1, 1, dir = NORTH), null)
    CHECK_EQ(only_s.GetPixel(4, 4, dir = NORTH), null)
    CHECK_EQ(only_s.GetPixel(1, 1, dir = EAST), null)
    CHECK_EQ(only_s.GetPixel(1, 1, dir = WEST), null)

// 656178: two same-name same-flag entries resolve in original order identically in small (<16) and large (>=16) DMIs
/proc/ma_icons_states_duplicate_named_order()
    var/icon/small_dmi = icon(file("isolated/assets/maps_a_dup_small.dmi"))
    var/icon/large_dmi = icon(file("isolated/assets/maps_a_dup_large.dmi"))
    CHECK_EQ(icon_states(small_dmi).len, 1)
    CHECK_EQ(icon_states(large_dmi).len, 17)

    // Both DMIs place stationary "water" (#1155ff) before duplicate stationary "water" (#22cc44)
    var/icon/sm_stat = icon(small_dmi, "water", moving = 0)
    var/icon/lg_stat = icon(large_dmi, "water", moving = 0)
    CHECK_EQ(sm_stat.GetPixel(1, 1), "#1155ff")
    CHECK_EQ(lg_stat.GetPixel(1, 1), "#1155ff")
    CHECK_EQ(lg_stat.GetPixel(1, 1), sm_stat.GetPixel(1, 1))

    // Separate moving control ("water", movement = 1, #ff5511)
    var/icon/sm_mov = icon(small_dmi, "water", moving = 1)
    var/icon/lg_mov = icon(large_dmi, "water", moving = 1)
    CHECK_EQ(sm_mov.GetPixel(1, 1), "#ff5511")
    CHECK_EQ(lg_mov.GetPixel(1, 1), "#ff5511")

// 2777216: missing state with explicit frame/dir in positional and named icon() calls
/proc/ma_icons_extract_missing_state_frame()
    var/icon/src_ico = new /icon()
    src_ico.Insert(ma_make_solid_icon(4, 4, "#ff0000"), "", SOUTH, 1, 0, 2)
    src_ico.Insert(ma_make_solid_icon(4, 4, "#00ff00"), "", SOUTH, 2, 0, 2)
    src_ico.Insert(ma_make_solid_icon(4, 4, "#0000ff"), "", NORTH, 1, 0, 2)
    src_ico.Insert(ma_make_solid_icon(4, 4, "#ffff00"), "", NORTH, 2, 0, 2)
    var/path = "tmp_ma_2777216.dmi"
    fcopy(src_ico, path)

    var/icon/valid_f1 = icon(file(path), "", SOUTH, 1, 0)
    CHECK_EQ(valid_f1.GetPixel(1, 1), "#ff0000")
    CHECK_EQ(valid_f1.GetPixel(1, 1, "", NORTH), null)

    var/icon/miss_pos = icon(file(path), "missing_state", SOUTH, 1, 0)
    var/icon/miss_named = icon(icon = file(path), icon_state = "missing_state", dir = SOUTH, frame = 1, moving = 0)
    CHECK_EQ(isicon(miss_pos), 1)
    CHECK_EQ(isicon(miss_named), 1)
    CHECK_EQ(miss_pos.Width(), 4)
    CHECK_EQ(miss_named.Width(), 4)
    CHECK_EQ(miss_pos.GetPixel(1, 1), "#ff0000")
    CHECK_EQ(miss_named.GetPixel(1, 1), "#ff0000")
    // Open bug 2777216: missing state silently ignores dir/frame filters in both positional and named forms
    CHECK_EQ(miss_pos.GetPixel(1, 1, "", NORTH), null)
    var/icon/pos_f2 = icon(miss_pos, "", SOUTH, 2)
    CHECK_EQ(pos_f2.GetPixel(1, 1) != "#00ff00", 1)
    CHECK_EQ(miss_named.GetPixel(1, 1, "", NORTH), null)
    var/icon/named_f2 = icon(miss_named, "", SOUTH, 2)
    CHECK_EQ(named_f2.GetPixel(1, 1) != "#00ff00", 1)
    fdel(path)

// 2611357: missing state and missing direction pin expected states/pixels and compare resource vs exported file
/proc/ma_icons_extract_missing_state_no_default()
    var/icon/src_ico = new /icon()
    src_ico.Insert(ma_make_solid_icon(4, 4, "#aa1122"), "only_a", SOUTH)
    src_ico.Insert(ma_make_solid_icon(4, 4, "#22aa11"), "only_b", SOUTH)
    var/src_path = "tmp_ma_2611357_src.dmi"
    var/path_st = "tmp_ma_2611357_st.dmi"
    var/path_dir = "tmp_ma_2611357_dir.dmi"
    fcopy(src_ico, src_path)

    // Missing state "" on no-default DMI
    var/icon/miss_st = icon(file(src_path), "")
    fcopy(miss_st, path_st)
    var/icon/re_st = icon(file(path_st))
    CHECK_EQ(icon_states(miss_st).Join(","), "only_a")
    CHECK_EQ(miss_st.GetPixel(1, 1, "only_a"), "#aa1122")
    CHECK_EQ(icon_states(miss_st).Join(","), icon_states(re_st).Join(","))
    CHECK_EQ(md5(fcopy_rsc(miss_st)) == md5(file(path_st)), 1)

    // Missing direction WEST on 1-direction SOUTH state
    var/icon/miss_dir = icon(file(src_path), "only_a", WEST)
    fcopy(miss_dir, path_dir)
    var/icon/re_dir = icon(file(path_dir))
    CHECK_EQ(icon_states(miss_dir).Join(","), "only_a")
    CHECK_EQ(miss_dir.GetPixel(1, 1), "#aa1122")
    CHECK_EQ(icon_states(miss_dir).Join(","), icon_states(re_dir).Join(","))
    CHECK_EQ(miss_dir.GetPixel(1, 1), re_dir.GetPixel(1, 1))
    CHECK_EQ(md5(fcopy_rsc(miss_dir)) == md5(file(path_dir)), 1)
    fdel(src_path)
    fdel(path_st)
    fdel(path_dir)

// 2396931: loading non-square opaque JPEG via icon(file(path)) returns exact dimensions and readable corners
/proc/ma_icons_file_jpeg_dimensions()
    var/icon/jpg = icon(file("isolated/assets/maps_a_nonsquare.jpg"))
    CHECK_EQ(isicon(jpg), 1)
    CHECK_EQ(jpg.Width(), 16)
    CHECK_EQ(jpg.Height(), 8)
    CHECK_EQ(isnull(jpg.GetPixel(1, 1)), 0)
    CHECK_EQ(isnull(jpg.GetPixel(16, 8)), 0)
    // DMI control with matching dimensions
    var/icon/ctrl = ma_make_solid_icon(16, 8, "#808080")
    CHECK_EQ(ctrl.Width(), 16)
    CHECK_EQ(ctrl.Height(), 8)

/proc/ma_build_anim_td(w, h, d1, d2)
    var/icon/anim = new /icon()
    anim.Insert(ma_make_solid_icon(w, h, "#ff0000"), "anim", SOUTH, 1, 0, d1)
    anim.Insert(ma_make_solid_icon(w, h, "#00ff00"), "anim", SOUTH, 2, 0, d2)
    return anim

// 87708 (TOPDOWN_MAP companion): Crop(1,1,32,32) and Scale(96,96) preserve exported frame delays 4,4
/proc/ma_icons_crop_scale_topdown_delay()
    CHECK_EQ(world.map_format, TOPDOWN_MAP)
    var/icon/anim = ma_build_anim_td(64, 64, 4, 4)

    var/icon/cropped = icon(anim)
    cropped.Crop(1, 1, 32, 32)
    var/icon/scaled = icon(anim)
    scaled.Scale(96, 96)

    var/icon/ref_crop_4 = ma_build_anim_td(32, 32, 4, 4)
    var/icon/ref_crop_1 = ma_build_anim_td(32, 32, 1, 1)
    var/icon/ref_scale_4 = ma_build_anim_td(96, 96, 4, 4)
    var/icon/ref_scale_1 = ma_build_anim_td(96, 96, 1, 1)

    var/p_crop = "tmp_ma_87708_td_crop.dmi"
    var/p_scale = "tmp_ma_87708_td_scale.dmi"
    var/p_rc4 = "tmp_ma_87708_td_rc4.dmi"
    var/p_rc1 = "tmp_ma_87708_td_rc1.dmi"
    var/p_rs4 = "tmp_ma_87708_td_rs4.dmi"
    var/p_rs1 = "tmp_ma_87708_td_rs1.dmi"
    fcopy(cropped, p_crop)
    fcopy(scaled, p_scale)
    fcopy(ref_crop_4, p_rc4)
    fcopy(ref_crop_1, p_rc1)
    fcopy(ref_scale_4, p_rs4)
    fcopy(ref_scale_1, p_rs1)

    CHECK_EQ(md5(file(p_rc4)) != md5(file(p_rc1)), 1)
    CHECK_EQ(md5(file(p_crop)), md5(file(p_rc4)))
    CHECK_EQ(md5(file(p_crop)) != md5(file(p_rc1)), 1)

    CHECK_EQ(md5(file(p_rs4)) != md5(file(p_rs1)), 1)
    CHECK_EQ(md5(file(p_scale)), md5(file(p_rs4)))
    CHECK_EQ(md5(file(p_scale)) != md5(file(p_rs1)), 1)

    var/icon/re_crop = icon(file(p_crop))
    CHECK_EQ(re_crop.Width(), 32)
    CHECK_EQ(re_crop.Height(), 32)
    var/icon/cf1 = icon(re_crop, "anim", SOUTH, 1)
    var/icon/cf2 = icon(re_crop, "anim", SOUTH, 2)
    CHECK_EQ(cf1.GetPixel(1, 1), "#ff0000")
    CHECK_EQ(cf2.GetPixel(1, 1), "#00ff00")

    var/icon/re_scale = icon(file(p_scale))
    CHECK_EQ(re_scale.Width(), 96)
    CHECK_EQ(re_scale.Height(), 96)
    var/icon/sf1 = icon(re_scale, "anim", SOUTH, 1)
    var/icon/sf2 = icon(re_scale, "anim", SOUTH, 2)
    CHECK_EQ(sf1.GetPixel(1, 1), "#ff0000")
    CHECK_EQ(sf2.GetPixel(1, 1), "#00ff00")

    fdel(p_crop)
    fdel(p_scale)
    fdel(p_rc4)
    fdel(p_rc1)
    fdel(p_rs4)
    fdel(p_rs1)
