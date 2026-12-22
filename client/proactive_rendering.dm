// Proactive rendering, appearance, and visual maptext test pack
// (Families 2 & 3: 02-rendering-appearance.md, 03-maptext-text-measurement.md).
// Designed to be #include'd into client/rendering.dme alongside render_helper.dm
// and registered via nt_proactive_rendering_register().
// Uses same-screenshot region comparisons, solid high-contrast icons, and GetPixel()
// with zero blind sleeps and zero platform-fragile reference PNGs.

/proc/nt_proactive_rendering_register()
	test("client/rendering/proactive/offsets_layer_plane", /proc/test_proactive_render_offsets_layer_plane)
	test("client/rendering/proactive/overlays_underlays_vis_contents", /proc/test_proactive_render_composites)
	test("client/rendering/proactive/color_alpha_blend_transform", /proc/test_proactive_render_color_blend_transform)
	test("client/rendering/proactive/render_target_and_filters", /proc/test_proactive_render_target_and_filters)
	test("client/rendering/proactive/render_icon_and_sight", /proc/test_proactive_render_icon_and_sight)
	test("client/rendering/proactive/maptext_visual_bounds_and_styles", /proc/test_proactive_render_maptext_visual)
	test("client/rendering/proactive/camera_view_and_perspective", /proc/test_proactive_render_camera_perspective)
	test("client/rendering/proactive/animate_flick_and_particles", /proc/test_proactive_render_animate_particles)
	test("client/rendering/proactive/text_mode_and_atom_text", /proc/test_proactive_render_text_mode_big_icons)

// Count non-black pixels inside [x1..x1+w-1, y1..y1+h-1] whose dominant channel matches mode
// mode: "any", "red", "blue"
/proc/nt_pro_count_region_pixels(icon/I, x1, y1, w, h, mode = "any")
	if(!istype(I) || w <= 0 || h <= 0)
		return 0
	var/cnt = 0
	for(var/dy = 0 to h - 1)
		for(var/dx = 0 to w - 1)
			var/list/rgb = nt_pixel_rgb(I.GetPixel(x1 + dx, y1 + dy))
			if(!rgb)
				continue
			var/r = rgb[1]
			var/g = rgb[2]
			var/b = rgb[3]
			if(mode == "any")
				if(r > 20 || g > 20 || b > 20)
					cnt++
			else if(mode == "red")
				if(r >= 140 && g <= 40 && b <= 40)
					cnt++
			else if(mode == "blue")
				if(b >= 140 && r <= 40 && g <= 40)
					cnt++
	return cnt

/proc/nt_pro_capture_or_crash(client/C, tag, expected_info)
	var/list/meta = list()
	var/icon/I = nt_render_capture(C, meta)
	if(!I)
		nt_save_render_failure(C, tag, "capture_error:[meta["error"]]", expected_info)
		CRASH("capture failed for [tag]: [meta["error"]]")
	return I

// 1. Pixel offsets, layer ordering, and plane ordering in a single 5x5 (160x160) screenshot.
// Viewport tiles: x=1..5 -> DM px [1..32], [33..64], [65..96], [97..128], [129..160]
// Swatches occupy top-left of (1,5) and bottom-right of (5,1); tiles (1..5, 2..4) are clean.
/proc/test_proactive_render_offsets_layer_plane()
	var/client/C = nt_client
	var/icon/red_ico = nt_icon_solid("#ff0000")
	var/icon/grn_ico = nt_icon_solid("#00ff00")
	var/icon/blu_ico = nt_icon_solid("#0000ff")

	// Control solid tiles on row y=4: (1,4)=red, (2,4)=green, (3,4)=blue
	var/obj/nt_render_fixture/ctrl_r = new()
	ctrl_r.icon = red_ico
	ctrl_r.plane = 10
	ctrl_r.screen_loc = "1,4"

	var/obj/nt_render_fixture/ctrl_g = new()
	ctrl_g.icon = grn_ico
	ctrl_g.plane = 10
	ctrl_g.screen_loc = "2,4"

	var/obj/nt_render_fixture/ctrl_b = new()
	ctrl_b.icon = blu_ico
	ctrl_b.plane = 10
	ctrl_b.screen_loc = "3,4"

	// Layer ordering on tile (1,3): higher layer (20) must overwrite lower layer (10)
	var/obj/nt_render_fixture/lay_lo = new()
	lay_lo.icon = red_ico
	lay_lo.plane = 10
	lay_lo.layer = 10
	lay_lo.screen_loc = "1,3"

	var/obj/nt_render_fixture/lay_hi = new()
	lay_hi.icon = grn_ico
	lay_hi.plane = 10
	lay_hi.layer = 20
	lay_hi.screen_loc = "1,3"

	// Plane ordering on tile (2,3): higher plane (20) with lower layer must overwrite lower plane (10)
	var/obj/nt_render_fixture/pln_lo = new()
	pln_lo.icon = red_ico
	pln_lo.plane = 10
	pln_lo.layer = 50
	pln_lo.screen_loc = "2,3"

	var/obj/nt_render_fixture/pln_hi = new()
	pln_hi.icon = blu_ico
	pln_hi.plane = 20
	pln_hi.layer = 1
	pln_hi.screen_loc = "2,3"

	// Pixel offset on map turf (11,10,1) -> viewport tile (3,2): 16x16 red box shifted by pixel_x=8, pixel_y=8 lands centered at [73..88, 41..56]
	var/obj/nt_render_fixture/off_box = new(locate(11, 10, 1))
	off_box.icon = nt_icon_box(1, 1, 16, 16, "#ff0000")
	off_box.plane = 10
	off_box.pixel_x = 8
	off_box.pixel_y = 8

	// Same-screenshot reference for centered 16x16 box without pixel_x/pixel_y on tile (4,2)
	var/obj/nt_render_fixture/ref_box = new()
	ref_box.icon = nt_icon_box(9, 9, 24, 24, "#ff0000")
	ref_box.plane = 10
	ref_box.screen_loc = "4,2"

	C.screen += list(ctrl_r, ctrl_g, ctrl_b, lay_lo, lay_hi, pln_lo, pln_hi, ref_box)

	var/icon/I = nt_pro_capture_or_crash(C, "pro_offsets_layer_plane", "layer/plane/offset")

	// Independently verify solid controls before region comparisons (prevents empty-vs-empty false passes)
	CHECK_EQ(nt_region_solid(I, 1, 97, 32, 32, "#ff0000", null), 1)
	CHECK_EQ(nt_region_solid(I, 33, 97, 32, 32, "#00ff00", null), 1)
	CHECK_EQ(nt_region_solid(I, 65, 97, 32, 32, "#0000ff", null), 1)

	// Layer test (1,3) [1,65] matches green control (2,4) [33,97]
	CHECK_EQ(nt_regions_match(I, 1, 65, 33, 97, 32, 32, null), 1)
	CHECK_EQ(nt_regions_match(I, 1, 65, 1, 97, 32, 32, null), 0)

	// Plane test (2,3) [33,65] matches blue control (3,4) [65,97]
	CHECK_EQ(nt_regions_match(I, 33, 65, 65, 97, 32, 32, null), 1)

	// Pixel offset test (3,2) [65,33] matches baked-offset reference (4,2) [97,33]
	CHECK_EQ(nt_regions_match(I, 65, 33, 97, 33, 32, 32, null), 1)
	CHECK_EQ(nt_region_solid(I, 73, 41, 16, 16, "#ff0000", null), 1)
	CHECK_EQ(nt_opaque_pixel(I.GetPixel(66, 34)), "#000000")

/obj/nt_render_fixture/pro_vis_hidden
	vis_flags = VIS_INHERIT_PLANE | VIS_HIDE

// 2. Overlays, underlays, and vis_contents (including VIS_HIDE boundary).
/proc/test_proactive_render_composites()
	var/client/C = nt_client

	// Reference expected composite on (1,4): 32x32 green base, 16x16 red center, 8x8 blue core
	var/icon/ref_ico = nt_icon_solid("#00ff00")
	ref_ico.DrawBox("#ff0000", 9, 9, 24, 24)
	ref_ico.DrawBox("#0000ff", 13, 13, 20, 20)
	var/obj/nt_render_fixture/ref_comp = new()
	ref_comp.icon = ref_ico
	ref_comp.plane = 10
	ref_comp.screen_loc = "1,4"

	// Test atom on (2,4): 16x16 red icon + 32x32 green underlay + 8x8 blue overlay
	var/obj/nt_render_fixture/test_comp = new()
	test_comp.icon = nt_icon_box(9, 9, 24, 24, "#ff0000")
	test_comp.plane = 10
	test_comp.underlays += nt_icon_solid("#00ff00")
	test_comp.overlays += nt_icon_box(13, 13, 20, 20, "#0000ff")
	test_comp.screen_loc = "2,4"

	// vis_contents child tracking parent on (3,4)
	var/obj/nt_render_fixture/vis_parent = new()
	vis_parent.icon = nt_icon_solid("#00ff00")
	vis_parent.plane = 10
	vis_parent.layer = 10
	vis_parent.screen_loc = "3,4"

	var/obj/nt_render_fixture/vis_child = new()
	vis_child.icon = nt_icon_box(9, 9, 24, 24, "#ff0000")
	vis_child.vis_flags = VIS_INHERIT_PLANE
	vis_child.layer = 12
	vis_parent.vis_contents += vis_child

	var/obj/nt_render_fixture/vis_core = new()
	vis_core.icon = nt_icon_box(13, 13, 20, 20, "#0000ff")
	vis_core.vis_flags = VIS_INHERIT_PLANE
	vis_core.layer = 14
	vis_parent.vis_contents += vis_core

	// VIS_HIDE boundary on (4,4): hidden child must not draw over black tile
	var/obj/nt_render_fixture/hide_parent = new()
	hide_parent.icon = null
	hide_parent.plane = 10
	hide_parent.screen_loc = "4,4"

	var/obj/nt_render_fixture/pro_vis_hidden/hide_child = new()
	hide_child.icon = nt_icon_solid("#ff0000")
	hide_parent.vis_contents += hide_child

	C.screen += list(ref_comp, test_comp, vis_parent, hide_parent)

	var/icon/I = nt_pro_capture_or_crash(C, "pro_composites", "overlays/underlays/vis_contents")

	// Independently verify baked composite interior (green edge, red mid, blue core)
	CHECK_EQ(nt_opaque_pixel(I.GetPixel(2, 98)), "#00ff00")
	CHECK_EQ(nt_opaque_pixel(I.GetPixel(10, 106)), "#ff0000")
	CHECK_EQ(nt_opaque_pixel(I.GetPixel(16, 112)), "#0000ff")
	// Overlay+underlay composite (2,4) [33,97] matches baked reference (1,4) [1,97]
	CHECK_EQ(nt_regions_match(I, 1, 97, 33, 97, 32, 32, null), 1)
	// vis_contents composite (3,4) [65,97] matches baked reference (1,4) [1,97]
	CHECK_EQ(nt_regions_match(I, 1, 97, 65, 97, 32, 32, null), 1)
	// VIS_HIDE tile (4,4) [97,97] stays pure black (515.1638+ fixed VIS_HIDE appearance update)
	if(C.byond_version > 515 || (C.byond_version == 515 && C.byond_build >= 1638))
		CHECK_EQ(nt_region_solid(I, 97, 97, 32, 32, "#000000", null), 1)

// 3. Color tint, color matrix swap, RESET_COLOR, BLEND_ADD, and 2D matrix transform.
/proc/test_proactive_render_color_blend_transform()
	var/client/C = nt_client
	var/icon/white_ico = nt_icon_solid("#ffffff")
	var/icon/red_ico = nt_icon_solid("#ff0000")
	var/icon/blu_ico = nt_icon_solid("#0000ff")

	// Controls on row y=4: (1,4)=#00ff00, (2,4)=#0000ff, (3,4)=#ff00ff
	var/obj/nt_render_fixture/ctrl_g = new()
	ctrl_g.icon = nt_icon_solid("#00ff00")
	ctrl_g.plane = 10
	ctrl_g.screen_loc = "1,4"

	var/obj/nt_render_fixture/ctrl_b = new()
	ctrl_b.icon = blu_ico
	ctrl_b.plane = 10
	ctrl_b.screen_loc = "2,4"

	var/obj/nt_render_fixture/ctrl_m = new()
	ctrl_m.icon = nt_icon_solid("#ff00ff")
	ctrl_m.plane = 10
	ctrl_m.screen_loc = "3,4"

	// Hex color tint on (1,3): white * #00ff00 == #00ff00
	var/obj/nt_render_fixture/tint_obj = new()
	tint_obj.icon = white_ico
	tint_obj.color = "#00ff00"
	tint_obj.plane = 10
	tint_obj.screen_loc = "1,3"

	// Color matrix channel swap on (2,3): swaps R and B on red icon -> #0000ff
	var/obj/nt_render_fixture/mat_obj = new()
	mat_obj.icon = red_ico
	mat_obj.color = list(0,0,1, 0,1,0, 1,0,0)
	mat_obj.plane = 10
	mat_obj.screen_loc = "2,3"

	// BLEND_ADD on (3,3): red base + blue additive overlay (KEEP_TOGETHER) == #ff00ff
	var/obj/nt_render_fixture/add_obj = new()
	add_obj.icon = red_ico
	add_obj.plane = 10
	add_obj.appearance_flags = KEEP_TOGETHER
	var/mutable_appearance/add_ov = new()
	add_ov.icon = blu_ico
	add_ov.plane = FLOAT_PLANE
	add_ov.layer = FLOAT_LAYER
	add_ov.blend_mode = BLEND_ADD
	add_obj.overlays += add_ov
	add_obj.screen_loc = "3,3"

	// RESET_COLOR on (4,3): parent tinted red, child resets inherited color to green -> pure green;
	// also verify mutable_appearance snapshot assigned to overlays is unaffected by later mutation
	var/obj/nt_render_fixture/rst_obj = new()
	rst_obj.icon = white_ico
	rst_obj.color = "#ff0000"
	rst_obj.plane = 10
	var/mutable_appearance/rst_ov = new()
	rst_ov.icon = nt_icon_solid("#00ff00")
	rst_ov.plane = FLOAT_PLANE
	rst_ov.layer = FLOAT_LAYER
	rst_ov.appearance_flags = RESET_COLOR
	rst_obj.overlays += rst_ov
	rst_ov.color = "#0000ff"
	rst_obj.screen_loc = "4,3"

	// 2D matrix transform on (2,2): 16x16 top-left box rotated 180 deg moves to bottom-right;
	// compare against baked bottom-right reference on (3,2)
	var/obj/nt_render_fixture/xform_obj = new()
	xform_obj.icon = nt_icon_box(1, 17, 16, 32, "#00ff00")
	xform_obj.transform = matrix(180, MATRIX_ROTATE)
	xform_obj.plane = 10
	xform_obj.screen_loc = "2,2"

	var/obj/nt_render_fixture/xform_ref = new()
	xform_ref.icon = nt_icon_box(17, 1, 32, 16, "#00ff00")
	xform_ref.plane = 10
	xform_ref.screen_loc = "3,2"

	// Partial alpha (128) red square over black on (1,2) -> intermediate red channel (60..195)
	var/obj/nt_render_fixture/alpha_obj = new()
	alpha_obj.icon = red_ico
	alpha_obj.alpha = 128
	alpha_obj.plane = 10
	alpha_obj.screen_loc = "1,2"

	C.screen += list(ctrl_g, ctrl_b, ctrl_m, tint_obj, mat_obj, add_obj, rst_obj, xform_obj, xform_ref, alpha_obj)

	var/icon/I = nt_pro_capture_or_crash(C, "pro_color_blend_transform", "color/matrix/blend/transform")

	CHECK_EQ(nt_region_solid(I, 1, 97, 32, 32, "#00ff00", null), 1)
	CHECK_EQ(nt_region_solid(I, 33, 97, 32, 32, "#0000ff", null), 1)
	CHECK_EQ(nt_region_solid(I, 65, 97, 32, 32, "#ff00ff", null), 1)
	CHECK_EQ(nt_regions_match(I, 1, 65, 1, 97, 32, 32, null), 1)
	CHECK_EQ(nt_regions_match(I, 33, 65, 33, 97, 32, 32, null), 1)
	CHECK_EQ(nt_regions_match(I, 65, 65, 65, 97, 32, 32, null), 1)
	CHECK_EQ(nt_regions_match(I, 97, 65, 1, 97, 32, 32, null), 1)
	CHECK_EQ(nt_regions_match(I, 33, 33, 65, 33, 32, 32, null), 1)
	var/list/a_rgb = nt_pixel_rgb(I.GetPixel(16, 48))
	CHECK_EQ(islist(a_rgb) && a_rgb[1] >= 60 && a_rgb[1] <= 195 && a_rgb[2] <= 10 && a_rgb[3] <= 10, 1)

// 4. render_target/render_source (*-prefixed hidden target) and outline/color/alpha filters.
/proc/test_proactive_render_target_and_filters()
	var/client/C = nt_client

	// *-prefixed render_target on (1,4) must remain hidden on its own tile
	var/obj/nt_render_fixture/rt_src = new()
	rt_src.icon = nt_icon_solid("#ffff00")
	rt_src.render_target = "*pro_rt_yellow"
	rt_src.plane = 10
	rt_src.screen_loc = "1,4"

	// render_source on (2,4) displays the yellow target identically to control on (3,4)
	var/obj/nt_render_fixture/rt_dst = new()
	rt_dst.render_source = "*pro_rt_yellow"
	rt_dst.plane = 10
	rt_dst.screen_loc = "2,4"

	var/obj/nt_render_fixture/ctrl_y = new()
	ctrl_y.icon = nt_icon_solid("#ffff00")
	ctrl_y.plane = 10
	ctrl_y.screen_loc = "3,4"

	// Outline filter on (1,3): 16x16 white center box with 2px red outline
	var/obj/nt_render_fixture/out_obj = new()
	out_obj.icon = nt_icon_box(9, 9, 24, 24, "#ffffff")
	out_obj.filters = filter(type = "outline", size = 2, color = "#ff0000")
	out_obj.plane = 10
	out_obj.screen_loc = "1,3"

	// Color filter on (2,3): swaps R and B channels via color matrix on red box -> pure blue
	var/obj/nt_render_fixture/colf_obj = new()
	colf_obj.icon = nt_icon_solid("#ff0000")
	colf_obj.filters = filter(type = "color", color = list(0,0,1, 0,1,0, 1,0,0))
	colf_obj.plane = 10
	colf_obj.screen_loc = "2,3"

	// Alpha mask filter with icon mask on (3,3): keeps only top-left 16x16 quadrant of red icon
	var/obj/nt_render_fixture/alph_obj = new()
	alph_obj.icon = nt_icon_solid("#ff0000")
	alph_obj.filters = filter(type = "alpha", icon = nt_icon_box(1, 17, 16, 32, "#ffffff"))
	alph_obj.plane = 10
	alph_obj.screen_loc = "3,3"

	var/obj/nt_render_fixture/alph_ref = new()
	alph_ref.icon = nt_icon_box(1, 17, 16, 32, "#ff0000")
	alph_ref.plane = 10
	alph_ref.screen_loc = "4,3"

	C.screen += list(rt_src, rt_dst, ctrl_y, out_obj, colf_obj, alph_obj, alph_ref)

	var/icon/I = nt_pro_capture_or_crash(C, "pro_rt_filters", "render_target/filters")

	// *-prefixed render_target stays black on (1,4) [1,97]
	CHECK_EQ(nt_region_solid(I, 1, 97, 32, 32, "#000000", null), 1)
	// render_source on (2,4) [33,97] matches yellow control (3,4) [65,97]
	CHECK_EQ(nt_regions_match(I, 33, 97, 65, 97, 32, 32, null), 1)
	// Outline filter on (1,3) [1,65]: center pixel is white, 1px outside box is red
	CHECK_EQ(nt_opaque_pixel(I.GetPixel(16, 80)), "#ffffff")
	CHECK_EQ(nt_opaque_pixel(I.GetPixel(8, 80)), "#ff0000")
	CHECK_EQ(nt_opaque_pixel(I.GetPixel(25, 80)), "#ff0000")
	// Color filter on (2,3) [33,65] is solid blue
	CHECK_EQ(nt_region_solid(I, 33, 65, 32, 32, "#0000ff", null), 1)
	// Alpha mask filter on (3,3) [65,65] matches masked reference on (4,3) [97,65]
	CHECK_EQ(nt_regions_match(I, 65, 65, 97, 65, 32, 32, null), 1)

// 5. client.RenderIcon() and mob invisibility/see_invisible visibility gating.
/proc/test_proactive_render_icon_and_sight()
	var/client/C = nt_client

	// RenderIcon() returns a cache file (not an /icon datum); wrap in icon() to inspect pixels
	var/obj/nt_render_fixture/ri_red = new()
	ri_red.icon = nt_icon_solid("#ff0000")
	var/raw1 = C.RenderIcon(ri_red)
	CHECK_EQ(isfile(raw1), 1)
	if(isfile(raw1))
		var/icon/out1 = icon(raw1)
		CHECK_EQ(out1.Width(), 32)
		CHECK_EQ(out1.Height(), 32)
		CHECK_EQ(nt_opaque_pixel(out1.GetPixel(16, 16)), "#ff0000")

	// Second call with smaller green box must clear prior red pixels (515.1593 regression guard)
	var/obj/nt_render_fixture/ri_grn = new()
	ri_grn.icon = nt_icon_box(13, 13, 20, 20, "#00ff00")
	var/raw2 = C.RenderIcon(ri_grn)
	CHECK_EQ(isfile(raw2), 1)
	if(isfile(raw2))
		var/icon/out2 = icon(raw2)
		CHECK_EQ(out2.Width(), 32)
		CHECK_EQ(out2.Height(), 32)
		CHECK_EQ(nt_opaque_pixel(out2.GetPixel(16, 16)), "#00ff00")
		CHECK_EQ(isnull(out2.GetPixel(2, 2)), 1)

	// Sight gating on map turf (center (11,11) -> viewport (3,3) [65..96, 65..96]) with always-visible neighbor at (12,11) -> (4,3) [97..128, 65..96]
	var/obj/nt_render_fixture/ghost_obj = new(locate(11, 11, 1))
	ghost_obj.icon = nt_icon_solid("#ff0000")
	ghost_obj.invisibility = 50
	ghost_obj.plane = 10

	var/obj/nt_render_fixture/vis_neighbor = new(locate(12, 11, 1))
	vis_neighbor.icon = nt_icon_solid("#00ff00")
	vis_neighbor.invisibility = 0
	vis_neighbor.plane = 10

	C.perspective = MOB_PERSPECTIVE
	C.mob.see_invisible = 0
	var/icon/I_hidden0 = nt_pro_capture_or_crash(C, "pro_sight_0", "invisibility=50 see=0")
	CHECK_EQ(nt_region_solid(I_hidden0, 65, 65, 32, 32, "#000000", null), 1)
	CHECK_EQ(nt_region_solid(I_hidden0, 97, 65, 32, 32, "#00ff00", null), 1)

	C.mob.see_invisible = 49
	var/icon/I_hidden49 = nt_pro_capture_or_crash(C, "pro_sight_49", "invisibility=50 see=49")
	CHECK_EQ(nt_region_solid(I_hidden49, 65, 65, 32, 32, "#000000", null), 1)
	CHECK_EQ(nt_region_solid(I_hidden49, 97, 65, 32, 32, "#00ff00", null), 1)

	C.mob.see_invisible = 50
	var/icon/I_shown = nt_pro_capture_or_crash(C, "pro_sight_50", "invisibility=50 see=50")
	CHECK_EQ(nt_region_solid(I_shown, 65, 65, 32, 32, "#ff0000", null), 1)
	CHECK_EQ(nt_region_solid(I_shown, 97, 65, 32, 32, "#00ff00", null), 1)

// 6. Visual maptext bounds, color channel integrity, nowrap vs wrap, and malformed CSS safety.
/proc/test_proactive_render_maptext_visual()
	var/client/C = nt_client

	// Red maptext in tile (1,4) [1..32, 97..128] and blue maptext in tile (2,4) [33..64, 97..128]
	var/obj/nt_render_fixture/mt_red = new()
	mt_red.plane = 10
	mt_red.maptext_width = 32
	mt_red.maptext_height = 32
	mt_red.maptext = "<span style='color: #ff0000; font-size: 10px'>RED</span>"
	mt_red.screen_loc = "1,4"

	var/obj/nt_render_fixture/mt_blue = new()
	mt_blue.plane = 10
	mt_blue.maptext_width = 32
	mt_blue.maptext_height = 32
	mt_blue.maptext = "<span style='color: #0000ff; font-size: 10px'>BLU</span>"
	mt_blue.screen_loc = "2,4"

	// Ampersand & inline tag width safety check on (3,4) [65..96, 97..128]
	var/obj/nt_render_fixture/mt_safe = new()
	mt_safe.plane = 10
	mt_safe.maptext_width = 32
	mt_safe.maptext_height = 32
	mt_safe.maptext = "<span style='color: #00ff00; font-size: 8px'>&amp;<span>aaa</span>b</span>"
	mt_safe.screen_loc = "3,4"

	// Wrapped maptext vs white-space: nowrap on row y=2..3
	var/obj/nt_render_fixture/mt_wrap = new()
	mt_wrap.plane = 10
	mt_wrap.maptext_width = 32
	mt_wrap.maptext_height = 64
	mt_wrap.maptext = "<div style='color: #ffffff; font-size: 10px; vertical-align: top'>ONE TWO THREE FOUR FIVE</div>"
	mt_wrap.screen_loc = "1,2"

	var/obj/nt_render_fixture/mt_nowrap = new()
	mt_nowrap.plane = 10
	mt_nowrap.maptext_width = 32
	mt_nowrap.maptext_height = 64
	mt_nowrap.maptext = "<div style='color: #ffffff; font-size: 10px; vertical-align: top; white-space: nowrap'>ONE TWO THREE FOUR FIVE</div>"
	mt_nowrap.screen_loc = "3,2"

	C.screen += list(mt_red, mt_blue, mt_safe, mt_wrap, mt_nowrap)

	var/icon/I1 = nt_pro_capture_or_crash(C, "pro_maptext_1", "maptext colors/bounds/wrap")

	// Channel preservation: red tile has red pixels and zero blue; blue tile has blue and zero red
	CHECK_EQ(nt_pro_count_region_pixels(I1, 1, 97, 32, 32, "red") > 0, 1)
	CHECK_EQ(nt_pro_count_region_pixels(I1, 1, 97, 32, 32, "blue"), 0)
	CHECK_EQ(nt_pro_count_region_pixels(I1, 33, 97, 32, 32, "blue") > 0, 1)
	CHECK_EQ(nt_pro_count_region_pixels(I1, 33, 97, 32, 32, "red"), 0)
	// Valid & + inline span renders without hang and produces visible pixels
	CHECK_EQ(nt_pro_count_region_pixels(I1, 65, 97, 32, 32, "any") > 0, 1)
	// Unpopulated neighbor (4,4) [97..128, 97..128] remains solid black (containment check)
	CHECK_EQ(nt_region_solid(I1, 97, 97, 32, 32, "#000000", null), 1)

	// Prove wrapped text actually wraps into lower row, and on 516.1670+ nowrap renders ink in top row and alters lower-row layout
	var/wrap_lower = nt_pro_count_region_pixels(I1, 1, 33, 32, 32, "any")
	CHECK_EQ(wrap_lower > 0, 1)
	if(C.byond_version > 516 || (C.byond_version == 516 && C.byond_build >= 1670))
		var/nowrap_top = nt_pro_count_region_pixels(I1, 65, 65, 32, 32, "any")
		CHECK_EQ(nowrap_top > 0, 1)
		CHECK_EQ(nt_regions_match(I1, 1, 33, 65, 33, 32, 32, null), 0)

	// Clearing maptext = null removes rendered pixels on red tile while leaving blue sibling intact
	mt_red.maptext = null
	var/icon/I2 = nt_pro_capture_or_crash(C, "pro_maptext_cleared", "maptext cleared")
	CHECK_EQ(nt_region_solid(I2, 1, 97, 32, 32, "#000000", null), 1)
	CHECK_EQ(nt_pro_count_region_pixels(I2, 33, 97, 32, 32, "blue") > 0, 1)

// 7. Camera view, eye decoupling, client.dir rotation, EDGE_PERSPECTIVE clamping, and lazy_eye/edge_limit.
/proc/test_proactive_render_camera_perspective()
	var/client/C = nt_client

	var/obj/nt_render_fixture/mark_center = new(locate(11, 11, 1))
	mark_center.icon = nt_icon_solid("#ff0000")
	mark_center.plane = 10

	var/obj/nt_render_fixture/mark_north = new(locate(11, 12, 1))
	mark_north.icon = nt_icon_solid("#0000ff")
	mark_north.plane = 10

	var/obj/nt_render_fixture/mark_east = new(locate(14, 11, 1))
	mark_east.icon = nt_icon_solid("#00ff00")
	mark_east.plane = 10

	var/obj/nt_render_fixture/mark_corner = new(locate(2, 2, 1))
	mark_corner.icon = nt_icon_solid("#00ffff")
	mark_corner.plane = 10

	// MOB_PERSPECTIVE centered on (11,11,1): center (3,3) is red, north (3,4) is blue
	C.perspective = MOB_PERSPECTIVE
	C.eye = C.mob
	C.dir = NORTH
	var/icon/I_mob = nt_pro_capture_or_crash(C, "pro_cam_mob", "MOB_PERSPECTIVE at 11,11")
	CHECK_EQ(nt_region_solid(I_mob, 65, 65, 32, 32, "#ff0000", null), 1)
	CHECK_EQ(nt_region_solid(I_mob, 65, 97, 32, 32, "#0000ff", null), 1)
	CHECK_EQ(nt_region_solid(I_mob, 97, 65, 32, 32, "#000000", null), 1)

	// EYE_PERSPECTIVE shifted to (14,11,1): center (3,3) becomes green
	C.perspective = EYE_PERSPECTIVE
	C.eye = locate(14, 11, 1)
	var/icon/I_eye = nt_pro_capture_or_crash(C, "pro_cam_eye", "EYE_PERSPECTIVE at 14,11")
	CHECK_EQ(nt_region_solid(I_eye, 65, 65, 32, 32, "#00ff00", null), 1)

	// Camera rotation (client.dir = EAST): north marker (11,12,1) rotates left to viewport (2,3) [33,65]
	C.eye = locate(11, 11, 1)
	C.dir = EAST
	var/icon/I_rot = nt_pro_capture_or_crash(C, "pro_cam_rot_east", "client.dir=EAST rotation")
	CHECK_EQ(nt_region_solid(I_rot, 65, 65, 32, 32, "#ff0000", null), 1)
	CHECK_EQ(nt_region_solid(I_rot, 33, 65, 32, 32, "#0000ff", null), 1)
	CHECK_EQ(nt_region_solid(I_rot, 65, 97, 32, 32, "#000000", null), 1)
	C.dir = NORTH

	// EDGE_PERSPECTIVE near map corner (1,1,1): clamps viewport so (2,2,1) renders at viewport (2,2) [33,33]
	C.mob.loc = locate(1, 1, 1)
	C.eye = C.mob
	C.perspective = EDGE_PERSPECTIVE
	C.lazy_eye = 1
	C.edge_limit = "1,1 to 21,21"
	CHECK_EQ(C.lazy_eye, 1)
	CHECK_EQ(C.edge_limit, "1,1 to 21,21")
	var/icon/I_edge = nt_pro_capture_or_crash(C, "pro_cam_edge", "EDGE_PERSPECTIVE corner clamp")
	CHECK_EQ(nt_region_solid(I_edge, 33, 33, 32, 32, "#00ffff", null), 1)
	CHECK_EQ(nt_region_solid(I_edge, 97, 97, 32, 32, "#000000", null), 1)

	// Non-square view var round-trip, then clean restore
	C.view = "7x5"
	CHECK_EQ(C.view, "7x5")
	C.view = 2
	C.lazy_eye = 0
	C.edge_limit = null
	C.perspective = MOB_PERSPECTIVE
	C.mob.loc = locate(11, 11, 1)
	C.eye = C.mob

/particles/nt_pro_static_dot
	width = 32
	height = 32
	count = 8
	spawning = 8
	lifespan = 100
	fade = 0

/particles/nt_pro_zero_dot
	width = 32
	height = 32
	count = 0
	spawning = 0
	lifespan = 100
	fade = 0

// 8. animate() instant + ANIMATION_SLICE mid-frame, flick(), animate_movement, and /particles + .add-particles.
/proc/test_proactive_render_animate_particles()
	var/client/C = nt_client

	// Instant zero-time animate() step on (1,4): white -> #00ff00
	var/obj/nt_render_fixture/anim_now = new()
	anim_now.icon = nt_icon_solid("#ffffff")
	anim_now.plane = 10
	anim_now.screen_loc = "1,4"

	// Deterministic mid-frame ANIMATION_SLICE on (2,4): white -> #00ff00 sliced halfway (R/B intermediate, G high)
	var/obj/nt_render_fixture/anim_mid = new()
	anim_mid.icon = nt_icon_solid("#ffffff")
	anim_mid.plane = 10
	anim_mid.screen_loc = "2,4"

	// Static green particle emitter on (3,4) vs count=0 silent emitter on (4,4)
	var/obj/nt_render_fixture/p_live = new()
	p_live.icon = null
	p_live.plane = 10
	p_live.screen_loc = "3,4"
	var/particles/nt_pro_static_dot/pd_live = new()
	pd_live.icon = nt_icon_solid("#00ff00")
	p_live.particles = pd_live

	var/obj/nt_render_fixture/p_zero = new()
	p_zero.icon = null
	p_zero.plane = 10
	p_zero.screen_loc = "4,4"
	var/particles/nt_pro_zero_dot/pd_zero = new()
	pd_zero.icon = nt_icon_solid("#ff0000")
	p_zero.particles = pd_zero

	// animate_movement var round-trip and non-crashing flick()
	var/obj/nt_render_fixture/mv_obj = new(locate(11, 10, 1))
	mv_obj.icon = nt_icon_solid("#0000ff")
	mv_obj.plane = 10
	mv_obj.animate_movement = NO_STEPS
	CHECK_EQ(mv_obj.animate_movement, NO_STEPS)
	mv_obj.animate_movement = SLIDE_STEPS
	CHECK_EQ(mv_obj.animate_movement, SLIDE_STEPS)
	mv_obj.animate_movement = FORWARD_STEPS
	CHECK_EQ(mv_obj.animate_movement, FORWARD_STEPS)

	C.screen += list(anim_now, anim_mid, p_live, p_zero)

	animate(anim_now, color = "#00ff00", time = 0)
	animate(anim_mid, color = "#00ff00", time = 20)
	animate(anim_mid, delay = 10, time = 1, loop = -1, flags = ANIMATION_SLICE)
	CHECK_CALL(flick(nt_icon_solid("#ffff00"), mv_obj))

	// On 516.1656+, invoke .add-particles burst on live emitter cleanly
	if(C.byond_version > 516 || (C.byond_version == 516 && C.byond_build >= 1656))
		winset(C, null, list("command" = ".add-particles \ref[p_live] 4"))

	var/icon/I = nt_pro_capture_or_crash(C, "pro_anim_particles", "animate/slice/particles")

	// Zero-time animate() applied exact #00ff00 on (1,4) [1,97]
	CHECK_EQ(nt_region_solid(I, 1, 97, 32, 32, "#00ff00", null), 1)
	// ANIMATION_SLICE mid-frame on (2,4) [33,97] holds intermediate R/B with full G
	var/list/mid_rgb = nt_pixel_rgb(I.GetPixel(48, 112))
	CHECK_EQ(islist(mid_rgb) && mid_rgb[2] >= 240 && mid_rgb[1] >= 60 && mid_rgb[1] <= 195 && mid_rgb[3] >= 60 && mid_rgb[3] <= 195, 1)
	// Live particle emitter on (3,4) [65,97] renders visible pixels; count=0 emitter on (4,4) [97,97] stays black
	CHECK_EQ(nt_pro_count_region_pixels(I, 65, 97, 32, 32, "any") > 0, 1)
	CHECK_EQ(nt_region_solid(I, 97, 97, 32, 32, "#000000", null), 1)

	// Cancel animation and clear particle datums cleanly
	animate(anim_mid)
	p_live.particles = null
	p_zero.particles = null

// 9. Big 64x64 icon overhang in TOPDOWN_MAP, /atom/var/text + /atom/var/suffix, and text-mode toggle.
/proc/test_proactive_render_text_mode_big_icons()
	var/client/C = nt_client

	// Big 64x64 solid green icon placed on map turf (10,10,1) -> viewport (2,2) [33..64, 33..64],
	// overhanging into (3,2), (2,3), and (3,3) [33..96, 33..96]
	var/icon/big64 = nt_icon_blank32()
	big64.Scale(64, 64)
	big64.DrawBox("#00ff00", 1, 1, 64, 64)
	var/obj/nt_render_fixture/big_obj = new(locate(10, 10, 1))
	big_obj.icon = big64
	big_obj.plane = 10

	// /atom/var/text and /atom/var/suffix ordinary and boundary round-trips
	var/obj/nt_render_fixture/txt_obj = new(locate(12, 12, 1))
	txt_obj.plane = 10
	txt_obj.text = "#"
	txt_obj.suffix = " (ok)"
	CHECK_EQ(txt_obj.text, "#")
	CHECK_EQ(txt_obj.suffix, " (ok)")
	txt_obj.text = ""
	CHECK_EQ(txt_obj.text, "")
	txt_obj.text = "AB"
	CHECK_EQ(txt_obj.text, "AB")

	var/icon/I_big = nt_pro_capture_or_crash(C, "pro_big_icon", "64x64 big icon overhang")
	CHECK_EQ(nt_region_solid(I_big, 33, 33, 64, 64, "#00ff00", null), 1)
	CHECK_EQ(nt_region_solid(I_big, 97, 97, 32, 32, "#000000", null), 1)

	// Toggle text-mode=true on map control, verify sync + readback, then restore text-mode=false
	// and confirm subsequent graphical capture remains intact
	winset(C, "map", "text-mode=true")
	CHECK_EQ(winget(C, "map", "text-mode"), "true")
	CHECK_EQ(nt_render_sync_client(C), 1)
	winset(C, "map", "text-mode=false")
	CHECK_EQ(winget(C, "map", "text-mode"), "false")

	var/icon/I_post = nt_pro_capture_or_crash(C, "pro_post_text_mode", "post text-mode restore")
	CHECK_EQ(nt_region_solid(I_post, 33, 33, 64, 64, "#00ff00", null), 1)
