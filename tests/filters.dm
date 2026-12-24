/proc/register_filters()
    test("appearance/filters/copy", /proc/test_appearance_filters_copy, 2961021)
    test("appearance/image/offsets", /proc/test_appearance_image_offsets, 2960992)
    test("appearance/image/offsets_named", /proc/test_appearance_image_offsets_named, 2960992)
    test("appearance/invisibility", /proc/test_appearance_invisibility)
    test("appearance/filters/outline", /proc/test_appearance_filters_outline)
    test("appearance/filters/animate_parallel", /proc/test_appearance_filters_animate_parallel, 2385361)
#if DM_BUILD >= 1655
    test("appearance/filters/offset", /proc/test_appearance_filters_offset)
#else
    unsupported("appearance/filters/offset", "requires 516.1655")
#endif
#if DM_BUILD >= 1643
    test("appearance/visibility", /proc/test_appearance_visibility, 2961367)
    test("appearance/filters/flags", /proc/test_appearance_filters_flags)
#else
    skip("appearance/visibility", "compiler rejects mutable_appearance.vis_flags before 515.1643", 2961367)
    unsupported("appearance/filters/flags", "requires 515.1643")
#endif
#if DM_BUILD >= 1648
    test("appearance/filters/names", /proc/test_appearance_filters_names, list(2992239, 2980598))
    test("appearance/icon/offsets", /proc/test_appearance_icon_offsets)
#else
    unsupported("appearance/filters/names", "requires 516", list(2992239, 2980598))
    unsupported("appearance/icon/offsets", "requires 516")
#endif
    test("appearance/filters/animate_abstract", /proc/test_appearance_filters_animate_abstract, 2349322)
#if DM_BUILD >= 1667
    test("appearance/filters/transform", /proc/test_appearance_filters_transform, 2975877)
#else
    skip("appearance/filters/transform", "unsafe transform before 516.1667", 2975877)
#endif
#if DM_BUILD >= 1648
    test("appearance/filters/replace", /proc/test_appearance_filters_replace, list(2992239, 2993729))
    test("appearance/filters/replace_adjacent", /proc/test_appearance_filters_replace_adjacent, 2993965)
    test("appearance/filters/replace_type", /proc/test_appearance_filters_replace_type, 2980598)
#else
    unsupported("appearance/filters/replace", "requires 516", list(2992239, 2993729))
    unsupported("appearance/filters/replace_adjacent", "requires 516", 2993965)
    unsupported("appearance/filters/replace_type", "requires 516", 2980598)
#endif
#if DM_BUILD >= 1690
    test("appearance/filters/owner_delete", /proc/test_appearance_filters_owner_delete, 2993175)
#else
    skip("appearance/filters/owner_delete", "unsafe filter reference before 516.1690", 2993175)
#endif

/proc/test_appearance_filters_copy()
    var/obj/a = new
    a.filters += filter(type = "blur", size = 3)
    var/obj/b = new
    CHECK_CALL(b.filters = a.filters.Copy())
    a.filters = null
    CHECK_EQ(length(b.filters), 1)
    if(length(b.filters))
        CHECK_EQ(b.filters[1]:size, 3)
    del a
    del b

/proc/test_appearance_image_offsets()
    var/image/i = image(icon(), null, "state", 2, NORTH, 16, 32, 64, 128)
    CHECK_EQ(i.pixel_x, 16)
    CHECK_EQ(i.pixel_y, 32)
    CHECK_EQ(i.pixel_z, 64)
    CHECK_EQ(i.pixel_w, 128)

/proc/test_appearance_image_offsets_named()
    var/image/both = image(icon(), null, "state", 2, NORTH, pixel_z = 64, pixel_w = 128)
    CHECK_EQ(both.pixel_z, 64)
    CHECK_EQ(both.pixel_w, 128)
    var/image/w_only = image(icon(), null, "state", 2, NORTH, pixel_w = 128)
    CHECK_EQ(w_only.pixel_z, 0)
    CHECK_EQ(w_only.pixel_w, 128)
    var/image/z_only = image(icon(), null, "state", 2, NORTH, pixel_z = 64)
    CHECK_EQ(z_only.pixel_z, 64)
    CHECK_EQ(z_only.pixel_w, 0)

/proc/test_appearance_invisibility()
    var/mutable_appearance/a = new
    a.invisibility = 31
    CHECK_EQ(a.invisibility, 31)

/proc/test_appearance_filters_outline()
    var/outline = filter(type = "outline", size = -2)
    CHECK_EQ(outline:size, -2)

/proc/test_appearance_filters_animate_parallel()
    var/obj/o = new
    for(var/i = 1 to 2)
        o.filters += filter(type = "blur")
        animate(o, alpha = 0, time = 1, flags = ANIMATION_PARALLEL)
        animate(o.filters[o.filters.len], size = 2, time = 1)
        animate(size = 0, time = 1)
    CHECK_EQ(length(o.filters), 2)
    del o

/proc/test_appearance_filters_offset()
    var/radial = filter(type = "radial_blur", size = 3, offset = 4)
    var/angular = filter(type = "angular_blur", size = 3, offset = 5)
    CHECK_EQ(radial:offset, 4)
    CHECK_EQ(angular:offset, 5)

#if DM_BUILD >= 1643
/proc/test_appearance_visibility()
    var/mutable_appearance/a = new
    a.vis_flags = VIS_HIDE
    CHECK_EQ(a.vis_flags, VIS_HIDE)

/proc/test_appearance_filters_flags()
    var/displace = filter(type = "displace", flags = FILTER_OVERLAY)
    CHECK_EQ(displace:flags, FILTER_OVERLAY)
#endif

#if DM_BUILD >= 1648
/proc/test_appearance_filters_names()
    var/obj/o = new
    o.filters += filter(type = "outline", size = 1, name = "edge")
    CHECK_EQ(o.filters["edge"]:size, 1)
    o.filters += filter(type = "outline", size = 2, name = "edge")
    CHECK_EQ(length(o.filters), 1)
    CHECK_EQ(o.filters["edge"]:size, 2)
    del o

/proc/test_appearance_icon_offsets()
    var/obj/o = new
    o.icon_w = 4
    o.icon_z = -7
    CHECK_EQ(o.icon_w, 4)
    CHECK_EQ(o.icon_z, -7)
    CHECK_EQ(o.pixel_w, 0)
    CHECK_EQ(o.pixel_z, 0)
    del o
#endif

/proc/test_appearance_filters_animate_abstract()
    var/raw = filter(type = "blur", size = 1)
    var/caught = 0
    var/msg = ""
    try
        animate(raw, size = 4, time = 1)
    catch(var/exception/e)
        caught = 1
        msg = e.name
    CHECK_EQ(caught, 1)
    CHECK_EQ(findtext(msg, "abstract filter") > 0, 1)

#if DM_BUILD >= 1667
/proc/test_appearance_filters_transform()
    var/matrix/m = matrix().Scale(0.5, 1)
    var/layer = filter(type = "layer", transform = m)
    var/matrix/copy = layer:transform
    CHECK_EQ(copy.a, 0.5)
    CHECK_EQ(copy.e, 1)
#endif

#if DM_BUILD >= 1648
/proc/test_appearance_filters_replace()
    var/mob/m = new
    m.filters += filter(type = "outline", size = 1, name = "a")
    m.filters += filter(type = "outline", size = 3, name = "b")
    m.filters[1] = filter(type = "outline", size = 2, name = "b")
    CHECK_EQ(length(m.filters), 1)
    CHECK_EQ(m.filters[1]:size, 2)
    CHECK_EQ(m.filters["b"]:size, 2)
    del m

/proc/test_appearance_filters_replace_adjacent()
    // Existing "B" immediately before target slot (assigned by index)
    var/obj/o_idx = new
    o_idx.filters += filter(type = "blur", size = 1, name = "B")
    o_idx.filters += filter(type = "blur", size = 2, name = "A")
    o_idx.filters[2] = filter(type = "outline", size = 5, name = "B")
    CHECK_EQ(length(o_idx.filters), 1)
    CHECK_EQ(o_idx.filters[1]:name, "B")
    CHECK_EQ(o_idx.filters[1]:type, "outline")
    CHECK_EQ(o_idx.filters[1]:size, 5)
    del o_idx

    // Existing "B" immediately before target slot (assigned by target name)
    var/obj/o_name = new
    o_name.filters += filter(type = "blur", size = 1, name = "B")
    o_name.filters += filter(type = "blur", size = 2, name = "A")
    o_name.filters["A"] = filter(type = "outline", size = 5, name = "B")
    CHECK_EQ(length(o_name.filters), 1)
    CHECK_EQ(o_name.filters[1]:name, "B")
    CHECK_EQ(o_name.filters[1]:type, "outline")
    CHECK_EQ(o_name.filters[1]:size, 5)
    del o_name

    // Non-adjacent before target slot (passing control)
    var/obj/o_far = new
    o_far.filters += filter(type = "blur", size = 1, name = "B")
    o_far.filters += filter(type = "blur", size = 2, name = "X")
    o_far.filters += filter(type = "blur", size = 3, name = "A")
    o_far.filters[3] = filter(type = "outline", size = 5, name = "B")
    CHECK_EQ(length(o_far.filters), 2)
    CHECK_EQ(o_far.filters[1]:name, "X")
    CHECK_EQ(o_far.filters[1]:type, "blur")
    CHECK_EQ(o_far.filters[1]:size, 2)
    CHECK_EQ(o_far.filters[2]:name, "B")
    CHECK_EQ(o_far.filters[2]:type, "outline")
    CHECK_EQ(o_far.filters[2]:size, 5)
    del o_far

    // Immediately after target slot (passing control)
    var/obj/o_after = new
    o_after.filters += filter(type = "blur", size = 1, name = "A")
    o_after.filters += filter(type = "blur", size = 2, name = "B")
    o_after.filters[1] = filter(type = "outline", size = 5, name = "B")
    CHECK_EQ(length(o_after.filters), 1)
    CHECK_EQ(o_after.filters[1]:name, "B")
    CHECK_EQ(o_after.filters[1]:type, "outline")
    CHECK_EQ(o_after.filters[1]:size, 5)
    del o_after

/proc/test_appearance_filters_replace_type()
    var/obj/o = new
    o.filters += filter(type = "blur", name = "first", size = 1)
    o.filters += filter(type = "motion_blur", name = "middle", x = 2, y = 1)
    o.filters += filter(type = "outline", name = "last", size = 2, color = "#ffff00")
    o.filters += filter(type = "rays", name = "middle", color = "#ff00ff")
    CHECK_EQ(length(o.filters), 3)
    var/middle_count = 0
    var/first_ok = 0
    var/last_ok = 0
    for(var/i = 1 to length(o.filters))
        var/f = o.filters[i]
        if(f:name == "middle")
            middle_count++
            CHECK_EQ(f:type, "rays")
        else if(f:name == "first")
            first_ok += (f:type == "blur" && f:size == 1)
        else if(f:name == "last")
            last_ok += (f:type == "outline" && f:size == 2)
    CHECK_EQ(middle_count, 1)
    CHECK_EQ(first_ok, 1)
    CHECK_EQ(last_ok, 1)
    CHECK_EQ(o.filters["middle"]:type, "rays")
    del o
#endif

#if DM_BUILD >= 1690
/proc/test_appearance_filters_owner_delete()
    var/obj/old = new
    var/list/held = old.filters
    held += filter(type = "blur", size = 5)
    var/effect = held[1]
    del old
    var/obj/fresh = new
    try
        held += filter(type = "blur", size = 9)
    catch
    CHECK_EQ(length(fresh.filters), 0)
    fresh.filters += filter(type = "blur", size = 4)
    try
        effect:size = 3
    catch
    CHECK_EQ(length(fresh.filters), 1)
    CHECK_EQ(fresh.filters[1]:size, 4)
    del fresh
#endif
