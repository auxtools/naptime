// Registration-free shared world, fixtures, callbacks, verbs, and baseline reset for input suites.
// Included by both client/input.dme and client/input_wave23.dme.

/world
	name = "naptime_input"
	maxx = 7
	maxy = 7
	maxz = 2
	view = 2
	icon_size = 32
	turf = /turf/nt_floor
	mob = /mob/nt_tester

/turf/nt_floor
	name = "floor"
	mouse_opacity = 2

/turf/nt_floor/New()
	..()
	icon = nt_in_icon_solid("#202020")

/turf/nt_vis_red
	name = "vis_red"
	mouse_opacity = 2

/turf/nt_vis_red/New()
	..()
	icon = nt_in_icon_solid("#e02020")

/mob/nt_tester
	name = "tester"
	mouse_opacity = 2

/mob/nt_tester/New()
	..()
	icon = nt_in_icon_solid("#d0d0d0")

/obj/nt_target_a
	name = "target_a"
	mouse_opacity = 2

/obj/nt_target_a/New()
	..()
	icon = nt_in_icon_solid("#e02020")

/obj/nt_target_b
	name = "target_b"
	mouse_opacity = 2

/obj/nt_target_b/New()
	..()
	icon = nt_in_icon_solid("#2060e0")

/obj/nt_hud_src
	name = "hud_src"
	screen_loc = "1,1"
	mouse_opacity = 2

/obj/nt_hud_src/New()
	..()
	icon = nt_in_icon_solid("#20c040")

/obj/nt_hud_dst
	name = "hud_dst"
	screen_loc = "5,1"
	mouse_opacity = 2

/obj/nt_hud_dst/New()
	..()
	icon = nt_in_icon_solid("#e0c020")

/obj/nt_lower_plane
	name = "lower_plane"
	plane = 1
	layer = 4
	mouse_opacity = 2

/obj/nt_lower_plane/New()
	..()
	icon = nt_in_icon_solid("#20a0e0")

/obj/nt_upper_half
	name = "upper_half"
	plane = 2
	layer = 4
	icon = 'fixtures/half_opaque.png'
	mouse_opacity = 1

/obj/nt_zero_opacity
	name = "zero_opacity"
	plane = 3
	layer = 5
	mouse_opacity = 0

/obj/nt_zero_opacity/New()
	..()
	icon = nt_in_icon_solid("#c020c0")

/obj/nt_alpha_holder
	name = "alpha_holder"
	icon = 'fixtures/blank32.png'
	mouse_opacity = 1

/obj/nt_vis_holder
	name = "vis_holder"
	mouse_opacity = 1

/obj/nt_vis_upper
	name = "vis_upper"
	mouse_opacity = 2

/obj/nt_vis_upper/New()
	..()
	icon = nt_in_icon_solid("#a040e0")

/obj/nt_relay
	name = "relay"
	mouse_opacity = 2

/obj/nt_asym
	name = "asym_rot"
	icon = 'fixtures/asym_patch.png'
	mouse_opacity = 1

/obj/nt_asym_ctrl
	name = "asym_ctrl"
	mouse_opacity = 1

/obj/nt_asym_ctrl/New()
	..()
	icon = turn(icon('fixtures/asym_patch.png'), 90)

/obj/nt_override_target
	name = "hidden_target"
	mouse_opacity = 2

/obj/nt_override_target/New()
	..()
	icon = nt_in_icon_solid("#e08020")

// Client callback recorder (single layer, delegates via ..())
/client/Click(object, location, control, params)
	nt_in_record(src, list("kind" = "click", "src" = object, "loc" = location, "ctrl" = control, "params" = params))
	return ..()

/client/DblClick(object, location, control, params)
	nt_in_record(src, list("kind" = "dblclick", "src" = object, "loc" = location, "ctrl" = control, "params" = params))
	return ..()

/client/MouseDown(object, location, control, params)
	nt_in_record(src, list("kind" = "mousedown", "src" = object, "loc" = location, "ctrl" = control, "params" = params))
	return ..()

/client/MouseUp(object, location, control, params)
	nt_in_record(src, list("kind" = "mouseup", "src" = object, "loc" = location, "ctrl" = control, "params" = params))
	return ..()

/client/MouseDrag(src_object, over_object, src_location, over_location, src_control, over_control, params)
	nt_in_record(src, list("kind" = "mousedrag", "src" = src_object, "over" = over_object, "loc" = src_location, "over_loc" = over_location, "ctrl" = src_control, "over_ctrl" = over_control, "params" = params))
	return ..()

/client/MouseDrop(src_object, over_object, src_location, over_location, src_control, over_control, params)
	nt_in_record(src, list("kind" = "mousedrop", "src" = src_object, "over" = over_object, "loc" = src_location, "over_loc" = over_location, "ctrl" = src_control, "over_ctrl" = over_control, "params" = params))
	return ..()

/client/MouseEntered(object, location, control, params)
	nt_in_record(src, list("kind" = "mouseenter", "src" = object, "loc" = location, "ctrl" = control, "params" = params))
	return ..()

/client/MouseWheel(object, delta_x, delta_y, location, control, params)
	nt_in_record(src, list("kind" = "wheel", "src" = object, "dx" = delta_x, "dy" = delta_y, "loc" = location, "ctrl" = control, "params" = params))
	return ..()

/client/Move(NewLoc, Dir)
	var/old_x = mob ? mob.x : 0
	var/old_y = mob ? mob.y : 0
	. = ..()
	if(.)
		nt_in_record(src, list("kind" = "move", "from_x" = old_x, "from_y" = old_y, "to_x" = mob.x, "to_y" = mob.y, "dir" = Dir))

// Macro & input verbs
/client/verb/nt_macro_down(k as text)
	set name = "nt-macro-down"
	set hidden = 1
	nt_in_record(src, list("kind" = "macro_down", "key" = k))

/client/verb/nt_macro_up(k as text)
	set name = "nt-macro-up"
	set hidden = 1
	nt_in_record(src, list("kind" = "macro_up", "key" = k))

/client/verb/nt_macro_rep(k as text)
	set name = "nt-macro-rep"
	set hidden = 1
	nt_in_record(src, list("kind" = "macro_rep", "key" = k))

/client/verb/nt_macro_alt(k as text)
	set name = "nt-macro-alt"
	set hidden = 1
	nt_in_record(src, list("kind" = "macro_alt", "key" = k))

/client/verb/nt_macro_end(tok as text)
	set name = "nt-macro-end"
	set hidden = 1
	if(src == nt_in_client && nt_client_is_active(src))
		if(tok == nt_in_expect_end_tok && length(nt_in_expect_end_tok))
			nt_in_end_hits++
		else
			nt_in_stale_end_hits++

/client/verb/nt_dms_macro()
	set name = "nt-dms-macro"
	set hidden = 1
	nt_in_record(src, list("kind" = "dms_macro"))

/client/verb/nt_input_submit(raw as command_text)
	set name = "nt-input-submit"
	set hidden = 1
	nt_in_record(src, list("kind" = "input_submit", "text" = raw))


// Shared reset baseline (called after suite-specific UI/state cleanup)
/proc/nt_in_reset_baseline(client/C)
	nt_in_disarm()
	nt_in_cleanup_caps()
	nt_in_reset_case_log()
	var/list/rel = nt_in_release_all()
	if(rel["status"] != "ok")
		return 0
	if(!nt_client_is_active(C))
		return 0
	var/had_popup = C.show_popup_menus ? 1 : 0
	C.show_popup_menus = 0
	C.control_freak = 0
	var/custom_title = world.params["win_title"]
	nt_in_win_title = (istext(custom_title) && length(custom_title)) ? custom_title : "Naptime Input"
	nt_in_active_macro = "macro_main"
	winset(C, "default", list("title" = nt_in_win_title, "macro" = "macro_main", "size" = "240x240"))
	winget(C, "default", "title")
	if(!nt_client_is_active(C))
		return 0
	var/list/dism = nt_in_dismiss_popup(C, had_popup)
	if(dism["status"] != "ok")
		return 0
	winset(C, "map1", "pos=0,0;size=160x160;icon-size=32;zoom=1;focus=true")
	winset(C, "input1", "is-visible=true;text=")
	winset(C, "nondrop_label", "is-visible=true")
	winset(C, "drop_label", "is-visible=true")
	var/turf/t1 = locate(1, 1, 2)
	if(t1 && t1.type != /turf/nt_floor)
		new /turf/nt_floor(t1)
	var/turf/t2 = locate(1, 2, 2)
	if(t2 && t2.type != /turf/nt_floor)
		new /turf/nt_floor(t2)
	if(!nt_in_sync_geom(C, 1))
		return 0
	var/list/ack = nt_in_rpc(list("action" = "focus", "inner_w" = nt_in_inner_w, "inner_h" = nt_in_inner_h), 60)
	return ack["status"] == "ok" && nt_client_is_active(C)
