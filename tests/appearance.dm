#include "maps_wave5_a.dm"

/proc/register_appearance()
    register_maps_wave5_a()
    test("appearance/image/vars_pixloc", /proc/test_image_vars_pixloc, list(2970007, 2973824))
    test("icons/mapcolors/rgba16", /proc/test_fe_mapcolors_rgba16, 2964093)
    test("appearance/mutable/overlay_remove", /proc/test_fe_mutable_overlay_remove, 2964212)
    test("appearance/color/alpha", /proc/test_color_alpha, 2992321)
    test("appearance/color/animate_alpha", /proc/test_color_animate_alpha, 2992321)
    test("appearance/copy/overlays_independence", /proc/test_copy_overlays_independence)
#if DM_BUILD >= 1690
    test("appearance/copy/render_text", /proc/test_copy_render_text, 2992949)
#else
    skip("appearance/copy/render_text", "unsafe render text reference before 516.1690", 2992949)
#endif
#ifdef SAFE_APPEARANCE_COPY
    test("appearance/copy/constructor", /proc/test_copy_constructor, 2992949)
    test("appearance/copy/assignment", /proc/test_copy_assignment, 2992947)
    test("appearance/copy/assign_render_text", /proc/test_copy_assign_render_text, 2993670)
#else
    skip("appearance/copy/constructor", "unsafe appearance references before 516.1691", 2992949)
    skip("appearance/copy/assignment", "unsafe appearance references before 516.1691", 2992947)
    skip("appearance/copy/assign_render_text", "unsafe appearance references before 516.1691", 2993670)
#endif
    test("appearance/mutable/self_overlay", /proc/test_appearance_mutable_self_overlay, 2372083)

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

/proc/test_color_animate_alpha()
    var/obj/plain = new
    plain.alpha = 255
    animate(plain, alpha = 0, time = 0)
    CHECK_EQ(plain.alpha, 0)
    var/obj/tinted = new
    tinted.alpha = 255
    tinted.color = list(0.15, 0.15, 0.15, 0, 0.295, 0.295, 0.295, 0, 0.055, 0.055, 0.055, 0, 0, 0, 0, 1, 0, 0, 0, 0)
    animate(tinted, alpha = 0, time = 0)
    CHECK_EQ(tinted.alpha, 0)
    var/list/channels = tinted.color
    CHECK_EQ(channels[16], 0)
    CHECK_EQ(channels[5], 0.295)
    del plain
    del tinted

#if DM_BUILD >= 1690
/proc/test_copy_render_text()
    var/n = world.time + 1
    var/mutable_appearance/ma = new
    ma.render_target = "*target_[n]"
    ma.render_source = "*source_[n]"
    var/list/others = list()
    for(var/i = 1 to 10)
        others += "other_[n]_[i]"
    CHECK_EQ(ma.render_target, "*target_[n]")
    CHECK_EQ(ma.render_source, "*source_[n]")
#endif

/proc/test_appearance_mutable_self_overlay()
    var/mutable_appearance/ma = new
    ma.pixel_x = 32
    ma.overlays += ma
    var/obj/holder = new
    holder.appearance = ma
    CHECK_EQ(holder.pixel_x, 32)
    CHECK_EQ(length(holder.overlays), 0)
    del holder

#ifdef SAFE_APPEARANCE_COPY
/proc/test_copy_assign_render_text()
    var/n = world.time + 1
    var/obj/source = new
    source.render_target = "*target_[n]"
    source.render_source = "*source_[n]"
    var/mutable_appearance/copy = new
    copy.appearance = source
    copy.layer = 3
    source = null
    var/list/others = list()
    for(var/i = 1 to 10)
        others += "other_[n]_[i]"
    CHECK_EQ(copy.render_target, "*target_[n]")
    CHECK_EQ(copy.render_source, "*source_[n]")
#endif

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

/proc/test_copy_overlays_independence()
    var/obj/src_obj = new
    src_obj.overlays += "ov_a"
    src_obj.overlays += "ov_b"
    src_obj.underlays += "un_a"

    var/list/snap = src_obj.overlays.Copy()
    var/obj/dst_obj = new
    dst_obj.appearance = src_obj
    CHECK_EQ(dst_obj.overlays.len, 2)
    CHECK_EQ(dst_obj.overlays[1]:icon_state, "ov_a")
    CHECK_EQ(dst_obj.overlays[2]:icon_state, "ov_b")
    CHECK_EQ(dst_obj.underlays.len, 1)
    CHECK_EQ(dst_obj.underlays[1]:icon_state, "un_a")

    dst_obj.overlays += "ov_dst"
    dst_obj.overlays -= "ov_a"
    dst_obj.underlays = null
    CHECK_EQ(dst_obj.overlays.len, 2)
    CHECK_EQ(dst_obj.underlays.len, 0)
    CHECK_EQ(src_obj.overlays.len, 2)
    CHECK_EQ(src_obj.overlays[1]:icon_state, "ov_a")
    CHECK_EQ(src_obj.overlays[2]:icon_state, "ov_b")
    CHECK_EQ(src_obj.underlays.len, 1)
    CHECK_EQ(src_obj.underlays[1]:icon_state, "un_a")

    src_obj.overlays += "ov_src"
    src_obj.underlays += "un_src"
    CHECK_EQ(dst_obj.overlays.len, 2)
    CHECK_EQ(dst_obj.underlays.len, 0)
    CHECK_EQ(snap.len, 2)
    CHECK_EQ(snap[1]:icon_state, "ov_a")

#ifdef SAFE_APPEARANCE_COPY
    var/mutable_appearance/ma = new(src_obj)
    ma.overlays += "ov_ma"
    CHECK_EQ(ma.overlays.len, 4)
    CHECK_EQ(src_obj.overlays.len, 3)
    var/obj/third_obj = new
    third_obj.appearance = ma
    del ma
    CHECK_EQ(third_obj.overlays.len, 4)
    CHECK_EQ(third_obj.overlays[4]:icon_state, "ov_ma")
    CHECK_EQ(src_obj.overlays.len, 3)
    CHECK_EQ(src_obj.overlays[3]:icon_state, "ov_src")
    third_obj.overlays = null
    CHECK_EQ(third_obj.overlays.len, 0)
    CHECK_EQ(src_obj.overlays.len, 3)
    del third_obj
#endif
    del dst_obj
    del src_obj
