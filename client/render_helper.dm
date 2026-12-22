// Deterministic map/HUD capture and pixel-comparison helper for client rendering tests.

#define NT_RENDER_VP_W 160
#define NT_RENDER_VP_H 160
#define NT_RENDER_ANCHOR_HEX "#ff00ff"

var/nt_cap_seq = 0
var/nt_phase_idx = 0
var/list/nt_phase_palette = list("#00ff80", "#8000ff", "#ff8000", "#0080ff", "#ff0080", "#80ff00")
var/nt_render_window_title = "naptime-rendering"
var/obj/nt_swatch/nt_anchor_swatch
var/obj/nt_swatch/nt_phase_swatch
var/nt_last_cap_file = null
var/nt_last_cap_seq = null
var/nt_last_cap_method = null
var/nt_last_cap_phase = null
var/nt_last_cap_view = null
var/nt_last_cap_zoom = null
var/nt_last_cap_geom = null
var/nt_render_gen = 0
var/nt_render_ack_gen = 0
var/client/nt_render_ack_client = null

/obj/nt_swatch
    plane = 200
    layer = 100
    appearance_flags = NO_CLIENT_COLOR

/client/verb/nt_render_ack(gen_text as text)
    set hidden = 1
    set instant = 1
    nt_render_ack_client = src
    nt_render_ack_gen = text2num(gen_text)

/proc/nt_icon_blank32()
    return icon('fixtures/blank32.png')

/proc/nt_icon_solid(hex)
    var/icon/I = nt_icon_blank32()
    I.DrawBox(hex, 1, 1, 32, 32)
    return I

/proc/nt_icon_box(x1, y1, x2, y2, hex)
    var/icon/I = nt_icon_blank32()
    I.DrawBox(hex, x1, y1, x2, y2)
    return I

/proc/nt_render_capture_mode(client/C)
    // Mandatory X11 capture on 516.1653-516.1655 where .screenshot auto writes no file.
    if(C.byond_version == 516 && C.byond_build >= 1653 && C.byond_build <= 1655)
        return "x11"
    var/forced = world.params["capture_mode"]
    if(forced == "x11" || forced == "auto")
        return forced
    return "auto"

/proc/nt_render_next_phase()
    nt_phase_idx = (nt_phase_idx % nt_phase_palette.len) + 1
    return nt_phase_palette[nt_phase_idx]

/proc/nt_render_reset_frame_state()
    if(nt_last_cap_file && fexists(nt_last_cap_file))
        fdel(nt_last_cap_file)
    nt_last_cap_file = null
    nt_last_cap_seq = null
    nt_last_cap_method = null
    nt_last_cap_phase = null
    nt_last_cap_view = null
    nt_last_cap_zoom = null
    nt_last_cap_geom = null

/proc/nt_render_install_swatches(client/C)
    if(!nt_anchor_swatch)
        nt_anchor_swatch = new()
        nt_anchor_swatch.icon = nt_icon_box(1, 25, 8, 32, NT_RENDER_ANCHOR_HEX)
        nt_anchor_swatch.screen_loc = "1,5"
    if(!nt_phase_swatch)
        nt_phase_swatch = new()
        nt_phase_swatch.icon = nt_icon_box(25, 1, 32, 8, "#ffffff")
        nt_phase_swatch.screen_loc = "5,1"
    nt_phase_swatch.color = nt_render_next_phase()
    C.screen |= nt_anchor_swatch
    C.screen |= nt_phase_swatch

/proc/nt_render_sync_client(client/C, deadline_time = 0)
    nt_render_gen++
    var/want = nt_render_gen
    nt_render_ack_gen = 0
    nt_render_ack_client = null
    winset(C, null, list("command" = "nt-render-ack [want]"))
    var/end_t = deadline_time ? deadline_time : (world.time + 60)
    while(world.time <= end_t)
        if(!C)
            return 0
        if(nt_render_ack_client == C && nt_render_ack_gen == want)
            return 1
        sleep(world.tick_lag)
    return 0

/proc/nt_render_bridge_rpc(list/req_fields, deadline_time = 0)
    nt_cap_seq++
    var/seq = "[nt_cap_seq]"
    var/req_file = "capture-req-[seq].txt"
    var/ack_file = "capture-ack-[seq].txt"
    if(fexists(req_file))
        fdel(req_file)
    if(fexists(ack_file))
        fdel(ack_file)
    var/end_t = deadline_time ? deadline_time : (world.time + 80)
    var/rem_sec = max(1, round((end_t - world.time) / 10))
    var/body = "seq=[seq]\n"
    for(var/k in req_fields)
        body += "[k]=[req_fields[k]]\n"
    if(!req_fields["timeout"])
        body += "timeout=[rem_sec]\n"
    body += "END=1\n"
    text2file(body, req_file)

    while(world.time <= end_t + 10)
        if(fexists(ack_file))
            var/raw = file2text(ack_file)
            if(nt_has_exact_end_terminator(raw))
                fdel(ack_file)
                var/list/kv = nt_parse_kv(raw)
                if(kv["seq"] == seq)
                    kv["_req_seq"] = seq
                    return kv
        sleep(world.tick_lag)
    if(fexists(req_file))
        fdel(req_file)
    return list("status" = "bridge_timeout", "method" = req_fields["mode"], "detail" = "no_ack_seq_[seq]", "_req_seq" = seq)

/proc/nt_render_clear_inbox(deadline_time = 0)
    var/list/ack = nt_render_bridge_rpc(list("mode" = "clear"), deadline_time)
    if(ack["status"] != "ok" || ack["method"] != "clear")
        return ack["detail"] ? ack["detail"] : "clear_failed"
    return null

/proc/nt_has_exact_end_terminator(text)
    if(!text)
        return 0
    var/list/lines = splittext(text, "\n")
    var/last_nonempty = ""
    var/end_count = 0
    for(var/line in lines)
        var/s = trimtext(line)
        if(!s)
            continue
        if(s == "END=1")
            end_count++
        else if(copytext(s, 1, 5) == "END=")
            return 0
        last_nonempty = s
    return (end_count == 1 && last_nonempty == "END=1")

/proc/nt_parse_kv(text)
    var/list/out = list()
    var/list/lines = splittext(text, "\n")
    for(var/line in lines)
        var/s = trimtext(line)
        if(!s)
            continue
        var/eq = findtextEx(s, "=")
        if(eq > 1)
            out[copytext(s, 1, eq)] = copytext(s, eq + 1)
    return out

/proc/nt_opaque_pixel(p)
    // Reject missing or transparent pixels in opaque test scenes.
    if(isnull(p))
        return null
    var/s = lowertext("[p]")
    if(length(s) == 9)
        if(copytext(s, 8, 10) != "ff")
            return null
        return copytext(s, 1, 8)
    if(length(s) == 7 && copytext(s, 1, 2) == "#")
        return s
    return null

/proc/nt_hex_byte(s, pos)
    var/hi = text2ascii(s, pos)
    var/lo = text2ascii(s, pos + 1)
    var/hv = (hi >= 97) ? (hi - 87) : (hi - 48)
    var/lv = (lo >= 97) ? (lo - 87) : (lo - 48)
    return hv * 16 + lv

/proc/nt_pixel_rgb(p)
    var/s = nt_opaque_pixel(p)
    if(!s)
        return null
    return list(nt_hex_byte(s, 2), nt_hex_byte(s, 4), nt_hex_byte(s, 6))

/proc/nt_verify_swatches(icon/I, expected_phase, list/err_out)
    if(!istype(I))
        if(err_out)
            err_out["error"] = "null_icon"
        return 0
    if(I.Width() != NT_RENDER_VP_W || I.Height() != NT_RENDER_VP_H)
        if(err_out)
            err_out["error"] = "bad_dimensions:[I.Width()]x[I.Height()]"
        return 0
    for(var/x = 1 to 8)
        for(var/y = 153 to 160)
            var/px = nt_opaque_pixel(I.GetPixel(x, y))
            if(px != NT_RENDER_ANCHOR_HEX)
                if(err_out)
                    err_out["error"] = "anchor_mismatch_at_[x]_[y]:got_[px]"
                return 0
    for(var/x = 153 to 160)
        for(var/y = 1 to 8)
            var/px = nt_opaque_pixel(I.GetPixel(x, y))
            if(px != expected_phase)
                if(err_out)
                    err_out["error"] = "phase_mismatch_at_[x]_[y]:expected_[expected_phase]_got_[px]"
                return 0
    var/list/gutters = list(
        list(9, 160), list(1, 152), list(9, 152),
        list(152, 1), list(160, 9), list(152, 9)
    )
    for(var/list/pt in gutters)
        var/gx = pt[1]
        var/gy = pt[2]
        var/gp = nt_opaque_pixel(I.GetPixel(gx, gy))
        if(gp != "#000000")
            if(err_out)
                err_out["error"] = "gutter_not_black_at_[gx]_[gy]:got_[gp]"
            return 0
    return 1

/proc/nt_render_capture(client/C, list/meta_out, deadline_time = 0)
    if(!meta_out)
        meta_out = list()
    // Clear previous frame state immediately so errors never attach a stale frame.
    nt_render_reset_frame_state()

    var/end_t = deadline_time ? deadline_time : (world.time + 100)
    var/mode = nt_render_capture_mode(C)
    if(!nt_anchor_swatch || !nt_phase_swatch)
        nt_render_install_swatches(C)
    var/prev_phase = nt_phase_swatch.color ? lowertext("[nt_phase_swatch.color]") : ""
    if(!(prev_phase in nt_phase_palette))
        prev_phase = ""
    var/phase = nt_render_next_phase()
    nt_phase_swatch.color = phase
    C.screen |= nt_anchor_swatch
    C.screen |= nt_phase_swatch

    meta_out["method"] = mode
    meta_out["phase"] = phase

    // Advance one server tick so newly spawned map fixtures and HUD updates flush together before sync/capture.
    sleep(world.tick_lag)
    if(!nt_render_sync_client(C, end_t))
        meta_out["error"] = "missing_client_command_ack"
        return null

    var/raw_mg = winget(C, "map", "size;view-size;zoom")
    var/list/mg = params2list(raw_mg)
    var/msize = mg["size"]
    var/mview = mg["view-size"]
    var/mzoom = text2num("[mg["zoom"]]")
    meta_out["map_size"] = msize
    meta_out["view_size"] = mview
    meta_out["zoom"] = mzoom
    nt_last_cap_view = mview
    nt_last_cap_zoom = "[mzoom]"
    if(msize != "160x160")
        meta_out["error"] = "unexpected_map_size:[msize]"
        return null
    if(mview != "160x160")
        meta_out["error"] = "unexpected_view_size:[mview]"
        return null
    if(mzoom != 1)
        meta_out["error"] = "unexpected_map_zoom:[mzoom]"
        return null

    var/max_stale = (mode == "auto") ? 14 : 1
    var/attempt = 0
    while(world.time <= end_t && attempt < max_stale)
        attempt++
        if(mode == "auto")
            var/clear_err = nt_render_clear_inbox(end_t)
            if(clear_err)
                meta_out["error"] = "clear_failed:[clear_err]"
                return null
            if(attempt > 1)
                sleep(world.tick_lag)
                if(!nt_render_sync_client(C, end_t))
                    meta_out["error"] = "missing_client_command_ack_retry"
                    return null
            winset(C, null, list("command" = ".screenshot auto"))

        var/next_seq = nt_cap_seq + 1
        var/out_name = "cap_[next_seq]_[attempt].png"
        if(fexists(out_name))
            fdel(out_name)

        var/rem_sec = max(1, round((end_t - world.time) / 10))
        var/list/ack = nt_render_bridge_rpc(list(
            "mode" = mode,
            "anchor" = NT_RENDER_ANCHOR_HEX,
            "phase" = phase,
            "prev_phase" = prev_phase,
            "title" = nt_render_window_title,
            "world_name" = world.name,
            "width" = "[NT_RENDER_VP_W]",
            "height" = "[NT_RENDER_VP_H]",
            "out" = out_name,
            "timeout" = "[rem_sec]"
        ), end_t)

        if(ack["method"] != mode)
            meta_out["error"] = "method_mismatch:expected_[mode]_got_[ack["method"]]"
            return null

        var/st = ack["status"]
        if(st == "stale" && mode == "auto")
            meta_out["last_stale"] = ack["detail"]
            continue

        if(st != "ok")
            meta_out["error"] = "[st]:[ack["detail"]]"
            meta_out["raw_path"] = ack["raw_path"]
            return null

        if(ack["width"] != "[NT_RENDER_VP_W]" || ack["height"] != "[NT_RENDER_VP_H]")
            meta_out["error"] = "ack_bad_dim:[ack["width"]]x[ack["height"]]"
            return null

        if(!fexists(out_name))
            meta_out["error"] = "missing_output_png:[out_name]"
            return null

        var/icon/I = new(out_name)
        var/list/v_err = list()
        if(!nt_verify_swatches(I, phase, v_err))
            fdel(out_name)
            meta_out["error"] = "dm_swatch_error:[v_err["error"]]"
            return null

        nt_last_cap_file = out_name
        nt_last_cap_seq = ack["_req_seq"]
        nt_last_cap_method = mode
        nt_last_cap_phase = phase
        nt_last_cap_geom = "crop=([ack["crop_x"]],[ack["crop_y"]]) win=[ack["win_w"]]x[ack["win_h"]]"
        meta_out["file"] = out_name
        meta_out["seq"] = ack["_req_seq"]
        meta_out["crop_x"] = ack["crop_x"]
        meta_out["crop_y"] = ack["crop_y"]
        meta_out["win_w"] = ack["win_w"]
        meta_out["win_h"] = ack["win_h"]
        meta_out["error"] = null
        return I

    meta_out["error"] = "stale_deadline_expired:[meta_out["last_stale"]]"
    return null

/proc/nt_save_render_failure(client/C, tag, detail, expected_info = "", list/cmp_meta = null, explicit_seq = null)
    var/allow_no_frame = (explicit_seq == "" || (isnull(explicit_seq) && !nt_last_cap_seq && findtextEx("[detail]", "capture_error:") == 1))
    var/use_seq = isnull(explicit_seq) ? (nt_last_cap_seq ? nt_last_cap_seq : "") : explicit_seq
    var/use_src = use_seq ? (nt_last_cap_file ? nt_last_cap_file : "") : ""
    if(!allow_no_frame && !use_seq)
        CRASH("save_artifact missing fail_seq for [tag]")
    var/skin_size = ""
    var/skin_view = ""
    var/skin_zoom = ""
    if(C)
        var/list/mg = params2list(winget(C, "map", "size;view-size;zoom"))
        skin_size = mg["size"]
        skin_view = mg["view-size"]
        skin_zoom = mg["zoom"]
    var/list/req = list(
        "mode" = "save_artifact",
        "tag" = tag,
        "fail_seq" = use_seq,
        "allow_no_frame" = allow_no_frame ? "1" : "0",
        "src" = use_src,
        "build" = C ? "[C.byond_version].[C.byond_build]" : "unknown",
        "case_id" = nt_active ? nt_active : "",
        "capture_method" = nt_last_cap_method ? nt_last_cap_method : nt_render_capture_mode(C),
        "phase" = nt_last_cap_phase ? nt_last_cap_phase : "",
        "anchor" = NT_RENDER_ANCHOR_HEX,
        "map_size" = skin_size,
        "view_size" = skin_view,
        "zoom" = skin_zoom,
        "geometry" = nt_last_cap_geom ? nt_last_cap_geom : "",
        "detail" = detail,
        "expected" = expected_info
    )
    var/want_cmp = 0
    if(cmp_meta)
        for(var/k in cmp_meta)
            req[k] = "[cmp_meta[k]]"
        if(cmp_meta["cmp_mode"])
            want_cmp = 1
    if(!allow_no_frame && !want_cmp)
        CRASH("save_artifact missing cmp_mode for [tag]")
    var/list/ack = nt_render_bridge_rpc(req, world.time + 40)
    if(ack["status"] != "ok" || ack["method"] != "save_artifact")
        CRASH("save_artifact failed for [tag]: [ack["status"]]:[ack["detail"]]")
    if(!allow_no_frame && ack["frame_present"] != "1")
        CRASH("save_artifact missing frame for [tag]: frame_present=[ack["frame_present"]]")
    if((!allow_no_frame || want_cmp) && ack["cmp_present"] != "1")
        CRASH("save_artifact missing comparison outputs for [tag]: cmp_present=[ack["cmp_present"]]")

/proc/nt_regions_match(icon/I, x1, y1, x2, y2, w, h, list/diff_out)
    if(!istype(I) || w <= 0 || h <= 0)
        if(diff_out)
            diff_out["summary"] = "invalid_region_args"
        return 0
    var/iw = I.Width()
    var/ih = I.Height()
    if(x1 < 1 || y1 < 1 || x2 < 1 || y2 < 1 || x1 + w - 1 > iw || y1 + h - 1 > ih || x2 + w - 1 > iw || y2 + h - 1 > ih)
        if(diff_out)
            diff_out["summary"] = "region_out_of_bounds"
        return 0
    for(var/dy = 0 to h - 1)
        for(var/dx = 0 to w - 1)
            var/p1 = nt_opaque_pixel(I.GetPixel(x1 + dx, y1 + dy))
            var/p2 = nt_opaque_pixel(I.GetPixel(x2 + dx, y2 + dy))
            if(!p1 || !p2 || p1 != p2)
                if(diff_out)
                    diff_out["dx"] = dx
                    diff_out["dy"] = dy
                    diff_out["x1"] = x1 + dx
                    diff_out["y1"] = y1 + dy
                    diff_out["x2"] = x2 + dx
                    diff_out["y2"] = y2 + dy
                    diff_out["p1"] = p1 ? p1 : "transparent"
                    diff_out["p2"] = p2 ? p2 : "transparent"
                    diff_out["summary"] = "diff at ([x1+dx],[y1+dy])=[diff_out["p1"]] vs ([x2+dx],[y2+dy])=[diff_out["p2"]]"
                return 0
    return 1

/proc/nt_region_solid(icon/I, x1, y1, w, h, expected_hex, list/diff_out)
    if(!istype(I) || w <= 0 || h <= 0)
        if(diff_out)
            diff_out["summary"] = "invalid_solid_args"
        return 0
    var/iw = I.Width()
    var/ih = I.Height()
    if(x1 < 1 || y1 < 1 || x1 + w - 1 > iw || y1 + h - 1 > ih)
        if(diff_out)
            diff_out["summary"] = "solid_out_of_bounds"
        return 0
    var/exp = lowertext(expected_hex)
    for(var/dy = 0 to h - 1)
        for(var/dx = 0 to w - 1)
            var/p = nt_opaque_pixel(I.GetPixel(x1 + dx, y1 + dy))
            if(!p || p != exp)
                if(diff_out)
                    diff_out["x"] = x1 + dx
                    diff_out["y"] = y1 + dy
                    diff_out["got"] = p ? p : "transparent"
                    diff_out["expected"] = exp
                    diff_out["summary"] = "pixel ([x1+dx],[y1+dy]) expected [exp] got [diff_out["got"]]"
                return 0
    return 1

/proc/nt_in_corner_swatch(x, y)
    if(x >= 1 && x <= 8 && y >= 153 && y <= 160)
        return 1
    if(x >= 153 && x <= 160 && y >= 1 && y <= 8)
        return 1
    return 0

/proc/nt_region_ring_solid(icon/I, x1, y1, w, h, expected_hex, list/diff_out)
    // Verify entire visible 1-pixel ring around (x1..x1+w-1, y1..y1+h-1), skipping out-of-bounds and swatches.
    if(!istype(I) || w <= 0 || h <= 0)
        if(diff_out)
            diff_out["summary"] = "invalid_ring_args"
        return 0
    var/iw = I.Width()
    var/ih = I.Height()
    var/exp = lowertext(expected_hex)
    var/rx1 = x1 - 1
    var/rx2 = x1 + w
    var/ry1 = y1 - 1
    var/ry2 = y1 + h
    // Bottom and top rows of ring
    for(var/y in list(ry1, ry2))
        if(y < 1 || y > ih)
            continue
        for(var/x = rx1 to rx2)
            if(x < 1 || x > iw || nt_in_corner_swatch(x, y))
                continue
            var/p = nt_opaque_pixel(I.GetPixel(x, y))
            if(!p || p != exp)
                if(diff_out)
                    diff_out["x"] = x
                    diff_out["y"] = y
                    diff_out["got"] = p ? p : "transparent"
                    diff_out["summary"] = "ring pixel ([x],[y]) expected [exp] got [diff_out["got"]]"
                return 0
    // Left and right columns of ring
    for(var/x in list(rx1, rx2))
        if(x < 1 || x > iw)
            continue
        for(var/y = y1 to y1 + h - 1)
            if(y < 1 || y > ih || nt_in_corner_swatch(x, y))
                continue
            var/p = nt_opaque_pixel(I.GetPixel(x, y))
            if(!p || p != exp)
                if(diff_out)
                    diff_out["x"] = x
                    diff_out["y"] = y
                    diff_out["got"] = p ? p : "transparent"
                    diff_out["summary"] = "ring pixel ([x],[y]) expected [exp] got [diff_out["got"]]"
                return 0
    return 1

/proc/nt_regions_red_mask_match(icon/I, x1, y1, x2, y2, w, h, red_hi = 180, red_lo = 30, list/diff_out)
    if(!istype(I) || w <= 0 || h <= 0)
        if(diff_out)
            diff_out["summary"] = "invalid_mask_args"
        return 0
    var/iw = I.Width()
    var/ih = I.Height()
    if(x1 < 1 || y1 < 1 || x2 < 1 || y2 < 1 || x1 + w - 1 > iw || y1 + h - 1 > ih || x2 + w - 1 > iw || y2 + h - 1 > ih)
        if(diff_out)
            diff_out["summary"] = "mask_out_of_bounds"
        return 0
    for(var/dy = 0 to h - 1)
        for(var/dx = 0 to w - 1)
            var/list/c1 = nt_pixel_rgb(I.GetPixel(x1 + dx, y1 + dy))
            var/list/c2 = nt_pixel_rgb(I.GetPixel(x2 + dx, y2 + dy))
            if(!c1 || !c2)
                if(diff_out)
                    diff_out["summary"] = "transparent_pixel_in_red_mask"
                return 0
            var/b1 = (c1[1] >= red_hi) ? 1 : ((c1[1] <= red_lo) ? 0 : -1)
            var/b2 = (c2[1] >= red_hi) ? 1 : ((c2[1] <= red_lo) ? 0 : -1)
            if(b1 < 0 || b2 < 0 || b1 != b2)
                if(diff_out)
                    diff_out["x1"] = x1 + dx
                    diff_out["y1"] = y1 + dy
                    diff_out["x2"] = x2 + dx
                    diff_out["y2"] = y2 + dy
                    diff_out["r1"] = c1[1]
                    diff_out["r2"] = c2[1]
                    diff_out["summary"] = "red-mask diff at ([x1+dx],[y1+dy]) R=[c1[1]] vs ([x2+dx],[y2+dy]) R=[c2[1]]"
                return 0
    return 1

/proc/nt_strip_coherent_band(icon/I, x, y1, y2, r_lo, r_hi, g_lo, g_hi, b_lo, b_hi, max_spread = 4, list/stats_out = null)
    // Require every pixel in vertical strip (x, y1..y2) to be opaque, inside RGB bounds, and mutually coherent.
    if(!istype(I) || y2 < y1)
        return 0
    var/min_r = 255
    var/max_r = 0
    var/min_g = 255
    var/max_g = 0
    var/min_b = 255
    var/max_b = 0
    var/sr = 0
    var/sg = 0
    var/sb = 0
    var/cnt = 0
    var/in_band = 1
    for(var/y = y1 to y2)
        var/list/c = nt_pixel_rgb(I.GetPixel(x, y))
        if(!c)
            if(stats_out)
                stats_out["summary"] = "transparent_strip_pixel_at_([x],[y])"
            return 0
        var/r = c[1]
        var/g = c[2]
        var/b = c[3]
        if(r < min_r) min_r = r
        if(r > max_r) max_r = r
        if(g < min_g) min_g = g
        if(g > max_g) max_g = g
        if(b < min_b) min_b = b
        if(b > max_b) max_b = b
        if(r < r_lo || r > r_hi || g < g_lo || g > g_hi || b < b_lo || b > b_hi)
            in_band = 0
        sr += r
        sg += g
        sb += b
        cnt++
    var/spread_ok = ((max_r - min_r) <= max_spread && (max_g - min_g) <= max_spread && (max_b - min_b) <= max_spread)
    if(stats_out)
        stats_out["avg_r"] = round(sr / cnt)
        stats_out["avg_g"] = round(sg / cnt)
        stats_out["avg_b"] = round(sb / cnt)
        stats_out["spread_r"] = max_r - min_r
        stats_out["spread_g"] = max_g - min_g
        stats_out["spread_b"] = max_b - min_b
        stats_out["summary"] = "rgb=([stats_out["avg_r"]],[stats_out["avg_g"]],[stats_out["avg_b"]]) spread=([max_r-min_r],[max_g-min_g],[max_b-min_b])"
    return (in_band && spread_ok) ? 1 : 0

/proc/nt_strips_match_tol(icon/I, x1, y1, x2, y2, w, h, tol = 8, list/diff_out = null)
    if(!istype(I) || w <= 0 || h <= 0)
        if(diff_out)
            diff_out["summary"] = "invalid_strip_args"
        return 0
    var/iw = I.Width()
    var/ih = I.Height()
    if(x1 < 1 || y1 < 1 || x2 < 1 || y2 < 1 || x1 + w - 1 > iw || y1 + h - 1 > ih || x2 + w - 1 > iw || y2 + h - 1 > ih)
        if(diff_out)
            diff_out["summary"] = "strip_out_of_bounds"
        return 0
    for(var/dy = 0 to h - 1)
        for(var/dx = 0 to w - 1)
            var/list/c1 = nt_pixel_rgb(I.GetPixel(x1 + dx, y1 + dy))
            var/list/c2 = nt_pixel_rgb(I.GetPixel(x2 + dx, y2 + dy))
            if(!c1 || !c2)
                if(diff_out)
                    diff_out["summary"] = "transparent_pixel_in_strip_tol"
                return 0
            if(abs(c1[1] - c2[1]) > tol || abs(c1[2] - c2[2]) > tol || abs(c1[3] - c2[3]) > tol)
                if(diff_out)
                    diff_out["x1"] = x1 + dx
                    diff_out["y1"] = y1 + dy
                    diff_out["x2"] = x2 + dx
                    diff_out["y2"] = y2 + dy
                    diff_out["summary"] = "strip diff at ([x1+dx],[y1+dy])=([c1[1]],[c1[2]],[c1[3]]) vs ([x2+dx],[y2+dy])=([c2[1]],[c2[2]],[c2[3]]) tol=[tol]"
                return 0
    return 1
