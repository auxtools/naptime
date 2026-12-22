// Deterministic Rendering Wave 4 regression suite (additive module for client/rendering.dme).
// Domain: filters, color matrices, blend/alpha, render_target/render_source, and planes/appearance_flags.
// Integration hooks for parent DME:
//   - Call nt_rendering_wave4_register() from /proc/nt_client_register().
//   - Call nt_w4_cleanup(C) from /proc/nt_client_reset_skin(client/C) for interrupted-case recovery.
//   - Copy literal branches from known_failures_snippet.dm into DME-level /proc/known_failures(id).

/obj/nt_w4_fixture
    layer = 10

/mob/nt_w4_dummy_verb_holder
    icon = null

/proc/nt_w4_dummy_verb()
    set name = "nt_w4_dummy"
    set hidden = 1

/proc/nt_rendering_wave4_register()
    test("client/rendering/filter/wave_range", /proc/check_w4_filter_wave_range, 2984072)
    test("client/rendering/filter/parallel_effects", /proc/check_w4_filter_parallel_effects, 2972922)
    test("client/rendering/client_color/passive_redraw", /proc/check_w4_client_color_passive_redraw, 2960707)
    test("client/rendering/target/origin", /proc/check_w4_target_origin, 2956485)
    test("client/rendering/filter/mask_swap", /proc/check_w4_filter_mask_swap, 2946130)
    test("client/rendering/filter/displace_signed", /proc/check_w4_filter_displace_signed, 2937004)
    test("client/rendering/target/self_layer", /proc/check_w4_target_self_layer, 2903789)
    test("client/rendering/filter/plane_mask", /proc/check_w4_filter_plane_mask, list(2889339, 2652350))
    test("client/rendering/color/parallel_matrix", /proc/check_w4_color_parallel_matrix, 2865175)
    test("client/rendering/target/edge_keywords", /proc/check_w4_target_edge_keywords, 2829744)
    test("client/rendering/plane/blend", /proc/check_w4_plane_blend, 2818419)
    test("client/rendering/plane/relay_mutation", /proc/check_w4_plane_relay_mutation, 2813589)
    test("client/rendering/filter/add_during_loop", /proc/check_w4_filter_add_during_loop, 2711626)
    test("client/rendering/filter/blur_bounds", /proc/check_w4_filter_blur_bounds, 2665779)
    test("client/rendering/filter/layer_stack", /proc/check_w4_filter_layer_stack, 2539000)
    test("client/rendering/target/consumer_once", /proc/check_w4_target_consumer_once, 2517650)
    test("client/rendering/client_color/flag_toggle", /proc/check_w4_client_color_flag_toggle, 2355004)
    test("client/rendering/client_color/matrix_reset", /proc/check_w4_client_color_matrix_reset, 2405465)
    test("client/rendering/group/multiply", /proc/check_w4_group_multiply, 2025626)
    test("client/rendering/group/keep_together_alpha", /proc/check_w4_group_keep_together_alpha, 2026092)

/proc/nt_w4_cleanup(client/C = null)
    if(!C)
        C = nt_client
    if(C)
        animate(C)
        C.color = null
        C.verbs -= /proc/nt_w4_dummy_verb
        if(C.mob)
            C.mob.loc = locate(11, 11, 1)
    for(var/obj/nt_w4_fixture/F in world)
        animate(F, time = 0)
        F.filters = null
        F.render_target = null
        F.render_source = null
        F.vis_contents = list()
        del(F)

/proc/nt_w4_capture(client/C, tag, expected_info = "")
    var/list/meta = list()
    var/icon/I = nt_render_capture(C, meta)
    if(!I)
        nt_save_render_failure(C, tag, "capture_error:[meta["error"]] raw=[meta["raw_path"]]", expected_info, null, "")
        CRASH("capture failed for [tag]: [meta["error"]]")
    return I

// Capture the displayed map WITHOUT changing HUD swatches (preserves the existing phase color).
// Uses an independent client command round-trip, checks geometry, and treats any bridge/ack/geometry/image error as fatal.
/proc/nt_w4_capture_same_phase(client/C, tag, expected_info = "", deadline_time = 0)
    nt_render_reset_frame_state()
    var/end_t = deadline_time ? deadline_time : (world.time + 80)
    var/mode = nt_render_capture_mode(C)
    if(!nt_anchor_swatch || !nt_phase_swatch || !nt_phase_swatch.color)
        nt_save_render_failure(C, tag, "capture_error:uninitialized_swatches", expected_info, null, "")
        CRASH("passive capture failed for [tag]: uninitialized_swatches")
    var/phase = lowertext("[nt_phase_swatch.color]")
    if(!(phase in nt_phase_palette))
        nt_save_render_failure(C, tag, "capture_error:invalid_current_phase:[phase]", expected_info, null, "")
        CRASH("passive capture failed for [tag]: invalid_current_phase:[phase]")

    // Advance two server ticks and confirm independent client command acknowledgement without touching HUD objects
    sleep(world.tick_lag * 2)
    if(!nt_render_sync_client(C, end_t))
        nt_save_render_failure(C, tag, "capture_error:missing_client_command_ack", expected_info, null, "")
        CRASH("passive capture failed for [tag]: missing_client_command_ack")

    var/raw_mg = winget(C, "map", "size;view-size;zoom")
    var/list/mg = params2list(raw_mg)
    var/msize = mg["size"]
    var/mview = mg["view-size"]
    var/mzoom = text2num("[mg["zoom"]]")
    nt_last_cap_view = mview
    nt_last_cap_zoom = "[mzoom]"
    if(msize != "160x160" || mview != "160x160" || mzoom != 1)
        nt_save_render_failure(C, tag, "capture_error:unexpected_geom:[msize]/[mview]/[mzoom]", expected_info, null, "")
        CRASH("passive capture failed for [tag]: unexpected_geom:[msize]/[mview]/[mzoom]")

    if(mode == "auto")
        var/clear_err = nt_render_clear_inbox(end_t)
        if(clear_err)
            nt_save_render_failure(C, tag, "capture_error:clear_failed:[clear_err]", expected_info, null, "")
            CRASH("passive capture failed for [tag]: clear_failed:[clear_err]")
        winset(C, null, list("command" = ".screenshot auto"))

    var/next_seq = nt_cap_seq + 1
    var/out_name = "cap_[next_seq]_1.png"
    if(fexists(out_name))
        fdel(out_name)

    var/rem_sec = max(1, round((end_t - world.time) / 10))
    var/list/ack = nt_render_bridge_rpc(list(
        "mode" = mode,
        "anchor" = NT_RENDER_ANCHOR_HEX,
        "phase" = phase,
        "prev_phase" = "",
        "title" = nt_render_window_title,
        "world_name" = world.name,
        "width" = "[NT_RENDER_VP_W]",
        "height" = "[NT_RENDER_VP_H]",
        "out" = out_name,
        "timeout" = "[rem_sec]"
    ), end_t)

    if(ack["method"] != mode || ack["status"] != "ok")
        nt_save_render_failure(C, tag, "capture_error:[ack["status"]]:[ack["detail"]] raw=[ack["raw_path"]]", expected_info, null, "")
        CRASH("passive capture failed for [tag]: [ack["status"]]:[ack["detail"]]")
    if(ack["width"] != "[NT_RENDER_VP_W]" || ack["height"] != "[NT_RENDER_VP_H]" || !fexists(out_name))
        nt_save_render_failure(C, tag, "capture_error:bad_output:[ack["width"]]x[ack["height"]]", expected_info, null, "")
        CRASH("passive capture failed for [tag]: bad_output")

    var/icon/I = new(out_name)
    var/list/v_err = list()
    if(!nt_verify_swatches(I, phase, v_err))
        fdel(out_name)
        nt_save_render_failure(C, tag, "capture_error:dm_swatch_error:[v_err["error"]]", expected_info, null, "")
        CRASH("passive capture failed for [tag]: dm_swatch_error:[v_err["error"]]")

    nt_last_cap_file = out_name
    nt_last_cap_seq = ack["_req_seq"]
    nt_last_cap_method = mode
    nt_last_cap_phase = phase
    nt_last_cap_geom = "crop=([ack["crop_x"]],[ack["crop_y"]]) win=[ack["win_w"]]x[ack["win_h"]]"
    return I

/proc/nt_w4_icon_box_sized(w, h, x1, y1, x2, y2, hex_color)
    var/icon/I = icon('fixtures/blank32.png')
    if(w != 32 || h != 32)
        I.Scale(w, h)
    I.DrawBox(hex_color, x1, y1, x2, y2)
    return I

/proc/nt_w4_icon_split_v(bot_hex, top_hex)
    var/icon/I = icon('fixtures/blank32.png')
    I.DrawBox(bot_hex, 1, 1, 32, 16)
    I.DrawBox(top_hex, 1, 17, 32, 32)
    return I

/proc/nt_w4_count_pixels(icon/I, x1, y1, w, h, mode = "any")
    if(!istype(I) || w <= 0 || h <= 0)
        return -1
    var/iw = I.Width()
    var/ih = I.Height()
    if(x1 < 1 || y1 < 1 || x1 + w - 1 > iw || y1 + h - 1 > ih)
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
            else if(mode == "white")
                if(r >= 220 && g >= 220 && b >= 220)
                    cnt++
            else if(mode == "red")
                if(r >= 140 && g <= 60 && b <= 60)
                    cnt++
            else if(mode == "green")
                if(g >= 140 && r <= 60 && b <= 60)
                    cnt++
            else if(mode == "blue")
                if(b >= 140 && r <= 60 && g <= 60)
                    cnt++
            else if(mode == "blue_soft")
                if(b >= 40 && r <= 30 && g <= 30)
                    cnt++
            else if(mode == "red_soft")
                if(r >= 40 && g <= 30 && b <= 30)
                    cnt++
            else if(mode == "red_dom")
                if(r >= 50 && r >= b + 20)
                    cnt++
            else if(mode == "blue_dom")
                if(b >= 50 && b >= r + 20)
                    cnt++
            else if(mode == "bright")
                if(r >= 40 || g >= 40 || b >= 40)
                    cnt++
    return cnt

/proc/nt_w4_white_centroid_y(icon/I, x1, y1, w, h)
    if(!istype(I) || w <= 0 || h <= 0)
        return -1
    var/sum_y = 0
    var/cnt = 0
    for(var/dy = 0 to h - 1)
        for(var/dx = 0 to w - 1)
            var/list/c = nt_pixel_rgb(I.GetPixel(x1 + dx, y1 + dy))
            if(!c)
                return -1
            if(c[1] >= 220 && c[2] >= 220 && c[3] >= 220)
                sum_y += (y1 + dy)
                cnt++
    if(cnt <= 0)
        return -1
    return round(sum_y * 10 / cnt)

/proc/nt_w4_pixel_in_band(icon/I, x, y, r_lo, r_hi, g_lo, g_hi, b_lo, b_hi, list/out_info = null)
    var/list/c = nt_pixel_rgb(I.GetPixel(x, y))
    if(!c)
        if(out_info)
            out_info["summary"] = "transparent_at_([x],[y])"
        return 0
    if(out_info)
        out_info["summary"] = "([x],[y])=([c[1]],[c[2]],[c[3]])"
    return (c[1] >= r_lo && c[1] <= r_hi && c[2] >= g_lo && c[2] <= g_hi && c[3] >= b_lo && c[3] <= b_hi)

// ---------------------------------------------------------------------------
// 2984072 (516.1673 -> 516.1674): Sideways wave filter reaches full requested amplitude
// ---------------------------------------------------------------------------
/proc/check_w4_filter_wave_range()
    var/client/C = nt_client

    // Thin vertical red bar (x=15..18, y=1..32)
    var/icon/bar_ico = nt_icon_box(15, 1, 18, 32, "#ff0000")

    // Unfiltered control on tile (1,3) [1..32, 65..96] -> bar at x=15..18
    var/obj/nt_w4_fixture/ctrl = new()
    ctrl.icon = bar_ico
    ctrl.plane = 50
    ctrl.screen_loc = "1,3"

    // Sideways wave subject on tile (3,3) [65..96, 65..96] -> bar center x=80..82, wave size=16 reaches ~64..96
    var/obj/nt_w4_fixture/subj = new()
    subj.icon = bar_ico
    subj.plane = 50
    subj.screen_loc = "3,3"
    subj.filters = filter(type = "wave", x = 0, y = 32, size = 16, flags = WAVE_SIDEWAYS)

    C.screen += list(ctrl, subj)
    var/icon/I = nt_w4_capture(C, "2984072_wave", "sideways wave filter reaches full +-16px amplitude")

    // Control bar stays centered with clean black flanks
    var/ctrl_bar = nt_region_solid(I, 15, 65, 4, 32, "#ff0000", null)
    var/ctrl_flank_l = nt_region_solid(I, 1, 65, 10, 32, "#000000", null)
    var/ctrl_flank_r = nt_region_solid(I, 23, 65, 10, 32, "#000000", null)
    var/ctrl_flanks = (ctrl_flank_l && ctrl_flank_r)
    if(!ctrl_bar)
        nt_save_render_failure(C, "2984072_ctrl_bar_fail", "bar=0", "unfiltered_red_bar", list("cmp_mode" = "solid", "x1" = 15, "y1" = 65, "w" = 4, "h" = 32, "expected_hex" = "#ff0000"))
    if(!ctrl_flank_l)
        nt_save_render_failure(C, "2984072_ctrl_fl_fail", "flank_l=0", "unfiltered_left_flank_black", list("cmp_mode" = "solid", "x1" = 1, "y1" = 65, "w" = 10, "h" = 32, "expected_hex" = "#000000"))
    if(!ctrl_flank_r)
        nt_save_render_failure(C, "2984072_ctrl_fr_fail", "flank_r=0", "unfiltered_right_flank_black", list("cmp_mode" = "solid", "x1" = 23, "y1" = 65, "w" = 10, "h" = 32, "expected_hex" = "#000000"))

    // Subject wave must reach beyond half amplitude (+/-8px -> 72..88) into outer bands x=62..66 and x=95..99
    var/left_ext = nt_w4_count_pixels(I, 62, 65, 5, 32, "red_soft")
    var/right_ext = nt_w4_count_pixels(I, 95, 65, 5, 32, "red_soft")
    var/wave_left_ok = (left_ext > 4)
    var/wave_right_ok = (right_ext > 4)
    var/outer_l_clean = nt_region_solid(I, 48, 65, 8, 32, "#000000", null)
    var/outer_r_clean = nt_region_solid(I, 106, 65, 8, 32, "#000000", null)
    var/outer_clean = (outer_l_clean && outer_r_clean)
    if(!wave_left_ok)
        nt_save_render_failure(C, "2984072_left_fail", "left_ext=[left_ext] right_ext=[right_ext]", "wave_reaches_left_red_band", list("cmp_mode" = "rgb_band", "x1" = 62, "y1" = 65, "w" = 5, "h" = 32, "r_lo" = 40, "r_hi" = 255, "g_lo" = 0, "g_hi" = 30, "b_lo" = 0, "b_hi" = 30))
    if(!wave_right_ok)
        nt_save_render_failure(C, "2984072_right_fail", "left_ext=[left_ext] right_ext=[right_ext]", "wave_reaches_right_red_band", list("cmp_mode" = "rgb_band", "x1" = 95, "y1" = 65, "w" = 5, "h" = 32, "r_lo" = 40, "r_hi" = 255, "g_lo" = 0, "g_hi" = 30, "b_lo" = 0, "b_hi" = 30))
    if(!outer_l_clean)
        nt_save_render_failure(C, "2984072_outer_l_fail", "outer_l_clean=0", "outer_left_band_black", list("cmp_mode" = "solid", "x1" = 48, "y1" = 65, "w" = 8, "h" = 32, "expected_hex" = "#000000"))
    if(!outer_r_clean)
        nt_save_render_failure(C, "2984072_outer_r_fail", "outer_r_clean=0", "outer_right_band_black", list("cmp_mode" = "solid", "x1" = 106, "y1" = 65, "w" = 8, "h" = 32, "expected_hex" = "#000000"))

    CHECK_EQ(ctrl_bar, 1)
    CHECK_EQ(ctrl_flanks, 1)
    CHECK_EQ(wave_left_ok, 1)
    CHECK_EQ(wave_right_ok, 1)
    CHECK_EQ(outer_clean, 1)
    nt_w4_cleanup(C)

// ---------------------------------------------------------------------------
// 2972922 (preventive): Parallel rays + drop_shadow filter animations match static endpoint
// ---------------------------------------------------------------------------
/proc/check_w4_filter_parallel_effects()
    var/client/C = nt_client
    var/icon/core_ico = nt_icon_box(11, 11, 22, 22, "#ffffff")

    // Static reference on tile (2,3) [33..64, 65..96]: red rays + offset blue drop_shadow (separable colors)
    var/obj/nt_w4_fixture/ref = new()
    ref.icon = core_ico
    ref.plane = 50
    ref.screen_loc = "2,3"
    ref.filters += filter(type = "rays", size = 14, color = "#ff0000", density = 32, threshold = 0, factor = 2)
    ref.filters += filter(type = "drop_shadow", size = 3, x = 6, y = -6, color = "#0000ff", offset = 0)

    // Subject on tile (4,3) [97..128, 65..96]: animate rays + drop_shadow in parallel (order 1: rays then shadow)
    var/obj/nt_w4_fixture/subj = new()
    subj.icon = core_ico
    subj.plane = 50
    subj.screen_loc = "4,3"
    subj.filters += filter(type = "rays", size = 1, color = "#ff0000", density = 32, threshold = 0, factor = 2)
    subj.filters += filter(type = "drop_shadow", size = 0, x = 0, y = 0, color = "#0000ff", offset = 0)

    C.screen += list(ref, subj)
    var/f_rays = subj.filters[1]
    var/f_glow = subj.filters[2]
    animate(f_rays, size = 14, color = "#ff0000", time = 3, loop = 1, flags = ANIMATION_PARALLEL)
    animate(f_glow, size = 3, x = 6, y = -6, color = "#0000ff", time = 3, loop = 1, flags = ANIMATION_PARALLEL)
    sleep(8)

    var/icon/I1 = nt_w4_capture(C, "2972922_order1", "parallel rays + drop_shadow match static endpoint")
    var/o1_ref_core = nt_region_solid(I1, 43, 75, 12, 12, "#ffffff", null)
    var/o1_subj_core = nt_region_solid(I1, 107, 75, 12, 12, "#ffffff", null)
    // Distinguish red rays (red_dom excludes white core and blue shadow) from blue drop_shadow (blue_dom excludes white core and red rays)
    var/o1_ref_rays = nt_w4_count_pixels(I1, 33, 65, 32, 32, "red_dom")
    var/o1_ref_shad = nt_w4_count_pixels(I1, 33, 65, 32, 32, "blue_dom")
    var/o1_subj_rays = nt_w4_count_pixels(I1, 97, 65, 32, 32, "red_dom")
    var/o1_subj_shad = nt_w4_count_pixels(I1, 97, 65, 32, 32, "blue_dom")
    var/list/d1 = list()
    var/order1_match = nt_strips_match_tol(I1, 33, 65, 97, 65, 32, 32, 12, d1)
    if(!o1_ref_core)
        nt_save_render_failure(C, "2972922_o1_rcore_fail", "o1_ref_core=0", "order1_ref_white_core", list("cmp_mode" = "solid", "x1" = 43, "y1" = 75, "w" = 12, "h" = 12, "expected_hex" = "#ffffff"))
    if(!o1_subj_core)
        nt_save_render_failure(C, "2972922_o1_score_fail", "o1_subj_core=0", "order1_subj_white_core", list("cmp_mode" = "solid", "x1" = 107, "y1" = 75, "w" = 12, "h" = 12, "expected_hex" = "#ffffff"))
    if(o1_ref_rays <= 5)
        nt_save_render_failure(C, "2972922_o1_rrays_fail", "ref_rays=[o1_ref_rays]", "order1_ref_red_rays_present", list("cmp_mode" = "rgb_band", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "r_lo" = 50, "r_hi" = 255, "g_lo" = 0, "g_hi" = 120, "b_lo" = 0, "b_hi" = 60))
    if(o1_subj_rays <= 5)
        nt_save_render_failure(C, "2972922_o1_srays_fail", "subj_rays=[o1_subj_rays]", "order1_subj_red_rays_present", list("cmp_mode" = "rgb_band", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "r_lo" = 50, "r_hi" = 255, "g_lo" = 0, "g_hi" = 120, "b_lo" = 0, "b_hi" = 60))
    if(o1_ref_shad <= 5)
        nt_save_render_failure(C, "2972922_o1_rshad_fail", "ref_shad=[o1_ref_shad]", "order1_ref_blue_shadow_present", list("cmp_mode" = "rgb_band", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "r_lo" = 0, "r_hi" = 60, "g_lo" = 0, "g_hi" = 120, "b_lo" = 50, "b_hi" = 255))
    if(o1_subj_shad <= 5)
        nt_save_render_failure(C, "2972922_o1_sshad_fail", "subj_shad=[o1_subj_shad]", "order1_subj_blue_shadow_present", list("cmp_mode" = "rgb_band", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "r_lo" = 0, "r_hi" = 60, "g_lo" = 0, "g_hi" = 120, "b_lo" = 50, "b_hi" = 255))
    if(!order1_match)
        nt_save_render_failure(C, "2972922_o1_match_fail", d1["summary"], "order1_matches_static_ref", list("cmp_mode" = "strip_tol", "x1" = 33, "y1" = 65, "x2" = 97, "y2" = 65, "w" = 32, "h" = 32, "tol" = 12))

    // Reverse parallel start order (order 2: drop_shadow first, then rays)
    subj.filters = null
    subj.filters += filter(type = "rays", size = 1, color = "#ff0000", density = 32, threshold = 0, factor = 2)
    subj.filters += filter(type = "drop_shadow", size = 0, x = 0, y = 0, color = "#0000ff", offset = 0)
    f_rays = subj.filters[1]
    f_glow = subj.filters[2]
    animate(f_glow, size = 3, x = 6, y = -6, color = "#0000ff", time = 3, loop = 1, flags = ANIMATION_PARALLEL)
    animate(f_rays, size = 14, color = "#ff0000", time = 3, loop = 1, flags = ANIMATION_PARALLEL)
    sleep(8)

    var/icon/I2 = nt_w4_capture(C, "2972922_order2", "reverse-order parallel filters match static endpoint")
    var/o2_ref_core = nt_region_solid(I2, 43, 75, 12, 12, "#ffffff", null)
    var/o2_subj_core = nt_region_solid(I2, 107, 75, 12, 12, "#ffffff", null)
    var/o2_subj_rays = nt_w4_count_pixels(I2, 97, 65, 32, 32, "red_dom")
    var/o2_subj_shad = nt_w4_count_pixels(I2, 97, 65, 32, 32, "blue_dom")
    var/list/d2 = list()
    var/order2_match = nt_strips_match_tol(I2, 33, 65, 97, 65, 32, 32, 12, d2)
    if(!o2_ref_core)
        nt_save_render_failure(C, "2972922_o2_rcore_fail", "o2_ref_core=0", "order2_ref_white_core", list("cmp_mode" = "solid", "x1" = 43, "y1" = 75, "w" = 12, "h" = 12, "expected_hex" = "#ffffff"))
    if(!o2_subj_core)
        nt_save_render_failure(C, "2972922_o2_score_fail", "o2_subj_core=0", "order2_subj_white_core", list("cmp_mode" = "solid", "x1" = 107, "y1" = 75, "w" = 12, "h" = 12, "expected_hex" = "#ffffff"))
    if(o2_subj_rays <= 5)
        nt_save_render_failure(C, "2972922_o2_rays_fail", "subj_rays=[o2_subj_rays]", "order2_red_rays_present", list("cmp_mode" = "rgb_band", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "r_lo" = 50, "r_hi" = 255, "g_lo" = 0, "g_hi" = 120, "b_lo" = 0, "b_hi" = 60))
    if(o2_subj_shad <= 5)
        nt_save_render_failure(C, "2972922_o2_shad_fail", "subj_shad=[o2_subj_shad]", "order2_blue_shadow_present", list("cmp_mode" = "rgb_band", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "r_lo" = 0, "r_hi" = 60, "g_lo" = 0, "g_hi" = 120, "b_lo" = 50, "b_hi" = 255))
    if(!order2_match)
        nt_save_render_failure(C, "2972922_o2_match_fail", d2["summary"], "order2_matches_static_ref", list("cmp_mode" = "strip_tol", "x1" = 33, "y1" = 65, "x2" = 97, "y2" = 65, "w" = 32, "h" = 32, "tol" = 12))

    CHECK_EQ(o1_ref_core, 1)
    CHECK_EQ(o1_subj_core, 1)
    CHECK_EQ(o1_ref_rays > 5, 1)
    CHECK_EQ(o1_ref_shad > 5, 1)
    CHECK_EQ(o1_subj_rays > 5, 1)
    CHECK_EQ(o1_subj_shad > 5, 1)
    CHECK_EQ(order1_match, 1)
    CHECK_EQ(o2_ref_core, 1)
    CHECK_EQ(o2_subj_core, 1)
    CHECK_EQ(o2_subj_rays > 5, 1)
    CHECK_EQ(o2_subj_shad > 5, 1)
    CHECK_EQ(order2_match, 1)
    nt_w4_cleanup(C)

// ---------------------------------------------------------------------------
// 2960707 (516.1651 -> 516.1652): Changing client.color and verbs passively redraws map
// ---------------------------------------------------------------------------
/proc/check_w4_client_color_passive_redraw()
    var/client/C = nt_client

    // World map markers on (10,11,1) -> (2,3) [33,65] and (12,11,1) -> (4,3) [97,65]
    var/obj/nt_w4_fixture/m_left = new(locate(10, 11, 1))
    m_left.icon = nt_icon_solid("#ffffff")

    var/obj/nt_w4_fixture/m_right = new(locate(12, 11, 1))
    m_right.icon = nt_icon_solid("#0000ff")

    var/icon/I1 = nt_w4_capture(C, "2960707_base", "untinted white and blue world markers")
    var/b_left = nt_region_solid(I1, 33, 65, 32, 32, "#ffffff", null)
    var/b_right = nt_region_solid(I1, 97, 65, 32, 32, "#0000ff", null)
    if(!b_left)
        nt_save_render_failure(C, "2960707_base_l_fail", "b_left=0", "base_left_white", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ffffff"))
    if(!b_right)
        nt_save_render_failure(C, "2960707_base_r_fail", "b_right=0", "base_right_blue", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#0000ff"))

    // Mutate client.color and client.verbs without moving mob/camera, then update right marker to white.
    // Capture via same-phase helper (unchanged swatches, independent ack, fatal on capture/ack/geometry errors).
    C.color = "#ff8080"
    C.verbs += /proc/nt_w4_dummy_verb
    m_right.icon = nt_icon_solid("#ffffff")

    var/icon/I2 = nt_w4_capture_same_phase(C, "2960707_passive", "passive redraw after client.color and verbs mutation")
    var/list/t_l = list()
    var/list/t_r = list()
    var/tint_left = nt_w4_pixel_in_band(I2, 48, 80, 245, 255, 120, 136, 120, 136, t_l)
    var/tint_right = nt_w4_pixel_in_band(I2, 112, 80, 245, 255, 120, 136, 120, 136, t_r)
    if(!tint_left)
        nt_save_render_failure(C, "2960707_tint_l_fail", t_l["summary"], "left_tinted_ff8080", list("cmp_mode" = "rgb_band", "x1" = 48, "y1" = 80, "w" = 1, "h" = 1, "r_lo" = 245, "r_hi" = 255, "g_lo" = 120, "g_hi" = 136, "b_lo" = 120, "b_hi" = 136))
    if(!tint_right)
        nt_save_render_failure(C, "2960707_tint_r_fail", t_r["summary"], "right_updated_and_tinted_ff8080", list("cmp_mode" = "rgb_band", "x1" = 112, "y1" = 80, "w" = 1, "h" = 1, "r_lo" = 245, "r_hi" = 255, "g_lo" = 120, "g_hi" = 136, "b_lo" = 120, "b_hi" = 136))

    // Move mob with tint and verb still intact to verify pending changes become visible (recovery check)
    if(C.mob)
        C.mob.loc = locate(11, 12, 1)
        sleep(world.tick_lag)
        C.mob.loc = locate(11, 11, 1)
    var/icon/I3 = nt_w4_capture(C, "2960707_recovery", "moving mob displays pending tint and marker icon")
    var/list/r_l = list()
    var/list/r_r = list()
    var/recov_left = nt_w4_pixel_in_band(I3, 48, 80, 245, 255, 120, 136, 120, 136, r_l)
    var/recov_right = nt_w4_pixel_in_band(I3, 112, 80, 245, 255, 120, 136, 120, 136, r_r)
    if(!recov_left)
        nt_save_render_failure(C, "2960707_recov_l_fail", r_l["summary"], "recovery_left_tinted_ff8080", list("cmp_mode" = "rgb_band", "x1" = 48, "y1" = 80, "w" = 1, "h" = 1, "r_lo" = 245, "r_hi" = 255, "g_lo" = 120, "g_hi" = 136, "b_lo" = 120, "b_hi" = 136))
    if(!recov_right)
        nt_save_render_failure(C, "2960707_recov_r_fail", r_r["summary"], "recovery_right_tinted_ff8080", list("cmp_mode" = "rgb_band", "x1" = 112, "y1" = 80, "w" = 1, "h" = 1, "r_lo" = 245, "r_hi" = 255, "g_lo" = 120, "g_hi" = 136, "b_lo" = 120, "b_hi" = 136))

    // Restore client.color and verbs passively, update right marker to green
    C.color = null
    C.verbs -= /proc/nt_w4_dummy_verb
    m_right.icon = nt_icon_solid("#00ff00")

    var/icon/I4 = nt_w4_capture_same_phase(C, "2960707_restored", "passive map redraw after clearing client.color")
    var/rest_left = nt_region_solid(I4, 33, 65, 32, 32, "#ffffff", null)
    var/rest_right = nt_region_solid(I4, 97, 65, 32, 32, "#00ff00", null)
    if(!rest_left)
        nt_save_render_failure(C, "2960707_rest_l_fail", "rest_left=0", "restored_left_white", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ffffff"))
    if(!rest_right)
        nt_save_render_failure(C, "2960707_rest_r_fail", "rest_right=0", "restored_right_green", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))

    CHECK_EQ(b_left, 1)
    CHECK_EQ(b_right, 1)
    CHECK_EQ(tint_left, 1)
    CHECK_EQ(tint_right, 1)
    CHECK_EQ(recov_left, 1)
    CHECK_EQ(recov_right, 1)
    CHECK_EQ(rest_left, 1)
    CHECK_EQ(rest_right, 1)
    nt_w4_cleanup(C)

// ---------------------------------------------------------------------------
// 2956485 (515.1647 -> 516.1648): render_source anchors to lower-left of replaced icon
// ---------------------------------------------------------------------------
/proc/check_w4_target_origin()
    var/client/C = nt_client

    // 16x16 red icon for both hidden render_target and direct lower-left reference
    var/icon/ico16 = nt_w4_icon_box_sized(16, 16, 1, 1, 16, 16, "#ff0000")

    // Direct 16x16 red reference on tile (2,3) [33..64, 65..96] -> red at (33..48, 65..80)
    var/obj/nt_w4_fixture/ref = new()
    ref.icon = ico16
    ref.plane = 50
    ref.screen_loc = "2,3"

    // Hidden 16x16 render_target
    var/obj/nt_w4_fixture/src_rt = new()
    src_rt.icon = ico16
    src_rt.plane = 50
    src_rt.screen_loc = "1,2"
    src_rt.render_target = "*w4_orig16"

    // Consumer on tile (4,3) [97..128, 65..96] with a 32x32 green base icon replaced by 16x16 render_source
    var/obj/nt_w4_fixture/cons = new()
    cons.icon = nt_icon_solid("#00ff00")
    cons.plane = 50
    cons.screen_loc = "4,3"
    cons.render_source = "*w4_orig16"

    C.screen += list(ref, src_rt, cons)
    var/icon/I1 = nt_w4_capture(C, "2956485_origin", "16x16 render_source replaces 32x32 icon anchored at lower-left")

    var/ref_ll_red = nt_region_solid(I1, 33, 65, 16, 16, "#ff0000", null)
    var/list/d_ll = list()
    var/cons_ll_red = nt_region_solid(I1, 97, 65, 16, 16, "#ff0000", d_ll)
    var/cons_ur_black = nt_region_solid(I1, 113, 81, 16, 16, "#000000", null)
    var/list/d_eq = list()
    var/origin_matches_ref = nt_regions_match(I1, 33, 65, 97, 65, 32, 32, d_eq)
    if(!ref_ll_red)
        nt_save_render_failure(C, "2956485_ref_fail", "ref_ll_red=0", "ref_lower_left_red", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 16, "h" = 16, "expected_hex" = "#ff0000"))
    if(!cons_ll_red)
        nt_save_render_failure(C, "2956485_ll_fail", d_ll["summary"], "cons_lower_left_red", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 16, "h" = 16, "expected_hex" = "#ff0000"))
    if(!cons_ur_black)
        nt_save_render_failure(C, "2956485_ur_fail", "cons_ur_black=0", "cons_upper_right_black", list("cmp_mode" = "solid", "x1" = 113, "y1" = 81, "w" = 16, "h" = 16, "expected_hex" = "#000000"))
    if(!origin_matches_ref)
        nt_save_render_failure(C, "2956485_origin_fail", d_eq["summary"], "render_source_lower_left_origin", list("cmp_mode" = "regions_match", "x1" = 33, "y1" = 65, "x2" = 97, "y2" = 65, "w" = 32, "h" = 32))

    // Negative control: clearing render_source restores the 32x32 green base icon
    cons.render_source = null
    var/icon/I2 = nt_w4_capture(C, "2956485_cleared", "clearing render_source restores green 32x32 base icon")
    var/base_restored = nt_region_solid(I2, 97, 65, 32, 32, "#00ff00", null)
    if(!base_restored)
        nt_save_render_failure(C, "2956485_clear_fail", "base_restored=0", "green_base_restored", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))

    CHECK_EQ(ref_ll_red, 1)
    CHECK_EQ(cons_ll_red, 1)
    CHECK_EQ(cons_ur_black, 1)
    CHECK_EQ(origin_matches_ref, 1)
    CHECK_EQ(base_restored, 1)
    nt_w4_cleanup(C)

// ---------------------------------------------------------------------------
// 2946130 (515.1643 -> 515.1644): MASK_SWAP alpha filter alignment in vis_contents relay stack
// ---------------------------------------------------------------------------
/proc/check_w4_filter_mask_swap()
    var/client/C = nt_client

    // Mask shape: centered 12x20 white box (11..22, 7..26); bar fill: red 24x20 box (5..28, 7..26)
    var/icon/mask_ico = nt_icon_box(11, 7, 22, 26, "#ffffff")
    var/icon/bar_ico = nt_icon_box(5, 7, 28, 26, "#ff0000")

    // Direct reference on tile (2,3) [33..64, 65..96]: exact red 12x20 box at (43..54, 71..90)
    var/obj/nt_w4_fixture/ref = new()
    ref.icon = nt_icon_box(11, 7, 22, 26, "#ff0000")
    ref.plane = 50
    ref.screen_loc = "2,3"

    // Exact 2946130 vis stack on tile (4,3) [97..128, 65..96]
    var/obj/nt_w4_fixture/base = new()
    base.plane = 50
    base.screen_loc = "4,3"

    var/obj/nt_w4_fixture/relay = new()
    relay.vis_flags = VIS_INHERIT_PLANE
    relay.appearance_flags = KEEP_TOGETHER | RESET_TRANSFORM | PIXEL_SCALE
    relay.render_target = "*w4_mswap_relay"

    var/obj/nt_w4_fixture/bar = new()
    bar.icon = bar_ico
    bar.vis_flags = VIS_INHERIT_PLANE
    relay.vis_contents += bar

    var/obj/nt_w4_fixture/mask = new()
    mask.icon = mask_ico
    mask.vis_flags = VIS_INHERIT_PLANE
    mask.filters = filter(type = "alpha", render_source = "*w4_mswap_relay", flags = MASK_SWAP)

    base.vis_contents += list(relay, mask)
    C.screen += list(ref, base)

    // Animate bar within 5..28 (always covering mask 11..22) so mask position must stay stationary
    animate(bar, pixel_x = -2, time = 4, loop = -1)
    animate(pixel_x = 2, time = 4)

    var/icon/I1 = nt_w4_capture(C, "2946130_mswap", "MASK_SWAP alpha stack aligns pixel-for-pixel with reference")
    var/ref_ok = nt_region_solid(I1, 43, 71, 12, 20, "#ff0000", null)
    var/list/d_eq = list()
    var/mswap_matches_ref = nt_regions_match(I1, 33, 65, 97, 65, 32, 32, d_eq)
    var/left_edge_clear = nt_region_solid(I1, 106, 71, 1, 20, "#000000", null)
    var/right_edge_clear = nt_region_solid(I1, 119, 71, 1, 20, "#000000", null)
    if(!ref_ok)
        nt_save_render_failure(C, "2946130_ref_fail", "ref_ok=0", "ref_box_red", list("cmp_mode" = "solid", "x1" = 43, "y1" = 71, "w" = 12, "h" = 20, "expected_hex" = "#ff0000"))
    if(!left_edge_clear)
        nt_save_render_failure(C, "2946130_le_fail", "left_edge_clear=0", "left_column_black", list("cmp_mode" = "solid", "x1" = 106, "y1" = 71, "w" = 1, "h" = 20, "expected_hex" = "#000000"))
    if(!right_edge_clear)
        nt_save_render_failure(C, "2946130_re_fail", "right_edge_clear=0", "right_column_black", list("cmp_mode" = "solid", "x1" = 119, "y1" = 71, "w" = 1, "h" = 20, "expected_hex" = "#000000"))
    if(!mswap_matches_ref)
        nt_save_render_failure(C, "2946130_fail", d_eq["summary"], "mask_swap_matches_reference", list("cmp_mode" = "regions_match", "x1" = 33, "y1" = 65, "x2" = 97, "y2" = 65, "w" = 32, "h" = 32))

    CHECK_EQ(ref_ok, 1)
    CHECK_EQ(mswap_matches_ref, 1)
    CHECK_EQ(left_edge_clear, 1)
    CHECK_EQ(right_edge_clear, 1)
    nt_w4_cleanup(C)

// ---------------------------------------------------------------------------
// 2937004 (preventive): Signed negative-Y displacement map matches pre-shifted peer with intact edges
// ---------------------------------------------------------------------------
/proc/check_w4_filter_displace_signed()
    var/client/C = nt_client

    // 32x32 vertical split icon: bottom 16px red (y=1..16), top 16px blue (y=17..32)
    var/icon/split_ico = nt_w4_icon_split_v("#ff0000", "#0000ff")
    // Base displacement map: neutral #808080 everywhere except +Y push (#80ff80) in top 8 rows (y=25..32)
    var/icon/disp_map = nt_icon_solid("#808080")
    disp_map.DrawBox("#80ff80", 1, 25, 32, 32)
    // Pre-shifted displacement map matching y=-8: +Y push (#80ff80) at y=17..24
    var/icon/disp_shifted = nt_icon_solid("#808080")
    disp_shifted.DrawBox("#80ff80", 1, 17, 32, 24)

    // Pre-shifted peer on tile (1,3) [1..32, 65..96] with y = 0
    var/obj/nt_w4_fixture/ref_shf = new()
    ref_shf.icon = split_ico
    ref_shf.plane = 50
    ref_shf.screen_loc = "1,3"
    ref_shf.filters = filter(type = "displace", size = 6, x = 0, y = 0, icon = disp_shifted)

    // Unshifted control on tile (3,3) [65..96, 65..96] with y = 0
    var/obj/nt_w4_fixture/ctrl = new()
    ctrl.icon = split_ico
    ctrl.plane = 50
    ctrl.screen_loc = "3,3"
    ctrl.filters = filter(type = "displace", size = 6, x = 0, y = 0, icon = disp_map)

    // Negative-Y shifted subject on tile (5,3) [129..160, 65..96] (y = -8 shifts disp_map down by 8px)
    var/obj/nt_w4_fixture/subj = new()
    subj.icon = split_ico
    subj.plane = 50
    subj.screen_loc = "5,3"
    subj.filters = filter(type = "displace", size = 6, x = 0, y = -8, icon = disp_map)

    C.screen += list(ref_shf, ctrl, subj)
    var/icon/I = nt_w4_capture(C, "2937004_disp", "negative-Y displacement filter matches pre-shifted peer with intact edges")

    // Control at y=0 has neutral displacement across the seam (y=81..84 stays solid blue, y=65..72 stays solid red)
    var/ctrl_bot_red = nt_region_solid(I, 65, 65, 32, 8, "#ff0000", null)
    var/ctrl_mid_blue = nt_region_solid(I, 65, 81, 32, 4, "#0000ff", null)
    // Subject at y=-8 shifts the +Y displacement zone into y=81..88 (screen y=81..84 pulls red from 6px lower -> red!),
    // while keeping intact bottom red edge (y=65..72) and top blue band (y=89..95), matching pre-shifted peer (1,3).
    var/subj_disp_red = nt_region_solid(I, 129, 81, 32, 4, "#ff0000", null)
    var/subj_bot_red = nt_region_solid(I, 129, 65, 32, 8, "#ff0000", null)
    var/subj_top_blue = nt_region_solid(I, 129, 89, 32, 6, "#0000ff", null)
    var/list/d_eq = list()
    var/subj_matches_peer = nt_strips_match_tol(I, 1, 65, 129, 65, 32, 32, 6, d_eq)
    if(!ctrl_bot_red)
        nt_save_render_failure(C, "2937004_cbot_fail", "ctrl_bot_red=0", "ctrl_bottom_red", list("cmp_mode" = "solid", "x1" = 65, "y1" = 65, "w" = 32, "h" = 8, "expected_hex" = "#ff0000"))
    if(!ctrl_mid_blue)
        nt_save_render_failure(C, "2937004_cmid_fail", "ctrl_mid_blue=0", "ctrl_mid_seam_blue", list("cmp_mode" = "solid", "x1" = 65, "y1" = 81, "w" = 32, "h" = 4, "expected_hex" = "#0000ff"))
    if(!subj_disp_red)
        nt_save_render_failure(C, "2937004_sdisp_fail", "subj_disp_red=0", "subj_displaced_strip_red", list("cmp_mode" = "solid", "x1" = 129, "y1" = 81, "w" = 32, "h" = 4, "expected_hex" = "#ff0000"))
    if(!subj_bot_red)
        nt_save_render_failure(C, "2937004_sbot_fail", "subj_bot_red=0", "subj_bottom_edge_red", list("cmp_mode" = "solid", "x1" = 129, "y1" = 65, "w" = 32, "h" = 8, "expected_hex" = "#ff0000"))
    if(!subj_top_blue)
        nt_save_render_failure(C, "2937004_stop_fail", "subj_top_blue=0", "subj_top_edge_blue", list("cmp_mode" = "solid", "x1" = 129, "y1" = 89, "w" = 32, "h" = 6, "expected_hex" = "#0000ff"))
    if(!subj_matches_peer)
        nt_save_render_failure(C, "2937004_peer_fail", d_eq["summary"], "subj_matches_preshifted_peer", list("cmp_mode" = "strip_tol", "x1" = 1, "y1" = 65, "x2" = 129, "y2" = 65, "w" = 32, "h" = 32, "tol" = 6))

    CHECK_EQ(ctrl_bot_red, 1)
    CHECK_EQ(ctrl_mid_blue, 1)
    CHECK_EQ(subj_disp_red, 1)
    CHECK_EQ(subj_bot_red, 1)
    CHECK_EQ(subj_top_blue, 1)
    CHECK_EQ(subj_matches_peer, 1)
    nt_w4_cleanup(C)

// ---------------------------------------------------------------------------
// 2903789 (H 515.1622): Self-referencing layer filter on render_target stays stable
// ---------------------------------------------------------------------------
/proc/check_w4_target_self_layer()
    var/client/C = nt_client

    var/obj/nt_w4_fixture/self_obj = new()
    self_obj.plane = 50
    self_obj.screen_loc = "2,3"
    self_obj.appearance_flags = PIXEL_SCALE
    self_obj.render_target = "*w4_self_blackness"
    self_obj.filters = filter(type = "layer", render_source = "*w4_self_blackness")

    var/obj/nt_w4_fixture/sent = new()
    sent.icon = nt_icon_solid("#0000ff")
    sent.plane = 50
    sent.screen_loc = "4,3"

    C.screen += list(self_obj, sent)
    var/icon/I1 = nt_w4_capture(C, "2903789_self_1", "self-referencing render_target filter keeps client responsive")
    var/sent_blue = nt_region_solid(I1, 97, 65, 32, 32, "#0000ff", null)
    var/mid_empty = nt_region_solid(I1, 65, 65, 32, 32, "#000000", null)
    if(!sent_blue)
        nt_save_render_failure(C, "2903789_sent_fail", "sent_blue=0", "sentinel_blue", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#0000ff"))
    if(!mid_empty)
        nt_save_render_failure(C, "2903789_mid_fail", "mid_empty=0", "mid_slot_black", list("cmp_mode" = "solid", "x1" = 65, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#000000"))

    // Add a follow-up green marker on (3,3) [65,65] to confirm continued rendering
    var/obj/nt_w4_fixture/after = new()
    after.icon = nt_icon_solid("#00ff00")
    after.plane = 50
    after.screen_loc = "3,3"
    C.screen += after
    var/icon/I2 = nt_w4_capture(C, "2903789_self_2", "follow-up green marker renders cleanly")
    var/after_green = nt_region_solid(I2, 65, 65, 32, 32, "#00ff00", null)
    if(!after_green)
        nt_save_render_failure(C, "2903789_step2_fail", "after_green=0", "followup_green", list("cmp_mode" = "solid", "x1" = 65, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))

    CHECK_EQ(sent_blue, 1)
    CHECK_EQ(mid_empty, 1)
    CHECK_EQ(after_green, 1)
    nt_w4_cleanup(C)

// ---------------------------------------------------------------------------
// 2889339 (H 515.1615) & 2652350 (H 514.1544): Plane master as alpha mask, MASK_INVERSE, and non-plane-master positioning
// ---------------------------------------------------------------------------
/proc/check_w4_filter_plane_mask()
    var/client/C = nt_client

    // Mask plane master (plane 30) rendered into hidden *w4_pm_mask
    var/obj/nt_w4_fixture/pm_mask = new()
    pm_mask.plane = 30
    pm_mask.appearance_flags = PLANE_MASTER
    pm_mask.render_target = "*w4_pm_mask"
    pm_mask.screen_loc = "1,1"

    // White mask tile on plane 30 at world (11,11,1) -> viewport (3,3) [65,65]
    var/obj/nt_w4_fixture/mask_tile = new(locate(11, 11, 1))
    mask_tile.icon = nt_icon_solid("#ffffff")
    mask_tile.plane = 30

    // Target plane master (plane 20) with two red objects at (3,3) [65,65] and (4,3) [97,65]
    var/obj/nt_w4_fixture/pm_tgt = new()
    pm_tgt.plane = 20
    pm_tgt.appearance_flags = PLANE_MASTER
    pm_tgt.screen_loc = "1,1"
    pm_tgt.filters = filter(type = "alpha", render_source = "*w4_pm_mask")

    var/obj/nt_w4_fixture/red_a = new(locate(11, 11, 1))
    red_a.icon = nt_icon_solid("#ff0000")
    red_a.plane = 20

    var/obj/nt_w4_fixture/red_b = new(locate(12, 11, 1))
    red_b.icon = nt_icon_solid("#ff0000")
    red_b.plane = 20

    C.screen += list(pm_mask, pm_tgt)

    // 1. Normal alpha mask: (3,3) visible red, (4,3) masked out black
    var/icon/I1 = nt_w4_capture(C, "2889339_mask_normal", "plane master alpha mask reveals (3,3) and hides (4,3)")
    var/norm_a_red = nt_region_solid(I1, 65, 65, 32, 32, "#ff0000", null)
    var/norm_b_blk = nt_region_solid(I1, 97, 65, 32, 32, "#000000", null)
    if(!norm_a_red)
        nt_save_render_failure(C, "2889339_norm_a_fail", "norm_a_red=0", "normal_mask_a_red", list("cmp_mode" = "solid", "x1" = 65, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
    if(!norm_b_blk)
        nt_save_render_failure(C, "2889339_norm_b_fail", "norm_b_blk=0", "normal_mask_b_black", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#000000"))

    // 2. MASK_INVERSE (2652350): (3,3) masked out black, (4,3) visible red
    pm_tgt.filters = filter(type = "alpha", render_source = "*w4_pm_mask", flags = MASK_INVERSE)
    var/icon/I2 = nt_w4_capture(C, "2652350_mask_inverse", "MASK_INVERSE hides (3,3) and reveals (4,3)")
    var/inv_a_blk = nt_region_solid(I2, 65, 65, 32, 32, "#000000", null)
    var/inv_b_red = nt_region_solid(I2, 97, 65, 32, 32, "#ff0000", null)
    if(!inv_a_blk)
        nt_save_render_failure(C, "2652350_inv_a_fail", "inv_a_blk=0", "inverse_mask_a_black", list("cmp_mode" = "solid", "x1" = 65, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#000000"))
    if(!inv_b_red)
        nt_save_render_failure(C, "2652350_inv_b_fail", "inv_b_red=0", "inverse_mask_b_red", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))

    // 3. Negative control: removing mask filter reveals both red tiles
    pm_tgt.filters = null
    var/icon/I3 = nt_w4_capture(C, "2889339_unmasked", "removing mask reveals both tiles")
    var/unmask_a = nt_region_solid(I3, 65, 65, 32, 32, "#ff0000", null)
    var/unmask_b = nt_region_solid(I3, 97, 65, 32, 32, "#ff0000", null)
    if(!unmask_a)
        nt_save_render_failure(C, "2889339_unmask_a_fail", "unmask_a=0", "unmasked_a_red", list("cmp_mode" = "solid", "x1" = 65, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
    if(!unmask_b)
        nt_save_render_failure(C, "2889339_unmask_b_fail", "unmask_b=0", "unmasked_b_red", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))

    // 4. 2889339 non-plane-master screen consumer with off-center plane-master alpha mask:
    // Spawn a fresh mask tile at off-center world (12,10,1) -> viewport (4,2) [97..128, 33..64] (no glide) and mask a 160x160 non-PLANE_MASTER HUD object at (1,1)
    C.screen -= pm_tgt
    del(red_a)
    del(red_b)
    del(mask_tile)
    var/obj/nt_w4_fixture/mask_off = new(locate(12, 10, 1))
    mask_off.icon = nt_icon_solid("#ffffff")
    mask_off.plane = 30

    var/icon/vp_green = nt_w4_icon_box_sized(160, 160, 1, 1, 160, 160, "#00ff00")
    vp_green.DrawBox(null, 1, 151, 10, 160)
    vp_green.DrawBox(null, 151, 1, 160, 10)
    var/obj/nt_w4_fixture/hud_cons = new()
    hud_cons.icon = vp_green
    hud_cons.plane = 50
    hud_cons.screen_loc = "1,1"
    hud_cons.filters = filter(type = "alpha", render_source = "*w4_pm_mask")
    C.screen += hud_cons

    var/icon/I4 = nt_w4_capture(C, "2889339_nonpm", "non-plane-master screen consumer respects off-center plane-master alpha mask")
    // Intended position (4,2) [97,33] must be green; erroneous top-left corners [1,97] and [12,129] must stay black
    var/nonpm_pos_ok = nt_region_solid(I4, 97, 33, 32, 32, "#00ff00", null)
    var/nonpm_tl_clear = nt_region_solid(I4, 1, 97, 32, 32, "#000000", null)
    var/nonpm_vp_tl_clear = nt_region_solid(I4, 12, 129, 20, 20, "#000000", null)
    if(!nonpm_pos_ok)
        nt_save_render_failure(C, "2889339_nonpm_pos_fail", "nonpm_pos_ok=0", "nonpm_offcenter_mask_green", list("cmp_mode" = "solid", "x1" = 97, "y1" = 33, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))
    if(!nonpm_tl_clear)
        nt_save_render_failure(C, "2889339_nonpm_tl_fail", "nonpm_tl_clear=0", "nonpm_erroneous_topleft_black", list("cmp_mode" = "solid", "x1" = 1, "y1" = 97, "w" = 32, "h" = 32, "expected_hex" = "#000000"))
    if(!nonpm_vp_tl_clear)
        nt_save_render_failure(C, "2889339_nonpm_vptl_fail", "nonpm_vp_tl_clear=0", "nonpm_viewport_topleft_black", list("cmp_mode" = "solid", "x1" = 12, "y1" = 129, "w" = 20, "h" = 20, "expected_hex" = "#000000"))

    CHECK_EQ(norm_a_red, 1)
    CHECK_EQ(norm_b_blk, 1)
    CHECK_EQ(inv_a_blk, 1)
    CHECK_EQ(inv_b_red, 1)
    CHECK_EQ(unmask_a, 1)
    CHECK_EQ(unmask_b, 1)
    CHECK_EQ(nonpm_pos_ok, 1)
    CHECK_EQ(nonpm_tl_clear, 1)
    CHECK_EQ(nonpm_vp_tl_clear, 1)
    nt_w4_cleanup(C)

// ---------------------------------------------------------------------------
// 2865175 (H 515.1604): Parallel transform + color matrix animation transitions through midpoint, not jumping to final color
// ---------------------------------------------------------------------------
/proc/check_w4_color_parallel_matrix()
    var/client/C = nt_client
    var/icon/box_ico = nt_icon_box(9, 9, 24, 24, "#ff0000")
    var/list/rg_swap = list(0,1,0,0, 1,0,0,0, 0,0,1,0, 0,0,0,1, 0,0,0,0)

    // Matrix-only peer on tile (1,3) [1..32, 65..112]: animates color matrix alone (no parallel transform)
    var/obj/nt_w4_fixture/peer = new()
    peer.icon = box_ico
    peer.plane = 50
    peer.screen_loc = "1,3"

    // Subject on tile (3,3) [65..96, 65..112]: parallel transform (+16y) + color matrix animation
    var/obj/nt_w4_fixture/subj = new()
    subj.icon = box_ico
    subj.plane = 50
    subj.screen_loc = "3,3"

    // Static endpoint reference on tile (5,3) [129..160, 65..112]: final translated +16y and R->G swapped (#00ff00)
    var/obj/nt_w4_fixture/ref_end = new()
    ref_end.icon = box_ico
    ref_end.plane = 50
    ref_end.screen_loc = "5,3"
    ref_end.transform = matrix(0, 16, MATRIX_TRANSLATE)
    ref_end.color = rg_swap

    C.screen += list(peer, subj, ref_end)
    var/icon/I0 = nt_w4_capture(C, "2865175_init", "peer and subject start solid red")
    var/init_peer = nt_region_solid(I0, 9, 73, 16, 16, "#ff0000", null)
    var/init_subj = nt_region_solid(I0, 73, 73, 16, 16, "#ff0000", null)
    if(!init_peer)
        nt_save_render_failure(C, "2865175_init_p_fail", "init_peer=0", "peer_starts_red", list("cmp_mode" = "solid", "x1" = 9, "y1" = 73, "w" = 16, "h" = 16, "expected_hex" = "#ff0000"))
    if(!init_subj)
        nt_save_render_failure(C, "2865175_init_s_fail", "init_subj=0", "subj_starts_red", list("cmp_mode" = "solid", "x1" = 73, "y1" = 73, "w" = 16, "h" = 16, "expected_hex" = "#ff0000"))

    // Start long parallel animations (30 ticks) on subject and matching matrix-only animation on peer
    animate(peer, color = rg_swap, time = 30)
    animate(subj, transform = matrix(0, 16, MATRIX_TRANSLATE), time = 30, flags = ANIMATION_PARALLEL)
    animate(subj, color = rg_swap, time = 30, flags = ANIMATION_PARALLEL)

    // Sample while peer is visibly intermediate (both R and G in 30..225) and verify subject is ALSO intermediate (not jumped to #00ff00)
    var/found_mid = 0
    var/subj_mid_ok = 0
    var/subj_mid_moved = 0
    var/mid_matches_peer = 0
    var/mid_sample_y = 80
    var/mid_detail = "no_mid_frame"
    for(var/step = 1 to 6)
        sleep(3)
        var/list/m = list()
        var/icon/Im = nt_render_capture(C, m)
        if(!Im)
            nt_save_render_failure(C, "2865175_mid_err", "capture_error:[m["error"]]", "mid_capture", null, "")
            CRASH("capture failed for 2865175_mid: [m["error"]]")
        var/list/pc = nt_pixel_rgb(Im.GetPixel(16, 80))
        if(islist(pc) && pc[1] >= 30 && pc[1] <= 225 && pc[2] >= 30 && pc[2] <= 225 && pc[3] <= 20)
            found_mid = 1
            // Find the vertical center of subject's moving box within x=80, y=73..104
            var/min_y = 0
            var/max_y = 0
            for(var/yy = 73 to 104)
                var/list/sc = nt_pixel_rgb(Im.GetPixel(80, yy))
                if(islist(sc) && (sc[1] >= 30 || sc[2] >= 30))
                    if(!min_y)
                        min_y = yy
                    max_y = yy
            if(min_y && max_y)
                mid_sample_y = round((min_y + max_y) / 2)
                subj_mid_moved = (min_y > 73 && max_y < 104)
                var/list/sc_mid = nt_pixel_rgb(Im.GetPixel(80, mid_sample_y))
                if(islist(sc_mid))
                    subj_mid_ok = (sc_mid[1] >= 30 && sc_mid[1] <= 225 && sc_mid[2] >= 30 && sc_mid[2] <= 225 && sc_mid[3] <= 20)
                    mid_matches_peer = (abs(sc_mid[1] - pc[1]) <= 36 && abs(sc_mid[2] - pc[2]) <= 36 && abs(sc_mid[3] - pc[3]) <= 12)
                    mid_detail = "peer=([pc[1]],[pc[2]],[pc[3]]) subj@y[mid_sample_y]=([sc_mid[1]],[sc_mid[2]],[sc_mid[3]]) span=[min_y]..[max_y]"
            break
    if(!found_mid)
        nt_save_render_failure(C, "2865175_peer_mid_fail", "found=0 [mid_detail]", "peer_matrix_intermediate_color", list("cmp_mode" = "rgb_band", "x1" = 16, "y1" = 80, "w" = 1, "h" = 1, "r_lo" = 30, "r_hi" = 225, "g_lo" = 30, "g_hi" = 225, "b_lo" = 0, "b_hi" = 20))
    else if(!subj_mid_ok || !subj_mid_moved || !mid_matches_peer)
        nt_save_render_failure(C, "2865175_mid_fail", "mid_ok=[subj_mid_ok] moved=[subj_mid_moved] eq=[mid_matches_peer] [mid_detail]", "parallel_matrix_intermediate_color", list("cmp_mode" = "rgb_band", "x1" = 80, "y1" = mid_sample_y, "w" = 1, "h" = 1, "r_lo" = 30, "r_hi" = 225, "g_lo" = 30, "g_hi" = 225, "b_lo" = 0, "b_hi" = 20))

    // Wait for animations to finish and verify exact endpoint match against static ref_end
    sleep(30)
    var/icon/I1 = nt_w4_capture(C, "2865175_end", "parallel transform and color matrix finish matching static endpoint")
    var/ref_green = nt_region_solid(I1, 137, 89, 16, 16, "#00ff00", null)
    var/subj_green = nt_region_solid(I1, 73, 89, 16, 16, "#00ff00", null)
    var/orig_black = nt_region_solid(I1, 73, 73, 16, 8, "#000000", null)
    var/list/d_eq = list()
    var/matches_ref = nt_regions_match(I1, 129, 65, 65, 65, 32, 48, d_eq)
    if(!ref_green)
        nt_save_render_failure(C, "2865175_ref_fail", "ref_green=0", "ref_endpoint_green", list("cmp_mode" = "solid", "x1" = 137, "y1" = 89, "w" = 16, "h" = 16, "expected_hex" = "#00ff00"))
    if(!subj_green)
        nt_save_render_failure(C, "2865175_subj_fail", "subj_green=0", "subj_endpoint_green", list("cmp_mode" = "solid", "x1" = 73, "y1" = 89, "w" = 16, "h" = 16, "expected_hex" = "#00ff00"))
    if(!orig_black)
        nt_save_render_failure(C, "2865175_orig_fail", "orig_black=0", "orig_footprint_black", list("cmp_mode" = "solid", "x1" = 73, "y1" = 73, "w" = 16, "h" = 8, "expected_hex" = "#000000"))
    if(!matches_ref)
        nt_save_render_failure(C, "2865175_end_fail", d_eq["summary"], "parallel_matrix_matches_endpoint", list("cmp_mode" = "regions_match", "x1" = 129, "y1" = 65, "x2" = 65, "y2" = 65, "w" = 32, "h" = 48))

    CHECK_EQ(init_peer, 1)
    CHECK_EQ(init_subj, 1)
    CHECK_EQ(found_mid, 1)
    CHECK_EQ(subj_mid_moved, 1)
    CHECK_EQ(subj_mid_ok, 1)
    CHECK_EQ(mid_matches_peer, 1)
    CHECK_EQ(ref_green, 1)
    CHECK_EQ(subj_green, 1)
    CHECK_EQ(orig_black, 1)
    CHECK_EQ(matches_ref, 1)
    nt_w4_cleanup(C)

// ---------------------------------------------------------------------------
// 2829744 (H 515.1593): render_target/layer filter with map-relative screen_loc keywords
// ---------------------------------------------------------------------------
/proc/check_w4_target_edge_keywords()
    var/client/C = nt_client
    var/icon/box_ico = nt_icon_box(9, 9, 24, 24, "#ff0000")

    // Numeric screen_loc peer on (2,3) [33..64, 65..96]
    var/obj/nt_w4_fixture/src_num = new()
    src_num.icon = box_ico
    src_num.plane = 50
    src_num.screen_loc = "1,3"
    src_num.render_target = "*w4_ek_num"

    var/obj/nt_w4_fixture/cons_num = new()
    cons_num.icon = icon('fixtures/blank32.png')
    cons_num.plane = 50
    cons_num.screen_loc = "2,3"
    cons_num.filters = filter(type = "layer", render_source = "*w4_ek_num")

    // Keyword screen_loc subject: LEFT,BOTTOM+2 == "1,3" and LEFT+3,BOTTOM+2 == "4,3" [97..128, 65..96]
    var/obj/nt_w4_fixture/src_kw = new()
    src_kw.icon = box_ico
    src_kw.plane = 50
    src_kw.screen_loc = "LEFT,BOTTOM+2"
    src_kw.render_target = "*w4_ek_kw"

    var/obj/nt_w4_fixture/cons_kw = new()
    cons_kw.icon = icon('fixtures/blank32.png')
    cons_kw.plane = 50
    cons_kw.screen_loc = "LEFT+3,BOTTOM+2"
    cons_kw.filters = filter(type = "layer", render_source = "*w4_ek_kw")

    C.screen += list(src_num, cons_num, src_kw, cons_kw)
    var/icon/I = nt_w4_capture(C, "2829744_edge_kw", "keyword screen_loc render_target aligns with numeric peer")

    var/num_ok = nt_region_solid(I, 41, 73, 16, 16, "#ff0000", null)
    var/kw_ok = nt_region_solid(I, 105, 73, 16, 16, "#ff0000", null)
    var/list/d_eq = list()
    var/kw_matches_num = nt_regions_match(I, 33, 65, 97, 65, 32, 32, d_eq)
    if(!num_ok)
        nt_save_render_failure(C, "2829744_num_fail", "num_ok=0", "numeric_target_red", list("cmp_mode" = "solid", "x1" = 41, "y1" = 73, "w" = 16, "h" = 16, "expected_hex" = "#ff0000"))
    if(!kw_ok)
        nt_save_render_failure(C, "2829744_kw_fail", "kw_ok=0", "keyword_target_red", list("cmp_mode" = "solid", "x1" = 105, "y1" = 73, "w" = 16, "h" = 16, "expected_hex" = "#ff0000"))
    if(!kw_matches_num)
        nt_save_render_failure(C, "2829744_fail", d_eq["summary"], "keyword_target_matches_numeric", list("cmp_mode" = "regions_match", "x1" = 33, "y1" = 65, "x2" = 97, "y2" = 65, "w" = 32, "h" = 32))

    CHECK_EQ(num_ok, 1)
    CHECK_EQ(kw_ok, 1)
    CHECK_EQ(kw_matches_num, 1)
    nt_w4_cleanup(C)

// ---------------------------------------------------------------------------
// 2818419 (H 514.1587): Plane masters with BLEND_MULTIPLY and BLEND_ADD over gray base
// ---------------------------------------------------------------------------
/proc/check_w4_plane_blend()
    var/client/C = nt_client

    // Opaque #808080 base on (10,11,1) -> (2,3) [33,65] and (12,11,1) -> (4,3) [97,65]
    var/obj/nt_w4_fixture/base_l = new(locate(10, 11, 1))
    base_l.icon = nt_icon_solid("#808080")
    base_l.plane = 0

    var/obj/nt_w4_fixture/base_r = new(locate(12, 11, 1))
    base_r.icon = nt_icon_solid("#808080")
    base_r.plane = 0

    // Multiply plane (plane 25) with red sprite at (2,3) -> #800000
    var/obj/nt_w4_fixture/pm_mul = new()
    pm_mul.plane = 25
    pm_mul.appearance_flags = PLANE_MASTER
    pm_mul.blend_mode = BLEND_MULTIPLY
    pm_mul.screen_loc = "1,1"

    var/obj/nt_w4_fixture/ov_mul = new(locate(10, 11, 1))
    ov_mul.icon = nt_icon_solid("#ff0000")
    ov_mul.plane = 25

    // Additive plane (plane 26) with green sprite at (4,3) -> #80ff80
    var/obj/nt_w4_fixture/pm_add = new()
    pm_add.plane = 26
    pm_add.appearance_flags = PLANE_MASTER
    pm_add.blend_mode = BLEND_ADD
    pm_add.screen_loc = "1,1"

    var/obj/nt_w4_fixture/ov_add = new(locate(12, 11, 1))
    ov_add.icon = nt_icon_solid("#00ff00")
    ov_add.plane = 26

    C.screen += list(pm_mul, pm_add)
    var/icon/I1 = nt_w4_capture(C, "2818419_blend", "multiply and additive plane masters blend over gray base")
    var/list/ml = list()
    var/list/mr = list()
    var/mul_ok = nt_w4_pixel_in_band(I1, 48, 80, 120, 136, 0, 8, 0, 8, ml)
    var/add_ok = nt_w4_pixel_in_band(I1, 112, 80, 120, 136, 248, 255, 120, 136, mr)
    if(!mul_ok)
        nt_save_render_failure(C, "2818419_mul_fail", ml["summary"], "multiply_800000", list("cmp_mode" = "rgb_band", "x1" = 48, "y1" = 80, "w" = 1, "h" = 1, "r_lo" = 120, "r_hi" = 136, "g_lo" = 0, "g_hi" = 8, "b_lo" = 0, "b_hi" = 8))
    if(!add_ok)
        nt_save_render_failure(C, "2818419_add_fail", mr["summary"], "add_80ff80", list("cmp_mode" = "rgb_band", "x1" = 112, "y1" = 80, "w" = 1, "h" = 1, "r_lo" = 120, "r_hi" = 136, "g_lo" = 248, "g_hi" = 255, "b_lo" = 120, "b_hi" = 136))

    // Negative control: removing both plane masters restores #808080 on both tiles
    C.screen -= list(pm_mul, pm_add)
    del(ov_mul)
    del(ov_add)
    var/icon/I2 = nt_w4_capture(C, "2818419_noblen", "removing blended planes restores gray base")
    var/base_back_l = nt_region_solid(I2, 33, 65, 32, 32, "#808080", null)
    var/base_back_r = nt_region_solid(I2, 97, 65, 32, 32, "#808080", null)
    if(!base_back_l)
        nt_save_render_failure(C, "2818419_rest_l_fail", "base_back_l=0", "gray_base_left_restored", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#808080"))
    if(!base_back_r)
        nt_save_render_failure(C, "2818419_rest_r_fail", "base_back_r=0", "gray_base_right_restored", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#808080"))

    CHECK_EQ(mul_ok, 1)
    CHECK_EQ(add_ok, 1)
    CHECK_EQ(base_back_l, 1)
    CHECK_EQ(base_back_r, 1)
    nt_w4_cleanup(C)

// ---------------------------------------------------------------------------
// 2813589 (H 514.1586): Relayed BLEND_MULTIPLY plane master stays visible at alpha = 254
// ---------------------------------------------------------------------------
/proc/check_w4_plane_relay_mutation()
    var/client/C = nt_client

    // White base at (11,11,1) -> (3,3) [65,65]
    var/obj/nt_w4_fixture/base_w = new(locate(11, 11, 1))
    base_w.icon = nt_icon_solid("#ffffff")
    base_w.plane = 0

    // Source multiply plane master (plane 25) rendered into *w4_pm_mul
    var/obj/nt_w4_fixture/pm = new()
    pm.plane = 25
    pm.appearance_flags = PLANE_MASTER
    pm.blend_mode = BLEND_MULTIPLY
    pm.render_target = "*w4_pm_mul"
    pm.screen_loc = "1,1"

    var/obj/nt_w4_fixture/red_ov = new(locate(11, 11, 1))
    red_ov.icon = nt_icon_solid("#ff0000")
    red_ov.plane = 25

    // Relay onto plane 26 with display plane master on plane 26
    var/obj/nt_w4_fixture/rel = new()
    rel.plane = 26
    rel.screen_loc = "1,1"
    rel.render_source = "*w4_pm_mul"

    var/obj/nt_w4_fixture/pm_out = new()
    pm_out.plane = 26
    pm_out.appearance_flags = PLANE_MASTER
    pm_out.blend_mode = BLEND_MULTIPLY
    pm_out.screen_loc = "1,1"

    C.screen += list(pm, rel, pm_out)
    var/icon/I1 = nt_w4_capture(C, "2813589_init", "relayed multiply plane renders red at alpha=255")
    var/init_red = nt_region_solid(I1, 65, 65, 32, 32, "#ff0000", null)
    if(!init_red)
        nt_save_render_failure(C, "2813589_init_fail", "init_red=0", "relayed_red_alpha255", list("cmp_mode" = "solid", "x1" = 65, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))

    // Mutate pm.alpha = 254 -> plane must remain visibly red, not disappear
    pm.alpha = 254
    var/icon/I2 = nt_w4_capture(C, "2813589_a254", "relayed multiply plane remains red at alpha=254")
    var/list/d2 = list()
    var/mut_red = nt_w4_pixel_in_band(I2, 80, 80, 245, 255, 0, 10, 0, 10, d2)
    if(!mut_red)
        nt_save_render_failure(C, "2813589_a254_fail", d2["summary"], "relayed_red_alpha254", list("cmp_mode" = "rgb_band", "x1" = 80, "y1" = 80, "w" = 1, "h" = 1, "r_lo" = 245, "r_hi" = 255, "g_lo" = 0, "g_hi" = 10, "b_lo" = 0, "b_hi" = 10))

    // Negative control: removing relay restores white base
    C.screen -= rel
    var/icon/I3 = nt_w4_capture(C, "2813589_norel", "removing relay restores white backdrop")
    var/norel_white = nt_region_solid(I3, 65, 65, 32, 32, "#ffffff", null)
    if(!norel_white)
        nt_save_render_failure(C, "2813589_norel_fail", "norel_white=0", "white_backdrop_restored", list("cmp_mode" = "solid", "x1" = 65, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ffffff"))

    CHECK_EQ(init_red, 1)
    CHECK_EQ(mut_red, 1)
    CHECK_EQ(norel_white, 1)
    nt_w4_cleanup(C)

// ---------------------------------------------------------------------------
// 2711626 (H 514.1564): Adding drop_shadow filter during infinite animation takes effect while core keeps moving
// ---------------------------------------------------------------------------
/proc/check_w4_filter_add_during_loop()
    var/client/C = nt_client
    var/icon/core_ico = nt_icon_box(11, 11, 22, 22, "#ffffff")

    // Unfiltered looping control on world (10,11,1) -> (2,3) [33..64, 65..96]
    var/obj/nt_w4_fixture/ctrl = new(locate(10, 11, 1))
    ctrl.icon = core_ico
    ctrl.plane = 50

    // Subject on world (12,11,1) -> (4,3) [97..128, 65..96]
    var/obj/nt_w4_fixture/subj = new(locate(12, 11, 1))
    subj.icon = core_ico
    subj.plane = 50

    animate(ctrl, pixel_y = 8, time = 10, loop = -1)
    animate(pixel_y = 0, time = 10)

    animate(subj, pixel_y = 8, time = 10, loop = -1)
    animate(pixel_y = 0, time = 10)

    // Before adding shadow: witness moving pure-white core (centroid changes across frames) and zero blue
    var/icon/I_pre1 = nt_w4_capture(C, "2711626_pre1", "looping core starts without shadow")
    var/pre_white = nt_w4_count_pixels(I_pre1, 97, 65, 32, 40, "white")
    var/pre_blue = nt_w4_count_pixels(I_pre1, 97, 65, 32, 40, "blue_soft")
    var/pre_y1 = nt_w4_white_centroid_y(I_pre1, 97, 65, 32, 40)
    if(pre_white <= 100)
        nt_save_render_failure(C, "2711626_pre_w_fail", "pre_white=[pre_white]", "pre_white_core_present", list("cmp_mode" = "rgb_band", "x1" = 97, "y1" = 65, "w" = 32, "h" = 40, "r_lo" = 220, "r_hi" = 255, "g_lo" = 220, "g_hi" = 255, "b_lo" = 220, "b_hi" = 255))
    if(pre_blue != 0)
        nt_save_render_failure(C, "2711626_pre_b_fail", "pre_blue=[pre_blue]", "pre_no_blue_shadow", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 40, "expected_hex" = "#000000"))

    var/pre_moved = 0
    for(var/k = 1 to 4)
        sleep(2)
        var/icon/I_pre2 = nt_w4_capture(C, "2711626_pre_m_[k]", "confirm looping core moves before adding filter")
        var/pre_y2 = nt_w4_white_centroid_y(I_pre2, 97, 65, 32, 40)
        if(pre_y1 > 0 && pre_y2 > 0 && pre_y2 != pre_y1)
            pre_moved = 1
            break
    if(!pre_moved)
        nt_save_render_failure(C, "2711626_pre_move_fail", "pre_y1=[pre_y1]", "pre_core_moves_during_loop", list("cmp_mode" = "rgb_band", "x1" = 97, "y1" = 65, "w" = 32, "h" = 40, "r_lo" = 220, "r_hi" = 255, "g_lo" = 220, "g_hi" = 255, "b_lo" = 220, "b_hi" = 255))

    // Assign blue drop_shadow while infinite animation is already active
    subj.filters = filter(type = "drop_shadow", size = 4, x = 0, y = 0, color = "#0000ff")

    var/icon/I_post1 = nt_w4_capture(C, "2711626_post1", "drop_shadow appears immediately during infinite animation")
    var/ctrl_blue = nt_w4_count_pixels(I_post1, 33, 65, 32, 40, "blue_soft")
    var/subj_blue = nt_w4_count_pixels(I_post1, 97, 65, 32, 40, "blue_soft")
    var/subj_white = nt_w4_count_pixels(I_post1, 97, 65, 32, 40, "white")
    var/post_y1 = nt_w4_white_centroid_y(I_post1, 97, 65, 32, 40)
    if(ctrl_blue != 0)
        nt_save_render_failure(C, "2711626_ctrl_b_fail", "ctrl_b=[ctrl_blue]", "control_has_no_blue", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 40, "expected_hex" = "#000000"))
    if(subj_blue <= 25)
        nt_save_render_failure(C, "2711626_subj_b_fail", "subj_b=[subj_blue]", "blue_shadow_present_during_loop", list("cmp_mode" = "rgb_band", "x1" = 97, "y1" = 65, "w" = 32, "h" = 40, "r_lo" = 0, "r_hi" = 30, "g_lo" = 0, "g_hi" = 30, "b_lo" = 40, "b_hi" = 255))
    if(subj_white <= 100)
        nt_save_render_failure(C, "2711626_subj_w_fail", "subj_w=[subj_white]", "white_core_present_with_shadow", list("cmp_mode" = "rgb_band", "x1" = 97, "y1" = 65, "w" = 32, "h" = 40, "r_lo" = 220, "r_hi" = 255, "g_lo" = 220, "g_hi" = 255, "b_lo" = 220, "b_hi" = 255))

    var/post_moved = 0
    for(var/k = 1 to 4)
        sleep(2)
        var/icon/I_post2 = nt_w4_capture(C, "2711626_post_m_[k]", "confirm looping core keeps moving after adding shadow")
        var/post_y2 = nt_w4_white_centroid_y(I_post2, 97, 65, 32, 40)
        if(post_y1 > 0 && post_y2 > 0 && post_y2 != post_y1)
            post_moved = 1
            break
    if(!post_moved)
        nt_save_render_failure(C, "2711626_post_move_fail", "post_y1=[post_y1]", "post_core_moves_with_shadow", list("cmp_mode" = "rgb_band", "x1" = 97, "y1" = 65, "w" = 32, "h" = 40, "r_lo" = 220, "r_hi" = 255, "g_lo" = 220, "g_hi" = 255, "b_lo" = 220, "b_hi" = 255))

    CHECK_EQ(pre_white > 100, 1)
    CHECK_EQ(pre_blue, 0)
    CHECK_EQ(pre_moved, 1)
    CHECK_EQ(ctrl_blue, 0)
    CHECK_EQ(subj_blue > 25, 1)
    CHECK_EQ(subj_white > 100, 1)
    CHECK_EQ(post_moved, 1)
    nt_w4_cleanup(C)

// ---------------------------------------------------------------------------
// 2665779 (H 514.1551): Tight 32x32 blur expands beyond bounds without edge cutoff
// ---------------------------------------------------------------------------
/proc/check_w4_filter_blur_bounds()
    var/client/C = nt_client

    // Tight 32x32 white sprite on (2,3) [33..64, 65..96] with blur size=5
    var/obj/nt_w4_fixture/tight = new()
    tight.icon = nt_icon_solid("#ffffff")
    tight.plane = 50
    tight.screen_loc = "2,3"
    tight.filters = filter(type = "blur", size = 5)

    // Padded 64x64 sprite with centered 32x32 white square at (17..48, 17..48), shifted (-16,-16) onto (4,3) [97..128, 65..96]
    var/obj/nt_w4_fixture/padded = new()
    padded.icon = nt_w4_icon_box_sized(64, 64, 17, 17, 48, 48, "#ffffff")
    padded.plane = 50
    padded.screen_loc = "4:-16,3:-16"
    padded.filters = filter(type = "blur", size = 5)

    C.screen += list(tight, padded)
    var/icon/I = nt_w4_capture(C, "2665779_blur", "tight 32x32 blur matches padded 64x64 blur beyond edge")

    // Check left blur overhang 1..5px outside each 32x32 square: x=28..32 vs x=92..96 (y=72..89)
    var/tight_fringe = nt_w4_count_pixels(I, 28, 72, 5, 18, "bright")
    var/padded_fringe = nt_w4_count_pixels(I, 92, 72, 5, 18, "bright")
    var/list/d_eq = list()
    var/fringe_match = nt_strips_match_tol(I, 92, 72, 28, 72, 5, 18, 16, d_eq)
    if(tight_fringe <= 20)
        nt_save_render_failure(C, "2665779_tight_fail", "tight=[tight_fringe]", "tight_blur_fringe_visible", list("cmp_mode" = "rgb_band", "x1" = 28, "y1" = 72, "w" = 5, "h" = 18, "r_lo" = 40, "r_hi" = 255, "g_lo" = 40, "g_hi" = 255, "b_lo" = 40, "b_hi" = 255))
    if(padded_fringe <= 20)
        nt_save_render_failure(C, "2665779_pad_fail", "pad=[padded_fringe]", "padded_blur_fringe_visible", list("cmp_mode" = "rgb_band", "x1" = 92, "y1" = 72, "w" = 5, "h" = 18, "r_lo" = 40, "r_hi" = 255, "g_lo" = 40, "g_hi" = 255, "b_lo" = 40, "b_hi" = 255))
    if(!fringe_match)
        nt_save_render_failure(C, "2665779_fail", d_eq["summary"], "blur_overhang_matches_padded", list("cmp_mode" = "strip_tol", "x1" = 92, "y1" = 72, "x2" = 28, "y2" = 72, "w" = 5, "h" = 18, "tol" = 16))

    CHECK_EQ(tight_fringe > 20, 1)
    CHECK_EQ(padded_fringe > 20, 1)
    CHECK_EQ(fringe_match, 1)
    nt_w4_cleanup(C)

// ---------------------------------------------------------------------------
// 2539000 (H 513.1508): Chained layer filters apply BLEND_MULTIPLY and BLEND_SUBTRACT sequentially
// ---------------------------------------------------------------------------
/proc/check_w4_filter_layer_stack()
    var/client/C = nt_client

    // Pair A (MULTIPLY): #ffffff -> layer(MULTIPLY, #ff8080) -> layer(MULTIPLY, #80ff80) == #808040
    var/obj/nt_w4_fixture/ref_mul = new()
    ref_mul.icon = nt_icon_solid("#808040")
    ref_mul.plane = 50
    ref_mul.screen_loc = "1,3"

    var/obj/nt_w4_fixture/subj_mul = new()
    subj_mul.icon = nt_icon_solid("#ffffff")
    subj_mul.plane = 50
    subj_mul.screen_loc = "2,3"
    subj_mul.filters += filter(type = "layer", icon = nt_icon_solid("#ff8080"), blend_mode = BLEND_MULTIPLY)
    subj_mul.filters += filter(type = "layer", icon = nt_icon_solid("#80ff80"), blend_mode = BLEND_MULTIPLY)

    // Pair B (SUBTRACT): #ffffff -> layer(OVERLAY, #ffff00) -> layer(SUBTRACT, #ff0000) == #00ff00
    var/obj/nt_w4_fixture/subj_sub = new()
    subj_sub.icon = nt_icon_solid("#ffffff")
    subj_sub.plane = 50
    subj_sub.screen_loc = "4,3"
    subj_sub.filters += filter(type = "layer", icon = nt_icon_solid("#ffff00"), blend_mode = BLEND_OVERLAY)
    subj_sub.filters += filter(type = "layer", icon = nt_icon_solid("#ff0000"), blend_mode = BLEND_SUBTRACT)

    var/obj/nt_w4_fixture/ref_sub = new()
    ref_sub.icon = nt_icon_solid("#00ff00")
    ref_sub.plane = 50
    ref_sub.screen_loc = "5,3"

    C.screen += list(ref_mul, subj_mul, subj_sub, ref_sub)
    var/icon/I = nt_w4_capture(C, "2539000_layers", "chained layer filters apply multiply and subtract to prior output")

    // Verify both reference tiles independently so blank pairs cannot pass
    var/ref_mul_ok = nt_region_solid(I, 1, 65, 32, 32, "#808040", null)
    var/ref_sub_ok = nt_region_solid(I, 129, 65, 32, 32, "#00ff00", null)
    var/list/dm = list()
    var/mul_match = nt_strips_match_tol(I, 1, 65, 33, 65, 32, 32, 8, dm)
    var/list/ds = list()
    var/sub_match = nt_strips_match_tol(I, 129, 65, 97, 65, 32, 32, 8, ds)
    if(!ref_mul_ok)
        nt_save_render_failure(C, "2539000_ref_mul_fail", "ref_mul_ok=0", "ref_multiply_808040", list("cmp_mode" = "solid", "x1" = 1, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#808040"))
    if(!ref_sub_ok)
        nt_save_render_failure(C, "2539000_ref_sub_fail", "ref_sub_ok=0", "ref_subtract_00ff00", list("cmp_mode" = "solid", "x1" = 129, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))
    if(!mul_match)
        nt_save_render_failure(C, "2539000_mul_fail", dm["summary"], "layer_multiply_chain", list("cmp_mode" = "strip_tol", "x1" = 1, "y1" = 65, "x2" = 33, "y2" = 65, "w" = 32, "h" = 32, "tol" = 8))
    if(!sub_match)
        nt_save_render_failure(C, "2539000_sub_fail", ds["summary"], "layer_subtract_chain", list("cmp_mode" = "strip_tol", "x1" = 129, "y1" = 65, "x2" = 97, "y2" = 65, "w" = 32, "h" = 32, "tol" = 8))

    CHECK_EQ(ref_mul_ok, 1)
    CHECK_EQ(ref_sub_ok, 1)
    CHECK_EQ(mul_match, 1)
    CHECK_EQ(sub_match, 1)
    nt_w4_cleanup(C)

// ---------------------------------------------------------------------------
// 2517650 (H 513.1491): Filter on render_source consumer applies once, not twice
// ---------------------------------------------------------------------------
/proc/check_w4_target_consumer_once()
    var/client/C = nt_client
    var/list/half_red = list(0.5,0,0, 0,1,0, 0,0,1)

    // Single-applied reference on (1,3) [1,65] -> #800000 (R ~ 128)
    var/obj/nt_w4_fixture/ref_once = new()
    ref_once.icon = nt_icon_solid("#ff0000")
    ref_once.plane = 50
    ref_once.screen_loc = "1,3"
    ref_once.filters = filter(type = "color", color = half_red)

    // Hidden render_target with solid #ff0000
    var/obj/nt_w4_fixture/src_rt = new()
    src_rt.icon = nt_icon_solid("#ff0000")
    src_rt.plane = 50
    src_rt.screen_loc = "1,2"
    src_rt.render_target = "*w4_once_rt"

    // Consumer on (3,3) [65,65] with single color filter -> must be #800000, NOT #400000
    var/obj/nt_w4_fixture/cons = new()
    cons.plane = 50
    cons.screen_loc = "3,3"
    cons.render_source = "*w4_once_rt"
    cons.filters = filter(type = "color", color = half_red)

    // Double-applied negative reference on (5,3) [129,65] -> #400000 (R ~ 64)
    var/obj/nt_w4_fixture/ref_twice = new()
    ref_twice.icon = nt_icon_solid("#ff0000")
    ref_twice.plane = 50
    ref_twice.screen_loc = "5,3"
    ref_twice.filters += filter(type = "color", color = half_red)
    ref_twice.filters += filter(type = "color", color = half_red)

    C.screen += list(ref_once, src_rt, cons, ref_twice)
    var/icon/I = nt_w4_capture(C, "2517650_once", "render_source consumer applies color filter once")

    var/list/d1 = list()
    var/matches_once = nt_strips_match_tol(I, 1, 65, 65, 65, 32, 32, 4, d1)
    var/matches_twice = nt_strips_match_tol(I, 129, 65, 65, 65, 32, 32, 4, null)
    var/list/pr = list()
    var/in_half_band = nt_w4_pixel_in_band(I, 80, 80, 120, 136, 0, 8, 0, 8, pr)
    if(!in_half_band)
        nt_save_render_failure(C, "2517650_band_fail", pr["summary"], "consumer_in_half_red_band", list("cmp_mode" = "rgb_band", "x1" = 80, "y1" = 80, "w" = 1, "h" = 1, "r_lo" = 120, "r_hi" = 136, "g_lo" = 0, "g_hi" = 8, "b_lo" = 0, "b_hi" = 8))
    if(!matches_once)
        nt_save_render_failure(C, "2517650_once_fail", d1["summary"], "filter_applied_once", list("cmp_mode" = "strip_tol", "x1" = 1, "y1" = 65, "x2" = 65, "y2" = 65, "w" = 32, "h" = 32, "tol" = 4))
    if(matches_twice)
        nt_save_render_failure(C, "2517650_twice_fail", "matches_twice=1", "double_filter_ref_darker_64", list("cmp_mode" = "rgb_band", "x1" = 129, "y1" = 65, "w" = 32, "h" = 32, "r_lo" = 54, "r_hi" = 74, "g_lo" = 0, "g_hi" = 8, "b_lo" = 0, "b_hi" = 8))

    CHECK_EQ(matches_once, 1)
    CHECK_EQ(matches_twice, 0)
    CHECK_EQ(in_half_band, 1)
    nt_w4_cleanup(C)

// ---------------------------------------------------------------------------
// 2355004 (H 512.1416): Toggling NO_CLIENT_COLOR alone updates displayed color passively (unchanged HUD swatches)
// ---------------------------------------------------------------------------
/proc/check_w4_client_color_flag_toggle()
    var/client/C = nt_client
    C.color = "#00ff00"

    // Subject on (10,11,1) -> (2,3) [33,65] and control on (12,11,1) -> (4,3) [97,65]
    var/obj/nt_w4_fixture/subj = new(locate(10, 11, 1))
    subj.icon = nt_icon_solid("#ffffff")

    var/obj/nt_w4_fixture/ctrl = new(locate(12, 11, 1))
    ctrl.icon = nt_icon_solid("#ffffff")

    var/icon/I1 = nt_w4_capture(C, "2355004_t1", "both white sprites tinted green by client.color")
    var/t1_subj = nt_region_solid(I1, 33, 65, 32, 32, "#00ff00", null)
    var/t1_ctrl = nt_region_solid(I1, 97, 65, 32, 32, "#00ff00", null)
    if(!t1_subj)
        nt_save_render_failure(C, "2355004_t1_s_fail", "t1_subj=0", "t1_subject_green", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))
    if(!t1_ctrl)
        nt_save_render_failure(C, "2355004_t1_c_fail", "t1_ctrl=0", "t1_control_green", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))

    // Toggle ONLY NO_CLIENT_COLOR on subject; capture with unchanged HUD swatches & independent sync!
    subj.appearance_flags ^= NO_CLIENT_COLOR
    var/icon/I2 = nt_w4_capture_same_phase(C, "2355004_t2_passive", "NO_CLIENT_COLOR updates subject to white without any HUD/map change")
    var/t2_subj = nt_region_solid(I2, 33, 65, 32, 32, "#ffffff", null)
    var/t2_ctrl = nt_region_solid(I2, 97, 65, 32, 32, "#00ff00", null)
    if(!t2_subj)
        nt_save_render_failure(C, "2355004_t2_s_fail", "t2_subj=0", "t2_subject_white", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ffffff"))
    if(!t2_ctrl)
        nt_save_render_failure(C, "2355004_t2_c_fail", "t2_ctrl=0", "t2_control_green", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))

    // Toggle ONLY NO_CLIENT_COLOR off again -> passively returns to green with unchanged swatches
    subj.appearance_flags ^= NO_CLIENT_COLOR
    var/icon/I3 = nt_w4_capture_same_phase(C, "2355004_t3_passive", "clearing NO_CLIENT_COLOR passively returns subject to green")
    var/t3_subj = nt_region_solid(I3, 33, 65, 32, 32, "#00ff00", null)
    if(!t3_subj)
        nt_save_render_failure(C, "2355004_t3_fail", "t3_subj=0", "t3_subject_green_passive", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))

    // Explicit forced redraw via swatch advance confirms consistent green state
    var/icon/I4 = nt_w4_capture(C, "2355004_t4_explicit", "explicit redraw confirms green state")
    var/t4_subj = nt_region_solid(I4, 33, 65, 32, 32, "#00ff00", null)
    if(!t4_subj)
        nt_save_render_failure(C, "2355004_t4_fail", "t4_subj=0", "t4_subject_green_explicit", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))

    CHECK_EQ(t1_subj, 1)
    CHECK_EQ(t1_ctrl, 1)
    CHECK_EQ(t2_subj, 1)
    CHECK_EQ(t2_ctrl, 1)
    CHECK_EQ(t3_subj, 1)
    CHECK_EQ(t4_subj, 1)
    nt_w4_cleanup(C)

// ---------------------------------------------------------------------------
// 2405465 (H 512.1454): Resetting client.color after grayscale matrix animation restores colors
// ---------------------------------------------------------------------------
/proc/check_w4_client_color_matrix_reset()
    var/client/C = nt_client

    var/obj/nt_w4_fixture/m_red = new(locate(10, 11, 1))
    m_red.icon = nt_icon_solid("#ff0000")

    var/obj/nt_w4_fixture/m_blu = new(locate(12, 11, 1))
    m_blu.icon = nt_icon_solid("#0000ff")

    var/icon/I1 = nt_w4_capture(C, "2405465_init", "initial red and blue markers")
    var/init_red = nt_region_solid(I1, 33, 65, 32, 32, "#ff0000", null)
    var/init_blu = nt_region_solid(I1, 97, 65, 32, 32, "#0000ff", null)
    if(!init_red)
        nt_save_render_failure(C, "2405465_init_r_fail", "init_red=0", "init_red_marker", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
    if(!init_blu)
        nt_save_render_failure(C, "2405465_init_b_fail", "init_blu=0", "init_blue_marker", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#0000ff"))

    // Animate client.color to grayscale matrix
    animate(C, color = list(0.30,0.30,0.30,0, 0.60,0.60,0.60,0, 0.10,0.10,0.10,0, 0,0,0,1, 0,0,0,0), time = 3)
    sleep(6)
    var/icon/I2 = nt_w4_capture(C, "2405465_gray", "grayscale client.color turns red and blue neutral gray")
    var/list/gr_r = nt_pixel_rgb(I2.GetPixel(48, 80))
    var/list/gr_b = nt_pixel_rgb(I2.GetPixel(112, 80))
    var/gray_red_ok = (islist(gr_r) && abs(gr_r[1] - gr_r[2]) <= 6 && abs(gr_r[2] - gr_r[3]) <= 6 && gr_r[1] >= 65 && gr_r[1] <= 90)
    var/gray_blu_ok = (islist(gr_b) && abs(gr_b[1] - gr_b[2]) <= 6 && abs(gr_b[2] - gr_b[3]) <= 6 && gr_b[1] >= 18 && gr_b[1] <= 36)
    if(!gray_red_ok)
        nt_save_render_failure(C, "2405465_gray_r_fail", "gray_red_ok=0", "red_grayscale_applied", list("cmp_mode" = "rgb_band", "x1" = 48, "y1" = 80, "w" = 1, "h" = 1, "r_lo" = 65, "r_hi" = 90, "g_lo" = 65, "g_hi" = 90, "b_lo" = 65, "b_hi" = 90))
    if(!gray_blu_ok)
        nt_save_render_failure(C, "2405465_gray_b_fail", "gray_blu_ok=0", "blue_grayscale_applied", list("cmp_mode" = "rgb_band", "x1" = 112, "y1" = 80, "w" = 1, "h" = 1, "r_lo" = 18, "r_hi" = 36, "g_lo" = 18, "g_hi" = 36, "b_lo" = 18, "b_hi" = 36))

    // Reset via initial(C.color) -> full red and blue return
    C.color = initial(C.color)
    var/icon/I3 = nt_w4_capture(C, "2405465_reset", "resetting client.color restores full red and blue")
    var/rest_red = nt_region_solid(I3, 33, 65, 32, 32, "#ff0000", null)
    var/rest_blu = nt_region_solid(I3, 97, 65, 32, 32, "#0000ff", null)
    if(!rest_red)
        nt_save_render_failure(C, "2405465_reset_r_fail", "rest_red=0", "red_color_restored", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
    if(!rest_blu)
        nt_save_render_failure(C, "2405465_reset_b_fail", "rest_blu=0", "blue_color_restored", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#0000ff"))

    CHECK_EQ(init_red, 1)
    CHECK_EQ(init_blu, 1)
    CHECK_EQ(gray_red_ok, 1)
    CHECK_EQ(gray_blu_ok, 1)
    CHECK_EQ(rest_red, 1)
    CHECK_EQ(rest_blu, 1)
    nt_w4_cleanup(C)

// ---------------------------------------------------------------------------
// 2025626 (H 510.1321): KEEP_TOGETHER + BLEND_MULTIPLY renders composite against backdrop
// ---------------------------------------------------------------------------
/proc/check_w4_group_multiply()
    var/client/C = nt_client

    // White backdrop on (2,3) [33,65] and (4,3) [97,65]
    var/obj/nt_w4_fixture/bg_l = new(locate(10, 11, 1))
    bg_l.icon = nt_icon_solid("#ffffff")
    bg_l.layer = 5

    var/obj/nt_w4_fixture/bg_r = new(locate(12, 11, 1))
    bg_r.icon = nt_icon_solid("#ffffff")
    bg_r.layer = 5

    // Subject on (2,3) with KEEP_TOGETHER + BLEND_MULTIPLY and centered 16x16 blue overlay
    var/obj/nt_w4_fixture/subj = new(locate(10, 11, 1))
    subj.icon = nt_icon_solid("#ff8080")
    subj.layer = 10
    subj.appearance_flags = KEEP_TOGETHER
    subj.blend_mode = BLEND_MULTIPLY
    subj.overlays += nt_icon_box(9, 9, 24, 24, "#8080ff")

    // Precomposed equivalent reference on (4,3)
    var/icon/ref_ico = nt_icon_solid("#ff8080")
    ref_ico.DrawBox("#8080ff", 9, 9, 24, 24)
    var/obj/nt_w4_fixture/ref = new(locate(12, 11, 1))
    ref.icon = ref_ico
    ref.layer = 10
    ref.blend_mode = BLEND_MULTIPLY

    var/icon/I = nt_w4_capture(C, "2025626_kt_mul", "KEEP_TOGETHER with BLEND_MULTIPLY stays visible and matches composite")
    var/list/po = list()
    var/list/pi = list()
    var/ref_outer_ok = nt_w4_pixel_in_band(I, 100, 68, 245, 255, 120, 136, 120, 136, po)
    var/ref_inner_ok = nt_w4_pixel_in_band(I, 112, 80, 120, 136, 120, 136, 245, 255, pi)
    var/list/d_eq = list()
    var/matches_ref = nt_strips_match_tol(I, 97, 65, 33, 65, 32, 32, 8, d_eq)
    if(!ref_outer_ok)
        nt_save_render_failure(C, "2025626_ro_fail", po["summary"], "ref_outer_ff8080", list("cmp_mode" = "rgb_band", "x1" = 100, "y1" = 68, "w" = 1, "h" = 1, "r_lo" = 245, "r_hi" = 255, "g_lo" = 120, "g_hi" = 136, "b_lo" = 120, "b_hi" = 136))
    if(!ref_inner_ok)
        nt_save_render_failure(C, "2025626_ri_fail", pi["summary"], "ref_inner_8080ff", list("cmp_mode" = "rgb_band", "x1" = 112, "y1" = 80, "w" = 1, "h" = 1, "r_lo" = 120, "r_hi" = 136, "g_lo" = 120, "g_hi" = 136, "b_lo" = 245, "b_hi" = 255))
    if(!matches_ref)
        nt_save_render_failure(C, "2025626_fail", d_eq["summary"], "kt_multiply_matches_ref", list("cmp_mode" = "strip_tol", "x1" = 97, "y1" = 65, "x2" = 33, "y2" = 65, "w" = 32, "h" = 32, "tol" = 8))

    CHECK_EQ(ref_outer_ok, 1)
    CHECK_EQ(ref_inner_ok, 1)
    CHECK_EQ(matches_ref, 1)
    nt_w4_cleanup(C)

// ---------------------------------------------------------------------------
// 2026092 (H 510.1321): KEEP_TOGETHER preserves semi-transparent overlay alpha over backdrop
// ---------------------------------------------------------------------------
/proc/check_w4_group_keep_together_alpha()
    var/client/C = nt_client

    // Green #008000 backdrop on (2,3) [33,65] and (4,3) [97,65]
    var/obj/nt_w4_fixture/bg_l = new(locate(10, 11, 1))
    bg_l.icon = nt_icon_solid("#008000")
    bg_l.layer = 5

    var/obj/nt_w4_fixture/bg_r = new(locate(12, 11, 1))
    bg_r.icon = nt_icon_solid("#008000")
    bg_r.layer = 5

    var/image/ov = image(nt_icon_solid("#ff0000"))
    ov.alpha = 128

    // KEEP_TOGETHER subject on (2,3)
    var/obj/nt_w4_fixture/subj = new(locate(10, 11, 1))
    subj.icon = icon('fixtures/blank32.png')
    subj.layer = 10
    subj.appearance_flags = KEEP_TOGETHER
    subj.overlays += ov

    // Ungrouped control on (4,3)
    var/obj/nt_w4_fixture/ctrl = new(locate(12, 11, 1))
    ctrl.icon = icon('fixtures/blank32.png')
    ctrl.layer = 10
    ctrl.overlays += ov

    var/icon/I = nt_w4_capture(C, "2026092_kt_alpha", "KEEP_TOGETHER preserves translucent overlay alpha")
    var/list/d_eq = list()
    var/matches_ctrl = nt_strips_match_tol(I, 97, 65, 33, 65, 32, 32, 6, d_eq)
    var/list/pb = list()
    var/blended_ok = nt_w4_pixel_in_band(I, 48, 80, 100, 155, 48, 85, 0, 8, pb)
    if(!blended_ok)
        nt_save_render_failure(C, "2026092_blend_fail", pb["summary"], "kt_alpha_blended_band", list("cmp_mode" = "rgb_band", "x1" = 48, "y1" = 80, "w" = 1, "h" = 1, "r_lo" = 100, "r_hi" = 155, "g_lo" = 48, "g_hi" = 85, "b_lo" = 0, "b_hi" = 8))
    if(!matches_ctrl)
        nt_save_render_failure(C, "2026092_fail", d_eq["summary"], "kt_alpha_matches_ungrouped", list("cmp_mode" = "strip_tol", "x1" = 97, "y1" = 65, "x2" = 33, "y2" = 65, "w" = 32, "h" = 32, "tol" = 6))

    CHECK_EQ(matches_ctrl, 1)
    CHECK_EQ(blended_ok, 1)
    nt_w4_cleanup(C)
