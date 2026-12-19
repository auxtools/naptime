/turf/mode_floor
    var/list/events
    var/allow_enter = 1
    var/allow_exit = 1
    var/allow_cross = 1
    var/allow_uncross = 1

    Enter(atom/movable/o, atom/oldloc)
        if(events)
            events += "turf_enter:[x],[y]"
        if(!allow_enter)
            return 0
        return ..()

    Entered(atom/movable/o, atom/oldloc)
        if(events)
            events += "turf_entered:[x],[y]"
        ..()

    Exit(atom/movable/o, atom/newloc)
        if(events)
            events += "turf_exit:[x],[y]"
        if(!allow_exit)
            return 0
        return ..()

    Exited(atom/movable/o, atom/newloc)
        if(events)
            events += "turf_exited:[x],[y]"
        ..()

    Cross(atom/movable/o)
        if(events)
            events += "turf_cross:[x],[y]"
        if(!allow_cross)
            return 0
        return ..()

    Uncross(atom/movable/o)
        if(events)
            events += "turf_uncross:[x],[y]"
        if(!allow_uncross)
            return 0
        return ..()

/obj/mode_mover
    density = 1
    var/list/bumps

    Bump(atom/obstacle)
        if(bumps)
            bumps += obstacle
        ..()

/obj/mode_gate
    density = 0
    var/list/events
    var/allow_cross = 1
    var/allow_uncross = 1

    Cross(atom/movable/o)
        if(events)
            events += "gate_cross:[allow_cross]"
        return allow_cross

    Crossed(atom/movable/o)
        if(events)
            events += "gate_crossed"
        ..()

    Uncross(atom/movable/o)
        if(events)
            events += "gate_uncross:[allow_uncross]"
        return allow_uncross

    Uncrossed(atom/movable/o)
        if(events)
            events += "gate_uncrossed"
        ..()

/mob/mode_mob
    density = 1
    var/list/bumps

    Bump(atom/obstacle)
        if(bumps)
            bumps += obstacle
        ..()

/proc/mode_reset_turf(turf/mode_floor/t)
    if(!istype(t))
        return
    t.events = null
    t.density = 0
    t.allow_enter = 1
    t.allow_exit = 1
    t.allow_cross = 1
    t.allow_uncross = 1

/proc/check_mode_group(offset)
    var/turf/t1 = locate(6, 4, 1)
    var/turf/t2 = locate(7, 4, 1)
    var/mob/mode_mob/ma
    var/mob/mode_mob/mb
    var/err
    try
        ma = new(t1)
        mb = new(t2)
        ma.step_size = 8
        ma.bumps = list()
        CHECK_EQ(step(ma, EAST, 8), 0)
        CHECK_EQ(ma.loc, t1)
        CHECK_EQ(mb.loc, t2)
        CHECK_EQ(ma.bumps.len, 1)
        CHECK_EQ(ma.bumps[1], mb)
        mb.group += ma
        ma.bumps = list()
        CHECK_EQ(step(ma, EAST, 8), 1)
        CHECK_EQ(ma.step_x, offset)
        CHECK_EQ(ma.loc, offset ? t1 : t2)
        CHECK_EQ(mb.loc, t2)
        CHECK_EQ(ma.bumps.len, 0)
    catch(var/e)
        err = e
    del mb
    del ma
    if(err)
        throw err
