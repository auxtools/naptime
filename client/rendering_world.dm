// Registration-free shared rendering world, fixtures, and baseline reset helper.
// Included by client/rendering.dme, client/rendering_wave23.dme, and client/rendering_wave45.dme.
#include "skins/rendering.dmf"
#include "../framework/runner.dm"
#include "../framework/client.dm"
#include "render_helper.dm"

/world
    name = "naptime_rendering"
    icon_size = 32
    view = 2
    maxx = 21
    maxy = 21
    maxz = 1
    turf = /turf/nt_black
    area = /area/nt_black
    mob = /mob/nt_render_mob

var/icon/nt_black_turf_icon

/area/nt_black
    luminosity = 1

/turf/nt_black
    New()
        ..()
        if(!nt_black_turf_icon)
            nt_black_turf_icon = nt_icon_solid("#000000")
        icon = nt_black_turf_icon

/mob/nt_render_mob
    icon = null
    invisibility = 101

/obj/nt_render_fixture
    layer = 10

/proc/nt_render_world_reset_skin(client/C)
    nt_render_reset_frame_state()
    if(!C)
        return 0
    animate(C)
    C.color = null
    C.pixel_x = 0
    C.pixel_y = 0
    C.pixel_w = 0
    C.pixel_z = 0
    C.glide_size = 0
    C.screen = list()
    C.images = list()
    C.view = 2
    var/turf/center_t = locate(11, 11, 1)
    if(C.mob)
        C.mob.loc = center_t
        C.mob.icon = null
        C.mob.invisibility = 101
        C.eye = C.mob
        C.perspective = MOB_PERSPECTIVE
    else
        C.eye = center_t
        C.perspective = EYE_PERSPECTIVE

    for(var/obj/nt_render_fixture/F in world)
        animate(F, time = 0)
        F.filters = null
        del(F)

    if(world.params["window_title"])
        nt_render_window_title = world.params["window_title"]
    else
        nt_render_window_title = "naptime-render-[world.port]"

    winset(C, null, "reset=true")
    winset(C, "mainwindow", list("title" = nt_render_window_title, "size" = "160x160"))
    winset(C, "map", list("pos" = "0,0", "size" = "160x160", "icon-size" = 32, "zoom" = 1, "letterbox" = "false"))
    nt_render_install_swatches(C)

    var/sentinel = winget(C, "sentinel", "text")
    var/list/mg = params2list(winget(C, "map", "size;view-size;zoom"))
    var/msize = mg["size"]
    var/mview = mg["view-size"]
    var/mzoom = text2num("[mg["zoom"]]")
    var/wtitle = winget(C, "mainwindow", "title")
    var/acked = nt_render_sync_client(C)
    return (acked && sentinel == "naptime-render-ready" && msize == "160x160" && mview == "160x160" && mzoom == 1 && wtitle == nt_render_window_title)
