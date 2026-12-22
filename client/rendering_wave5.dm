// Deterministic Rendering Wave 5 regression suite (additive module for client/rendering.dme).
// Domain: animations/delay/cancel, particles, sight/blackness, scaled plane relays, color/alpha groups, and filters.
// Integration hooks for parent DME:
//   - Call nt_rendering_wave5_register() from /proc/nt_client_register().
//   - Call nt_w5_cleanup(C) from /proc/nt_client_reset_skin(client/C) for interrupted-case recovery.
//   - Copy literal branches from known_failures_snippet.dm into DME-level /proc/known_failures(id).

/obj/nt_w5_fixture
    layer = 10

/particles/nt_w5_base
    width = 160
    height = 160
    count = 1
    spawning = 1
    lifespan = 50
    position = list(0, 0, 0)
    velocity = list(0, 0, 0)

var/nt_w5_rsc_dot_red
var/nt_w5_rsc_sq_red
var/nt_w5_rsc_sq_white
var/nt_w5_rsc_full_red
var/nt_w5_rsc_full_green
var/nt_w5_rsc_dot_white

/proc/nt_w5_init_particle_rscs()
    if(!nt_w5_rsc_dot_red)
        nt_w5_rsc_dot_red = fcopy_rsc(nt_icon_box(13, 13, 20, 20, "#ff0000"))
    if(!nt_w5_rsc_dot_white)
        nt_w5_rsc_dot_white = fcopy_rsc(nt_icon_box(13, 13, 20, 20, "#ffffff"))
    if(!nt_w5_rsc_sq_red)
        nt_w5_rsc_sq_red = fcopy_rsc(nt_icon_box(9, 9, 24, 24, "#ff0000"))
    if(!nt_w5_rsc_sq_white)
        nt_w5_rsc_sq_white = fcopy_rsc(nt_icon_box(9, 9, 24, 24, "#ffffff"))
    if(!nt_w5_rsc_full_red)
        nt_w5_rsc_full_red = fcopy_rsc(nt_icon_solid("#ff0000"))
    if(!nt_w5_rsc_full_green)
        nt_w5_rsc_full_green = fcopy_rsc(nt_icon_solid("#00ff00"))

/proc/nt_rendering_wave5_register()
    test("client/rendering/animation/delay", /proc/check_w5_animation_delay, 2985804)
#if DM_VERSION >= 516
    test("client/rendering/animation/named_cancel", /proc/check_w5_animation_named_cancel, 2965142)
    test("client/rendering/particles/vector", /proc/check_w5_particles_vector, 2962374)
#else
    unsupported("client/rendering/animation/named_cancel", "animate() tag requires DM 516+", 2965142)
    unsupported("client/rendering/particles/vector", "vector() requires DM 516+", 2962374)
#endif
    test("client/rendering/sight/blackness_plane", /proc/check_w5_sight_blackness_plane, list(2971225, 2653873))
    test("client/rendering/plane/scaled_relay", /proc/check_w5_plane_scaled_relay, 2913984)
    test("client/rendering/particles/inherit_id", /proc/check_w5_particles_inherit_id, 2904735)
    test("client/rendering/particles/shrink", /proc/check_w5_particles_shrink, 2904211)
    test("client/rendering/filter/displace_render_source", /proc/check_w5_filter_displace_render_source, 2876034)
    test("client/rendering/particles/count_gradient", /proc/check_w5_particles_count_gradient, 2869052)
    test("client/rendering/particles/depth", /proc/check_w5_particles_depth, 2748939)
    test("client/rendering/particles/identity", /proc/check_w5_particles_identity, 2748782)
    test("client/rendering/particles/group", /proc/check_w5_particles_group, 2748410)
    test("client/rendering/particles/shrink_count", /proc/check_w5_particles_shrink_count, 2747796)
    test("client/rendering/particles/passive_detach", /proc/check_w5_particles_passive_detach, 2654961)
    test("client/rendering/filter/color_matrix_midpoint", /proc/check_w5_filter_color_matrix_midpoint, 2657989)
    test("client/rendering/color/group_fade_alpha", /proc/check_w5_color_group_fade_alpha, 2657357)
    test("client/rendering/filter/transformed_mask", /proc/check_w5_filter_transformed_mask, 2697628)
    test("client/rendering/target/shared_hidden_overlay", /proc/check_w5_target_shared_hidden_overlay, 2537237)
    test("client/rendering/color/keep_together_alpha_value", /proc/check_w5_color_keep_together_alpha_value, 2458492)
    test("client/rendering/filter/parallel_two_filters", /proc/check_w5_filter_parallel_two_filters, 2374826)

/proc/nt_w5_cleanup(client/C = null)
    if(!C)
        C = nt_client
    if(C)
        animate(C)
        C.color = null
        C.pixel_x = 0
        C.pixel_y = 0
        if(C.mob)
            C.mob.sight = 0
            C.mob.see_in_dark = 2
            C.mob.loc = locate(11, 11, 1)
    for(var/obj/nt_w5_fixture/F in world)
        animate(F, time = 0)
        F.filters = null
        F.particles = null
        F.render_target = null
        F.render_source = null
        F.vis_contents = list()
        del(F)
    for(var/turf/T in block(locate(1, 1, 1), locate(21, 21, 1)))
        T.opacity = 0
        T.luminosity = 0
        T.plane = 0
        T.vis_contents = list()

/proc/nt_w5_capture(client/C, tag, expected_info = "")
    var/list/meta = list()
    var/icon/I = nt_render_capture(C, meta)
    if(!I)
        nt_save_render_failure(C, tag, "capture_error:[meta["error"]] raw=[meta["raw_path"]]", expected_info, null, "")
        CRASH("capture failed for [tag]: [meta["error"]]")
    return I

// Capture the displayed map WITHOUT changing HUD swatches (preserves the existing phase color).
// Uses an independent client command round-trip, checks geometry, and treats any bridge/ack/geometry/image error as fatal.
/proc/nt_w5_capture_same_phase(client/C, tag, expected_info = "", deadline_time = 0)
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

/proc/nt_w5_count_pixels(icon/I, x1, y1, w, h, mode = "any")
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
            else if(mode == "red")
                if(r >= 140 && g <= 60 && b <= 60)
                    cnt++
            else if(mode == "green")
                if(g >= 140 && r <= 60 && b <= 60)
                    cnt++
            else if(mode == "blue")
                if(b >= 140 && r <= 60 && g <= 60)
                    cnt++
            else if(mode == "yellow")
                if(r >= 140 && g >= 140 && b <= 60)
                    cnt++
    return cnt

/proc/nt_w5_pixel_in_band(icon/I, x, y, r_lo, r_hi, g_lo, g_hi, b_lo, b_hi, list/out_info = null)
    var/list/c = nt_pixel_rgb(I.GetPixel(x, y))
    if(!c)
        if(out_info)
            out_info["summary"] = "transparent_at_([x],[y])"
        return 0
    if(out_info)
        out_info["summary"] = "([x],[y])=([c[1]],[c[2]],[c[3]])"
    return (c[1] >= r_lo && c[1] <= r_hi && c[2] >= g_lo && c[2] <= g_hi && c[3] >= b_lo && c[3] <= b_hi)

/proc/nt_w5_icon_split_v(bot_hex, top_hex)
    var/icon/I = icon('fixtures/blank32.png')
    I.DrawBox(bot_hex, 1, 1, 32, 16)
    I.DrawBox(top_hex, 1, 17, 32, 32)
    return I

// ---------------------------------------------------------------------------
// 2985804 (516.1678 -> 516.1679): animate() delay holds initial state before starting
// ---------------------------------------------------------------------------
/proc/check_w5_animation_delay()
    var/client/C = nt_client

    // Undelayed peer on (2,3) [33,65] changes immediately; delayed subject on (4,3) [97,65] waits 20 ticks
    var/obj/nt_w5_fixture/peer = new()
    peer.icon = nt_icon_solid("#ffffff")
    peer.color = "#ff0000"
    peer.plane = 50
    peer.screen_loc = "2,3"

    var/obj/nt_w5_fixture/subj = new()
    subj.icon = nt_icon_solid("#ffffff")
    subj.color = "#ff0000"
    subj.plane = 50
    subj.screen_loc = "4,3"

    C.screen += list(peer, subj)
    var/icon/I0 = nt_w5_capture(C, "2985804_init", "both start solid red")
    var/init_peer = nt_region_solid(I0, 33, 65, 32, 32, "#ff0000", null)
    var/init_subj = nt_region_solid(I0, 97, 65, 32, 32, "#ff0000", null)
    if(!init_peer)
        nt_save_render_failure(C, "2985804_init_p_fail", "init_peer=0", "peer_starts_red", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
    if(!init_subj)
        nt_save_render_failure(C, "2985804_init_s_fail", "init_subj=0", "subj_starts_red", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))

    // Start immediate peer (time=1) and delayed subject (delay=20, time=2)
    animate(peer, color = "#00ff00", time = 1)
    animate(subj, color = "#00ff00", time = 2, delay = 20)
    sleep(3)

    // While peer is already green, delayed subject must still be solid red (not skipped ahead to green!)
    var/icon/I1 = nt_w5_capture(C, "2985804_during_delay", "peer green while delayed subject still red")
    var/peer_green = nt_region_solid(I1, 33, 65, 32, 32, "#00ff00", null)
    var/list/d_hold = list()
    var/subj_held_red = nt_region_solid(I1, 97, 65, 32, 32, "#ff0000", d_hold)
    if(!peer_green)
        nt_save_render_failure(C, "2985804_peer_fail", "peer_green=0", "peer_reached_green", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))
    if(!subj_held_red)
        nt_save_render_failure(C, "2985804_delay_skip", d_hold["summary"], "delayed_subject_still_red", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))

    // Wait past delay + duration -> subject must now finish at green
    sleep(22)
    var/icon/I2 = nt_w5_capture(C, "2985804_after_delay", "delayed subject finishes green")
    var/list/d_end = list()
    var/subj_done_green = nt_region_solid(I2, 97, 65, 32, 32, "#00ff00", d_end)
    if(!subj_done_green)
        nt_save_render_failure(C, "2985804_end_fail", d_end["summary"], "delayed_subject_finished_green", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))

    CHECK_EQ(init_peer, 1)
    CHECK_EQ(init_subj, 1)
    CHECK_EQ(peer_green, 1)
    CHECK_EQ(subj_held_red, 1)
    CHECK_EQ(subj_done_green, 1)
    nt_w5_cleanup(C)

// ---------------------------------------------------------------------------
// 2965142 (516.1656 -> 516.1657): ANIMATION_END_NOW collapses named sequence duration immediately
// ---------------------------------------------------------------------------
#if DM_VERSION >= 516
/proc/check_w5_animation_named_cancel()
    var/client/C = nt_client

    var/obj/nt_w5_fixture/subj = new()
    subj.icon = nt_icon_solid("#ffffff")
    subj.color = "#ff0000"
    subj.plane = 50
    subj.screen_loc = "3,3"
    C.screen += subj

    var/icon/I0 = nt_w5_capture(C, "2965142_init", "subject starts solid red")
    var/init_red = nt_region_solid(I0, 65, 65, 32, 32, "#ff0000", null)
    if(!init_red)
        nt_save_render_failure(C, "2965142_init_fail", "init_red=0", "starts_red", list("cmp_mode" = "solid", "x1" = 65, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))

    // Start a long named sequence (60 ticks), collapse it with ANIMATION_END_NOW, then chain green (2 ticks)
    animate(subj, color = "#0000ff", time = 60, tag = "longseq")
    animate(subj, time = 0, flags = ANIMATION_END_NOW, tag = "longseq")
    animate(color = "#00ff00", time = 2)
    sleep(6)

    var/icon/I1 = nt_w5_capture(C, "2965142_after_cancel", "collapsed named sequence reaches green quickly")
    var/list/d1 = list()
    var/canceled_green = nt_region_solid(I1, 65, 65, 32, 32, "#00ff00", d1)
    if(!canceled_green)
        nt_save_render_failure(C, "2965142_cancel_fail", d1["summary"], "collapsed_to_green", list("cmp_mode" = "solid", "x1" = 65, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))

    CHECK_EQ(init_red, 1)
    CHECK_EQ(canceled_green, 1)
    nt_w5_cleanup(C)
#endif

// ---------------------------------------------------------------------------
// 2962374 (516.1654 -> 516.1655): Particle position/velocity/gravity/scale set as vector() matches list()
// ---------------------------------------------------------------------------
#if DM_VERSION >= 516
/proc/check_w5_particles_vector()
    var/client/C = nt_client
    nt_w5_init_particle_rscs()

    // List-vector peer on (2,3) [33..64, 65..96] -> shifted +8x to center ~(56,80)
    var/obj/nt_w5_fixture/p_list = new()
    p_list.plane = 50
    p_list.screen_loc = "2,3"
    var/particles/nt_w5_base/pl = new()
    pl.icon = nt_w5_rsc_dot_white
    pl.color = "#ff0000"
    pl.position = list(8, 0, 0)
    pl.velocity = list(0, 0, 0)
    pl.gravity = list(0, 0, 0)
    pl.scale = list(1, 1)
    p_list.particles = pl

    // Direct vector() subject on (4,3) [97..128, 65..96] -> shifted +8x to center ~(120,80)
    var/obj/nt_w5_fixture/p_vec = new()
    p_vec.plane = 50
    p_vec.screen_loc = "4,3"
    var/particles/nt_w5_base/pv = new()
    pv.icon = nt_w5_rsc_dot_white
    pv.color = "#ff0000"
    pv.position = vector(8, 0, 0)
    pv.velocity = vector(0, 0, 0)
    pv.gravity = vector(0, 0, 0)
    pv.scale = vector(1, 1)
    p_vec.particles = pv

    C.screen += list(p_list, p_vec)
    sleep(3)

    var/icon/I = nt_w5_capture(C, "2962374_vec", "vector() particle properties match list() properties")
    var/list_red = nt_w5_count_pixels(I, 33, 65, 32, 32, "red")
    var/vec_red = nt_w5_count_pixels(I, 97, 65, 32, 32, "red")
    var/list/d_eq = list()
    var/vec_matches_list = nt_strips_match_tol(I, 33, 65, 97, 65, 32, 32, 8, d_eq)
    if(list_red <= 20)
        nt_save_render_failure(C, "2962374_list_fail", "list_r=[list_red]", "list_particle_red_present", list("cmp_mode" = "rgb_band", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "r_lo" = 140, "r_hi" = 255, "g_lo" = 0, "g_hi" = 60, "b_lo" = 0, "b_hi" = 60))
    if(vec_red <= 20)
        nt_save_render_failure(C, "2962374_vec_fail", "vec_r=[vec_red]", "vector_particle_red_present", list("cmp_mode" = "rgb_band", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "r_lo" = 140, "r_hi" = 255, "g_lo" = 0, "g_hi" = 60, "b_lo" = 0, "b_hi" = 60))
    if(!vec_matches_list)
        nt_save_render_failure(C, "2962374_fail", d_eq["summary"], "vector_matches_list", list("cmp_mode" = "strip_tol", "x1" = 33, "y1" = 65, "x2" = 97, "y2" = 65, "w" = 32, "h" = 32, "tol" = 8))

    CHECK_EQ(list_red > 20, 1)
    CHECK_EQ(vec_red > 20, 1)
    CHECK_EQ(vec_matches_list, 1)
    nt_w5_cleanup(C)
#endif

// ---------------------------------------------------------------------------
// 2971225 (516.1662 -> 516.1663) & 2653873 (H 514.1547): SEE_BLACKNESS | SEE_PIXELS plane occlusion
// ---------------------------------------------------------------------------
/proc/check_w5_sight_blackness_plane()
    var/client/C = nt_client

    // Move local world turfs to plane -1 so only SEE_BLACKNESS / SEE_PIXELS squares draw on plane 0
    for(var/turf/T in block(locate(7, 7, 1), locate(15, 15, 1)))
        T.plane = -1

    // Recolor blackness plane master (plane 0) to blue (#0000ff) so blackness is distinct from black turfs
    var/obj/nt_w5_fixture/pm_blk = new()
    pm_blk.plane = 0
    pm_blk.appearance_flags = PLANE_MASTER
    pm_blk.screen_loc = "1,1"
    pm_blk.color = list(1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1, 0,0,1,0)

    // Keep 10x10 black HUD gutter backers behind the two 8x8 corner swatches on plane 50
    var/obj/nt_w5_fixture/gut_tl = new()
    gut_tl.icon = nt_icon_box(1, 23, 10, 32, "#000000")
    gut_tl.plane = 50
    gut_tl.screen_loc = "1,5"

    var/obj/nt_w5_fixture/gut_br = new()
    gut_br.icon = nt_icon_box(23, 1, 32, 10, "#000000")
    gut_br.plane = 50
    gut_br.screen_loc = "5,1"

    C.screen += list(pm_blk, gut_tl, gut_br)

    // Visible green marker east of mob at (12,11,1) on plane -1
    var/obj/nt_w5_fixture/vis_g = new(locate(12, 11, 1))
    vis_g.icon = nt_icon_solid("#00ff00")
    vis_g.plane = -1

    // Opaque walls blocking north (11,13..14) and west (8..9,11) tiles
    var/turf/wall_n = locate(11, 12, 1)
    var/turf/wall_nw = locate(10, 12, 1)
    var/turf/wall_w = locate(10, 11, 1)
    wall_n.opacity = 1
    wall_nw.opacity = 1
    wall_w.opacity = 1
    for(var/turf/WT in list(wall_n, wall_nw, wall_w))
        var/obj/nt_w5_fixture/wo = new(WT)
        wo.icon = nt_icon_solid("#808080")
        wo.plane = -1

    // Hidden red markers behind walls on north/west edges and one tile past each edge
    for(var/turf/HT in list(locate(11, 13, 1), locate(11, 14, 1), locate(9, 11, 1), locate(8, 11, 1)))
        var/obj/nt_w5_fixture/hr = new(HT)
        hr.icon = nt_icon_solid("#ff0000")
        hr.plane = -1

    C.mob.sight = SEE_BLACKNESS | SEE_PIXELS
    C.mob.see_in_dark = 8

    // Step 1: pixel shift away from north/west edges (+12x, -12y) so tiles (9,11) and (11,13) clip at west/north edges
    C.pixel_x = 12
    C.pixel_y = -12
    var/icon/I1 = nt_w5_capture(C, "2971225_away", "blackness covers clipped north and west edge tiles")
    // Clipped west tile (9,11) -> x=1..20, y=77..108; clipped north tile (11,13) -> x=53..84, y=141..160
    var/occ_w_red = nt_w5_count_pixels(I1, 2, 82, 16, 20, "red")
    var/occ_w_blue = nt_w5_count_pixels(I1, 2, 82, 16, 20, "blue")
    var/occ_n_red = nt_w5_count_pixels(I1, 56, 144, 24, 14, "red")
    var/occ_n_blue = nt_w5_count_pixels(I1, 56, 144, 24, 14, "blue")
    var/vis_green = nt_w5_count_pixels(I1, 90, 84, 16, 16, "green")
    if(occ_w_red != 0 || occ_w_blue <= 200)
        nt_save_render_failure(C, "2971225_west_fail", "ow_r=[occ_w_red] ow_b=[occ_w_blue]", "clipped_west_occluded_blue", list("cmp_mode" = "solid", "x1" = 2, "y1" = 82, "w" = 16, "h" = 20, "expected_hex" = "#0000ff"))
    if(occ_n_red != 0 || occ_n_blue <= 200)
        nt_save_render_failure(C, "2971225_north_fail", "on_r=[occ_n_red] on_b=[occ_n_blue]", "clipped_north_occluded_blue", list("cmp_mode" = "solid", "x1" = 56, "y1" = 144, "w" = 24, "h" = 14, "expected_hex" = "#0000ff"))
    if(vis_green <= 150)
        nt_save_render_failure(C, "2971225_vis_fail", "vis_g=[vis_green]", "visible_tile_green", list("cmp_mode" = "solid", "x1" = 90, "y1" = 84, "w" = 16, "h" = 16, "expected_hex" = "#00ff00"))

    // Step 2: pixel shift towards north/west edges (-12x, +12y) so tiles (8,11) and (11,14) enter at west/north edges
    C.pixel_x = -12
    C.pixel_y = 12
    var/icon/I2 = nt_w5_capture(C, "2971225_toward", "blackness covers newly entering north and west edge tiles")
    // Entering west tile (8,11) -> x=1..12, y=53..84; entering north tile (11,14) -> x=77..108, y=149..160
    var/ent_w_red = nt_w5_count_pixels(I2, 2, 58, 9, 20, "red")
    var/ent_w_blue = nt_w5_count_pixels(I2, 2, 58, 9, 20, "blue")
    var/ent_n_red = nt_w5_count_pixels(I2, 82, 150, 20, 9, "red")
    var/ent_n_blue = nt_w5_count_pixels(I2, 82, 150, 20, 9, "blue")
    if(ent_w_red != 0 || ent_w_blue <= 100)
        nt_save_render_failure(C, "2971225_ent_w_fail", "ew_r=[ent_w_red] ew_b=[ent_w_blue]", "entering_west_occluded_blue", list("cmp_mode" = "solid", "x1" = 2, "y1" = 58, "w" = 9, "h" = 20, "expected_hex" = "#0000ff"))
    if(ent_n_red != 0 || ent_n_blue <= 100)
        nt_save_render_failure(C, "2971225_ent_n_fail", "en_r=[ent_n_red] en_b=[ent_n_blue]", "entering_north_occluded_blue", list("cmp_mode" = "solid", "x1" = 82, "y1" = 150, "w" = 20, "h" = 9, "expected_hex" = "#0000ff"))

    // Step 3 (negative control): clear north wall opacity -> red marker at (11,13) becomes visible
    C.pixel_x = 0
    C.pixel_y = 0
    wall_n.opacity = 0
    var/icon/I3 = nt_w5_capture(C, "2971225_open", "clearing opacity reveals red marker behind wall")
    var/open_red = nt_w5_count_pixels(I3, 70, 132, 24, 24, "red")
    if(open_red <= 150)
        nt_save_render_failure(C, "2971225_open_fail", "open_red=[open_red]", "red_revealed_when_open", list("cmp_mode" = "solid", "x1" = 70, "y1" = 132, "w" = 24, "h" = 24, "expected_hex" = "#ff0000"))

    CHECK_EQ(occ_w_red, 0)
    CHECK_EQ(occ_w_blue > 200, 1)
    CHECK_EQ(occ_n_red, 0)
    CHECK_EQ(occ_n_blue > 200, 1)
    CHECK_EQ(vis_green > 150, 1)
    CHECK_EQ(ent_w_red, 0)
    CHECK_EQ(ent_w_blue > 100, 1)
    CHECK_EQ(ent_n_red, 0)
    CHECK_EQ(ent_n_blue > 100, 1)
    CHECK_EQ(open_red > 150, 1)
    nt_w5_cleanup(C)

// ---------------------------------------------------------------------------
// 2913984 (H 515.1632): Relayed 2x scaled plane master preserves full scaled extent
// ---------------------------------------------------------------------------
/proc/check_w5_plane_scaled_relay()
    var/client/C = nt_client

    // World red marker on plane 25 at center (11,11,1) -> (3,3) [65..96, 65..96]
    // Under 2x scale around viewport center (80,80), 32x32 center expands to 64x64 [49..112, 49..112]; sample 60x60 interior [51..110, 51..110]
    var/obj/nt_w5_fixture/src_red = new(locate(11, 11, 1))
    src_red.icon = nt_icon_solid("#ff0000")
    src_red.plane = 25

    // Scaled plane master rendered into hidden *w5_sc2
    var/obj/nt_w5_fixture/pm_sc = new()
    pm_sc.plane = 25
    pm_sc.appearance_flags = PLANE_MASTER
    pm_sc.transform = matrix().Scale(2)
    pm_sc.render_target = "*w5_sc2"
    pm_sc.screen_loc = "1,1"

    // Relay onto plane 26 display master
    var/obj/nt_w5_fixture/rel = new()
    rel.plane = 26
    rel.screen_loc = "1,1"
    rel.render_source = "*w5_sc2"

    var/obj/nt_w5_fixture/pm_out = new()
    pm_out.plane = 26
    pm_out.appearance_flags = PLANE_MASTER
    pm_out.screen_loc = "1,1"

    C.screen += list(pm_sc, rel, pm_out)
    var/icon/I1 = nt_w5_capture(C, "2913984_relayed", "relayed 2x scaled plane master spans 60x60 interior without cropping")
    var/list/d1 = list()
    var/relayed_60 = nt_region_solid(I1, 51, 51, 60, 60, "#ff0000", d1)
    var/outer_black = nt_region_solid(I1, 20, 65, 20, 32, "#000000", null)
    if(!relayed_60)
        nt_save_render_failure(C, "2913984_center_fail", d1["summary"], "scaled_60x60_interior_red", list("cmp_mode" = "solid", "x1" = 51, "y1" = 51, "w" = 60, "h" = 60, "expected_hex" = "#ff0000"))
    if(!outer_black)
        nt_save_render_failure(C, "2913984_outer_fail", "outer_black=0", "outer_flank_black", list("cmp_mode" = "solid", "x1" = 20, "y1" = 65, "w" = 20, "h" = 32, "expected_hex" = "#000000"))

    // Negative control: remove relay -> 60x60 interior returns to black
    C.screen -= rel
    var/icon/I2 = nt_w5_capture(C, "2913984_norel", "removing relay clears scaled output")
    var/cleared_black = nt_region_solid(I2, 51, 51, 60, 60, "#000000", null)
    if(!cleared_black)
        nt_save_render_failure(C, "2913984_clear_fail", "cleared_black=0", "center_cleared_black", list("cmp_mode" = "solid", "x1" = 51, "y1" = 51, "w" = 60, "h" = 60, "expected_hex" = "#000000"))

    CHECK_EQ(relayed_60, 1)
    CHECK_EQ(outer_black, 1)
    CHECK_EQ(cleared_black, 1)
    nt_w5_cleanup(C)

// ---------------------------------------------------------------------------
// 2904735 (H 515.1622): VIS_INHERIT_ID child in vis_contents still renders particles
// ---------------------------------------------------------------------------
/proc/check_w5_particles_inherit_id()
    var/client/C = nt_client
    nt_w5_init_particle_rscs()

    // Control parent on (2,3) [33,65] with child WITHOUT VIS_INHERIT_ID
    var/obj/nt_w5_fixture/p_ctrl = new()
    p_ctrl.plane = 50
    p_ctrl.screen_loc = "2,3"
    var/obj/nt_w5_fixture/c_ctrl = new()
    c_ctrl.vis_flags = VIS_INHERIT_PLANE
    var/particles/nt_w5_base/pc1 = new()
    pc1.icon = nt_w5_rsc_sq_red
    c_ctrl.particles = pc1
    p_ctrl.vis_contents += c_ctrl

    // Subject parent on (4,3) [97,65] with child WITH VIS_INHERIT_ID
    var/obj/nt_w5_fixture/p_subj = new()
    p_subj.plane = 50
    p_subj.screen_loc = "4,3"
    var/obj/nt_w5_fixture/c_subj = new()
    c_subj.vis_flags = VIS_INHERIT_PLANE | VIS_INHERIT_ID
    var/particles/nt_w5_base/pc2 = new()
    pc2.icon = nt_w5_rsc_sq_red
    c_subj.particles = pc2
    p_subj.vis_contents += c_subj

    C.screen += list(p_ctrl, p_subj)
    sleep(3)

    var/icon/I = nt_w5_capture(C, "2904735_inherit_id", "VIS_INHERIT_ID child displays particles")
    var/ctrl_red = nt_w5_count_pixels(I, 33, 65, 32, 32, "red")
    var/subj_red = nt_w5_count_pixels(I, 97, 65, 32, 32, "red")
    var/list/d_eq = list()
    var/matches_ctrl = nt_strips_match_tol(I, 33, 65, 97, 65, 32, 32, 8, d_eq)
    if(ctrl_red <= 100)
        nt_save_render_failure(C, "2904735_ctrl_fail", "ctrl=[ctrl_red]", "ctrl_particles_red_present", list("cmp_mode" = "rgb_band", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "r_lo" = 140, "r_hi" = 255, "g_lo" = 0, "g_hi" = 60, "b_lo" = 0, "b_hi" = 60))
    if(subj_red <= 100)
        nt_save_render_failure(C, "2904735_subj_fail", "subj=[subj_red]", "subj_particles_red_present", list("cmp_mode" = "rgb_band", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "r_lo" = 140, "r_hi" = 255, "g_lo" = 0, "g_hi" = 60, "b_lo" = 0, "b_hi" = 60))
    if(!matches_ctrl)
        nt_save_render_failure(C, "2904735_fail", d_eq["summary"], "vis_inherit_id_particles_match_ctrl", list("cmp_mode" = "strip_tol", "x1" = 33, "y1" = 65, "x2" = 97, "y2" = 65, "w" = 32, "h" = 32, "tol" = 8))

    CHECK_EQ(ctrl_red > 100, 1)
    CHECK_EQ(subj_red > 100, 1)
    CHECK_EQ(matches_ctrl, 1)
    nt_w5_cleanup(C)

// ---------------------------------------------------------------------------
// 2904211 (H 515.1622): Negative particle growth renders initially, then disappears at zero instead of flipping
// ---------------------------------------------------------------------------
/proc/check_w5_particles_shrink()
    var/client/C = nt_client
    nt_w5_init_particle_rscs()

    // Slow negative grow (-0.1 per tick -> shrinks from 1.0 to 0 in ~10 ticks) so red is witnessed first before disappearing
    var/obj/nt_w5_fixture/em = new()
    em.plane = 50
    em.screen_loc = "3,3"
    var/particles/nt_w5_base/ps = new()
    ps.icon = nt_w5_rsc_full_red
    ps.count = 1
    ps.spawning = 1
    ps.lifespan = 60
    ps.grow = list(-0.1, -0.1)
    em.particles = ps

    // Matched nonshrinking green control on (1,3) [1,65] with same lifespan=60
    var/obj/nt_w5_fixture/ctrl = new()
    ctrl.plane = 50
    ctrl.screen_loc = "1,3"
    var/particles/nt_w5_base/pc = new()
    pc.icon = nt_w5_rsc_full_green
    pc.count = 1
    pc.spawning = 1
    pc.lifespan = 60
    ctrl.particles = pc

    C.screen += list(em, ctrl)
    sleep(1)
    ps.spawning = 0
    pc.spawning = 0

    // Witness BOTH initial red shrinking particle AND nonshrinking green control alive first
    var/icon/I1 = nt_w5_capture(C, "2904211_init", "shrinking red particle and green control both render initially")
    var/ctrl_green = nt_w5_count_pixels(I1, 1, 65, 32, 32, "green")
    var/init_red = nt_w5_count_pixels(I1, 65, 65, 32, 32, "red")
    if(ctrl_green <= 100)
        nt_save_render_failure(C, "2904211_ctrl1_fail", "ctrl_green=[ctrl_green]", "ctrl_green_alive_init", list("cmp_mode" = "rgb_band", "x1" = 1, "y1" = 65, "w" = 32, "h" = 32, "r_lo" = 0, "r_hi" = 60, "g_lo" = 140, "g_hi" = 255, "b_lo" = 0, "b_hi" = 60))
    if(init_red <= 100)
        nt_save_render_failure(C, "2904211_init_red_fail", "init_red=[init_red]", "shrinking_red_witnessed_initially", list("cmp_mode" = "rgb_band", "x1" = 65, "y1" = 65, "w" = 32, "h" = 32, "r_lo" = 140, "r_hi" = 255, "g_lo" = 0, "g_hi" = 60, "b_lo" = 0, "b_hi" = 60))

    // Wait 18 ticks (well past scale=0 at ~10 ticks, still well within lifespan=60!)
    sleep(18)
    var/icon/I2 = nt_w5_capture(C, "2904211_gone", "shrunk particle disappears while green control remains")
    var/ctrl_still_green = nt_w5_count_pixels(I2, 1, 65, 32, 32, "green")
    var/shrunk_red = nt_w5_count_pixels(I2, 49, 49, 64, 64, "red")
    if(ctrl_still_green <= 100)
        nt_save_render_failure(C, "2904211_ctrl2_fail", "ctrl_still_green=[ctrl_still_green]", "ctrl_green_still_alive", list("cmp_mode" = "rgb_band", "x1" = 1, "y1" = 65, "w" = 32, "h" = 32, "r_lo" = 0, "r_hi" = 60, "g_lo" = 140, "g_hi" = 255, "b_lo" = 0, "b_hi" = 60))
    if(shrunk_red != 0)
        nt_save_render_failure(C, "2904211_gone_fail", "shrunk_red=[shrunk_red]", "shrunk_particle_absent", list("cmp_mode" = "solid", "x1" = 49, "y1" = 49, "w" = 64, "h" = 64, "expected_hex" = "#000000"))

    CHECK_EQ(ctrl_green > 100, 1)
    CHECK_EQ(init_red > 100, 1)
    CHECK_EQ(ctrl_still_green > 100, 1)
    CHECK_EQ(shrunk_red, 0)
    nt_w5_cleanup(C)

// ---------------------------------------------------------------------------
// 2876034 (H 515.1609): displace filter using rotated render_source shifts seam and matches direct peer
// ---------------------------------------------------------------------------
/proc/check_w5_filter_displace_render_source()
    var/client/C = nt_client
    var/icon/split_ico = nt_w5_icon_split_v("#ff0000", "#0000ff")
    // Orientation 0 deg: +Y push (#80ff80) in top half (y=17..32) pulls red across the y=16/17 seam into y=81..86
    var/icon/disp_0 = nt_icon_solid("#808080")
    disp_0.DrawBox("#80ff80", 1, 17, 32, 32)
    // Orientation 90 deg CW: top half rotates to right half (x=17..32, y=1..32)
    var/icon/disp_90 = nt_icon_solid("#808080")
    disp_90.DrawBox("#80ff80", 17, 1, 32, 32)

    // Unfiltered control on (1,3) [1..32, 65..96] -> seam y=81..84 stays solid blue
    var/obj/nt_w5_fixture/unfilt = new()
    unfilt.icon = split_ico
    unfilt.plane = 50
    unfilt.screen_loc = "1,3"

    // Direct icon displace peer on (3,3) [65..96, 65..96]
    var/obj/nt_w5_fixture/peer = new()
    peer.icon = split_ico
    peer.plane = 50
    peer.screen_loc = "3,3"
    peer.filters = filter(type = "displace", size = 6, icon = disp_0)

    // render_source displace subject on (5,3) [129..160, 65..96] with KEEP_APART render_target in vis_contents
    var/obj/nt_w5_fixture/subj = new()
    subj.icon = split_ico
    subj.plane = 50
    subj.screen_loc = "5,3"
    var/obj/nt_w5_fixture/swirl = new()
    swirl.icon = disp_0
    swirl.vis_flags = VIS_INHERIT_PLANE
    swirl.appearance_flags = KEEP_APART
    swirl.render_target = "*w5_swirl"
    subj.vis_contents += swirl
    subj.filters = filter(type = "displace", size = 6, render_source = "*w5_swirl")

    C.screen += list(unfilt, peer, subj)

    // Orientation 1 (0 deg): unfiltered seam is blue, displaced subject seam is pulled red and matches direct peer
    var/icon/I1 = nt_w5_capture(C, "2876034_rot0", "0-deg render_source displace shifts seam red matching direct peer")
    var/unfilt_seam_blue = nt_region_solid(I1, 1, 81, 32, 4, "#0000ff", null)
    var/subj_seam_red_0 = nt_region_solid(I1, 129, 81, 32, 4, "#ff0000", null)
    var/list/d0 = list()
    var/matches_peer_0 = nt_regions_match(I1, 65, 65, 129, 65, 32, 32, d0)
    if(!unfilt_seam_blue)
        nt_save_render_failure(C, "2876034_unfilt_fail", "unfilt_seam_blue=0", "unfiltered_seam_blue", list("cmp_mode" = "solid", "x1" = 1, "y1" = 81, "w" = 32, "h" = 4, "expected_hex" = "#0000ff"))
    if(!subj_seam_red_0)
        nt_save_render_failure(C, "2876034_seam0_fail", "subj_seam_red_0=0", "displaced_0deg_seam_red", list("cmp_mode" = "solid", "x1" = 129, "y1" = 81, "w" = 32, "h" = 4, "expected_hex" = "#ff0000"))
    if(!matches_peer_0)
        nt_save_render_failure(C, "2876034_peer0_fail", d0["summary"], "displace_rs_0deg_matches_direct", list("cmp_mode" = "regions_match", "x1" = 65, "y1" = 65, "x2" = 129, "y2" = 65, "w" = 32, "h" = 32))

    // Orientation 2 (90 deg CW): rotate swirl render_target and update direct peer to disp_90
    swirl.transform = matrix().Turn(90)
    peer.filters = filter(type = "displace", size = 6, icon = disp_90)
    var/icon/I2 = nt_w5_capture(C, "2876034_rot90", "90-deg rotated render_source shifts right seam red and keeps left seam blue")
    var/subj_left_blue_90 = nt_region_solid(I2, 129, 81, 12, 4, "#0000ff", null)
    var/subj_right_red_90 = nt_region_solid(I2, 149, 81, 12, 4, "#ff0000", null)
    var/list/d90 = list()
    var/matches_peer_90 = nt_strips_match_tol(I2, 65, 65, 129, 65, 32, 32, 6, d90)
    if(!subj_left_blue_90)
        nt_save_render_failure(C, "2876034_l90_fail", "subj_left_blue_90=0", "rotated_90_left_seam_blue", list("cmp_mode" = "solid", "x1" = 129, "y1" = 81, "w" = 12, "h" = 4, "expected_hex" = "#0000ff"))
    if(!subj_right_red_90)
        nt_save_render_failure(C, "2876034_r90_fail", "subj_right_red_90=0", "rotated_90_right_seam_red", list("cmp_mode" = "solid", "x1" = 149, "y1" = 81, "w" = 12, "h" = 4, "expected_hex" = "#ff0000"))
    if(!matches_peer_90)
        nt_save_render_failure(C, "2876034_peer90_fail", d90["summary"], "displace_rs_90deg_matches_direct", list("cmp_mode" = "strip_tol", "x1" = 65, "y1" = 65, "x2" = 129, "y2" = 65, "w" = 32, "h" = 32, "tol" = 6))

    CHECK_EQ(unfilt_seam_blue, 1)
    CHECK_EQ(subj_seam_red_0, 1)
    CHECK_EQ(matches_peer_0, 1)
    CHECK_EQ(subj_left_blue_90, 1)
    CHECK_EQ(subj_right_red_90, 1)
    CHECK_EQ(matches_peer_90, 1)
    nt_w5_cleanup(C)

// ---------------------------------------------------------------------------
// 2869052 (H 515.1607): Rapidly changing count on gradient particles keeps client responsive
// ---------------------------------------------------------------------------
/proc/check_w5_particles_count_gradient()
    var/client/C = nt_client
    nt_w5_init_particle_rscs()

    var/obj/nt_w5_fixture/em = new()
    em.plane = 50
    em.screen_loc = "2,3"
    var/particles/nt_w5_base/pg = new()
    pg.icon = nt_w5_rsc_dot_white
    pg.gradient = list(0, "#ff0000", 1, "#00ff00")
    pg.color_change = 0.05
    pg.count = 4
    pg.spawning = 4
    pg.lifespan = 20
    em.particles = pg

    C.screen += em
    var/list/counts = list(12, 0, 20, 3, 15, 1, 25, 5, 0, 10)
    for(var/n in counts)
        pg.count = n
        sleep(world.tick_lag)

    var/icon/I1 = nt_w5_capture(C, "2869052_grad_1", "gradient particle count mutations leave client alive")
    var/slot_empty = nt_region_solid(I1, 97, 65, 32, 32, "#000000", null)
    var/part_px = nt_w5_count_pixels(I1, 33, 65, 32, 32, "any")
    if(!slot_empty)
        nt_save_render_failure(C, "2869052_slot_fail", "slot_empty=0", "marker_slot_initially_black", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#000000"))
    if(part_px <= 10)
        nt_save_render_failure(C, "2869052_part_fail", "part_px=[part_px]", "gradient_particles_visible", list("cmp_mode" = "rgb_band", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "r_lo" = 40, "r_hi" = 255, "g_lo" = 0, "g_hi" = 255, "b_lo" = 0, "b_hi" = 40))

    // Add a follow-up blue marker on (4,3) [97,65] to prove continued rendering
    var/obj/nt_w5_fixture/after = new()
    after.icon = nt_icon_solid("#0000ff")
    after.plane = 50
    after.screen_loc = "4,3"
    C.screen += after
    var/icon/I2 = nt_w5_capture(C, "2869052_grad_2", "follow-up blue marker renders after count churn")
    var/after_blue = nt_region_solid(I2, 97, 65, 32, 32, "#0000ff", null)
    if(!after_blue)
        nt_save_render_failure(C, "2869052_step2_fail", "after_blue=0", "followup_blue_marker", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#0000ff"))

    CHECK_EQ(slot_empty, 1)
    CHECK_EQ(part_px > 10, 1)
    CHECK_EQ(after_blue, 1)
    nt_w5_cleanup(C)

// ---------------------------------------------------------------------------
// 2748939 (H 514.1572): Icon particles layer by Z coordinate regardless of spawn order or color
// ---------------------------------------------------------------------------
/proc/check_w5_particles_depth()
    var/client/C = nt_client
    nt_w5_init_particle_rscs()

    // Phase 1: blue at Z=5 vs red at Z=20 in both spawn orders -> Z=5 blue wins in both; unoccluded Z=20 red control visible
    var/obj/nt_w5_fixture/em_a = new()
    em_a.plane = 50
    em_a.screen_loc = "1,3"
    var/particles/nt_w5_base/pa = new()
    pa.icon = nt_w5_rsc_sq_white
    pa.count = 1
    pa.spawning = 1
    pa.lifespan = 60
    pa.color = "#0000ff"
    pa.position = list(0, 0, 5)
    em_a.particles = pa

    var/obj/nt_w5_fixture/em_b = new()
    em_b.plane = 50
    em_b.screen_loc = "5,3"
    var/particles/nt_w5_base/pb = new()
    pb.icon = nt_w5_rsc_sq_white
    pb.count = 1
    pb.spawning = 1
    pb.lifespan = 60
    pb.color = "#ff0000"
    pb.position = list(0, 0, 20)
    em_b.particles = pb

    var/obj/nt_w5_fixture/em_c = new()
    em_c.plane = 50
    em_c.screen_loc = "3,3"
    var/particles/nt_w5_base/pc = new()
    pc.icon = nt_w5_rsc_sq_white
    pc.count = 1
    pc.spawning = 1
    pc.lifespan = 60
    pc.color = "#ff0000"
    pc.position = list(0, 0, 20)
    em_c.particles = pc

    C.screen += list(em_a, em_b, em_c)
    sleep(3)
    pa.color = "#ff0000"
    pa.position = list(0, 0, 20)
    pa.count = 2
    pb.color = "#0000ff"
    pb.position = list(0, 0, 5)
    pb.count = 2
    sleep(3)
    pa.spawning = 0
    pb.spawning = 0
    pc.spawning = 0

    var/icon/I1 = nt_w5_capture(C, "2748939_depth_blue_front", "nearer-Z blue particle renders in front regardless of birth order")
    var/a_blue = nt_w5_count_pixels(I1, 9, 73, 16, 16, "blue")
    var/b_blue = nt_w5_count_pixels(I1, 137, 73, 16, 16, "blue")
    var/a_red = nt_w5_count_pixels(I1, 9, 73, 16, 16, "red")
    var/b_red = nt_w5_count_pixels(I1, 137, 73, 16, 16, "red")
    var/c_red = nt_w5_count_pixels(I1, 73, 73, 16, 16, "red")
    if(a_blue <= 150 || a_red != 0)
        nt_save_render_failure(C, "2748939_a_fail", "a=([a_blue],[a_red])", "nearer_z_blue_in_front_order_a", list("cmp_mode" = "solid", "x1" = 9, "y1" = 73, "w" = 16, "h" = 16, "expected_hex" = "#0000ff"))
    if(b_blue <= 150 || b_red != 0)
        nt_save_render_failure(C, "2748939_b_fail", "b=([b_blue],[b_red])", "nearer_z_blue_in_front_order_b", list("cmp_mode" = "solid", "x1" = 137, "y1" = 73, "w" = 16, "h" = 16, "expected_hex" = "#0000ff"))
    if(c_red <= 150)
        nt_save_render_failure(C, "2748939_ctrl_fail", "c_r=[c_red]", "far_z_red_control_visible", list("cmp_mode" = "solid", "x1" = 73, "y1" = 73, "w" = 16, "h" = 16, "expected_hex" = "#ff0000"))

    // Phase 2: swap colors across depths (red at Z=5, blue at Z=20) in both spawn orders -> Z=5 red wins in both!
    C.screen -= list(em_a, em_b, em_c)
    del(em_a)
    del(em_b)
    del(em_c)

    var/obj/nt_w5_fixture/em_d = new()
    em_d.plane = 50
    em_d.screen_loc = "1,3"
    var/particles/nt_w5_base/pd = new()
    pd.icon = nt_w5_rsc_sq_white
    pd.count = 1
    pd.spawning = 1
    pd.lifespan = 60
    pd.color = "#ff0000"
    pd.position = list(0, 0, 5)
    em_d.particles = pd

    var/obj/nt_w5_fixture/em_e = new()
    em_e.plane = 50
    em_e.screen_loc = "5,3"
    var/particles/nt_w5_base/pe = new()
    pe.icon = nt_w5_rsc_sq_white
    pe.count = 1
    pe.spawning = 1
    pe.lifespan = 60
    pe.color = "#0000ff"
    pe.position = list(0, 0, 20)
    em_e.particles = pe

    C.screen += list(em_d, em_e)
    sleep(3)
    pd.color = "#0000ff"
    pd.position = list(0, 0, 20)
    pd.count = 2
    pe.color = "#ff0000"
    pe.position = list(0, 0, 5)
    pe.count = 2
    sleep(3)
    pd.spawning = 0
    pe.spawning = 0

    var/icon/I2 = nt_w5_capture(C, "2748939_depth_red_front", "swapped nearer-Z red particle renders in front regardless of birth order")
    var/d_red = nt_w5_count_pixels(I2, 9, 73, 16, 16, "red")
    var/e_red = nt_w5_count_pixels(I2, 137, 73, 16, 16, "red")
    var/d_blue = nt_w5_count_pixels(I2, 9, 73, 16, 16, "blue")
    var/e_blue = nt_w5_count_pixels(I2, 137, 73, 16, 16, "blue")
    if(d_red <= 150 || d_blue != 0)
        nt_save_render_failure(C, "2748939_d_fail", "d=([d_red],[d_blue])", "nearer_z_red_in_front_order_d", list("cmp_mode" = "solid", "x1" = 9, "y1" = 73, "w" = 16, "h" = 16, "expected_hex" = "#ff0000"))
    if(e_red <= 150 || e_blue != 0)
        nt_save_render_failure(C, "2748939_e_fail", "e=([e_red],[e_blue])", "nearer_z_red_in_front_order_e", list("cmp_mode" = "solid", "x1" = 137, "y1" = 73, "w" = 16, "h" = 16, "expected_hex" = "#ff0000"))

    CHECK_EQ(a_blue > 150, 1)
    CHECK_EQ(b_blue > 150, 1)
    CHECK_EQ(a_red, 0)
    CHECK_EQ(b_red, 0)
    CHECK_EQ(c_red > 150, 1)
    CHECK_EQ(d_red > 150, 1)
    CHECK_EQ(e_red > 150, 1)
    CHECK_EQ(d_blue, 0)
    CHECK_EQ(e_blue, 0)
    nt_w5_cleanup(C)

// ---------------------------------------------------------------------------
// 2748782 (H 514.1572): particles.transform /matrix identity & 90-degree rotation match non-transposed axes
// ---------------------------------------------------------------------------
/proc/check_w5_particles_identity()
    var/client/C = nt_client
    nt_w5_init_particle_rscs()

    // Untransformed control on (1,3) [1,65] with position (+8, 0, 0) -> x=21..28, y=77..84
    var/obj/nt_w5_fixture/p_none = new()
    p_none.plane = 50
    p_none.screen_loc = "1,3"
    var/particles/nt_w5_base/pn = new()
    pn.icon = nt_w5_rsc_dot_red
    pn.position = list(8, 0, 0)
    p_none.particles = pn

    // Identity /matrix on (3,3) [65,65] with position (+8, 0, 0) -> must match p_none
    var/obj/nt_w5_fixture/p_id = new()
    p_id.plane = 50
    p_id.screen_loc = "3,3"
    var/particles/nt_w5_base/pi = new()
    pi.icon = nt_w5_rsc_dot_red
    pi.position = list(8, 0, 0)
    pi.transform = matrix(1, 0, 0, 0, 1, 0)
    p_id.particles = pi

    // 90-degree rotation /matrix (a=0,b=-1,d=1,e=0) on (5,3) [129,65]:
    // Maps (+8, 0) -> (0, +8) [x=141..148, y=85..92]; transposed matrix would map (+8, 0) -> (0, -8) [y=69..76]
    var/obj/nt_w5_fixture/p_rot = new()
    p_rot.plane = 50
    p_rot.screen_loc = "5,3"
    var/particles/nt_w5_base/pr = new()
    pr.icon = nt_w5_rsc_dot_red
    pr.position = list(8, 0, 0)
    pr.transform = matrix(0, -1, 0, 1, 0, 0)
    p_rot.particles = pr

    C.screen += list(p_none, p_id, p_rot)
    sleep(3)

    var/icon/I = nt_w5_capture(C, "2748782_matrix", "identity /matrix matches untransformed and rotation maps (+8,0) to (0,+8)")
    var/none_red = nt_w5_count_pixels(I, 1, 65, 32, 32, "red")
    var/list/d_id = list()
    var/id_matches = nt_strips_match_tol(I, 1, 65, 65, 65, 32, 32, 8, d_id)
    var/rot_top_red = nt_w5_count_pixels(I, 140, 85, 10, 10, "red")
    var/rot_bot_clear = nt_region_solid(I, 140, 68, 10, 10, "#000000", null)
    if(none_red <= 20)
        nt_save_render_failure(C, "2748782_none_fail", "nr=[none_red]", "untransformed_particle_red", list("cmp_mode" = "rgb_band", "x1" = 1, "y1" = 65, "w" = 32, "h" = 32, "r_lo" = 140, "r_hi" = 255, "g_lo" = 0, "g_hi" = 60, "b_lo" = 0, "b_hi" = 60))
    if(!id_matches)
        nt_save_render_failure(C, "2748782_id_fail", d_id["summary"], "identity_matrix_matches_untransformed", list("cmp_mode" = "strip_tol", "x1" = 1, "y1" = 65, "x2" = 65, "y2" = 65, "w" = 32, "h" = 32, "tol" = 8))
    if(rot_top_red <= 20)
        nt_save_render_failure(C, "2748782_rot_top_fail", "top=[rot_top_red]", "rotated_particle_at_top", list("cmp_mode" = "rgb_band", "x1" = 140, "y1" = 85, "w" = 10, "h" = 10, "r_lo" = 140, "r_hi" = 255, "g_lo" = 0, "g_hi" = 60, "b_lo" = 0, "b_hi" = 60))
    if(!rot_bot_clear)
        nt_save_render_failure(C, "2748782_rot_bot_fail", "bot_clr=0", "transposed_bottom_slot_black", list("cmp_mode" = "solid", "x1" = 140, "y1" = 68, "w" = 10, "h" = 10, "expected_hex" = "#000000"))

    CHECK_EQ(none_red > 20, 1)
    CHECK_EQ(id_matches, 1)
    CHECK_EQ(rot_top_red > 20, 1)
    CHECK_EQ(rot_bot_clear, 1)
    nt_w5_cleanup(C)

// ---------------------------------------------------------------------------
// 2748410 (H 514.1572): Particles with KEEP_TOGETHER and overlay stay aligned at negative offset
// ---------------------------------------------------------------------------
/proc/check_w5_particles_group()
    var/client/C = nt_client
    nt_w5_init_particle_rscs()
    var/icon/ov_ico = nt_icon_box(1, 1, 8, 8, "#00ff00")

    // Ungrouped peer on (2,3) [33,65] with particle at position (-20, 0, 0) -> x ~ 21..28
    var/obj/nt_w5_fixture/peer = new()
    peer.icon = nt_icon_box(13, 13, 20, 20, "#0000ff")
    peer.plane = 50
    peer.screen_loc = "2,3"
    peer.overlays += ov_ico
    var/particles/nt_w5_base/pp = new()
    pp.icon = nt_w5_rsc_dot_red
    pp.position = list(-20, 0, 0)
    peer.particles = pp

    // KEEP_TOGETHER subject on (4,3) [97,65] with identical overlay and particle at (-20, 0, 0) -> x ~ 85..92
    var/obj/nt_w5_fixture/subj = new()
    subj.icon = nt_icon_box(13, 13, 20, 20, "#0000ff")
    subj.plane = 50
    subj.screen_loc = "4,3"
    subj.appearance_flags = KEEP_TOGETHER
    subj.overlays += ov_ico
    var/particles/nt_w5_base/ps = new()
    ps.icon = nt_w5_rsc_dot_red
    ps.position = list(-20, 0, 0)
    subj.particles = ps

    C.screen += list(peer, subj)
    sleep(3)

    var/icon/I = nt_w5_capture(C, "2748410_kt_part", "KEEP_TOGETHER + overlay preserves negative-offset particles")
    var/peer_red = nt_w5_count_pixels(I, 17, 65, 16, 32, "red")
    var/subj_red = nt_w5_count_pixels(I, 81, 65, 16, 32, "red")
    var/list/d_eq = list()
    var/matches_peer = nt_strips_match_tol(I, 17, 65, 81, 65, 48, 32, 8, d_eq)
    if(peer_red <= 20)
        nt_save_render_failure(C, "2748410_peer_fail", "pr=[peer_red]", "peer_offset_particle_red", list("cmp_mode" = "rgb_band", "x1" = 17, "y1" = 65, "w" = 16, "h" = 32, "r_lo" = 140, "r_hi" = 255, "g_lo" = 0, "g_hi" = 60, "b_lo" = 0, "b_hi" = 60))
    if(subj_red <= 20)
        nt_save_render_failure(C, "2748410_subj_fail", "sr=[subj_red]", "subj_offset_particle_red", list("cmp_mode" = "rgb_band", "x1" = 81, "y1" = 65, "w" = 16, "h" = 32, "r_lo" = 140, "r_hi" = 255, "g_lo" = 0, "g_hi" = 60, "b_lo" = 0, "b_hi" = 60))
    if(!matches_peer)
        nt_save_render_failure(C, "2748410_fail", d_eq["summary"], "kt_overlay_particles_aligned", list("cmp_mode" = "strip_tol", "x1" = 17, "y1" = 65, "x2" = 81, "y2" = 65, "w" = 48, "h" = 32, "tol" = 8))

    CHECK_EQ(peer_red > 20, 1)
    CHECK_EQ(subj_red > 20, 1)
    CHECK_EQ(matches_peer, 1)
    nt_w5_cleanup(C)

// ---------------------------------------------------------------------------
// 2747796 (H 514.1572): Reducing particles.count to 0 stops and clears particles
// ---------------------------------------------------------------------------
/proc/check_w5_particles_shrink_count()
    var/client/C = nt_client
    nt_w5_init_particle_rscs()

    var/obj/nt_w5_fixture/em = new()
    em.plane = 50
    em.screen_loc = "3,3"
    var/particles/nt_w5_base/ps = new()
    ps.icon = nt_w5_rsc_sq_red
    ps.count = 4
    ps.spawning = 4
    ps.lifespan = 3
    em.particles = ps

    C.screen += em
    sleep(3)
    var/icon/I1 = nt_w5_capture(C, "2747796_active", "particles active before count reduction")
    var/before_red = nt_w5_count_pixels(I1, 65, 65, 32, 32, "red")
    if(before_red <= 100)
        nt_save_render_failure(C, "2747796_before_fail", "before_red=[before_red]", "particles_active_initially", list("cmp_mode" = "rgb_band", "x1" = 65, "y1" = 65, "w" = 32, "h" = 32, "r_lo" = 140, "r_hi" = 255, "g_lo" = 0, "g_hi" = 60, "b_lo" = 0, "b_hi" = 60))

    // Lower count to 0 (leave spawning nonzero!) and wait past lifespan -> all particles must disappear
    ps.count = 0
    sleep(7)
    var/icon/I2 = nt_w5_capture(C, "2747796_zero", "particles vanish after reducing count to 0")
    var/list/d2 = list()
    var/after_black = nt_region_solid(I2, 65, 65, 32, 32, "#000000", d2)
    if(!after_black)
        nt_save_render_failure(C, "2747796_after_fail", d2["summary"], "particles_cleared_at_count_0", list("cmp_mode" = "solid", "x1" = 65, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#000000"))

    CHECK_EQ(before_red > 100, 1)
    CHECK_EQ(after_black, 1)
    nt_w5_cleanup(C)

// ---------------------------------------------------------------------------
// 2654961 (H 514.1547): Detaching particles in a static scene clears them passively (unchanged HUD swatches)
// ---------------------------------------------------------------------------
/proc/check_w5_particles_passive_detach()
    var/client/C = nt_client
    nt_w5_init_particle_rscs()

    var/obj/nt_w5_fixture/em = new(locate(11, 11, 1))
    var/particles/nt_w5_base/ps = new()
    ps.icon = nt_w5_rsc_sq_red
    em.particles = ps
    sleep(3)

    var/icon/I1 = nt_w5_capture(C, "2654961_attached", "particles visible before passive detach")
    var/before_red = nt_w5_count_pixels(I1, 65, 65, 32, 32, "red")
    if(before_red <= 100)
        nt_save_render_failure(C, "2654961_before_fail", "before_red=[before_red]", "particles_visible_before_detach", list("cmp_mode" = "rgb_band", "x1" = 65, "y1" = 65, "w" = 32, "h" = 32, "r_lo" = 140, "r_hi" = 255, "g_lo" = 0, "g_hi" = 60, "b_lo" = 0, "b_hi" = 60))

    // Detach particles passively with zero movement and unchanged HUD swatches (same-phase capture)
    em.particles = null
    var/icon/I2 = nt_w5_capture_same_phase(C, "2654961_passive", "detached particles clear passively without swatch change")
    var/list/d2 = list()
    var/passive_black = nt_region_solid(I2, 65, 65, 32, 32, "#000000", d2)
    if(!passive_black)
        nt_save_render_failure(C, "2654961_passive_fail", d2["summary"], "detached_particles_cleared_passively", list("cmp_mode" = "solid", "x1" = 65, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#000000"))

    // Force an explicit HUD redraw (swatch advance) and confirm tile stays black
    var/icon/I3 = nt_w5_capture(C, "2654961_forced", "tile stays black after explicit redraw")
    var/list/d3 = list()
    var/forced_black = nt_region_solid(I3, 65, 65, 32, 32, "#000000", d3)
    if(!forced_black)
        nt_save_render_failure(C, "2654961_forced_fail", d3["summary"], "detached_particles_stay_black", list("cmp_mode" = "solid", "x1" = 65, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#000000"))

    CHECK_EQ(before_red > 100, 1)
    CHECK_EQ(passive_black, 1)
    CHECK_EQ(forced_black, 1)
    nt_w5_cleanup(C)

// ---------------------------------------------------------------------------
// 2657989 (H 514.1549): Color filter matrix animates smoothly through red/blue midpoint
// ---------------------------------------------------------------------------
/proc/check_w5_filter_color_matrix_midpoint()
    var/client/C = nt_client
    var/list/m_red = list(1,0,0, 0,0,0, 0,0,0)
    var/list/m_blu = list(0,0,0, 0,0,0, 0,0,1)

    // Synchronized atom.color peer on (2,3) [33,65] and color-filter subject on (4,3) [97,65]
    var/obj/nt_w5_fixture/peer = new()
    peer.icon = nt_icon_solid("#ffffff")
    peer.plane = 50
    peer.screen_loc = "2,3"
    peer.color = m_red

    var/obj/nt_w5_fixture/subj = new()
    subj.icon = nt_icon_solid("#ffffff")
    subj.plane = 50
    subj.screen_loc = "4,3"
    subj.filters = filter(type = "color", color = m_red)

    C.screen += list(peer, subj)
    var/icon/I0 = nt_w5_capture(C, "2657989_init", "both start red under red color matrix")
    var/init_peer = nt_region_solid(I0, 33, 65, 32, 32, "#ff0000", null)
    var/init_subj = nt_region_solid(I0, 97, 65, 32, 32, "#ff0000", null)
    if(!init_peer)
        nt_save_render_failure(C, "2657989_init_p_fail", "init_peer=0", "peer_starts_red", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
    if(!init_subj)
        nt_save_render_failure(C, "2657989_init_s_fail", "init_subj=0", "subj_starts_red", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))

    // Animate both smoothly red -> blue -> red over 30 ticks per leg
    var/f_col = subj.filters[1]
    animate(peer, color = m_blu, time = 30, loop = -1)
    animate(color = m_red, time = 30)
    animate(f_col, color = m_blu, time = 30, loop = -1)
    animate(color = m_red, time = 30)

    var/deadline = world.time + 100
    var/found_mid = 0
    var/icon/Imid = null
    while(world.time <= deadline)
        var/list/m = list()
        var/icon/Ifrm = nt_render_capture(C, m, deadline)
        if(!Ifrm)
            nt_save_render_failure(C, "2657989_mid_err", "capture_error:[m["error"]]", "mid_capture", null, "")
            CRASH("mid capture failed: [m["error"]]")
        if(nt_w5_pixel_in_band(Ifrm, 48, 80, 64, 191, 0, 10, 64, 191))
            found_mid = 1
            Imid = Ifrm
            break
        sleep(world.tick_lag)

    var/list/ps = list()
    var/subj_mid_ok = (found_mid && nt_w5_pixel_in_band(Imid, 112, 80, 48, 207, 0, 10, 48, 207, ps))
    var/list/dm = list()
    var/mid_matches_peer = (found_mid && nt_strips_match_tol(Imid, 40, 72, 104, 72, 16, 16, 16, dm))
    if(!found_mid)
        nt_save_render_failure(C, "2657989_peer_mid_fail", "found_mid=0", "peer_reaches_red_blue_midpoint", list("cmp_mode" = "rgb_band", "x1" = 48, "y1" = 80, "w" = 1, "h" = 1, "r_lo" = 64, "r_hi" = 191, "g_lo" = 0, "g_hi" = 10, "b_lo" = 64, "b_hi" = 191))
    else
        if(!subj_mid_ok)
            nt_save_render_failure(C, "2657989_subj_mid_fail", ps["summary"], "subj_in_red_blue_midpoint", list("cmp_mode" = "rgb_band", "x1" = 112, "y1" = 80, "w" = 1, "h" = 1, "r_lo" = 48, "r_hi" = 207, "g_lo" = 0, "g_hi" = 10, "b_lo" = 48, "b_hi" = 207))
        if(!mid_matches_peer)
            nt_save_render_failure(C, "2657989_mid_fail", dm["summary"], "color_filter_matches_peer_midpoint", list("cmp_mode" = "strip_tol", "x1" = 40, "y1" = 72, "x2" = 104, "y2" = 72, "w" = 16, "h" = 16, "tol" = 16))

    CHECK_EQ(init_peer, 1)
    CHECK_EQ(init_subj, 1)
    CHECK_EQ(found_mid, 1)
    CHECK_EQ(subj_mid_ok, 1)
    CHECK_EQ(mid_matches_peer, 1)
    nt_w5_cleanup(C)

// ---------------------------------------------------------------------------
// 2657357 (H 514.1549): Animated alpha on KEEP_TOGETHER sprite to alpha=128 yields gray ~64
// ---------------------------------------------------------------------------
/proc/check_w5_color_group_fade_alpha()
    var/client/C = nt_client

    // Static ungrouped reference on (2,3) [33,65] at #808080, alpha=128 over black -> ~#404040 (64)
    var/obj/nt_w5_fixture/ref = new()
    ref.icon = nt_icon_solid("#808080")
    ref.alpha = 128
    ref.plane = 50
    ref.screen_loc = "2,3"

    // KEEP_TOGETHER subject on (4,3) [97,65] with overlay animated from alpha=255 -> 128
    var/obj/nt_w5_fixture/subj = new()
    subj.icon = nt_icon_solid("#808080")
    subj.alpha = 255
    subj.appearance_flags = KEEP_TOGETHER
    subj.plane = 50
    subj.screen_loc = "4,3"
    subj.overlays += nt_icon_box(1, 1, 8, 8, "#808080")

    C.screen += list(ref, subj)
    animate(subj, alpha = 128, time = 3)
    sleep(6)

    var/icon/I = nt_w5_capture(C, "2657357_fade", "animated KEEP_TOGETHER alpha=128 matches static ungrouped alpha")
    var/list/d_eq = list()
    var/matches_ref = nt_strips_match_tol(I, 33, 65, 97, 65, 32, 32, 6, d_eq)
    var/list/ps = list()
    var/not_bright = nt_w5_pixel_in_band(I, 112, 80, 54, 74, 54, 74, 54, 74, ps)
    if(!not_bright)
        nt_save_render_failure(C, "2657357_band_fail", ps["summary"], "fade_in_gray_64_band", list("cmp_mode" = "rgb_band", "x1" = 112, "y1" = 80, "w" = 1, "h" = 1, "r_lo" = 54, "r_hi" = 74, "g_lo" = 54, "g_hi" = 74, "b_lo" = 54, "b_hi" = 74))
    if(!matches_ref)
        nt_save_render_failure(C, "2657357_fail", d_eq["summary"], "fade_matches_static_ref", list("cmp_mode" = "strip_tol", "x1" = 33, "y1" = 65, "x2" = 97, "y2" = 65, "w" = 32, "h" = 32, "tol" = 6))

    CHECK_EQ(matches_ref, 1)
    CHECK_EQ(not_bright, 1)
    nt_w5_cleanup(C)

// ---------------------------------------------------------------------------
// 2697628 (H 514.1558): Alpha mask render_target with rotated overlay centers correctly
// ---------------------------------------------------------------------------
/proc/check_w5_filter_transformed_mask()
    var/client/C = nt_client

    // Horizontal 20x8 white bar (7..26, 13..20) rotated 90 deg -> vertical 8x20 bar (13..20, 7..26)
    var/icon/hbar = nt_icon_box(7, 13, 26, 20, "#ffffff")
    var/icon/vbar = nt_icon_box(13, 7, 20, 26, "#ffffff")

    // Direct pre-rotated mask reference on (2,3) [33,65]
    var/obj/nt_w5_fixture/ref = new()
    ref.icon = nt_icon_solid("#ff0000")
    ref.plane = 50
    ref.screen_loc = "2,3"
    ref.filters = filter(type = "alpha", icon = vbar)

    // Hidden KEEP_TOGETHER render_target carrying rotated overlay
    var/obj/nt_w5_fixture/slate = new()
    slate.plane = 50
    slate.screen_loc = "1,2"
    slate.appearance_flags = KEEP_TOGETHER
    slate.render_target = "*w5_tmask"
    var/image/ov = image(hbar)
    ov.transform = matrix().Turn(90)
    slate.overlays += ov

    // Subject on (4,3) [97,65] using *w5_tmask as alpha filter render_source
    var/obj/nt_w5_fixture/subj = new()
    subj.icon = nt_icon_solid("#ff0000")
    subj.plane = 50
    subj.screen_loc = "4,3"
    subj.filters = filter(type = "alpha", render_source = "*w5_tmask")

    C.screen += list(ref, slate, subj)
    var/icon/I = nt_w5_capture(C, "2697628_tmask", "transformed overlay render_target mask matches direct vertical mask")
    var/ref_ok = nt_region_solid(I, 45, 71, 8, 20, "#ff0000", null)
    var/list/d_eq = list()
    var/matches_ref = nt_strips_match_tol(I, 33, 65, 97, 65, 32, 32, 8, d_eq)
    if(!ref_ok)
        nt_save_render_failure(C, "2697628_ref_fail", "ref_ok=0", "ref_vertical_bar_red", list("cmp_mode" = "solid", "x1" = 45, "y1" = 71, "w" = 8, "h" = 20, "expected_hex" = "#ff0000"))
    if(!matches_ref)
        nt_save_render_failure(C, "2697628_fail", d_eq["summary"], "rotated_mask_centered", list("cmp_mode" = "strip_tol", "x1" = 33, "y1" = 65, "x2" = 97, "y2" = 65, "w" = 32, "h" = 32, "tol" = 8))

    CHECK_EQ(ref_ok, 1)
    CHECK_EQ(matches_ref, 1)
    nt_w5_cleanup(C)

// ---------------------------------------------------------------------------
// 2537237 (H 513.1507): Shared *-prefixed render_target overlay on vis_contents turf stays hidden
// ---------------------------------------------------------------------------
/proc/check_w5_target_shared_hidden_overlay()
    var/client/C = nt_client

    // Source turf at (15,15,1) (outside view) added into vis_contents of visible turf (10,11,1) -> (2,3) [33,65]
    var/turf/src_t = locate(15, 15, 1)
    var/obj/nt_w5_fixture/holder_a = new(src_t)
    var/obj/nt_w5_fixture/holder_b = new(src_t)
    var/image/hid_ov = image(nt_icon_solid("#ff0000"))
    hid_ov.render_target = "*w5_shared_hid"
    holder_a.overlays += hid_ov
    holder_b.overlays += hid_ov

    var/turf/dst_t = locate(10, 11, 1)
    dst_t.vis_contents += src_t

    // Consumer on (4,3) [97,65] displays *w5_shared_hid
    var/obj/nt_w5_fixture/cons = new()
    cons.plane = 50
    cons.screen_loc = "4,3"
    cons.render_source = "*w5_shared_hid"
    C.screen += cons

    var/icon/I = nt_w5_capture(C, "2537237_shared_hid", "shared hidden overlay stays invisible at source and draws on consumer")
    var/list/d_src = list()
    var/src_hidden = nt_region_solid(I, 33, 65, 32, 32, "#000000", d_src)
    var/list/d_cons = list()
    var/cons_red = nt_region_solid(I, 97, 65, 32, 32, "#ff0000", d_cons)
    if(!src_hidden)
        nt_save_render_failure(C, "2537237_src_fail", d_src["summary"], "source_tile_stays_black", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#000000"))
    if(!cons_red)
        nt_save_render_failure(C, "2537237_cons_fail", d_cons["summary"], "consumer_tile_red", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))

    CHECK_EQ(src_hidden, 1)
    CHECK_EQ(cons_red, 1)
    nt_w5_cleanup(C)

// ---------------------------------------------------------------------------
// 2458492 (H 512.1468): Parent alpha=128 with KEEP_TOGETHER blends base + overlay together
// ---------------------------------------------------------------------------
/proc/check_w5_color_keep_together_alpha_value()
    var/client/C = nt_client

    // Green #008000 backdrop on (2,3) [33,65] and (4,3) [97,65]
    var/obj/nt_w5_fixture/bg_l = new(locate(10, 11, 1))
    bg_l.icon = nt_icon_solid("#008000")
    bg_l.layer = 5

    var/obj/nt_w5_fixture/bg_r = new(locate(12, 11, 1))
    bg_r.icon = nt_icon_solid("#008000")
    bg_r.layer = 5

    // KEEP_TOGETHER parent on (2,3) with parent alpha=128, red base + centered 16x16 blue overlay
    var/obj/nt_w5_fixture/subj = new(locate(10, 11, 1))
    subj.icon = nt_icon_solid("#ff0000")
    subj.alpha = 128
    subj.appearance_flags = KEEP_TOGETHER
    subj.layer = 10
    subj.overlays += nt_icon_box(9, 9, 24, 24, "#0000ff")

    // Precomposed flattened reference on (4,3) with identical alpha=128 (no KEEP_TOGETHER needed)
    var/icon/flat_ico = nt_icon_solid("#ff0000")
    flat_ico.DrawBox("#0000ff", 9, 9, 24, 24)
    var/obj/nt_w5_fixture/ref = new(locate(12, 11, 1))
    ref.icon = flat_ico
    ref.alpha = 128
    ref.layer = 10

    var/icon/I = nt_w5_capture(C, "2458492_kt_a", "KEEP_TOGETHER parent alpha=128 blends composite identically to flattened twin")
    var/list/d_eq = list()
    var/matches_ref = nt_strips_match_tol(I, 97, 65, 33, 65, 32, 32, 6, d_eq)
    var/list/po = list()
    var/list/pi = list()
    var/outer_blend = nt_w5_pixel_in_band(I, 36, 68, 100, 155, 48, 85, 0, 8, po)
    var/inner_blend = nt_w5_pixel_in_band(I, 48, 80, 0, 8, 48, 85, 100, 155, pi)
    if(!outer_blend)
        nt_save_render_failure(C, "2458492_out_fail", po["summary"], "outer_red_green_blend", list("cmp_mode" = "rgb_band", "x1" = 36, "y1" = 68, "w" = 1, "h" = 1, "r_lo" = 100, "r_hi" = 155, "g_lo" = 48, "g_hi" = 85, "b_lo" = 0, "b_hi" = 8))
    if(!inner_blend)
        nt_save_render_failure(C, "2458492_in_fail", pi["summary"], "inner_blue_green_blend", list("cmp_mode" = "rgb_band", "x1" = 48, "y1" = 80, "w" = 1, "h" = 1, "r_lo" = 0, "r_hi" = 8, "g_lo" = 48, "g_hi" = 85, "b_lo" = 100, "b_hi" = 155))
    if(!matches_ref)
        nt_save_render_failure(C, "2458492_fail", d_eq["summary"], "kt_alpha_matches_flat", list("cmp_mode" = "strip_tol", "x1" = 97, "y1" = 65, "x2" = 33, "y2" = 65, "w" = 32, "h" = 32, "tol" = 6))

    CHECK_EQ(matches_ref, 1)
    CHECK_EQ(outer_blend, 1)
    CHECK_EQ(inner_blend, 1)
    nt_w5_cleanup(C)

// ---------------------------------------------------------------------------
// 2374826 (H 512.1427): Parallel animations on two distinct filters on the same atom
// ---------------------------------------------------------------------------
/proc/check_w5_filter_parallel_two_filters()
    var/client/C = nt_client
    var/icon/core_ico = nt_icon_box(11, 11, 22, 22, "#ffffff")

    // Static endpoint reference on (2,3) [33,65]: yellow outline + blue drop_shadow shifted x=6
    var/obj/nt_w5_fixture/ref = new()
    ref.icon = core_ico
    ref.plane = 50
    ref.screen_loc = "2,3"
    ref.filters += filter(type = "outline", size = 2, color = "#ffff00")
    ref.filters += filter(type = "drop_shadow", size = 2, x = 6, y = 0, color = "#0000ff")

    // Subject on (4,3) [97,65]: starts with red outline + x=0 shadow, animates both in parallel
    var/obj/nt_w5_fixture/subj = new()
    subj.icon = core_ico
    subj.plane = 50
    subj.screen_loc = "4,3"
    subj.filters += filter(type = "outline", size = 2, color = "#ff0000")
    subj.filters += filter(type = "drop_shadow", size = 2, x = 0, y = 0, color = "#0000ff")

    C.screen += list(ref, subj)
    var/f_out = subj.filters[1]
    var/f_shd = subj.filters[2]
    animate(f_out, color = "#ffff00", time = 4, flags = ANIMATION_PARALLEL)
    animate(f_shd, x = 6, time = 4, flags = ANIMATION_PARALLEL)
    sleep(8)

    var/icon/I = nt_w5_capture(C, "2374826_par2", "parallel outline + drop_shadow animations both finish")
    var/list/d_eq = list()
    var/matches_ref = nt_strips_match_tol(I, 33, 65, 97, 65, 32, 32, 12, d_eq)
    var/yel_outline = nt_w5_count_pixels(I, 105, 73, 16, 16, "yellow")
    var/blu_shadow = nt_w5_count_pixels(I, 120, 73, 8, 16, "blue")
    if(yel_outline <= 10)
        nt_save_render_failure(C, "2374826_yel_fail", "yel=[yel_outline]", "yellow_outline_present", list("cmp_mode" = "rgb_band", "x1" = 105, "y1" = 73, "w" = 16, "h" = 16, "r_lo" = 140, "r_hi" = 255, "g_lo" = 140, "g_hi" = 255, "b_lo" = 0, "b_hi" = 60))
    if(blu_shadow <= 10)
        nt_save_render_failure(C, "2374826_blu_fail", "blu=[blu_shadow]", "blue_shadow_present", list("cmp_mode" = "rgb_band", "x1" = 120, "y1" = 73, "w" = 8, "h" = 16, "r_lo" = 0, "r_hi" = 60, "g_lo" = 0, "g_hi" = 60, "b_lo" = 140, "b_hi" = 255))
    if(!matches_ref)
        nt_save_render_failure(C, "2374826_fail", d_eq["summary"], "parallel_two_filters_match_static", list("cmp_mode" = "strip_tol", "x1" = 33, "y1" = 65, "x2" = 97, "y2" = 65, "w" = 32, "h" = 32, "tol" = 12))

    CHECK_EQ(matches_ref, 1)
    CHECK_EQ(yel_outline > 10, 1)
    CHECK_EQ(blu_shadow > 10, 1)
    nt_w5_cleanup(C)
