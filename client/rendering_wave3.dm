// Deterministic Rendering Wave 3 regression suite (additive module for client/rendering.dme).
// Disjoint scope: maptext, vis_contents, screen_loc, camera/eye, and icons/overlays/underlays.
// Zero overlap with rendering.dme, rendering_wave2.dm, proactive_rendering.dm, or rendering-wave4.
// Integration hooks for parent DME:
//   - Call nt_rendering_wave3_register() from /proc/nt_client_register().
//   - Call nt_w3r_cleanup(C) from /proc/nt_client_reset_skin(client/C) for interrupted-case recovery.
//   - Copy literal branches from known_failures_snippet.dm into DME-level /proc/known_failures(id).

/obj/nt_w3r_bounds_child
	parent_type = /obj/nt_render_fixture
	bounds = "15,1 to 32,22"

/obj/nt_w3r_underlay
	parent_type = /obj/nt_render_fixture
	layer = FLOAT_LAYER
	vis_flags = VIS_UNDERLAY

/proc/nt_rendering_wave3_register()
	// vis_contents (6 cases)
	test("client/rendering/vis/bounds_origin", /proc/check_w3r_vis_bounds_origin, 2957808)
	test("client/rendering/bounds/padded_child", /proc/check_w3r_bounds_padded_child, 2978446)
	test("client/rendering/vis/offscreen_turf", /proc/check_w3r_vis_offscreen_turf, 2656169)
	test("client/rendering/vis/hud_transfer", /proc/check_w3r_vis_hud_transfer, list(2433447, 2309947))
	test("client/rendering/vis/nested_underlay", /proc/check_w3r_vis_nested_underlay, list(2916584, 2653838))
	test("client/rendering/vis/remove_and_cycle", /proc/check_w3r_vis_remove_and_cycle, list(2692609, 2518023))
	// icons, overlays, and images (4 cases)
	test("client/rendering/bounds/offset_strip", /proc/check_w3r_bounds_offset_strip, list(2957986, 2320047))
	test("client/rendering/overlay/default_direction", /proc/check_w3r_overlay_default_direction, list(2355404, 1380592))
	test("client/rendering/overlay/replace", /proc/check_w3r_overlay_replace, list(2050502, 755282))
	test("client/rendering/image/replacement", /proc/check_w3r_image_replacement, list(2390593, 2076729))
	// screen_loc (2 cases)
	test("client/rendering/screen_loc/range", /proc/check_w3r_screen_loc_range, 2298162)
	test("client/rendering/screen_loc/anchor_offsets", /proc/check_w3r_screen_loc_anchor_offsets, list(2349170, 2374534))
	// camera and eye (4 cases; 2689723 and 2054779 withheld — see evidence.md)
	test("client/rendering/camera/pixel_w_axis", /proc/check_w3r_camera_pixel_w_axis, list(2896505, 2374455))
	test("client/rendering/camera/offset_path", /proc/check_w3r_camera_offset_path, list(2718726, 2224051, 2221050))
	test("client/rendering/camera/edge_steps", /proc/check_w3r_camera_edge_steps, 2720464)
	test("client/rendering/view/reapply", /proc/check_w3r_view_reapply)
	// maptext (4 cases)
	test("client/rendering/maptext/line_height", /proc/check_w3r_maptext_line_height, 2730565)
	test("client/rendering/maptext/final_line", /proc/check_w3r_maptext_final_line, list(2725170, 2650839))
	test("client/rendering/maptext/offset_and_color", /proc/check_w3r_maptext_offset_and_color, list(2389953, 2257201))
	test("client/rendering/maptext/decoration_and_breaks", /proc/check_w3r_maptext_decoration_and_breaks, list(2199294, 2520417))

/proc/nt_w3r_cleanup(client/C = null)
	if(!C)
		C = nt_client
	if(C)
		animate(C)
		C.pixel_x = 0
		C.pixel_y = 0
		C.pixel_w = 0
		C.pixel_z = 0
		C.glide_size = 0
		C.edge_limit = null
		C.dir = NORTH
		C.view = 2
		C.images = list()
		if(C.mob)
			C.mob.glide_size = 0
			C.mob.dir = SOUTH
			C.mob.invisibility = 101
			C.mob.loc = locate(11, 11, 1)
			C.eye = C.mob
			C.perspective = MOB_PERSPECTIVE
	for(var/turf/T in block(locate(1, 1, 1), locate(21, 21, 1)))
		T.icon = nt_black_turf_icon
		T.color = null
		T.overlays = null
		T.vis_contents = list()

/proc/nt_w3r_capture(client/C, tag, expected_info = "")
	var/list/meta = list()
	var/icon/I = nt_render_capture(C, meta)
	if(!I)
		nt_save_render_failure(C, tag, "capture_error:[meta["error"]] raw=[meta["raw_path"]]", expected_info, null, "")
		CRASH("capture failed for [tag]: [meta["error"]]")
	return I

// Capture until an independent in-view landmark settles at (rx, ry, 32, 32) with solid hex.
/proc/nt_w3r_capture_settled(client/C, tag, expected_info, rx, ry, hex, max_tries = 10)
	var/icon/I = null
	for(var/attempt in 1 to max_tries)
		I = nt_w3r_capture(C, "[tag]_try[attempt]", expected_info)
		if(nt_region_solid(I, rx, ry, 32, 32, hex, null))
			return I
		if(attempt < max_tries)
			sleep(2)
	return I

/proc/nt_w3r_count_pixels(icon/I, x1, y1, w, h, mode = "any")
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
			else if(mode == "white")
				if(r >= 180 && g >= 180 && b >= 180)
					cnt++
	return cnt

/proc/nt_w3r_xy_bounds(icon/I, x1, y1, w, h, mode = "any")
	if(!istype(I) || w <= 0 || h <= 0)
		return list(0, 0, 0, 0, 0)
	if(x1 < 1 || y1 < 1 || x1 + w - 1 > I.Width() || y1 + h - 1 > I.Height())
		return list(-1, -1, -1, -1, -1)
	var/min_x = 999999
	var/max_x = 0
	var/min_y = 999999
	var/max_y = 0
	var/cnt = 0
	for(var/dy = 0 to h - 1)
		var/py = y1 + dy
		for(var/dx = 0 to w - 1)
			var/px = x1 + dx
			var/list/c = nt_pixel_rgb(I.GetPixel(px, py))
			if(!c)
				return list(-1, -1, -1, -1, -1)
			var/r = c[1]
			var/g = c[2]
			var/b = c[3]
			var/hit = 0
			if(mode == "any")
				hit = (r > 20 || g > 20 || b > 20)
			else if(mode == "red")
				hit = (r >= 140 && g <= 40 && b <= 40)
			else if(mode == "green")
				hit = (g >= 140 && r <= 40 && b <= 40)
			else if(mode == "white")
				hit = (r >= 180 && g >= 180 && b >= 180)
			if(hit)
				cnt++
				if(px < min_x)
					min_x = px
				if(px > max_x)
					max_x = px
				if(py < min_y)
					min_y = py
				if(py > max_y)
					max_y = py
	if(!cnt)
		return list(0, 0, 0, 0, 0)
	return list(min_x, max_x, min_y, max_y, cnt)

// Find the widest interior blank horizontal gap [gap_x1, gap_x2] between two white glyphs.
/proc/nt_w3r_find_blank_gap(icon/I, x1, y1, w, h)
	var/list/b = nt_w3r_xy_bounds(I, x1, y1, w, h, "white")
	if(b[5] <= 0)
		return list(0, 0, 0, 0)
	var/gx_lo = b[1]
	var/gx_hi = b[2]
	var/best_s = 0
	var/best_e = 0
	var/cur_s = 0
	for(var/px = gx_lo to gx_hi)
		var/col_px = nt_w3r_count_pixels(I, px, y1, 1, h, "white")
		if(col_px == 0)
			if(!cur_s)
				cur_s = px
			if((px - cur_s + 1) > (best_e - best_s + 1) || !best_s)
				best_s = cur_s
				best_e = px
		else
			cur_s = 0
	if(!best_s)
		return list(0, 0, b[3], b[4])
	return list(best_s, best_e, b[3], b[4])

// ---------------------------------------------------------------------------
// 1. 2957808 (516.1648 -> 516.1649): bounds string on vis_contents movable
// ---------------------------------------------------------------------------
/proc/check_w3r_vis_bounds_origin()
	var/client/C = nt_client
	var/icon/red_ico = nt_icon_solid("#ff0000")

	// Subject: parent at (10,11) -> viewport tile (2,3) [33..64, 65..96] with vis_contents child having bounds="15,1 to 32,22".
	var/obj/nt_render_fixture/vis_parent = new(locate(10, 11, 1))
	vis_parent.icon = null
	var/obj/nt_w3r_bounds_child/vis_child = new()
	vis_child.icon = red_ico
	vis_parent.vis_contents += vis_child

	// Peer: parent at (12,11) -> viewport tile (4,3) [97..128, 65..96] with identical child added as overlay.
	var/obj/nt_render_fixture/ov_parent = new(locate(12, 11, 1))
	ov_parent.icon = null
	var/obj/nt_w3r_bounds_child/ov_child = new()
	ov_child.icon = red_ico
	ov_parent.overlays += ov_child

	var/icon/I = nt_w3r_capture(C, "w3r_2957808", "vis_contents bounds origin matches overlay peer")
	var/list/d_ov = list()
	var/ov_red = nt_region_solid(I, 97, 65, 32, 32, "#ff0000", d_ov)
	if(!ov_red)
		nt_save_render_failure(C, "w3r_2957808_ov", d_ov["summary"], "ov_peer_4_3_red", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))

	var/list/d_vis = list()
	var/vis_matches_ov = nt_regions_match(I, 97, 65, 33, 65, 32, 32, d_vis)
	if(!vis_matches_ov)
		nt_save_render_failure(C, "w3r_2957808_vis", d_vis["summary"], "vis_2_3_matches_ov_4_3", list("cmp_mode" = "regions_match", "x1" = 97, "y1" = 65, "x2" = 33, "y2" = 65, "w" = 32, "h" = 32))

	var/list/d_ring = list()
	var/vis_ring_black = nt_region_ring_solid(I, 33, 65, 32, 32, "#000000", d_ring)
	if(!vis_ring_black)
		nt_save_render_failure(C, "w3r_2957808_ring", d_ring["summary"], "vis_2_3_ring_black", list("cmp_mode" = "ring_solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#000000"))

	var/list/d_spill = list()
	var/spill_east_black = nt_region_solid(I, 65, 65, 32, 32, "#000000", d_spill)
	if(!spill_east_black)
		nt_save_render_failure(C, "w3r_2957808_spill", d_spill["summary"], "east_3_3_black", list("cmp_mode" = "solid", "x1" = 65, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#000000"))

	CHECK_EQ(ov_red, 1)
	CHECK_EQ(vis_matches_ov, 1)
	CHECK_EQ(vis_ring_black, 1)
	CHECK_EQ(spill_east_black, 1)

// ---------------------------------------------------------------------------
// 2. 2978446: asymmetrically padded vis_contents child with landmark-gated frames
// ---------------------------------------------------------------------------
/proc/check_w3r_bounds_padded_child()
	var/client/C = nt_client
	var/icon/tall_red = nt_icon_blank32()
	tall_red.Crop(1, 1, 32, 96)
	tall_red.DrawBox("#ff0000", 1, 65, 32, 96)

	// Root stationary at (10,9): 32x96 vis_contents child has blank bottom 64px and solid red top 32px at (10,11).
	var/obj/nt_render_fixture/root = new(locate(10, 9, 1))
	root.icon = nt_icon_solid("#0000ff")
	var/obj/nt_render_fixture/vis_child = new()
	vis_child.icon = tall_red
	root.vis_contents += vis_child

	// Independent in-view landmarks: peer_red on (12,11) and peer_top on (12,12) gate each camera step before judging child.
	var/obj/nt_render_fixture/peer = new(locate(12, 11, 1))
	peer.icon = nt_icon_solid("#ff0000")
	var/obj/nt_render_fixture/peer_top = new(locate(12, 12, 1))
	peer_top.icon = nt_icon_solid("#00ff00")

	// Step 1: mob at (11,12) -> peer (12,11) lands at (4,2) [97..128, 33..64]; red top lands at (2,2) [33..64, 33..64].
	C.mob.loc = locate(11, 12, 1)
	var/icon/I1 = nt_w3r_capture_settled(C, "w3r_2978446_edge1", "peer at (4,2) gates edge1", 97, 33, "#ff0000")
	var/list/d_p1 = list()
	var/peer_red1 = nt_region_solid(I1, 97, 33, 32, 32, "#ff0000", d_p1)
	var/list/d_c1 = list()
	var/child_edge1_match = nt_regions_match(I1, 97, 33, 33, 33, 32, 32, d_c1)
	var/child_edge1_black = nt_region_solid(I1, 33, 33, 32, 32, "#000000", null)
	if(!peer_red1)
		nt_save_render_failure(C, "w3r_2978446_p1", d_p1["summary"], "peer1_4_2_red", list("cmp_mode" = "solid", "x1" = 97, "y1" = 33, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
	if(!child_edge1_match)
		nt_save_render_failure(C, "w3r_2978446_e1", d_c1["summary"], "child_2_2_matches_peer_4_2", list("cmp_mode" = "regions_match", "x1" = 97, "y1" = 33, "x2" = 33, "y2" = 33, "w" = 32, "h" = 32))

	// Step 2: mob at (11,13) -> peer (12,11) lands at (4,1) [97..128, 1..32]; red top lands at (2,1) [33..64, 1..32].
	C.mob.loc = locate(11, 13, 1)
	var/icon/I2 = nt_w3r_capture_settled(C, "w3r_2978446_edge2", "peer at (4,1) gates edge2", 97, 1, "#ff0000")
	var/list/d_p2 = list()
	var/peer_red2 = nt_region_solid(I2, 97, 1, 32, 32, "#ff0000", d_p2)
	var/list/d_c2 = list()
	var/child_edge2_match = nt_regions_match(I2, 97, 1, 33, 1, 32, 32, d_c2)
	var/list/d_old = list()
	var/old_tile_cleared = nt_region_solid(I2, 33, 33, 32, 32, "#000000", d_old)
	if(!peer_red2)
		nt_save_render_failure(C, "w3r_2978446_p2", d_p2["summary"], "peer2_4_1_red", list("cmp_mode" = "solid", "x1" = 97, "y1" = 1, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
	if(!child_edge2_match)
		nt_save_render_failure(C, "w3r_2978446_e2", d_c2["summary"], "child_2_1_matches_peer_4_1", list("cmp_mode" = "regions_match", "x1" = 97, "y1" = 1, "x2" = 33, "y2" = 1, "w" = 32, "h" = 32))
	if(!old_tile_cleared)
		nt_save_render_failure(C, "w3r_2978446_old", d_old["summary"], "old_2_2_black", list("cmp_mode" = "solid", "x1" = 33, "y1" = 33, "w" = 32, "h" = 32, "expected_hex" = "#000000"))

	// Step 3: mob at (11,14) -> peer_top (12,12) lands at (4,1) [97..128, 1..32] green; red top below viewport -> (2,1) black.
	C.mob.loc = locate(11, 14, 1)
	var/icon/I3 = nt_w3r_capture_settled(C, "w3r_2978446_out", "peer_top at (4,1) gates out", 97, 1, "#00ff00")
	var/list/d_pt = list()
	var/peer_top_green = nt_region_solid(I3, 97, 1, 32, 32, "#00ff00", d_pt)
	var/list/d_out = list()
	var/out_cleared = nt_region_solid(I3, 33, 1, 32, 32, "#000000", d_out)
	if(!peer_top_green)
		nt_save_render_failure(C, "w3r_2978446_pt", d_pt["summary"], "peer_top_4_1_green", list("cmp_mode" = "solid", "x1" = 97, "y1" = 1, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))
	if(!out_cleared)
		nt_save_render_failure(C, "w3r_2978446_out", d_out["summary"], "out_2_1_black", list("cmp_mode" = "solid", "x1" = 33, "y1" = 1, "w" = 32, "h" = 32, "expected_hex" = "#000000"))

	C.mob.loc = locate(11, 11, 1)

	CHECK_EQ(peer_red1, 1)
	CHECK_EQ(child_edge1_match, 1)
	CHECK_EQ(child_edge1_black, 0)
	CHECK_EQ(peer_red2, 1)
	CHECK_EQ(child_edge2_match, 1)
	CHECK_EQ(old_tile_cleared, 1)
	CHECK_EQ(peer_top_green, 1)
	CHECK_EQ(out_cleared, 1)

// ---------------------------------------------------------------------------
// 3. 2656169 (117-blocker): visible strip depends strictly on offscreen parent's turf link
// ---------------------------------------------------------------------------
/proc/check_w3r_vis_offscreen_turf()
	var/client/C = nt_client
	var/icon/grn_ico = nt_icon_solid("#00ff00")

	// Direct reference green turf at (12,11) -> tile (4,3) [97..128, 65..96].
	var/turf/ref_t = locate(12, 11, 1)
	ref_t.icon = grn_ico

	// Offscreen green turf at (5,11) held in vis_contents of offscreen parent at (8,11) shifted +64px into tile (2,3) [33..64, 65..96].
	// Tile (2,3) is black on its own, so the visible green square depends strictly on off_parent.vis_contents += off_t.
	var/turf/off_t = locate(5, 11, 1)
	off_t.icon = grn_ico
	var/obj/nt_render_fixture/off_parent = new(locate(8, 11, 1))
	off_parent.icon = null
	off_parent.pixel_x = 64
	off_parent.vis_contents += off_t

	// Second offscreen blue turf mirrored onto in-view host at (11,12) -> tile (3,4) [65..96, 97..128].
	var/turf/remote_t = locate(5, 12, 1)
	remote_t.icon = nt_icon_solid("#0000ff")
	var/obj/nt_render_fixture/inview_host = new(locate(11, 12, 1))
	inview_host.icon = null
	inview_host.vis_contents += remote_t

	var/icon/I1 = nt_w3r_capture(C, "w3r_2656169_linked", "offscreen parent turf link visible at (2,3)")
	var/list/d_ref = list()
	var/ref_ok = nt_region_solid(I1, 97, 65, 32, 32, "#00ff00", d_ref)
	var/list/d_src = list()
	var/src_matches_ref = nt_regions_match(I1, 97, 65, 33, 65, 32, 32, d_src)
	var/list/d_mir = list()
	var/mirrored_blue = nt_region_solid(I1, 65, 97, 32, 32, "#0000ff", d_mir)
	if(!ref_ok)
		nt_save_render_failure(C, "w3r_2656169_ref", d_ref["summary"], "ref_4_3_green", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))
	if(!src_matches_ref)
		nt_save_render_failure(C, "w3r_2656169_src", d_src["summary"], "off_parent_2_3_matches_ref", list("cmp_mode" = "regions_match", "x1" = 97, "y1" = 65, "x2" = 33, "y2" = 65, "w" = 32, "h" = 32))
	if(!mirrored_blue)
		nt_save_render_failure(C, "w3r_2656169_mir", d_mir["summary"], "mirrored_3_4_blue", list("cmp_mode" = "solid", "x1" = 65, "y1" = 97, "w" = 32, "h" = 32, "expected_hex" = "#0000ff"))

	// Negative witness: removing the offscreen parent's turf link must clear tile (2,3) to solid black.
	off_parent.vis_contents -= off_t
	var/icon/I2 = nt_w3r_capture(C, "w3r_2656169_unlinked", "removing offscreen parent turf link clears (2,3)")
	var/list/d_clr = list()
	var/unlinked_cleared = nt_region_solid(I2, 33, 65, 32, 32, "#000000", d_clr)
	if(!unlinked_cleared)
		nt_save_render_failure(C, "w3r_2656169_clr", d_clr["summary"], "unlinked_2_3_black", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#000000"))

	CHECK_EQ(ref_ok, 1)
	CHECK_EQ(src_matches_ref, 1)
	CHECK_EQ(mirrored_blue, 1)
	CHECK_EQ(unlinked_cleared, 1)

// ---------------------------------------------------------------------------
// 4. 2433447 & 2309947 (117-blockers): HUD vis_contents & map<->screen transfer
// ---------------------------------------------------------------------------
/proc/check_w3r_vis_hud_transfer()
	var/client/C = nt_client
	var/icon/red_ico = nt_icon_solid("#ff0000")
	var/icon/grn_box = nt_icon_box(9, 9, 24, 24, "#00ff00")
	var/icon/blu_box = nt_icon_box(9, 9, 24, 24, "#0000ff")

	// 2309947: HUD object at (2,3) with green vis_contents child matches HUD overlay peer at (4,3).
	var/obj/nt_render_fixture/hud_vis = new()
	hud_vis.icon = red_ico
	hud_vis.plane = 50
	hud_vis.screen_loc = "2,3"
	var/obj/nt_render_fixture/hud_child = new()
	hud_child.icon = grn_box
	hud_child.layer = FLOAT_LAYER
	hud_child.vis_flags = VIS_INHERIT_PLANE
	if(world.params["w3r_break_early"] != "1")
		hud_vis.vis_contents += hud_child

	var/obj/nt_render_fixture/hud_ov = new()
	hud_ov.icon = red_ico
	hud_ov.plane = 50
	hud_ov.screen_loc = "4,3"
	hud_ov.overlays += image(grn_box)

	// 2433447: start box on map at (10,10) -> tile (2,2) [33..64, 33..64].
	var/obj/nt_render_fixture/xfer = new(locate(10, 10, 1))
	xfer.icon = red_ico
	var/obj/nt_render_fixture/xfer_child = new()
	xfer_child.icon = blu_box
	xfer_child.layer = FLOAT_LAYER
	xfer_child.vis_flags = VIS_INHERIT_PLANE

	C.screen += list(hud_vis, hud_ov)
	var/icon/I1 = nt_w3r_capture(C, "w3r_2309947_init", "HUD vis_contents matches overlay peer")
	var/list/d_hov = list()
	var/hud_ov_center = nt_region_solid(I1, 105, 73, 16, 16, "#00ff00", d_hov)
	var/list/d_hvis = list()
	var/hud_vis_matches_ov = nt_regions_match(I1, 97, 65, 33, 65, 32, 32, d_hvis)
	var/list/d_xmap = list()
	var/xfer_map_red = nt_region_solid(I1, 33, 33, 32, 32, "#ff0000", d_xmap)
	if(!hud_ov_center)
		nt_save_render_failure(C, "w3r_2309947_ov", d_hov["summary"], "hud_ov_center_green", list("cmp_mode" = "solid", "x1" = 105, "y1" = 73, "w" = 16, "h" = 16, "expected_hex" = "#00ff00"))
	if(!hud_vis_matches_ov)
		nt_save_render_failure(C, "w3r_2309947_vis", d_hvis["summary"], "hud_vis_matches_ov", list("cmp_mode" = "regions_match", "x1" = 97, "y1" = 65, "x2" = 33, "y2" = 65, "w" = 32, "h" = 32))
	if(!xfer_map_red)
		nt_save_render_failure(C, "w3r_2433447_init", d_xmap["summary"], "xfer_map_2_2_red", list("cmp_mode" = "solid", "x1" = 33, "y1" = 33, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))

	// Same-tick move from map to client.screen at (2,4) [33..64, 97..128] AND add blue vis_contents child.
	xfer.loc = null
	xfer.plane = 50
	xfer.screen_loc = "2,4"
	xfer.vis_contents += xfer_child
	C.screen += xfer

	var/icon/I2 = nt_w3r_capture(C, "w3r_2433447_to_hud", "map->screen transfer with vis_contents add")
	var/list/d_hb = list()
	var/hud_blue_center = nt_region_solid(I2, 41, 105, 16, 16, "#0000ff", d_hb)
	var/list/d_hr = list()
	var/hud_red_border = nt_region_solid(I2, 33, 97, 6, 6, "#ff0000", d_hr)
	var/list/d_om = list()
	var/old_map_black = nt_region_solid(I2, 33, 33, 32, 32, "#000000", d_om)
	if(!hud_blue_center)
		nt_save_render_failure(C, "w3r_2433447_hb", d_hb["summary"], "hud_2_4_center_blue", list("cmp_mode" = "solid", "x1" = 41, "y1" = 105, "w" = 16, "h" = 16, "expected_hex" = "#0000ff"))
	if(!hud_red_border)
		nt_save_render_failure(C, "w3r_2433447_hr", d_hr["summary"], "hud_2_4_border_red", list("cmp_mode" = "solid", "x1" = 33, "y1" = 97, "w" = 6, "h" = 6, "expected_hex" = "#ff0000"))
	if(!old_map_black)
		nt_save_render_failure(C, "w3r_2433447_om", d_om["summary"], "old_map_2_2_black", list("cmp_mode" = "solid", "x1" = 33, "y1" = 33, "w" = 32, "h" = 32, "expected_hex" = "#000000"))

	// Same-tick move back to map (10,10) AND clear vis_contents.
	C.screen -= xfer
	xfer.screen_loc = null
	xfer.plane = 0
	xfer.vis_contents.Cut()
	xfer.loc = locate(10, 10, 1)

	var/icon/I3 = nt_w3r_capture(C, "w3r_2433447_to_map", "screen->map transfer with vis_contents clear")
	var/list/d_rm = list()
	var/restored_map_solid_red = nt_region_solid(I3, 33, 33, 32, 32, "#ff0000", d_rm)
	var/list/d_oh = list()
	var/old_hud_black = nt_region_solid(I3, 33, 97, 32, 32, "#000000", d_oh)
	if(!restored_map_solid_red)
		nt_save_render_failure(C, "w3r_2433447_rm", d_rm["summary"], "restored_2_2_solid_red", list("cmp_mode" = "solid", "x1" = 33, "y1" = 33, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
	if(!old_hud_black)
		nt_save_render_failure(C, "w3r_2433447_oh", d_oh["summary"], "old_hud_2_4_black", list("cmp_mode" = "solid", "x1" = 33, "y1" = 97, "w" = 32, "h" = 32, "expected_hex" = "#000000"))

	CHECK_EQ(hud_ov_center, 1)
	CHECK_EQ(hud_vis_matches_ov, 1)
	CHECK_EQ(xfer_map_red, 1)
	CHECK_EQ(hud_blue_center, 1)
	CHECK_EQ(hud_red_border, 1)
	CHECK_EQ(old_map_black, 1)
	CHECK_EQ(restored_map_solid_red, 1)
	CHECK_EQ(old_hud_black, 1)

// ---------------------------------------------------------------------------
// 5. 2916584 & 2653838: VIS_UNDERLAY and nested grandchild underlays
// ---------------------------------------------------------------------------
/proc/check_w3r_vis_nested_underlay()
	var/client/C = nt_client

	// Parent at (10,11) -> tile (2,3) [33..64, 65..96] with centered 16x16 red icon [9..24, 9..24].
	var/obj/nt_render_fixture/parent = new(locate(10, 11, 1))
	parent.icon = nt_icon_box(9, 9, 24, 24, "#ff0000")

	// Direct VIS_UNDERLAY child with 24x24 green box [5..28, 5..28].
	var/obj/nt_w3r_underlay/child = new()
	child.icon = nt_icon_box(5, 5, 28, 28, "#00ff00")

	// Nested VIS_UNDERLAY grandchild inside child's vis_contents with full 32x32 blue icon.
	var/obj/nt_w3r_underlay/grandchild = new()
	grandchild.icon = nt_icon_solid("#0000ff")

	child.vis_contents += grandchild
	parent.vis_contents += child

	var/icon/I = nt_w3r_capture(C, "w3r_2916584_2653838", "parent red over green underlay over blue grandchild")
	var/list/d_c = list()
	var/center_red = nt_region_solid(I, 41, 73, 16, 16, "#ff0000", d_c)
	var/list/d_m = list()
	var/mid_green = nt_region_solid(I, 37, 73, 4, 16, "#00ff00", d_m)
	var/list/d_o = list()
	var/outer_blue = nt_region_solid(I, 33, 73, 4, 16, "#0000ff", d_o)
	var/list/d_r = list()
	var/ring_black = nt_region_ring_solid(I, 33, 65, 32, 32, "#000000", d_r)
	if(!center_red)
		nt_save_render_failure(C, "w3r_2916584_center", d_c["summary"], "center_red", list("cmp_mode" = "solid", "x1" = 41, "y1" = 73, "w" = 16, "h" = 16, "expected_hex" = "#ff0000"))
	if(!mid_green)
		nt_save_render_failure(C, "w3r_2916584_mid", d_m["summary"], "mid_green", list("cmp_mode" = "solid", "x1" = 37, "y1" = 73, "w" = 4, "h" = 16, "expected_hex" = "#00ff00"))
	if(!outer_blue)
		nt_save_render_failure(C, "w3r_2916584_outer", d_o["summary"], "outer_blue", list("cmp_mode" = "solid", "x1" = 33, "y1" = 73, "w" = 4, "h" = 16, "expected_hex" = "#0000ff"))
	if(!ring_black)
		nt_save_render_failure(C, "w3r_2916584_ring", d_r["summary"], "ring_black", list("cmp_mode" = "ring_solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#000000"))

	CHECK_EQ(center_red, 1)
	CHECK_EQ(mid_green, 1)
	CHECK_EQ(outer_blue, 1)
	CHECK_EQ(ring_black, 1)

// ---------------------------------------------------------------------------
// 6. 2692609 & 2518023: passive vis_contents removal & indirect cycle once
// ---------------------------------------------------------------------------
/proc/check_w3r_vis_remove_and_cycle()
	var/client/C = nt_client

	// 2692609: parent at (10,11) -> tile (2,3) [33..64, 65..96] with red icon and green vis_contents child.
	var/obj/nt_render_fixture/host = new(locate(10, 11, 1))
	host.icon = nt_icon_solid("#ff0000")
	var/obj/nt_render_fixture/child = new()
	child.icon = nt_icon_solid("#00ff00")
	child.layer = FLOAT_LAYER
	host.vis_contents += child

	// 2518023: indirect cycle A -> B -> A at (12,11) -> tile (4,3) [97..128, 65..96].
	var/obj/nt_render_fixture/cyc_a = new(locate(12, 11, 1))
	cyc_a.icon = nt_icon_box(1, 9, 16, 24, "#0000ff")
	var/obj/nt_render_fixture/cyc_b = new()
	cyc_b.icon = null
	cyc_b.pixel_x = 16
	cyc_a.vis_contents += cyc_b
	cyc_b.vis_contents += cyc_a

	var/icon/I1 = nt_w3r_capture(C, "w3r_2692609_before", "child visible and cycle drawn once")
	var/list/d_bg = list()
	var/before_green = nt_region_solid(I1, 33, 65, 32, 32, "#00ff00", d_bg)
	var/list/d_cl = list()
	var/cycle_left_blue = nt_region_solid(I1, 97, 73, 16, 16, "#0000ff", d_cl)
	var/list/d_cr = list()
	var/cycle_right_black = nt_region_solid(I1, 113, 73, 16, 16, "#000000", d_cr)
	if(!before_green)
		nt_save_render_failure(C, "w3r_2692609_bg", d_bg["summary"], "before_2_3_green", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))
	if(!cycle_left_blue)
		nt_save_render_failure(C, "w3r_2518023_cl", d_cl["summary"], "cycle_left_blue", list("cmp_mode" = "solid", "x1" = 97, "y1" = 73, "w" = 16, "h" = 16, "expected_hex" = "#0000ff"))
	if(!cycle_right_black)
		nt_save_render_failure(C, "w3r_2518023_cr", d_cr["summary"], "cycle_right_black", list("cmp_mode" = "solid", "x1" = 113, "y1" = 73, "w" = 16, "h" = 16, "expected_hex" = "#000000"))

	// Clear vis_contents WITHOUT editing host's icon/overlays; passive capture must show solid red.
	host.vis_contents.Cut()
	var/icon/I2 = nt_w3r_capture(C, "w3r_2692609_after", "child vanished passively on clear")
	var/list/d_ar = list()
	var/after_red = nt_region_solid(I2, 33, 65, 32, 32, "#ff0000", d_ar)
	if(!after_red)
		nt_save_render_failure(C, "w3r_2692609_ar", d_ar["summary"], "after_2_3_red", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))

	cyc_b.vis_contents.Cut()
	cyc_a.vis_contents.Cut()

	CHECK_EQ(before_green, 1)
	CHECK_EQ(cycle_left_blue, 1)
	CHECK_EQ(cycle_right_black, 1)
	CHECK_EQ(after_red, 1)

// ---------------------------------------------------------------------------
// 7. 2957986 & 2320047: large shifted sprite moved across edge vs bounds-offset twin + image bounds
// ---------------------------------------------------------------------------
/proc/check_w3r_bounds_offset_strip()
	var/client/C = nt_client
	var/icon/big_red = nt_icon_blank32()
	big_red.Crop(1, 1, 64, 64)
	big_red.DrawBox("#ff0000", 1, 1, 64, 64)
	var/icon/blu_ico = nt_icon_solid("#0000ff")

	// 2957986: large 64x64 sprite with pixel_w=32 at (9,9) alongside pixel_x=32 twin at (9,11).
	// Anchor x=9 drops 2 tiles past west edge when mob steps east to (13,11) (viewport x=11..15, y=9..13),
	// leaving the right 32px strip visible at col 1 rows 1..2 ([1..32, 1..64]) and rows 3..4 ([1..32, 65..128]),
	// staying cleanly clear of both the (1,5) anchor swatch and (5,1) phase swatch!
	var/obj/nt_render_fixture/big_pw = new(locate(9, 9, 1))
	big_pw.icon = big_red
	big_pw.pixel_w = 32

	var/obj/nt_render_fixture/big_px = new(locate(9, 11, 1))
	big_px.icon = big_red
	big_px.pixel_x = 32

	// Independent landmark at (13,11) (lands at tile (3,3) [65..96, 65..96] when mob reaches (13,11)).
	var/obj/nt_render_fixture/gate_m = new(locate(13, 11, 1))
	gate_m.icon = nt_icon_solid("#00ff00")

	// 2320047: /image attached to offscreen atom at (10,12) shifted +64px via pixel_x -> lands at (12,12) = tile (2,4) [33..64, 97..128] when mob is at (13,11).
	var/obj/nt_render_fixture/img_host = new(locate(10, 12, 1))
	img_host.icon = null
	var/image/off_img = image(blu_ico, loc = img_host)
	off_img.pixel_x = 64
	C.images += off_img
	var/obj/nt_render_fixture/ref_b = new(locate(14, 12, 1))
	ref_b.icon = blu_ico

	// Step 1: mob east to (12,11) (viewport x=10..14; anchor x=9 is 1 tile off west edge; full 64x64 strips visible at [1..64, 1..64] & [1..64, 65..128]).
	C.mob.loc = locate(12, 11, 1)
	var/icon/I1 = nt_w3r_capture_settled(C, "w3r_2957986_step1", "gate at (4,3) settled after step 1 east", 97, 65, "#00ff00")
	var/list/d_g1 = list()
	var/step1_gate_ok = nt_region_solid(I1, 97, 65, 32, 32, "#00ff00", d_g1)
	var/list/d_t1 = list()
	var/step1_twin_red = nt_region_solid(I1, 1, 65, 64, 64, "#ff0000", d_t1)
	var/list/d_p1 = list()
	var/step1_pw_matches = nt_regions_match(I1, 1, 65, 1, 1, 64, 64, d_p1)
	if(!step1_gate_ok)
		nt_save_render_failure(C, "w3r_2957986_g1", d_g1["summary"], "step1_gate_4_3_green", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))
	if(!step1_twin_red)
		nt_save_render_failure(C, "w3r_2957986_t1", d_t1["summary"], "step1_twin_64x64_red", list("cmp_mode" = "solid", "x1" = 1, "y1" = 65, "w" = 64, "h" = 64, "expected_hex" = "#ff0000"))
	if(!step1_pw_matches)
		nt_save_render_failure(C, "w3r_2957986_p1", d_p1["summary"], "step1_pw_matches_twin_64x64", list("cmp_mode" = "regions_match", "x1" = 1, "y1" = 65, "x2" = 1, "y2" = 1, "w" = 64, "h" = 64))

	// Step 2: mob east to (13,11) (viewport x=11..15; anchor x=9 is 2 tiles off west edge; full 32x64 strips visible at [1..32, 1..64] & [1..32, 65..128]).
	C.mob.loc = locate(13, 11, 1)
	var/icon/I = nt_w3r_capture_settled(C, "w3r_2957986_edge", "gate at (3,3) settled after step 2 east", 65, 65, "#00ff00")

	var/list/d_gate = list()
	var/gate_ok = nt_region_solid(I, 65, 65, 32, 32, "#00ff00", d_gate)
	var/list/d_twin = list()
	var/twin_strip_red = nt_region_solid(I, 1, 65, 32, 64, "#ff0000", d_twin)
	var/list/d_pw = list()
	var/pw_matches_twin = nt_regions_match(I, 1, 65, 1, 1, 32, 64, d_pw)
	var/list/d_refb = list()
	var/ref_b_ok = nt_region_solid(I, 97, 97, 32, 32, "#0000ff", d_refb)
	var/list/d_img = list()
	var/img_matches = nt_regions_match(I, 97, 97, 33, 97, 32, 32, d_img)

	if(!gate_ok)
		nt_save_render_failure(C, "w3r_2957986_gate", d_gate["summary"], "gate_3_3_green", list("cmp_mode" = "solid", "x1" = 65, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))
	if(!twin_strip_red)
		nt_save_render_failure(C, "w3r_2957986_twin", d_twin["summary"], "twin_32x64_red", list("cmp_mode" = "solid", "x1" = 1, "y1" = 65, "w" = 32, "h" = 64, "expected_hex" = "#ff0000"))
	if(!pw_matches_twin)
		nt_save_render_failure(C, "w3r_2957986_pw", d_pw["summary"], "pw_matches_twin_32x64", list("cmp_mode" = "regions_match", "x1" = 1, "y1" = 65, "x2" = 1, "y2" = 1, "w" = 32, "h" = 64))
	if(!ref_b_ok)
		nt_save_render_failure(C, "w3r_2320047_ref", d_refb["summary"], "ref_4_4_blue", list("cmp_mode" = "solid", "x1" = 97, "y1" = 97, "w" = 32, "h" = 32, "expected_hex" = "#0000ff"))
	if(!img_matches)
		nt_save_render_failure(C, "w3r_2320047_img", d_img["summary"], "img_2_4_matches_ref_4_4", list("cmp_mode" = "regions_match", "x1" = 97, "y1" = 97, "x2" = 33, "y2" = 97, "w" = 32, "h" = 32))

	C.mob.loc = locate(11, 11, 1)

	CHECK_EQ(step1_gate_ok, 1)
	CHECK_EQ(step1_twin_red, 1)
	CHECK_EQ(step1_pw_matches, 1)
	CHECK_EQ(gate_ok, 1)
	CHECK_EQ(twin_strip_red, 1)
	CHECK_EQ(pw_matches_twin, 1)
	CHECK_EQ(ref_b_ok, 1)
	CHECK_EQ(img_matches, 1)

// ---------------------------------------------------------------------------
// 8. 2355404 & 1380592: undirected image inherits parent dir; explicit dir stays fixed
// ---------------------------------------------------------------------------
/proc/check_w3r_overlay_default_direction()
	var/client/C = nt_client
	var/icon/dir_ico = icon('fixtures/blank32.png')
	dir_ico.Insert(nt_icon_solid("#ff0000"), dir = NORTH)
	dir_ico.Insert(nt_icon_solid("#00ff00"), dir = SOUTH)
	dir_ico.Insert(nt_icon_solid("#0000ff"), dir = EAST)
	dir_ico.Insert(nt_icon_solid("#00ffff"), dir = WEST)

	var/obj/nt_render_fixture/host_a = new(locate(10, 11, 1))
	host_a.icon = null
	host_a.dir = NORTH
	var/image/img_inherit = image(dir_ico, loc = host_a)

	var/obj/nt_render_fixture/host_b = new(locate(12, 11, 1))
	host_b.icon = null
	host_b.dir = NORTH
	var/image/img_locked = image(dir_ico, loc = host_b, dir = SOUTH)

	C.images += list(img_inherit, img_locked)

	var/icon/I1 = nt_w3r_capture(C, "w3r_2355404_north", "NORTH -> inherit red, locked green")
	var/list/d1a = list()
	var/n_inh = nt_region_solid(I1, 33, 65, 32, 32, "#ff0000", d1a)
	var/list/d1b = list()
	var/n_lck = nt_region_solid(I1, 97, 65, 32, 32, "#00ff00", d1b)
	if(!n_inh)
		nt_save_render_failure(C, "w3r_2355404_n_inh", d1a["summary"], "north_inh_red", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
	if(!n_lck)
		nt_save_render_failure(C, "w3r_2355404_n_lck", d1b["summary"], "north_lck_green", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))

	host_a.dir = EAST
	host_b.dir = EAST
	var/icon/I2 = nt_w3r_capture(C, "w3r_2355404_east", "EAST -> inherit blue, locked green")
	var/list/d2a = list()
	var/e_inh = nt_region_solid(I2, 33, 65, 32, 32, "#0000ff", d2a)
	var/list/d2b = list()
	var/e_lck = nt_region_solid(I2, 97, 65, 32, 32, "#00ff00", d2b)
	if(!e_inh)
		nt_save_render_failure(C, "w3r_2355404_e_inh", d2a["summary"], "east_inh_blue", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#0000ff"))
	if(!e_lck)
		nt_save_render_failure(C, "w3r_2355404_e_lck", d2b["summary"], "east_lck_green", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))

	host_a.dir = WEST
	host_b.dir = WEST
	var/icon/I3 = nt_w3r_capture(C, "w3r_2355404_west", "WEST -> inherit cyan, locked green")
	var/list/d3a = list()
	var/w_inh = nt_region_solid(I3, 33, 65, 32, 32, "#00ffff", d3a)
	var/list/d3b = list()
	var/w_lck = nt_region_solid(I3, 97, 65, 32, 32, "#00ff00", d3b)
	if(!w_inh)
		nt_save_render_failure(C, "w3r_2355404_w_inh", d3a["summary"], "west_inh_cyan", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#00ffff"))
	if(!w_lck)
		nt_save_render_failure(C, "w3r_2355404_w_lck", d3b["summary"], "west_lck_green", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))

	CHECK_EQ(n_inh, 1)
	CHECK_EQ(n_lck, 1)
	CHECK_EQ(e_inh, 1)
	CHECK_EQ(e_lck, 1)
	CHECK_EQ(w_inh, 1)
	CHECK_EQ(w_lck, 1)

// ---------------------------------------------------------------------------
// 9. 2050502 & 755282: disjoint overlay patches & sending atom itself during removal
// ---------------------------------------------------------------------------
/proc/check_w3r_overlay_replace()
	var/client/C = nt_client
	var/icon/red_ico = nt_icon_solid("#ff0000")
	// Disjoint half-tile overlays so blue on right half [17..32] cannot cover stale green on left half [1..16].
	var/icon/grn_left = nt_icon_box(1, 1, 16, 32, "#00ff00")
	var/icon/blu_right = nt_icon_box(17, 1, 32, 32, "#0000ff")

	// 2050502 on (10,11) tile (2,3) [33..64, 65..96].
	var/obj/nt_render_fixture/a = new(locate(10, 11, 1))
	a.icon = red_ico
	var/image/ov_g = image(grn_left)
	var/image/ov_b = image(blu_right)
	a.overlays += ov_g

	// 755282 on (12,11) tile (4,3) [97..128, 65..96]: remove overlay, send atom itself (C << b), restore in one tick.
	var/obj/nt_render_fixture/b = new(locate(12, 11, 1))
	b.icon = red_ico
	b.overlays += ov_g

	var/icon/I1 = nt_w3r_capture(C, "w3r_2050502_green", "initial disjoint green left half")
	var/list/d1a = list()
	var/a_green = nt_region_solid(I1, 33, 65, 16, 32, "#00ff00", d1a)
	var/list/d1b = list()
	var/b_green_init = nt_region_solid(I1, 97, 65, 16, 32, "#00ff00", d1b)
	if(!a_green)
		nt_save_render_failure(C, "w3r_2050502_g1", d1a["summary"], "a_left_green", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 16, "h" = 32, "expected_hex" = "#00ff00"))
	if(!b_green_init)
		nt_save_render_failure(C, "w3r_755282_g1", d1b["summary"], "b_left_green", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 16, "h" = 32, "expected_hex" = "#00ff00"))

	a.overlays -= ov_g
	a.overlays += ov_b
	b.overlays -= ov_g
	C << b
	b.overlays += ov_g

	var/icon/I2 = nt_w3r_capture(C, "w3r_2050502_swap", "a left red + right blue; b restored green")
	var/list/d2l = list()
	var/a_left_red = nt_region_solid(I2, 33, 65, 16, 32, "#ff0000", d2l)
	var/list/d2r = list()
	var/a_right_blue = nt_region_solid(I2, 49, 65, 16, 32, "#0000ff", d2r)
	var/list/d2b = list()
	var/b_green_restored = nt_region_solid(I2, 97, 65, 16, 32, "#00ff00", d2b)
	if(!a_left_red)
		nt_save_render_failure(C, "w3r_2050502_lred", d2l["summary"], "a_left_restored_red", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 16, "h" = 32, "expected_hex" = "#ff0000"))
	if(!a_right_blue)
		nt_save_render_failure(C, "w3r_2050502_rblu", d2r["summary"], "a_right_blue", list("cmp_mode" = "solid", "x1" = 49, "y1" = 65, "w" = 16, "h" = 32, "expected_hex" = "#0000ff"))
	if(!b_green_restored)
		nt_save_render_failure(C, "w3r_755282_rest", d2b["summary"], "b_left_restored_green", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 16, "h" = 32, "expected_hex" = "#00ff00"))

	a.overlays.Cut()
	var/icon/I3 = nt_w3r_capture(C, "w3r_2050502_clear", "cleared overlays reveal full red")
	var/list/d3 = list()
	var/a_red = nt_region_solid(I3, 33, 65, 32, 32, "#ff0000", d3)
	if(!a_red)
		nt_save_render_failure(C, "w3r_2050502_clr", d3["summary"], "a_full_red", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))

	CHECK_EQ(a_green, 1)
	CHECK_EQ(b_green_init, 1)
	CHECK_EQ(a_left_red, 1)
	CHECK_EQ(a_right_blue, 1)
	CHECK_EQ(b_green_restored, 1)
	CHECK_EQ(a_red, 1)

// ---------------------------------------------------------------------------
// 10. 2390593 & 2076729 (117-blockers): 3-child offset cycle + exposed old HUD slot
// ---------------------------------------------------------------------------
/proc/check_w3r_image_replacement()
	var/client/C = nt_client
	var/icon/q_grn = nt_icon_box(1, 1, 16, 16, "#00ff00")
	var/icon/q_blu = nt_icon_box(1, 1, 16, 16, "#0000ff")
	var/icon/q_cyn = nt_icon_box(1, 1, 16, 16, "#00ffff")
	var/icon/red_ico = nt_icon_solid("#ff0000")
	var/icon/grn_ico = nt_icon_solid("#00ff00")
	var/icon/cyn_ico = nt_icon_solid("#00ffff")

	// 2390593: image on (10,11) tile (2,3) [33..64, 65..96]. Origin [33..48, 65..80] must stay black across all 3 cycles.
	var/obj/nt_render_fixture/host = new(locate(10, 11, 1))
	host.icon = null
	var/image/vimg = image(null, loc = host)
	var/obj/nt_render_fixture/vc1 = new()
	vc1.icon = q_grn
	vc1.pixel_x = 16
	vimg.vis_contents += vc1

	// 2076729: HUD1 + attached image at (4,3) [97..128, 65..96]; later moved to (4,4) [97..128, 97..128] exposing (4,3) black.
	var/obj/nt_render_fixture/hud1 = new()
	hud1.icon = red_ico
	hud1.plane = 50
	hud1.screen_loc = "4,3"
	var/image/himg1 = image(grn_ico, loc = hud1)
	himg1.plane = 50
	himg1.layer = 20

	C.screen += hud1
	C.images += list(vimg, himg1)

	var/icon/I1 = nt_w3r_capture(C, "w3r_2390593_c1", "cycle 1 green right-bottom + HUD1 at (4,3)")
	var/list/d1g = list()
	var/c1_grn = nt_region_solid(I1, 49, 65, 16, 16, "#00ff00", d1g)
	var/list/d1o = list()
	var/c1_orig_black = nt_region_solid(I1, 33, 65, 16, 16, "#000000", d1o)
	var/list/d1h = list()
	var/init_hud_green = nt_region_solid(I1, 97, 65, 32, 32, "#00ff00", d1h)
	if(!c1_grn)
		nt_save_render_failure(C, "w3r_2390593_c1g", d1g["summary"], "c1_green", list("cmp_mode" = "solid", "x1" = 49, "y1" = 65, "w" = 16, "h" = 16, "expected_hex" = "#00ff00"))
	if(!c1_orig_black)
		nt_save_render_failure(C, "w3r_2390593_c1o", d1o["summary"], "c1_origin_black", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 16, "h" = 16, "expected_hex" = "#000000"))
	if(!init_hud_green)
		nt_save_render_failure(C, "w3r_2076729_h1", d1h["summary"], "hud1_4_3_green", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))

	// Cycle 2: release vc1 (subtract + del), add vc2 blue at pixel_y=16 ([33..48, 81..96]).
	// Also swap HUD1 at (4,3) -> HUD2 + attached cyan image at (4,4), exposing old slot (4,3) black.
	var/obj/nt_render_fixture/vc2 = new()
	vc2.icon = q_blu
	vc2.pixel_y = 16
	vimg.vis_contents -= vc1
	del(vc1)
	vimg.vis_contents += vc2

	var/obj/nt_render_fixture/hud2 = new()
	hud2.icon = red_ico
	hud2.plane = 50
	hud2.screen_loc = "4,4"
	var/image/himg2 = image(cyn_ico, loc = hud2)
	himg2.plane = 50
	himg2.layer = 20
	C.screen -= hud1
	C.images -= himg1
	C.screen += hud2
	C.images += himg2

	var/icon/I2 = nt_w3r_capture(C, "w3r_2390593_c2", "cycle 2 blue top-left + HUD2 at (4,4) + old (4,3) black")
	var/list/d2b = list()
	var/c2_blu = nt_region_solid(I2, 33, 81, 16, 16, "#0000ff", d2b)
	var/list/d2p = list()
	var/c2_prev_cleared = nt_region_solid(I2, 49, 65, 16, 16, "#000000", d2p)
	var/list/d2o = list()
	var/c2_orig_black = nt_region_solid(I2, 33, 65, 16, 16, "#000000", d2o)
	var/list/d2h = list()
	var/swap_hud_cyan = nt_region_solid(I2, 97, 97, 32, 32, "#00ffff", d2h)
	var/list/d2oh = list()
	var/old_hud_slot_black = nt_region_solid(I2, 97, 65, 32, 32, "#000000", d2oh)
	if(!c2_blu)
		nt_save_render_failure(C, "w3r_2390593_c2b", d2b["summary"], "c2_blue", list("cmp_mode" = "solid", "x1" = 33, "y1" = 81, "w" = 16, "h" = 16, "expected_hex" = "#0000ff"))
	if(!c2_prev_cleared)
		nt_save_render_failure(C, "w3r_2390593_c2p", d2p["summary"], "c2_prev_black", list("cmp_mode" = "solid", "x1" = 49, "y1" = 65, "w" = 16, "h" = 16, "expected_hex" = "#000000"))
	if(!c2_orig_black)
		nt_save_render_failure(C, "w3r_2390593_c2o", d2o["summary"], "c2_orig_black", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 16, "h" = 16, "expected_hex" = "#000000"))
	if(!swap_hud_cyan)
		nt_save_render_failure(C, "w3r_2076729_h2", d2h["summary"], "hud2_4_4_cyan", list("cmp_mode" = "solid", "x1" = 97, "y1" = 97, "w" = 32, "h" = 32, "expected_hex" = "#00ffff"))
	if(!old_hud_slot_black)
		nt_save_render_failure(C, "w3r_2076729_old", d2oh["summary"], "old_hud_4_3_black", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#000000"))

	// Cycle 3: release vc2 (subtract + del), add vc3 cyan at pixel_x=16, pixel_y=16 ([49..64, 81..96]).
	var/obj/nt_render_fixture/vc3 = new()
	vc3.icon = q_cyn
	vc3.pixel_x = 16
	vc3.pixel_y = 16
	vimg.vis_contents -= vc2
	del(vc2)
	vimg.vis_contents += vc3

	var/icon/I3 = nt_w3r_capture(C, "w3r_2390593_c3", "cycle 3 cyan top-right + origin/prev black")
	var/list/d3c = list()
	var/c3_cyn = nt_region_solid(I3, 49, 81, 16, 16, "#00ffff", d3c)
	var/list/d3p = list()
	var/c3_prev_cleared = nt_region_solid(I3, 33, 81, 16, 16, "#000000", d3p)
	var/list/d3o = list()
	var/c3_orig_black = nt_region_solid(I3, 33, 65, 16, 16, "#000000", d3o)
	if(!c3_cyn)
		nt_save_render_failure(C, "w3r_2390593_c3c", d3c["summary"], "c3_cyan", list("cmp_mode" = "solid", "x1" = 49, "y1" = 81, "w" = 16, "h" = 16, "expected_hex" = "#00ffff"))
	if(!c3_prev_cleared)
		nt_save_render_failure(C, "w3r_2390593_c3p", d3p["summary"], "c3_prev_black", list("cmp_mode" = "solid", "x1" = 33, "y1" = 81, "w" = 16, "h" = 16, "expected_hex" = "#000000"))
	if(!c3_orig_black)
		nt_save_render_failure(C, "w3r_2390593_c3o", d3o["summary"], "c3_orig_black", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 16, "h" = 16, "expected_hex" = "#000000"))

	CHECK_EQ(c1_grn, 1)
	CHECK_EQ(c1_orig_black, 1)
	CHECK_EQ(init_hud_green, 1)
	CHECK_EQ(c2_blu, 1)
	CHECK_EQ(c2_prev_cleared, 1)
	CHECK_EQ(c2_orig_black, 1)
	CHECK_EQ(swap_hud_cyan, 1)
	CHECK_EQ(old_hud_slot_black, 1)
	CHECK_EQ(c3_cyn, 1)
	CHECK_EQ(c3_prev_cleared, 1)
	CHECK_EQ(c3_orig_black, 1)

// ---------------------------------------------------------------------------
// 11. 2298162: mixed keyword + numeric screen_loc range with black guard rows outside
// ---------------------------------------------------------------------------
/proc/check_w3r_screen_loc_range()
	var/client/C = nt_client
	var/icon/red_ico = nt_icon_solid("#ff0000")
	var/icon/grn_ico = nt_icon_solid("#00ff00")

	// Row 5 (y=129..160): keyword range WEST+1,NORTH to EAST-1,5. Row 4 (y=97..128) left BLACK as vertical-spill guard!
	var/obj/nt_render_fixture/kw_top = new()
	kw_top.icon = red_ico
	kw_top.plane = 50
	kw_top.screen_loc = "WEST+1,NORTH to EAST-1,5"

	// Row 3 (y=65..96): numeric red reference 2,3 to 4,3.
	var/obj/nt_render_fixture/num_top = new()
	num_top.icon = red_ico
	num_top.plane = 50
	num_top.screen_loc = "2,3 to 4,3"

	// Row 2 (y=33..64): keyword range WEST+1,SOUTH+1 to EAST-1,2. Row 1 (y=1..32, cols 2..4) left BLACK as vertical-spill guard!
	var/obj/nt_render_fixture/kw_bot = new()
	kw_bot.icon = grn_ico
	kw_bot.plane = 50
	kw_bot.screen_loc = "WEST+1,SOUTH+1 to EAST-1,2"

	C.screen += list(kw_top, num_top, kw_bot)
	var/icon/I = nt_w3r_capture(C, "w3r_2298162", "keyword NORTH/SOUTH ranges with black vertical guards")

	var/list/d_nt = list()
	var/num_top_red = nt_region_solid(I, 33, 65, 96, 32, "#ff0000", d_nt)
	var/list/d_kt = list()
	var/kw_top_match = nt_regions_match(I, 33, 65, 33, 129, 96, 32, d_kt)
	var/list/d_r4 = list()
	var/row4_guard_black = nt_region_solid(I, 33, 97, 96, 32, "#000000", d_r4)
	var/list/d_te = list()
	var/top_east_black = nt_region_solid(I, 129, 129, 32, 32, "#000000", d_te)
	var/list/d_kb = list()
	var/kw_bot_grn = nt_region_solid(I, 33, 33, 96, 32, "#00ff00", d_kb)
	var/list/d_r1 = list()
	var/row1_guard_black = nt_region_solid(I, 33, 1, 96, 32, "#000000", d_r1)
	if(!num_top_red)
		nt_save_render_failure(C, "w3r_2298162_nt", d_nt["summary"], "num_row3_red", list("cmp_mode" = "solid", "x1" = 33, "y1" = 65, "w" = 96, "h" = 32, "expected_hex" = "#ff0000"))
	if(!kw_top_match)
		nt_save_render_failure(C, "w3r_2298162_kt", d_kt["summary"], "kw_row5_matches_row3", list("cmp_mode" = "regions_match", "x1" = 33, "y1" = 65, "x2" = 33, "y2" = 129, "w" = 96, "h" = 32))
	if(!row4_guard_black)
		nt_save_render_failure(C, "w3r_2298162_r4", d_r4["summary"], "row4_guard_black", list("cmp_mode" = "solid", "x1" = 33, "y1" = 97, "w" = 96, "h" = 32, "expected_hex" = "#000000"))
	if(!top_east_black)
		nt_save_render_failure(C, "w3r_2298162_te", d_te["summary"], "tile_5_5_black", list("cmp_mode" = "solid", "x1" = 129, "y1" = 129, "w" = 32, "h" = 32, "expected_hex" = "#000000"))
	if(!kw_bot_grn)
		nt_save_render_failure(C, "w3r_2298162_kb", d_kb["summary"], "kw_row2_green", list("cmp_mode" = "solid", "x1" = 33, "y1" = 33, "w" = 96, "h" = 32, "expected_hex" = "#00ff00"))
	if(!row1_guard_black)
		nt_save_render_failure(C, "w3r_2298162_r1", d_r1["summary"], "row1_guard_black", list("cmp_mode" = "solid", "x1" = 33, "y1" = 1, "w" = 96, "h" = 32, "expected_hex" = "#000000"))

	CHECK_EQ(num_top_red, 1)
	CHECK_EQ(kw_top_match, 1)
	CHECK_EQ(row4_guard_black, 1)
	CHECK_EQ(top_east_black, 1)
	CHECK_EQ(kw_bot_grn, 1)
	CHECK_EQ(row1_guard_black, 1)

// ---------------------------------------------------------------------------
// 12. 2349170 & 2374534: LEFT/BOTTOM/RIGHT/TOP anchors with positive controls on both peers
// ---------------------------------------------------------------------------
/proc/check_w3r_screen_loc_anchor_offsets()
	var/client/C = nt_client
	var/icon/red_ico = nt_icon_solid("#ff0000")
	var/icon/grn_box = nt_icon_box(1, 1, 16, 16, "#00ff00")
	var/icon/blu_box = nt_icon_box(17, 17, 32, 32, "#0000ff")

	// Subject 1: LEFT+1,BOTTOM+1 -> tile (2,2) [33..64, 33..64] carrying overlay + vis_contents child.
	var/obj/nt_render_fixture/edge_lb = new()
	edge_lb.icon = red_ico
	edge_lb.plane = 50
	edge_lb.screen_loc = "LEFT+1,BOTTOM+1"
	edge_lb.overlays += image(grn_box)
	var/obj/nt_render_fixture/lb_vc = new()
	lb_vc.icon = blu_box
	lb_vc.layer = FLOAT_LAYER
	lb_vc.vis_flags = VIS_INHERIT_PLANE
	edge_lb.vis_contents += lb_vc

	// Numeric peer 1 at (4,2) [97..128, 33..64].
	var/obj/nt_render_fixture/num_lb = new()
	num_lb.icon = red_ico
	num_lb.plane = 50
	num_lb.screen_loc = "4,2"
	num_lb.overlays += image(grn_box)
	var/obj/nt_render_fixture/num_vc = new()
	num_vc.icon = blu_box
	num_vc.layer = FLOAT_LAYER
	num_vc.vis_flags = VIS_INHERIT_PLANE
	num_lb.vis_contents += num_vc

	// Subject 2: RIGHT-1,TOP-1 -> tile (4,4) [97..128, 97..128] vs numeric peer 2 at (2,4) [33..64, 97..128].
	var/obj/nt_render_fixture/edge_rt = new()
	edge_rt.icon = red_ico
	edge_rt.plane = 50
	edge_rt.screen_loc = "RIGHT-1,TOP-1"
	edge_rt.overlays += image(grn_box)

	var/obj/nt_render_fixture/num_rt = new()
	num_rt.icon = red_ico
	num_rt.plane = 50
	num_rt.screen_loc = "2,4"
	num_rt.overlays += image(grn_box)

	C.screen += list(edge_lb, num_lb, edge_rt, num_rt)
	var/icon/I = nt_w3r_capture(C, "w3r_2349170_2374534", "LEFT/BOTTOM & RIGHT/TOP anchors match verified numeric peers")

	var/list/d_lbpg = list()
	var/lb_peer_grn = nt_region_solid(I, 97, 33, 16, 16, "#00ff00", d_lbpg)
	var/list/d_lbpb = list()
	var/lb_peer_blu = nt_region_solid(I, 113, 49, 16, 16, "#0000ff", d_lbpb)
	var/lb_peer_ok = (lb_peer_grn && lb_peer_blu) ? 1 : 0
	var/list/d_lbm = list()
	var/lb_matches = nt_regions_match(I, 97, 33, 33, 33, 32, 32, d_lbm)
	var/list/d_rtpg = list()
	var/rt_peer_grn = nt_region_solid(I, 33, 97, 16, 16, "#00ff00", d_rtpg)
	var/list/d_rtpr = list()
	var/rt_peer_red = nt_region_solid(I, 49, 113, 16, 16, "#ff0000", d_rtpr)
	var/rt_peer_ok = (rt_peer_grn && rt_peer_red) ? 1 : 0
	var/list/d_rtm = list()
	var/rt_matches = nt_regions_match(I, 33, 97, 97, 97, 32, 32, d_rtm)
	if(!lb_peer_grn)
		nt_save_render_failure(C, "w3r_2349170_lbpg", d_lbpg["summary"], "lb_peer_green_bl", list("cmp_mode" = "solid", "x1" = 97, "y1" = 33, "w" = 16, "h" = 16, "expected_hex" = "#00ff00"))
	if(!lb_peer_blu)
		nt_save_render_failure(C, "w3r_2349170_lbpb", d_lbpb["summary"], "lb_peer_blue_tr", list("cmp_mode" = "solid", "x1" = 113, "y1" = 49, "w" = 16, "h" = 16, "expected_hex" = "#0000ff"))
	if(!lb_matches)
		nt_save_render_failure(C, "w3r_2349170_lbm", d_lbm["summary"], "lb_matches_peer", list("cmp_mode" = "regions_match", "x1" = 97, "y1" = 33, "x2" = 33, "y2" = 33, "w" = 32, "h" = 32))
	if(!rt_peer_grn)
		nt_save_render_failure(C, "w3r_2374534_rtpg", d_rtpg["summary"], "rt_peer_green_bl", list("cmp_mode" = "solid", "x1" = 33, "y1" = 97, "w" = 16, "h" = 16, "expected_hex" = "#00ff00"))
	if(!rt_peer_red)
		nt_save_render_failure(C, "w3r_2374534_rtpr", d_rtpr["summary"], "rt_peer_red_tr", list("cmp_mode" = "solid", "x1" = 49, "y1" = 113, "w" = 16, "h" = 16, "expected_hex" = "#ff0000"))
	if(!rt_matches)
		nt_save_render_failure(C, "w3r_2374534_rtm", d_rtm["summary"], "rt_matches_peer", list("cmp_mode" = "regions_match", "x1" = 33, "y1" = 97, "x2" = 97, "y2" = 97, "w" = 32, "h" = 32))

	CHECK_EQ(lb_peer_ok, 1)
	CHECK_EQ(lb_matches, 1)
	CHECK_EQ(rt_peer_ok, 1)
	CHECK_EQ(rt_matches, 1)

// ---------------------------------------------------------------------------
// 13. 2896505 & 2374455 (117-blocker): client.pixel_w shifts horizontally like pixel_x
// ---------------------------------------------------------------------------
/proc/check_w3r_camera_pixel_w_axis()
	var/client/C = nt_client
	C.dir = NORTH

	var/obj/nt_render_fixture/mark = new(locate(11, 11, 1))
	mark.icon = nt_icon_solid("#ff0000")

	var/icon/I0 = nt_w3r_capture(C, "w3r_2896505_base", "centered baseline")
	var/list/d0 = list()
	var/base_center = nt_region_solid(I0, 65, 65, 32, 32, "#ff0000", d0)
	if(!base_center)
		nt_save_render_failure(C, "w3r_2896505_b0", d0["summary"], "base_center_red", list("cmp_mode" = "solid", "x1" = 65, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))

	C.pixel_x = 16
	var/icon/Ix = nt_w3r_capture(C, "w3r_2896505_px", "client.pixel_x=16 horizontal shift")
	var/list/dx1 = list()
	var/px_shifted = nt_region_solid(Ix, 49, 65, 32, 32, "#ff0000", dx1)
	var/list/dx2 = list()
	var/px_cleared_right = nt_region_solid(Ix, 81, 65, 16, 32, "#000000", dx2)
	if(!px_shifted)
		nt_save_render_failure(C, "w3r_2896505_pxs", dx1["summary"], "px_shifted_red", list("cmp_mode" = "solid", "x1" = 49, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
	if(!px_cleared_right)
		nt_save_render_failure(C, "w3r_2896505_pxc", dx2["summary"], "px_cleared_right", list("cmp_mode" = "solid", "x1" = 81, "y1" = 65, "w" = 16, "h" = 32, "expected_hex" = "#000000"))

	C.pixel_x = 0
	C.pixel_w = 16
	var/icon/Iw = nt_w3r_capture(C, "w3r_2896505_pw", "client.pixel_w=16 matches pixel_x=16")
	var/list/dw1 = list()
	var/pw_shifted = nt_region_solid(Iw, 49, 65, 32, 32, "#ff0000", dw1)
	var/list/dw2 = list()
	var/pw_cleared_right = nt_region_solid(Iw, 81, 65, 16, 32, "#000000", dw2)
	var/list/dw3b = list()
	var/pw_bot_clear = nt_region_solid(Iw, 49, 49, 32, 16, "#000000", dw3b)
	var/list/dw3t = list()
	var/pw_top_clear = nt_region_solid(Iw, 49, 97, 32, 16, "#000000", dw3t)
	var/pw_no_vert_shift = (pw_bot_clear && pw_top_clear) ? 1 : 0
	if(!pw_shifted)
		nt_save_render_failure(C, "w3r_2896505_pws", dw1["summary"], "pw_shifted_red", list("cmp_mode" = "solid", "x1" = 49, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
	if(!pw_cleared_right)
		nt_save_render_failure(C, "w3r_2896505_pwc", dw2["summary"], "pw_cleared_right", list("cmp_mode" = "solid", "x1" = 81, "y1" = 65, "w" = 16, "h" = 32, "expected_hex" = "#000000"))
	if(!pw_bot_clear)
		nt_save_render_failure(C, "w3r_2896505_pwvb", dw3b["summary"], "pw_no_vert_shift_below", list("cmp_mode" = "solid", "x1" = 49, "y1" = 49, "w" = 32, "h" = 16, "expected_hex" = "#000000"))
	if(!pw_top_clear)
		nt_save_render_failure(C, "w3r_2896505_pwvt", dw3t["summary"], "pw_no_vert_shift_above", list("cmp_mode" = "solid", "x1" = 49, "y1" = 97, "w" = 32, "h" = 16, "expected_hex" = "#000000"))

	C.pixel_w = 0

	CHECK_EQ(base_center, 1)
	CHECK_EQ(px_shifted, 1)
	CHECK_EQ(px_cleared_right, 1)
	CHECK_EQ(pw_shifted, 1)
	CHECK_EQ(pw_cleared_right, 1)
	CHECK_EQ(pw_no_vert_shift, 1)

// ---------------------------------------------------------------------------
// 14. 2718726, 2224051, 2221050 (117-blockers): intermediate motion + persistence + 2-axis return
// ---------------------------------------------------------------------------
/proc/check_w3r_camera_offset_path()
	var/client/C = nt_client

	// Centered red square at (11,11) -> tile (3,3) [65..96, 65..96].
	var/obj/nt_render_fixture/mark = new(locate(11, 11, 1))
	mark.icon = nt_icon_solid("#ff0000")

	// Start a 16-tick animation from (0,0) to (32,32) and witness an intermediate displacement (2718726).
	animate(C, pixel_x = 32, pixel_y = 32, time = 16)
	var/mid_witnessed = 0
	var/last_mid_x = 0
	var/last_mid_y = 0
	var/last_mid_cnt = 0
	for(var/step in 1 to 6)
		sleep(2)
		var/icon/Imid = nt_w3r_capture(C, "w3r_2718726_mid_[step]", "intermediate camera displacement between (33,33) and (65,65)")
		var/list/mb = nt_w3r_xy_bounds(Imid, 33, 33, 64, 64, "red")
		last_mid_x = mb[1]
		last_mid_y = mb[3]
		last_mid_cnt = mb[5]
		if(mb[5] >= 900 && mb[1] > 33 && mb[1] < 65 && mb[3] > 33 && mb[3] < 65)
			mid_witnessed = 1
			break
	if(!mid_witnessed)
		var/mid_pred = (last_mid_cnt < 900) ? "red_missing" : ((last_mid_x >= 65 || last_mid_y >= 65) ? "stuck_at_start" : ((last_mid_x <= 33 || last_mid_y <= 33) ? "jumped_to_end" : "off_path"))
		nt_save_render_failure(C, "w3r_2718726_mid_fail", "predicate=[mid_pred] mid_min=([last_mid_x],[last_mid_y]) cnt=[last_mid_cnt]", "expected midpoint red at (49,49) with 33<min_x,min_y<65", list("cmp_mode" = "solid", "x1" = 49, "y1" = 49, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))

	// Wait for animation end and confirm DM + visual persistence at (32,32) (2224051).
	sleep(16)
	var/icon/I1 = nt_w3r_capture(C, "w3r_2224051_end", "animated camera offset persists at (32,32)")
	var/dm_persisted = (C.pixel_x == 32 && C.pixel_y == 32) ? 1 : 0
	var/list/d1 = list()
	var/vis_shifted = nt_region_solid(I1, 33, 33, 32, 32, "#ff0000", d1)
	var/list/d1o = list()
	var/old_tile_black = nt_region_solid(I1, 65, 65, 32, 32, "#000000", d1o)
	if(!vis_shifted)
		nt_save_render_failure(C, "w3r_2224051_vis", d1["summary"], "end_2_2_red", list("cmp_mode" = "solid", "x1" = 33, "y1" = 33, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
	if(!old_tile_black)
		nt_save_render_failure(C, "w3r_2224051_old", d1o["summary"], "old_3_3_black", list("cmp_mode" = "solid", "x1" = 65, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#000000"))

	// Step mob 1 tile east to (12,11) while offset stays (32,32): mark moves to tile (1,2) [1..32, 33..64].
	C.mob.loc = locate(12, 11, 1)
	var/icon/I2 = nt_w3r_capture_settled(C, "w3r_2224051_step", "offset survives mob step", 1, 33, "#ff0000")
	var/list/d2 = list()
	var/after_step_ok = nt_region_solid(I2, 1, 33, 32, 32, "#ff0000", d2)
	if(!after_step_ok)
		nt_save_render_failure(C, "w3r_2224051_stp", d2["summary"], "after_step_1_2_red", list("cmp_mode" = "solid", "x1" = 1, "y1" = 33, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))

	// Return mob to (11,11) and animate pixel_x/pixel_y back to (0,0) (2221050).
	C.mob.loc = locate(11, 11, 1)
	animate(C, pixel_x = 0, pixel_y = 0, time = 3)
	sleep(6)
	var/icon/I3 = nt_w3r_capture_settled(C, "w3r_2221050_reset", "camera animates back to (0,0)", 65, 65, "#ff0000")
	var/dm_reset = (C.pixel_x == 0 && C.pixel_y == 0) ? 1 : 0
	var/list/d3 = list()
	var/vis_centered = nt_region_solid(I3, 65, 65, 32, 32, "#ff0000", d3)
	if(!vis_centered)
		nt_save_render_failure(C, "w3r_2221050_rst", d3["summary"], "reset_3_3_red", list("cmp_mode" = "solid", "x1" = 65, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))

	CHECK_EQ(mid_witnessed, 1)
	CHECK_EQ(dm_persisted, 1)
	CHECK_EQ(vis_shifted, 1)
	CHECK_EQ(old_tile_black, 1)
	CHECK_EQ(after_step_ok, 1)
	CHECK_EQ(dm_reset, 1)
	CHECK_EQ(vis_centered, 1)

// ---------------------------------------------------------------------------
// 15. 2720464: EDGE_PERSPECTIVE with custom edge_limit clamp & return (2689723 withheld)
// ---------------------------------------------------------------------------
/proc/check_w3r_camera_edge_steps()
	var/client/C = nt_client

	var/obj/nt_render_fixture/m_in = new(locate(13, 11, 1))
	m_in.icon = nt_icon_solid("#ff0000")
	var/obj/nt_render_fixture/m_out = new(locate(14, 11, 1))
	m_out.icon = nt_icon_solid("#00ff00")

	C.perspective = EDGE_PERSPECTIVE
	C.edge_limit = "9,9 to 13,13"
	C.mob.loc = locate(11, 11, 1)

	var/icon/I1 = nt_w3r_capture(C, "w3r_2720464_center", "baseline within edge_limit")
	var/list/d1 = list()
	var/base_red_at_5_3 = nt_region_solid(I1, 129, 65, 32, 32, "#ff0000", d1)
	if(!base_red_at_5_3)
		nt_save_render_failure(C, "w3r_2720464_b1", d1["summary"], "base_5_3_red", list("cmp_mode" = "solid", "x1" = 129, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))

	// Approach edge: mob at (12,11) then (13,11); camera clamps so (13,11) stays at (5,3) and (14,11) stays hidden.
	C.mob.loc = locate(12, 11, 1)
	C.mob.loc = locate(13, 11, 1)
	var/icon/I2 = nt_w3r_capture(C, "w3r_2720464_clamped", "clamped at edge_limit")
	var/list/d2 = list()
	var/clamped_red_at_5_3 = nt_region_solid(I2, 129, 65, 32, 32, "#ff0000", d2)
	var/grn_cnt = nt_w3r_count_pixels(I2, 1, 33, 160, 96, "green")
	var/no_green_leak = (grn_cnt == 0) ? 1 : 0
	if(!clamped_red_at_5_3)
		nt_save_render_failure(C, "w3r_2720464_c2", d2["summary"], "clamped_5_3_red", list("cmp_mode" = "solid", "x1" = 129, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
	if(!no_green_leak)
		nt_save_render_failure(C, "w3r_2720464_gl", "predicate=green_leak green_px=[grn_cnt]", "no green pixel in scanned (1,33,160,96)", list("cmp_mode" = "rgb_band", "x1" = 1, "y1" = 33, "w" = 160, "h" = 96, "r_lo" = 0, "r_hi" = 255, "g_lo" = 0, "g_hi" = 139, "b_lo" = 0, "b_hi" = 255))

	// Clear edge_limit and restore MOB_PERSPECTIVE: (13,11) centers at (3,3) and (14,11) appears at (4,3).
	C.edge_limit = null
	C.perspective = MOB_PERSPECTIVE
	var/icon/I3 = nt_w3r_capture_settled(C, "w3r_2720464_unclamped", "unclamped reveals (14,11) green", 65, 65, "#ff0000")
	var/list/d3r = list()
	var/unclamped_red_at_3_3 = nt_region_solid(I3, 65, 65, 32, 32, "#ff0000", d3r)
	var/list/d3g = list()
	var/unclamped_grn_at_4_3 = nt_region_solid(I3, 97, 65, 32, 32, "#00ff00", d3g)
	if(!unclamped_red_at_3_3)
		nt_save_render_failure(C, "w3r_2720464_u3r", d3r["summary"], "unclamped_3_3_red", list("cmp_mode" = "solid", "x1" = 65, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
	if(!unclamped_grn_at_4_3)
		nt_save_render_failure(C, "w3r_2720464_u3g", d3g["summary"], "unclamped_4_3_green", list("cmp_mode" = "solid", "x1" = 97, "y1" = 65, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))

	CHECK_EQ(base_red_at_5_3, 1)
	CHECK_EQ(clamped_red_at_5_3, 1)
	CHECK_EQ(no_green_leak, 1)
	CHECK_EQ(unclamped_red_at_3_3, 1)
	CHECK_EQ(unclamped_grn_at_4_3, 1)

// ---------------------------------------------------------------------------
// 16. Preventive view reapply check (2054779 withheld — needs first-login string view harness)
// ---------------------------------------------------------------------------
/proc/check_w3r_view_reapply()
	var/client/C = nt_client

	var/obj/nt_render_fixture/c1 = new(locate(10, 10, 1))
	c1.icon = nt_icon_solid("#ff0000")
	var/obj/nt_render_fixture/c2 = new(locate(12, 10, 1))
	c2.icon = nt_icon_solid("#00ff00")
	var/obj/nt_render_fixture/c3 = new(locate(10, 12, 1))
	c3.icon = nt_icon_solid("#0000ff")
	var/obj/nt_render_fixture/c4 = new(locate(12, 12, 1))
	c4.icon = nt_icon_solid("#00ffff")

	var/icon/I1 = nt_w3r_capture(C, "w3r_view_before", "initial view=2 landmarks")
	var/list/d1r = list()
	var/b1_r = nt_region_solid(I1, 33, 33, 32, 32, "#ff0000", d1r)
	var/list/d1g = list()
	var/b1_g = nt_region_solid(I1, 97, 33, 32, 32, "#00ff00", d1g)
	var/list/d1b = list()
	var/b1_b = nt_region_solid(I1, 33, 97, 32, 32, "#0000ff", d1b)
	var/list/d1c = list()
	var/b1_c = nt_region_solid(I1, 97, 97, 32, 32, "#00ffff", d1c)
	var/before_ok = (b1_r && b1_g && b1_b && b1_c) ? 1 : 0
	if(!b1_r)
		nt_save_render_failure(C, "w3r_view_b1r", d1r["summary"], "before_2_2_red", list("cmp_mode" = "solid", "x1" = 33, "y1" = 33, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
	if(!b1_g)
		nt_save_render_failure(C, "w3r_view_b1g", d1g["summary"], "before_4_2_green", list("cmp_mode" = "solid", "x1" = 97, "y1" = 33, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))
	if(!b1_b)
		nt_save_render_failure(C, "w3r_view_b1b", d1b["summary"], "before_2_4_blue", list("cmp_mode" = "solid", "x1" = 33, "y1" = 97, "w" = 32, "h" = 32, "expected_hex" = "#0000ff"))
	if(!b1_c)
		nt_save_render_failure(C, "w3r_view_b1c", d1c["summary"], "before_4_4_cyan", list("cmp_mode" = "solid", "x1" = 97, "y1" = 97, "w" = 32, "h" = 32, "expected_hex" = "#00ffff"))

	C.view = 2
	var/icon/I2 = nt_w3r_capture(C, "w3r_view_after", "reassigned view=2 preserves landmarks")
	var/list/d2r = list()
	var/a1_r = nt_region_solid(I2, 33, 33, 32, 32, "#ff0000", d2r)
	var/list/d2g = list()
	var/a1_g = nt_region_solid(I2, 97, 33, 32, 32, "#00ff00", d2g)
	var/list/d2b = list()
	var/a1_b = nt_region_solid(I2, 33, 97, 32, 32, "#0000ff", d2b)
	var/list/d2c = list()
	var/a1_c = nt_region_solid(I2, 97, 97, 32, 32, "#00ffff", d2c)
	var/after_ok = (a1_r && a1_g && a1_b && a1_c) ? 1 : 0
	if(!a1_r)
		nt_save_render_failure(C, "w3r_view_a1r", d2r["summary"], "after_2_2_red", list("cmp_mode" = "solid", "x1" = 33, "y1" = 33, "w" = 32, "h" = 32, "expected_hex" = "#ff0000"))
	if(!a1_g)
		nt_save_render_failure(C, "w3r_view_a1g", d2g["summary"], "after_4_2_green", list("cmp_mode" = "solid", "x1" = 97, "y1" = 33, "w" = 32, "h" = 32, "expected_hex" = "#00ff00"))
	if(!a1_b)
		nt_save_render_failure(C, "w3r_view_a1b", d2b["summary"], "after_2_4_blue", list("cmp_mode" = "solid", "x1" = 33, "y1" = 97, "w" = 32, "h" = 32, "expected_hex" = "#0000ff"))
	if(!a1_c)
		nt_save_render_failure(C, "w3r_view_a1c", d2c["summary"], "after_4_4_cyan", list("cmp_mode" = "solid", "x1" = 97, "y1" = 97, "w" = 32, "h" = 32, "expected_hex" = "#00ffff"))

	CHECK_EQ(before_ok, 1)
	CHECK_EQ(after_ok, 1)

// ---------------------------------------------------------------------------
// 17. 2730565: reduced line-height compresses two distinctly colored lines (proves neither line dropped)
// ---------------------------------------------------------------------------
/proc/check_w3r_maptext_line_height()
	var/client/C = nt_client

	// Left [1..64, 65..128]: default line-height with green top line and red bottom line.
	var/obj/nt_render_fixture/lh_def = new()
	lh_def.icon = null
	lh_def.plane = 50
	lh_def.screen_loc = "1,3"
	lh_def.maptext_width = 64
	lh_def.maptext_height = 64
	lh_def.maptext = "<span style='font-size:10pt;'><span style='color:#00ff00;'>MMMM</span><br><span style='color:#ff0000;'>MMMM</span></span>"

	// Right [65..128, 65..128]: reduced line-height:40% with green top line and red bottom line.
	var/obj/nt_render_fixture/lh_tight = new()
	lh_tight.icon = null
	lh_tight.plane = 50
	lh_tight.screen_loc = "3,3"
	lh_tight.maptext_width = 64
	lh_tight.maptext_height = 64
	lh_tight.maptext = "<span style='font-size:10pt;line-height:40%;'><span style='color:#00ff00;'>MMMM</span><br><span style='color:#ff0000;'>MMMM</span></span>"

	C.screen += list(lh_def, lh_tight)
	var/icon/I = nt_w3r_capture(C, "w3r_2730565", "reduced line-height compresses two distinct lines")

	var/list/dg = nt_w3r_xy_bounds(I, 1, 65, 64, 64, "green")
	var/list/dr = nt_w3r_xy_bounds(I, 1, 65, 64, 64, "red")
	var/list/tg = nt_w3r_xy_bounds(I, 65, 65, 64, 64, "green")
	var/list/tr = nt_w3r_xy_bounds(I, 65, 65, 64, 64, "red")
	var/span_def = (dg[5] > 0 && dr[5] > 0) ? (dg[4] - dr[3] + 1) : 0
	var/span_tight = (tg[5] > 0 && tr[5] > 0) ? (tg[4] - tr[3] + 1) : 0
	if(dg[5] < 15 || dr[5] < 15 || tg[5] < 15 || tr[5] < 15 || !(span_tight < span_def))
		var/lh_pred = (dg[5] < 15 || dr[5] < 15) ? "def_line_missing" : ((tg[5] < 15 || tr[5] < 15) ? "tight_line_missing" : "span_not_compressed")
		nt_save_render_failure(C, "w3r_2730565_lh", "predicate=[lh_pred] def=g[dg[5]]/r[dr[5]]/span[span_def] tight=g[tg[5]]/r[tr[5]]/span[span_tight]", "both lines present & span_tight < span_def (ref=default, act=tight)", list("cmp_mode" = "regions_match", "x1" = 1, "y1" = 65, "x2" = 65, "y2" = 65, "w" = 64, "h" = 64))

	CHECK_EQ(dg[5] >= 15 && dr[5] >= 15, 1)
	CHECK_EQ(tg[5] >= 15 && tr[5] >= 15, 1)
	CHECK_EQ(span_tight < span_def, 1)

// ---------------------------------------------------------------------------
// 18. 2725170 & 2650839: multiline & wrapped maptext retain colored final line
// ---------------------------------------------------------------------------
/proc/check_w3r_maptext_final_line()
	var/client/C = nt_client

	// 2725170 subject at (1,4) [1..64, 97..128] vs independent stacked two-object reference at (3,4) [65..128, 97..128].
	var/obj/nt_render_fixture/mt_br = new()
	mt_br.icon = null
	mt_br.plane = 50
	mt_br.screen_loc = "1,4"
	mt_br.maptext_width = 64
	mt_br.maptext_height = 32
	mt_br.maptext = "<span style='color:#00ff00;font-size:8pt;'>FIRST</span><br><span style='color:#ff0000;font-size:8pt;'>LAST</span>"

	var/obj/nt_render_fixture/mt_br_ref_g = new()
	mt_br_ref_g.icon = null
	mt_br_ref_g.plane = 50
	mt_br_ref_g.screen_loc = "3,4"
	mt_br_ref_g.maptext_width = 64
	mt_br_ref_g.maptext_height = 32
	mt_br_ref_g.maptext_y = 12
	mt_br_ref_g.maptext = "<span style='color:#00ff00;font-size:8pt;'>FIRST</span>"

	var/obj/nt_render_fixture/mt_br_ref_r = new()
	mt_br_ref_r.icon = null
	mt_br_ref_r.plane = 50
	mt_br_ref_r.screen_loc = "3,4"
	mt_br_ref_r.maptext_width = 64
	mt_br_ref_r.maptext_height = 32
	mt_br_ref_r.maptext_y = 0
	mt_br_ref_r.maptext = "<span style='color:#ff0000;font-size:8pt;'>LAST</span>"

	// 2650839 wrapped subject at (1,2) [1..64, 33..80] vs explicit <br> reference peer at (3,2) [65..128, 33..80].
	var/obj/nt_render_fixture/mt_wrap = new()
	mt_wrap.icon = null
	mt_wrap.plane = 50
	mt_wrap.screen_loc = "1,2"
	mt_wrap.maptext_width = 44
	mt_wrap.maptext_height = 48
	mt_wrap.maptext = "<span style='color:#00ff00;font-size:8pt;'>ALPHA</span> <span style='color:#ff0000;font-size:8pt;'>OMEGA</span>"

	var/obj/nt_render_fixture/mt_wrap_ref = new()
	mt_wrap_ref.icon = null
	mt_wrap_ref.plane = 50
	mt_wrap_ref.screen_loc = "3,2"
	mt_wrap_ref.maptext_width = 64
	mt_wrap_ref.maptext_height = 48
	mt_wrap_ref.maptext = "<span style='color:#00ff00;font-size:8pt;'>ALPHA</span><br><span style='color:#ff0000;font-size:8pt;'>OMEGA</span>"

	C.screen += list(mt_br, mt_br_ref_g, mt_br_ref_r, mt_wrap, mt_wrap_ref)
	var/icon/I = nt_w3r_capture(C, "w3r_2725170_2650839", "final line visible in explicit and wrapped maptext")

	var/list/br_g = nt_w3r_xy_bounds(I, 1, 97, 64, 32, "green")
	var/list/br_r = nt_w3r_xy_bounds(I, 1, 97, 64, 32, "red")
	var/list/wr_g = nt_w3r_xy_bounds(I, 1, 33, 64, 48, "green")
	var/list/wr_r = nt_w3r_xy_bounds(I, 1, 33, 64, 48, "red")
	if(br_g[5] < 10 || br_r[5] < 10 || !(br_r[4] < br_g[3]))
		var/br_pred = (br_g[5] < 10) ? "green_missing" : ((br_r[5] < 10) ? "red_missing" : "red_not_below_green")
		nt_save_render_failure(C, "w3r_2725170_br", "predicate=[br_pred] g=[br_g[5]]([br_g[3]]..[br_g[4]]) r=[br_r[5]]([br_r[3]]..[br_r[4]])", "explicit br red below green (ref=stacked, act=br)", list("cmp_mode" = "regions_match", "x1" = 65, "y1" = 97, "x2" = 1, "y2" = 97, "w" = 64, "h" = 32))
	if(wr_g[5] < 10 || wr_r[5] < 10 || !(wr_r[4] < wr_g[3]))
		var/wr_pred = (wr_g[5] < 10) ? "green_missing" : ((wr_r[5] < 10) ? "red_missing" : "red_not_below_green")
		nt_save_render_failure(C, "w3r_2650839_wr", "predicate=[wr_pred] g=[wr_g[5]]([wr_g[3]]..[wr_g[4]]) r=[wr_r[5]]([wr_r[3]]..[wr_r[4]])", "wrapped red below green (ref=explicit_br, act=wrapped)", list("cmp_mode" = "regions_match", "x1" = 65, "y1" = 33, "x2" = 1, "y2" = 33, "w" = 64, "h" = 48))

	CHECK_EQ(br_g[5] >= 10, 1)
	CHECK_EQ(br_r[5] >= 10, 1)
	CHECK_EQ(br_r[4] < br_g[3], 1)
	CHECK_EQ(wr_g[5] >= 10, 1)
	CHECK_EQ(wr_r[5] >= 10, 1)
	CHECK_EQ(wr_r[4] < wr_g[3], 1)

// ---------------------------------------------------------------------------
// 19. 2389953 & 2257201: maptext_y shift & independent atom.color across refresh
// ---------------------------------------------------------------------------
/proc/check_w3r_maptext_offset_and_color()
	var/client/C = nt_client

	var/obj/nt_render_fixture/mt_lo = new()
	mt_lo.icon = null
	mt_lo.plane = 50
	mt_lo.screen_loc = "2,2"
	mt_lo.maptext_width = 32
	mt_lo.maptext_height = 32
	mt_lo.maptext_y = 0
	mt_lo.maptext = "<span style='color:#ffffff;font-size:8pt;'>HHHH</span>"

	var/obj/nt_render_fixture/mt_hi = new()
	mt_hi.icon = null
	mt_hi.plane = 50
	mt_hi.screen_loc = "3,2"
	mt_hi.maptext_width = 32
	mt_hi.maptext_height = 32
	mt_hi.maptext_y = 16
	mt_hi.maptext = "<span style='color:#ffffff;font-size:8pt;'>HHHH</span>"

	var/shared_txt = "<span style='color:#ffffff;font-size:8pt;'>WWWW</span>"
	var/obj/nt_render_fixture/mt_red = new()
	mt_red.icon = null
	mt_red.plane = 50
	mt_red.screen_loc = "2,4"
	mt_red.color = "#ff0000"
	mt_red.maptext_width = 32
	mt_red.maptext_height = 32
	mt_red.maptext = shared_txt

	var/obj/nt_render_fixture/mt_wht = new()
	mt_wht.icon = null
	mt_wht.plane = 50
	mt_wht.screen_loc = "4,4"
	mt_wht.color = null
	mt_wht.maptext_width = 32
	mt_wht.maptext_height = 32
	mt_wht.maptext = shared_txt

	C.screen += list(mt_lo, mt_hi, mt_red, mt_wht)
	var/icon/I1 = nt_w3r_capture(C, "w3r_2389953_init", "maptext_y shift & initial independent color")

	var/list/b_lo = nt_w3r_xy_bounds(I1, 33, 33, 32, 64, "white")
	var/list/b_hi = nt_w3r_xy_bounds(I1, 65, 33, 32, 64, "white")
	var/dy_min = b_hi[3] - b_lo[3]
	var/red_on_red = nt_w3r_count_pixels(I1, 33, 97, 32, 32, "red")
	var/wht_on_red = nt_w3r_count_pixels(I1, 33, 97, 32, 32, "white")
	var/wht_on_wht = nt_w3r_count_pixels(I1, 97, 97, 32, 32, "white")
	var/red_on_wht = nt_w3r_count_pixels(I1, 97, 97, 32, 32, "red")
	if(b_lo[5] < 10 || b_hi[5] < 10 || dy_min < 12 || dy_min > 20)
		var/dy_pred = (b_lo[5] < 10) ? "lo_missing" : ((b_hi[5] < 10) ? "hi_missing" : "dy_out_of_range")
		nt_save_render_failure(C, "w3r_2389953_dy", "predicate=[dy_pred] lo=[b_lo[3]]([b_lo[5]]) hi=[b_hi[3]]([b_hi[5]]) dy=[dy_min]", "dy in 12..20 (ref=lo_33_33, act=hi_shifted_65_49)", list("cmp_mode" = "regions_match", "x1" = 33, "y1" = 33, "x2" = 65, "y2" = 49, "w" = 32, "h" = 48))
	if(red_on_red < 10 || wht_on_red != 0 || wht_on_wht < 10 || red_on_wht != 0)
		var/c1_pred = (red_on_red < 10) ? "red_missing" : ((wht_on_red != 0) ? "white_leak_on_red" : ((wht_on_wht < 10) ? "white_missing" : "red_bleed_on_white"))
		nt_save_render_failure(C, "w3r_2257201_c1", "predicate=[c1_pred] ror=[red_on_red] wor=[wht_on_red] wow=[wht_on_wht] row=[red_on_wht]", "red stays red, white stays white (ref=red_33_97, act=wht_97_97)", list("cmp_mode" = "regions_match", "x1" = 33, "y1" = 97, "x2" = 97, "y2" = 97, "w" = 32, "h" = 32))
		if(wht_on_red != 0)
			nt_save_render_failure(C, "w3r_2257201_c1_gb", "predicate=white_leak_on_red wor=[wht_on_red]", "tinted label has no green/blue bleed", list("cmp_mode" = "rgb_band", "x1" = 33, "y1" = 97, "w" = 32, "h" = 32, "r_lo" = 0, "r_hi" = 255, "g_lo" = 0, "g_hi" = 40, "b_lo" = 0, "b_hi" = 40))

	// Refresh identical tinted and untinted labels across updates (2257201).
	mt_red.maptext = ""
	mt_wht.maptext = ""
	nt_w3r_capture(C, "w3r_2257201_cleared", "cleared before refresh")
	mt_red.maptext = shared_txt
	mt_wht.maptext = shared_txt
	var/icon/I2 = nt_w3r_capture(C, "w3r_2257201_refreshed", "refreshed identical labels keep independent colors")
	var/red2 = nt_w3r_count_pixels(I2, 33, 97, 32, 32, "red")
	var/wht2 = nt_w3r_count_pixels(I2, 97, 97, 32, 32, "white")
	var/row2 = nt_w3r_count_pixels(I2, 97, 97, 32, 32, "red")
	if(red2 < 10 || wht2 < 10 || row2 != 0)
		var/c2_pred = (red2 < 10) ? "red_missing" : ((wht2 < 10) ? "white_missing" : "red_bleed_on_white")
		nt_save_render_failure(C, "w3r_2257201_c2", "predicate=[c2_pred] red2=[red2] wht2=[wht2] row2=[row2]", "refreshed white untinted (ref=red_33_97, act=wht_97_97)", list("cmp_mode" = "regions_match", "x1" = 33, "y1" = 97, "x2" = 97, "y2" = 97, "w" = 32, "h" = 32))

	CHECK_EQ(b_lo[5] >= 10, 1)
	CHECK_EQ(b_hi[5] >= 10, 1)
	CHECK_EQ(dy_min >= 12 && dy_min <= 20, 1)
	CHECK_EQ(red_on_red >= 10, 1)
	CHECK_EQ(wht_on_red, 0)
	CHECK_EQ(wht_on_wht >= 10, 1)
	CHECK_EQ(red_on_wht, 0)
	CHECK_EQ(red2 >= 10 && wht2 >= 10 && row2 == 0, 1)

// ---------------------------------------------------------------------------
// 20. 2199294 & 2520417: underline vs strikeout gap row positions & \n vs <br> spacing parity
// ---------------------------------------------------------------------------
/proc/check_w3r_maptext_decoration_and_breaks()
	var/client/C = nt_client

	// 2199294: plain vs <u> vs <s> on "I    I" at tiles (1,4), (1,3), (1,2) [x=1..64].
	var/obj/nt_render_fixture/d_plain = new()
	d_plain.icon = null
	d_plain.plane = 50
	d_plain.screen_loc = "1,4"
	d_plain.maptext_width = 64
	d_plain.maptext_height = 32
	d_plain.maptext = "<span style='color:#ffffff;font-size:10pt;'>I&nbsp;&nbsp;&nbsp;&nbsp;I</span>"

	var/obj/nt_render_fixture/d_under = new()
	d_under.icon = null
	d_under.plane = 50
	d_under.screen_loc = "1,3"
	d_under.maptext_width = 64
	d_under.maptext_height = 32
	d_under.maptext = "<span style='color:#ffffff;font-size:10pt;'><u>I&nbsp;&nbsp;&nbsp;&nbsp;I</u></span>"

	var/obj/nt_render_fixture/d_strike = new()
	d_strike.icon = null
	d_strike.plane = 50
	d_strike.screen_loc = "1,2"
	d_strike.maptext_width = 64
	d_strike.maptext_height = 32
	d_strike.maptext = "<span style='color:#ffffff;font-size:10pt;'><s>I&nbsp;&nbsp;&nbsp;&nbsp;I</s></span>"

	// 2520417: \n before escaped angle brackets at (3,3) [65..112, 65..112] vs explicit <br> peer at (4,2) [97..144, 33..80]?
	// Put \n at (3,4) [65..128, 97..144] and explicit <br> peer at (3,2) [65..128, 33..80] (disjoint vertical boxes!).
	var/obj/nt_render_fixture/esc_nl = new()
	esc_nl.icon = null
	esc_nl.plane = 50
	esc_nl.screen_loc = "3,4"
	esc_nl.maptext_width = 64
	esc_nl.maptext_height = 48
	esc_nl.maptext = "<span style='color:#00ff00;font-size:8pt;'>TOP</span>\n<span style='color:#ff0000;font-size:8pt;'>&lt;BOT&gt;</span>"

	var/obj/nt_render_fixture/esc_br = new()
	esc_br.icon = null
	esc_br.plane = 50
	esc_br.screen_loc = "3,2"
	esc_br.maptext_width = 64
	esc_br.maptext_height = 48
	esc_br.maptext = "<span style='color:#00ff00;font-size:8pt;'>TOP</span><br><span style='color:#ff0000;font-size:8pt;'>&lt;BOT&gt;</span>"

	C.screen += list(d_plain, d_under, d_strike, esc_nl, esc_br)
	var/icon/I = nt_w3r_capture(C, "w3r_2199294_2520417", "underline below strikeout in gap & newline matches br spacing")

	// Measure blank interior gap columns on d_plain and sample exact gap-row Y positions on d_under and d_strike.
	var/list/gap = nt_w3r_find_blank_gap(I, 1, 97, 64, 32)
	var/gap_x1 = gap[1]
	var/gap_w = gap[1] ? (gap[2] - gap[1] + 1) : 0
	var/plain_gap_px = gap_w ? nt_w3r_count_pixels(I, gap_x1, 97, gap_w, 32, "white") : -1
	var/list/ug = gap_w ? nt_w3r_xy_bounds(I, gap_x1, 65, gap_w, 32, "white") : list(0, 0, 0, 0, 0)
	var/list/sg = gap_w ? nt_w3r_xy_bounds(I, gap_x1, 33, gap_w, 32, "white") : list(0, 0, 0, 0, 0)
	// Relative vertical offsets within each 32px box (65..96 vs 33..64): underline must sit strictly below strikeout!
	var/under_rel_y = ug[5] > 0 ? (ug[3] - 65) : -1
	var/strike_rel_y = sg[5] > 0 ? (sg[3] - 33) : -1
	if(gap_w < 4 || plain_gap_px != 0)
		var/gp_pred = (gap_w < 4) ? "gap_not_found" : "plain_gap_dirty"
		nt_save_render_failure(C, "w3r_2199294_gap", "predicate=[gp_pred] gap=[gap_x1]+[gap_w] plain=[plain_gap_px]", "plain gap blank (ref=plain_1_97, act=under_1_65)", list("cmp_mode" = "regions_match", "x1" = 1, "y1" = 97, "x2" = 1, "y2" = 65, "w" = 64, "h" = 32))
	if(ug[5] < 3 || sg[5] < 3 || !(under_rel_y < strike_rel_y))
		var/dec_pred = (ug[5] < 3) ? "under_stroke_missing" : ((sg[5] < 3) ? "strike_stroke_missing" : "under_not_below_strike")
		nt_save_render_failure(C, "w3r_2199294_dec", "predicate=[dec_pred] gap=[gap_x1]+[gap_w] u=[ug[5]]@y[under_rel_y] s=[sg[5]]@y[strike_rel_y]", "underline strictly below strikeout (ref=under_1_65, act=strike_1_33)", list("cmp_mode" = "regions_match", "x1" = 1, "y1" = 65, "x2" = 1, "y2" = 33, "w" = 64, "h" = 32))

	// Compare \n spacing vs explicit <br> peer spacing (extra blank line would blow up nl_gap vs br_gap).
	var/list/nl_g = nt_w3r_xy_bounds(I, 65, 97, 64, 48, "green")
	var/list/nl_r = nt_w3r_xy_bounds(I, 65, 97, 64, 48, "red")
	var/list/br_g = nt_w3r_xy_bounds(I, 65, 33, 64, 48, "green")
	var/list/br_r = nt_w3r_xy_bounds(I, 65, 33, 64, 48, "red")
	var/nl_gap = (nl_g[5] > 0 && nl_r[5] > 0) ? (nl_g[3] - nl_r[4]) : -99
	var/br_gap = (br_g[5] > 0 && br_r[5] > 0) ? (br_g[3] - br_r[4]) : -99
	var/nl_matches_br = (nl_gap > 0 && br_gap > 0 && abs(nl_gap - br_gap) <= 2) ? 1 : 0
	if(nl_g[5] < 10 || nl_r[5] < 10 || br_g[5] < 10 || br_r[5] < 10 || !nl_matches_br)
		var/nl_pred = (nl_g[5] < 10 || nl_r[5] < 10) ? "nl_line_missing" : ((br_g[5] < 10 || br_r[5] < 10) ? "br_line_missing" : "gap_mismatch")
		nt_save_render_failure(C, "w3r_2520417_nl", "predicate=[nl_pred] nl_gap=[nl_gap] br_gap=[br_gap] nl=g[nl_g[5]]/r[nl_r[5]] br=g[br_g[5]]/r[br_r[5]]", "newline gap matches br gap within 2px (ref=br_65_33, act=nl_65_97)", list("cmp_mode" = "regions_match", "x1" = 65, "y1" = 33, "x2" = 65, "y2" = 97, "w" = 64, "h" = 48))

	CHECK_EQ(gap_w >= 4 && plain_gap_px == 0, 1)
	CHECK_EQ(ug[5] >= 3 && sg[5] >= 3, 1)
	CHECK_EQ(under_rel_y < strike_rel_y, 1)
	CHECK_EQ(nl_g[5] >= 10 && nl_r[5] >= 10, 1)
	CHECK_EQ(br_g[5] >= 10 && br_r[5] >= 10, 1)
	CHECK_EQ(nl_matches_br, 1)
