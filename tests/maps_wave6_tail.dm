/proc/register_maps_wave6_tail()
    test("perception/view/invisible_opaque_blocker", /proc/test_mw6_invisible_opaque_blocker, 96687)
    test("perception/view/asymmetric_viewers_hearers", /proc/test_mw6_asymmetric_viewers_hearers, 2707783)

/proc/test_mw6_asymmetric_viewers_hearers()
    var/turf/ta = locate(2, 2, 1)
    var/turf/tb = locate(6, 4, 1)
    var/turf/w1 = locate(3, 2, 1)
    var/turf/w2 = locate(3, 3, 1)
    var/mob/a = new(ta)
    var/mob/b = new(tb)

    var/old_op1 = w1.opacity
    var/old_op2 = w2.opacity
    w1.opacity = 1
    w2.opacity = 1

    // Freeze asymmetric opaque witness: b sees a, a cannot see b
    var/a_sees_b = (b in view(5, a))
    var/b_sees_a = (a in view(5, b))
    CHECK_EQ(a_sees_b, 0)
    CHECK_EQ(b_sees_a, 1)

    // Reference semantics: viewers(5, center) and hearers(5, center) use the candidate mob as viewpoint
    var/v_b_in_a = (b in viewers(5, a))
    var/v_a_in_b = (a in viewers(5, b))
    var/h_b_in_a = (b in hearers(5, a))
    var/h_a_in_b = (a in hearers(5, b))
    CHECK_EQ(v_b_in_a, b_sees_a)
    CHECK_EQ(v_a_in_b, a_sees_b)
    CHECK_EQ(h_b_in_a, b_sees_a)
    CHECK_EQ(h_a_in_b, a_sees_b)

    // Clear opacity control: both directions visible and audible
    w1.opacity = 0
    w2.opacity = 0
    CHECK_EQ(b in view(5, a), 1)
    CHECK_EQ(a in view(5, b), 1)
    CHECK_EQ(b in viewers(5, a), 1)
    CHECK_EQ(a in viewers(5, b), 1)
    CHECK_EQ(b in hearers(5, a), 1)
    CHECK_EQ(a in hearers(5, b), 1)

    w1.opacity = old_op1
    w2.opacity = old_op2
    del a
    del b

/proc/test_mw6_invisible_opaque_blocker()
    var/mob/viewer = new(locate(2, 5, 1))
    viewer.see_invisible = 25
    var/turf/t_blk = locate(3, 5, 1)
    var/turf/t_behind = locate(4, 5, 1)
    var/obj/blk = new(t_blk)
    var/obj/behind = new(t_behind)

    // Equal to see_invisible, clear
    blk.invisibility = 25
    blk.opacity = 0
    var/list/v1 = view(4, viewer)
    CHECK_EQ(blk in v1, 1)
    CHECK_EQ(behind in v1, 1)
    CHECK_EQ(t_behind in v1, 1)

    // Equal to see_invisible, opaque
    blk.invisibility = 25
    blk.opacity = 1
    var/list/v2 = view(4, viewer)
    CHECK_EQ(blk in v2, 1)
    CHECK_EQ(behind in v2, 0)
    CHECK_EQ(t_behind in v2, 0)

    // Above see_invisible, clear
    blk.invisibility = 26
    blk.opacity = 0
    var/list/v3 = view(4, viewer)
    CHECK_EQ(blk in v3, 0)
    CHECK_EQ(behind in v3, 1)
    CHECK_EQ(t_behind in v3, 1)

    // Above see_invisible, opaque: blocker stays hidden while opacity still blocks sight behind it
    blk.invisibility = 26
    blk.opacity = 1
    var/list/v4 = view(4, viewer)
    CHECK_EQ(blk in v4, 0)
    CHECK_EQ(behind in v4, 0)
    CHECK_EQ(t_behind in v4, 0)

    del behind
    del blk
    del viewer
