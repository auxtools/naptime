var/flow_mk_calls = 0
var/flow_bump_calls = 0
var/list/flow_del_log = list()
var/flow_del_owner_was_null = -1
var/flow_del_list_was_null = -1

/datum/flow_del_node
    var/id = 0
    var/datum/flow_box/owner
    var/list/owner_list
    var/datum/flow_box/swap_target
    var/datum/flow_box/swap_replacement

/datum/flow_del_node/New(new_id = 0)
    id = new_id

/datum/flow_del_node/Del()
    flow_del_log += id
    if (owner)
        flow_del_owner_was_null = isnull(owner.del_slot)
    if (owner_list)
        flow_del_list_was_null = isnull(owner_list[1])
    if (swap_target)
        swap_target.child = swap_replacement
    return ..()

/datum/flow_box
    var/val = 0
    var/other = 0
    var/tag_val = ""
    var/key_slot = ""
    var/datum/flow_box/child
    var/list/items
    var/datum/flow_del_node/del_slot

/datum/flow_box/New(v = 0, o = 0, t = "")
    val = v
    other = o
    tag_val = t

/datum/flow_box/proc/get_self(ignored) as /datum/flow_box
    return src

/datum/flow_box/proc/get_child(ignored) as /datum/flow_box
    return child

/datum/flow_box/proc/get_val()
    return val

/datum/flow_box/proc/get_other()
    return other

/datum/flow_box/proc/set_child(datum/flow_box/next_child)
    child = next_child
    return next_child

/datum/flow_box/proc/add_and_tag(delta, label)
    val += delta
    tag_val = label
    return val

/datum/flow_box/proc/src_logical_checks(datum/flow_box/b)
    val = 0
    other = 31
    val ||= other
    CHECK_EQ(val, 31)
    CHECK_EQ(b.val, 901)

    src.val = 0
    src.other = 32
    src.val ||= src.other
    CHECK_EQ(src.val, 32)

    src.val = 0
    other = 33
    src.val ||= other
    CHECK_EQ(src.val, 33)

    val = 0
    src.other = 34
    val ||= src.other
    CHECK_EQ(val, 34)

    val = 1
    other = 35
    var/r1 = (val &&= other)
    CHECK_EQ(r1, 35)
    CHECK_EQ(val, 35)

    src.val = 1
    src.other = 36
    var/r2 = (src.val &&= src.other)
    CHECK_EQ(r2, 36)
    CHECK_EQ(src.val, 36)

    val = 0
    other = 37
    var/r3 = (val ||= flow_id(other))
    CHECK_EQ(r3, 37)
    CHECK_EQ(val, 37)

    src.val = 0
    src.other = 38
    var/r4 = (src.val ||= get_other())
    CHECK_EQ(r4, 38)
    CHECK_EQ(src.val, 38)

    val = 0
    val ||= b.val
    CHECK_EQ(val, 901)
    CHECK_EQ(b.val, 901)

    val = 10
    var/clobber = b.val
    CHECK_EQ(clobber, 901)
    val += 5
    src.val += 7
    CHECK_EQ(val, 22)
    CHECK_EQ(b.val, 901)

/datum/flow_box/proc/src_safe_chain_checks(datum/flow_box/b, datum/flow_box/alt_child)
    var/v1 = src.child.val
    CHECK_EQ(v1, 41)
    child = alt_child
    CHECK_EQ(child.val, 51)
    CHECK_EQ(src.child.val, 51)
    if (src?.child)
        var/g = child.val
        var/h = child.other
        CHECK_EQ(g, 51)
        CHECK_EQ(h, 52)
    var/clobber = b.child.val
    CHECK_EQ(clobber, 902)
    child.val += 3
    CHECK_EQ(child.val, 54)
    CHECK_EQ(b.child.val, 902)

/obj/flow_atom
    var/val = 0
    var/tag_val = ""
    var/obj/flow_atom/next_atom

/obj/flow_atom/proc/bare_builtin_checks(obj/flow_atom/b)
    try
        b.tag = "b_tag"
        val = 1
        tag = ""
        tag ||= b.tag_val
        CHECK_EQ(tag, "from_b")
        CHECK_EQ(b.tag, "b_tag")
        tag = null
        b.tag = null

        b.tag = "b_tag"
        src.val = 2
        tag = ""
        tag ||= b.tag_val
        CHECK_EQ(tag, "from_b")
        CHECK_EQ(b.tag, "b_tag")
        tag = null
        b.tag = null
    catch(var/exception/e)
        tag = null
        b.tag = null
        throw e

    b.name = "b_name"
    val = 3
    name = ""
    name ||= b.tag_val
    CHECK_EQ(name, "from_b")
    CHECK_EQ(b.name, "b_name")

    src.icon_state = "ic_a"
    src.tag_val = ""
    src.tag_val ||= src.icon_state
    CHECK_EQ(src.tag_val, "ic_a")

    tag_val = ""
    tag_val ||= icon_state
    CHECK_EQ(tag_val, "ic_a")

    src.tag_val = ""
    src.tag_val ||= icon_state
    CHECK_EQ(src.tag_val, "ic_a")

/datum/flow_scoped
    var/static/s_num = 0
    var/static/datum/flow_box/s_box
    var/static/list/s_list
    var/static/datum/flow_del_node/s_del
    var/val = 10
    var/tag_val = "scoped_default"
    var/steps = 0
    var/datum/flow_scoped/child

/datum/flow_scoped/proc/count_step() as /datum/flow_scoped
    steps += 1
    return child

/datum/flow_scoped/sub
    val = 20
    tag_val = "sub_default"

/proc/flow_id(x)
    return x

/proc/flow_id_box(datum/flow_box/b) as /datum/flow_box
    return b

/proc/flow_swap_child(datum/flow_box/holder, datum/flow_box/next_child)
    holder.child = next_child
    return 1

/proc/flow_swap_child_ret(datum/flow_box/holder, datum/flow_box/next_child, ret_val)
    holder.child = next_child
    return ret_val

/proc/flow_swap_items(datum/flow_box/holder, list/next_items)
    holder.items = next_items
    return 1

/proc/flow_take3(x, y, z)
    return "[x]:[y]:[z]"

/proc/flow_bump_and_ret(datum/flow_box/b)
    flow_bump_calls += 1
    return b.val

/proc/flow_throw_after_clobber(datum/flow_box/b)
    var/t = b.val
    throw "clobbered:[t]"

/proc/flow_mk_scoped() as /datum/flow_scoped
    flow_mk_calls += 1
    return new /datum/flow_scoped

/proc/flow_early_return_helper(flag, datum/flow_box/a, datum/flow_box/b)
    var/v1 = a.val
    if (flag)
        var/t = b.val
        return t + v1
    a.val += 10
    return a.other

/proc/flow_if_else_joins()
    for (var/flag in list(0, 1))
        var/datum/flow_box/a = new(10, 11)
        var/datum/flow_box/b = new(200, 201)
        var/datum/flow_box/c = new(300, 301)
        var/datum/flow_box/ac = new(15, 16)
        var/datum/flow_box/bc = new(205, 206)
        var/datum/flow_box/alt = new(88, 89)
        a.child = ac
        b.child = bc

        var/pre = a.val
        if (flag)
            var/clob = b.val
            CHECK_EQ(clob, 200)
        var/post_other = a.other
        a.val += 5
        CHECK_EQ(pre, 10)
        CHECK_EQ(post_other, 11)
        CHECK_EQ(a.val, 15)
        CHECK_EQ(b.val, 200)

        a.val = 0
        var/pre2 = a.child.val
        if (flag)
            var/clob2 = b.child.val
            CHECK_EQ(clob2, 205)
        else
            var/clob3 = c.val
            CHECK_EQ(clob3, 300)
        a.val ||= 44
        a.child.val += 2
        CHECK_EQ(pre2, 15)
        CHECK_EQ(a.val, 44)
        CHECK_EQ(a.child.val, 17)
        CHECK_EQ(b.val, 200)
        CHECK_EQ(b.child.val, 205)
        CHECK_EQ(c.val, 300)

        var/pre3 = a.child.val
        if (flag)
            a.child = alt
        else if (b.val == 999)
            a.child = bc
        else
            var/clob4 = b.child.val
            CHECK_EQ(clob4, 205)
        var/after_chain = a.child.val
        a.child.other += 1
        CHECK_EQ(pre3, 17)
        CHECK_EQ(after_chain, flag ? 88 : 17)
        CHECK_EQ(a.child.other, flag ? 90 : 17)
        CHECK_EQ(b.child.other, 206)

    var/datum/flow_box/ea = new(7, 77)
    var/datum/flow_box/eb = new(50, 55)
    CHECK_EQ(flow_early_return_helper(1, ea, eb), 57)
    CHECK_EQ(ea.val, 7)
    CHECK_EQ(flow_early_return_helper(0, ea, eb), 77)
    CHECK_EQ(ea.val, 17)
    CHECK_EQ(eb.val, 50)

/proc/flow_folded_if()
    var/datum/flow_box/a = new(10, 11)
    var/datum/flow_box/b = new(200, 201)
    var/datum/flow_box/ac = new(15, 16)
    var/datum/flow_box/alt = new(88, 89)
    a.child = ac

    var/v1 = a.child.val
    if (0)
        a.child = alt
    CHECK_EQ(v1, 15)
    CHECK_EQ(a.child.val, 15)
    a.child.val += 4
    CHECK_EQ(ac.val, 19)
    CHECK_EQ(alt.val, 88)

    var/v2 = a.val
    if (1)
        var/clob = b.val
        CHECK_EQ(clob, 200)
    a.val += 3
    CHECK_EQ(v2, 10)
    CHECK_EQ(a.val, 13)
    CHECK_EQ(a.other, 11)
    CHECK_EQ(b.val, 200)

    var/v3 = a.val
    if (0)
        a.val = 999
    else
        var/clob2 = b.val
        CHECK_EQ(clob2, 200)
    a.val += 2
    CHECK_EQ(v3, 13)
    CHECK_EQ(a.val, 15)
    CHECK_EQ(b.val, 200)

    var/v4 = a.val
    if (1)
        a = b
    CHECK_EQ(v4, 15)
    CHECK_EQ(a.val, 200)

/proc/flow_ternary()
    var/datum/flow_box/a = new(1, 11)
    var/datum/flow_box/b = new(0, 22)
    var/datum/flow_box/c = new(3, 33)

    var/r1 = (a.val && b.val) ? b.other : a.other
    CHECK_EQ(r1, 11)

    a.val = 0
    b.val = 1
    var/r2 = (a.val || b.val) ? a.other : c.other
    CHECK_EQ(r2, 11)

    for (var/flag in list(0, 1))
        var/datum/flow_box/x = new(10, 19)
        var/datum/flow_box/y = new(20, 29)
        var/datum/flow_box/z = new(30, 39)
        var/pre = x.val
        var/picked = flag ? y.val : z.val
        x.val += 5
        CHECK_EQ(pre, 10)
        CHECK_EQ(picked, flag ? 20 : 30)
        CHECK_EQ(x.val, 15)
        CHECK_EQ(x.other, 19)
        CHECK_EQ(y.val, 20)
        CHECK_EQ(z.val, 30)

        var/pre2 = x.val
        var/br = flag ? (y.val = 21) : (z.val = 31)
        x.val += 1
        CHECK_EQ(pre2, 15)
        CHECK_EQ(br, flag ? 21 : 31)
        CHECK_EQ(x.val, 16)
        CHECK_EQ(y.val, flag ? 21 : 20)
        CHECK_EQ(z.val, flag ? 30 : 31)

        x.val = 0
        x.val ||= (flag ? y.val : z.val)
        CHECK_EQ(x.val, flag ? 21 : 31)
        CHECK_EQ(y.val, flag ? 21 : 20)
        CHECK_EQ(z.val, flag ? 30 : 31)

        x.val &&= (flag ? z.other : y.other)
        CHECK_EQ(x.val, flag ? 39 : 29)
        CHECK_EQ(y.other, 29)
        CHECK_EQ(z.other, 39)

        var/datum/flow_box/xc = new(0, 71)
        var/datum/flow_box/yc = new(41, 42)
        var/datum/flow_box/zc = new(51, 52)
        x.child = xc
        y.child = yc
        z.child = zc
        x.child.val ||= (flag ? y.child.val : z.child.val)
        CHECK_EQ(xc.val, flag ? 41 : 51)
        CHECK_EQ(yc.val, 41)
        CHECK_EQ(zc.val, 51)

        x.val = 0
        x?.val ||= (flag ? y.val : z.val)
        CHECK_EQ(x.val, flag ? 21 : 31)

    var/datum/flow_box/null_box = null
    var/datum/flow_box/kb = new(61, 62)
    var/datum/flow_box/kc = new(71, 72)
    var/rn = (null_box?.val ||= (1 ? kb.val : kc.val))
    CHECK_EQ(rn, null)
    CHECK_EQ(kb.val, 61)

    var/datum/flow_box/fa = new(10, 12)
    var/p_fa = fa.val
    var/ct1 = 1 ? kb.val : kc.val
    fa.val += 2
    CHECK_EQ(p_fa, 10)
    CHECK_EQ(ct1, 61)
    CHECK_EQ(fa.val, 12)
    CHECK_EQ(kb.val, 61)
    CHECK_EQ(kc.val, 71)

    fa.val = 0
    fa.val ||= (0 ? kb.val : 77)
    CHECK_EQ(fa.val, 77)
    CHECK_EQ(kb.val, 61)
    fa.val = 0
    fa.val ||= (1 ? 78 : kb.val)
    CHECK_EQ(fa.val, 78)
    CHECK_EQ(kb.val, 61)

/proc/flow_short_circuit_and_folding()
    for (var/flag in list(0, 1))
        var/datum/flow_box/sa = new(10, 11)
        var/datum/flow_box/sb = new(200, 201)
        var/pre = sa.val
        var/r_and = flag && sb.val
        sa.val += 3
        CHECK_EQ(pre, 10)
        CHECK_EQ(r_and, flag ? 200 : 0)
        CHECK_EQ(sa.val, 13)
        CHECK_EQ(sa.other, 11)
        CHECK_EQ(sb.val, 200)

        var/pre2 = sa.val
        var/r_or = flag || sb.val
        sa.val += 2
        CHECK_EQ(pre2, 13)
        CHECK_EQ(r_or, flag ? 1 : 200)
        CHECK_EQ(sa.val, 15)
        CHECK_EQ(sb.val, 200)

    var/datum/flow_box/a = new(1, 77)
    var/datum/flow_box/b = new(2, 88)
    CHECK_EQ((a.val && b.val && a.other), 77)
    a.val = 0
    b.val = 0
    CHECK_EQ((a.val || b.val || a.other), 77)

    var/datum/flow_box/c1 = new(11, 12)
    var/datum/flow_box/c2 = new(22, 23)
    a.child = c1
    var/mut_r = (a.child.val && flow_swap_child(a, c2) && a.child.val)
    CHECK_EQ(mut_r, 22)

    var/datum/flow_box/f = new(5, 6)
    var/datum/flow_box/fc = new(15, 16)
    var/datum/flow_box/g = new(50, 60)
    f.child = fc

    var/pre_fc = f.child.val
    var/k1 = (1 || g.val)
    CHECK_EQ(pre_fc, 15)
    CHECK_EQ(k1, 1)
    CHECK_EQ(f.child.val, 15)

    var/k2 = ("s" || g.val)
    CHECK_EQ(k2, "s")
    var/k3 = ("" && g.val)
    CHECK_EQ(k3, "")
    var/k4 = (null && g.val)
    CHECK_EQ(k4, null)
    var/k5 = (/datum/flow_box || g.val)
    CHECK_EQ(k5, /datum/flow_box)
    var/k6 = (0 && g.val)
    CHECK_EQ(k6, 0)
    f.child.val += 1
    CHECK_EQ(fc.val, 16)
    CHECK_EQ(g.val, 50)

    flow_bump_calls = 0
    f.val = 0
    f.val ||= (0 && flow_bump_and_ret(g))
    CHECK_EQ(f.val, 0)
    CHECK_EQ(flow_bump_calls, 0)
    CHECK_EQ(g.val, 50)

    f.val = 9
    f.val &&= (0 && g.val)
    CHECK_EQ(f.val, 0)
    CHECK_EQ(g.val, 50)

    f.val = 9
    f.val &&= (1 || flow_bump_and_ret(g))
    CHECK_EQ(f.val, 1)
    CHECK_EQ(flow_bump_calls, 0)
    CHECK_EQ(g.val, 50)

    fc.val = 0
    f.child.val ||= (0 && g.val)
    CHECK_EQ(fc.val, 0)
    CHECK_EQ(g.val, 50)

/proc/flow_loops_and_exits()
    var/datum/flow_box/a = new(0, 17)
    var/datum/flow_box/b = new(99, 199)

    var/pre = a.val
    var/iters = 0
    while (a.val < 0)
        iters += 1
        var/clob0 = b.val
        a.val += clob0
    a.val += 1
    CHECK_EQ(pre, 0)
    CHECK_EQ(iters, 0)
    CHECK_EQ(a.val, 1)
    CHECK_EQ(b.val, 99)

    var/seen = 0
    while (a.val < 4)
        a.val += 1
        var/clob = b.val
        CHECK_EQ(clob, 99)
        if (a.val == 2)
            continue
        seen += a.val
    a.val += 10
    CHECK_EQ(seen, 7)
    CHECK_EQ(a.val, 14)
    CHECK_EQ(a.other, 17)
    CHECK_EQ(b.val, 99)

    a.val = 0
    do
        a.val += 1
        var/clob_do = b.val
        CHECK_EQ(clob_do, 99)
    while (a.val < 3)
    a.val += 5
    CHECK_EQ(a.val, 8)
    CHECK_EQ(b.val, 99)

    var/datum/flow_box/c1 = new(10, 11)
    var/datum/flow_box/c2 = new(20, 21)
    var/datum/flow_box/bc = new(90, 91)
    a.child = c1
    b.child = bc
    var/sum3 = 0
    for (var/i = 1; i <= 4; i++)
        var/clob_f = b.child.val
        CHECK_EQ(clob_f, 90)
        if (i == 2)
            a.child = c2
            continue
        if (i == 4)
            break
        sum3 += a.child.val
    a.child.val += 1
    CHECK_EQ(sum3, 30)
    CHECK_EQ(c1.val, 10)
    CHECK_EQ(c2.val, 21)
    CHECK_EQ(bc.val, 90)

    a.val = 5
    var/pre_lbl = a.val
    outer:
        for (var/j = 1; j <= 3; j++)
            for (var/k = 1; k <= 3; k++)
                var/clob_lbl = b.val
                CHECK_EQ(clob_lbl, 99)
                if (k == 2)
                    break outer
    a.val += 6
    CHECK_EQ(pre_lbl, 5)
    CHECK_EQ(a.val, 11)
    CHECK_EQ(b.val, 99)

    a.items = list(1, 2)
    var/old_len = a.items.len
    flow_swap_items(a, list(10, 20, 30))
    var/list_sum = 0
    for (var/elem in a.items)
        list_sum += elem
    CHECK_EQ(old_len, 2)
    CHECK_EQ(list_sum, 60)

/proc/flow_for_iterator_places()
    var/datum/flow_box/a = new(0, 11)
    var/datum/flow_box/b = new(700, 701)
    var/datum/flow_box/ac = new(0, 12)
    var/datum/flow_box/alt = new(0, 13)
    var/datum/flow_box/bc = new(800, 801)
    a.child = ac
    b.child = bc

    var/sum1 = 0
    for (a.val in list(10, 20, 30))
        var/clob1 = b.val
        CHECK_EQ(clob1, 700)
        sum1 += a.val
    CHECK_EQ(sum1, 60)
    CHECK_EQ(a.val, null)
    CHECK_EQ(b.val, 700)

    var/sum2 = 0
    for (a.child.val in list(1, 2, 3))
        var/clob2 = b.child.val
        CHECK_EQ(clob2, 800)
        sum2 += a.child.val
        if (a.child.val == 1)
            a.child = alt
    CHECK_EQ(sum2, 6)
    CHECK_EQ(ac.val, 1)
    CHECK_EQ(alt.val, null)
    CHECK_EQ(bc.val, 800)

    a.child = ac
    a.val = 0
    var/sum3 = 0
    for (a?.val in list(5, 6))
        var/clob3 = b.val
        CHECK_EQ(clob3, 700)
        sum3 += a.val
    CHECK_EQ(sum3, 11)
    CHECK_EQ(a.val, null)
    CHECK_EQ(b.val, 700)

    var/datum/flow_box/null_a = null
    var/null_iters = 0
    for (null_a?.val in list(5, 6))
        var/clob4 = b.val
        CHECK_EQ(clob4, 700)
        null_iters += 1
    CHECK_EQ(null_iters, 2)
    CHECK_EQ(b.val, 700)

    ac.val = 0
    for (a?.child.val in list(7, 8))
        var/clob5 = b.child.val
        CHECK_EQ(clob5, 800)
    CHECK_EQ(ac.val, null)
    CHECK_EQ(bc.val, 800)

    ac.val = 0
    for (a?.child?.val in list(9, 10))
        var/clob6 = b.child.val
        CHECK_EQ(clob6, 800)
    CHECK_EQ(ac.val, null)

    a.child = null
    var/null_child_iters = 0
    for (a?.child?.val in list(11, 12))
        var/clob7 = b.child.val
        CHECK_EQ(clob7, 800)
        null_child_iters += 1
    CHECK_EQ(null_child_iters, 2)
    CHECK_EQ(bc.val, 800)

    a.child = ac
    var/rsum1 = 0
    for (a.val in 1 to 4)
        var/clob8 = b.val
        CHECK_EQ(clob8, 700)
        rsum1 += a.val
    CHECK_EQ(rsum1, 10)
    CHECK_EQ(a.val, 4)
    CHECK_EQ(b.val, 700)

    var/rsum2 = 0
    for (a.child.val in 1 to 3)
        var/clob9 = b.child.val
        CHECK_EQ(clob9, 800)
        rsum2 += a.child.val
    CHECK_EQ(rsum2, 6)
    CHECK_EQ(ac.val, 3)
    CHECK_EQ(bc.val, 800)

    /datum/flow_scoped::s_num = 0
    var/ssum = 0
    for (/datum/flow_scoped::s_num in list(4, 5))
        var/clob10 = b.val
        CHECK_EQ(clob10, 700)
        ssum += /datum/flow_scoped::s_num
    CHECK_EQ(ssum, 9)
    CHECK_EQ(/datum/flow_scoped::s_num, null)

    var/datum/flow_scoped/sc = new
    /datum/flow_scoped::s_num = 0
    for (sc::s_num in list(6, 7))
        var/clob11 = b.val
        CHECK_EQ(clob11, 700)
    CHECK_EQ(sc::s_num, null)
    CHECK_EQ(sc.val, 10)
    CHECK_EQ(b.val, 700)
    /datum/flow_scoped::s_num = 0

#ifdef HAS_PAIR_LOOPS
/proc/flow_pair_loops()
    var/datum/flow_box/a = new()
    var/datum/flow_box/null_a
    var/list/assoc = list("k1" = 11, "k2" = 22)
    var/datum/flow_box/kv_c = new(900, 901, "c_tag")
    kv_c.key_slot = "c_key"
    var/kv_out = ""
    for (a.key_slot, a.val in assoc)
        var/clob_kv = kv_c.val
        CHECK_EQ(clob_kv, 900)
        kv_out += "[a.key_slot]=[a.val];"
    CHECK_EQ(kv_out, "k1=11;k2=22;")
    CHECK_EQ(kv_c.key_slot, "c_key")
    CHECK_EQ(kv_c.val, 900)

    var/datum/flow_box/kv_v = new(0, 0)
    kv_out = ""
    for (a?.key_slot, kv_v.val in assoc)
        var/clob_kv2 = kv_c.val
        CHECK_EQ(clob_kv2, 900)
        kv_out += "[a.key_slot]=[kv_v.val];"
    CHECK_EQ(kv_out, "k1=11;k2=22;")

    var/kv_null_sum = 0
    for (null_a?.key_slot, kv_v.val in assoc)
        var/clob_kv3 = kv_c.val
        CHECK_EQ(clob_kv3, 900)
        kv_null_sum += kv_v.val
    CHECK_EQ(kv_null_sum, 33)
    CHECK_EQ(kv_c.key_slot, "c_key")
#endif

/proc/flow_switch()
    for (var/sel in list(1, 2, 4, 7, 99))
        var/datum/flow_box/a = new(10, 11)
        var/datum/flow_box/b = new(200, 201)
        var/datum/flow_box/c = new(300, 301)
        var/datum/flow_box/ac = new(sel, 55)
        var/datum/flow_box/alt = new(80, 81)
        a.child = ac

        var/pre = a.val
        var/pre_c = a.child.val
        switch (a.child.val)
            if (1)
                var/t1 = b.val
                CHECK_EQ(t1, 200)
            if (2)
                a.child = alt
            if (4, 5)
                var/t4 = c.val
                CHECK_EQ(t4, 300)
            if (6 to 8)
                var/t7 = b.other
                CHECK_EQ(t7, 201)
            else
                var/te = c.other
                CHECK_EQ(te, 301)
        a.val += 5
        var/post_other = a.other
        var/post_child = a.child.val
        a.child.other += 1
        CHECK_EQ(pre, 10)
        CHECK_EQ(pre_c, sel)
        CHECK_EQ(a.val, 15)
        CHECK_EQ(post_other, 11)
        CHECK_EQ(post_child, sel == 2 ? 80 : sel)
        CHECK_EQ(a.child.other, sel == 2 ? 82 : 56)
        CHECK_EQ(b.val, 200)
        CHECK_EQ(c.val, 300)

/proc/flow_exceptions()
    for (var/do_throw in list(0, 1))
        var/datum/flow_box/a = new(10, 11)
        var/datum/flow_box/b = new(200, 201)
        var/datum/flow_box/ac = new(15, 16)
        var/datum/flow_box/alt = new(88, 89)
        a.child = ac

        var/pre = a.val
        var/pre_c = a.child.val
        var/caught = null
        try
            var/clob = b.val
            CHECK_EQ(clob, 200)
            a.child = alt
            if (do_throw)
                throw "boom"
        catch(var/e1)
            caught = e1
            CHECK_EQ(a.child.val, 88)
            a.val += 4
        a.val += 1
        CHECK_EQ(pre, 10)
        CHECK_EQ(pre_c, 15)
        CHECK_EQ(caught, do_throw ? "boom" : null)
        CHECK_EQ(a.val, do_throw ? 15 : 11)
        CHECK_EQ(a.other, 11)
        CHECK_EQ(a.child.val, 88)
        CHECK_EQ(b.val, 200)

    var/datum/flow_box/ca = new(1, 2, "init_a")
    var/datum/flow_box/cb = new(3, 4, "init_b")
    var/datum/flow_box/cac = new(5, 6, "init_ac")
    var/datum/flow_box/cbc = new(7, 8, "init_bc")
    ca.child = cac
    cb.child = cbc

    try
        var/clob_c1 = cb.val
        CHECK_EQ(clob_c1, 3)
        throw "err_a"
    catch(ca.tag_val)
    CHECK_EQ(ca.tag_val, "err_a")
    CHECK_EQ(cb.tag_val, "init_b")

    try
        var/clob_c2 = cb.child.val
        CHECK_EQ(clob_c2, 7)
        throw "err_child"
    catch(ca.child.tag_val)
    CHECK_EQ(cac.tag_val, "err_child")
    CHECK_EQ(cbc.tag_val, "init_bc")

    ca.val = 0
    var/err_rhs = null
    try
        ca.val ||= flow_throw_after_clobber(cb)
    catch(var/e2)
        err_rhs = e2
    CHECK_EQ(err_rhs, "clobbered:3")
    CHECK_EQ(ca.val, 0)
    CHECK_EQ(cb.val, 3)
    ca.val = 42
    CHECK_EQ(ca.val, 42)
    CHECK_EQ(cb.val, 3)

    ca.val = 10
    var/caught_loop
    for (var/i = 1; i <= 4; i++)
        try
            var/clob_lp = cb.val
            CHECK_EQ(clob_lp, 3)
            if (i == 2)
                continue
            if (i == 4)
                break
            ca.val += i
        catch(var/e3)
            caught_loop = e3
    CHECK_EQ(caught_loop, null)
    ca.val += 5
    CHECK_EQ(ca.val, 19)
    CHECK_EQ(cb.val, 3)

/proc/flow_calls_and_aliases()
    var/datum/flow_box/a = new(10, 11, "a")
    var/datum/flow_box/b = new(20, 21, "b")
    var/datum/flow_box/c = new(30, 31, "c")
    var/datum/flow_box/d = new(40, 41, "d")
    var/datum/flow_box/ac1 = new(101, 102, "ac1")
    var/datum/flow_box/ac2 = new(201, 202, "ac2")
    var/datum/flow_box/ac3 = new(301, 302, "ac3")
    var/datum/flow_box/bc1 = new(401, 402, "bc1")
    a.child = ac1
    b.child = bc1

    var/v1 = a.child.val
    flow_swap_child(a, ac2)
    var/v2 = a.child.val
    a.child.val = 209
    CHECK_EQ(v1, 101)
    CHECK_EQ(v2, 201)
    CHECK_EQ(ac1.val, 101)
    CHECK_EQ(ac2.val, 209)

    call(/proc/flow_swap_child)(a, ac3)
    CHECK_EQ(a.child.val, 301)

    a.child = ac1
    var/t3 = flow_take3(a.child.val, flow_swap_child_ret(a, ac2, 2), a.child.val)
    CHECK_EQ(t3, "101:2:209")
    var/t3b = flow_take3(a.val, b.val, a.other)
    CHECK_EQ(t3b, "10:20:11")

    var/r_comp1 = flow_id_box(a).add_and_tag(b.val, c.tag_val)
    CHECK_EQ(r_comp1, 30)
    CHECK_EQ(a.val, 30)
    CHECK_EQ(a.tag_val, "c")
    CHECK_EQ(b.val, 20)
    CHECK_EQ(c.tag_val, "c")

    var/list/boxes = list(a, b)
    var/r_comp2 = boxes[1]:add_and_tag(b.val, d.tag_val)
    CHECK_EQ(r_comp2, 50)
    CHECK_EQ(a.val, 50)
    CHECK_EQ(a.tag_val, "d")
    CHECK_EQ(b.val, 20)

    ac2.val = 200
    ac2.child = ac3
    a.child = ac2
    var/r_comp3 = a.get_child().add_and_tag(b.val, c.tag_val)
    CHECK_EQ(r_comp3, 220)
    CHECK_EQ(ac2.val, 220)
    CHECK_EQ(b.val, 20)

    var/r_comp4 = a.get_child().get_child().add_and_tag(b.val, d.tag_val)
    CHECK_EQ(r_comp4, 321)
    CHECK_EQ(ac3.val, 321)
    CHECK_EQ(ac3.tag_val, "d")

    a.child = ac1
    ac1.val = 101
    bc1.val = 401
    CHECK_EQ(a?.get_child(b.val).val, 101)
    a?.get_child(b.val).val = c.val
    CHECK_EQ(ac1.val, 30)
    CHECK_EQ(bc1.val, 401)
    a?.get_child(b.val).val += d.val
    CHECK_EQ(ac1.val, 70)
    CHECK_EQ(bc1.val, 401)
    ac1.val = 0
    a?.get_child(b.val).val ||= c.val
    CHECK_EQ(ac1.val, 30)
    CHECK_EQ(bc1.val, 401)

    a?.get_self(b.val).get_child(c.val)?.val = d.val
    CHECK_EQ(ac1.val, 40)
    CHECK_EQ(bc1.val, 401)

    a.val = 50
    a?.get_self(b.val).get_child(c.val)?.val := c.other
    CHECK_EQ(ac1.val, 31)
    CHECK_EQ(a.val, 50)
    CHECK_EQ(bc1.val, 401)

    var/datum/flow_box/na = null
    CHECK_EQ(na?.get_child(b.val).val, null)
    na?.get_child(b.val).val = c.val
    na?.get_self(b.val).get_child(c.val)?.val := d.val
    CHECK_EQ(bc1.val, 401)

    var/datum/flow_box/alias_a = a
    var/pre_al1 = a.child.val
    alias_a.child = ac3
    CHECK_EQ(pre_al1, 31)
    CHECK_EQ(a.child.val, 321)

    var/datum/flow_box/alias_c = a.child
    var/pre_al2 = a.child.val
    alias_c.val = 355
    CHECK_EQ(pre_al2, 321)
    CHECK_EQ(a.child.val, 355)

    a.set_child(ac1)
    CHECK_EQ(a.child.val, 31)

    var/pre_rebind = a.val
    a = b
    CHECK_EQ(pre_rebind, 50)
    CHECK_EQ(a.val, 20)

/proc/flow_nested_expressions()
    var/datum/flow_box/a = new(0, 11, "")
    var/datum/flow_box/b = new(0, 22, "")
    var/datum/flow_box/c = new(33, 44, "")
    var/datum/flow_box/d = new(55, 66, "")
    var/datum/flow_box/ac = new(1, 10)
    var/datum/flow_box/bc = new(2, 20)
    var/datum/flow_box/cc = new(3, 30)
    a.child = ac
    b.child = bc
    c.child = cc

    a.val = (b.val = 42)
    CHECK_EQ(a.val, 42)
    CHECK_EQ(b.val, 42)

    a.child.val = (b.child.val = 77)
    CHECK_EQ(ac.val, 77)
    CHECK_EQ(bc.val, 77)

    a.val = 0
    b.val = 0
    var/r1 = (a.val = (b.val ||= c.val))
    CHECK_EQ(r1, 33)
    CHECK_EQ(b.val, 33)
    CHECK_EQ(a.val, 33)
    CHECK_EQ(c.val, 33)

    a.val = 0
    b.val = 0
    var/r2 = (a.val ||= (b.val ||= c.val))
    CHECK_EQ(r2, 33)
    CHECK_EQ(a.val, 33)
    CHECK_EQ(b.val, 33)

    a.val = 0
    b.val = 5
    var/r3 = (a.val ||= (b.val ||= c.val))
    CHECK_EQ(r3, 5)
    CHECK_EQ(a.val, 5)
    CHECK_EQ(b.val, 5)

    a.val = 3
    b.val = 0
    var/r4 = (a.val ||= (b.val ||= c.val))
    CHECK_EQ(r4, 3)
    CHECK_EQ(a.val, 3)
    CHECK_EQ(b.val, 0)

    a.val = 1
    b.val = 2
    var/r5 = (a.val &&= (b.val &&= c.val))
    CHECK_EQ(r5, 33)
    CHECK_EQ(a.val, 33)
    CHECK_EQ(b.val, 33)

    a.val = 0
    b.val = 17
    c.val = 1
    d.val = 23
    var/r6 = (a.val ||= b.val) + (c.val &&= d.val)
    CHECK_EQ(r6, 40)
    CHECK_EQ(a.val, 17)
    CHECK_EQ(c.val, 23)
    CHECK_EQ(b.val, 17)
    CHECK_EQ(d.val, 23)

    ac.val = 10
    bc.val = 20
    cc.val = 5
    a.child.val += (b.child.val += c.child.val)
    CHECK_EQ(bc.val, 25)
    CHECK_EQ(ac.val, 35)
    CHECK_EQ(cc.val, 5)

    a.val = 0
    a.other = 61
    a.val ||= flow_id(a.other)
    CHECK_EQ(a.val, 61)

    a.other = 62
    a.val &&= flow_id(a.other)
    CHECK_EQ(a.val, 62)

    a.val = 0
    a.other = 63
    a.val ||= a.get_other()
    CHECK_EQ(a.val, 63)

    a.tag_val = ""
    a.other = 64
    a.tag_val ||= "[a.other]"
    CHECK_EQ(a.tag_val, "64")

    a.tag_val = ""
    b.val = 7
    a.other = 8
    a.tag_val ||= "[b.val]:[a.other]"
    CHECK_EQ(a.tag_val, "7:8")
    CHECK_EQ(b.tag_val, "")

    a.val = 0
    b.val = 9
    a.other = 12
    b.other = 24
    var/emb = "[a.val ||= b.val]|[a.other]|[b.other]"
    CHECK_EQ(emb, "9|12|24")
    CHECK_EQ(a.val, 9)
    CHECK_EQ(b.val, 9)

    ac.val = 0
    bc.val = 88
    a.get_child().val = b.get_child().val
    CHECK_EQ(ac.val, 88)
    CHECK_EQ(bc.val, 88)
    a.get_child().val += b.get_child().val
    CHECK_EQ(ac.val, 176)
    CHECK_EQ(bc.val, 88)
    ac.val = 0
    a.get_child().val ||= b.get_child().val
    CHECK_EQ(ac.val, 88)
    CHECK_EQ(bc.val, 88)
    bc.val = 45
    a.get_child().val &&= b.get_child().val
    CHECK_EQ(ac.val, 45)
    CHECK_EQ(bc.val, 45)

/proc/flow_src_and_builtins()
    var/datum/flow_box/a = new(0, 0)
    var/datum/flow_box/b = new(901, 902)
    var/datum/flow_box/ac = new(41, 42)
    var/datum/flow_box/alt = new(51, 52)
    var/datum/flow_box/bc = new(902, 903)
    a.child = ac
    b.child = bc
    a.src_logical_checks(b)
    a.src_safe_chain_checks(b, alt)

    var/obj/flow_atom/p = new(null)
    var/obj/flow_atom/q = new(null)
    var/obj/flow_atom/pc = new(null)
    p.next_atom = pc
    q.name = "b_name"
    q.desc = "b_desc"
    q.tag = "b_tag"
    q.tag_val = "from_b"
    p.bare_builtin_checks(q)

    q.name = "b_name"
    p.name = ""
    p.name ||= q.tag_val
    CHECK_EQ(p.name, "from_b")
    CHECK_EQ(q.name, "b_name")

    q.desc = "b_desc"
    p.desc = ""
    p.desc ||= q.tag_val
    CHECK_EQ(p.desc, "from_b")
    CHECK_EQ(q.desc, "b_desc")

    q.name = "b_name"
    p.name = "keep"
    p.name &&= q.tag_val
    CHECK_EQ(p.name, "from_b")
    CHECK_EQ(q.name, "b_name")

    q.name = "b_name"
    p.val = 7
    p.name = ""
    var/emb_bi = "[p.val]:[p.name ||= q.tag_val]"
    CHECK_EQ(emb_bi, "7:from_b")
    CHECK_EQ(p.name, "from_b")
    CHECK_EQ(q.name, "b_name")

    q.name = "b_name"
    pc.name = ""
    p.next_atom.name = ""
    p.next_atom.name ||= q.tag_val
    CHECK_EQ(pc.name, "from_b")
    CHECK_EQ(q.name, "b_name")

    var/obj/flow_atom/pf = new(null)
    q.name = "b_name"
    pf.name = ""
    pf?.name ||= q.tag_val
    CHECK_EQ(pf.name, "from_b")
    CHECK_EQ(q.name, "b_name")

    var/obj/flow_atom/pf2 = new(null)
    q.name = "b_name"
    pf2.name = ""
    var/s_r = (pf2?.name ||= q.tag_val)
    CHECK_EQ(s_r, "from_b")
    CHECK_EQ(pf2.name, "from_b")
    CHECK_EQ(q.name, "b_name")

    q.name = "b_name"
    pf2.name = "alive"
    pf2?.name &&= q.tag_val
    CHECK_EQ(pf2.name, "from_b")
    CHECK_EQ(q.name, "b_name")

    var/obj/flow_atom/null_p = null
    q.name = "b_name"
    var/s_null = (null_p?.name ||= q.tag_val)
    CHECK_EQ(s_null, null)
    CHECK_EQ(q.name, "b_name")

    var/old_wn = world.name
    try
        q.name = "b_name"
        world.name = ""
        world.name ||= q.tag_val
        CHECK_EQ(world.name, "from_b")
        CHECK_EQ(q.name, "b_name")

        q.name = "b_name"
        world.name = ""
        world?.name ||= q.tag_val
        CHECK_EQ(world.name, "from_b")
        CHECK_EQ(q.name, "b_name")
    catch(var/we)
        world.name = old_wn
        throw we
    world.name = old_wn
    del p
    del pc
    del q
    del pf
    del pf2

/proc/flow_post_reads()
    var/datum/flow_box/a = new(1, 111)
    var/datum/flow_box/b = new(2, 222)
    var/datum/flow_box/ac = new(3, 333)
    var/datum/flow_box/bc = new(4, 444)
    a.child = ac
    b.child = bc

    a.val = b.val
    CHECK_EQ(a.other, 111)
    CHECK_EQ(b.other, 222)

    a.val += b.val
    CHECK_EQ(a.other, 111)
    CHECK_EQ(b.other, 222)

    a.val = 0
    a.val ||= b.val
    CHECK_EQ(a.other, 111)
    CHECK_EQ(b.other, 222)

    a.val ||= b.val
    CHECK_EQ(a.other, 111)

    a.val &&= b.val
    CHECK_EQ(a.other, 111)
    CHECK_EQ(b.other, 222)

    a.val = 0
    a.val &&= b.val
    CHECK_EQ(a.other, 111)

    var/local_v = 77
    a.val = 0
    a.val ||= local_v
    CHECK_EQ(a.val, 77)
    CHECK_EQ(a.other, 111)

    a.val++
    CHECK_EQ(a.other, 111)
    ++a.val
    CHECK_EQ(a.other, 111)
    CHECK_EQ(b.other, 222)

    a?.val = b.val
    CHECK_EQ(a?.other, 111)
    CHECK_EQ(b.other, 222)

    a.val = 0
    a?.val ||= b.val
    CHECK_EQ(a?.other, 111)
    CHECK_EQ(b.other, 222)

    a?.val ||= b.val
    CHECK_EQ(a?.other, 111)

    var/datum/flow_box/na = null
    na?.val ||= b.val
    CHECK_EQ(b.other, 222)

    a.child.val = b.child.val
    CHECK_EQ(a.child.other, 333)
    CHECK_EQ(a.other, 111)
    CHECK_EQ(b.child.other, 444)

    var/n = 0
    var/v_c = a.child.val
    n = 1
    CHECK_EQ(v_c, 4)
    CHECK_EQ(a.child.other, 333)
    n += 1
    CHECK_EQ(a.child.other, 333)
    n++
    CHECK_EQ(n, 3)
    CHECK_EQ(a.child.other, 333)

/proc/flow_scoped_statics()
    /datum/flow_scoped::s_num = 10
    flow_mk_calls = 0

    var/r_dot = flow_mk_scoped().s_num
    CHECK_EQ(r_dot, 10)
    CHECK_EQ(flow_mk_calls, 1)

    flow_mk_calls = 0
    var/r_sc = flow_mk_scoped()::s_num
    CHECK_EQ(r_sc, 10)
    CHECK_EQ(flow_mk_calls, 0)

    flow_mk_scoped()::s_num = 15
    CHECK_EQ(/datum/flow_scoped::s_num, 15)
    CHECK_EQ(flow_mk_calls, 0)

    flow_mk_scoped()::s_num += 5
    CHECK_EQ(/datum/flow_scoped::s_num, 20)
    CHECK_EQ(flow_mk_calls, 1)

    var/post_i = flow_mk_scoped()::s_num++
    CHECK_EQ(post_i, 20)
    CHECK_EQ(/datum/flow_scoped::s_num, 21)
    CHECK_EQ(flow_mk_calls, 2)

    var/pre_i = ++flow_mk_scoped()::s_num
    CHECK_EQ(pre_i, 22)
    CHECK_EQ(flow_mk_calls, 3)

    /datum/flow_scoped::s_num = 0
    flow_mk_scoped()::s_num ||= 9
    CHECK_EQ(/datum/flow_scoped::s_num, 9)
    CHECK_EQ(flow_mk_calls, 4)

    flow_mk_scoped()::s_num &&= 4
    CHECK_EQ(/datum/flow_scoped::s_num, 4)
    CHECK_EQ(flow_mk_calls, 5)

    flow_mk_scoped()::s_num := 11
    CHECK_EQ(/datum/flow_scoped::s_num, 11)
    CHECK_EQ(flow_mk_calls, 6)

    var/datum/flow_scoped/a = new
    var/datum/flow_box/b = new(77, 78, "b_lbl")
    var/datum/flow_box/c = new(88, 89, "c_lbl")
    var/datum/flow_box/sb = new(1, 2, "sb_init")
    a.val = 123
    /datum/flow_scoped::s_num = 0
    /datum/flow_scoped::s_box = sb
    /datum/flow_scoped::s_list = list(10, 20)

    var/sr1 = (a::s_num ||= b.val)
    CHECK_EQ(sr1, 77)
    CHECK_EQ(/datum/flow_scoped::s_num, 77)
    CHECK_EQ(a.val, 123)
    CHECK_EQ(b.val, 77)

    var/sr2 = (a::s_num &&= c.val)
    CHECK_EQ(sr2, 88)
    CHECK_EQ(/datum/flow_scoped::s_num, 88)
    CHECK_EQ(c.val, 88)

    a::s_box.val = b.val
    CHECK_EQ(sb.val, 77)
    a::s_box.val += c.val
    CHECK_EQ(sb.val, 165)
    sb.val = 0
    a::s_box.val ||= b.val
    CHECK_EQ(sb.val, 77)
    a::s_box.val &&= c.val
    CHECK_EQ(sb.val, 88)
    a::s_box.val := b.other
    CHECK_EQ(sb.val, 78)
    CHECK_EQ(b.val, 77)
    CHECK_EQ(c.val, 88)

    var/cr = a::s_box.add_and_tag(b.val, c.tag_val)
    CHECK_EQ(cr, 155)
    CHECK_EQ(sb.val, 155)
    CHECK_EQ(sb.tag_val, "c_lbl")
    CHECK_EQ(b.val, 77)

    a::s_list[1] = b.val
    CHECK_EQ(/datum/flow_scoped::s_list[1], 77)
    a::s_list[1] += c.val
    CHECK_EQ(/datum/flow_scoped::s_list[1], 165)
    /datum/flow_scoped::s_list[1] = 0
    a::s_list[1] ||= b.val
    CHECK_EQ(/datum/flow_scoped::s_list[1], 77)
    a::s_list?[1] = c.val
    CHECK_EQ(/datum/flow_scoped::s_list[1], 88)
    /datum/flow_scoped::s_list = null
    a::s_list?[1] = b.val
    CHECK_EQ(/datum/flow_scoped::s_list, null)
    /datum/flow_scoped::s_num = 0
    /datum/flow_scoped::s_box = null
    /datum/flow_scoped::s_list = null

/proc/flow_safe_statics_and_nonstatic_scoped()
    var/datum/flow_scoped/a = new
    var/datum/flow_scoped/sub/ac = new
    var/datum/flow_scoped/b = new
    var/datum/flow_scoped/sub/bc = new
    var/datum/flow_box/sb = new(1, 2, "sb0")
    var/datum/flow_box/c = new(30, 31, "c0")
    a.child = ac
    b.child = bc
    a.val = 100
    ac.val = 200
    b.val = 5
    bc.val = 500
    a.tag_val = "mut_a"
    ac.tag_val = "mut_ac"
    b.tag_val = "mut_b"
    bc.tag_val = "mut_bc"
    try
        /datum/flow_scoped::s_num = 10
        /datum/flow_scoped::s_box = sb
        /datum/flow_scoped::s_list = list(1, 2)

        a?.child::s_num = b.val
        CHECK_EQ(/datum/flow_scoped::s_num, 5)

        a.steps = 0
        b.steps = 0
        a?.count_step()::s_num += b.val
        CHECK_EQ(/datum/flow_scoped::s_num, 10)
        CHECK_EQ(a.steps, 1)
        CHECK_EQ(b.steps, 0)

        /datum/flow_scoped::s_num = 0
        a?.child::s_num ||= b.val
        CHECK_EQ(/datum/flow_scoped::s_num, 5)
        a?.child::s_num &&= c.val
        CHECK_EQ(/datum/flow_scoped::s_num, 30)

        a?.child::s_box.val = b.val
        CHECK_EQ(sb.val, 5)
        a?.child::s_box.val += c.val
        CHECK_EQ(sb.val, 35)
        sb.val = 0
        a?.child::s_box.val ||= b.val
        CHECK_EQ(sb.val, 5)
        a?.child::s_box.val &&= c.val
        CHECK_EQ(sb.val, 30)
        a?.child::s_box.add_and_tag(b.val, c.tag_val)
        CHECK_EQ(sb.val, 35)
        CHECK_EQ(sb.tag_val, "c0")

        a?.child::s_list[1] = b.val
        CHECK_EQ(/datum/flow_scoped::s_list[1], 5)
        a?.child::s_list?[1] = c.val
        CHECK_EQ(/datum/flow_scoped::s_list[1], 30)

        var/datum/flow_scoped/na = null
        na?.child::s_num = 999
        na?.count_step()::s_num += 999
        na?.child::s_box.val = 999
        na?.child::s_list[1] = 999
        CHECK_EQ(/datum/flow_scoped::s_num, 30)
        CHECK_EQ(sb.val, 35)
        CHECK_EQ(/datum/flow_scoped::s_list[1], 30)

        CHECK_EQ(a::tag_val, "scoped_default")
        CHECK_EQ(a.child::tag_val, "sub_default")
        CHECK_EQ(a?.child::tag_val, "sub_default")
        a.steps = 0
        b.steps = 0
        var/clob_sc = b.val
        var/got_sc = a?.count_step()::tag_val
        CHECK_EQ(clob_sc, 5)
        CHECK_EQ(got_sc, "sub_default")
        CHECK_EQ(a.steps, 1)
        CHECK_EQ(b.steps, 0)
        CHECK_EQ(na?.child::tag_val, null)

        a::val += b.val
        CHECK_EQ(a.val, 105)
        CHECK_EQ(b.val, 5)

        a.child::val += b.val
        CHECK_EQ(ac.val, 205)
        CHECK_EQ(a.val, 105)
        CHECK_EQ(b.val, 5)

        a?.child::val += b.val
        CHECK_EQ(ac.val, 210)
        CHECK_EQ(a.val, 105)
        CHECK_EQ(bc.val, 500)

        ac.val = 0
        a?.child::val ||= b.val
        CHECK_EQ(ac.val, 5)
        CHECK_EQ(a.val, 105)
        CHECK_EQ(b.val, 5)

        a?.child::val := c.val
        CHECK_EQ(ac.val, 30)
        CHECK_EQ(a.val, 105)
        CHECK_EQ(bc.val, 500)

        na?.child::val += b.val
        na?.child::val ||= b.val
        na?.child::val := c.val
        CHECK_EQ(b.val, 5)
        CHECK_EQ(bc.val, 500)
    catch(var/exception/e)
        /datum/flow_scoped::s_num = 0
        /datum/flow_scoped::s_box = null
        /datum/flow_scoped::s_list = null
        throw e
    /datum/flow_scoped::s_num = 0
    /datum/flow_scoped::s_box = null
    /datum/flow_scoped::s_list = null

#ifdef SAFE_CHAINS
/proc/flow_safe_statics_and_nonstatic_scoped_inc()
    var/datum/flow_scoped/a = new
    var/datum/flow_scoped/sub/ac = new
    var/datum/flow_box/sb = new(1, 2, "sb0")
    var/datum/flow_scoped/na = null
    a.child = ac
    a.val = 105
    try
        /datum/flow_scoped::s_box = sb
        /datum/flow_scoped::s_list = list(1, 2)
        /datum/flow_scoped::s_num = 40
        a?.child::s_num++
        CHECK_EQ(/datum/flow_scoped::s_num, 41)
        a.steps = 0
        a?.count_step()::s_num++
        CHECK_EQ(/datum/flow_scoped::s_num, 42)
        CHECK_EQ(a.steps, 1)
        sb.val = 50
        a?.child::s_box.val++
        CHECK_EQ(sb.val, 51)
        /datum/flow_scoped::s_list[1] = 60
        a?.child::s_list?[1]++
        CHECK_EQ(/datum/flow_scoped::s_list[1], 61)
        ac.val = 70
        a?.child::val++
        CHECK_EQ(ac.val, 71)
        CHECK_EQ(a.val, 105)

        na?.child::s_num++
        na?.child::s_box.val++
        na?.child::s_list?[1]++
        na?.child::val++
        CHECK_EQ(/datum/flow_scoped::s_num, 42)
        CHECK_EQ(sb.val, 51)
        CHECK_EQ(/datum/flow_scoped::s_list[1], 61)
    catch(var/exception/e)
        /datum/flow_scoped::s_num = 0
        /datum/flow_scoped::s_box = null
        /datum/flow_scoped::s_list = null
        throw e
    /datum/flow_scoped::s_num = 0
    /datum/flow_scoped::s_box = null
    /datum/flow_scoped::s_list = null
#endif

/proc/flow_del()
    var/datum/flow_box/a = new(10, 11)
    var/datum/flow_box/b = new(20, 21)
    var/datum/flow_box/ac = new(30, 31)
    var/datum/flow_box/bc = new(40, 41)
    a.child = ac
    b.child = bc

    flow_del_log = list()
    flow_del_owner_was_null = -1
    var/datum/flow_del_node/n1 = new(101)
    var/datum/flow_del_node/kb = new(901)
    n1.owner = a
    a.del_slot = n1
    b.del_slot = kb
    var/clob0 = b.val
    CHECK_EQ(clob0, 20)
    del a.del_slot
    CHECK_EQ(a.del_slot, null)
    CHECK_EQ(flow_del_owner_was_null, 1)
    CHECK_EQ(b.del_slot, kb)
    CHECK_EQ(flow_del_log.len, 1)
    CHECK_EQ(flow_del_log.len >= 1 ? flow_del_log[1] : null, 101)

    flow_del_log = list()
    flow_del_owner_was_null = -1
    var/datum/flow_del_node/n2 = new(102)
    var/datum/flow_del_node/kbc = new(902)
    n2.owner = ac
    ac.del_slot = n2
    bc.del_slot = kbc
    del a.child.del_slot
    CHECK_EQ(ac.del_slot, null)
    CHECK_EQ(flow_del_owner_was_null, 1)
    CHECK_EQ(bc.del_slot, kbc)
    CHECK_EQ(flow_del_log.len >= 1 ? flow_del_log[1] : null, 102)

    flow_del_log = list()
    var/datum/flow_del_node/n3 = new(103)
    n3.owner = ac
    ac.del_slot = n3
    del a.get_child().del_slot
    CHECK_EQ(ac.del_slot, null)
    CHECK_EQ(flow_del_log.len >= 1 ? flow_del_log[1] : null, 103)

    flow_del_log = list()
    var/datum/flow_del_node/n4 = new(104)
    n4.owner = a
    a.del_slot = n4
    var/clob1 = b.val
    CHECK_EQ(clob1, 20)
    del a?.del_slot
    CHECK_EQ(a.del_slot, null)
    CHECK_EQ(b.del_slot, kb)
    CHECK_EQ(flow_del_log.len >= 1 ? flow_del_log[1] : null, 104)

    flow_del_log = list()
    var/datum/flow_del_node/n5 = new(105)
    ac.del_slot = n5
    del a?.child.del_slot
    CHECK_EQ(ac.del_slot, null)
    CHECK_EQ(flow_del_log.len >= 1 ? flow_del_log[1] : null, 105)

    flow_del_log = list()
    var/datum/flow_del_node/n6 = new(106)
    ac.del_slot = n6
    del a?.child?.del_slot
    CHECK_EQ(ac.del_slot, null)
    CHECK_EQ(flow_del_log.len >= 1 ? flow_del_log[1] : null, 106)

    flow_del_log = list()
    var/datum/flow_del_node/n7 = new(107)
    ac.del_slot = n7
    del a?.get_child(b.val).del_slot
    CHECK_EQ(ac.del_slot, null)
    CHECK_EQ(bc.del_slot, kbc)
    CHECK_EQ(flow_del_log.len >= 1 ? flow_del_log[1] : null, 107)

    flow_del_log = list()
    flow_del_list_was_null = -1
    var/datum/flow_del_node/n8 = new(108)
    a.items = list(n8, kb)
    n8.owner_list = a.items
    del a?.items[1]
    CHECK_EQ(a.items[1], null)
    CHECK_EQ(a.items[2], kb)
    CHECK_EQ(flow_del_list_was_null, 1)
    CHECK_EQ(flow_del_log.len >= 1 ? flow_del_log[1] : null, 108)

    flow_del_log = list()
    var/datum/flow_del_node/n9 = new(109)
    var/list/dl = list(n9, kb)
    del dl?[1]
    CHECK_EQ(dl[1], null)
    CHECK_EQ(dl[2], kb)
    CHECK_EQ(flow_del_log.len >= 1 ? flow_del_log[1] : null, 109)

    var/datum/flow_box/na = null
    var/list/nl = null
    flow_del_log = list()
    del na?.del_slot
    del na?.child.del_slot
    del na?.child?.del_slot
    del na?.get_child(b.val).del_slot
    del na?.items[1]
    del nl?[1]
    CHECK_EQ(flow_del_log.len, 0)
    CHECK_EQ(b.del_slot, kb)
    CHECK_EQ(bc.del_slot, kbc)

    var/datum/flow_scoped/sc = new
    sc.child = new /datum/flow_scoped/sub
    var/datum/flow_scoped/sc_null = null
    var/datum/flow_box/sb = new(1, 2)
    var/datum/flow_del_node/n10 = new(110)
    var/datum/flow_del_node/n11 = new(111)
    /datum/flow_scoped::s_del = n10
    /datum/flow_scoped::s_box = sb
    sb.del_slot = n11
    flow_del_log = list()
    del sc_null?.child::s_del
    del sc_null?.child::s_box.del_slot
    CHECK_EQ(flow_del_log.len, 0)
    CHECK_EQ(/datum/flow_scoped::s_del, n10)
    CHECK_EQ(sb.del_slot, n11)

    del sc?.child::s_del
    CHECK_EQ(/datum/flow_scoped::s_del, null)
    CHECK_EQ(flow_del_log.len >= 1 ? flow_del_log[1] : null, 110)

    del sc?.child::s_box.del_slot
    CHECK_EQ(sb.del_slot, null)
    CHECK_EQ(flow_del_log.len >= 2 ? flow_del_log[2] : null, 111)

    var/datum/flow_box/alt = new(777, 778)
    var/datum/flow_del_node/sw = new(112)
    sw.swap_target = a
    sw.swap_replacement = alt
    a.child = ac
    ac.val = 30
    var/pre_del = a.child.val
    del sw
    CHECK_EQ(pre_del, 30)
    CHECK_EQ(a.child.val, 777)
    a.child.val += 3
    CHECK_EQ(alt.val, 780)
    CHECK_EQ(ac.val, 30)

    del kb
    del kbc
    /datum/flow_scoped::s_box = null
    /datum/flow_scoped::s_del = null

/proc/register_flow()
    test("flow/if_else_joins", /proc/flow_if_else_joins)
    test("flow/folded_if", /proc/flow_folded_if)
    test("flow/ternary", /proc/flow_ternary)
    test("flow/short_circuit_and_folding", /proc/flow_short_circuit_and_folding)
    test("flow/loops_and_exits", /proc/flow_loops_and_exits)
    test("flow/for_iterator_places", /proc/flow_for_iterator_places)
#ifdef HAS_PAIR_LOOPS
    test("flow/iteration/pairs", /proc/flow_pair_loops)
#else
    unsupported("flow/iteration/pairs", "requires 516")
#endif
    test("flow/switch", /proc/flow_switch)
    test("flow/exceptions", /proc/flow_exceptions)
    test("flow/calls_and_aliases", /proc/flow_calls_and_aliases)
    test("flow/nested_expressions", /proc/flow_nested_expressions)
    test("flow/src_and_builtins", /proc/flow_src_and_builtins)
    test("flow/post_reads", /proc/flow_post_reads)
    test("flow/scoped_statics", /proc/flow_scoped_statics)
    test("flow/safe_statics_and_nonstatic_scoped", /proc/flow_safe_statics_and_nonstatic_scoped, 2993673)
#ifdef SAFE_CHAINS
    test("flow/safe_statics_and_nonstatic_scoped/inc", /proc/flow_safe_statics_and_nonstatic_scoped_inc)
#else
    skip("flow/safe_statics_and_nonstatic_scoped/inc", CHAIN_SKIP)
#endif
    test("flow/del", /proc/flow_del)
    test("flow/safe_assign_implicit_src", /proc/test_flow_safe_assign_implicit_src, 2647066)
    test("flow/do_while/continue_implicit_cond", /proc/test_flow_do_while_continue_implicit_cond, 2445083)

/datum/safe_implicit_child
    var/foo = ""
    var/flag = "child_init"
    var/child_pings = 0

    proc/ping()
        child_pings++

/mob/safe_implicit_owner
    name = "owner_alpha"
    var/flag = "owner_init"
    var/owner_pings = 0
    var/datum/safe_implicit_child/child

    proc/ping()
        owner_pings++

    proc/check_safe_calls()
        child?.foo = name
        ping()
        ping()

    proc/check_safe_read_write()
        child?.foo = name
        var/seen = flag
        flag = "owner_updated"
        return seen

    proc/check_dot_calls_and_rw()
        child.foo = name
        ping()
        var/seen = flag
        flag = "owner_dot_updated"
        return seen

/proc/test_flow_safe_assign_implicit_src()
    var/mob/safe_implicit_owner/m = new
    var/datum/safe_implicit_child/c = new
    m.child = c
    m.check_safe_calls()
    CHECK_EQ(c.foo, "owner_alpha")
    CHECK_EQ(m.owner_pings, 2)
    CHECK_EQ(c.child_pings, 0)

    var/seen_safe = m.check_safe_read_write()
    CHECK_EQ(seen_safe, "owner_init")
    CHECK_EQ(m.flag, "owner_updated")
    CHECK_EQ(c.flag, "child_init")

    m.child = null
    m.flag = "owner_null_init"
    m.check_safe_calls()
    var/seen_null = m.check_safe_read_write()
    CHECK_EQ(m.owner_pings, 4)
    CHECK_EQ(c.child_pings, 0)
    CHECK_EQ(seen_null, "owner_null_init")
    CHECK_EQ(m.flag, "owner_updated")

    m.child = c
    c.foo = ""
    m.flag = "owner_dot_init"
    var/seen_dot = m.check_dot_calls_and_rw()
    CHECK_EQ(c.foo, "owner_alpha")
    CHECK_EQ(m.owner_pings, 5)
    CHECK_EQ(c.child_pings, 0)
    CHECK_EQ(seen_dot, "owner_dot_init")
    CHECK_EQ(m.flag, "owner_dot_updated")
    CHECK_EQ(c.flag, "child_init")
    del m

/datum/dw_parser
    var/list/query
    var/err = 0

/datum/dw_parser/New(list/q)
    query = q

/datum/dw_parser/proc/token(i)
    if(i < 1 || i > query.len)
        return null
    return query[i]

/datum/dw_parser/proc/parse_item(i, list/out)
    out += "item:[token(i)]"
    return i + 1

/datum/dw_parser/proc/parse_array(i, list/out)
    if(token(i) != "\[")
        err = 1
        return i + 1
    out += token(i)
    var/list/items = list()
    i++
    if(token(i) != "]")
        var/list/cur = list()
        var/guard = 0
        do
            guard++
            if(guard > 16)
                err = 2
                break
            var/tok = token(i)
            if(tok == ",")
                items[++items.len] = cur
                cur = null
                i++
                continue
            cur = list()
            i = parse_item(i, cur)
        while(token(i) && token(i) != "]")
        if(cur)
            items[++items.len] = cur
    out[++out.len] = items
    return i + 1

/proc/test_flow_do_while_continue_implicit_cond()
    var/list/tokens = list("\[", "1", ",", "2", ",", "3", "]")
    var/datum/dw_parser/p = new(tokens)
    var/list/out = list()
    var/end_idx = p.parse_array(1, out)
    CHECK_EQ(p.err, 0)
    CHECK_EQ(end_idx, 8)
    CHECK_EQ(out.len, 2)
    var/list/parsed = out[2]
    CHECK_EQ(parsed.len, 3)
    CHECK_EQ(parsed[1][1], "item:1")
    CHECK_EQ(parsed[2][1], "item:2")
    CHECK_EQ(parsed[3][1], "item:3")
