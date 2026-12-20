/proc/register_lifetime_wave4()
    test("savefile/filters/empty_omit", /proc/test_lt4_savefile_filters_empty_omit, 2464017)
    test("spatial/query/release_bounds", /proc/test_lt4_spatial_query_release_bounds, 1224959)
    test("objects/lifetime/particles_datums", /proc/test_lt4_particles_datums, 2718031)
    test("objects/lifetime/transform_write_matrix", /proc/test_lt4_transform_write_matrix, 1999868)
    test("savefile/transform/issaved_roundtrip", /proc/test_lt4_transform_issaved_roundtrip, 1980116)
    test("savefile/contents/locate_tag", /proc/test_lt4_contents_locate_tag, 1923131)
    test("savefile/appearance/color_alpha_blend", /proc/test_lt4_appearance_color_alpha_blend, 1661779)
    test("objects/lifetime/matrix_ops_release", /proc/test_lt4_matrix_ops_release, 1426048)
    test("objects/lifetime/transform_read_release", /proc/test_lt4_transform_read_release, 1399006)
    test("objects/lifetime/matrix_ctor_release", /proc/test_lt4_matrix_ctor_release, 1389997)
    test("savefile/image/vars_roundtrip", /proc/test_lt4_image_vars_roundtrip, 118151)
    test("icons/persist/modified_file_savefile", /proc/test_lt4_icons_persist_modified, 114040)
    test("savefile/overlays/pixel_offset_range", /proc/test_lt4_overlays_pixel_offset_range, 85780)
    test("savefile/paths/repeated_decks", /proc/test_lt4_paths_repeated_decks, 2204189)
    test("savefile/reopen/overwrite", /proc/test_lt4_savefile_reopen_overwrite, 1867917)
    test("savefile/dir/remove_nonexistent", /proc/test_lt4_dir_remove_nonexistent, 109218)
    test("savefile/underlays/overwrite_clean", /proc/test_lt4_underlays_overwrite_clean, 99099)
    test("savefile/overlays/named_remove", /proc/test_lt4_overlays_named_remove, 91690)
    test("appearance/filters/animate_release", /proc/test_lt4_filters_animate_release, 2812636)

// --- Shared helpers ---

/proc/nt_lt4_has_field(atom/subject, field)
    var/savefile/f = new
    f["entry"] << subject
    f.cd = "/entry/.0"
    var/list/entries = f.dir.Copy()
    return (field in entries)

/proc/nt_lt4_count_matrices()
    var/n = 0
    for(var/matrix/m)
        n++
    return n

/proc/nt_lt4_safe_fdel(path)
    if(fexists(path))
        fdel(path)

// --- 2464017: Default atom omits empty filters field in savefile ---

/proc/test_lt4_savefile_filters_empty_omit()
    var/obj/fresh = new
    var/obj/populated = new
    populated.filters = filter(type = "blur", size = 2)
    var/obj/cleared_list = new
    cleared_list.filters = filter(type = "blur", size = 2)
    cleared_list.filters = list()
    var/obj/cleared_null = new
    cleared_null.filters = filter(type = "blur", size = 2)
    cleared_null.filters = null

    CHECK_EQ(nt_lt4_has_field(fresh, "filters"), 0)
    CHECK_EQ(nt_lt4_has_field(populated, "filters"), 1)
    CHECK_EQ(nt_lt4_has_field(cleared_list, "filters"), 0)
    CHECK_EQ(nt_lt4_has_field(cleared_null, "filters"), 0)

    del fresh
    del populated
    del cleared_list
    del cleared_null

// --- 1224959: bounds() and obounds() release references on return ---

/proc/nt_lt4_call_bounds(obj/subject)
    var/list/res = bounds(subject)
    return res.len

/proc/nt_lt4_call_obounds(obj/subject)
    var/list/res = obounds(subject)
    return res.len

/proc/test_lt4_spatial_query_release_bounds()
    var/turf/t = locate(2, 2, 1)
    var/obj/a = new(t)
    var/obj/b = new(t)
    var/ba = refcount(a)
    var/bb = refcount(b)

    CHECK_EQ(nt_lt4_call_bounds(a) >= 2, 1)
    CHECK_EQ(refcount(a) - ba, 0)
    CHECK_EQ(refcount(b) - bb, 0)

    CHECK_EQ(nt_lt4_call_obounds(a) >= 1, 1)
    CHECK_EQ(refcount(a) - ba, 0)
    CHECK_EQ(refcount(b) - bb, 0)

    var/list/held = bounds(a)
    CHECK_EQ(b in held, 1)
    CHECK_EQ(refcount(b) - bb >= 1, 1)
    held = null
    CHECK_EQ(refcount(b) - bb, 0)

    del a
    del b

// --- 2718031: Tracked datums survive creation/deletion of movables with/without particles ---

var/list/nt_lt4_tracked_dels = list()

/datum/nt_lt4_tracked
    var/marker

    New(m)
        marker = m

    Del()
        nt_lt4_tracked_dels += marker
        return ..()

/particles/nt_lt4_puff
    count = 1

/proc/test_lt4_particles_datums()
    nt_lt4_tracked_dels = list()
    var/list/kept = list()
    for(var/i = 1 to 8)
        kept += new /datum/nt_lt4_tracked("keep_[i]")

    // Group 1: movables with particles left unset
    for(var/i = 1 to 16)
        var/obj/o = new
        del o

    CHECK_EQ(nt_lt4_tracked_dels.len, 0)
    for(var/i = 1 to 8)
        var/datum/nt_lt4_tracked/d = kept[i]
        CHECK_EQ(istype(d, /datum/nt_lt4_tracked), 1)
        CHECK_EQ(d.marker, "keep_[i]")

    // Group 2: movables with particles assigned
    for(var/i = 1 to 16)
        var/obj/o = new
        o.particles = new /particles/nt_lt4_puff
        del o

    CHECK_EQ(nt_lt4_tracked_dels.len, 0)
    for(var/i = 1 to 8)
        var/datum/nt_lt4_tracked/d = kept[i]
        CHECK_EQ(istype(d, /datum/nt_lt4_tracked), 1)
        CHECK_EQ(d.marker, "keep_[i]")

    // Explicit cleanup triggers Del() for all 8 tracked datums
    for(var/datum/nt_lt4_tracked/d in kept)
        del d
    kept = null
    CHECK_EQ(nt_lt4_tracked_dels.len, 8)
    nt_lt4_tracked_dels = list()

// --- 1999868: initial(transform) and default Write() matrix cleanup ---

/mob/nt_lt4_xform_mob
    transform = matrix(1, 0, 4, 0, 1, 5)

/mob/nt_lt4_colorm_mob
    color = list(1, 0, 0, 0, 0.5, 0, 0, 0, 0.25)

/proc/nt_lt4_read_initial_xform_batch()
    var/mob/nt_lt4_xform_mob/m = new
    var/ok = 0
    for(var/i = 1 to 10)
        var/matrix/im = initial(m.transform)
        if(istype(im, /matrix) && im.c == 4 && im.f == 5)
            ok++
    del m
    return ok

/proc/nt_lt4_save_xform_mob_cycle()
    var/mob/nt_lt4_xform_mob/ctrl = new
    var/mob/nt_lt4_xform_mob/src_m = new
    src_m.transform = matrix(2, 0, 6, 0, 3, 7)
    var/savefile/f = new
    f["m"] << src_m
    var/mob/nt_lt4_xform_mob/loaded
    f["m"] >> loaded
    var/ok = istype(loaded, /mob/nt_lt4_xform_mob) && istype(loaded.transform, /matrix)         && loaded.transform.a == 2 && loaded.transform.c == 6         && loaded.transform.e == 3 && loaded.transform.f == 7         && ctrl.transform.c == 4 && ctrl.transform.f == 5
    del loaded
    del src_m
    del ctrl
    return ok

/proc/nt_lt4_save_colorm_mob_cycle()
    var/mob/nt_lt4_colorm_mob/ctrl = new
    var/mob/nt_lt4_colorm_mob/src_m = new
    var/savefile/f = new
    f["m"] << src_m
    var/mob/nt_lt4_colorm_mob/loaded
    f["m"] >> loaded
    var/ok = istype(loaded, /mob/nt_lt4_colorm_mob) && islist(loaded.color)         && length(loaded.color) == length(ctrl.color)         && loaded.color[5] == ctrl.color[5] && loaded.color[9] == ctrl.color[9]
    del loaded
    del src_m
    del ctrl
    return ok

/proc/test_lt4_transform_write_matrix()
    // Warm up enumeration and internal caches
    CHECK_EQ(nt_lt4_read_initial_xform_batch(), 10)
    CHECK_EQ(nt_lt4_save_xform_mob_cycle(), 1)
    CHECK_EQ(nt_lt4_save_colorm_mob_cycle(), 1)
    var/base = nt_lt4_count_matrices()

    CHECK_EQ(nt_lt4_read_initial_xform_batch(), 10)
    CHECK_EQ(nt_lt4_count_matrices(), base)

    CHECK_EQ(nt_lt4_save_xform_mob_cycle(), 1)
    CHECK_EQ(nt_lt4_count_matrices(), base)

    CHECK_EQ(nt_lt4_save_colorm_mob_cycle(), 1)
    CHECK_EQ(nt_lt4_count_matrices(), base)

// --- 1980116: issaved(transform) and matrix coefficient round-trip ---

/proc/test_lt4_transform_issaved_roundtrip()
    var/obj/o = new
    CHECK_EQ(issaved(o.transform), 1)
    o.transform = matrix(2, 0.5, 10, -0.5, 3, -7)

    var/savefile/f = new
    f["obj"] << o
    var/obj/loaded
    f["obj"] >> loaded

    CHECK_EQ(istype(loaded, /obj), 1)
    CHECK_EQ(istype(loaded.transform, /matrix), 1)
    if(istype(loaded.transform, /matrix))
        CHECK_EQ(loaded.transform.a, 2)
        CHECK_EQ(loaded.transform.b, 0.5)
        CHECK_EQ(loaded.transform.c, 10)
        CHECK_EQ(loaded.transform.d, -0.5)
        CHECK_EQ(loaded.transform.e, 3)
        CHECK_EQ(loaded.transform.f, -7)

    var/obj/ctrl = new
    f["ctrl"] << ctrl
    var/obj/ctrl_loaded
    f["ctrl"] >> ctrl_loaded
    CHECK_EQ(istype(ctrl_loaded, /obj), 1)
    CHECK_EQ(ctrl_loaded.transform.a, 1)
    CHECK_EQ(ctrl_loaded.transform.e, 1)
    CHECK_EQ(ctrl_loaded.transform.c, 0)
    CHECK_EQ(ctrl_loaded.transform.f, 0)

    del o
    del loaded
    del ctrl
    del ctrl_loaded

// --- 1923131: Reloaded tagged contents found via scoped locate ---

/obj/nt_lt4_tagged_child
    var/label = ""

/proc/test_lt4_contents_locate_tag()
    var/tag_a = "nt_lt4_tag_alpha_[world.process]"
    var/tag_b = "nt_lt4_tag_beta_[world.process]"

    var/obj/holder = new
    var/obj/nt_lt4_tagged_child/ca = new(holder)
    ca.tag = tag_a
    ca.label = "alpha"
    var/obj/nt_lt4_tagged_child/cb = new(holder)
    cb.tag = tag_b
    cb.label = "beta"

    var/savefile/f = new
    f["holder"] << holder

    del ca
    del cb
    del holder

    var/obj/reloaded
    f["holder"] >> reloaded
    CHECK_EQ(istype(reloaded, /obj), 1)
    CHECK_EQ(reloaded.contents.len, 2)

    var/obj/nt_lt4_tagged_child/scan_a
    var/obj/nt_lt4_tagged_child/scan_b
    for(var/obj/nt_lt4_tagged_child/item in reloaded.contents)
        if(item.tag == tag_a)
            scan_a = item
        else if(item.tag == tag_b)
            scan_b = item

    CHECK_EQ(istype(scan_a, /obj/nt_lt4_tagged_child), 1)
    CHECK_EQ(istype(scan_b, /obj/nt_lt4_tagged_child), 1)
    CHECK_EQ((locate(tag_a) in reloaded.contents) == scan_a, 1)
    CHECK_EQ((locate(tag_b) in reloaded.contents) == scan_b, 1)
    CHECK_EQ(locate(tag_a) == scan_a, 1)
    CHECK_EQ(locate(tag_b) == scan_b, 1)

    del scan_a
    del scan_b
    del reloaded

// --- 1661779: Nondefault color, alpha, and blend_mode survive savefile round-trip ---

/proc/test_lt4_appearance_color_alpha_blend()
    var/savefile/f = new

    var/obj/o_color = new
    o_color.color = "#ffbbaa"
    CHECK_EQ(issaved(o_color.color), 1)
    f["color"] << o_color
    var/obj/r_color
    f["color"] >> r_color
    CHECK_EQ(istype(r_color, /obj), 1)
    CHECK_EQ(lowertext(r_color.color), "#ffbbaa")

    var/obj/o_alpha = new
    o_alpha.alpha = 128
    CHECK_EQ(issaved(o_alpha.alpha), 1)
    f["alpha"] << o_alpha
    var/obj/r_alpha
    f["alpha"] >> r_alpha
    CHECK_EQ(istype(r_alpha, /obj), 1)
    CHECK_EQ(r_alpha.alpha, 128)

    var/obj/o_blend = new
    o_blend.blend_mode = BLEND_ADD
    CHECK_EQ(issaved(o_blend.blend_mode), 1)
    f["blend"] << o_blend
    var/obj/r_blend
    f["blend"] >> r_blend
    CHECK_EQ(istype(r_blend, /obj), 1)
    CHECK_EQ(r_blend.blend_mode, BLEND_ADD)

    del o_color
    del r_color
    del o_alpha
    del r_alpha
    del o_blend
    del r_blend

// --- 1426048: Compound matrix multiply and turn() reassignment release temporaries ---

/proc/nt_lt4_matrix_compound_mul()
    var/matrix/one = new
    one *= new /matrix(2, 0, 3, 0, 4, 5)
    var/matrix/ctrl = new
    ctrl.Multiply(new /matrix(2, 0, 3, 0, 4, 5))
    return (one.a == ctrl.a && one.b == ctrl.b && one.c == ctrl.c         && one.d == ctrl.d && one.e == ctrl.e && one.f == ctrl.f)

/proc/nt_lt4_matrix_turn_reassign()
    var/matrix/one = new
    one = turn(one, 90)
    var/matrix/ctrl = new
    ctrl.Turn(90)
    return (abs(one.a - ctrl.a) < 0.001 && abs(one.b - ctrl.b) < 0.001         && abs(one.d - ctrl.d) < 0.001 && abs(one.e - ctrl.e) < 0.001)

/proc/test_lt4_matrix_ops_release()
    CHECK_EQ(nt_lt4_matrix_compound_mul(), 1)
    CHECK_EQ(nt_lt4_matrix_turn_reassign(), 1)
    var/base = nt_lt4_count_matrices()

    for(var/i = 1 to 10)
        CHECK_EQ(nt_lt4_matrix_compound_mul(), 1)
    CHECK_EQ(nt_lt4_count_matrices(), base)

    for(var/i = 1 to 10)
        CHECK_EQ(nt_lt4_matrix_turn_reassign(), 1)
    CHECK_EQ(nt_lt4_count_matrices(), base)

// --- 1399006: Reading, mutating, and writing atom.transform does not leak matrices ---

/proc/nt_lt4_xform_rmw_helper()
    var/obj/o = new
    o.transform = matrix(1, 0, 2, 0, 1, 3)
    for(var/i = 1 to 12)
        var/matrix/m = o.transform
        m.Turn(15)
        m.Scale(1.05)
        o.transform = m
    var/ok = istype(o.transform, /matrix)
    del o
    return ok

/proc/nt_lt4_xform_readonly_helper()
    var/obj/o = new
    o.transform = matrix(1, 0, 2, 0, 1, 3)
    var/hits = 0
    for(var/i = 1 to 12)
        var/matrix/m = o.transform
        if(m.c == 2 && m.f == 3)
            hits++
    del o
    return hits

/proc/nt_lt4_xform_noread_helper()
    var/obj/o = new
    for(var/i = 1 to 12)
        o.transform = matrix(1, 0, 2, 0, 1, 3)
    del o

/proc/test_lt4_transform_read_release()
    CHECK_EQ(nt_lt4_xform_rmw_helper(), 1)
    CHECK_EQ(nt_lt4_xform_readonly_helper(), 12)
    CHECK_CALL(nt_lt4_xform_noread_helper())
    var/base = nt_lt4_count_matrices()

    CHECK_EQ(nt_lt4_xform_rmw_helper(), 1)
    CHECK_EQ(nt_lt4_count_matrices(), base)

    CHECK_EQ(nt_lt4_xform_readonly_helper(), 12)
    CHECK_EQ(nt_lt4_count_matrices(), base)

    CHECK_CALL(nt_lt4_xform_noread_helper())
    CHECK_EQ(nt_lt4_count_matrices(), base)

// --- 1389997: Discarded matrix() constructors release cleanly ---

/proc/nt_lt4_mat_ctor_zero()
    for(var/i = 1 to 20)
        matrix()

/proc/nt_lt4_mat_ctor_rotate()
    for(var/i = 1 to 20)
        matrix(45, MATRIX_ROTATE)

/proc/nt_lt4_mat_ctor_scale()
    for(var/i = 1 to 20)
        matrix(2, 3, MATRIX_SCALE)

/proc/nt_lt4_mat_ctor_translate()
    for(var/i = 1 to 20)
        matrix(4, 5, MATRIX_TRANSLATE)

/proc/test_lt4_matrix_ctor_release()
    nt_lt4_mat_ctor_zero()
    var/base = nt_lt4_count_matrices()

    CHECK_CALL(nt_lt4_mat_ctor_zero())
    CHECK_EQ(nt_lt4_count_matrices(), base)

    CHECK_CALL(nt_lt4_mat_ctor_rotate())
    CHECK_EQ(nt_lt4_count_matrices(), base)

    CHECK_CALL(nt_lt4_mat_ctor_scale())
    CHECK_EQ(nt_lt4_count_matrices(), base)

    CHECK_CALL(nt_lt4_mat_ctor_translate())
    CHECK_EQ(nt_lt4_count_matrices(), base)

// --- 118151: Reading image vars and round-tripping image-bearing datum ---

/datum/nt_lt4_img_carrier
    var/image/pic
    var/label = ""

/proc/test_lt4_image_vars_roundtrip()
    var/image/img = image('isolated/grid.gif', icon_state = "s1")
    var/read_err
    var/seen_vars = 0
    var/seen_state = null
    try
        for(var/v in img.vars)
            var/tmp_val = img.vars[v]
            seen_vars++
            if(v == "icon_state")
                seen_state = tmp_val
    catch(var/exception/e1)
        read_err = e1.name
    CHECK_EQ(read_err, null)
    CHECK_EQ(seen_vars > 0, 1)
    CHECK_EQ(seen_state, "s1")

    var/datum/nt_lt4_img_carrier/carrier = new
    carrier.pic = img
    carrier.label = "carrier_ok"

    var/savefile/f = new
    var/rt_err
    var/datum/nt_lt4_img_carrier/loaded
    try
        f["carrier"] << carrier
        f["carrier"] >> loaded
    catch(var/exception/e2)
        rt_err = e2.name
    CHECK_EQ(rt_err, null)
    CHECK_EQ(istype(loaded, /datum/nt_lt4_img_carrier), 1)
    if(istype(loaded, /datum/nt_lt4_img_carrier))
        CHECK_EQ(loaded.label, "carrier_ok")
        CHECK_EQ(istype(loaded.pic, /image), 1)
        if(istype(loaded.pic, /image))
            CHECK_EQ(loaded.pic.icon_state, "s1")

// --- 114040: Persist modified icon through file and savefile APIs ---

/proc/test_lt4_icons_persist_modified()
    var/p_fcopy = "naptime-lt4-ic1-[world.process].dmi"
    var/p_rsc = "naptime-lt4-ic2-[world.process].dmi"
    nt_lt4_safe_fdel(p_fcopy)
    nt_lt4_safe_fdel(p_rsc)

    var/icon/ic = icon('isolated/grid.gif')
    ic.Crop(1, 1, 4, 4)
    ic.DrawBox("#ff0000", 1, 1, 1, 1)
    ic.SwapColor("#ff0000", "#00aa55")
    ic.DrawBox("#112233", 2, 2, 2, 2)
    CHECK_EQ(ic.Width(), 4)
    CHECK_EQ(ic.Height(), 4)
    CHECK_EQ(ic.GetPixel(1, 1), "#00aa55")
    CHECK_EQ(ic.GetPixel(2, 2), "#112233")

    var/err
    try
        CHECK_EQ(fcopy(ic, p_fcopy), 1)
        CHECK_EQ(fexists(p_fcopy), 1)
        var/icon/from_fcopy = icon(file(p_fcopy))
        CHECK_EQ(from_fcopy.Width(), 4)
        CHECK_EQ(from_fcopy.Height(), 4)
        CHECK_EQ(from_fcopy.GetPixel(1, 1), "#00aa55")
        CHECK_EQ(from_fcopy.GetPixel(2, 2), "#112233")

        var/rsc = fcopy_rsc(ic)
        CHECK_EQ(fcopy(rsc, p_rsc), 1)
        CHECK_EQ(fexists(p_rsc), 1)
        var/icon/from_rsc = icon(file(p_rsc))
        CHECK_EQ(from_rsc.Width(), 4)
        CHECK_EQ(from_rsc.Height(), 4)
        CHECK_EQ(from_rsc.GetPixel(1, 1), "#00aa55")
        CHECK_EQ(from_rsc.GetPixel(2, 2), "#112233")

        var/savefile/sf = new
        sf["ic"] << ic
        var/got_sf
        sf["ic"] >> got_sf
        CHECK_EQ(isicon(got_sf), 1)
        var/icon/from_sf = icon(got_sf)
        CHECK_EQ(from_sf.Width(), 4)
        CHECK_EQ(from_sf.Height(), 4)
        CHECK_EQ(from_sf.GetPixel(1, 1), "#00aa55")
        CHECK_EQ(from_sf.GetPixel(2, 2), "#112233")
    catch(var/exception/e)
        err = e
    nt_lt4_safe_fdel(p_fcopy)
    nt_lt4_safe_fdel(p_rsc)
    CHECK_EQ(fexists(p_fcopy), 0)
    CHECK_EQ(fexists(p_rsc), 0)
    if(err)
        throw err

// --- 85780: Savefile preserves overlay pixel_x/pixel_y outside +/-127 ---

/proc/test_lt4_overlays_pixel_offset_range()
    var/obj/o = new
    var/mutable_appearance/ov_pos = new
    ov_pos.icon_state = "pos"
    ov_pos.pixel_x = 200
    ov_pos.pixel_y = 315
    var/mutable_appearance/ov_neg = new
    ov_neg.icon_state = "neg"
    ov_neg.pixel_x = -200
    ov_neg.pixel_y = -315
    o.overlays += ov_pos
    o.overlays += ov_neg

    var/savefile/f = new
    f["obj"] << o
    var/obj/loaded
    f["obj"] >> loaded

    CHECK_EQ(istype(loaded, /obj), 1)
    CHECK_EQ(length(loaded.overlays), 2)
    if(length(loaded.overlays) >= 2)
        CHECK_EQ(loaded.overlays[1]:pixel_x, 200)
        CHECK_EQ(loaded.overlays[1]:pixel_y, 315)
        CHECK_EQ(loaded.overlays[2]:pixel_x, -200)
        CHECK_EQ(loaded.overlays[2]:pixel_y, -315)

    del o
    del loaded

// --- 2204189: Nested decks of repeated valid object paths survive savefile round-trip ---

/obj/nt_lt4_card/alpha
/obj/nt_lt4_card/beta
/obj/nt_lt4_card/gamma

/datum/nt_lt4_deck_holder
    var/list/decks

/proc/test_lt4_paths_repeated_decks()
    var/list/main_deck = list(
        /obj/nt_lt4_card/alpha,
        /obj/nt_lt4_card/beta,
        /obj/nt_lt4_card/alpha,
        /obj/nt_lt4_card/gamma,
        /obj/nt_lt4_card/beta,
        /obj/nt_lt4_card/alpha,
    )
    var/list/side_deck = list(
        /obj/nt_lt4_card/gamma,
        /obj/nt_lt4_card/gamma,
        /obj/nt_lt4_card/alpha,
    )
    var/datum/nt_lt4_deck_holder/h = new
    h.decks = list("main" = main_deck.Copy(), "side" = side_deck.Copy())

    var/savefile/f = new
    f["holder"] << h
    var/datum/nt_lt4_deck_holder/loaded
    f["holder"] >> loaded

    CHECK_EQ(istype(loaded, /datum/nt_lt4_deck_holder), 1)
    CHECK_EQ(islist(loaded.decks), 1)
    var/list/got_main = loaded.decks["main"]
    var/list/got_side = loaded.decks["side"]
    CHECK_EQ(got_main.len, main_deck.len)
    CHECK_EQ(got_side.len, side_deck.len)
    for(var/i = 1 to main_deck.len)
        CHECK_EQ(ispath(got_main[i]), 1)
        CHECK_EQ(got_main[i], main_deck[i])
    for(var/i = 1 to side_deck.len)
        CHECK_EQ(ispath(got_side[i]), 1)
        CHECK_EQ(got_side[i], side_deck[i])

    var/exported = f.ExportText("/")
    var/savefile/ft = new
    ft.ImportText("/", exported)
    var/datum/nt_lt4_deck_holder/txt_loaded
    ft["holder"] >> txt_loaded
    CHECK_EQ(istype(txt_loaded, /datum/nt_lt4_deck_holder), 1)
    var/list/tm = txt_loaded.decks["main"]
    CHECK_EQ(tm.len, main_deck.len)
    for(var/i = 1 to main_deck.len)
        CHECK_EQ(tm[i], main_deck[i])

// --- 1867917: Reopening existing savefile overwrites keys with inferred and explicit new ---

/proc/nt_lt4_reopen_create(path)
    var/savefile/f = new(path)
    f["N"] << "first"
    f["control"] << "keep"
    f.Flush()
    del f

/proc/nt_lt4_reopen_inferred(path, value)
    var/savefile/f = new(path)
    f["N"] << value
    f.Flush()
    del f

/proc/nt_lt4_reopen_explicit(path, value)
    var/savefile/f = new /savefile(path)
    f["N"] << value
    f.Flush()
    del f

/proc/nt_lt4_reopen_read(path)
    var/savefile/f = new(path)
    var/list/pair = list(f["N"], f["control"])
    del f
    return pair

/proc/test_lt4_savefile_reopen_overwrite()
    var/path = "naptime-lt4-reopen-[world.process].sav"
    nt_lt4_safe_fdel(path)
    var/err
    try
        nt_lt4_reopen_create(path)
        var/list/p1 = nt_lt4_reopen_read(path)
        CHECK_EQ(p1[1], "first")
        CHECK_EQ(p1[2], "keep")

        nt_lt4_reopen_inferred(path, "second")
        var/list/p2 = nt_lt4_reopen_read(path)
        CHECK_EQ(p2[1], "second")
        CHECK_EQ(p2[2], "keep")

        nt_lt4_reopen_explicit(path, "third")
        var/list/p3 = nt_lt4_reopen_read(path)
        CHECK_EQ(p3[1], "third")
        CHECK_EQ(p3[2], "keep")
    catch(var/exception/e)
        err = e
    nt_lt4_safe_fdel(path)
    CHECK_EQ(fexists(path), 0)
    if(err)
        throw err

// --- 109218: Removing nonexistent, null, 0, or "" entry from savefile.dir ---

/proc/nt_lt4_make_populated_sf()
    var/savefile/f = new
    f["hi"] << 6
    f["s"] << 53
    f["lol"] << "LOL"
    return f

/proc/test_lt4_dir_remove_nonexistent()
    // Control: removing nonexistent string key keeps all entries intact
    var/savefile/f_str = nt_lt4_make_populated_sf()
    f_str.dir -= "missing_key"
    CHECK_EQ(f_str.dir.len, 3)
    CHECK_EQ(f_str["hi"], 6)
    CHECK_EQ(f_str["s"], 53)
    CHECK_EQ(f_str["lol"], "LOL")

    // Report triggers: null, 0, and ""
    var/savefile/f_null = nt_lt4_make_populated_sf()
    f_null.dir -= null
    CHECK_EQ(f_null.dir.len, 3)
    CHECK_EQ(f_null["hi"], 6)

    var/savefile/f_zero = nt_lt4_make_populated_sf()
    f_zero.dir -= 0
    CHECK_EQ(f_zero.dir.len, 3)
    CHECK_EQ(f_zero["s"], 53)

    var/savefile/f_empty = nt_lt4_make_populated_sf()
    f_empty.dir -= ""
    CHECK_EQ(f_empty.dir.len, 3)
    CHECK_EQ(f_empty["lol"], "LOL")

// --- 99099: Overwriting a saved mob with a clean appearance removes old underlays ---

/proc/test_lt4_underlays_overwrite_clean()
    var/path = "naptime-lt4-underlay-[world.process].sav"
    nt_lt4_safe_fdel(path)
    var/err
    try
        var/mob/m = new
        m.underlays += "badge_underlay"
        m.underlays += 'isolated/grid.gif'
        var/savefile/f1 = new(path)
        f1["mob"] << m
        f1.Flush()
        del f1
        del m

        var/savefile/f2 = new(path)
        var/mob/loaded
        f2["mob"] >> loaded
        CHECK_EQ(istype(loaded, /mob), 1)
        CHECK_EQ(length(loaded.underlays), 2)
        loaded.underlays = null
        CHECK_EQ(length(loaded.underlays), 0)
        f2["mob"] << loaded
        f2.Flush()
        del f2
        del loaded

        var/savefile/f3 = new(path)
        var/mob/reloaded
        f3["mob"] >> reloaded
        del f3

        var/mob/clean_src = new
        var/savefile/f_ctrl = new
        f_ctrl["mob"] << clean_src
        var/mob/clean_loaded
        f_ctrl["mob"] >> clean_loaded

        CHECK_EQ(istype(reloaded, /mob), 1)
        CHECK_EQ(length(reloaded.underlays), 0)
        CHECK_EQ(length(reloaded.underlays), length(clean_loaded.underlays))
        CHECK_EQ(reloaded.icon, clean_loaded.icon)

        del reloaded
        del clean_src
        del clean_loaded
    catch(var/exception/e)
        err = e
    nt_lt4_safe_fdel(path)
    if(err)
        throw err

// --- 91690: Named overlay with default mouse_drop_pointer removed after savefile round-trip ---

/obj/nt_lt4_named_overlay
    name = "badge_ov"
    icon = 'isolated/grid.gif'

/proc/test_lt4_overlays_named_remove()
    var/obj/nt_lt4_named_overlay/lay = new

    // Control: unsaved removal succeeds with unchanged source
    var/obj/ctrl = new
    ctrl.overlays += lay
    CHECK_EQ(length(ctrl.overlays), 1)
    ctrl.overlays -= lay
    CHECK_EQ(length(ctrl.overlays), 0)

    var/obj/o = new
    o.overlays += lay
    var/savefile/f = new
    f["obj"] << o
    var/obj/loaded
    f["obj"] >> loaded

    CHECK_EQ(istype(loaded, /obj), 1)
    CHECK_EQ(length(loaded.overlays), 1)
    if(length(loaded.overlays))
        CHECK_EQ(loaded.overlays[1]:name, "badge_ov")
        CHECK_EQ(loaded.overlays[1]:mouse_drop_pointer, initial(lay.mouse_drop_pointer))
    loaded.overlays -= lay
    CHECK_EQ(length(loaded.overlays), 0)

    del lay
    del ctrl
    del o
    del loaded

// --- 2812636: Animated filter replacement releases previous filter references ---

/proc/test_lt4_filters_animate_release()
    // 1. Idle control: attach filter, detach, verify refcount returns to local-only baseline (1)
    var/obj/o_idle = new
    o_idle.filters += filter(type = "blur", size = 1)
    var/f_idle = o_idle.filters[1]
    CHECK_EQ(refcount(f_idle) >= 1, 1)
    o_idle.filters = null
    CHECK_EQ(refcount(f_idle), 1)
    del o_idle

    // 2. Completed animation (time = 1), wait for completion, then detach
    var/obj/o_comp = new
    o_comp.filters += filter(type = "blur", size = 1)
    var/f1 = o_comp.filters[1]
    animate(f1, size = 5, time = 1)
    var/f2 = o_comp.filters[1]
    sleep(2)
    o_comp.filters = null
    del o_comp
    CHECK_EQ(refcount(f1), 1)
    CHECK_EQ(refcount(f2), 1)

    // 3. Timed animation superseded immediately by a zero-duration animation, yield to complete, then detach
    var/obj/o_sup = new
    o_sup.filters += filter(type = "blur", size = 1)
    var/f3 = o_sup.filters[1]
    animate(f3, size = 5, time = 5)
    var/f4 = o_sup.filters[1]
    animate(f4, size = 3, time = 0)
    sleep(1)
    o_sup.filters = null
    del o_sup
    CHECK_EQ(refcount(f3), 1)
    CHECK_EQ(refcount(f4), 1)
