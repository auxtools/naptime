/proc/register_preventive_wave3()
    test("operators/eval/not_and_assign_counts", /proc/pw3_eval_not_and_assign_counts)
    test("operators/const_vs_runtime/ops", /proc/pw3_const_vs_runtime_ops)
    test("flow/control/branch_and_switch_counts", /proc/pw3_branch_and_switch_counts)
#if DM_BUILD >= 1648
    test("types/astype/eval_once", /proc/pw3_astype_eval_once)
#else
    unsupported("types/astype/eval_once", "requires 516")
#endif
    test("lists/aliasing/ops_and_copy", /proc/pw3_lists_aliasing_ops_and_copy)
    test("lists/assoc/mutations_and_order", /proc/pw3_lists_assoc_mutations_and_order)
    test("lists/iteration/mutation_modes", /proc/pw3_lists_iteration_mutation_modes)
    test("lists/values/aliasing_and_params_edges", /proc/pw3_lists_values_aliasing_and_params_edges)
#if DM_BUILD >= 1659
    test("alist/copy/mixed_independence", /proc/pw3_alist_copy_mixed_independence)
#elif DM_BUILD >= 1648
    skip("alist/copy/mixed_independence", "unsafe empty alist before 516.1659")
#else
    unsupported("alist/copy/mixed_independence", "requires 516")
#endif
    test("lifetime/exceptions/refcount_unwind", /proc/pw3_lifetime_exceptions_refcount_unwind)
    test("savefile/hooks/null_and_missing_keys", /proc/pw3_savefile_hooks_null_and_missing_keys)
    test("json/keys/missing_vs_null", /proc/pw3_json_missing_vs_null)
    test("appearance/color/alpha_matrix_clip_write", /proc/pw3_color_alpha_matrix_clip_write)
    test("appearance/color/alpha_matrix_rounding", /proc/pw3_color_alpha_matrix_rounding)
    test("appearance/copy/offsets_independence", /proc/pw3_copy_offsets_independence)
    test("spatial/movement/border_steps_and_queries", /proc/pw3_border_steps_and_queries)
    test("spatial/containment/direct_loc_and_del", /proc/pw3_direct_loc_and_del)

// --- Family 1: Expressions and control flow ---

/datum/pw3_box
    var/val = 0
    var/slot
    var/datum/pw3_box/pw3_child

    proc/bump(delta)
        val += delta
        return val

/datum/pw3_assign_op
    var/val = 0
    var/list/log

    New(v = 0, list/l = null)
        val = v
        log = l

    proc/operator:=(rhs)
        if(log)
            log += "op_assign:[rhs]"
        val = rhs * 2
        return val

/proc/pw3_val(list/log, tag, val)
    log += tag
    return val

/proc/pw3_list(list/log, tag, list/items)
    log += tag
    return items

/proc/pw3_box_fn(list/log, tag, datum/pw3_box/b)
    log += tag
    return b

/proc/pw3_untyped_fn(list/log, tag, x)
    log += tag
    return x

/proc/pw3_eval_not_and_assign_counts()
    var/list/log = list()
    var/z = 0
    var/nz = -0
    var/es = ""
    var/list/el = list()
    var/p = /datum
    var/datum/d = new

    CHECK_EQ(!0, !z)
    CHECK_EQ(!!0, !!z)
    CHECK_EQ(!(-0), !nz)
    CHECK_EQ(!"", !es)
    CHECK_EQ(!!"", !!es)
    CHECK_EQ(!el, 0)
    CHECK_EQ(!!el, 1)
    CHECK_EQ(!/datum, !p)
    CHECK_EQ(!d, 0)
    CHECK_EQ(!!d, 1)
    del d

    // F1 line 4: short-circuit skipping nested assignment vs running selected addition
    var/sc_x = 10
    log.Cut()
    CHECK_EQ(0 && (sc_x += pw3_val(log, "sc_skip", 3)), 0)
    CHECK_EQ(sc_x, 10)
    CHECK_EQ(log.len, 0)
    CHECK_EQ(1 && (sc_x += pw3_val(log, "sc_hit", 3)), 13)
    CHECK_EQ(sc_x, 13)
    CHECK_EQ(log.Join(","), "sc_hit")

    log.Cut()
    CHECK_EQ(!(0 && pw3_val(log, "n_and_skip", 1)), 1)
    CHECK_EQ(!(1 || pw3_val(log, "n_or_skip", 0)), 0)
    CHECK_EQ(!(1 ? pw3_val(log, "n_t_hit", 0) : pw3_val(log, "n_t_skip", 1)), 1)
    CHECK_EQ(log.Join(","), "n_t_hit")

    // F1 line 13: nested ternary inside selected compound write (both arms)
    var/tx = 10
    var/inner_t = 1
    var/inner_f = 0
    log.Cut()
    var/tr1 = (1 ? (tx += (inner_t ? pw3_val(log, "t3", 3) : pw3_val(log, "t5", 5))) : pw3_val(log, "t_other", 99))
    CHECK_EQ(tr1, 13)
    CHECK_EQ(tx, 13)
    CHECK_EQ(log.Join(","), "t3")
    tx = 10
    log.Cut()
    var/tr2 = (1 ? (tx += (inner_f ? pw3_val(log, "t3", 3) : pw3_val(log, "t5", 5))) : pw3_val(log, "t_other", 99))
    CHECK_EQ(tr2, 15)
    CHECK_EQ(tx, 15)
    CHECK_EQ(log.Join(","), "t5")

    var/datum/pw3_box/b = new
    b.val = 10
    var/datum/pw3_box/nb = null

    log.Cut()
    CHECK_EQ(pw3_box_fn(log, "sp_null", nb)?.bump(pw3_val(log, "sp_arg_skip", 5)), null)
    CHECK_EQ(pw3_box_fn(log, "sp_hit", b)?.bump(pw3_val(log, "sp_arg_hit", 5)), 15)
    CHECK_EQ(b.val, 15)
    CHECK_EQ(log.Join(","), "sp_null,sp_hit,sp_arg_hit")

    log.Cut()
    CHECK_EQ(pw3_untyped_fn(log, "uc_null", nb)?:bump(pw3_val(log, "uc_arg_skip", 3)), null)
    CHECK_EQ(pw3_untyped_fn(log, "uc_hit", b)?:bump(pw3_val(log, "uc_arg_hit", 3)), 18)
    CHECK_EQ(b.val, 18)
    CHECK_EQ(log.Join(","), "uc_null,uc_hit,uc_arg_hit")

    // F1 lines 22 & 25: chained typed (?.) and untyped (?:) missing root, missing child, live child
    var/datum/pw3_box/outer = new
    var/datum/pw3_box/null_outer = null
    b.val = 10
    outer.pw3_child = b
    var/u_outer = outer
    var/u_null = null
    log.Cut()
    CHECK_EQ(pw3_box_fn(log, "mr", null_outer)?.pw3_child?.val, null)
    CHECK_EQ(pw3_box_fn(log, "lr", outer)?.pw3_child?.val, 10)
    CHECK_EQ(pw3_box_fn(log, "lc", outer)?.pw3_child?.bump(pw3_val(log, "la_arg", 5)), 15)
    CHECK_EQ(b.val, 15)
    CHECK_EQ(log.Join(","), "mr,lr,lc,la_arg")
    var/ch_w1 = (outer?.pw3_child?.val = 21)
    CHECK_EQ(ch_w1, 21)
    CHECK_EQ(b.val, 21)
    log.Cut()
    CHECK_EQ(pw3_untyped_fn(log, "umr", u_null)?:pw3_child?:val, null)
    CHECK_EQ(pw3_untyped_fn(log, "ulr", u_outer)?:pw3_child?:val, 21)
    CHECK_EQ(pw3_untyped_fn(log, "ulc", u_outer)?:pw3_child?:bump(pw3_val(log, "ula_arg", 4)), 25)
    CHECK_EQ(b.val, 25)
    CHECK_EQ(log.Join(","), "umr,ulr,ulc,ula_arg")
    var/ch_w2 = (u_outer?:pw3_child?:val = 10)
    CHECK_EQ(ch_w2, 10)
    CHECK_EQ(b.val, 10)
    var/ch_c1 = (outer?.pw3_child?.val += 5)
    CHECK_EQ(ch_c1, 15)
    CHECK_EQ(b.val, 15)
    outer.pw3_child = null
    log.Cut()
    CHECK_EQ(pw3_box_fn(log, "mc_r", outer)?.pw3_child?.bump(pw3_val(log, "mc_skip", 5)), null)
    CHECK_EQ(pw3_untyped_fn(log, "umc_r", u_outer)?:pw3_child?:bump(pw3_val(log, "umc_skip", 5)), null)
    CHECK_EQ((outer?.pw3_child?.val = 99), null)
    CHECK_EQ((u_outer?:pw3_child?:val = 99), null)
    CHECK_EQ(log.Join(","), "mc_r,umc_r")
    CHECK_EQ(b.val, 15)
    del outer

    var/list/arr = list(10, 20)
    var/list/narr = null
    log.Cut()
    CHECK_EQ(pw3_list(log, "sa_null", narr)?[pw3_val(log, "sa_idx_skip", 1)] += pw3_val(log, "sa_rhs_skip", 5), null)
    CHECK_EQ(pw3_list(log, "sa_hit", arr)?[pw3_val(log, "sa_idx_hit", 1)] += pw3_val(log, "sa_rhs_hit", 5), 15)
    CHECK_EQ(arr[1], 15)
    CHECK_EQ("sa_idx_skip" in log, 0)
    CHECK_EQ("sa_rhs_skip" in log, 0)
    CHECK_EQ(log.len, 4)
    CHECK_EQ(log.Join(","), "sa_null,sa_hit,sa_rhs_hit,sa_idx_hit")

    // F1 line 16: &&= on field and indexed slot (0 skips RHS, 7 calls RHS once and stores/returns 3)
    b.val = 0
    log.Cut()
    CHECK_EQ((pw3_box_fn(log, "af0", b).val &&= pw3_val(log, "afr0", 3)), 0)
    CHECK_EQ(b.val, 0)
    CHECK_EQ(log.Join(","), "af0")
    b.val = 7
    log.Cut()
    CHECK_EQ((pw3_box_fn(log, "af7", b).val &&= pw3_val(log, "afr7", 3)), 3)
    CHECK_EQ(b.val, 3)
    CHECK_EQ(log.Join(","), "af7,afr7")

    var/list/and_arr = list(0, 7)
    log.Cut()
    CHECK_EQ((pw3_list(log, "al0", and_arr)[pw3_val(log, "ai0", 1)] &&= pw3_val(log, "ar0", 3)), 0)
    CHECK_EQ(and_arr[1], 0)
    CHECK_EQ(log.Join(","), "al0,ai0")
    log.Cut()
    CHECK_EQ((pw3_list(log, "al7", and_arr)[pw3_val(log, "ai7", 2)] &&= pw3_val(log, "ar7", 3)), 3)
    CHECK_EQ(and_arr[2], 3)
    CHECK_EQ(log.Join(","), "al7,ai7,ar7")

    // F1 line 31: field and indexed compound ops reset to 20 each time
    log.Cut()
    b.val = 20
    CHECK_EQ((pw3_box_fn(log, "c_add", b).val += pw3_val(log, "r_add", 3)), 23)
    CHECK_EQ(b.val, 23)
    b.val = 20
    CHECK_EQ((pw3_box_fn(log, "c_sub", b).val -= pw3_val(log, "r_sub", 3)), 17)
    CHECK_EQ(b.val, 17)
    b.val = 20
    CHECK_EQ((pw3_box_fn(log, "c_mul", b).val *= pw3_val(log, "r_mul", 3)), 60)
    CHECK_EQ(b.val, 60)
    b.val = 20
    CHECK_EQ((pw3_box_fn(log, "c_div", b).val /= pw3_val(log, "r_div", 4)), 5)
    CHECK_EQ(b.val, 5)
    b.val = 20
    CHECK_EQ((pw3_box_fn(log, "c_mod", b).val %= pw3_val(log, "r_mod", 3)), 2)
    CHECK_EQ(b.val, 2)
    CHECK_EQ(log.Join(","), "r_add,c_add,r_sub,c_sub,r_mul,c_mul,r_div,c_div,r_mod,c_mod")

    log.Cut()
    arr[2] = 20
    CHECK_EQ((pw3_list(log, "la1", arr)[pw3_val(log, "li1", 2)] += pw3_val(log, "lr1", 3)), 23)
    CHECK_EQ(arr[2], 23)
    arr[2] = 20
    CHECK_EQ((pw3_list(log, "la2", arr)[pw3_val(log, "li2", 2)] -= pw3_val(log, "lr2", 3)), 17)
    CHECK_EQ(arr[2], 17)
    arr[2] = 20
    CHECK_EQ((pw3_list(log, "la3", arr)[pw3_val(log, "li3", 2)] *= pw3_val(log, "lr3", 3)), 60)
    CHECK_EQ(arr[2], 60)
    arr[2] = 20
    CHECK_EQ((pw3_list(log, "la4", arr)[pw3_val(log, "li4", 2)] /= pw3_val(log, "lr4", 4)), 5)
    CHECK_EQ(arr[2], 5)
    arr[2] = 20
    CHECK_EQ((pw3_list(log, "la5", arr)[pw3_val(log, "li5", 2)] %= pw3_val(log, "lr5", 3)), 2)
    CHECK_EQ(arr[2], 2)
    CHECK_EQ(log.len, 15)

    // F1 line 34: prefix/postfix ++/-- on field and indexed slot reset to 5
    log.Cut()
    b.val = 5
    CHECK_EQ(++pw3_box_fn(log, "pre_inc", b).val, 6)
    CHECK_EQ(b.val, 6)
    b.val = 5
    CHECK_EQ(pw3_box_fn(log, "post_inc", b).val++, 5)
    CHECK_EQ(b.val, 6)
    b.val = 5
    CHECK_EQ(--pw3_box_fn(log, "pre_dec", b).val, 4)
    CHECK_EQ(b.val, 4)
    b.val = 5
    CHECK_EQ(pw3_box_fn(log, "post_dec", b).val--, 5)
    CHECK_EQ(b.val, 4)
    b.val = 5
    pw3_box_fn(log, "stmt_inc", b).val++
    CHECK_EQ(b.val, 6)
    --pw3_box_fn(log, "stmt_dec", b).val
    CHECK_EQ(b.val, 5)
    CHECK_EQ(log.Join(","), "pre_inc,post_inc,pre_dec,post_dec,stmt_inc,stmt_dec")

    log.Cut()
    arr[2] = 5
    CHECK_EQ(++pw3_list(log, "ia1", arr)[pw3_val(log, "ii1", 2)], 6)
    CHECK_EQ(arr[2], 6)
    arr[2] = 5
    CHECK_EQ(pw3_list(log, "ia2", arr)[pw3_val(log, "ii2", 2)]++, 5)
    CHECK_EQ(arr[2], 6)
    arr[2] = 5
    CHECK_EQ(--pw3_list(log, "ia3", arr)[pw3_val(log, "ii3", 2)], 4)
    CHECK_EQ(arr[2], 4)
    arr[2] = 5
    CHECK_EQ(pw3_list(log, "ia4", arr)[pw3_val(log, "ii4", 2)]--, 5)
    CHECK_EQ(arr[2], 4)
    arr[2] = 5
    pw3_list(log, "ia5", arr)[pw3_val(log, "ii5", 2)]++
    CHECK_EQ(arr[2], 6)
    CHECK_EQ(log.len, 10)

    // F1 line 37: := on primitive, plain datum, and assignable holder field with overload
    var/pnum = 1
    CHECK_EQ((pnum := 7), 7)
    CHECK_EQ(pnum, 7)
    var/pnull = null
    CHECK_EQ((pnull := "ok"), "ok")
    CHECK_EQ(pnull, "ok")
    var/datum/pw3_box/plain = new
    var/plain_ref = plain
    plain_ref := 99
    CHECK_EQ(plain_ref, 99)
    CHECK_EQ(plain.val, 0)

    log.Cut()
    var/datum/pw3_assign_op/ao_orig = new(1, log)
    var/datum/pw3_box/holder = new
    holder.slot = ao_orig
    var/ao_res = (pw3_box_fn(log, "ao_hold", holder).slot := pw3_val(log, "ao_rhs", 4))
    CHECK_EQ(ao_res, 8)
    CHECK_EQ(holder.slot, 8)
    CHECK_EQ(ao_orig.val, 8)
    CHECK_EQ(log.Join(","), "ao_rhs,ao_hold,op_assign:4")

    log.Cut()
    holder.slot = ao_orig
    CHECK_EQ(0 && (pw3_box_fn(log, "ao_skip_h", holder).slot := pw3_val(log, "ao_skip_r", 4)), 0)
    CHECK_EQ(holder.slot == ao_orig, 1)
    CHECK_EQ(log.len, 0)
    del holder
    del ao_orig
    del plain
    del b

#ifdef HAS_POWER_PRAGMA
#pragma push
#pragma optimize ** off
#endif
/proc/pw3_pow_noopt(a, b)
    return a ** b
#ifdef HAS_POWER_PRAGMA
#pragma pop
#endif

/proc/pw3_const_vs_runtime_ops()
    // F1 line 40: power under both pragma states
    var/two = 2
    var/three = 3
    var/neg2 = -2
    var/half = 0.5
    var/zero = 0
    CHECK_EQ((-2) ** 3, -8)
    CHECK_EQ(neg2 ** three, -8)
    CHECK_EQ(2 ** -2, 0.25)
    CHECK_EQ(two ** neg2, 0.25)
    CHECK_EQ(4 ** 0.5, 2)
    CHECK_EQ((two + two) ** half, 2)
    CHECK_EQ(0 ** 2, 0)
    CHECK_EQ(zero ** two, 0)
    CHECK_EQ(2 ** 0, 1)
    CHECK_EQ(two ** zero, 1)
    CHECK_EQ(0 ** 0, zero ** zero)
    CHECK_EQ(pw3_pow_noopt(-2, 3), -8)
    CHECK_EQ(pw3_pow_noopt(2, -2), 0.25)
    CHECK_EQ(pw3_pow_noopt(4, 0.5), 2)
    CHECK_EQ(pw3_pow_noopt(0, 2), 0)
    CHECK_EQ(pw3_pow_noopt(2, 0), 1)
    CHECK_EQ(pw3_pow_noopt(0, 0), 0 ** 0)

    // F1 line 42: exact shift values across counts 0, 15, 16, 23, 24
    var/one = 1
    var/list/shifts = list(0, 15, 16, 23, 24)
    var/list/exp_l = list(1, 32768, 65536, 8388608, 0)
    var/list/exp_r = list(16777215, 511, 255, 1, 0)
    var/max24 = 16777215
    CHECK_EQ(1 << 0, exp_l[1])
    CHECK_EQ(1 << 15, exp_l[2])
    CHECK_EQ(1 << 16, exp_l[3])
    CHECK_EQ(1 << 23, exp_l[4])
    CHECK_EQ(1 << 24, exp_l[5])
    CHECK_EQ(16777215 >> 0, exp_r[1])
    CHECK_EQ(16777215 >> 15, exp_r[2])
    CHECK_EQ(16777215 >> 16, exp_r[3])
    CHECK_EQ(16777215 >> 23, exp_r[4])
    CHECK_EQ(16777215 >> 24, exp_r[5])
    for(var/i = 1 to shifts.len)
        CHECK_EQ(one << shifts[i], exp_l[i])
        CHECK_EQ(max24 >> shifts[i], exp_r[i])
    var/hi24 = 16777208
    CHECK_EQ(16777215 << 1, max24 << 1)
    CHECK_EQ(16777208 << 1, 16777200)
    CHECK_EQ(hi24 << 1, 16777200)

#if DM_BUILD >= 1648
    // F1 line 45: ordering
    var/a3 = 3
    var/a5 = 5
    CHECK_EQ(3 <=> 5, -1)
    CHECK_EQ(a3 <=> a5, -1)
    CHECK_EQ(5 <=> 3, 1)
    CHECK_EQ(a5 <=> a3, 1)
    CHECK_EQ(3 <=> 3, 0)
    CHECK_EQ(a3 <=> a3, 0)
    var/s_lo = "B"
    var/s_hi = "a"
    CHECK_EQ("B" <=> "a", -1)
    CHECK_EQ(s_lo <=> s_hi, -1)
    CHECK_EQ("a" <=> "B", 1)
    CHECK_EQ(s_hi <=> s_lo, 1)
    CHECK_EQ("a" <=> "a", 0)
    CHECK_EQ(s_hi <=> s_hi, 0)
    var/nnull = null
    CHECK_EQ(null <=> null, 0)
    CHECK_EQ(nnull <=> nnull, 0)
#endif

    // F1 line 48: integer & fractional range membership, reversed limits admit none
    var/flo = 1.5
    var/fhi = 2.5
    var/fx1 = 1.5
    var/fx2 = 2
    var/fx3 = 2.5
    var/fx_lo = 1
    var/fx_hi = 3
    CHECK_EQ(1.5 in 1.5 to 2.5, 1)
    CHECK_EQ(fx1 in flo to fhi, 1)
    CHECK_EQ(2 in 1.5 to 2.5, 1)
    CHECK_EQ(fx2 in flo to fhi, 1)
    CHECK_EQ(2.5 in 1.5 to 2.5, 1)
    CHECK_EQ(fx3 in flo to fhi, 1)
    CHECK_EQ(1 in 1.5 to 2.5, 0)
    CHECK_EQ(fx_lo in flo to fhi, 0)
    CHECK_EQ(3 in 1.5 to 2.5, 0)
    CHECK_EQ(fx_hi in flo to fhi, 0)
    CHECK_EQ(2 in 2.5 to 1.5, 0)
    CHECK_EQ(fx2 in fhi to flo, 0)

#if DM_VERSION != 516 || DM_BUILD != 1670
    var/pinf = 1.#INF
    var/ninf = -1.#INF
    CHECK_EQ(!pinf, 0)
    CHECK_EQ(!!pinf, 1)
    CHECK_EQ(!ninf, 0)
    CHECK_EQ(pinf in 1 to 10, 0)
    CHECK_EQ(ninf in 1 to 10, 0)
#if DM_BUILD >= 1648
    CHECK_EQ(ninf <=> 0, -1)
    CHECK_EQ(0 <=> pinf, -1)
    CHECK_EQ(ninf <=> pinf, -1)
    CHECK_EQ(pinf <=> ninf, 1)
    CHECK_EQ(pinf <=> pinf, 0)
#endif
#endif

    var/list/log = list()
    CHECK_EQ(pw3_val(log, "in_x", 4) in pw3_val(log, "in_lo", 2) to pw3_val(log, "in_hi", 5), 1)
    CHECK_EQ(log.len, 3)
    CHECK_EQ(log.Join(","), "in_lo,in_hi,in_x")

    log.Cut()
    var/list/hay = list("a", "b")
    CHECK_EQ(pw3_val(log, "in_k", "b") in pw3_list(log, "in_l", hay), 1)
    CHECK_EQ(log.len, 2)
    CHECK_EQ(log.Join(","), "in_l,in_k")

var/list/pw3_flow_events

/proc/pw3_flow_start()
    pw3_flow_events += "f_s"
    return 1

/proc/pw3_flow_end()
    pw3_flow_events += "f_e"
    return 5

/proc/pw3_flow_step()
    pw3_flow_events += "f_st"
    return 2

#if DM_BUILD >= 1648
#pragma push
#pragma syntax C switch
/proc/pw3_c_switch(list/log, x)
    var/out = ""
    switch(pw3_val(log, "c_tgt", x))
        case 1:
            out += "1"
        case 2:
            out += "2"
            break
        default:
            out += "d"
    return out
#pragma pop
#endif

/proc/pw3_branch_and_switch_counts()
    // F1 line 52: 1..5, continue at 2, break before adding 5 -> 1+3+4 = 8; skipped branch never writes
    var/t = 1
    var/f = 0
    var/c_acc = 0
    var/r_acc = 0
    var/c_skip_wrote = 0
    var/r_skip_wrote = 0
    for(var/i = 1 to 5)
        if(1)
            if(i == 2)
                continue
            if(i == 5)
                break
            var/loc_v = i
            c_acc += loc_v
        else
            c_skip_wrote = 1
    for(var/i = 1 to 5)
        if(t)
            if(i == 2)
                continue
            if(i == 5)
                break
            var/loc_v = i
            r_acc += loc_v
        else
            r_skip_wrote = 1
    CHECK_EQ(c_acc, 8)
    CHECK_EQ(r_acc, 8)
    CHECK_EQ(c_skip_wrote, 0)
    CHECK_EQ(r_skip_wrote, 0)

    var/skip_c = 0
    var/skip_r = 0
    if(0)
        skip_c = 99
    else
        skip_c = 7
    if(f)
        skip_r = 99
    else
        skip_r = 7
    CHECK_EQ(skip_c, skip_r)

    var/list/log = list()
    var/sw_res = ""
    switch(pw3_val(log, "tgt", 2))
        if(1)
            sw_res = pw3_val(log, "b1", "one")
        if(2)
            sw_res = pw3_val(log, "b2", "two")
        if(3 to 4)
            sw_res = pw3_val(log, "b3", "hi")
    CHECK_EQ(sw_res, "two")
    CHECK_EQ(log.Join(","), "tgt,b2")

#if DM_BUILD >= 1648
    log.Cut()
    CHECK_EQ(pw3_c_switch(log, 1), "12")
    CHECK_EQ(log.Join(","), "c_tgt")
#endif

    // F1 line 58: local step capture + marked pw3_flow_step() loop + outer labeled continue/break
    pw3_flow_events = list()
    var/list/nums = list()
    var/st = 2
    for(var/n = pw3_flow_start() to pw3_flow_end() step st)
        nums += n
        st = 10
    CHECK_EQ(nums.Join(","), "1,3,5")
    CHECK_EQ(pw3_flow_events.Join(","), "f_s,f_e")

    pw3_flow_events = list()
    var/list/nums2 = list()
    var/list/tails2 = list()
#if DM_BUILD < 1690 || DM_BUILD >= 1692
    outer_step:
        for(var/n = pw3_flow_start() to pw3_flow_end() step (pw3_flow_step()))
            nums2 += n
            var/inner_done = 0
            do
                if(n == 3)
                    continue outer_step
                if(n == 5)
                    break outer_step
                inner_done = 1
            while(0)
            if(inner_done)
                tails2 += n
    CHECK_EQ(nums2.Join(","), "1,3,5")
    CHECK_EQ(tails2.Join(","), "1")
    CHECK_EQ(pw3_flow_events.Join(","), "f_s,f_e,f_st")
#else
    for(var/n = pw3_flow_start() to pw3_flow_end() step (pw3_flow_step()))
        nums2 += n
    CHECK_EQ(nums2.Join(","), "1,3,5")
    CHECK_EQ(pw3_flow_events.Join(","), "f_s,f_e,f_st")
#endif
    pw3_flow_events = null

    // F1 line 61: labeled exits from inner do loop via switch and caught throw + while vs do-while
#if DM_BUILD < 1690 || DM_BUILD >= 1692
    var/list/sw_seen = list()
    var/list/sw_tail = list()
    outer_sw:
        for(var/i = 1 to 4)
            sw_seen += i
            do
                switch(i)
                    if(2)
                        continue outer_sw
                    if(3)
                        break outer_sw
            while(0)
            sw_tail += i
    CHECK_EQ(sw_seen.Join(","), "1,2,3")
    CHECK_EQ(sw_tail.Join(","), "1")

#if DM_BUILD >= 1644
    var/list/tr_seen = list()
    var/list/tr_tail = list()
    outer_try:
        for(var/i = 1 to 4)
            tr_seen += i
            do
                try
                    if(i == 2)
                        throw "skip_loop"
                    if(i == 3)
                        break outer_try
                catch(var/e)
                    continue outer_try
            while(0)
            tr_tail += i
    CHECK_EQ(tr_seen.Join(","), "1,2,3")
    CHECK_EQ(tr_tail.Join(","), "1")
#endif
#endif

    log.Cut()
    var/w_iters = 0
    while(pw3_val(log, "w_cond", 0))
        w_iters++
    var/d_iters = 0
    do
        d_iters++
        log += "d_body"
    while(pw3_val(log, "d_cond", 0))
    CHECK_EQ(w_iters, 0)
    CHECK_EQ(d_iters, 1)
    CHECK_EQ(log.Join(","), "w_cond,d_body,d_cond")

    // F1 line 63: single-element list + guarded weighted pick (no empty pick)
    CHECK_EQ(pick(list("only")), "only")
#if DM_BUILD >= 1689
    log.Cut()
    CHECK_EQ(pick(1; pw3_val(log, "p_win", "A"), 0; pw3_val(log, "p_zero", "B")), "A")
    CHECK_EQ(log.Join(","), "p_win")
#endif

#if DM_BUILD >= 1648
/datum/pw3_base
    var/code = 0

    New(v = 0)
        code = v

/datum/pw3_base/pw3_sub

var/pw3_astype_hits = 0

/proc/pw3_astype_bump(v)
    pw3_astype_hits++
    return v

/proc/pw3_astype_eval_once()
    var/datum/pw3_base/b = new(11)
    var/datum/pw3_base/pw3_sub/s = new(22)
    pw3_astype_hits = 0
    CHECK_EQ(astype(pw3_astype_bump(b), /datum/pw3_base), b)
    CHECK_EQ(pw3_astype_hits, 1)
    CHECK_EQ(astype(pw3_astype_bump(s), /datum/pw3_base), s)
    CHECK_EQ(pw3_astype_hits, 2)
    CHECK_EQ(astype(pw3_astype_bump(b), /datum/pw3_base/pw3_sub), null)
    CHECK_EQ(pw3_astype_hits, 3)
    CHECK_EQ(astype(pw3_astype_bump(null), /datum/pw3_base), null)
    CHECK_EQ(pw3_astype_hits, 4)
    CHECK_EQ(astype(pw3_astype_bump(42), /datum/pw3_base), null)
    CHECK_EQ(pw3_astype_hits, 5)
    CHECK_EQ(astype(pw3_astype_bump("txt"), /datum/pw3_base), null)
    CHECK_EQ(pw3_astype_hits, 6)
    del s
    del b
#endif

// --- Family 2: Lists and associative lists ---

/datum/pw3_item
    var/label = "item"

/proc/pw3_lists_aliasing_ops_and_copy()
    var/list/sub = list("inner")
    var/list/a = list("k1" = 10, "k2" = sub)
    var/list/alias = a
    var/list/copied = a.Copy()

    a["k1"] = 20
    a += "k3"
    CHECK_EQ(alias["k1"], 20)
    CHECK_EQ("k3" in alias, 1)
    CHECK_EQ(copied["k1"], 10)
    CHECK_EQ("k3" in copied, 0)

    copied["k1"] = 99
    CHECK_EQ(a["k1"], 20)
    copied["k2"][1] = "shared_mut"
    CHECK_EQ(a["k2"][1], "shared_mut")
    CHECK_EQ(sub[1], "shared_mut")

    var/list/s1 = list("a", "b")
    var/list/s1_alias = s1
    var/list/s2 = list("b", "c")
    var/list/added = s1 + s2
    var/list/subbed = s1 - s2
    var/list/unioned = s1 | s2
    var/list/inter = s1 & s2
    added += "z"
    subbed += "z"
    unioned += "z"
    inter += "z"
    CHECK_EQ(s1.Join(","), "a,b")
    CHECK_EQ(s2.Join(","), "b,c")

    s1 |= s2
    CHECK_EQ(s1_alias.Join(","), "a,b,c")
    s1 &= list("b", "c")
    CHECK_EQ(s1_alias.Join(","), "b,c")
    s1 -= "b"
    CHECK_EQ(s1_alias.Join(","), "c")

    var/list/nest = list(1, 2)
    var/list/by_add_nested = list()
    by_add_nested.Add(list(nest))
    by_add_nested.Add(null, 0)
    CHECK_EQ(by_add_nested.len, 3)
    CHECK_EQ(islist(by_add_nested[1]), 1)
    CHECK_EQ(by_add_nested[1] == nest, 1)
    CHECK_EQ(isnull(by_add_nested[2]), 1)
    CHECK_EQ(by_add_nested[3], 0)
    nest[1] = 42
    CHECK_EQ(by_add_nested[1][1], 42)

    var/list/by_add_flat = list()
    by_add_flat.Add(nest)
    CHECK_EQ(by_add_flat.len, 2)
    CHECK_EQ(by_add_flat[1], 42)
    CHECK_EQ(by_add_flat[2], 2)

    var/list/by_plus = list()
    by_plus += nest
    CHECK_EQ(by_plus.len, 2)
    CHECK_EQ(by_plus[1], 42)
    CHECK_EQ(by_plus[2], 2)

/proc/pw3_lists_assoc_mutations_and_order()
    var/list/L = list("a" = 1, "b" = 2, "c" = 3, "d" = 4)
    var/list/alias = L
    var/list/seen_cut = list()
    for(var/k in L)
        seen_cut += k
        if(k == "a")
            L.Cut(2, 4)
    CHECK_EQ(seen_cut.Join(","), "a,b,c,d")
    CHECK_EQ(alias.Join(","), "a,d")
    CHECK_EQ(alias["a"], 1)
    CHECK_EQ(alias["b"], null)
    CHECK_EQ(alias["d"], 4)

    // F2 line 13: Splice [2,3) in [a,b,c] with [a,1,"1"] compared to Cut + Insert
    var/list/sp = list("a" = 10, "b" = 20, "c" = 30)
    sp.Splice(2, 3, "a", 1, "1")
    CHECK_EQ(sp.len, 5)
    CHECK_EQ(sp[1], "a")
    CHECK_EQ(sp[2], "a")
    CHECK_EQ(sp[3], 1)
    CHECK_EQ(sp[4], "1")
    CHECK_EQ(sp[5], "c")
    CHECK_EQ("b" in sp, 0)
    CHECK_EQ(sp["c"], 30)
    var/list/ci = list("a" = 10, "b" = 20, "c" = 30)
    ci.Cut(2, 3)
    ci.Insert(2, "a", 1, "1")
    CHECK_EQ(ci.len, 5)
    CHECK_EQ(ci[1], "a")
    CHECK_EQ(ci[2], "a")
    CHECK_EQ(ci[3], 1)
    CHECK_EQ(ci[4], "1")
    CHECK_EQ(ci[5], "c")
    CHECK_EQ("b" in ci, 0)
    CHECK_EQ(ci["c"], 30)

    // F2 line 16: reset list for head, middle, tail (0 and len+1) insertions
    var/list/ins_h = list("first" = 1, "last" = 2)
    CHECK_EQ(ins_h.Insert(1, "head"), 2)
    CHECK_EQ(ins_h.Join(","), "head,first,last")
    CHECK_EQ(ins_h["first"], 1)
    CHECK_EQ(ins_h["last"], 2)

    var/list/ins_m = list("first" = 1, "last" = 2)
    CHECK_EQ(ins_m.Insert(2, "mid"), 3)
    CHECK_EQ(ins_m.Join(","), "first,mid,last")
    CHECK_EQ(ins_m["first"], 1)
    CHECK_EQ(ins_m["last"], 2)

    var/list/ins_t0 = list("first" = 1, "last" = 2)
    CHECK_EQ(ins_t0.Insert(0, "tail"), 4)
    CHECK_EQ(ins_t0.Join(","), "first,last,tail")
    CHECK_EQ(ins_t0["first"], 1)
    CHECK_EQ(ins_t0["last"], 2)

    var/list/ins_te = list("first" = 1, "last" = 2)
    CHECK_EQ(ins_te.Insert(3, "tail"), 4)
    CHECK_EQ(ins_te.Join(","), "first,last,tail")
    CHECK_EQ(ins_te["first"], 1)
    CHECK_EQ(ins_te["last"], 2)

    // F2 line 22: unique control + duplicate Remove vs RemoveAll (no surviving dup value claim)
    var/list/uniq = list("k" = 10, "other" = 20)
    CHECK_EQ(uniq.Remove("k"), 1)
    CHECK_EQ(uniq.len, 1)
    CHECK_EQ(uniq[1], "other")
    CHECK_EQ(uniq["other"], 20)
    var/list/dup = list("k" = 10, "other" = 20)
    dup.Add("k")
    CHECK_EQ(dup.len, 3)
    CHECK_EQ(dup.Remove("k"), 1)
    CHECK_EQ(dup.len, 2)
    CHECK_EQ(dup[1], "k")
    CHECK_EQ(dup[2], "other")
    CHECK_EQ(dup["other"], 20)
    var/list/dup2 = list("k" = 10, "other" = 20)
    dup2.Add("k")
    CHECK_EQ(dup2.RemoveAll("k"), 2)
    CHECK_EQ(dup2.len, 1)
    CHECK_EQ(dup2["other"], 20)

    // F2 line 25: mixed [1, "1", d, null, v] -> Swap(1,3), Cut(2,3), Splice sentinel before v
    var/datum/pw3_item/d = new
    var/datum/pw3_item/d_other = new
#if DM_BUILD >= 1648
    var/vector/kv = vector(3, 4)
    var/list/mixed = list(1, "1", d, null, kv)
    CHECK_EQ(mixed.Find(1), 1)
    CHECK_EQ(mixed.Find("1"), 2)
    CHECK_EQ(mixed.Find(d), 3)
    CHECK_EQ(mixed.Find(null), 4)
    CHECK_EQ(mixed.Find(kv), 5)
    mixed.Swap(1, 3)
    mixed.Cut(2, 3)
    mixed.Splice(4, 4, "sent")
    CHECK_EQ(mixed.Find(d), 1)
    CHECK_EQ(mixed.Find(1), 2)
    CHECK_EQ(mixed.Find(null), 3)
    CHECK_EQ(mixed.Find("sent"), 4)
    CHECK_EQ(mixed.Find(kv), 5)
    CHECK_EQ(mixed.Find("1"), 0)
    CHECK_EQ(mixed.Find(d_other), 0)
#else
    var/list/mixed = list(1, "1", d, null)
    CHECK_EQ(mixed.Find(1), 1)
    CHECK_EQ(mixed.Find("1"), 2)
    CHECK_EQ(mixed.Find(d), 3)
    CHECK_EQ(mixed.Find(null), 4)
    mixed.Swap(1, 3)
    mixed.Cut(2, 3)
    mixed.Splice(4, 4, "sent")
    CHECK_EQ(mixed.Find(d), 1)
    CHECK_EQ(mixed.Find(1), 2)
    CHECK_EQ(mixed.Find(null), 3)
    CHECK_EQ(mixed.Find("sent"), 4)
    CHECK_EQ(mixed.Find("1"), 0)
    CHECK_EQ(mixed.Find(d_other), 0)
#endif

    var/list/sw = list("p" = 11, "q" = 22, "r" = 33)
    var/list/sw_alias = sw
    sw.Swap(1, 3)
    CHECK_EQ(sw_alias.Join("-"), "r-q-p")
    CHECK_EQ(sw_alias.Join("-", 1, 3), "r-q")
    CHECK_EQ(sw_alias["p"], 11)
    CHECK_EQ(sw_alias["r"], 33)
#if DM_BUILD >= 1648
    var/pairs = ""
    for(var/sk, sv in sw_alias)
        pairs += "[sk]=[sv];"
    CHECK_EQ(pairs, "r=33;q=22;p=11;")
#endif
    del d_other
    del d

/proc/pw3_lists_iteration_mutation_modes()
    // F2 line 43: fresh fixtures for delete, add, overwrite, clear across plain list, pair list, pair alist
    var/list/p_del = list("a" = 1, "b" = 2, "c" = 3)
    var/list/seen = list()
    for(var/k in p_del)
        seen += "[k]:[p_del[k]]"
        if(k == "a")
            p_del -= "c"
    CHECK_EQ(seen.Join(","), "a:1,b:2,c:")
    CHECK_EQ("c" in p_del, 0)

    var/list/p_add = list("a" = 1, "b" = 2)
    seen.Cut()
    for(var/k in p_add)
        seen += k
        if(k == "a")
            p_add["d"] = 4
    CHECK_EQ(seen.Join(","), "a,b")
    CHECK_EQ(p_add["d"], 4)

    var/list/p_ow = list("a" = 1, "b" = 2)
    seen.Cut()
    for(var/k in p_ow)
        seen += "[k]:[p_ow[k]]"
        if(k == "a")
            p_ow["b"] = 20
    CHECK_EQ(seen.Join(","), "a:1,b:20")

    var/list/p_clr = list("a" = 1, "b" = 2, "c" = 3)
    seen.Cut()
    for(var/k in p_clr)
        seen += k
        if(k == "a")
            p_clr.Cut()
    CHECK_EQ(seen.Join(","), "a,b,c")
    CHECK_EQ(p_clr.len, 0)

#if DM_BUILD >= 1648
    var/list/pair_l = list("a" = 1, "b" = 2, "c" = 3)
    var/list/pair_seen = list()
    for(var/k, v in pair_l)
        pair_seen += "[k]:[v]"
        if(k == "a")
            pair_l["b"] = 20
            pair_l -= "c"
            pair_l["d"] = 4
    CHECK_EQ(pair_seen.Join(","), "a:1,b:2,c:3")
    CHECK_EQ(pair_l["b"], 20)
    CHECK_EQ("c" in pair_l, 0)
    CHECK_EQ(pair_l["d"], 4)

    var/list/pair_clr = list("a" = 1, "b" = 2, "c" = 3)
    pair_seen.Cut()
    for(var/k, v in pair_clr)
        pair_seen += "[k]:[v]"
        if(k == "a")
            pair_clr.Cut()
    CHECK_EQ(pair_seen.Join(","), "a:1,b:2,c:3")
    CHECK_EQ(pair_clr.len, 0)

    var/alist/al_del = alist("a" = 1, "b" = 2, "c" = 3)
    var/al_sum = 0
    var/al_cnt = 0
    for(var/ak, av in al_del)
        al_sum += av
        al_cnt++
        if(al_cnt == 1)
            al_del -= "c"
    CHECK_EQ(al_cnt, 3)
    CHECK_EQ(al_sum, 6)
    CHECK_EQ("c" in al_del, 0)

    var/alist/al_add = alist("a" = 1, "b" = 2, "c" = 3)
    al_sum = 0
    al_cnt = 0
    for(var/ak, av in al_add)
        al_sum += av
        al_cnt++
        if(al_cnt == 1)
            al_add["d"] = 40
    CHECK_EQ(al_cnt, 3)
    CHECK_EQ(al_sum, 6)
    CHECK_EQ(al_add["d"], 40)

    var/alist/al_ow = alist("a" = 1, "b" = 2, "c" = 3)
    al_sum = 0
    al_cnt = 0
    for(var/ak, av in al_ow)
        al_sum += av
        al_cnt++
        if(al_cnt == 1)
            al_ow["b"] = 20
    CHECK_EQ(al_cnt, 3)
    CHECK_EQ(al_sum, 6)
    CHECK_EQ(al_ow["b"], 20)
#endif
#if DM_BUILD >= 1659
    var/alist/al_clr = alist("a" = 1, "b" = 2, "c" = 3)
    var/clr_sum = 0
    var/clr_cnt = 0
    for(var/ck, cv in al_clr)
        clr_sum += cv
        clr_cnt++
        if(clr_cnt == 1)
            al_clr.Cut()
    CHECK_EQ(clr_cnt, 3)
    CHECK_EQ(clr_sum, 6)
    CHECK_EQ(length(al_clr), 0)
#endif

/proc/pw3_lists_values_aliasing_and_params_edges()
#if DM_BUILD >= 1648
    // F2 line 46: exclusive & inclusive cuts on list and alist + nonnumber/NaN discard + mixed dot
    var/list/base = list("a" = 1, "b" = 5, "c" = 10)
    var/list/alias = base
    var/list/copy = base.Copy()
    CHECK_EQ(values_cut_under(base, 5), 1)
    CHECK_EQ(alias.len, 2)
    CHECK_EQ("a" in alias, 0)
    CHECK_EQ(copy.len, 3)
    CHECK_EQ(copy["a"], 1)

    CHECK_EQ(values_cut_over(base, 5), 1)
    CHECK_EQ(alias.len, 1)
    CHECK_EQ(alias["b"], 5)
    CHECK_EQ(copy["c"], 10)

    var/list/inc_u = list("a" = 1, "b" = 5, "c" = 10, "txt" = "no")
    CHECK_EQ(values_cut_under(inc_u, 5, 1), 3)
    CHECK_EQ(inc_u.len, 1)
    CHECK_EQ(inc_u["c"], 10)
    var/list/inc_o = list("a" = 1, "b" = 5, "c" = 10, "txt" = "no")
    CHECK_EQ(values_cut_over(inc_o, 5, 1), 3)
    CHECK_EQ(inc_o.len, 1)
    CHECK_EQ(inc_o["a"], 1)

    var/alist/al_t = alist("a" = 1, "b" = 5, "c" = 10)
    var/alist/al_alias = al_t
    CHECK_EQ(values_cut_under(al_t, 5), 1)
    CHECK_EQ(length(al_alias), 2)
    CHECK_EQ("a" in al_alias, 0)
    CHECK_EQ(values_cut_over(al_t, 5), 1)
    CHECK_EQ(length(al_alias), 1)
    CHECK_EQ(al_alias["b"], 5)
    CHECK_EQ("c" in al_alias, 0)

    var/list/dot_l = list("b" = 2, "c" = 3)
    var/alist/dot_a = alist("b" = 4, "c" = 5)
    CHECK_EQ(values_dot(dot_l, dot_a), 23)
    CHECK_EQ(values_dot(dot_a, dot_l), 23)
#endif

    // F2 line 48: empty, special payloads, null key presence, multiset repeated keys (no order assumption)
    CHECK_EQ(list2params(list()), "")
    CHECK_EQ(params2list("").len, 0)

    var/list/special = list("empty" = "", "nullv" = null, "amp" = "a&b;c=d%20")
    var/enc = list2params(special)
    var/list/dec = params2list(enc)
    CHECK_EQ("empty" in dec, 1)
    CHECK_EQ(dec["empty"], "")
    CHECK_EQ(dec["amp"], "a&b;c=d%20")
    CHECK_EQ("nullv" in dec, 1)

    var/composed = list2params(list("tag" = "one")) + "&" + list2params(list("tag" = "two")) + ";" + list2params(list("tag" = "three"))
    var/list/dups = params2list(composed)
    CHECK_EQ(islist(dups["tag"]), 1)
    CHECK_EQ(length(dups["tag"]), 3)
    CHECK_EQ("one" in dups["tag"], 1)
    CHECK_EQ("two" in dups["tag"], 1)
    CHECK_EQ("three" in dups["tag"], 1)

#if DM_BUILD >= 1659
/proc/pw3_alist_copy_mixed_independence()
    var/datum/pw3_item/d = new
    var/vector/v = vector(2, 3)
    var/list/sub = list("orig")
    var/alist/a = alist(0 = "z", "0" = "sz", 1.5 = "f")
    a[null] = "nk"
    a[v] = "vk"
    a[d] = "dk"
    a["sub"] = sub

    var/alist/c = a.Copy()
    CHECK_EQ(length(c), 7)
    CHECK_EQ(c[0], "z")
    CHECK_EQ(c["0"], "sz")
    CHECK_EQ(c[1.5], "f")
    CHECK_EQ(c[null], "nk")
    CHECK_EQ(c[v], "vk")
    CHECK_EQ(c[d], "dk")

    c[0] = "changed_z"
    c[v] = "changed_v"
    c -= d
    c["added"] = 99
    CHECK_EQ(a[0], "z")
    CHECK_EQ(a[v], "vk")
    CHECK_EQ(a[d], "dk")
    CHECK_EQ("added" in a, 0)

    c["sub"][1] = "shared_edit"
    CHECK_EQ(a["sub"][1], "shared_edit")
    del d
#endif

// --- Family 5: Lifetime and persistence ---

/datum/pw3_thrower
    var/hits = 0

    proc/fail_with(datum/target, list/box)
        hits++
        var/datum/held = target
        var/list/tmp_list = list(held)
        if(box && tmp_list.len)
            throw "nested_boom"

    proc/crash_with(datum/target)
        hits++
        var/datum/held = target
        if(held)
            CRASH("nested_crash")

/datum/pw3_del_cycle
    var/datum/pw3_del_cycle/peer
    var/list/log

    Del()
        var/caught
        try
            throw "del_sentinel"
        catch(var/e)
            caught = e
        if(log)
            log += "del:[caught]"
        if(peer)
            var/datum/pw3_del_cycle/p = peer
            peer = null
            if(p.peer == src)
                p.peer = null
        ..()

/proc/pw3_list_sym(datum/target, use_cut)
    var/list/bag = list()
    bag += target
    if(use_cut)
        bag.Cut()
    else
        bag -= target
    return bag.len

/proc/pw3_outer_unwind(datum/pw3_thrower/t, datum/target, use_crash)
    var/datum/local_ref = target
    var/list/args_box = list(local_ref)
    for(var/item in args_box)
        if(use_crash)
            t.crash_with(item)
        else
            t.fail_with(item, args_box)

#if DM_BUILD >= 1690
/proc/pw3_arglist_unwind(datum/pw3_thrower/t, datum/target)
    var/list/packed = list(target)
    call(t, /datum/pw3_thrower/proc/crash_with)(arglist(packed))
#endif

/proc/pw3_lifetime_exceptions_refcount_unwind()
    var/datum/pw3_thrower/t = new
    var/datum/target = new
    var/t_before = refcount(t)
    var/x_before = refcount(target)

    var/caught1
    var/c1_cnt = 0
    try
        pw3_outer_unwind(t, target, 0)
    catch(var/e1)
        c1_cnt++
        caught1 = e1
    CHECK_EQ(c1_cnt, 1)
    CHECK_EQ(caught1, "nested_boom")
    CHECK_EQ(refcount(t) - t_before, 0)
    CHECK_EQ(refcount(target) - x_before, 0)

    var/caught2 = 0
    var/c2_cnt = 0
    try
        pw3_outer_unwind(t, target, 1)
    catch(var/exception/e2)
        c2_cnt++
        caught2 = (trimtext(e2.name) == "nested_crash")
    CHECK_EQ(c2_cnt, 1)
    CHECK_EQ(caught2, 1)
    CHECK_EQ(refcount(t) - t_before, 0)
    CHECK_EQ(refcount(target) - x_before, 0)

    // F5 line 10: invalid target lookup with body counter 0 and released argument
    t.hits = 0
    var/caught_inv = 0
    try
        call(null, "pw3_missing_proc")(target)
    catch(var/exception/e_inv)
        caught_inv = !!length(e_inv.name)
    CHECK_EQ(caught_inv, 1)
    CHECK_EQ(t.hits, 0)
    CHECK_EQ(refcount(target) - x_before, 0)

#if DM_BUILD >= 1690
    var/caught_arg = 0
    var/ca_cnt = 0
    try
        pw3_arglist_unwind(t, target)
    catch(var/exception/e_arg)
        ca_cnt++
        caught_arg = (trimtext(e_arg.name) == "nested_crash")
    CHECK_EQ(ca_cnt, 1)
    CHECK_EQ(caught_arg, 1)
    CHECK_EQ(refcount(t) - t_before, 0)
    CHECK_EQ(refcount(target) - x_before, 0)
#endif

    CHECK_EQ(pw3_list_sym(target, 0), 0)
    CHECK_EQ(refcount(target) - x_before, 0)
    CHECK_EQ(pw3_list_sym(target, 1), 0)
    CHECK_EQ(refcount(target) - x_before, 0)

#if DM_BUILD >= 1648
    var/alist/ref_al = alist("seed" = 0)
    ref_al["held"] = target
    CHECK_EQ(refcount(target) - x_before, 1)
    ref_al -= "held"
    CHECK_EQ(refcount(target) - x_before, 0)
    ref_al = null
#endif

    var/savefile/sf = new
    sf["item"] << target
    var/datum/restored
    sf["item"] >> restored
    CHECK_EQ(restored == target, 0)
    CHECK_EQ(refcount(target) - x_before, 0)
    restored = null

    // F5 line 13: two-way cycle with caught sentinel inside Del(), detach both edges, call parent last
    var/list/dlog = list()
    var/datum/pw3_del_cycle/dt1 = new
    var/datum/pw3_del_cycle/dt2 = new
    dt2.log = dlog
    dt2.log = null
    var/dt2_before = refcount(dt2)
    dt1.log = dlog
    dt1.peer = dt2
    dt2.peer = dt1
    CHECK_EQ(refcount(dt2) - dt2_before, 1)
    del dt1
    CHECK_EQ(dlog.Join(","), "del:del_sentinel")
    CHECK_EQ(isnull(dt2.peer), 1)
    CHECK_EQ(refcount(dt2) - dt2_before, 0)
    del dt2
    del t
    del target

/datum/pw3_hook_rec
    var/title = "init_title"
    var/note = "init_note"
    var/count = 7
    var/list/tags = list("default_tag")
    var/tmp/scratch = "tmp_init"
    var/const/fixed = 9
    var/static/shared = 3
    var/tmp/hook_writes = 0
    var/tmp/hook_reads = 0
    var/tmp/had_extra = 0

    Write(savefile/f)
        hook_writes++
        ..()
        f["extra_null"] << null
        f["extra_empty"] << ""

    Read(savefile/f)
        hook_reads++
        ..()
        had_extra = ("extra_null" in f.dir) + ("extra_empty" in f.dir)

/proc/pw3_savefile_hooks_null_and_missing_keys()
    // F5 lines 21 & 22: issaved, custom hook counts, text/num/list defaults vs explicit null
    var/datum/pw3_hook_rec/s = new
    s.title = null
    s.count = null
    s.tags = null
    s.scratch = "changed_tmp"
    var/datum/pw3_hook_rec/s_def = new
    CHECK_EQ(issaved(s.title), 1)
    CHECK_EQ(issaved(s.scratch), 0)
    CHECK_EQ(issaved(s.vars["fixed"]), 0)
    CHECK_EQ(issaved(s.shared), 0)

    var/savefile/f = new
    f["rec"] << s
    f["def"] << s_def
    CHECK_EQ(s.hook_writes, 1)
    CHECK_EQ(s_def.hook_writes, 1)
    var/datum/pw3_hook_rec/r
    var/datum/pw3_hook_rec/r_def
    f["rec"] >> r
    f["def"] >> r_def
    CHECK_EQ(r.hook_reads, 1)
    CHECK_EQ(r.had_extra, 2)
    CHECK_EQ(isnull(r.title), 1)
    CHECK_EQ(isnull(r.count), 1)
    CHECK_EQ(isnull(r.tags), 1)
    CHECK_EQ(r.note, "init_note")
    CHECK_EQ(r.scratch, "tmp_init")
    CHECK_EQ(r_def.title, "init_title")
    CHECK_EQ(r_def.count, 7)
    CHECK_EQ(islist(r_def.tags), 1)
    CHECK_EQ(r_def.tags.len, 1)
    CHECK_EQ(r_def.tags[1], "default_tag")

    var/exported = f.ExportText("/")
    var/savefile/f_txt = new
    f_txt.ImportText("/", exported)
    var/datum/pw3_hook_rec/rt
    var/datum/pw3_hook_rec/rt_def
    f_txt["rec"] >> rt
    f_txt["def"] >> rt_def
    CHECK_EQ(isnull(rt.title), 1)
    CHECK_EQ(isnull(rt.count), 1)
    CHECK_EQ(isnull(rt.tags), 1)
    CHECK_EQ(rt_def.title, "init_title")
    CHECK_EQ(rt_def.count, 7)
    CHECK_EQ(islist(rt_def.tags), 1)
    CHECK_EQ(rt_def.tags[1], "default_tag")

    var/savefile/k = new
    k["explicit_null"] << null
    k["empty_str"] << ""
    k["zero_num"] << 0
    k["empty_list"] << list()

    CHECK_EQ("missing_key" in k.dir, 0)
    CHECK_EQ("explicit_null" in k.dir, 1)
    CHECK_EQ("empty_str" in k.dir, 1)
    CHECK_EQ("zero_num" in k.dir, 1)
    CHECK_EQ("empty_list" in k.dir, 1)

    var/v_missing = "sentinel"
    var/v_null = "sentinel"
    var/v_str
    var/v_zero
    var/list/v_list
    k["missing_key"] >> v_missing
    k["explicit_null"] >> v_null
    k["empty_str"] >> v_str
    k["zero_num"] >> v_zero
    k["empty_list"] >> v_list

    CHECK_EQ(isnull(v_missing), 1)
    CHECK_EQ(isnull(v_null), 1)
    CHECK_EQ(v_str, "")
    CHECK_EQ(istext(v_str), 1)
    CHECK_EQ(v_zero, 0)
    CHECK_EQ(isnum(v_zero), 1)
    CHECK_EQ(islist(v_list), 1)
    CHECK_EQ(v_list.len, 0)

/proc/pw3_json_missing_vs_null()
    var/list/decoded = json_decode("{\"present\":null,\"num\":0,\"empty\":\"\"}")
    CHECK_EQ(islist(decoded), 1)
    CHECK_EQ("present" in decoded, 1)
    CHECK_EQ(isnull(decoded["present"]), 1)
    CHECK_EQ("absent" in decoded, 0)
    CHECK_EQ(isnull(decoded["absent"]), 1)
    CHECK_EQ(decoded["num"], 0)
    CHECK_EQ(decoded["empty"], "")

    var/encoded = json_encode(decoded)
    var/list/roundtrip = json_decode(encoded)
    CHECK_EQ("present" in roundtrip, 1)
    CHECK_EQ(isnull(roundtrip["present"]), 1)
    CHECK_EQ("absent" in roundtrip, 0)
    CHECK_EQ(roundtrip["num"], 0)
    CHECK_EQ(roundtrip["empty"], "")

// --- Family 6: Spatial and appearance state ---

/proc/pw3_color_alpha_matrix_clip_write()
    var/obj/a = new
    a.color = list(1,0,0,0, 0.2,1,0,0, 0,0,1,0, 0,0,0,-0.5, 0,0,0,0)
    CHECK_EQ(islist(a.color), 1)
    CHECK_EQ(a.alpha, 0)
    a.color = list(1,0,0,0, 0.2,1,0,0, 0,0,1,0, 0,0,0,-10, 0,0,0,0)
    CHECK_EQ(islist(a.color), 1)
    CHECK_EQ(a.alpha, 0)
    a.color = list(1,0,0,0, 0.2,1,0,0, 0,0,1,0, 0,0,0,1.5, 0,0,0,0)
    CHECK_EQ(islist(a.color), 1)
    CHECK_EQ(a.alpha, 255)
    a.color = list(1,0,0,0, 0.2,1,0,0, 0,0,1,0, 0,0,0,10, 0,0,0,0)
    CHECK_EQ(islist(a.color), 1)
    CHECK_EQ(a.alpha, 255)
    a.color = list(0.75,0.125,0,0, 0,0.5,0,0, 0,0,0.25,0, 0.2,0.3,0.4,0.8, 0.1,0.2,0.3,0.5)
    a.alpha = 51
    CHECK_EQ(a.alpha, 51)
    var/list/ch = a.color
    CHECK_EQ(ch[1], 0.75)
    CHECK_EQ(ch[2], 0.125)
    CHECK_EQ(ch[6], 0.5)
    CHECK_EQ(ch[11], 0.25)
    CHECK_EQ(ch[13], 0)
    CHECK_EQ(ch[14], 0)
    CHECK_EQ(ch[15], 0)
    CHECK_EQ(round(ch[16] * 255, 1), 51)
    del a

/proc/pw3_color_alpha_matrix_rounding()
    var/obj/a = new
    a.color = list(1,0,0,0, 0.2,1,0,0, 0,0,1,0, 0,0,0,0.5, 0,0,0,0)
    CHECK_EQ(islist(a.color), 1)
    CHECK_EQ(a.alpha, 128)
    a.color = list(1,0,0,0, 0.2,1,0,0, 0,0,1,0, 0,0,0,0.002, 0,0,0,0)
    CHECK_EQ(islist(a.color), 1)
    CHECK_EQ(a.alpha, 1)
    a.color = list(1,0,0,0, 0.2,1,0,0, 0,0,1,0, 0,0,0,0.001, 0,0,0,0)
    CHECK_EQ(islist(a.color), 1)
    CHECK_EQ(a.alpha, 0)
    del a

/proc/pw3_copy_offsets_independence()
    // F6 lines 25 & 28: offsets + overlays/underlays independence via image, mutable_appearance, and explicit snapshots
    var/obj/src_obj = new
    src_obj.pixel_x = 3
    src_obj.pixel_y = -4
    src_obj.pixel_w = 5
    src_obj.pixel_z = -6
    src_obj.overlays += "ov_1"
    src_obj.overlays += "ov_2"
    src_obj.underlays += "un_1"
    src_obj.underlays += "un_2"
#if DM_BUILD >= 1648
    src_obj.icon_w = 7
    src_obj.icon_z = -8
#endif
    var/list/ov_snap = src_obj.overlays.Copy()
    var/list/un_snap = src_obj.underlays.Copy()
    var/obj/dst_obj = new
    dst_obj.appearance = src_obj

    var/image/img = image(src_obj)
    img.pixel_x = 30
    img.pixel_y = -40
    img.pixel_w = 50
    img.pixel_z = -60
#if DM_BUILD >= 1648
    img.icon_w = 70
    img.icon_z = -80
#endif
    CHECK_EQ(src_obj.pixel_x, 3)
    CHECK_EQ(src_obj.pixel_y, -4)
    CHECK_EQ(src_obj.pixel_w, 5)
    CHECK_EQ(src_obj.pixel_z, -6)
#if DM_BUILD >= 1648
    CHECK_EQ(src_obj.icon_w, 7)
    CHECK_EQ(src_obj.icon_z, -8)
#endif
#ifdef SAFE_APPEARANCE_COPY
    var/mutable_appearance/ma = new(src_obj)
    ma.pixel_x = 99
    ma.pixel_y = 88
    ma.pixel_w = 77
    ma.pixel_z = 66
    ma.icon_w = 55
    ma.icon_z = 44
    ma.overlays += "ov_ma"
    ma.underlays += "un_ma"
    var/obj/ma_dst = new
    ma_dst.appearance = ma
    del ma
    CHECK_EQ(src_obj.pixel_x, 3)
    CHECK_EQ(src_obj.pixel_y, -4)
    CHECK_EQ(src_obj.pixel_w, 5)
    CHECK_EQ(src_obj.pixel_z, -6)
    CHECK_EQ(src_obj.icon_w, 7)
    CHECK_EQ(src_obj.icon_z, -8)
    CHECK_EQ(src_obj.overlays.len, 2)
    CHECK_EQ(src_obj.underlays.len, 2)
    CHECK_EQ(ma_dst.overlays.len, 3)
    CHECK_EQ(ma_dst.overlays[3]:icon_state, "ov_ma")
    CHECK_EQ(ma_dst.underlays.len, 3)
    CHECK_EQ(ma_dst.underlays[3]:icon_state, "un_ma")
    ma_dst.underlays = list("un_rep")
    CHECK_EQ(src_obj.underlays.len, 2)
    CHECK_EQ(src_obj.underlays[1]:icon_state, "un_1")
    ma_dst.overlays = null
    CHECK_EQ(src_obj.overlays.len, 2)
    del ma_dst
#endif
    src_obj.overlays += "ov_3"
    src_obj.overlays -= "ov_1"
    src_obj.overlays.Cut()
    src_obj.underlays += "un_3"
    src_obj.underlays -= "un_1"
    src_obj.underlays.Cut()
    CHECK_EQ(src_obj.overlays.len, 0)
    CHECK_EQ(src_obj.underlays.len, 0)
    CHECK_EQ(ov_snap.len, 2)
    CHECK_EQ(ov_snap[1]:icon_state, "ov_1")
    CHECK_EQ(ov_snap[2]:icon_state, "ov_2")
    CHECK_EQ(un_snap.len, 2)
    CHECK_EQ(un_snap[1]:icon_state, "un_1")
    CHECK_EQ(un_snap[2]:icon_state, "un_2")
    CHECK_EQ(dst_obj.overlays.len, 2)
    CHECK_EQ(dst_obj.overlays[1]:icon_state, "ov_1")
    CHECK_EQ(dst_obj.underlays.len, 2)
    CHECK_EQ(dst_obj.underlays[1]:icon_state, "un_1")
    dst_obj.overlays += "dst_only"
    CHECK_EQ(ov_snap.len, 2)
    CHECK_EQ(src_obj.overlays.len, 0)
    del dst_obj
    del img
    del src_obj

/obj/pw3_trace_box
    var/box_tag = "box"
    var/list/events

    Enter(atom/movable/O)
        if(events)
            events += "enter:[box_tag]:[O.loc == src]"
        return 1

    Entered(atom/movable/O)
        if(events)
            events += "entered:[box_tag]:[O.loc == src]"
        ..()

    Exit(atom/movable/O)
        if(events)
            events += "exit:[box_tag]:[O.loc == src]"
        return 1

    Exited(atom/movable/O)
        if(events)
            events += "exited:[box_tag]:[O.loc == src]"
        ..()

/proc/pw3_border_steps_and_queries()
    var/turf/sw = locate(1, 1, 1)
    var/turf/se = locate(world.maxx, 1, 1)
    var/turf/nw = locate(1, world.maxy, 1)
    var/turf/ne = locate(world.maxx, world.maxy, 1)

    // F6 line 7: borders, corners, dense vs clear, step_away single retreat then blocked
    var/obj/mover = new(sw)
    mover.density = 1
    var/obj/east_wall = new(locate(2, 1, 1))
    east_wall.density = 1
    CHECK_EQ(step(mover, WEST), 0)
    CHECK_EQ(step(mover, SOUTH), 0)
    CHECK_EQ(step(mover, EAST), 0)
    CHECK_EQ(mover.loc, sw)
    CHECK_EQ(step(mover, NORTH), 1)
    CHECK_EQ(mover.loc, locate(1, 2, 1))
    mover.loc = sw
    east_wall.density = 0
    CHECK_EQ(step(mover, EAST), 1)
    CHECK_EQ(mover.loc, locate(2, 1, 1))
    del east_wall

    mover.loc = nw
    CHECK_EQ(step(mover, NORTH), 0)
    CHECK_EQ(step(mover, WEST), 0)
    CHECK_EQ(mover.loc, nw)

    mover.loc = se
    var/obj/repel = new(locate(world.maxx - 1, 1, 1))
    repel.density = 1
    CHECK_EQ(step_away(mover, repel), 1)
    CHECK_EQ(mover.loc, locate(world.maxx, 2, 1))
    CHECK_EQ(mover.x >= 1 && mover.x <= world.maxx, 1)
    CHECK_EQ(mover.y >= 1 && mover.y <= world.maxy, 1)
    mover.loc = se
    var/obj/north_block = new(locate(world.maxx, 2, 1))
    north_block.density = 1
    var/obj/nw_block = new(locate(world.maxx - 1, 2, 1))
    nw_block.density = 1
    CHECK_EQ(step_away(mover, repel), 0)
    CHECK_EQ(mover.loc, se)
    del nw_block
    del north_block
    del repel

    // F6 line 16: symmetric edge-extending bounds at all 4 borders (distance 4, in bounds(8), absent in bounds(0))
    mover.loc = sw
    mover.bound_x = -4
    mover.bound_y = 0
    mover.bound_width = 32
    mover.bound_height = 32
    var/obj/edge_peer = new(locate(2, 1, 1))
    CHECK_EQ(bounds_dist(mover, edge_peer), 4)
    CHECK_EQ(edge_peer in bounds(mover, 8), 1)
    CHECK_EQ(edge_peer in bounds(mover, 0), 0)

    mover.loc = se
    mover.bound_x = 4
    edge_peer.loc = locate(world.maxx - 1, 1, 1)
    CHECK_EQ(bounds_dist(mover, edge_peer), 4)
    CHECK_EQ(edge_peer in bounds(mover, 8), 1)
    CHECK_EQ(edge_peer in bounds(mover, 0), 0)

    mover.loc = sw
    mover.bound_x = 0
    mover.bound_y = -4
    edge_peer.loc = locate(1, 2, 1)
    CHECK_EQ(bounds_dist(mover, edge_peer), 4)
    CHECK_EQ(edge_peer in bounds(mover, 8), 1)
    CHECK_EQ(edge_peer in bounds(mover, 0), 0)

    mover.loc = nw
    mover.bound_y = 4
    edge_peer.loc = locate(1, world.maxy - 1, 1)
    CHECK_EQ(bounds_dist(mover, edge_peer), 4)
    CHECK_EQ(edge_peer in bounds(mover, 8), 1)
    CHECK_EQ(edge_peer in bounds(mover, 0), 0)

    // F6 line 18: SW & NE range(0), view(0), reversed block, off-map get_step
    var/turf/t21 = locate(2, 1, 1)
    var/turf/t22 = locate(2, 2, 1)
    var/turf/ne_west = locate(world.maxx - 1, world.maxy, 1)
    var/list/r0 = range(0, sw)
    CHECK_EQ(sw in r0, 1)
    CHECK_EQ(t21 in r0, 0)
    var/list/v0 = view(0, sw)
    CHECK_EQ(sw in v0, 1)
    CHECK_EQ(t21 in v0, 0)
    var/list/r0_ne = range(0, ne)
    CHECK_EQ(ne in r0_ne, 1)
    CHECK_EQ(ne_west in r0_ne, 0)
    var/list/v0_ne = view(0, ne)
    CHECK_EQ(ne in v0_ne, 1)
    CHECK_EQ(ne_west in v0_ne, 0)

    var/list/blk_sw = block(sw, t22)
    var/list/blk_rev = block(t22, sw)
    CHECK_EQ(blk_sw.len, 4)
    CHECK_EQ(blk_rev.len, 4)
    CHECK_EQ(sw in blk_rev, 1)
    CHECK_EQ(t22 in blk_sw, 1)

    var/list/blk_ne = block(locate(world.maxx - 1, world.maxy - 1, 1), ne)
    CHECK_EQ(blk_ne.len, 4)
    CHECK_EQ(ne in blk_ne, 1)

    CHECK_EQ(get_step(sw, WEST), null)
    CHECK_EQ(get_step(sw, SOUTH), null)
    CHECK_EQ(get_step(ne, EAST), null)
    CHECK_EQ(get_step(ne, NORTH), null)
    del edge_peer
    del mover

/proc/pw3_direct_loc_and_del()
    // F6 line 9: Move turf -> box -> inner (ordered Exit/Enter/Exited/Entered) + direct loc bypass + del cleanup
    var/turf/sw = locate(1, 1, 1)
    var/turf/east = locate(2, 1, 1)
    var/list/events = list()
    var/obj/pw3_trace_box/box = new(sw)
    box.box_tag = "outer"
    box.events = events
    var/obj/pw3_trace_box/inner = new(box)
    inner.box_tag = "inner"
    inner.events = events
    var/obj/item = new(sw)
    item.bound_width = 48
    CHECK_EQ(item in sw.contents, 1)
    CHECK_EQ(east in item.locs, 1)

    events.Cut()
    CHECK_EQ(item.Move(box), 1)
    CHECK_EQ(item.loc, box)
    CHECK_EQ(item in box.contents, 1)
    CHECK_EQ(item in sw.contents, 0)
    CHECK_EQ(events.Join(","), "enter:outer:0,entered:outer:1")

    events.Cut()
    CHECK_EQ(item.Move(inner), 1)
    CHECK_EQ(item.loc, inner)
    CHECK_EQ(item in inner.contents, 1)
    CHECK_EQ(item in box.contents, 0)
    CHECK_EQ(events.Join(","), "exit:outer:1,enter:inner:0,exited:outer:0,entered:inner:1")

    events.Cut()
    item.loc = null
    CHECK_EQ(events.len, 0)
    CHECK_EQ(item.loc, null)
    CHECK_EQ(item in inner.contents, 0)

    item.loc = sw
    CHECK_EQ(events.len, 0)
    CHECK_EQ(item.loc, sw)
    CHECK_EQ(item in sw.contents, 1)
    CHECK_EQ(east in item.locs, 1)

    item.loc = box
    del box
    CHECK_EQ(isnull(item), 1)
    CHECK_EQ(isnull(inner), 1)
