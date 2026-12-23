// Deterministic Rendering Wave 2 regression suite (additive module for client/rendering.dme).
// Built on render_helper.dm + capture_bridge.py with native DX9 shaders (d3dx9_43 + d3dcompiler_43).
// Integration hooks for parent DME:
//   - Call nt_rendering_wave2_register() from /proc/nt_client_register().
//   - Call nt_w2_cleanup(C) from /proc/nt_client_reset_skin(client/C) for interrupted-case recovery.
//   - Copy literal branches from known_failures_snippet.dm into DME-level /proc/known_failures(id).

/area/nt_w2_existing
    luminosity = 1
    layer = 10
    alpha = 0

/area/nt_w2_room
    luminosity = 1

/area/nt_w2_lit
    luminosity = 1
    plane = 15
    blend_mode = BLEND_ADD

/obj/nt_w2_vis_hidden
    parent_type = /obj/nt_render_fixture
    vis_flags = VIS_HIDE

/obj/nt_w2_vis_hidden_plane
    parent_type = /obj/nt_render_fixture
    vis_flags = VIS_INHERIT_PLANE | VIS_HIDE

/mob/nt_w2_carrier
    icon = null
    density = 0

/proc/nt_rendering_wave2_register()
    test("client/rendering/screen_loc/edge_offset", /proc/check_w2_edge_offset, 2956737)
    test("client/rendering/vis/hud_turf", /proc/check_w2_vis_hud_turf, 2973880)
    test("client/rendering/camera/nested_drop", /proc/check_w2_camera_nested_drop, 2985262)
    test("client/rendering/vis/hidden_turf", /proc/check_w2_vis_hidden_turf, 2988686)
    test("client/rendering/vis/reintroduce", /proc/check_w2_vis_reintroduce, 2923837)
    test("client/rendering/area/replace_in_view", /proc/check_w2_area_replace_in_view, 2935321)
    test("client/rendering/area/stationary_alpha", /proc/check_w2_area_stationary_alpha, 2934678)
    test("client/rendering/area/stationary_plane_alpha", /proc/check_w2_area_stationary_plane_alpha, 2977715)
    test("client/rendering/target/hidden_matrix", /proc/check_w2_target_hidden_matrix, 2975131)
    test("client/rendering/color/group_alpha", /proc/check_w2_color_group_alpha, 2975784)
    test("client/rendering/target/filter_overhang", /proc/check_w2_target_filter_overhang, 2951427)
    test("client/rendering/target/relay_alignment", /proc/check_w2_target_relay_alignment, 2924218)
    test("client/rendering/maptext/nowrap", /proc/check_w2_maptext_nowrap, 2981493)
    test("client/rendering/maptext/family_rule", /proc/check_w2_maptext_family_rule, 2983385)
    test("client/rendering/maptext/bottom_overflow", /proc/check_w2_maptext_bottom_overflow, 2983497)
    test("client/rendering/maptext/quoted_style", /proc/check_w2_maptext_quoted_style, 2984928)
    test("client/rendering/maptext/wrap_style", /proc/check_w2_maptext_wrap_style, 2949365)
    test("client/rendering/animation/recycled_origin", /proc/check_w2_animation_recycled_origin, 2920281)
    test("client/rendering/vis/z_level_image", /proc/check_w2_vis_z_level_image, 2821969)
    test("client/rendering/maptext/tint_channels", /proc/check_w2_maptext_tint_channels, 2724409)
    test("client/rendering/filter/oob_blur_bounds", /proc/check_w2_filter_oob_blur_bounds, 2322920)
    test("client/rendering/target/bloom_filter", /proc/check_w2_target_bloom_filter, 2653021)
    test("client/rendering/maptext/transformed_bounds", /proc/check_w2_maptext_transformed_bounds, 2161166)
    test("client/rendering/maptext/stability_guards", /proc/check_w2_maptext_stability_guards, list(2516454, 2540363, 2553695))
    if(world.byond_version == 516 && world.byond_build == 1676)
        skip("client/rendering/maptext/malformed_css", "516.1676 malformed CSS hotfix guard", 2585120)
    else
        test("client/rendering/maptext/malformed_css", /proc/check_w2_maptext_malformed_css, 2585120)
    test("client/rendering/color/client_atom", /proc/check_w2_color_client_atom, 2571133)

/proc/nt_w2_cleanup(client/C = null)
    if(!C)
        C = nt_client
    if(C)
        C.glide_size = 0
        C.images = list()
        if(C.mob)
            C.mob.glide_size = 0
            C.mob.invisibility = 101
            C.mob.loc = locate(11, 11, 1)
            C.eye = C.mob
            C.perspective = MOB_PERSPECTIVE
    var/area/nt_black/base_a = locate(/area/nt_black)
    for(var/area/nt_w2_room/A in world)
        for(var/turf/T in A.contents)
            base_a.contents += T
        del(A)
    for(var/area/nt_w2_lit/A in world)
        for(var/turf/T in A.contents)
            base_a.contents += T
        del(A)
    for(var/area/nt_w2_existing/A in world)
        for(var/turf/T in A.contents)
            base_a.contents += T
        del(A)
    for(var/mob/nt_w2_carrier/M in world)
        del(M)
    for(var/turf/T in block(locate(1, 1, 1), locate(21, 21, 1)))
        T.icon = nt_black_turf_icon
        T.color = null
        T.overlays = null
        T.vis_contents = list()
    if(world.maxz >= 2)
        for(var/turf/T2 in block(locate(1, 1, 2), locate(21, 21, 2)))
            T2.icon = nt_black_turf_icon
            T2.color = null
            T2.overlays = null
            T2.vis_contents = list()

/proc/nt_w2_capture(client/C, tag, expected_info = "")
    var/list/meta = list()
    var/icon/I = nt_render_capture(C, meta)
    if(!I)
        nt_save_render_failure(C, tag, "capture_error:[meta["error"]] raw=[meta["raw_path"]]", expected_info, null, "")
        CRASH("capture failed for [tag]: [meta["error"]]")
    return I

/proc/nt_w2_count_pixels(icon/I, x1, y1, w, h, mode = "any")
    // Reject invalid/null icons, out-of-bounds rects, or any transparent/invalid sample pixel.
    if(!istype(I) || w <= 0 || h <= 0)
        return -1
    if(x1 < 1 || y1 < 1 || x1 + w - 1 > I.Width() || y1 + h - 1 > I.Height())
        return -1
    var/cnt = 0
    for(var/dy = 0 to h - 1)
        for(var/dx = 0 to w - 1)
            var/list/c = nt_pixel_rgb(I.GetPixel(x1 + dx, y1 + dy))
            if(!c)
                return -1
            var/r = c[1]
            var/g = c[2]
            var/b = c[3]
            if(mode == "any")
                if(r > 20 || g > 20 || b > 20)
                    cnt++
            else if(mode == "red")
                if(r >= 140 && g <= 40 && b <= 40)
                    cnt++
            else if(mode == "green")
                if(g >= 140 && r <= 40 && b <= 40)
                    cnt++
            else if(mode == "blue")
                if(b >= 140 && r <= 40 && g <= 40)
                    cnt++
            else if(mode == "cyan")
                if(g >= 140 && b >= 140 && r <= 40)
                    cnt++
            else if(mode == "white")
                if(r >= 180 && g >= 180 && b >= 180)
                    cnt++
            else if(mode == "bright")
                if(r >= 180 || g >= 180 || b >= 180)
                    cnt++
    return cnt

// ---------------------------------------------------------------------------
// 2956737 (516.1648 -> 516.1649): Negative tile offsets on edge anchors
// ---------------------------------------------------------------------------
/proc/check_w2_edge_offset()
    var/client/C = nt_client
    var/icon/red_ico = nt_icon_solid("#ff0000")

    var/obj/nt_render_fixture/ref_hud = new()
    ref_hud.icon = red_ico
    ref_hud.plane = 50
    ref_hud.screen_loc = "1,3"

    // Positive control: LEFT+1,BOTTOM -> tile (2,1) DM (33,1)
    var/obj/nt_render_fixture/ctrl_pos = new()
    ctrl_pos.icon = red_ico
    ctrl_pos.plane = 50
    ctrl_pos.screen_loc = "LEFT+1,BOTTOM"

    // Negative X offset on RIGHT: RIGHT-1,BOTTOM -> tile (4,1) DM (97,1)
    var/obj/nt_render_fixture/neg_x = new()
    neg_x.icon = red_ico
    neg_x.plane = 50
    neg_x.screen_loc = "RIGHT-1,BOTTOM"

    // Negative X & Y offsets on RIGHT,TOP: RIGHT-2,TOP-1 -> tile (3,4) DM (65,97)
    var/obj/nt_render_fixture/neg_xy = new()
    neg_xy.icon = red_ico
    neg_xy.plane = 50
    neg_xy.screen_loc = "RIGHT-2,TOP-1"

    C.screen += list(ref_hud, ctrl_pos, neg_x, neg_xy)
    var/icon/I = nt_w2_capture(C, "2956737_edge_offset", "RIGHT-1,BOTTOM and RIGHT-2,TOP-1")

    var/list/dr_ref = list()
    var/ref_ok = nt_region_solid(I, 1, 65, 32, 32, "#ff0000", dr_ref)
    if(!ref_ok)
        nt_save_render_failure(C, "2956737_ref", dr_ref["summary"], "ref_1_3_red", list("cmp_mode" = "solid", "x1" = 1, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
    var/list/dp_diff = list()
    var/pos_ok = nt_regions_match(I, 1, 65, 33, 1, 32, 32, dp_diff)
    if(!pos_ok)
        nt_save_render_failure(C, "2956737_pos", dp_diff["summary"], "LEFT+1,BOTTOM=(2,1)", list("cmp_mode" = "regions_match", "x1" = 1, "y1" = 65, "x2" = 33, "y2" = 1, "w" = 32, "h" = 32))
    CHECK_EQ(ref_ok, 1)
    CHECK_EQ(pos_ok, 1)

    var/list/dx_diff = list()
    var/neg_x_match = nt_regions_match(I, 1, 65, 97, 1, 32, 32, dx_diff)
    var/neg_x_black = nt_region_solid(I, 97, 1, 32, 32, "#000000", null)
    if(!neg_x_match)
        nt_save_render_failure(C, "2956737_neg_x", dx_diff["summary"], "RIGHT-1,BOTTOM=(4,1)", list("cmp_mode" = "regions_match", "x1" = 1, "y1" = 65, "x2" = 97, "y2" = 1, "w" = 32, "h" = 32))
    CHECK_EQ(neg_x_match, 1)
    CHECK_EQ(neg_x_black, 0)

    var/list/dxy_diff = list()
    var/neg_xy_match = nt_regions_match(I, 1, 65, 65, 97, 32, 32, dxy_diff)
    var/neg_xy_black = nt_region_solid(I, 65, 97, 32, 32, "#000000", null)
    if(!neg_xy_match)
        nt_save_render_failure(C, "2956737_neg_xy", dxy_diff["summary"], "RIGHT-2,TOP-1=(3,4)", list("cmp_mode" = "regions_match", "x1" = 1, "y1" = 65, "x2" = 65, "y2" = 97, "w" = 32, "h" = 32))
    CHECK_EQ(neg_xy_match, 1)
    CHECK_EQ(neg_xy_black, 0)

// ---------------------------------------------------------------------------
// 2973880 (516.1664 -> 516.1665): Nested vis_contents turfs in client.screen
// ---------------------------------------------------------------------------
/proc/check_w2_vis_hud_turf()
    var/client/C = nt_client
    // Two adjacent offscreen turfs at (3,3,1)=red and (4,3,1)=green
    var/turf/t_red = locate(3, 3, 1)
    var/turf/t_grn = locate(4, 3, 1)
    t_red.icon = nt_icon_solid("#ff0000")
    t_grn.icon = nt_icon_solid("#00ff00")

    // Direct 1-level HUD control on row 2: (2,2)=red, (3,2)=green
    var/obj/nt_render_fixture/direct_hud = new()
    direct_hud.plane = 50
    direct_hud.screen_loc = "2,2"
    direct_hud.vis_contents += list(t_red, t_grn)

    // Nested 2-level grandfather HUD on row 3: B -> A -> (t_red, t_grn) -> (2,3)=red, (3,3)=green
    var/obj/nt_render_fixture/mid_a = new()
    mid_a.vis_flags = VIS_INHERIT_PLANE
    mid_a.vis_contents += list(t_red, t_grn)

    var/obj/nt_render_fixture/grand_b = new()
    grand_b.plane = 50
    grand_b.screen_loc = "2,3"
    grand_b.vis_contents += mid_a

    C.screen += list(direct_hud, grand_b)
    var/icon/I = nt_w2_capture(C, "2973880_hud_turf", "nested vis_contents turfs preserve relative offset")

    var/list/dcr = list()
    var/ctrl_r = nt_region_solid(I, 33, 33, 32, 32, "#ff0000", dcr)
    var/list/dcg = list()
    var/ctrl_g = nt_region_solid(I, 65, 33, 32, 32, "#00ff00", dcg)
    if(!ctrl_r || !ctrl_g)
        nt_save_render_failure(C, "2973880_ctrl", "r=[ctrl_r]([dcr["summary"]]) g=[ctrl_g]([dcg["summary"]])", "direct_hud_red_green", list("cmp_mode" = "solid", "x1" = 33, "y1" = 33, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
    CHECK_EQ(ctrl_r, 1)
    CHECK_EQ(ctrl_g, 1)

    var/list/d1 = list()
    var/nested_r = nt_regions_match(I, 33, 33, 33, 65, 32, 32, d1)
    var/list/d2 = list()
    var/nested_g = nt_regions_match(I, 65, 33, 65, 65, 32, 32, d2)
    var/nested_g_black = nt_region_solid(I, 65, 65, 32, 32, "#000000", null)
    if(!nested_r || !nested_g)
        nt_save_render_failure(C, "2973880_nested", "r=[nested_r]([d1["summary"]]) g=[nested_g]([d2["summary"]])", "nested_turf_offset", list("cmp_mode" = "regions_match", "x1" = 65, "y1" = 33, "x2" = 65, "y2" = 65, "w" = 32, "h" = 32))
    CHECK_EQ(nested_r, 1)
    CHECK_EQ(nested_g, 1)
    CHECK_EQ(nested_g_black, 0)
    nt_w2_cleanup(C)

// ---------------------------------------------------------------------------
// 2985262 (516.1683 -> 516.1684): Camera center after nested container drop
// ---------------------------------------------------------------------------
/proc/check_w2_camera_nested_drop()
    var/client/C = nt_client

    // World landmarks: red at (11,11,1), green at (13,11,1)
    var/obj/nt_render_fixture/mark_r = new(locate(11, 11, 1))
    mark_r.icon = nt_icon_solid("#ff0000")
    var/obj/nt_render_fixture/mark_g = new(locate(13, 11, 1))
    mark_g.icon = nt_icon_solid("#00ff00")

    // Visible blue carrier mob (small centered box below landmark layer) so its departure to (14,11,1) is witnessed
    C.glide_size = 32
    var/mob/nt_w2_carrier/carrier = new(locate(11, 11, 1))
    carrier.icon = nt_icon_solid("#0000ff")
    carrier.layer = 5
    carrier.glide_size = 32
    var/obj/nt_render_fixture/inner = new(locate(11, 11, 1))
    inner.icon = nt_icon_blank32()
    inner.layer = 1
    inner.glide_size = 32
    C.mob.invisibility = 0
    C.mob.loc = inner
    C.eye = inner
    C.perspective = EYE_PERSPECTIVE
    inner.loc = carrier

    // 1. Nested at (11,11,1): red at center (3,3) [65,65], green at (5,3) [129,65]
    var/icon/I1 = nt_w2_capture(C, "2985262_step1", "nested at (11,11)")
    CHECK_EQ(nt_region_solid(I1, 65, 65, 32, 32, "#ff0000", null), 1)
    CHECK_EQ(nt_region_solid(I1, 129, 65, 32, 32, "#00ff00", null), 1)

    // 2. Carrier moves east to (12,11,1) while carrying inner: assert move succeeded and camera followed
    carrier.Move(locate(12, 11, 1))
    CHECK_EQ(carrier.loc == locate(12, 11, 1), 1)
    var/icon/I2 = nt_w2_capture(C, "2985262_step2", "carried to (12,11)")
    var/list/d2r = list()
    var/step2_red = nt_region_solid(I2, 33, 65, 32, 32, "#ff0000", d2r)
    var/list/d2g = list()
    var/step2_grn = nt_region_solid(I2, 97, 65, 32, 32, "#00ff00", d2g)
    if(!step2_red || !step2_grn)
        nt_save_render_failure(C, "2985262_step2_fail", "cloc=([carrier.x],[carrier.y]) iloc=[inner.loc] red=[step2_red]([d2r["summary"]]) grn=[step2_grn]([d2g["summary"]])", "carried_at_(12,11)", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
    CHECK_EQ(step2_red, 1)
    CHECK_EQ(step2_grn, 1)

    // 3. Drop inner onto carrier's turf (12,11,1), then move carrier east to (14,11,1)
    inner.loc = carrier.loc
    carrier.Move(locate(13, 11, 1))
    carrier.Move(locate(14, 11, 1))
    CHECK_EQ(inner.loc == locate(12, 11, 1), 1)
    CHECK_EQ(carrier.loc == locate(14, 11, 1), 1)
    var/icon/I3 = nt_w2_capture(C, "2985262_step3", "dropped at (12,11), carrier moved to (14,11)")
    var/list/dr = list()
    var/dropped_red_ok = nt_region_solid(I3, 33, 65, 32, 32, "#ff0000", dr)
    var/list/dg = list()
    var/dropped_grn_ok = nt_region_solid(I3, 97, 65, 32, 32, "#00ff00", dg)
    var/list/dc = list()
    var/carrier_visible_east = nt_region_solid(I3, 129, 65, 32, 32, "#0000ff", dc)
    var/followed_carrier = nt_region_solid(I3, 33, 65, 32, 32, "#00ff00", null)
    if(!dropped_red_ok || !dropped_grn_ok || !carrier_visible_east)
        nt_save_render_failure(C, "2985262_drop", "red_ok=[dropped_red_ok]([dr["summary"]]) grn_ok=[dropped_grn_ok]([dg["summary"]]) car_e=[carrier_visible_east]([dc["summary"]]) followed=[followed_carrier]", "stay_at_(12,11)", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
    CHECK_EQ(dropped_red_ok, 1)
    CHECK_EQ(dropped_grn_ok, 1)
    CHECK_EQ(carrier_visible_east, 1)
    CHECK_EQ(followed_carrier, 0)
    nt_w2_cleanup(C)

// ---------------------------------------------------------------------------
// 2988686 (preventive guard): VIS_HIDE movable on turf inside vis_contents
// ---------------------------------------------------------------------------
/proc/check_w2_vis_hidden_turf()
    var/client/C = nt_client
    var/turf/src_t = locate(3, 5, 1)
    src_t.icon = nt_icon_solid("#000000")

    var/obj/nt_render_fixture/vis_sib = new(src_t)
    vis_sib.icon = nt_icon_solid("#00ff00")
    vis_sib.layer = 10

    var/obj/nt_w2_vis_hidden/hid_obj = new(src_t)
    hid_obj.icon = nt_icon_solid("#ff0000")
    hid_obj.layer = 20

    // Add src_t into vis_contents of a visible turf (11,11,1) -> viewport (3,3) [65,65]
    var/turf/dst_t = locate(11, 11, 1)
    dst_t.vis_contents += src_t

    // Unrelated sentinel at (12,11,1) -> viewport (4,3) [97,65]
    var/obj/nt_render_fixture/sentinel = new(locate(12, 11, 1))
    sentinel.icon = nt_icon_solid("#0000ff")
    sentinel.layer = 15

    var/icon/I1 = nt_w2_capture(C, "2988686_hidden_turf", "VIS_HIDE hidden, sibling green, sentinel blue")
    var/list/dg = list()
    var/sib_green = nt_region_solid(I1, 65, 65, 32, 32, "#00ff00", dg)
    var/list/db = list()
    var/sent_blue = nt_region_solid(I1, 97, 65, 32, 32, "#0000ff", db)
    if(!sib_green || !sent_blue)
        nt_save_render_failure(C, "2988686_corrupt", "sib=[sib_green]([dg["summary"]]) sent=[sent_blue]([db["summary"]])", "green_and_blue", list("cmp_mode" = "solid", "x1" = 65, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))
    CHECK_EQ(sib_green, 1)
    CHECK_EQ(sent_blue, 1)

    // Negative control: clear VIS_HIDE so hid_obj becomes visible (red), proving it was present on src_t
    hid_obj.vis_flags = 0
    var/icon/I2 = nt_w2_capture(C, "2988686_revealed", "revealed child renders red while sentinel stays blue")
    var/list/dr = list()
    var/rev_red = nt_region_solid(I2, 65, 65, 32, 32, "#ff0000", dr)
    var/rev_blue = nt_region_solid(I2, 97, 65, 32, 32, "#0000ff", null)
    if(!rev_red || !rev_blue)
        nt_save_render_failure(C, "2988686_reveal_fail", "red=[rev_red]([dr["summary"]]) blue=[rev_blue]", "revealed_red", list("cmp_mode" = "solid", "x1" = 65, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
    CHECK_EQ(rev_red, 1)
    CHECK_EQ(rev_blue, 1)
    nt_w2_cleanup(C)

// ---------------------------------------------------------------------------
// 2923837 (515.1637 -> 515.1638): Remove and re-add VIS_HIDE child in vis_contents
// ---------------------------------------------------------------------------
/proc/check_w2_vis_reintroduce()
    var/client/C = nt_client

    var/obj/nt_render_fixture/holder = new()
    holder.icon = nt_icon_solid("#00ff00")
    holder.plane = 50
    holder.layer = 10
    holder.screen_loc = "2,3"

    var/obj/nt_render_fixture/hid = new()
    hid.icon = nt_icon_solid("#ff0000")
    hid.vis_flags = VIS_INHERIT_PLANE
    hid.layer = 20

    var/obj/nt_render_fixture/ctrl = new()
    ctrl.icon = nt_icon_solid("#0000ff")
    ctrl.plane = 50
    ctrl.layer = 10
    ctrl.screen_loc = "4,3"

    holder.vis_contents += hid
    C.screen += list(holder, ctrl)

    // 1. Initial add WITHOUT VIS_HIDE: child is visibly red on the holder
    var/icon/I1 = nt_w2_capture(C, "2923837_init", "initial visible child")
    CHECK_EQ(nt_region_solid(I1, 33, 65, 32, 32, "#ff0000", null), 1)
    CHECK_EQ(nt_region_solid(I1, 97, 65, 32, 32, "#0000ff", null), 1)

    // 2. Remove hid from vis_contents -> holder is green
    holder.vis_contents -= hid
    var/icon/I2 = nt_w2_capture(C, "2923837_removed", "removed child")
    CHECK_EQ(nt_region_solid(I2, 33, 65, 32, 32, "#00ff00", null), 1)

    // 3. Apply VIS_HIDE while removed, then reintroduce hid into vis_contents -> holder stays green
    hid.vis_flags = VIS_INHERIT_PLANE | VIS_HIDE
    holder.vis_contents += hid
    var/icon/I3 = nt_w2_capture(C, "2923837_readded", "re-added VIS_HIDE")
    var/list/d3 = list()
    var/readd_green = nt_region_solid(I3, 33, 65, 32, 32, "#00ff00", d3)
    var/readd_red = nt_region_solid(I3, 33, 65, 32, 32, "#ff0000", null)
    if(!readd_green)
        nt_save_render_failure(C, "2923837_readd_fail", d3["summary"], "readded_VIS_HIDE_stays_green", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))
    CHECK_EQ(readd_green, 1)
    CHECK_EQ(readd_red, 0)
    CHECK_EQ(nt_region_solid(I3, 97, 65, 32, 32, "#0000ff", null), 1)

    // 4. Negative control: clear VIS_HIDE while still attached -> child turns red again, proving presence
    hid.vis_flags = VIS_INHERIT_PLANE
    var/icon/I4 = nt_w2_capture(C, "2923837_revealed", "clearing VIS_HIDE reveals red child")
    var/list/d4 = list()
    var/reveal_red = nt_region_solid(I4, 33, 65, 32, 32, "#ff0000", d4)
    if(!reveal_red)
        nt_save_render_failure(C, "2923837_reveal_fail", d4["summary"], "revealed_red", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
    CHECK_EQ(reveal_red, 1)

// ---------------------------------------------------------------------------
// 2934678 (515.1641 -> 515.1642): Already-visible neighbor area alpha update while stationary
// ---------------------------------------------------------------------------
/proc/check_w2_area_stationary_alpha()
    var/client/C = nt_client
    var/area/nt_w2_existing/ex = new()
    ex.icon = nt_icon_solid("#ff0000")
    ex.layer = 10
    ex.alpha = 255
    ex.contents += locate(16, 11, 1)

    // Control marker west of player at (14,11,1) -> viewport (2,3) [33,65]
    var/obj/nt_render_fixture/ctrl = new(locate(14, 11, 1))
    ctrl.icon = nt_icon_solid("#0000ff")

    // Visit the area first so the client has already seen it, then step outside to (15,11,1) and let glide finish
    C.mob.glide_size = 32
    C.mob.loc = locate(16, 11, 1)
    sleep(world.tick_lag * 2)
    nt_render_sync_client(C)
    C.mob.loc = locate(15, 11, 1)
    sleep(world.tick_lag * 4)
    var/icon/I1 = nt_w2_capture(C, "2934678_init", "existing neighbor area opaque red")
    var/list/d1 = list()
    var/init_red = nt_region_solid(I1, 97, 65, 32, 32, "#ff0000", d1)
    if(!init_red)
        nt_save_render_failure(C, "2934678_init_fail", d1["summary"], "existing_area_red", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
    CHECK_EQ(init_red, 1)
    CHECK_EQ(nt_region_solid(I1, 33, 65, 32, 32, "#0000ff", null), 1)

    // Change alpha alone to 0 while stationary outside the area
    ex.alpha = 0
    var/icon/I2 = nt_w2_capture(C, "2934678_alpha0", "existing neighbor area alpha 0")
    var/list/d2 = list()
    var/alpha0_black = nt_region_solid(I2, 97, 65, 32, 32, "#000000", d2)
    if(!alpha0_black)
        nt_save_render_failure(C, "2934678_alpha0_fail", d2["summary"], "existing_area_alpha_0_black", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#000000"))
    CHECK_EQ(alpha0_black, 1)

    // Restore alpha alone to 255 while stationary outside the area
    ex.alpha = 255
    var/icon/I3 = nt_w2_capture(C, "2934678_alpha255", "existing neighbor area alpha 255")
    var/list/d3 = list()
    var/alpha255_red = nt_region_solid(I3, 97, 65, 32, 32, "#ff0000", d3)
    if(!alpha255_red)
        nt_save_render_failure(C, "2934678_alpha255_fail", d3["summary"], "existing_area_alpha_255_red", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
    CHECK_EQ(alpha255_red, 1)
    CHECK_EQ(nt_region_solid(I3, 33, 65, 32, 32, "#0000ff", null), 1)
    nt_w2_cleanup(C)

// ---------------------------------------------------------------------------
// 2935321 (515.1641 -> 515.1642): Replacing /area within view displays initial and updated appearance
// ---------------------------------------------------------------------------
/proc/check_w2_area_replace_in_view()
    var/client/C = nt_client
    var/area/nt_w2_room/room = new()
    room.contents += locate(12, 11, 1) // Neighbor tile (4,3) [97,65], player stays at (11,11,1)
    room.layer = 10
    room.icon = nt_icon_solid("#ff0000")
    room.alpha = 255

    // Control tile at (10,11,1) -> (2,3) [33,65]
    var/obj/nt_render_fixture/ctrl = new(locate(10, 11, 1))
    ctrl.icon = nt_icon_solid("#0000ff")

    var/icon/I1 = nt_w2_capture(C, "2935321_init", "replaced neighbor area opaque red")
    var/list/d1 = list()
    var/init_red = nt_region_solid(I1, 97, 65, 32, 32, "#ff0000", d1)
    if(!init_red)
        nt_save_render_failure(C, "2935321_init_fail", d1["summary"], "replaced_area_red", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
    CHECK_EQ(init_red, 1)
    CHECK_EQ(nt_region_solid(I1, 33, 65, 32, 32, "#0000ff", null), 1)

    // Drop area alpha to 0 while stationary
    room.alpha = 0
    var/icon/I2 = nt_w2_capture(C, "2935321_alpha0", "replaced neighbor area alpha 0")
    var/list/d2 = list()
    var/alpha0_black = nt_region_solid(I2, 97, 65, 32, 32, "#000000", d2)
    if(!alpha0_black)
        nt_save_render_failure(C, "2935321_alpha0_fail", d2["summary"], "replaced_alpha_0_black", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#000000"))
    CHECK_EQ(alpha0_black, 1)

    // Restore alpha 255 and change icon to green while stationary
    room.alpha = 255
    room.icon = nt_icon_solid("#00ff00")
    var/icon/I3 = nt_w2_capture(C, "2935321_icon_green", "replaced neighbor area icon green")
    var/list/d3 = list()
    var/icon_green = nt_region_solid(I3, 97, 65, 32, 32, "#00ff00", d3)
    if(!icon_green)
        nt_save_render_failure(C, "2935321_icon_fail", d3["summary"], "replaced_icon_green", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))
    CHECK_EQ(icon_green, 1)
    CHECK_EQ(nt_region_solid(I3, 33, 65, 32, 32, "#0000ff", null), 1)
    nt_w2_cleanup(C)

// ---------------------------------------------------------------------------
// 2977715 (preventive guard on 516.1667 -> 516.1668): Additive area alpha under multiplying plane master
// ---------------------------------------------------------------------------
/proc/check_w2_area_stationary_plane_alpha()
    var/client/C = nt_client

    // White base turf on (12,11,1) [97,65] and fixed neighbor on (10,11,1) [33,65]
    var/obj/nt_render_fixture/base_r = new(locate(12, 11, 1))
    base_r.icon = nt_icon_solid("#ffffff")
    base_r.plane = 0

    var/obj/nt_render_fixture/neigh_b = new(locate(10, 11, 1))
    neigh_b.icon = nt_icon_solid("#0000ff")
    neigh_b.plane = 20

    // Multiplying plane master on plane 15
    var/obj/nt_render_fixture/pm = new()
    pm.plane = 15
    pm.appearance_flags = PLANE_MASTER
    pm.blend_mode = BLEND_MULTIPLY
    pm.screen_loc = "1,1"
    C.screen += pm

    var/area/nt_w2_lit/lit = new()
    lit.icon = nt_icon_solid("#ff0000")
    lit.layer = 5
    lit.alpha = 255
    lit.contents += list(locate(11, 11, 1), locate(12, 11, 1))

    var/icon/I1 = nt_w2_capture(C, "2977715_on", "additive area alpha 255 under multiply PM")
    CHECK_EQ(nt_region_solid(I1, 97, 65, 32, 32, "#ff0000", null), 1)
    CHECK_EQ(nt_region_solid(I1, 33, 65, 32, 32, "#0000ff", null), 1)

    // Toggle alpha -> 0 while stationary (empty plane 15 lets white base_r pass through as #ffffff)
    lit.alpha = 0
    var/icon/I2 = nt_w2_capture(C, "2977715_off", "additive area alpha 0")
    var/list/d2 = list()
    var/off_ok = nt_region_solid(I2, 97, 65, 32, 32, "#ffffff", d2)
    if(!off_ok)
        nt_save_render_failure(C, "2977715_off_fail", d2["summary"], "alpha0_white", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ffffff"))
    CHECK_EQ(off_ok, 1)

    // Toggle alpha -> 255 while stationary
    lit.alpha = 255
    var/icon/I3 = nt_w2_capture(C, "2977715_on2", "additive area alpha 255 again")
    var/list/d3 = list()
    var/on2_ok = nt_region_solid(I3, 97, 65, 32, 32, "#ff0000", d3)
    if(!on2_ok)
        nt_save_render_failure(C, "2977715_on2_fail", d3["summary"], "alpha255_red", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
    CHECK_EQ(on2_ok, 1)
    CHECK_EQ(nt_region_solid(I3, 33, 65, 32, 32, "#0000ff", null), 1)
    nt_w2_cleanup(C)

// ---------------------------------------------------------------------------
// 2975131 (516.1666 -> 516.1667): Hidden *render_target with color matrix / animate()
// ---------------------------------------------------------------------------
/proc/check_w2_target_hidden_matrix()
    var/client/C = nt_client

    // Hidden *-prefixed render_target on map tile (2,3) [33,65] with color matrix and animate()
    var/obj/nt_render_fixture/src_rt = new(locate(10, 11, 1))
    src_rt.icon = nt_icon_solid("#ff0000")
    src_rt.render_target = "*w2_hidden_mat"
    src_rt.color = list(1,0,0, 0,1,0, 0,0,1)

    // Control visible blue marker on (3,4) [65,97]
    var/obj/nt_render_fixture/ctrl = new(locate(11, 12, 1))
    ctrl.icon = nt_icon_solid("#0000ff")

    animate(src_rt, color = list(1,0,0, 0,1,0, 0,0,1), time = 20, loop = -1)
    animate(color = list(0,1,0, 1,0,0, 0,0,1), time = 20)

    // 1. With no render_source consumer, source location (2,3) must stay solid black
    var/icon/I1 = nt_w2_capture(C, "2975131_unused", "unused *render_target with color matrix stays hidden")
    var/list/d1 = list()
    var/hidden_unused = nt_region_solid(I1, 33, 65, 32, 32, "#000000", d1)
    if(!hidden_unused)
        nt_save_render_failure(C, "2975131_leaked", d1["summary"], "hidden_target_black", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#000000"))
    CHECK_EQ(hidden_unused, 1)
    CHECK_EQ(nt_region_solid(I1, 65, 97, 32, 32, "#0000ff", null), 1)

    // 2. Attach render_source consumer at (4,3) [97,65] -> source still black, consumer renders red
    animate(src_rt, color = list(1,0,0, 0,1,0, 0,0,1), time = 0)
    var/obj/nt_render_fixture/dst_rs = new(locate(12, 11, 1))
    dst_rs.render_source = "*w2_hidden_mat"
    var/icon/I2 = nt_w2_capture(C, "2975131_consumed", "consumer displays target while source stays hidden")
    var/list/d2s = list()
    var/src_still_black = nt_region_solid(I2, 33, 65, 32, 32, "#000000", d2s)
    var/list/d2c = list()
    var/cons_red = nt_region_solid(I2, 97, 65, 32, 32, "#ff0000", d2c)
    if(!src_still_black || !cons_red)
        nt_save_render_failure(C, "2975131_cons_fail", "src=[src_still_black]([d2s["summary"]]) cons=[cons_red]([d2c["summary"]])", "consumer_red_source_black", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
    CHECK_EQ(src_still_black, 1)
    CHECK_EQ(cons_red, 1)

// ---------------------------------------------------------------------------
// 2975784 (516.1666 -> 516.1667): KEEP_TOGETHER color matrix alpha clamping
// ---------------------------------------------------------------------------
/proc/check_w2_color_group_alpha()
    var/client/C = nt_client

    // Non-black backdrop (#008000) across row 3 so out-of-range alpha blending is visible
    var/obj/nt_render_fixture/bg = new()
    bg.icon = nt_icon_solid("#008000")
    bg.plane = 50
    bg.layer = 5
    bg.screen_loc = "1,3 to 4,3"

    // Matrix pushing alpha > 1.0 (a_scale = 2.0 on opaque #800000)
    var/list/over_alpha = list(
        1, 0, 0, 0,
        0, 1, 0, 0,
        0, 0, 1, 0,
        0, 0, 0, 2,
        0, 0, 0, 0
    )
    // Matrix pushing alpha < 0.0 (a = -1.0 -> pure #008000 backdrop)
    var/list/under_alpha = list(
        1, 0, 0, 0,
        0, 1, 0, 0,
        0, 0, 1, 0,
        0, 0, 0, 0,
        0, 0, 0, -1
    )

    // Direct reference #800000 sprite on (1,3) [1,65]
    var/obj/nt_render_fixture/ref_r = new()
    ref_r.icon = nt_icon_solid("#800000")
    ref_r.plane = 50
    ref_r.layer = 10
    ref_r.screen_loc = "1,3"

    // KEEP_TOGETHER sprite with over_alpha on (2,3) [33,65]
    var/obj/nt_render_fixture/grp_over = new()
    grp_over.icon = nt_icon_solid("#800000")
    grp_over.appearance_flags = KEEP_TOGETHER
    grp_over.color = over_alpha
    grp_over.plane = 50
    grp_over.layer = 10
    grp_over.screen_loc = "2,3"

    // Sprite with maptext placed above sprite (maptext_y = 32) + over_alpha on (3,3) [65,65]
    var/obj/nt_render_fixture/grp_mt = new()
    grp_mt.icon = nt_icon_solid("#800000")
    grp_mt.color = over_alpha
    grp_mt.maptext_width = 32
    grp_mt.maptext_height = 16
    grp_mt.maptext_y = 32
    grp_mt.maptext = "<span style='color:#ffffff; font-size:10px'>A</span>"
    grp_mt.plane = 50
    grp_mt.layer = 10
    grp_mt.screen_loc = "3,3"

    // KEEP_TOGETHER sprite with under_alpha on (4,3) [97,65] -> pure #008000 backdrop
    var/obj/nt_render_fixture/grp_under = new()
    grp_under.icon = nt_icon_solid("#800000")
    grp_under.appearance_flags = KEEP_TOGETHER
    grp_under.color = under_alpha
    grp_under.plane = 50
    grp_under.layer = 10
    grp_under.screen_loc = "4,3"

    C.screen += list(bg, ref_r, grp_over, grp_mt, grp_under)
    var/icon/I = nt_w2_capture(C, "2975784_group_alpha", "clamped alpha KEEP_TOGETHER matches reference over non-black backdrop")

    CHECK_EQ(nt_region_solid(I, 1, 65, 32, 32, "#800000", null), 1)
    var/list/dp = list()
    var/over_ok = nt_regions_match(I, 1, 65, 33, 65, 32, 32, dp)
    if(!over_ok)
        nt_save_render_failure(C, "2975784_over", dp["summary"], "grp_over_matches_ref", list("cmp_mode" = "regions_match", "x1" = 1, "y1" = 65, "x2" = 33, "y2" = 65, "w" = 32, "h" = 32))
    CHECK_EQ(over_ok, 1)

    var/list/dm = list()
    var/mt_ok = nt_regions_match(I, 1, 65, 65, 65, 32, 32, dm)
    if(!mt_ok)
        nt_save_render_failure(C, "2975784_mt", dm["summary"], "grp_mt_matches_ref", list("cmp_mode" = "regions_match", "x1" = 1, "y1" = 65, "x2" = 65, "y2" = 65, "w" = 32, "h" = 32))
    CHECK_EQ(mt_ok, 1)

    // Negative control: require visible maptext ink above grp_mt [65..96, 97..112] and clean black above plain grp_over [33..64, 97..112]
    var/mt_above_px = nt_w2_count_pixels(I, 65, 97, 32, 16, "any")
    var/plain_above_black = nt_region_solid(I, 33, 97, 32, 16, "#000000", null)
    if(mt_above_px <= 5 || !plain_above_black)
        nt_save_render_failure(C, "2975784_mt_ink", "mt_above_px=[mt_above_px] plain_black=[plain_above_black]", "maptext_ink_above_grp_mt", list("cmp_mode" = "solid", "x1" = 33, "y1" = 97, "w" = 32, "h" = 16, "expected_hex" = "#000000"))
    CHECK_EQ(mt_above_px > 5, 1)
    CHECK_EQ(plain_above_black, 1)

    var/list/du = list()
    var/under_ok = nt_region_solid(I, 97, 65, 32, 32, "#008000", du)
    if(!under_ok)
        nt_save_render_failure(C, "2975784_under", du["summary"], "grp_under_shows_backdrop", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#008000"))
    CHECK_EQ(under_ok, 1)

// ---------------------------------------------------------------------------
// 2951427 (515.1646 -> 515.1647): Blur filter on render_source with multi-turf render_target
// ---------------------------------------------------------------------------
/proc/check_w2_target_filter_overhang()
    var/client/C = nt_client
    // Two vertically stacked offscreen red turfs at (2,2,1) and (2,3,1)
    var/turf/t1 = locate(2, 2, 1)
    var/turf/t2 = locate(2, 3, 1)
    t1.icon = nt_icon_solid("#ff0000")
    t2.icon = nt_icon_solid("#ff0000")

    // Subject: 2-turf KEEP_TOGETHER render_target + blurred render_source at (11,11,1) -> tile (3,3) + (3,4)
    var/obj/nt_render_fixture/relay = new(null)
    relay.render_target = "*w2_blur_2t"
    relay.appearance_flags = KEEP_TOGETHER
    relay.screen_loc = "1,1"
    relay.vis_contents += block(t1, t2)
    C.screen += relay

    var/obj/nt_render_fixture/slate = new(locate(11, 11, 1))
    slate.render_source = "*w2_blur_2t"
    slate.filters = filter(type = "blur", size = 4)

    // Control 1: blurred single-turf render_source at (12,11,1) -> tile (4,3) [97..128, 65..96]
    var/obj/nt_render_fixture/relay1 = new(null)
    relay1.render_target = "*w2_blur_1t"
    relay1.appearance_flags = KEEP_TOGETHER
    relay1.screen_loc = "1,1"
    relay1.vis_contents += t1
    C.screen += relay1

    var/obj/nt_render_fixture/slate1 = new(locate(12, 11, 1))
    slate1.render_source = "*w2_blur_1t"
    slate1.filters = filter(type = "blur", size = 4)

    // Control 2 (negative control): UNFILTERED single-turf render_source at (10,11,1) -> tile (2,3) [33..64, 65..96]
    var/obj/nt_render_fixture/slate_raw = new(locate(10, 11, 1))
    slate_raw.render_source = "*w2_blur_1t"

    var/icon/I = nt_w2_capture(C, "2951427_filter_overhang", "blurred multi-turf render_source visible with blur fringe")

    // Single-turf blurred control at center of (4,3) -> (112, 80) must be bright red
    var/list/c_ctrl = nt_pixel_rgb(I.GetPixel(112, 80))
    CHECK_EQ(islist(c_ctrl) && c_ctrl[1] >= 180 && c_ctrl[2] <= 20 && c_ctrl[3] <= 20, 1)

    // Unfiltered peer at (2,3) is solid red with ZERO outer fringe on its left edge [31..32, 72..88]
    var/raw_solid = nt_region_solid(I, 33, 65, 32, 32, "#ff0000", null)
    var/raw_fringe_black = nt_region_solid(I, 31, 72, 2, 17, "#000000", null)
    CHECK_EQ(raw_solid, 1)
    CHECK_EQ(raw_fringe_black, 1)

    // Multi-turf subject at center of (3,3) -> (80, 80) AND (3,4) -> (80, 112) must both be bright red
    var/list/c_lo = nt_pixel_rgb(I.GetPixel(80, 80))
    var/list/c_hi = nt_pixel_rgb(I.GetPixel(80, 112))
    var/lo_red = (islist(c_lo) && c_lo[1] >= 180 && c_lo[2] <= 20 && c_lo[3] <= 20)
    var/hi_red = (islist(c_hi) && c_hi[1] >= 180 && c_hi[2] <= 20 && c_hi[3] <= 20)
    var/subj_all_black = nt_region_solid(I, 65, 65, 32, 64, "#000000", null)
    // Require visible blur fringe above the blurred 2-turf subject [72..88, 129..130] and east of blurred 1-turf control [129..130, 72..88]
    var/subj_fringe_px = nt_w2_count_pixels(I, 72, 129, 17, 2, "any")
    var/ctrl_fringe_px = nt_w2_count_pixels(I, 129, 72, 2, 17, "any")
    if(!lo_red || !hi_red || subj_fringe_px < 10 || ctrl_fringe_px < 10)
        nt_save_render_failure(C, "2951427_missing", "lo=[lo_red] hi=[hi_red] all_black=[subj_all_black] s_fringe=[subj_fringe_px] c_fringe=[ctrl_fringe_px]", "multi_turf_blur_visible", list("cmp_mode" = "solid", "x1" = 72, "y1" = 72, "w" = 16, "h" = 48, "expected_hex" = "#ff0000"))
    CHECK_EQ(lo_red, 1)
    CHECK_EQ(hi_red, 1)
    CHECK_EQ(subj_all_black, 0)
    CHECK_EQ(subj_fringe_px >= 10, 1)
    CHECK_EQ(ctrl_fringe_px >= 10, 1)
    nt_w2_cleanup(C)

// ---------------------------------------------------------------------------
// 2924218 (preventive guard): Nested render_source plane relays at 1,1
// ---------------------------------------------------------------------------
/proc/check_w2_target_relay_alignment()
    var/client/C = nt_client

    // Plane 10 master at 1,1 with hidden render_target = "*w2_pm10" and green sprite at (3,3)
    var/obj/nt_render_fixture/pm10 = new()
    pm10.plane = 10
    pm10.appearance_flags = PLANE_MASTER
    pm10.render_target = "*w2_pm10"
    pm10.screen_loc = "1,1"

    var/obj/nt_render_fixture/src_g = new(locate(11, 11, 1))
    src_g.icon = nt_icon_solid("#00ff00")
    src_g.plane = 10

    // Direct reference green tile at (1,3) [1,65] on plane 40
    var/obj/nt_render_fixture/ref_g = new()
    ref_g.icon = nt_icon_solid("#00ff00")
    ref_g.plane = 40
    ref_g.screen_loc = "1,3"

    // 1. Negative control without relay consumer: (3,3) must be solid black (source stays hidden in *w2_pm10)
    C.screen += list(pm10, ref_g)
    var/icon/I0 = nt_w2_capture(C, "2924218_nocons", "hidden plane render_target stays black without consumer")
    var/list/d0 = list()
    var/nocons_black = nt_region_solid(I0, 65, 65, 32, 32, "#000000", d0)
    if(!nocons_black)
        nt_save_render_failure(C, "2924218_nocons_fail", d0["summary"], "no_consumer_center_black", list("cmp_mode" = "solid", "x1" = 65, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#000000"))
    CHECK_EQ(nt_region_solid(I0, 1, 65, 32, 32, "#00ff00", null), 1)
    CHECK_EQ(nocons_black, 1)

    // 2. Attach nested HUD display -> vis_child -> vis_child(render_source="*w2_pm10") at 1,1 on plane 30
    var/obj/nt_render_fixture/leaf_rs = new()
    leaf_rs.render_source = "*w2_pm10"
    leaf_rs.vis_flags = VIS_INHERIT_PLANE

    var/obj/nt_render_fixture/mid_rel = new()
    mid_rel.vis_flags = VIS_INHERIT_PLANE
    mid_rel.vis_contents += leaf_rs

    var/obj/nt_render_fixture/vp_disp = new()
    vp_disp.plane = 30
    vp_disp.screen_loc = "1,1"
    vp_disp.vis_contents += mid_rel

    C.screen += vp_disp
    var/icon/I = nt_w2_capture(C, "2924218_relay", "nested plane relay aligns with (3,3)")

    CHECK_EQ(nt_region_solid(I, 1, 65, 32, 32, "#00ff00", null), 1)
    var/list/dr = list()
    var/relay_ok = nt_regions_match(I, 1, 65, 65, 65, 32, 32, dr)
    if(!relay_ok)
        nt_save_render_failure(C, "2924218_misaligned", dr["summary"], "relay_matches_ref", list("cmp_mode" = "regions_match", "x1" = 1, "y1" = 65, "x2" = 65, "y2" = 65, "w" = 32, "h" = 32))
    CHECK_EQ(relay_ok, 1)

// ---------------------------------------------------------------------------
// 2981493 (516.1669 -> 516.1670): Maptext white-space: nowrap
// ---------------------------------------------------------------------------
/proc/check_w2_maptext_nowrap()
    var/client/C = nt_client

    var/obj/nt_render_fixture/mt_wrap = new()
    mt_wrap.plane = 50
    mt_wrap.maptext_width = 32
    mt_wrap.maptext_height = 64
    mt_wrap.maptext = "<div style='color: #ffffff; font-size: 10px; vertical-align: top'>WWWWWWWWWW</div>"
    mt_wrap.screen_loc = "1,2"

    var/obj/nt_render_fixture/mt_nowrap = new()
    mt_nowrap.plane = 50
    mt_nowrap.maptext_width = 32
    mt_nowrap.maptext_height = 64
    mt_nowrap.maptext = "<div style='color: #ffffff; font-size: 10px; vertical-align: top; white-space: nowrap'>WWWWWWWWWW</div>"
    mt_nowrap.screen_loc = "3,2"

    C.screen += list(mt_wrap, mt_nowrap)
    var/icon/I = nt_w2_capture(C, "2981493_nowrap", "nowrap keeps lower band empty while wrap uses it")

    var/wrap_top = nt_w2_count_pixels(I, 1, 65, 32, 32, "any")
    var/wrap_bot = nt_w2_count_pixels(I, 1, 33, 32, 32, "any")
    var/now_top = nt_w2_count_pixels(I, 65, 65, 32, 32, "any")
    var/now_bot = nt_w2_count_pixels(I, 65, 33, 32, 32, "any")
    var/wrap_ok = (wrap_top > 0 && wrap_bot > 0)
    var/nowrap_top_ok = (now_top > 0)
    var/nowrap_bot_empty = (now_bot == 0)
    if(!wrap_ok || !nowrap_top_ok || !nowrap_bot_empty)
        nt_save_render_failure(C, "2981493_fail", "wrap_top=[wrap_top] wrap_bot=[wrap_bot] now_top=[now_top] now_bot=[now_bot]", "nowrap_bot_empty", list("cmp_mode" = "solid", "x1" = 65, "y1" = 33, "w" = 32, "h" = 32, "expected_hex" = "#000000"))
    CHECK_EQ(wrap_ok, 1)
    CHECK_EQ(nowrap_top_ok, 1)
    CHECK_EQ(nowrap_bot_empty, 1)

// ---------------------------------------------------------------------------
// 2983385 (516.1671 -> 516.1672): Maptext font-family rule breaks assigned styles
// ---------------------------------------------------------------------------
/proc/check_w2_maptext_family_rule()
    var/client/C = nt_client

    // Control without font-family on (1,3) [1,65]
    var/obj/nt_render_fixture/mt_ctrl = new()
    mt_ctrl.plane = 50
    mt_ctrl.maptext_width = 48
    mt_ctrl.maptext_height = 32
    mt_ctrl.maptext = "<style>.r { color: #ff0000; font-size: 10px; }</style><span class='r'>RED</span>"
    mt_ctrl.screen_loc = "1,3"

    // Subject with quoted multi-word font-family rule before color on (3,3) [65,65]
    var/obj/nt_render_fixture/mt_fam = new()
    mt_fam.plane = 50
    mt_fam.maptext_width = 48
    mt_fam.maptext_height = 32
    mt_fam.maptext = "<style>.rf { font-family: \"Times New Roman\", Arial, sans-serif; color: #ff0000; font-size: 10px; }</style><span class='rf'>RED</span>"
    mt_fam.screen_loc = "3,3"

    C.screen += list(mt_ctrl, mt_fam)
    var/icon/I = nt_w2_capture(C, "2983385_family", "font-family preserves red class color")

    var/ctrl_red = nt_w2_count_pixels(I, 1, 65, 48, 32, "red")
    var/ctrl_white = nt_w2_count_pixels(I, 1, 65, 48, 32, "white")
    var/fam_red = nt_w2_count_pixels(I, 65, 65, 48, 32, "red")
    var/fam_white = nt_w2_count_pixels(I, 65, 65, 48, 32, "white")
    var/ctrl_ok = (ctrl_red > 10 && ctrl_white == 0)
    var/fam_red_ok = (fam_red > 10)
    var/fam_not_white = (fam_white == 0)
    if(!ctrl_ok || !fam_red_ok || !fam_not_white)
        nt_save_render_failure(C, "2983385_fail", "ctrl_red=[ctrl_red] ctrl_w=[ctrl_white] fam_red=[fam_red] fam_w=[fam_white]", "font_family_keeps_red", list("cmp_mode" = "regions_match", "x1" = 1, "y1" = 65, "x2" = 65, "y2" = 65, "w" = 48, "h" = 32))
    CHECK_EQ(ctrl_ok, 1)
    CHECK_EQ(fam_red_ok, 1)
    CHECK_EQ(fam_not_white, 1)

// ---------------------------------------------------------------------------
// 2983497 (516.1672 -> 516.1673): Maptext vertical overflow cuts off visible lines
// ---------------------------------------------------------------------------
/proc/check_w2_maptext_bottom_overflow()
    var/client/C = nt_client

    // Short fitting control at (2,4) [33,97]
    var/obj/nt_render_fixture/mt_short = new()
    mt_short.plane = 50
    mt_short.maptext_width = 80
    mt_short.maptext_height = 32
    mt_short.maptext = "<b>Lorem ipsum</b>"
    mt_short.screen_loc = "2,4"

    // Vertically overflowing bottom-aligned maptext at (2,2) [33,33]
    var/obj/nt_render_fixture/mt_over = new()
    mt_over.plane = 50
    mt_over.maptext_width = 80
    mt_over.maptext_height = 32
    mt_over.maptext = "<b>Lorem ipsum dolor sit amet, consectetuer adipiscing elit. Sed do eiusmod tempor.</b>"
    mt_over.screen_loc = "2,2"

    C.screen += list(mt_short, mt_over)
    var/icon/I = nt_w2_capture(C, "2983497_overflow", "overflowing maptext keeps visible lines")

    var/short_px = nt_w2_count_pixels(I, 33, 97, 80, 32, "any")
    var/over_px = nt_w2_count_pixels(I, 33, 33, 80, 32, "any")
    var/short_ok = (short_px > 20)
    var/over_visible = (over_px > 20)
    var/over_all_black = nt_region_solid(I, 33, 33, 80, 32, "#000000", null)
    if(!short_ok || !over_visible)
        nt_save_render_failure(C, "2983497_fail", "short_px=[short_px] over_px=[over_px] all_black=[over_all_black]", "overflow_visible", list("cmp_mode" = "solid", "x1" = 33, "y1" = 33, "w" = 80, "h" = 32, "expected_hex" = "#000000"))
    CHECK_EQ(short_ok, 1)
    CHECK_EQ(over_visible, 1)
    CHECK_EQ(over_all_black, 0)

// ---------------------------------------------------------------------------
// 2984928 (516.1675 -> 516.1676): Quoted CSS keyword values (vertical-align: "top")
// ---------------------------------------------------------------------------
/proc/check_w2_maptext_quoted_style()
    var/client/C = nt_client

    // Bare keyword control on (1,2) [1,33..96]
    var/obj/nt_render_fixture/mt_bare = new()
    mt_bare.plane = 50
    mt_bare.maptext_width = 48
    mt_bare.maptext_height = 64
    mt_bare.maptext = "<span style='vertical-align: top; color: #ff0000; font-size: 10px'>TOP</span>"
    mt_bare.screen_loc = "1,2"

    // Quoted keyword subject on (3,2) [65,33..96]
    var/obj/nt_render_fixture/mt_quot = new()
    mt_quot.plane = 50
    mt_quot.maptext_width = 48
    mt_quot.maptext_height = 64
    mt_quot.maptext = "<span style='vertical-align: \"top\"; color: #ff0000; font-size: 10px'>TOP</span>"
    mt_quot.screen_loc = "3,2"

    C.screen += list(mt_bare, mt_quot)
    var/icon/I = nt_w2_capture(C, "2984928_quoted", "quoted vertical-align keyword matches bare")

    var/bare_top = nt_w2_count_pixels(I, 1, 65, 48, 32, "red")
    var/bare_bot = nt_w2_count_pixels(I, 1, 33, 48, 24, "any")
    var/quot_top = nt_w2_count_pixels(I, 65, 65, 48, 32, "red")
    var/quot_bot = nt_w2_count_pixels(I, 65, 33, 48, 24, "any")
    var/bare_ok = (bare_top > 10 && bare_bot == 0)
    var/quot_top_ok = (quot_top > 10)
    var/quot_bot_empty = (quot_bot == 0)
    if(!bare_ok || !quot_top_ok || !quot_bot_empty)
        nt_save_render_failure(C, "2984928_fail", "bare_top=[bare_top] bare_bot=[bare_bot] quot_top=[quot_top] quot_bot=[quot_bot]", "quoted_vertical_align_top", list("cmp_mode" = "regions_match", "x1" = 1, "y1" = 33, "x2" = 65, "y2" = 33, "w" = 48, "h" = 64))
    CHECK_EQ(bare_ok, 1)
    CHECK_EQ(quot_top_ok, 1)
    CHECK_EQ(quot_bot_empty, 1)

// ---------------------------------------------------------------------------
// 2949365 (preventive guard): Closing style tag before space absorbed by line wrap
// ---------------------------------------------------------------------------
/proc/check_w2_maptext_wrap_style()
    var/client/C = nt_client

    // Pair A (green top / red bottom) on row 2 [1..96, 33..96]: explicit <br> control vs wrapped space
    var/obj/nt_render_fixture/mt_ctrl = new()
    mt_ctrl.plane = 50
    mt_ctrl.maptext_width = 28
    mt_ctrl.maptext_height = 64
    mt_ctrl.maptext = "<span style='vertical-align: top; color: #ff0000; font-size: 10px'><font color='#00ff00'>WW</font><br>WW</span>"
    mt_ctrl.screen_loc = "1,2"

    var/obj/nt_render_fixture/mt_subj = new()
    mt_subj.plane = 50
    mt_subj.maptext_width = 28
    mt_subj.maptext_height = 64
    mt_subj.maptext = "<span style='vertical-align: top; color: #ff0000; font-size: 10px'><font color='#00ff00'>WW</font> WW</span>"
    mt_subj.screen_loc = "3,2"

    // Pair B (reversed: red top / green bottom) on row 4 [1..96, 97..160] (away from corner swatches via x=33..128)
    var/obj/nt_render_fixture/mt_rctrl = new()
    mt_rctrl.plane = 50
    mt_rctrl.maptext_width = 28
    mt_rctrl.maptext_height = 64
    mt_rctrl.maptext = "<span style='vertical-align: top; color: #00ff00; font-size: 10px'><font color='#ff0000'>WW</font><br>WW</span>"
    mt_rctrl.screen_loc = "2,3"

    var/obj/nt_render_fixture/mt_rsubj = new()
    mt_rsubj.plane = 50
    mt_rsubj.maptext_width = 28
    mt_rsubj.maptext_height = 64
    mt_rsubj.maptext = "<span style='vertical-align: top; color: #00ff00; font-size: 10px'><font color='#ff0000'>WW</font> WW</span>"
    mt_rsubj.screen_loc = "4,3"

    C.screen += list(mt_ctrl, mt_subj, mt_rctrl, mt_rsubj)
    var/icon/I = nt_w2_capture(C, "2949365_wrap_style", "closing tag before wrapped space stops style bleed in both color polarities")

    // Pair A: calibrate top band y=81..96 (green, zero red) and lower band y=50..79 (red, zero green)
    var/ctrl_top_g = nt_w2_count_pixels(I, 1, 81, 28, 16, "green")
    var/ctrl_top_r = nt_w2_count_pixels(I, 1, 81, 28, 16, "red")
    var/ctrl_low_r = nt_w2_count_pixels(I, 1, 50, 28, 30, "red")
    var/ctrl_low_g = nt_w2_count_pixels(I, 1, 50, 28, 30, "green")
    var/subj_top_g = nt_w2_count_pixels(I, 65, 81, 28, 16, "green")
    var/subj_low_r = nt_w2_count_pixels(I, 65, 50, 28, 30, "red")
    var/subj_low_g = nt_w2_count_pixels(I, 65, 50, 28, 30, "green")
    var/ctrl_ok = (ctrl_top_g > 10 && ctrl_top_r == 0 && ctrl_low_r > 10 && ctrl_low_g == 0)
    var/subj_top_ok = (subj_top_g > 10)
    var/subj_low_red = (subj_low_r > 10)
    var/subj_no_bleed = (subj_low_g == 0)

    // Pair B (reversed polarity on row 3..4, y=65..128): top band y=113..128 (red, zero green), lower band y=82..111 (green, zero red)
    var/rctrl_top_r = nt_w2_count_pixels(I, 33, 113, 28, 16, "red")
    var/rctrl_top_g = nt_w2_count_pixels(I, 33, 113, 28, 16, "green")
    var/rctrl_low_g = nt_w2_count_pixels(I, 33, 82, 28, 30, "green")
    var/rctrl_low_r = nt_w2_count_pixels(I, 33, 82, 28, 30, "red")
    var/rsubj_top_r = nt_w2_count_pixels(I, 97, 113, 28, 16, "red")
    var/rsubj_low_g = nt_w2_count_pixels(I, 97, 82, 28, 30, "green")
    var/rsubj_low_r = nt_w2_count_pixels(I, 97, 82, 28, 30, "red")
    var/rev_ctrl_ok = (rctrl_top_r > 10 && rctrl_top_g == 0 && rctrl_low_g > 10 && rctrl_low_r == 0)
    var/rev_subj_ok = (rsubj_top_r > 10 && rsubj_low_g > 10 && rsubj_low_r == 0)

    if(!ctrl_ok || !subj_top_ok || !subj_low_red || !subj_no_bleed || !rev_ctrl_ok || !rev_subj_ok)
        nt_save_render_failure(C, "2949365_fail", "a_ctrl=([ctrl_top_g],[ctrl_top_r],[ctrl_low_r],[ctrl_low_g]) a_subj=([subj_top_g],[subj_low_r],[subj_low_g]) b_ctrl=([rctrl_top_r],[rctrl_low_g],[rctrl_low_r]) b_subj=([rsubj_top_r],[rsubj_low_g],[rsubj_low_r])", "no_style_bleed_both_polarities", list("cmp_mode" = "regions_match", "x1" = 1, "y1" = 50, "x2" = 65, "y2" = 50, "w" = 28, "h" = 46))
    CHECK_EQ(ctrl_ok, 1)
    CHECK_EQ(subj_top_ok, 1)
    CHECK_EQ(subj_low_red, 1)
    CHECK_EQ(subj_no_bleed, 1)
    CHECK_EQ(rev_ctrl_ok, 1)
    CHECK_EQ(rev_subj_ok, 1)

// ---------------------------------------------------------------------------
// 2920281 (H 515.1635 -> 515.1636): Recycled object with flick() leaves no ghost at old loc
// ---------------------------------------------------------------------------
/proc/check_w2_animation_recycled_origin()
    var/client/C = nt_client

    var/obj/nt_render_fixture/old_o = new(locate(10, 11, 1)) // tile (2,3) [33,65]
    old_o.icon = nt_icon_solid("#ff0000")
    animate(old_o, color = "#ffff00", time = 20, loop = -1)
    animate(color = "#ff0000", time = 20)

    var/icon/I1 = nt_w2_capture(C, "2920281_before", "old animated obj at (2,3)")
    CHECK_EQ(nt_w2_count_pixels(I1, 33, 65, 32, 32, "bright") > 500, 1)

    // Single icon holding green base "" and blue flick state "bflick" (6 frames x 10ds = 6.0s) so slow llvmpipe capture cannot outrun the flick
    var/icon/blue_ico = nt_icon_solid("#0000ff")
    var/icon/new_ico = nt_icon_solid("#00ff00")
    for(var/f = 1 to 6)
        new_ico.Insert(blue_ico, "bflick", SOUTH, f, 0, 10)

    // Delete old_o and immediately create a green replacement at (12,11,1) -> (4,3) [97,65] and flick blue
    del(old_o)
    var/obj/nt_render_fixture/new_o = new(locate(12, 11, 1))
    new_o.icon = new_ico
    flick("bflick", new_o)

    var/icon/I2 = nt_w2_capture(C, "2920281_flick", "old loc black, new loc shows distinct blue flick")
    var/list/d2o = list()
    var/old_clear_flick = nt_region_solid(I2, 33, 65, 32, 32, "#000000", d2o)
    var/list/d2f = list()
    var/saw_blue_flick = nt_region_solid(I2, 97, 65, 32, 32, "#0000ff", d2f)
    if(!old_clear_flick || !saw_blue_flick)
        nt_save_render_failure(C, "2920281_flick_fail", "old_clear=[old_clear_flick]([d2o["summary"]]) flick_blue=[saw_blue_flick]([d2f["summary"]])", "blue_flick_and_old_black", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#0000ff"))
    CHECK_EQ(old_clear_flick, 1)
    CHECK_EQ(saw_blue_flick, 1)

    // Bounded wait for flick() to finish and restore the green base icon while old loc stays black
    var/restore_deadline = world.time + 120
    var/restored_green = 0
    var/old_clear_after = 0
    var/icon/I3 = null
    while(world.time <= restore_deadline)
        sleep(world.tick_lag * 5)
        I3 = nt_w2_capture(C, "2920281_restore", "flick ended, green base restored")
        old_clear_after = nt_region_solid(I3, 33, 65, 32, 32, "#000000", null)
        if(nt_region_solid(I3, 97, 65, 32, 32, "#00ff00", null))
            restored_green = 1
            break
    if(!old_clear_after || !restored_green)
        nt_save_render_failure(C, "2920281_restore_fail", "old_clear=[old_clear_after] restored_green=[restored_green]", "green_restored_old_black", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))
    CHECK_EQ(old_clear_after, 1)
    CHECK_EQ(restored_green, 1)

// ---------------------------------------------------------------------------
// 2821969 (H 514.1589): Image vis_contents turf across Z levels
// ---------------------------------------------------------------------------
/proc/check_w2_vis_z_level_image()
    var/client/C = nt_client
    if(world.maxz < 2)
        world.maxz = 2
    var/turf/t_z2 = locate(11, 11, 2)
    t_z2.icon = nt_icon_solid("#00ff00")

    // Viewer is on z=1 where (11,11,1) is black; image on (11,11,1) mirrors z=2 green turf
    var/image/img = image(null, locate(11, 11, 1))
    img.layer = 15
    img.vis_contents += t_z2
    C.images += img

    var/icon/I = nt_w2_capture(C, "2821969_z_image", "z=2 turf mirrored onto z=1 via image vis_contents")
    var/list/dz = list()
    var/z2_green = nt_region_solid(I, 65, 65, 32, 32, "#00ff00", dz)
    if(!z2_green)
        nt_save_render_failure(C, "2821969_fail", dz["summary"], "z2_turf_green", list("cmp_mode" = "solid", "x1" = 65, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))
    CHECK_EQ(z2_green, 1)

    // Negative control: remove image and confirm z=1 center returns to solid black
    C.images -= img
    var/icon/I2 = nt_w2_capture(C, "2821969_removed", "removing z=2 image returns center to black")
    var/list/d2 = list()
    var/cleared_black = nt_region_solid(I2, 65, 65, 32, 32, "#000000", d2)
    if(!cleared_black)
        nt_save_render_failure(C, "2821969_clear_fail", d2["summary"], "z1_center_black", list("cmp_mode" = "solid", "x1" = 65, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#000000"))
    CHECK_EQ(cleared_black, 1)
    nt_w2_cleanup(C)

// ---------------------------------------------------------------------------
// 2724409 (H 514.1569): Iconless atom.color red/blue channel integrity on maptext
// ---------------------------------------------------------------------------
/proc/check_w2_maptext_tint_channels()
    var/client/C = nt_client

    // Iconless red & blue atoms on row 3
    var/obj/nt_render_fixture/mt_r = new()
    mt_r.icon = null
    mt_r.plane = 50
    mt_r.color = "#ff0000"
    mt_r.maptext_width = 48
    mt_r.maptext_height = 32
    mt_r.maptext = "<font color=white>RED</font>"
    mt_r.screen_loc = "1,3"

    var/obj/nt_render_fixture/mt_b = new()
    mt_b.icon = null
    mt_b.plane = 50
    mt_b.color = "#0000ff"
    mt_b.maptext_width = 48
    mt_b.maptext_height = 32
    mt_b.maptext = "<font color=white>BLU</font>"
    mt_b.screen_loc = "3,3"

    // Blank-icon twin controls on row 4
    var/obj/nt_render_fixture/mt_rc = new()
    mt_rc.icon = nt_icon_blank32()
    mt_rc.plane = 50
    mt_rc.color = "#ff0000"
    mt_rc.maptext_width = 48
    mt_rc.maptext_height = 32
    mt_rc.maptext = "<font color=white>RED</font>"
    mt_rc.screen_loc = "1,4"

    var/obj/nt_render_fixture/mt_bc = new()
    mt_bc.icon = nt_icon_blank32()
    mt_bc.plane = 50
    mt_bc.color = "#0000ff"
    mt_bc.maptext_width = 48
    mt_bc.maptext_height = 32
    mt_bc.maptext = "<font color=white>BLU</font>"
    mt_bc.screen_loc = "3,4"

    C.screen += list(mt_r, mt_b, mt_rc, mt_bc)
    var/icon/I = nt_w2_capture(C, "2724409_tint", "iconless red/blue maptext not channel-swapped")

    var/ctrl_r = nt_w2_count_pixels(I, 1, 97, 48, 32, "red")
    var/ctrl_b = nt_w2_count_pixels(I, 65, 97, 48, 32, "blue")
    var/r_red = nt_w2_count_pixels(I, 1, 65, 48, 32, "red")
    var/r_blu = nt_w2_count_pixels(I, 1, 65, 48, 32, "blue")
    var/b_blu = nt_w2_count_pixels(I, 65, 65, 48, 32, "blue")
    var/b_red = nt_w2_count_pixels(I, 65, 65, 48, 32, "red")
    var/ok_ctrl_r = (ctrl_r > 10)
    var/ok_ctrl_b = (ctrl_b > 10)
    var/ok_r = (r_red > 10 && r_blu == 0)
    var/ok_b = (b_blu > 10 && b_red == 0)
    if(!ok_ctrl_r || !ok_ctrl_b || !ok_r || !ok_b)
        nt_save_render_failure(C, "2724409_fail", "cr=[ctrl_r] cb=[ctrl_b] r=([r_red],[r_blu]) b=([b_blu],[b_red])", "no_rb_channel_swap", list("cmp_mode" = "regions_match", "x1" = 1, "y1" = 33, "x2" = 65, "y2" = 33, "w" = 48, "h" = 32))
    CHECK_EQ(ok_ctrl_r, 1)
    CHECK_EQ(ok_ctrl_b, 1)
    CHECK_EQ(ok_r, 1)
    CHECK_EQ(ok_b, 1)

// ---------------------------------------------------------------------------
// 2322920 (H 512.1398): Offscreen atom with blur filter still draws overflow blur
// ---------------------------------------------------------------------------
/proc/check_w2_filter_oob_blur_bounds()
    var/client/C = nt_client

    // Eye is at (11,11,1) -> visible X is 9..13. Place solid white blurred atom at (8,11,1) (off left edge of row 3)
    var/obj/nt_render_fixture/oob = new(locate(8, 11, 1))
    oob.icon = nt_icon_solid("#ffffff")
    oob.filters = filter(type = "blur", size = 6)

    // Unfiltered offscreen peer at (8,12,1) (off left edge of row 4) must spill ZERO pixels
    var/obj/nt_render_fixture/oob_clear = new(locate(8, 12, 1))
    oob_clear.icon = nt_icon_solid("#ffffff")

    var/icon/I = nt_w2_capture(C, "2322920_oob_blur", "offscreen blur spills onto left edge of (1,3) while unfiltered peer stays black")
    var/blur_px = nt_w2_count_pixels(I, 1, 72, 3, 17, "any")
    var/clear_peer_px = nt_w2_count_pixels(I, 1, 104, 3, 17, "any")
    var/far_black = nt_region_solid(I, 24, 72, 8, 17, "#000000", null)
    if(blur_px < 20 || clear_peer_px != 0 || !far_black)
        nt_save_render_failure(C, "2322920_fail", "blur_px=[blur_px] clear_peer_px=[clear_peer_px] far_black=[far_black]", "offscreen_blur_visible_vs_clear_peer", list("cmp_mode" = "solid", "x1" = 1, "y1" = 104, "w" = 3, "h" = 17, "expected_hex" = "#000000"))
    CHECK_EQ(blur_px >= 20, 1)
    CHECK_EQ(clear_peer_px, 0)
    CHECK_EQ(far_black, 1)

// ---------------------------------------------------------------------------
// 2653021 (H 514.1546): render_target + render_source with bloom filter
// ---------------------------------------------------------------------------
/proc/check_w2_target_bloom_filter()
    var/client/C = nt_client

    var/obj/nt_render_fixture/grp = new()
    grp.icon = nt_icon_box(9, 9, 24, 24, "#ffffff")
    grp.render_target = "*w2_bloom"
    grp.filters = filter(type = "bloom", threshold = rgb(200, 200, 200), size = 5, offset = 1, alpha = 255)
    grp.screen_loc = "CENTER"
    C.screen += grp

    // Clear unfiltered peer render_target + consumer at (10,11,1) -> tile (2,3) [33,65]
    var/obj/nt_render_fixture/grp_clear = new()
    grp_clear.icon = nt_icon_box(9, 9, 24, 24, "#ffffff")
    grp_clear.render_target = "*w2_nobloom"
    grp_clear.screen_loc = "1,1"
    C.screen += grp_clear

    var/obj/nt_render_fixture/dst_clear = new(locate(10, 11, 1))
    dst_clear.render_source = "*w2_nobloom"
    dst_clear.layer = 15

    // 1. Negative control: without *w2_bloom consumer, (3,3) must stay solid black while unfiltered peer at (2,3) shows crisp core and zero glow
    var/icon/I0 = nt_w2_capture(C, "2653021_nocons", "hidden bloom target stays black without consumer")
    var/nocons_black = nt_region_solid(I0, 65, 65, 32, 32, "#000000", null)
    var/peer_core_ok = nt_region_solid(I0, 43, 75, 12, 12, "#ffffff", null)
    var/peer_glow_px = nt_w2_count_pixels(I0, 37, 76, 3, 9, "any")
    if(!nocons_black || !peer_core_ok || peer_glow_px != 0)
        nt_save_render_failure(C, "2653021_nocons_fail", "nocons_black=[nocons_black] peer_core=[peer_core_ok] peer_glow=[peer_glow_px]", "no_consumer_black_peer_clean", list("cmp_mode" = "solid", "x1" = 65, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#000000"))
    CHECK_EQ(nocons_black, 1)
    CHECK_EQ(peer_core_ok, 1)
    CHECK_EQ(peer_glow_px, 0)

    // 2. Attach *w2_bloom consumer at (11,11,1) -> tile (3,3): white core + substantial bloom glow vs zero-glow peer
    var/obj/nt_render_fixture/dst = new(locate(11, 11, 1))
    dst.render_source = "*w2_bloom"
    dst.layer = 15

    var/icon/I = nt_w2_capture(C, "2653021_bloom", "bloom filter on render_target consumed by render_source")
    var/core_ok = nt_region_solid(I, 75, 75, 12, 12, "#ffffff", null)
    var/glow_px = nt_w2_count_pixels(I, 69, 76, 3, 9, "any")
    var/peer_glow_after = nt_w2_count_pixels(I, 37, 76, 3, 9, "any")
    if(!core_ok || glow_px < 15 || peer_glow_after != 0)
        nt_save_render_failure(C, "2653021_fail", "core_ok=[core_ok] glow_px=[glow_px] peer_glow=[peer_glow_after]", "bloom_core_and_glow_vs_peer", list("cmp_mode" = "solid", "x1" = 75, "y1" = 75, "w" = 12, "h" = 12, "expected_hex" = "#ffffff"))
    CHECK_EQ(core_ok, 1)
    CHECK_EQ(glow_px >= 15, 1)
    CHECK_EQ(peer_glow_after, 0)

// ---------------------------------------------------------------------------
// 2161166 (H 511.1361): Transformed maptext with whole base icon outside view stays visible and matches peer
// ---------------------------------------------------------------------------
/proc/check_w2_maptext_transformed_bounds()
    var/client/C = nt_client

    // Transformed peer at 1,1:-35 + translate(+1y) -> effective base y=-33..-2 (100% below view) and text at y=13..44
    var/obj/nt_render_fixture/mt_ctrl = new()
    mt_ctrl.icon = nt_icon_solid("#ff0000")
    mt_ctrl.plane = 50
    mt_ctrl.maptext_width = 48
    mt_ctrl.maptext_height = 32
    mt_ctrl.maptext_y = 46
    mt_ctrl.maptext = "<span style='color:#ffffff; vertical-align:bottom; font-size:10px'>HELLO</span>"
    mt_ctrl.screen_loc = "1,1:-35"
    mt_ctrl.transform = matrix(0, 1, MATRIX_TRANSLATE)

    // Transformed subject at 3,1:-38 + translate(+4y) -> effective base y=-33..-2 (100% below view) and text at y=13..44
    var/obj/nt_render_fixture/mt_xform = new()
    mt_xform.icon = nt_icon_solid("#ff0000")
    mt_xform.plane = 50
    mt_xform.maptext_width = 48
    mt_xform.maptext_height = 32
    mt_xform.maptext_y = 46
    mt_xform.maptext = "<span style='color:#ffffff; vertical-align:bottom; font-size:10px'>HELLO</span>"
    mt_xform.screen_loc = "3,1:-38"
    mt_xform.transform = matrix(0, 4, MATRIX_TRANSLATE)

    C.screen += list(mt_ctrl, mt_xform)
    var/icon/I = nt_w2_capture(C, "2161166_xform_mt", "transformed off-edge maptext stays visible and matches translated peer")

    // Confirm whole red base icons are outside view (zero red pixels in bottom row 1..144, 1..32)
    var/base_red_px = nt_w2_count_pixels(I, 1, 1, 144, 32, "red")
    var/ctrl_px = nt_w2_count_pixels(I, 1, 10, 48, 28, "any")
    var/xform_px = nt_w2_count_pixels(I, 65, 10, 48, 28, "any")
    var/list/dx_diff = list()
    var/shifted_match = nt_strips_match_tol(I, 1, 10, 65, 10, 48, 28, 16, dx_diff)
    var/unshifted_match = nt_strips_match_tol(I, 1, 10, 65, 6, 48, 28, 16, null)
    if(base_red_px != 0 || ctrl_px <= 10 || xform_px <= 10 || !shifted_match || unshifted_match)
        nt_save_render_failure(C, "2161166_fail", "base_red=[base_red_px] ctrl=[ctrl_px] xform=[xform_px] shift_eq=[shifted_match]([dx_diff["summary"]]) unshift_eq=[unshifted_match]", "offview_base_translated_text_matches_peer", list("cmp_mode" = "strip_tol", "x1" = 1, "y1" = 10, "x2" = 65, "y2" = 10, "w" = 48, "h" = 28, "tol" = 16))
    CHECK_EQ(base_red_px, 0)
    CHECK_EQ(ctrl_px > 10, 1)
    CHECK_EQ(xform_px > 10, 1)
    CHECK_EQ(shifted_match, 1)
    CHECK_EQ(unshifted_match, 0)

// ---------------------------------------------------------------------------
// 2516454, 2540363, 2553695: Maptext stability guards (lone ampersand, narrow width, inline tag overflow)
// ---------------------------------------------------------------------------
/proc/check_w2_maptext_stability_guards()
    var/client/C = nt_client

    // 2516454: lone raw ampersand on (1,4) compared pixel-for-pixel against escaped &amp; on (2,4)
    var/obj/nt_render_fixture/mt_amp = new()
    mt_amp.plane = 50
    mt_amp.maptext_width = 32
    mt_amp.maptext_height = 32
    mt_amp.maptext = "<span style='color:#ff0000; font-size:10px'>&</span>"
    mt_amp.screen_loc = "1,4"

    var/obj/nt_render_fixture/mt_amp_esc = new()
    mt_amp_esc.plane = 50
    mt_amp_esc.maptext_width = 32
    mt_amp_esc.maptext_height = 32
    mt_amp_esc.maptext = "<span style='color:#ff0000; font-size:10px'>&amp;</span>"
    mt_amp_esc.screen_loc = "2,4"

    // 2540363: maptext_width smaller than a single word on (3,4) with local green ink witness
    var/obj/nt_render_fixture/mt_narrow = new()
    mt_narrow.plane = 50
    mt_narrow.maptext_width = 12
    mt_narrow.maptext_height = 32
    mt_narrow.maptext = "<span style='color:#00ff00; font-size:10px'>SUPERLONGWORD</span>"
    mt_narrow.screen_loc = "3,4"

    // 2553695: overflowing inline tag + trailing char on (4,4) matched against plain text on (5,4)
    var/obj/nt_render_fixture/mt_inline = new()
    mt_inline.plane = 50
    mt_inline.maptext_width = 16
    mt_inline.maptext_height = 32
    mt_inline.maptext = "<span style='vertical-align:top; color:#0000ff; font-size:10px'><span>aaa</span>b</span>"
    mt_inline.screen_loc = "4,4"

    var/obj/nt_render_fixture/mt_plain = new()
    mt_plain.plane = 50
    mt_plain.maptext_width = 16
    mt_plain.maptext_height = 32
    mt_plain.maptext = "<span style='vertical-align:top; color:#0000ff; font-size:10px'>aaab</span>"
    mt_plain.screen_loc = "5,4"

    C.screen += list(mt_amp, mt_amp_esc, mt_narrow, mt_inline, mt_plain)
    var/icon/I1 = nt_w2_capture(C, "w2_mt_guards_1", "ampersand, narrow width, and wrapped inline span render cleanly")

    var/amp_red = nt_w2_count_pixels(I1, 1, 97, 32, 32, "red")
    var/list/da_diff = list()
    var/amp_matches_esc = nt_regions_match(I1, 1, 97, 33, 97, 32, 32, da_diff)
    var/narrow_green = nt_w2_count_pixels(I1, 65, 97, 16, 32, "green")
    var/inline_blue = nt_w2_count_pixels(I1, 97, 97, 32, 32, "blue")
    var/list/di_diff = list()
    var/inline_matches_plain = nt_strips_match_tol(I1, 97, 97, 129, 97, 32, 32, 64, di_diff)
    var/followup_slot_empty = nt_region_solid(I1, 33, 33, 32, 32, "#000000", null)
    if(amp_red <= 5 || !amp_matches_esc || narrow_green <= 0 || inline_blue <= 10 || !inline_matches_plain || !followup_slot_empty)
        nt_save_render_failure(C, "w2_mt_guards_fail", "amp=[amp_red] amp_eq=[amp_matches_esc]([da_diff["summary"]]) narrow=[narrow_green] inl=[inline_blue] inl_eq=[inline_matches_plain]([di_diff["summary"]]) slot0=[followup_slot_empty]", "ampersand_narrow_inline_checks", list("cmp_mode" = "strip_tol", "x1" = 97, "y1" = 97, "x2" = 129, "y2" = 97, "w" = 32, "h" = 32, "tol" = 64))
    CHECK_EQ(amp_red > 5, 1)
    CHECK_EQ(amp_matches_esc, 1)
    CHECK_EQ(narrow_green > 0, 1)
    CHECK_EQ(inline_blue > 10, 1)
    CHECK_EQ(inline_matches_plain, 1)
    CHECK_EQ(followup_slot_empty, 1)

    // Add a brand-new follow-up cyan label on previously empty (2,2) [33,33] to prove continued rendering
    var/obj/nt_render_fixture/mt_after = new()
    mt_after.plane = 50
    mt_after.maptext_width = 32
    mt_after.maptext_height = 32
    mt_after.maptext = "<span style='color:#00ffff; font-size:10px'>GO</span>"
    mt_after.screen_loc = "2,2"
    C.screen += mt_after
    var/icon/I2 = nt_w2_capture(C, "w2_mt_guards_2", "new post-guard cyan label renders")
    var/after_cyan = nt_w2_count_pixels(I2, 33, 33, 32, 32, "cyan")
    if(after_cyan <= 5)
        nt_save_render_failure(C, "w2_mt_guards_followup_fail", "after_cyan=[after_cyan]", "new_cyan_label_visible", list("cmp_mode" = "solid", "x1" = 33, "y1" = 33, "w" = 32, "h" = 32, "expected_hex" = "#000000"))
    CHECK_EQ(after_cyan > 5, 1)

// ---------------------------------------------------------------------------
// 2585120: Malformed CSS (missing semicolons) - skipped on 516.1676 via registration gate
// ---------------------------------------------------------------------------
/proc/check_w2_maptext_malformed_css()
    var/client/C = nt_client

    var/obj/nt_render_fixture/mt_css = new()
    mt_css.plane = 50
    mt_css.maptext_width = 32
    mt_css.maptext_height = 32
    mt_css.maptext = "<span style='color: #ffff00 font-size: 10px'>OK</span>"
    mt_css.screen_loc = "2,4"
    C.screen += mt_css

    var/icon/I1 = nt_w2_capture(C, "2585120_css_1", "malformed CSS renders local label cleanly")
    var/css_px = nt_w2_count_pixels(I1, 33, 97, 32, 32, "any")
    var/slot_empty = nt_region_solid(I1, 33, 33, 32, 32, "#000000", null)
    if(css_px <= 5 || !slot_empty)
        nt_save_render_failure(C, "2585120_fail_1", "css_px=[css_px] slot_empty=[slot_empty]", "malformed_css_visible", list("cmp_mode" = "solid", "x1" = 33, "y1" = 97, "w" = 32, "h" = 32, "expected_hex" = "#000000"))
    CHECK_EQ(css_px > 5, 1)
    CHECK_EQ(slot_empty, 1)

    // Add a brand-new follow-up cyan label on (2,2) [33,33]
    var/obj/nt_render_fixture/mt_after = new()
    mt_after.plane = 50
    mt_after.maptext_width = 32
    mt_after.maptext_height = 32
    mt_after.maptext = "<span style='color:#00ffff; font-size:10px'>GO</span>"
    mt_after.screen_loc = "2,2"
    C.screen += mt_after
    var/icon/I2 = nt_w2_capture(C, "2585120_css_2", "new post-CSS cyan label renders")
    var/after_cyan = nt_w2_count_pixels(I2, 33, 33, 32, 32, "cyan")
    if(after_cyan <= 5)
        nt_save_render_failure(C, "2585120_fail_2", "after_cyan=[after_cyan]", "new_cyan_label_visible", list("cmp_mode" = "solid", "x1" = 33, "y1" = 33, "w" = 32, "h" = 32, "expected_hex" = "#000000"))
    CHECK_EQ(after_cyan > 5, 1)

// ---------------------------------------------------------------------------
// 2571133 (H 513.1524): RGB client.color interacting with an atom's color matrix
// ---------------------------------------------------------------------------
/proc/check_w2_color_client_atom()
    var/client/C = nt_client

    // Atom on (3,3) [65,65] with red icon and R<->B swap color matrix -> blue before client tint
    var/obj/nt_render_fixture/mat_atom = new(locate(11, 11, 1))
    mat_atom.icon = nt_icon_solid("#ff0000")
    mat_atom.color = list(0,0,1, 0,1,0, 1,0,0)

    // Control white atom on (4,3) [97,65]
    var/obj/nt_render_fixture/ctrl_w = new(locate(12, 11, 1))
    ctrl_w.icon = nt_icon_solid("#ffffff")

    // Apply regular RGB client.color (#80ff80: green high, red/blue halved)
    C.color = "#80ff80"
    var/icon/I = nt_w2_capture(C, "2571133_client_atom", "RGB client.color + atom color matrix renders cleanly")

    // Blue (0,0,255) * (0.5, 1.0, 0.5) -> (0, 0, ~128); White * (0.5, 1.0, 0.5) -> (~128, 255, ~128)
    var/list/cm = nt_pixel_rgb(I.GetPixel(80, 80))
    var/list/cw = nt_pixel_rgb(I.GetPixel(112, 80))
    var/mat_ok = (islist(cm) && cm[1] <= 10 && cm[2] <= 10 && cm[3] >= 100 && cm[3] <= 160)
    var/ctrl_ok = (islist(cw) && cw[1] >= 100 && cw[1] <= 160 && cw[2] >= 245 && cw[3] >= 100 && cw[3] <= 160)
    if(!mat_ok || !ctrl_ok)
        nt_save_render_failure(C, "2571133_fail", "mat=[mat_ok] ctrl=[ctrl_ok]", "client_color_with_atom_matrix", list("cmp_mode" = "rgb_band", "x1" = 80, "y1" = 80, "w" = 1, "h" = 1, "r_lo" = 0, "r_hi" = 10, "g_lo" = 0, "g_hi" = 10, "b_lo" = 100, "b_hi" = 160))
    CHECK_EQ(mat_ok, 1)
    CHECK_EQ(ctrl_ok, 1)
