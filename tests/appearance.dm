/proc/register_appearance()
    test("appearance/image/vars_pixloc", /proc/test_image_vars_pixloc, list(2970007, 2973824))
    test("icons/mapcolors/rgba16", /proc/test_fe_mapcolors_rgba16, 2964093)
    test("appearance/mutable/overlay_remove", /proc/test_fe_mutable_overlay_remove, 2964212)
    test("appearance/color/alpha", /proc/test_color_alpha, 2992321)
#ifdef SAFE_APPEARANCE_COPY
    test("appearance/copy/constructor", /proc/test_copy_constructor, 2992949)
    test("appearance/copy/assignment", /proc/test_copy_assignment, 2992947)
#else
    skip("appearance/copy/constructor", "unsafe appearance references before 516.1691", 2992949)
    skip("appearance/copy/assignment", "unsafe appearance references before 516.1691", 2992947)
#endif

/proc/test_color_alpha()
    var/obj/a = new
    a.color = list(1,0,0,0, 0.2,1,0,0, 0,0,1,0, 0,0,0,0.4, 0,0,0,0)
    CHECK_EQ(a.alpha, 102)
    a.alpha = 37
    CHECK_EQ(a.alpha, 37)
    var/list/channels = a.color
    CHECK_EQ(round(channels[16] * 255, 1), 37)
    CHECK_EQ(channels[5], 0.2)
    del a

/proc/make_appearance(alpha)
    var/mutable_appearance/a = new()
    a.alpha = alpha
    a.render_source = "source_[alpha]"
    a.render_target = "target_[alpha]"
    a.icon_state = "state_[alpha]"
    return a

/proc/check_appearance_copy(mutable_appearance/copied)
    var/mutable_appearance/other = make_appearance(65)
    CHECK_EQ(copied.icon_state, "state_150")
    CHECK_EQ(copied.render_source, "source_150")
    CHECK_EQ(copied.render_target, "target_150")
    CHECK_EQ(copied.alpha, 150)
    copied.render_source = null
    copied.render_target = null
    CHECK_EQ(other.render_source, "source_65")
    CHECK_EQ(other.render_target, "target_65")

/proc/test_copy_constructor()
    var/mutable_appearance/original = make_appearance(150)
    var/mutable_appearance/copied = new(original)
    original.icon_state = "changed"
    del original
    check_appearance_copy(copied)

/proc/test_copy_assignment()
    var/mutable_appearance/original = make_appearance(150)
    var/mutable_appearance/copied = make_appearance(27)
    copied.appearance = original.appearance
    del original
    check_appearance_copy(copied)

/proc/fe_make_icon(width, height, fill)
    var/icon/ico = icon('isolated/grid.gif')
    ico.Crop(1, 1, width, height)
    ico.DrawBox(fill, 1, 1, width, height)
    return ico

/proc/test_fe_mapcolors_rgba16()
    var/icon/ic = fe_make_icon(2, 2, "#808080")
    CHECK_CALL(ic.MapColors(1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0.5))
    CHECK_EQ(ic.GetPixel(1, 1), "#80808080")

/proc/test_fe_mutable_overlay_remove()
    var/obj/o = new
    o.overlays += 'isolated/grid.gif'
    CHECK_EQ(o.overlays.len, 1)
    var/mutable_appearance/ma = new(o)
    CHECK_EQ(ma.overlays.len, 1)
    ma.overlays -= 'isolated/grid.gif'
    o.appearance = ma
    CHECK_EQ(o.overlays.len, 0)
    del o

/proc/test_image_vars_pixloc()
    var/image/img = new
    img.icon_state = "sample"
    CHECK_EQ("pixloc" in img.vars, 0)
    CHECK_EQ("icon_state" in img.vars, 1)
    CHECK_EQ(img.vars["icon_state"], "sample")
    del img
