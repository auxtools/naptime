var/ptr_se_count = 0
var/ptr_call_count = 0
var/ptr_del_count = 0
var/ptr_global_a = 0
var/ptr_global_b = 0

/datum/ptr_mark
    var/id = "m"

/datum/ptr_mark/New(new_id)
    id = new_id

/datum/ptr_mark/Del()
    ptr_del_count += 1
    ..()

/datum/ptr_box
    var/id = "anon"
    var/p
    var/pp
    var/x = 0
    var/n = 10
    var/idx = 1
    var/datum/ptr_box/o
    var/list/L

/datum/ptr_box/New(new_id = "anon", init_n = 10)
    id = new_id
    n = init_n

/datum/ptr_box/proc/ptr_g(arg) as /datum/ptr_box
    ptr_call_count += 1
    return o

/datum/ptr_box/proc/ptr_gp(arg)
    ptr_call_count += 1
    return p

/datum/ptr_box/proc/ptr_gx()
    ptr_call_count += 1
    return x

/datum/ptr_box/proc/ptr_m_assign(datum/ptr_box/b)
    *p = b.x

/datum/ptr_box/proc/ptr_m_src_assign(datum/ptr_box/b)
    *src.p = b.x

/datum/ptr_box/proc/ptr_m_add(datum/ptr_box/b)
    *p += b.x

/datum/ptr_box/proc/ptr_m_o_assign(datum/ptr_box/b)
    *o.p = b.x

/datum/ptr_box/proc/ptr_m_or_bare()
    *p ||= x

/datum/ptr_box/proc/ptr_m_or_src()
    *src.p ||= x

/datum/ptr_box/proc/ptr_m_or_o()
    *o.p ||= x

/datum/ptr_box/proc/ptr_m_and_bare()
    *p &&= x

/datum/ptr_box/proc/ptr_m_ref_src()
    return &src.x

#ifdef SAFE_CHAINS
/datum/ptr_box/proc/ptr_m_safe_src_assign(datum/ptr_box/b)
    *src?.p = b.x

/datum/ptr_box/proc/ptr_m_safe_src_add(datum/ptr_box/b)
    *src?.p += b.x

/datum/ptr_box/proc/ptr_m_safe_o_assign(datum/ptr_box/b)
    *o?.p = b.x

/datum/ptr_box/proc/ptr_m_safe_o_add(datum/ptr_box/b)
    *o?.p += b.x

/datum/ptr_box/proc/ptr_m_safe_o_or(datum/ptr_box/b)
    return (*o?.p ||= b.x)

/datum/ptr_box/proc/ptr_m_safe_o_and(datum/ptr_box/b)
    return (*o?.p &&= b.x)

/datum/ptr_box/proc/ptr_m_safe_src_pre_inc()
    return ++src?.n

/datum/ptr_box/proc/ptr_m_safe_src_post_dec()
    return src?.n--

#ifdef HAS_POINTER_UPDATES
/datum/ptr_box/proc/ptr_m_safe_src_gp()
    return *src?.ptr_gp()
#endif
#endif

/proc/ptr_null_box()
    return null

/proc/ptr_null_list()
    return null

/proc/ptr_reset()
    ptr_se_count = 0
    ptr_call_count = 0
    ptr_del_count = 0

/proc/ptr_rhs_se(datum/ptr_box/b)
    ptr_se_count += 1
    return b.x

/proc/ptr_idx_se(i)
    ptr_se_count += 1
    return i

/proc/ptr_idx_box(datum/ptr_box/b)
    ptr_se_count += 1
    return b.idx

/proc/ptr_ord_assign(datum/ptr_box/a, datum/ptr_box/b)
    *a.p = b.x

/proc/ptr_ord_val_assign(datum/ptr_box/a, datum/ptr_box/b)
    return (*a.p = b.x)

/proc/ptr_ord_add(datum/ptr_box/a, datum/ptr_box/b)
    *a.p += b.x

/proc/ptr_ord_val_add(datum/ptr_box/a, datum/ptr_box/b)
    return (*a.p += b.x)

/proc/ptr_ord_assign_into(datum/ptr_box/a, datum/ptr_box/b)
    *a.p := b.x

/proc/ptr_ord_val_assign_into(datum/ptr_box/a, datum/ptr_box/b)
    return (*a.p := b.x)

/proc/ptr_ord_sub(datum/ptr_box/a, datum/ptr_box/b)
    *a.p -= b.x

/proc/ptr_ord_val_mul(datum/ptr_box/a, datum/ptr_box/b)
    return (*a.p *= b.x)

/proc/ptr_ord_div(datum/ptr_box/a, datum/ptr_box/b)
    *a.p /= b.x

/proc/ptr_ord_mod(datum/ptr_box/a, datum/ptr_box/b)
    *a.p %= b.x

/proc/ptr_ord_bitand(datum/ptr_box/a, datum/ptr_box/b)
    *a.p &= b.x

/proc/ptr_ord_bitor(datum/ptr_box/a, datum/ptr_box/b)
    *a.p |= b.x

/proc/ptr_ord_bitxor(datum/ptr_box/a, datum/ptr_box/b)
    *a.p ^= b.x

/proc/ptr_ord_shl(datum/ptr_box/a, datum/ptr_box/b)
    *a.p <<= b.x

/proc/ptr_ord_shr(datum/ptr_box/a, datum/ptr_box/b)
    *a.p >>= b.x

/proc/ptr_ord_or_stmt(datum/ptr_box/a, datum/ptr_box/b)
    *a.p ||= b.x

/proc/ptr_ord_or_val(datum/ptr_box/a, datum/ptr_box/b)
    return (*a.p ||= b.x)

/proc/ptr_ord_or_call(datum/ptr_box/a, datum/ptr_box/b)
    return (*a.p ||= b.ptr_gx())

/proc/ptr_ord_and_stmt(datum/ptr_box/a, datum/ptr_box/b)
    *a.p &&= b.x

/proc/ptr_ord_and_val(datum/ptr_box/a, datum/ptr_box/b)
    return (*a.p &&= b.x)

/proc/ptr_ord_and_call(datum/ptr_box/a, datum/ptr_box/b)
    return (*a.p &&= b.ptr_gx())

/proc/ptr_ord_hop_or(datum/ptr_box/a, datum/ptr_box/b)
    return (*a.o.p ||= b.o.x)

/proc/ptr_ord_cached_read_write(datum/ptr_box/a, datum/ptr_box/b)
    var/old = *a.p
    *a.p = b.x
    return old

/proc/ptr_ord_cached_deep_write(datum/ptr_box/a, datum/ptr_box/b)
    var/old = *a.o.p
    *a.o.p = b.x
    return old

/proc/ptr_ord_colon_assign(a, datum/ptr_box/b)
    *a:p = b.x

/proc/ptr_ord_colon_add(a, datum/ptr_box/b)
    *a:p += b.x

/proc/ptr_ord_hop_dot_assign(datum/ptr_box/a, datum/ptr_box/b)
    *a.o.p = b.x

/proc/ptr_ord_hop_dot_add(datum/ptr_box/a, datum/ptr_box/b)
    *a.o.p += b.x

/proc/ptr_ord_hop_colon_assign(datum/ptr_box/a, datum/ptr_box/b)
    *a.o:p = b.x

#ifdef HAS_CALL_DEREF
/proc/ptr_ord_hop_call_assign(datum/ptr_box/a, datum/ptr_box/b)
    *a.ptr_g().p = b.x

/proc/ptr_ord_nested_assign(datum/ptr_box/a, datum/ptr_box/b)
    *(*a.pp) = b.x
#endif

/proc/ptr_ord_deref_post_inc(datum/ptr_box/a)
    return (*a.p)++

/proc/ptr_ord_deref_pre_dec(datum/ptr_box/a)
    return --(*a.p)

/proc/ptr_ord_del_var(p)
    del *p

/proc/ptr_ord_del_field(datum/ptr_box/a)
    del *a.p

/proc/ptr_ord_del_hop(datum/ptr_box/a)
    del *a.o.p

/proc/ptr_ord_list_var_read(list/L)
    return *L[1]

/proc/ptr_ord_field_list_read(datum/ptr_box/a)
    return *a.L[1]

/proc/ptr_ord_field_list_assign(datum/ptr_box/a, datum/ptr_box/b)
    *a.L[1] = b.x

#ifdef HAS_POINTER_UPDATES
/proc/ptr_ord_field_list_add(datum/ptr_box/a, datum/ptr_box/b)
    *a.L[1] += b.x

/proc/ptr_ord_hop_call_add(datum/ptr_box/a, datum/ptr_box/b)
    *a.ptr_g().p += b.x

/proc/ptr_ord_hop_call_inc(datum/ptr_box/a)
    return (*a.ptr_g().p)++

/proc/ptr_ord_nested_add(datum/ptr_box/a, datum/ptr_box/b)
    *(*a.pp) += b.x

/proc/ptr_ord_nested_into(datum/ptr_box/a, datum/ptr_box/b)
    *(*a.pp) := b.x

/proc/ptr_ord_nested_or(datum/ptr_box/a, datum/ptr_box/b)
    return (*(*a.pp) ||= b.x)

/proc/ptr_ord_nested_inc(datum/ptr_box/a)
    return (*(*a.pp))++

/proc/ptr_ord_call_read(datum/ptr_box/a)
    return *(a.ptr_gp())
#endif

/proc/ptr_guard_assign(datum/ptr_box/a, datum/ptr_box/b)
    if(!isnull(a))
        *a.p = b.x

/proc/ptr_guard_add(datum/ptr_box/a, datum/ptr_box/b)
    if(!isnull(a))
        *a.p += b.x

/proc/ptr_guard_val_assign(datum/ptr_box/a, datum/ptr_box/b)
    if(!isnull(a))
        return (*a.p = b.x)
    return null

/proc/ptr_guard_val_add(datum/ptr_box/a, datum/ptr_box/b)
    if(!isnull(a))
        return (*a.p += b.x)
    return null

/proc/ptr_case_ref_sources()
    var/local_a = 10
    var/local_b = 200
    var/datum/ptr_box/ha = new("HA")
    var/datum/ptr_box/hb = new("HB")
    var/datum/ptr_box/ho = new("HO")
    ha.x = 20
    hb.x = 220
    ha.o = ho
    ho.x = 30
    var/list/L = list(40, 240)
    var/list/A = list("k" = 50, "c" = 250)
    ptr_global_a = 60
    ptr_global_b = 260

    var/pl = &local_a
    var/pf = &ha.x
    var/ph = &ha.o.x
    var/pi = &L[1]
    var/pa = &A["k"]
    var/pg = &ptr_global_a
    var/ps = ha.ptr_m_ref_src()

    CHECK_EQ(*pl, 10)
    CHECK_EQ(*pf, 20)
    CHECK_EQ(*ph, 30)
    CHECK_EQ(*pi, 40)
    CHECK_EQ(*pa, 50)
    CHECK_EQ(*pg, 60)
    CHECK_EQ(*ps, 20)

    *pl = 11
    *pf += 5
    *ph := 33
    (*pi)++
    --(*pa)
    *pg += 7
    CHECK_EQ(local_a, 11)
    CHECK_EQ(ha.x, 25)
    CHECK_EQ(*ps, 25)
    CHECK_EQ(ho.x, 33)
    CHECK_EQ(L[1], 41)
    CHECK_EQ(A["k"], 49)
    CHECK_EQ(ptr_global_a, 67)

    CHECK_EQ(local_b, 200)
    CHECK_EQ(hb.x, 220)
    CHECK_EQ(L[2], 240)
    CHECK_EQ(A["c"], 250)
    CHECK_EQ(ptr_global_b, 260)
    ptr_global_a = 0
    ptr_global_b = 0

/proc/ptr_case_ord_assign_add_into()
    var/local_a = 10
    var/local_b = 200
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/b = new("B")
    a.p = &local_a
    a.x = 55
    b.p = &local_b
    b.x = 77

    ptr_ord_assign(a, b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(a.x, 55)
    CHECK_EQ(b.x, 77)

    local_a = 10
    local_b = 200
    var/r1 = ptr_ord_val_assign(a, b)
    CHECK_EQ(r1, 77)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    ptr_ord_add(a, b)
    CHECK_EQ(local_a, 87)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    var/r2 = ptr_ord_val_add(a, b)
    CHECK_EQ(r2, 87)
    CHECK_EQ(local_a, 87)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    ptr_ord_assign_into(a, b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    var/r3 = ptr_ord_val_assign_into(a, b)
    CHECK_EQ(r3, 77)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)

    a.p = null
    local_a = 10
    local_b = 200
    var/caught = 0
    try
        ptr_ord_assign(a, b)
    catch(var/exception/e)
        if(trimtext(e.name) == "bad pointer")
            caught = 1
    CHECK_EQ(caught, 1)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

/proc/ptr_case_ord_compounds()
    var/local_a = 100
    var/local_b = 200
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/b = new("B")
    a.p = &local_a
    b.p = &local_b

    b.x = 23
    ptr_ord_sub(a, b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)

    local_a = 6
    local_b = 200
    b.x = 7
    var/rmul = ptr_ord_val_mul(a, b)
    CHECK_EQ(rmul, 42)
    CHECK_EQ(local_a, 42)
    CHECK_EQ(local_b, 200)

    local_a = 84
    local_b = 200
    b.x = 4
    ptr_ord_div(a, b)
    CHECK_EQ(local_a, 21)
    CHECK_EQ(local_b, 200)

    local_a = 29
    local_b = 200
    b.x = 6
    ptr_ord_mod(a, b)
    CHECK_EQ(local_a, 5)
    CHECK_EQ(local_b, 200)

    local_a = 15
    local_b = 200
    b.x = 6
    ptr_ord_bitand(a, b)
    CHECK_EQ(local_a, 6)
    CHECK_EQ(local_b, 200)

    local_a = 8
    local_b = 200
    b.x = 5
    ptr_ord_bitor(a, b)
    CHECK_EQ(local_a, 13)
    CHECK_EQ(local_b, 200)

    local_a = 12
    local_b = 200
    b.x = 10
    ptr_ord_bitxor(a, b)
    CHECK_EQ(local_a, 6)
    CHECK_EQ(local_b, 200)

    local_a = 3
    local_b = 200
    b.x = 2
    ptr_ord_shl(a, b)
    CHECK_EQ(local_a, 12)
    CHECK_EQ(local_b, 200)

    local_a = 20
    local_b = 200
    b.x = 2
    ptr_ord_shr(a, b)
    CHECK_EQ(local_a, 5)
    CHECK_EQ(local_b, 200)

/proc/ptr_case_ord_logical_and_cache()
    var/local_a = 0
    var/local_o = 0
    var/local_b = 200
    var/local_bo = 230
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/ao = new("AO")
    var/datum/ptr_box/b = new("B")
    var/datum/ptr_box/bo = new("BO")
    a.p = &local_a
    a.o = ao
    ao.p = &local_o
    b.p = &local_b
    b.x = 77
    b.o = bo
    bo.p = &local_bo
    bo.x = 88

    local_a = 0
    local_b = 200
    CHECK_CALL(ptr_ord_or_stmt(a, b))
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    CHECK_CALL(ptr_ord_or_stmt(a, b))
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    local_a = 0
    local_b = 200
    CHECK_VALUE(ptr_ord_or_val(a, b), 77)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    CHECK_VALUE(ptr_ord_or_val(a, b), 10)
    CHECK_EQ(local_b, 200)

    ptr_reset()
    local_a = 10
    local_b = 200
    CHECK_VALUE(ptr_ord_or_call(a, b), 10)
    CHECK_EQ(ptr_call_count, 0)
    ptr_reset()
    local_a = 0
    local_b = 200
    CHECK_VALUE(ptr_ord_or_call(a, b), 77)
    CHECK_EQ(ptr_call_count, 1)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    CHECK_CALL(ptr_ord_and_stmt(a, b))
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    local_a = 0
    local_b = 200
    CHECK_CALL(ptr_ord_and_stmt(a, b))
    CHECK_EQ(local_a, 0)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    CHECK_VALUE(ptr_ord_and_val(a, b), 77)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    local_a = 0
    local_b = 200
    CHECK_VALUE(ptr_ord_and_val(a, b), 0)
    CHECK_EQ(local_a, 0)
    CHECK_EQ(local_b, 200)

    ptr_reset()
    local_a = 0
    local_b = 200
    CHECK_VALUE(ptr_ord_and_call(a, b), 0)
    CHECK_EQ(ptr_call_count, 0)
    ptr_reset()
    local_a = 10
    local_b = 200
    CHECK_VALUE(ptr_ord_and_call(a, b), 77)
    CHECK_EQ(ptr_call_count, 1)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)

    local_o = 0
    local_bo = 230
    CHECK_VALUE(ptr_ord_hop_or(a, b), 88)
    CHECK_EQ(local_o, 88)
    CHECK_EQ(local_bo, 230)

    local_a = 12
    local_b = 200
    CHECK_EQ(ptr_ord_cached_read_write(a, b), 12)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)

    local_o = 34
    local_bo = 230
    CHECK_EQ(ptr_ord_cached_deep_write(a, b), 34)
    CHECK_EQ(local_o, 77)
    CHECK_EQ(local_bo, 230)

/proc/ptr_case_ord_src_dispatch()
    var/local_a = 10
    var/local_o = 30
    var/local_b = 200
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/ao = new("AO")
    var/datum/ptr_box/b = new("B")
    a.p = &local_a
    a.x = 55
    a.o = ao
    ao.p = &local_o
    b.p = &local_b
    b.x = 77

    a.ptr_m_assign(b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    a.ptr_m_src_assign(b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    a.ptr_m_add(b)
    CHECK_EQ(local_a, 87)
    CHECK_EQ(local_b, 200)
    local_o = 30
    local_b = 200
    a.ptr_m_o_assign(b)
    CHECK_EQ(local_o, 77)
    CHECK_EQ(local_b, 200)

    local_a = 0
    a.ptr_m_or_bare()
    CHECK_EQ(local_a, 55)
    local_a = 10
    a.ptr_m_or_bare()
    CHECK_EQ(local_a, 10)

    local_a = 0
    a.ptr_m_or_src()
    CHECK_EQ(local_a, 55)
    local_o = 0
    a.ptr_m_or_o()
    CHECK_EQ(local_o, 55)

    local_a = 10
    a.ptr_m_and_bare()
    CHECK_EQ(local_a, 55)
    local_a = 0
    a.ptr_m_and_bare()
    CHECK_EQ(local_a, 0)

    CHECK_EQ(local_b, 200)

/proc/ptr_case_ord_colon_hops_nested_del()
    var/local_a = 10
    var/local_o = 30
    var/local_b = 200
    var/local_bo = 230
    var/ptr_b = &local_b
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/ao = new("AO")
    var/datum/ptr_box/b = new("B")
    var/datum/ptr_box/bo = new("BO")
    a.p = &local_a
    a.o = ao
    ao.p = &local_o
    b.p = &local_b
    b.pp = &ptr_b
    b.x = 77
    b.o = bo
    bo.p = &local_bo

    ptr_ord_colon_assign(a, b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    ptr_ord_colon_add(a, b)
    CHECK_EQ(local_a, 87)
    CHECK_EQ(local_b, 200)

    local_o = 30
    local_bo = 230
    ptr_ord_hop_dot_assign(a, b)
    CHECK_EQ(local_o, 77)
    CHECK_EQ(local_bo, 230)
    local_o = 30
    local_bo = 230
    ptr_ord_hop_dot_add(a, b)
    CHECK_EQ(local_o, 107)
    CHECK_EQ(local_bo, 230)

    local_o = 30
    local_bo = 230
    ptr_ord_hop_colon_assign(a, b)
    CHECK_EQ(local_o, 77)
    CHECK_EQ(local_bo, 230)

    local_a = 10
    CHECK_EQ(ptr_ord_deref_post_inc(a), 10)
    CHECK_EQ(local_a, 11)
    local_a = 11
    CHECK_EQ(ptr_ord_deref_pre_dec(a), 10)
    CHECK_EQ(local_a, 10)

    ptr_reset()
    var/datum/ptr_mark/m1 = new("M1")
    var/datum/ptr_mark/m2 = new("M2")
    var/datum/ptr_mark/m3 = new("M3")
    var/datum/ptr_mark/keep = new("KEEP")
    var/pm1 = &m1
    a.p = &m2
    ao.p = &m3
    b.p = &keep
    ptr_ord_del_var(pm1)
    ptr_ord_del_field(a)
    ptr_ord_del_hop(a)
    CHECK_EQ(m1, null)
    CHECK_EQ(m2, null)
    CHECK_EQ(m3, null)
    CHECK_EQ(ptr_del_count, 3)
    CHECK_EQ(keep.id, "KEEP")

    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)
    CHECK_EQ(*ptr_b, 200)

#ifdef HAS_CALL_DEREF
/proc/ptr_case_ord_colon_hops_nested_del_call_deref()
    var/local_a = 10
    var/local_o = 30
    var/local_b = 200
    var/local_bo = 230
    var/ptr_a = &local_a
    var/ptr_b = &local_b
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/ao = new("AO")
    var/datum/ptr_box/b = new("B")
    var/datum/ptr_box/bo = new("BO")
    a.p = &local_a
    a.pp = &ptr_a
    a.o = ao
    ao.p = &local_o
    b.p = &local_b
    b.pp = &ptr_b
    b.x = 77
    b.o = bo
    bo.p = &local_bo

    ptr_reset()
    ptr_ord_hop_call_assign(a, b)
    CHECK_EQ(local_o, 77)
    CHECK_EQ(ptr_call_count, 1)
    CHECK_EQ(local_bo, 230)

    local_a = 10
    local_b = 200
    ptr_ord_nested_assign(a, b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(*ptr_a, 77)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(*ptr_b, 200)
#endif

/proc/ptr_case_ord_list_var_deref()
    var/local_a = 10
    var/local_b = 200
    var/list/L = list(&local_a, &local_b)
    var/val
    CHECK_CALL(val = ptr_ord_list_var_read(L))
    CHECK_EQ(val, 10)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

/proc/ptr_case_ord_field_list_deref()
    var/local_a = 10
    var/local_b = 200
    var/datum/ptr_box/a = new("A")
    a.L = list(&local_a)
    var/val
    CHECK_CALL(val = ptr_ord_field_list_read(a))
    CHECK_EQ(val, 10)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

/proc/ptr_case_ord_field_list_assign()
    var/local_a = 10
    var/local_b = 200
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/b = new("B")
    a.L = list(&local_a)
    b.L = list(&local_b)
    b.x = 77
    CHECK_CALL(ptr_ord_field_list_assign(a, b))
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)

#ifdef HAS_POINTER_UPDATES
/proc/ptr_case_ord_field_list_add()
    var/local_a = 10
    var/local_b = 200
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/b = new("B")
    a.L = list(&local_a)
    b.L = list(&local_b)
    b.x = 77
    CHECK_CALL(ptr_ord_field_list_add(a, b))
    CHECK_EQ(local_a, 87)
    CHECK_EQ(local_b, 200)

/proc/ptr_case_ord_computed_updates()
    var/local_a = 10
    var/local_o = 30
    var/local_b = 200
    var/local_bo = 230
    var/ptr_a = &local_a
    var/ptr_b = &local_b
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/ao = new("AO")
    var/datum/ptr_box/b = new("B")
    var/datum/ptr_box/bo = new("BO")
    a.p = &local_a
    a.pp = &ptr_a
    a.o = ao
    ao.p = &local_o
    b.p = &local_b
    b.pp = &ptr_b
    b.x = 77
    b.o = bo
    bo.p = &local_bo

    ptr_reset()
    ptr_ord_hop_call_add(a, b)
    CHECK_EQ(local_o, 107)
    CHECK_EQ(local_bo, 230)
    local_o = 107
    local_bo = 230
    CHECK_EQ(ptr_ord_hop_call_inc(a), 107)
    CHECK_EQ(local_o, 108)
    CHECK_EQ(ptr_ord_call_read(a), 10)
    CHECK_EQ(ptr_call_count, 3)

    local_a = 10
    local_b = 200
    ptr_ord_nested_add(a, b)
    CHECK_EQ(local_a, 87)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    ptr_ord_nested_into(a, b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    local_a = 0
    local_b = 200
    CHECK_EQ(ptr_ord_nested_or(a, b), 77)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    local_a = 55
    local_b = 200
    CHECK_EQ(ptr_ord_nested_or(a, b), 55)
    CHECK_EQ(local_a, 55)
    CHECK_EQ(local_b, 200)
    local_a = 77
    CHECK_EQ(ptr_ord_nested_inc(a), 77)
    CHECK_EQ(local_a, 78)

    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)
    CHECK_EQ(*ptr_a, 78)
    CHECK_EQ(*ptr_b, 200)
#endif

/proc/ptr_case_guard_isnull_workarounds()
    var/local_a = 10
    var/local_b = 200
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/b = new("B")
    a.p = &local_a
    a.x = 55
    b.p = &local_b
    b.x = 77

    ptr_guard_assign(a, b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    ptr_guard_assign(ptr_null_box(), b)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    ptr_guard_assign(ptr_null_box(), ptr_null_box())
    CHECK_EQ(local_a, 10)

    local_a = 10
    local_b = 200
    var/r1 = ptr_guard_val_assign(a, b)
    CHECK_EQ(r1, 77)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    var/r2 = 999
    r2 = ptr_guard_val_assign(ptr_null_box(), b)
    CHECK_EQ(r2, null)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    ptr_guard_add(a, b)
    CHECK_EQ(local_a, 87)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    ptr_guard_add(ptr_null_box(), b)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    var/r3 = ptr_guard_val_add(a, b)
    CHECK_EQ(r3, 87)
    CHECK_EQ(local_a, 87)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    var/r4 = 999
    r4 = ptr_guard_val_add(ptr_null_box(), b)
    CHECK_EQ(r4, null)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    a.p = null
    local_a = 10
    local_b = 200
    var/c1 = 0
    try
        ptr_guard_assign(a, b)
    catch(var/exception/e1)
        if(trimtext(e1.name) == "bad pointer")
            c1 = 1
    CHECK_EQ(c1, 1)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    var/c2 = 0
    try
        ptr_guard_add(a, b)
    catch(var/exception/e2)
        if(trimtext(e2.name) == "bad pointer")
            c2 = 1
    CHECK_EQ(c2, 1)
    CHECK_EQ(local_b, 200)

/proc/ptr_case_ord_inc_dec()
    ptr_reset()
    var/datum/ptr_box/a = new("A", 10)
    var/datum/ptr_box/ao = new("AO", 20)
    var/datum/ptr_box/b = new("B", 300)
    var/datum/ptr_box/bo = new("BO", 400)
    a.o = ao
    a.L = list(100, 110)
    b.o = bo
    b.L = list(500, 510)
    b.x = 77
    b.idx = 2
    var/u = a

    ++a.n
    CHECK_EQ(a.n, 11)
    --a.n
    CHECK_EQ(a.n, 10)
    CHECK_EQ(++a.n, 11)
    CHECK_EQ(--a.n, 10)
    CHECK_EQ(a.n++, 10)
    CHECK_EQ(a.n, 11)
    CHECK_EQ(a.n--, 11)
    CHECK_EQ(a.n, 10)

    CHECK_EQ(++a.o.n, 21)
    CHECK_EQ(a.o.n--, 21)
    CHECK_EQ(ao.n, 20)

    CHECK_EQ(++u:n, 11)
    CHECK_EQ(u:n--, 11)
    CHECK_EQ(++u:o:n, 21)
    CHECK_EQ(ao.n, 21)

    CHECK_EQ(++a.ptr_g(b.x).n, 22)
    CHECK_EQ(a.ptr_g(b.x).n--, 22)
    CHECK_EQ(ao.n, 21)
    CHECK_EQ(ptr_call_count, 2)

    var/list/L = list(10, 20)
    var/list/A = list("k" = 30, "c" = 300)
    var/list/M = list(list(1, 50))
    CHECK_EQ(++L[1], 11)
    CHECK_EQ(L[1]--, 11)
    CHECK_EQ(L[1], 10)
    CHECK_EQ(++A["k"], 31)
    CHECK_EQ(A["k"]++, 31)
    CHECK_EQ(A["k"], 32)
    CHECK_EQ(++a.L[b.idx], 111)
    CHECK_EQ(a.L[b.idx]--, 111)
    CHECK_EQ(a.L[2], 110)
    CHECK_EQ(++M[1][2], 51)
    CHECK_EQ(M[1][2]--, 51)
    CHECK_EQ(M[1][2], 50)

    CHECK_EQ(b.n, 300)
    CHECK_EQ(bo.n, 400)
    CHECK_EQ(b.L[1], 500)
    CHECK_EQ(b.L[2], 510)
    CHECK_EQ(A["c"], 300)

#ifdef SAFE_CHAINS

/proc/ptr_op_safe_assign(datum/ptr_box/a, datum/ptr_box/b)
    *a?.p = b.x

/proc/ptr_op_safe_val_assign(datum/ptr_box/a, datum/ptr_box/b)
    return (*a?.p = b.x)

/proc/ptr_op_safe_add(datum/ptr_box/a, datum/ptr_box/b)
    *a?.p += b.x

/proc/ptr_op_safe_val_add(datum/ptr_box/a, datum/ptr_box/b)
    return (*a?.p += b.x)

/proc/ptr_op_safe_temp_assign(datum/ptr_box/a, datum/ptr_box/b)
    var/v = b.x
    *a?.p = v

/proc/ptr_op_safe_temp_add(datum/ptr_box/a, datum/ptr_box/b)
    var/v = b.x
    *a?.p += v

/proc/ptr_op_safe_read(datum/ptr_box/a)
    return *a?.p

/proc/ptr_op_safe_cond(datum/ptr_box/a)
    if(*a?.p)
        return 1
    return 0

/proc/ptr_op_safe_neg(datum/ptr_box/a)
    return -*a?.p

/proc/ptr_op_safe_not(datum/ptr_box/a)
    return !*a?.p

/proc/ptr_op_safe_bnot(datum/ptr_box/a)
    return ~*a?.p

/proc/ptr_op_safe_assign_se(datum/ptr_box/a, datum/ptr_box/b)
    *a?.p = ptr_rhs_se(b)

/proc/ptr_op_safe_sub(datum/ptr_box/a, datum/ptr_box/b)
    *a?.p -= b.x

/proc/ptr_op_safe_val_mul(datum/ptr_box/a, datum/ptr_box/b)
    return (*a?.p *= b.x)

/proc/ptr_op_safe_div(datum/ptr_box/a, datum/ptr_box/b)
    *a?.p /= b.x

/proc/ptr_op_safe_mod(datum/ptr_box/a, datum/ptr_box/b)
    *a?.p %= b.x

/proc/ptr_op_safe_bitand(datum/ptr_box/a, datum/ptr_box/b)
    *a?.p &= b.x

/proc/ptr_op_safe_bitor(datum/ptr_box/a, datum/ptr_box/b)
    *a?.p |= b.x

/proc/ptr_op_safe_bitxor(datum/ptr_box/a, datum/ptr_box/b)
    *a?.p ^= b.x

/proc/ptr_op_safe_shl(datum/ptr_box/a, datum/ptr_box/b)
    *a?.p <<= b.x

/proc/ptr_op_safe_shr(datum/ptr_box/a, datum/ptr_box/b)
    *a?.p >>= b.x

/proc/ptr_op_safe_assign_into(datum/ptr_box/a, datum/ptr_box/b)
    *a?.p := b.x

/proc/ptr_op_safe_val_assign_into(datum/ptr_box/a, datum/ptr_box/b)
    return (*a?.p := b.x)

/proc/ptr_op_safe_or_stmt(datum/ptr_box/a, datum/ptr_box/b)
    *a?.p ||= b.x

/proc/ptr_op_safe_or_val(datum/ptr_box/a, datum/ptr_box/b)
    return (*a?.p ||= b.x)

/proc/ptr_op_safe_or_se(datum/ptr_box/a, datum/ptr_box/b)
    return (*a?.p ||= ptr_rhs_se(b))

/proc/ptr_op_safe_and_stmt(datum/ptr_box/a, datum/ptr_box/b)
    *a?.p &&= b.x

/proc/ptr_op_safe_and_val(datum/ptr_box/a, datum/ptr_box/b)
    return (*a?.p &&= b.x)

/proc/ptr_op_safe_and_se(datum/ptr_box/a, datum/ptr_box/b)
    return (*a?.p &&= ptr_rhs_se(b))

/proc/ptr_op_safe_deref_post_inc_stmt(datum/ptr_box/a)
    (*a?.p)++

/proc/ptr_op_safe_deref_post_inc_val(datum/ptr_box/a)
    return (*a?.p)++

/proc/ptr_op_safe_deref_pre_dec_stmt(datum/ptr_box/a)
    --(*a?.p)

/proc/ptr_op_safe_deref_pre_inc_val(datum/ptr_box/a)
    return ++(*a?.p)

/proc/ptr_op_safe_del(datum/ptr_box/a)
    del *a?.p

/proc/ptr_op_safe_del_hop(datum/ptr_box/a)
    del *a?.o.p

/proc/ptr_op_safe_del_double(datum/ptr_box/a)
    del *a?.o?.p

/proc/ptr_op_colon_read(u)
    return *u?:p

/proc/ptr_op_colon_neg(u)
    return -*u?:p

/proc/ptr_op_colon_not(u)
    return !*u?:p

/proc/ptr_op_colon_assign(u, datum/ptr_box/b)
    *u?:p = b.x

/proc/ptr_op_colon_val_assign(u, datum/ptr_box/b)
    return (*u?:p = b.x)

/proc/ptr_op_colon_assign_se(u, datum/ptr_box/b)
    *u?:p = ptr_rhs_se(b)

/proc/ptr_op_colon_add(u, datum/ptr_box/b)
    *u?:p += b.x

/proc/ptr_op_colon_val_add(u, datum/ptr_box/b)
    return (*u?:p += b.x)

/proc/ptr_op_colon_into(u, datum/ptr_box/b)
    *u?:p := b.x

/proc/ptr_op_colon_or_val(u, datum/ptr_box/b)
    return (*u?:p ||= ptr_rhs_se(b))

/proc/ptr_op_colon_and_val(u, datum/ptr_box/b)
    return (*u?:p &&= ptr_rhs_se(b))

/proc/ptr_op_colon_deref_inc(u)
    return (*u?:p)++

/proc/ptr_op_colon_del(u)
    del *u?:p

/proc/ptr_op_hop_dot_read(datum/ptr_box/a)
    return *a?.o.p

/proc/ptr_op_hop_dot_assign(datum/ptr_box/a, datum/ptr_box/b)
    *a?.o.p = b.x

/proc/ptr_op_hop_dot_val_assign(datum/ptr_box/a, datum/ptr_box/b)
    return (*a?.o.p = b.x)

/proc/ptr_op_hop_dot_add(datum/ptr_box/a, datum/ptr_box/b)
    *a?.o.p += b.x

/proc/ptr_op_hop_dot_into(datum/ptr_box/a, datum/ptr_box/b)
    *a?.o.p := b.x

/proc/ptr_op_hop_dot_or(datum/ptr_box/a, datum/ptr_box/b)
    return (*a?.o.p ||= b.x)

/proc/ptr_op_hop_dot_and(datum/ptr_box/a, datum/ptr_box/b)
    return (*a?.o.p &&= b.x)

/proc/ptr_op_hop_safe_read(datum/ptr_box/a)
    return *a?.o?.p

/proc/ptr_op_hop_safe_assign(datum/ptr_box/a, datum/ptr_box/b)
    *a?.o?.p = b.x

/proc/ptr_op_hop_safe_val_assign(datum/ptr_box/a, datum/ptr_box/b)
    return (*a?.o?.p = b.x)

/proc/ptr_op_hop_safe_add(datum/ptr_box/a, datum/ptr_box/b)
    *a?.o?.p += b.x

/proc/ptr_op_hop_safe_into(datum/ptr_box/a, datum/ptr_box/b)
    *a?.o?.p := b.x

/proc/ptr_op_hop_safe_or(datum/ptr_box/a, datum/ptr_box/b)
    return (*a?.o?.p ||= b.x)

/proc/ptr_op_hop_safe_and(datum/ptr_box/a, datum/ptr_box/b)
    return (*a?.o?.p &&= b.x)

/proc/ptr_op_hop_tail_safe_assign(datum/ptr_box/a, datum/ptr_box/b)
    *a.o?.p = b.x

/proc/ptr_op_hop_tail_safe_inc(datum/ptr_box/a)
    return (*a.o?.p)++

/proc/ptr_op_hop_colon_assign(datum/ptr_box/a, datum/ptr_box/b)
    *a?.o:p = b.x

/proc/ptr_op_hop_safecolon_assign(datum/ptr_box/a, datum/ptr_box/b)
    *a?.o?:p = b.x

/proc/ptr_op_hop_safecolon_add(datum/ptr_box/a, datum/ptr_box/b)
    *a?.o?:p += b.x

/proc/ptr_op_colon_double_read(u)
    return *u?:o?:p

/proc/ptr_op_colon_double_assign(u, datum/ptr_box/b)
    *u?:o?:p = b.x

/proc/ptr_op_hop_call_read(datum/ptr_box/a)
    return *a?.ptr_g().p

#ifdef HAS_CALL_DEREF
/proc/ptr_op_hop_call_assign(datum/ptr_box/a, datum/ptr_box/b)
    *a?.ptr_g().p = b.x

/proc/ptr_op_hop_call_arg_assign(datum/ptr_box/a, datum/ptr_box/b)
    *a?.ptr_g(b.x).p = b.x
#endif

/proc/ptr_op_hop_2call_read(datum/ptr_box/a)
    return *a?.ptr_g().ptr_g()?.p

/proc/ptr_op_hop_2call_assign(datum/ptr_box/a, datum/ptr_box/b)
    *a?.ptr_g().ptr_g()?.p = b.x

/proc/ptr_op_safe_list_read(datum/ptr_box/a)
    return *a?.L[1]

#ifdef HAS_CALL_DEREF
/proc/ptr_op_safe_list_assign(datum/ptr_box/a, datum/ptr_box/b)
    *a?.L[1] = b.x

/proc/ptr_op_safe_list_val_assign(datum/ptr_box/a, datum/ptr_box/b)
    return (*a?.L[1] = b.x)

/proc/ptr_op_safe_list_del(datum/ptr_box/a)
    del *a?.L[1]
#endif

/proc/ptr_op_sidx_read(list/L)
    return *L?[1]

/proc/ptr_op_sidx_read_se(list/L)
    return *L?[ptr_idx_se(1)]

/proc/ptr_op_sidx_neg(list/L)
    return -*L?[1]

/proc/ptr_op_sidx_not(list/L)
    return !*L?[1]

/proc/ptr_op_sidx_assoc_read(list/A)
    return *A?["k"]

/proc/ptr_op_sidx_obj_read(datum/ptr_box/a)
    return *a?.L?[1]

/proc/ptr_op_nested_read(datum/ptr_box/a)
    return *(*a?.pp)

/proc/ptr_op_nested_cond(datum/ptr_box/a)
    if(*(*a?.pp))
        return 1
    return 0

#ifdef HAS_CALL_DEREF
/proc/ptr_op_nested_assign(datum/ptr_box/a, datum/ptr_box/b)
    *(*a?.pp) = b.x

/proc/ptr_op_nested_val_assign(datum/ptr_box/a, datum/ptr_box/b)
    return (*(*a?.pp) = b.x)
#endif

/proc/ptr_op_nested_hop_read(datum/ptr_box/a)
    return *(*a?.o.pp)

#ifdef HAS_POINTER_UPDATES
/proc/ptr_op_safe_list_add(datum/ptr_box/a, datum/ptr_box/b)
    *a?.L[1] += b.x

/proc/ptr_op_safe_list_val_add(datum/ptr_box/a, datum/ptr_box/b)
    return (*a?.L[1] += b.x)

/proc/ptr_op_safe_list_into(datum/ptr_box/a, datum/ptr_box/b)
    *a?.L[1] := b.x

/proc/ptr_op_safe_list_or(datum/ptr_box/a, datum/ptr_box/b)
    return (*a?.L[1] ||= ptr_rhs_se(b))

/proc/ptr_op_safe_list_and(datum/ptr_box/a, datum/ptr_box/b)
    return (*a?.L[1] &&= ptr_rhs_se(b))

/proc/ptr_op_safe_list_inc(datum/ptr_box/a)
    return (*a?.L[1])++

/proc/ptr_op_colon_list_assign(u, datum/ptr_box/b)
    *u?:L[1] = b.x

/proc/ptr_op_colon_list_add(u, datum/ptr_box/b)
    *u?:L[1] += b.x

/proc/ptr_op_safe_list2d_read(datum/ptr_box/a)
    return *a?.L[1][2]

/proc/ptr_op_safe_list2d_add(datum/ptr_box/a, datum/ptr_box/b)
    *a?.L[1][2] += b.x

/proc/ptr_op_sidx_assign(list/L, datum/ptr_box/b)
    *L?[1] = b.x

/proc/ptr_op_sidx_val_assign(list/L, datum/ptr_box/b)
    return (*L?[1] = ptr_rhs_se(b))

/proc/ptr_op_sidx_add(list/L, datum/ptr_box/b)
    *L?[1] += ptr_rhs_se(b)

/proc/ptr_op_sidx_into(list/L, datum/ptr_box/b)
    *L?[1] := b.x

/proc/ptr_op_sidx_or(list/L, datum/ptr_box/b)
    return (*L?[1] ||= ptr_rhs_se(b))

/proc/ptr_op_sidx_and(list/L, datum/ptr_box/b)
    return (*L?[1] &&= ptr_rhs_se(b))

/proc/ptr_op_sidx_inc(list/L)
    return (*L?[1])++

/proc/ptr_op_sidx_del(list/L)
    del *L?[1]

/proc/ptr_op_call_deref_read(datum/ptr_box/a)
    return *a?.ptr_gp()

/proc/ptr_op_call_deref_neg(datum/ptr_box/a)
    return -*a?.ptr_gp()

/proc/ptr_op_call_deref_assign(datum/ptr_box/a, datum/ptr_box/b)
    *a?.ptr_gp() = b.x

/proc/ptr_op_call_deref_add(datum/ptr_box/a, datum/ptr_box/b)
    *a?.ptr_gp() += b.x

/proc/ptr_op_call_deref_arg_assign(datum/ptr_box/a, datum/ptr_box/b)
    *a?.ptr_gp(b.x) = b.x

/proc/ptr_op_call_deref_hop(datum/ptr_box/a)
    return *a?.o.ptr_gp()

/proc/ptr_op_call_deref_double(datum/ptr_box/a)
    return *a?.o?.ptr_gp()

/proc/ptr_op_call_deref_chain(datum/ptr_box/a)
    return *a?.ptr_g()?.ptr_gp()

/proc/ptr_op_colon_call_deref(u)
    return *u?:ptr_gp()

/proc/ptr_op_hop_call_add(datum/ptr_box/a, datum/ptr_box/b)
    *a?.ptr_g().p += b.x

/proc/ptr_op_hop_call_or(datum/ptr_box/a, datum/ptr_box/b)
    return (*a?.ptr_g().p ||= b.x)

/proc/ptr_op_hop_call_inc(datum/ptr_box/a)
    return (*a?.ptr_g().p)++

/proc/ptr_op_hop_call_list_read(datum/ptr_box/a)
    return *a?.ptr_g().L[1]

/proc/ptr_op_nested_add(datum/ptr_box/a, datum/ptr_box/b)
    *(*a?.pp) += b.x

/proc/ptr_op_nested_val_add(datum/ptr_box/a, datum/ptr_box/b)
    return (*(*a?.pp) += b.x)

/proc/ptr_op_nested_into(datum/ptr_box/a, datum/ptr_box/b)
    *(*a?.pp) := b.x

/proc/ptr_op_nested_or(datum/ptr_box/a, datum/ptr_box/b)
    return (*(*a?.pp) ||= ptr_rhs_se(b))

/proc/ptr_op_nested_and(datum/ptr_box/a, datum/ptr_box/b)
    return (*(*a?.pp) &&= ptr_rhs_se(b))

/proc/ptr_op_nested_inc(datum/ptr_box/a)
    return (*(*a?.pp))++

/proc/ptr_op_nested_list_read(datum/ptr_box/a)
    return *(*a?.L[1])

/proc/ptr_op_nested_list_assign(datum/ptr_box/a, datum/ptr_box/b)
    *(*a?.L[1]) = b.x

/proc/ptr_op_nested_call_read(datum/ptr_box/a)
    return *(*a?.ptr_gp())

/proc/ptr_op_nested_call_assign(datum/ptr_box/a, datum/ptr_box/b)
    *(*a?.ptr_gp()) = b.x

/proc/ptr_op_nested3_read(datum/ptr_box/a)
    return *(*(*a?.pp))

/proc/ptr_op_nested3_assign(datum/ptr_box/a, datum/ptr_box/b)
    *(*(*a?.pp)) = b.x
#endif

/proc/ptr_sd_pre_inc_stmt(datum/ptr_box/a)
    ++a?.n

/proc/ptr_sd_pre_dec_stmt(datum/ptr_box/a)
    --a?.n

/proc/ptr_sd_pre_inc_val(datum/ptr_box/a)
    return ++a?.n

/proc/ptr_sd_pre_dec_val(datum/ptr_box/a)
    return --a?.n

/proc/ptr_sd_pre_inc_child(datum/ptr_box/a)
    return ++a?.o.n

/proc/ptr_sd_pre_dec_double(datum/ptr_box/a)
    return --a?.o?.n

/proc/ptr_sd_pre_inc_call(datum/ptr_box/a)
    return ++a?.ptr_g().n

/proc/ptr_sd_pre_inc_call_arg(datum/ptr_box/a, datum/ptr_box/b)
    return ++a?.ptr_g(b.x).n

/proc/ptr_sd_pre_inc_2call(datum/ptr_box/a)
    return ++a?.ptr_g().ptr_g()?.n

/proc/ptr_sd_pre_inc_list_se(datum/ptr_box/a)
    return ++a?.L[ptr_idx_se(1)]

/proc/ptr_sd_pre_inc_list_box(datum/ptr_box/a, datum/ptr_box/b)
    return ++a?.L[b.idx]

/proc/ptr_sd_pre_inc_neg(datum/ptr_box/a)
    return -++a?.n

/proc/ptr_sd_pre_inc_not(datum/ptr_box/a)
    return !++a?.n

/proc/ptr_sd_post_inc_stmt(datum/ptr_box/a)
    a?.n++

/proc/ptr_sd_post_dec_stmt(datum/ptr_box/a)
    a?.n--

/proc/ptr_sd_post_inc_val(datum/ptr_box/a)
    return a?.n++

/proc/ptr_sd_post_dec_val(datum/ptr_box/a)
    return a?.n--

/proc/ptr_sd_post_inc_child(datum/ptr_box/a)
    return a?.o.n++

/proc/ptr_sd_post_dec_double(datum/ptr_box/a)
    return a?.o?.n--

/proc/ptr_sd_post_inc_call(datum/ptr_box/a)
    return a?.ptr_g().n++

/proc/ptr_sd_post_inc_call_arg(datum/ptr_box/a, datum/ptr_box/b)
    return a?.ptr_g(b.x).n++

/proc/ptr_sd_post_dec_2call(datum/ptr_box/a)
    return a?.ptr_g().ptr_g()?.n--

/proc/ptr_sd_post_inc_list_se(datum/ptr_box/a)
    return a?.L[ptr_idx_se(1)]++

/proc/ptr_sd_post_inc_list_box(datum/ptr_box/a, datum/ptr_box/b)
    return a?.L[b.idx]++

/proc/ptr_sd_post_inc_neg(datum/ptr_box/a)
    return -a?.n++

/proc/ptr_sd_post_inc_not(datum/ptr_box/a)
    return !a?.n++

/proc/ptr_sd_post_dec_bnot(datum/ptr_box/a)
    return ~a?.n--

/proc/ptr_sc_pre_inc_stmt(u)
    ++u?:n

/proc/ptr_sc_pre_dec_stmt(u)
    --u?:n

/proc/ptr_sc_pre_inc_val(u)
    return ++u?:n

/proc/ptr_sc_pre_dec_val(u)
    return --u?:n

/proc/ptr_sc_pre_inc_child(u)
    return ++u?:o:n

/proc/ptr_sc_pre_dec_double(u)
    return --u?:o?:n

/proc/ptr_sc_pre_inc_call(u)
    return ++u?:ptr_g():n

/proc/ptr_sc_post_inc_stmt(u)
    u?:n++

/proc/ptr_sc_post_dec_stmt(u)
    u?:n--

/proc/ptr_sc_post_inc_val(u)
    return u?:n++

/proc/ptr_sc_post_dec_val(u)
    return u?:n--

/proc/ptr_sc_post_inc_child(u)
    return u?:o:n++

/proc/ptr_sc_post_dec_double(u)
    return u?:o?:n--

/proc/ptr_sc_post_inc_call(u)
    return u?:ptr_g():n++

/proc/ptr_si_pre_inc_stmt(list/L)
    ++L?[1]

/proc/ptr_si_pre_dec_stmt(list/L)
    --L?[1]

/proc/ptr_si_pre_inc_val(list/L)
    return ++L?[1]

/proc/ptr_si_pre_dec_val(list/L)
    return --L?[1]

/proc/ptr_si_pre_inc_se(list/L)
    return ++L?[ptr_idx_se(2)]

/proc/ptr_si_pre_inc_box(list/L, datum/ptr_box/b)
    return ++L?[ptr_idx_box(b)]

/proc/ptr_si_pre_inc_assoc(list/A)
    return ++A?["k"]

/proc/ptr_si_pre_inc_nested_obj(datum/ptr_box/a)
    return ++a?.L?[1]

/proc/ptr_si_pre_inc_2d(list/M)
    return ++M?[1][2]

/proc/ptr_si_post_inc_stmt(list/L)
    L?[1]++

/proc/ptr_si_post_dec_stmt(list/L)
    L?[1]--

/proc/ptr_si_post_inc_val(list/L)
    return L?[1]++

/proc/ptr_si_post_dec_val(list/L)
    return L?[1]--

/proc/ptr_si_post_inc_se(list/L)
    return L?[ptr_idx_se(2)]++

/proc/ptr_si_post_inc_box(list/L, datum/ptr_box/b)
    return L?[ptr_idx_box(b)]++

/proc/ptr_si_post_inc_assoc(list/A)
    return A?["k"]++

/proc/ptr_si_post_inc_nested_obj(datum/ptr_box/a)
    return a?.L?[1]++

/proc/ptr_si_post_inc_2d(list/M)
    return M?[1][2]++

/proc/ptr_case_safe_dot_assign_stmt()
    var/local_a = 10
    var/local_b = 200
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/b = new("B")
    a.p = &local_a
    a.x = 55
    b.p = &local_b
    b.x = 77

    ptr_op_safe_assign(a, b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(a.x, 55)
    CHECK_EQ(b.x, 77)

    var/datum/ptr_box/fa = new("FA")
    var/datum/ptr_box/fb = new("FB")
    fa.x = 12
    fb.x = 212
    a.p = &fa.x
    b.p = &fb.x
    ptr_op_safe_assign(a, b)
    CHECK_EQ(fa.x, 77)
    CHECK_EQ(fb.x, 212)

    var/list/la = list(14, 15)
    var/list/lb = list(214, 215)
    a.p = &la[1]
    b.p = &lb[1]
    ptr_op_safe_assign(a, b)
    CHECK_EQ(la[1], 77)
    CHECK_EQ(lb[1], 214)

    local_a = 10
    local_b = 200
    a.p = &local_a
    b.p = &local_b
    ptr_op_safe_assign(ptr_null_box(), b)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    ptr_op_safe_assign(ptr_null_box(), ptr_null_box())
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    a.p = null
    var/caught = 0
    try
        ptr_op_safe_assign(a, b)
    catch(var/exception/e)
        if(trimtext(e.name) == "bad pointer")
            caught = 1
    CHECK_EQ(caught, 1)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

/proc/ptr_case_safe_dot_assign_val()
    var/local_a = 10
    var/local_b = 200
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/b = new("B")
    a.p = &local_a
    b.p = &local_b
    b.x = 77

    var/r1 = ptr_op_safe_val_assign(a, b)
    CHECK_EQ(r1, 77)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    var/r2 = 999
    r2 = ptr_op_safe_val_assign(ptr_null_box(), b)
    CHECK_EQ(r2, null)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    a.p = null
    var/caught = 0
    try
        ptr_op_safe_val_assign(a, b)
    catch(var/exception/e)
        if(trimtext(e.name) == "bad pointer")
            caught = 1
    CHECK_EQ(caught, 1)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

/proc/ptr_case_safe_dot_add_stmt()
    var/local_a = 10
    var/local_b = 200
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/b = new("B")
    a.p = &local_a
    a.x = 55
    b.p = &local_b
    b.x = 77

    ptr_op_safe_add(a, b)
    CHECK_EQ(local_a, 87)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(a.x, 55)
    CHECK_EQ(b.x, 77)

    var/datum/ptr_box/fa = new("FA")
    var/datum/ptr_box/fb = new("FB")
    fa.x = 10
    fb.x = 200
    a.p = &fa.x
    b.p = &fb.x
    ptr_op_safe_add(a, b)
    CHECK_EQ(fa.x, 87)
    CHECK_EQ(fb.x, 200)

    local_a = 10
    local_b = 200
    a.p = &local_a
    b.p = &local_b
    ptr_op_safe_add(ptr_null_box(), b)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    ptr_op_safe_add(ptr_null_box(), ptr_null_box())
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    a.p = null
    var/caught = 0
    try
        ptr_op_safe_add(a, b)
    catch(var/exception/e)
        if(trimtext(e.name) == "bad pointer")
            caught = 1
    CHECK_EQ(caught, 1)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

/proc/ptr_case_safe_dot_add_val()
    var/local_a = 10
    var/local_b = 200
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/b = new("B")
    a.p = &local_a
    b.p = &local_b
    b.x = 77

    var/r1 = ptr_op_safe_val_add(a, b)
    CHECK_EQ(r1, 87)
    CHECK_EQ(local_a, 87)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    var/r2 = 999
    r2 = ptr_op_safe_val_add(ptr_null_box(), b)
    CHECK_EQ(r2, null)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    a.p = null
    var/caught = 0
    try
        ptr_op_safe_val_add(a, b)
    catch(var/exception/e)
        if(trimtext(e.name) == "bad pointer")
            caught = 1
    CHECK_EQ(caught, 1)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

/proc/ptr_case_safe_dot_temp_rhs()
    var/local_a = 10
    var/local_b = 200
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/b = new("B")
    a.p = &local_a
    b.p = &local_b
    b.x = 77

    ptr_op_safe_temp_assign(a, b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    ptr_op_safe_temp_assign(ptr_null_box(), b)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    ptr_op_safe_temp_add(a, b)
    CHECK_EQ(local_a, 87)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    ptr_op_safe_temp_add(ptr_null_box(), b)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    a.p = null
    var/c1 = 0
    try
        ptr_op_safe_temp_assign(a, b)
    catch(var/exception/e1)
        if(trimtext(e1.name) == "bad pointer")
            c1 = 1
    CHECK_EQ(c1, 1)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    var/c2 = 0
    try
        ptr_op_safe_temp_add(a, b)
    catch(var/exception/e2)
        if(trimtext(e2.name) == "bad pointer")
            c2 = 1
    CHECK_EQ(c2, 1)
    CHECK_EQ(local_b, 200)

/proc/ptr_case_safe_dot_read_outer_se()
    ptr_reset()
    var/local_a = 10
    var/local_b = 200
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/b = new("B")
    a.p = &local_a
    b.p = &local_b
    b.x = 77

    CHECK_EQ(ptr_op_safe_read(a), 10)
    var/rn = 999
    rn = ptr_op_safe_read(ptr_null_box())
    CHECK_EQ(rn, null)
    CHECK_EQ(ptr_op_safe_cond(a), 1)
    CHECK_EQ(ptr_op_safe_cond(ptr_null_box()), 0)

    CHECK_EQ(ptr_op_safe_neg(a), -10)
    CHECK_EQ(ptr_op_safe_not(a), 0)
    CHECK_EQ(ptr_op_safe_bnot(a), 16777205)
    local_a = 0
    CHECK_EQ(ptr_op_safe_cond(a), 0)
    CHECK_EQ(ptr_op_safe_not(a), 1)
    CHECK_EQ(ptr_op_safe_neg(ptr_null_box()), 0)
    CHECK_EQ(ptr_op_safe_not(ptr_null_box()), 1)
    CHECK_EQ(ptr_op_safe_bnot(ptr_null_box()), 16777215)

    ptr_reset()
    local_a = 0
    local_b = 200
    ptr_op_safe_assign_se(ptr_null_box(), b)
    CHECK_EQ(ptr_se_count, 0)
    CHECK_EQ(local_a, 0)
    CHECK_EQ(local_b, 200)

    ptr_reset()
    local_a = 0
    local_b = 200
    ptr_op_safe_assign_se(a, b)
    CHECK_EQ(ptr_se_count, 1)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)

    a.p = null
    var/caught = 0
    try
        ptr_op_safe_read(a)
    catch(var/exception/e)
        if(trimtext(e.name) == "bad pointer")
            caught = 1
    CHECK_EQ(caught, 1)

/proc/ptr_case_safe_dot_compounds()
    var/local_a = 100
    var/local_b = 200
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/b = new("B")
    a.p = &local_a
    b.p = &local_b

    b.x = 23
    ptr_op_safe_sub(a, b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)

    local_a = 6
    local_b = 200
    b.x = 7
    var/rmul = ptr_op_safe_val_mul(a, b)
    CHECK_EQ(rmul, 42)
    CHECK_EQ(local_a, 42)
    CHECK_EQ(local_b, 200)

    local_a = 6
    local_b = 200
    var/rmul_n = 999
    rmul_n = ptr_op_safe_val_mul(ptr_null_box(), b)
    CHECK_EQ(rmul_n, null)
    CHECK_EQ(local_a, 6)
    CHECK_EQ(local_b, 200)

    local_a = 84
    local_b = 200
    b.x = 4
    ptr_op_safe_div(a, b)
    CHECK_EQ(local_a, 21)
    CHECK_EQ(local_b, 200)

    local_a = 29
    local_b = 200
    b.x = 6
    ptr_op_safe_mod(a, b)
    CHECK_EQ(local_a, 5)
    CHECK_EQ(local_b, 200)

    local_a = 15
    local_b = 200
    b.x = 6
    ptr_op_safe_bitand(a, b)
    CHECK_EQ(local_a, 6)
    CHECK_EQ(local_b, 200)

    local_a = 8
    local_b = 200
    b.x = 5
    ptr_op_safe_bitor(a, b)
    CHECK_EQ(local_a, 13)
    CHECK_EQ(local_b, 200)

    local_a = 12
    local_b = 200
    b.x = 10
    ptr_op_safe_bitxor(a, b)
    CHECK_EQ(local_a, 6)
    CHECK_EQ(local_b, 200)

    local_a = 3
    local_b = 200
    b.x = 2
    ptr_op_safe_shl(a, b)
    CHECK_EQ(local_a, 12)
    CHECK_EQ(local_b, 200)

    local_a = 20
    local_b = 200
    b.x = 2
    ptr_op_safe_shr(a, b)
    CHECK_EQ(local_a, 5)
    CHECK_EQ(local_b, 200)

    local_a = 5
    local_b = 200
    ptr_op_safe_sub(ptr_null_box(), b)
    ptr_op_safe_shr(ptr_null_box(), b)
    CHECK_EQ(local_a, 5)
    CHECK_EQ(local_b, 200)

/proc/ptr_case_safe_dot_assign_into()
    var/local_a = 10
    var/local_b = 200
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/b = new("B")
    a.p = &local_a
    b.p = &local_b
    b.x = 77

    ptr_op_safe_assign_into(a, b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    var/r1 = ptr_op_safe_val_assign_into(a, b)
    CHECK_EQ(r1, 77)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    ptr_op_safe_assign_into(ptr_null_box(), b)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    var/r2 = 999
    r2 = ptr_op_safe_val_assign_into(ptr_null_box(), b)
    CHECK_EQ(r2, null)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    a.p = null
    var/caught = 0
    try
        ptr_op_safe_assign_into(a, b)
    catch(var/exception/e)
        if(trimtext(e.name) == "bad pointer")
            caught = 1
    CHECK_EQ(caught, 1)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

/proc/ptr_case_safe_dot_logical_or()
    var/local_a = 0
    var/local_b = 200
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/b = new("B")
    a.p = &local_a
    b.p = &local_b
    b.x = 77

    local_a = 0
    local_b = 200
    ptr_op_safe_or_stmt(a, b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    ptr_op_safe_or_stmt(a, b)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)
    local_a = 0
    local_b = 200
    ptr_op_safe_or_stmt(ptr_null_box(), b)
    CHECK_EQ(local_a, 0)
    CHECK_EQ(local_b, 200)

    local_a = 0
    local_b = 200
    CHECK_EQ(ptr_op_safe_or_val(a, b), 77)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    CHECK_EQ(ptr_op_safe_or_val(a, b), 10)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)
    local_a = 0
    local_b = 200
    var/rn = 999
    rn = ptr_op_safe_or_val(ptr_null_box(), b)
    CHECK_EQ(rn, null)
    CHECK_EQ(local_a, 0)
    CHECK_EQ(local_b, 200)

    ptr_reset()
    local_a = 10
    local_b = 200
    CHECK_EQ(ptr_op_safe_or_se(a, b), 10)
    CHECK_EQ(ptr_se_count, 0)
    CHECK_EQ(local_b, 200)
    ptr_reset()
    local_a = 0
    local_b = 200
    CHECK_EQ(ptr_op_safe_or_se(ptr_null_box(), b), null)
    CHECK_EQ(ptr_se_count, 0)
    CHECK_EQ(local_b, 200)
    ptr_reset()
    local_a = 0
    local_b = 200
    CHECK_EQ(ptr_op_safe_or_se(a, b), 77)
    CHECK_EQ(ptr_se_count, 1)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)

/proc/ptr_case_safe_dot_logical_and()
    var/local_a = 10
    var/local_b = 200
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/b = new("B")
    a.p = &local_a
    b.p = &local_b
    b.x = 77

    local_a = 10
    local_b = 200
    ptr_op_safe_and_stmt(a, b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    local_a = 0
    local_b = 200
    ptr_op_safe_and_stmt(a, b)
    CHECK_EQ(local_a, 0)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    ptr_op_safe_and_stmt(ptr_null_box(), b)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    CHECK_EQ(ptr_op_safe_and_val(a, b), 77)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    local_a = 0
    local_b = 200
    CHECK_EQ(ptr_op_safe_and_val(a, b), 0)
    CHECK_EQ(local_a, 0)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    var/rn = 999
    rn = ptr_op_safe_and_val(ptr_null_box(), b)
    CHECK_EQ(rn, null)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    ptr_reset()
    local_a = 0
    local_b = 200
    CHECK_EQ(ptr_op_safe_and_se(a, b), 0)
    CHECK_EQ(ptr_se_count, 0)
    CHECK_EQ(local_b, 200)
    ptr_reset()
    local_a = 10
    local_b = 200
    CHECK_EQ(ptr_op_safe_and_se(ptr_null_box(), b), null)
    CHECK_EQ(ptr_se_count, 0)
    CHECK_EQ(local_b, 200)
    ptr_reset()
    local_a = 10
    local_b = 200
    CHECK_EQ(ptr_op_safe_and_se(a, b), 77)
    CHECK_EQ(ptr_se_count, 1)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)

/proc/ptr_case_safe_dot_deref_inc_dec()
    var/local_a = 10
    var/datum/ptr_box/a = new("A")
    a.p = &local_a

    ptr_op_safe_deref_post_inc_stmt(a)
    CHECK_EQ(local_a, 11)
    local_a = 11
    ptr_op_safe_deref_pre_dec_stmt(a)
    CHECK_EQ(local_a, 10)
    local_a = 10
    CHECK_EQ(ptr_op_safe_deref_post_inc_val(a), 10)
    CHECK_EQ(local_a, 11)
    local_a = 11
    CHECK_EQ(ptr_op_safe_deref_pre_inc_val(a), 12)
    CHECK_EQ(local_a, 12)

    local_a = 12
    ptr_op_safe_deref_post_inc_stmt(ptr_null_box())
    ptr_op_safe_deref_pre_dec_stmt(ptr_null_box())
    var/r1 = 999
    r1 = ptr_op_safe_deref_post_inc_val(ptr_null_box())
    var/r2 = 999
    r2 = ptr_op_safe_deref_pre_inc_val(ptr_null_box())
    CHECK_EQ(r1, null)
    CHECK_EQ(r2, null)
    CHECK_EQ(local_a, 12)

    local_a = 12
    a.p = null
    var/caught = 0
    try
        ptr_op_safe_deref_post_inc_stmt(a)
    catch(var/exception/e)
        if(trimtext(e.name) == "bad pointer")
            caught = 1
    CHECK_EQ(caught, 1)
    CHECK_EQ(local_a, 12)

/proc/ptr_case_safe_src_and_del()
    var/local_a = 10
    var/local_o = 30
    var/local_b = 200
    var/datum/ptr_box/a = new("A", 10)
    var/datum/ptr_box/ao = new("AO", 20)
    var/datum/ptr_box/b = new("B", 300)
    a.p = &local_a
    a.o = ao
    ao.p = &local_o
    b.p = &local_b
    b.x = 77

    a.ptr_m_safe_src_assign(b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    a.ptr_m_safe_src_add(b)
    CHECK_EQ(local_a, 87)
    CHECK_EQ(local_b, 200)

    local_o = 30
    local_b = 200
    a.ptr_m_safe_o_assign(b)
    CHECK_EQ(local_o, 77)
    CHECK_EQ(local_b, 200)
    local_o = 30
    local_b = 200
    a.ptr_m_safe_o_add(b)
    CHECK_EQ(local_o, 107)
    CHECK_EQ(local_b, 200)
    local_o = 0
    local_b = 200
    CHECK_EQ(a.ptr_m_safe_o_or(b), 77)
    CHECK_EQ(local_o, 77)
    CHECK_EQ(local_b, 200)
    local_o = 55
    local_b = 200
    CHECK_EQ(a.ptr_m_safe_o_or(b), 55)
    CHECK_EQ(local_o, 55)
    CHECK_EQ(local_b, 200)
    local_o = 55
    local_b = 200
    CHECK_EQ(a.ptr_m_safe_o_and(b), 77)
    CHECK_EQ(local_o, 77)
    CHECK_EQ(local_b, 200)
    local_o = 0
    local_b = 200
    CHECK_EQ(a.ptr_m_safe_o_and(b), 0)
    CHECK_EQ(local_o, 0)
    CHECK_EQ(local_b, 200)

    local_o = 30
    local_b = 200
    a.o = null
    a.ptr_m_safe_o_assign(b)
    a.ptr_m_safe_o_add(b)
    CHECK_EQ(a.ptr_m_safe_o_or(b), null)
    CHECK_EQ(a.ptr_m_safe_o_and(b), null)
    CHECK_EQ(local_o, 30)
    CHECK_EQ(local_b, 200)
    a.n = 10
    CHECK_EQ(a.ptr_m_safe_src_pre_inc(), 11)
    CHECK_EQ(a.n, 11)
    CHECK_EQ(a.ptr_m_safe_src_post_dec(), 11)
    CHECK_EQ(a.n, 10)

    ptr_reset()
    var/datum/ptr_mark/m1 = new("SM1")
    var/datum/ptr_mark/m2 = new("SM2")
    var/datum/ptr_mark/m3 = new("SM3")
    var/datum/ptr_mark/keep = new("SKEEP")
    a.o = null
    ptr_op_safe_del(ptr_null_box())
    ptr_op_safe_del_hop(ptr_null_box())
    ptr_op_safe_del_double(ptr_null_box())
    ptr_op_safe_del_double(a)
    CHECK_EQ(ptr_del_count, 0)

    a.p = &m1
    a.o = ao
    ao.p = &m2
    b.p = &keep
    ptr_op_safe_del(a)
    ptr_op_safe_del_hop(a)
    ao.p = &m3
    ptr_op_safe_del_double(a)
    CHECK_EQ(m1, null)
    CHECK_EQ(m2, null)
    CHECK_EQ(m3, null)
    CHECK_EQ(ptr_del_count, 3)
    CHECK_EQ(keep.id, "SKEEP")

/proc/ptr_case_safe_colon_assign_add()
    ptr_reset()
    var/local_a = 10
    var/local_b = 200
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/b = new("B")
    a.p = &local_a
    b.p = &local_b
    b.x = 77

    CHECK_EQ(ptr_op_colon_read(a), 10)
    CHECK_EQ(ptr_op_colon_read(ptr_null_box()), null)
    CHECK_EQ(ptr_op_colon_neg(a), -10)
    CHECK_EQ(ptr_op_colon_not(a), 0)
    CHECK_EQ(ptr_op_colon_neg(ptr_null_box()), 0)
    CHECK_EQ(ptr_op_colon_not(ptr_null_box()), 1)

    ptr_op_colon_assign(a, b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    CHECK_EQ(ptr_op_colon_val_assign(a, b), 77)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)

    ptr_reset()
    local_a = 10
    local_b = 200
    ptr_op_colon_assign(ptr_null_box(), b)
    CHECK_EQ(ptr_op_colon_val_assign(ptr_null_box(), b), null)
    ptr_op_colon_assign_se(ptr_null_box(), b)
    CHECK_EQ(ptr_se_count, 0)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    ptr_op_colon_add(a, b)
    CHECK_EQ(local_a, 87)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    CHECK_EQ(ptr_op_colon_val_add(a, b), 87)
    CHECK_EQ(local_a, 87)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    ptr_op_colon_add(ptr_null_box(), b)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    a.p = null
    var/caught = 0
    try
        ptr_op_colon_assign(a, b)
    catch(var/exception/e)
        if(trimtext(e.name) == "bad pointer")
            caught = 1
    CHECK_EQ(caught, 1)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

/proc/ptr_case_safe_colon_into_logical_del()
    ptr_reset()
    var/local_a = 10
    var/local_b = 200
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/b = new("B")
    a.p = &local_a
    b.p = &local_b
    b.x = 77

    ptr_op_colon_into(a, b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    ptr_op_colon_into(ptr_null_box(), b)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    ptr_reset()
    local_a = 0
    local_b = 200
    CHECK_EQ(ptr_op_colon_or_val(ptr_null_box(), b), null)
    CHECK_EQ(ptr_se_count, 0)
    CHECK_EQ(local_b, 200)
    ptr_reset()
    local_a = 0
    local_b = 200
    CHECK_EQ(ptr_op_colon_or_val(a, b), 77)
    CHECK_EQ(ptr_se_count, 1)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    ptr_reset()
    local_a = 55
    local_b = 200
    CHECK_EQ(ptr_op_colon_or_val(a, b), 55)
    CHECK_EQ(ptr_se_count, 0)
    CHECK_EQ(local_a, 55)
    CHECK_EQ(local_b, 200)

    ptr_reset()
    local_a = 0
    local_b = 200
    CHECK_EQ(ptr_op_colon_and_val(a, b), 0)
    CHECK_EQ(ptr_se_count, 0)
    CHECK_EQ(local_b, 200)
    ptr_reset()
    local_a = 10
    local_b = 200
    CHECK_EQ(ptr_op_colon_and_val(ptr_null_box(), b), null)
    CHECK_EQ(ptr_se_count, 0)
    CHECK_EQ(local_b, 200)
    ptr_reset()
    local_a = 10
    local_b = 200
    CHECK_EQ(ptr_op_colon_and_val(a, b), 77)
    CHECK_EQ(ptr_se_count, 1)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)

    local_a = 10
    CHECK_EQ(ptr_op_colon_deref_inc(a), 10)
    CHECK_EQ(local_a, 11)
    local_a = 10
    CHECK_EQ(ptr_op_colon_deref_inc(ptr_null_box()), null)
    CHECK_EQ(local_a, 10)

    ptr_reset()
    local_b = 200
    var/datum/ptr_mark/m = new("CM1")
    ptr_op_colon_del(ptr_null_box())
    CHECK_EQ(ptr_del_count, 0)
    a.p = &m
    ptr_op_colon_del(a)
    CHECK_EQ(m, null)
    CHECK_EQ(ptr_del_count, 1)
    CHECK_EQ(local_b, 200)

/proc/ptr_case_safe_hop_dot()
    var/local_a = 10
    var/local_o = 30
    var/local_b = 200
    var/local_bo = 230
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/ao = new("AO")
    var/datum/ptr_box/b = new("B")
    var/datum/ptr_box/bo = new("BO")
    a.p = &local_a
    a.o = ao
    ao.p = &local_o
    b.p = &local_b
    b.x = 77
    b.o = bo
    bo.p = &local_bo

    CHECK_EQ(ptr_op_hop_dot_read(a), 30)
    CHECK_EQ(ptr_op_hop_dot_read(ptr_null_box()), null)

    ptr_op_hop_dot_assign(a, b)
    CHECK_EQ(local_o, 77)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)

    local_o = 30
    local_a = 10
    local_b = 200
    local_bo = 230
    CHECK_EQ(ptr_op_hop_dot_val_assign(a, b), 77)
    CHECK_EQ(local_o, 77)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)

    local_o = 30
    local_b = 200
    local_bo = 230
    ptr_op_hop_dot_add(a, b)
    CHECK_EQ(local_o, 107)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)

    local_o = 30
    local_b = 200
    local_bo = 230
    ptr_op_hop_dot_into(a, b)
    CHECK_EQ(local_o, 77)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)

    local_o = 0
    local_b = 200
    local_bo = 230
    CHECK_EQ(ptr_op_hop_dot_or(a, b), 77)
    CHECK_EQ(local_o, 77)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)
    local_o = 55
    local_b = 200
    local_bo = 230
    CHECK_EQ(ptr_op_hop_dot_or(a, b), 55)
    CHECK_EQ(local_o, 55)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)
    local_o = 55
    local_b = 200
    local_bo = 230
    CHECK_EQ(ptr_op_hop_dot_and(a, b), 77)
    CHECK_EQ(local_o, 77)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)
    local_o = 0
    local_b = 200
    local_bo = 230
    CHECK_EQ(ptr_op_hop_dot_and(a, b), 0)
    CHECK_EQ(local_o, 0)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)

    local_a = 10
    local_o = 30
    local_b = 200
    local_bo = 230
    ptr_op_hop_dot_assign(ptr_null_box(), b)
    CHECK_EQ(local_o, 30)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)

    local_a = 10
    local_o = 30
    local_b = 200
    local_bo = 230
    a.o = null
    var/caught = 0
    try
        ptr_op_hop_dot_assign(a, b)
    catch(var/exception/e)
        if(trimtext(e.name) == "Cannot read null.p")
            caught = 1
    CHECK_EQ(caught, 1)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)

/proc/ptr_case_safe_hop_double_safe()
    var/local_a = 10
    var/local_o = 30
    var/local_b = 200
    var/local_bo = 230
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/ao = new("AO")
    var/datum/ptr_box/b = new("B")
    var/datum/ptr_box/bo = new("BO")
    a.p = &local_a
    a.o = ao
    ao.p = &local_o
    b.p = &local_b
    b.x = 77
    b.o = bo
    bo.p = &local_bo

    CHECK_EQ(ptr_op_hop_safe_read(a), 30)
    ptr_op_hop_safe_assign(a, b)
    CHECK_EQ(local_o, 77)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)

    local_o = 30
    local_b = 200
    local_bo = 230
    CHECK_EQ(ptr_op_hop_safe_val_assign(a, b), 77)
    CHECK_EQ(local_o, 77)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)

    local_o = 30
    local_b = 200
    local_bo = 230
    ptr_op_hop_safe_add(a, b)
    CHECK_EQ(local_o, 107)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)

    local_o = 30
    local_b = 200
    local_bo = 230
    ptr_op_hop_safe_into(a, b)
    CHECK_EQ(local_o, 77)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)

    local_o = 0
    local_b = 200
    local_bo = 230
    CHECK_EQ(ptr_op_hop_safe_or(a, b), 77)
    CHECK_EQ(local_o, 77)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)
    local_o = 55
    local_b = 200
    local_bo = 230
    CHECK_EQ(ptr_op_hop_safe_or(a, b), 55)
    CHECK_EQ(local_o, 55)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)
    local_o = 55
    local_b = 200
    local_bo = 230
    CHECK_EQ(ptr_op_hop_safe_and(a, b), 77)
    CHECK_EQ(local_o, 77)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)
    local_o = 0
    local_b = 200
    local_bo = 230
    CHECK_EQ(ptr_op_hop_safe_and(a, b), 0)
    CHECK_EQ(local_o, 0)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)

    local_o = 30
    local_b = 200
    local_bo = 230
    ptr_op_hop_tail_safe_assign(a, b)
    CHECK_EQ(local_o, 77)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)

    local_o = 77
    CHECK_EQ(ptr_op_hop_tail_safe_inc(a), 77)
    CHECK_EQ(local_o, 78)

    local_a = 10
    local_o = 30
    local_b = 200
    local_bo = 230
    CHECK_EQ(ptr_op_hop_safe_read(ptr_null_box()), null)
    ptr_op_hop_safe_assign(ptr_null_box(), b)
    a.o = null
    CHECK_EQ(ptr_op_hop_safe_read(a), null)
    ptr_op_hop_safe_assign(a, b)
    CHECK_EQ(ptr_op_hop_safe_val_assign(a, b), null)
    ptr_op_hop_safe_add(a, b)
    ptr_op_hop_safe_into(a, b)
    CHECK_EQ(ptr_op_hop_safe_or(a, b), null)
    CHECK_EQ(ptr_op_hop_safe_and(a, b), null)
    ptr_op_hop_tail_safe_assign(a, b)
    CHECK_EQ(ptr_op_hop_tail_safe_inc(a), null)

    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_o, 30)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)

/proc/ptr_case_safe_hop_colon_and_call()
    ptr_reset()
    var/local_a = 10
    var/local_o = 30
    var/local_oo = 40
    var/local_b = 200
    var/local_bo = 230
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/ao = new("AO")
    var/datum/ptr_box/aoo = new("AOO")
    var/datum/ptr_box/b = new("B")
    var/datum/ptr_box/bo = new("BO")
    a.p = &local_a
    a.o = ao
    ao.p = &local_o
    ao.o = aoo
    aoo.p = &local_oo
    b.p = &local_b
    b.x = 77
    b.o = bo
    bo.p = &local_bo

    ptr_op_hop_colon_assign(a, b)
    CHECK_EQ(local_o, 77)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)

    local_o = 30
    local_b = 200
    local_bo = 230
    ptr_op_hop_safecolon_assign(a, b)
    CHECK_EQ(local_o, 77)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)

    local_o = 30
    local_b = 200
    local_bo = 230
    ptr_op_hop_safecolon_add(a, b)
    CHECK_EQ(local_o, 107)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)

    local_o = 107
    local_b = 200
    local_bo = 230
    CHECK_EQ(ptr_op_colon_double_read(a), 107)
    ptr_op_colon_double_assign(a, b)
    CHECK_EQ(local_o, 77)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)

    local_o = 30
    local_oo = 40
    local_b = 200
    local_bo = 230
    CHECK_EQ(ptr_op_hop_call_read(a), 30)

    CHECK_EQ(ptr_op_hop_2call_read(a), 40)
    local_oo = 40
    local_b = 200
    local_bo = 230
    ptr_op_hop_2call_assign(a, b)
    CHECK_EQ(local_oo, 77)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)
    CHECK_EQ(ptr_call_count, 5)

    ptr_reset()
    local_a = 10
    local_o = 30
    local_oo = 40
    local_b = 200
    local_bo = 230
    ptr_op_hop_colon_assign(ptr_null_box(), b)
    ptr_op_hop_safecolon_assign(ptr_null_box(), b)
    ptr_op_colon_double_assign(ptr_null_box(), b)
    ptr_op_hop_2call_assign(ptr_null_box(), b)
    CHECK_EQ(ptr_call_count, 0)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_o, 30)
    CHECK_EQ(local_oo, 40)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)

    local_a = 10
    local_o = 30
    local_b = 200
    local_bo = 230
    a.o = null
    ptr_op_hop_safecolon_assign(a, b)
    CHECK_EQ(ptr_op_colon_double_read(a), null)
    CHECK_EQ(local_o, 30)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)

    local_a = 10
    local_o = 30
    local_b = 200
    local_bo = 230
    var/caught = 0
    try
        ptr_op_hop_colon_assign(a, b)
    catch(var/exception/e)
        if(trimtext(e.name) == "Cannot read null.p")
            caught = 1
    CHECK_EQ(caught, 1)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)

#ifdef HAS_CALL_DEREF
/proc/ptr_case_safe_hop_colon_and_call_call_deref()
    ptr_reset()
    var/local_a = 10
    var/local_o = 30
    var/local_b = 200
    var/local_bo = 230
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/ao = new("AO")
    var/datum/ptr_box/b = new("B")
    var/datum/ptr_box/bo = new("BO")
    a.p = &local_a
    a.o = ao
    ao.p = &local_o
    b.p = &local_b
    b.x = 77
    b.o = bo
    bo.p = &local_bo

    ptr_op_hop_call_assign(a, b)
    CHECK_EQ(local_o, 77)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)

    local_o = 30
    local_b = 200
    local_bo = 230
    ptr_op_hop_call_arg_assign(a, b)
    CHECK_EQ(local_o, 77)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)
    CHECK_EQ(ptr_call_count, 2)

    ptr_reset()
    local_a = 10
    local_o = 30
    local_b = 200
    local_bo = 230
    ptr_op_hop_call_assign(ptr_null_box(), b)
    CHECK_EQ(ptr_call_count, 0)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_o, 30)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)
#endif

/proc/ptr_case_safe_list_read_assign()
    ptr_reset()
    var/local_a = 10
    var/datum/ptr_box/a = new("A")
    a.L = list(&local_a)
    var/list/L = list(&local_a)
    var/list/A = list("k" = &local_a)

    CHECK_EQ(ptr_op_safe_list_read(a), 10)
    CHECK_EQ(ptr_op_safe_list_read(ptr_null_box()), null)
    CHECK_EQ(local_a, 10)

    ptr_reset()
    CHECK_EQ(ptr_op_sidx_read(L), 10)
    CHECK_EQ(ptr_op_sidx_read(ptr_null_list()), null)
    CHECK_EQ(ptr_op_sidx_read_se(ptr_null_list()), null)
    CHECK_EQ(ptr_se_count, 0)
    ptr_reset()
    CHECK_EQ(ptr_op_sidx_read_se(L), 10)
    CHECK_EQ(ptr_se_count, 1)
    CHECK_EQ(ptr_op_sidx_neg(L), -10)
    CHECK_EQ(ptr_op_sidx_not(L), 0)
    CHECK_EQ(ptr_op_sidx_neg(ptr_null_list()), 0)
    CHECK_EQ(ptr_op_sidx_not(ptr_null_list()), 1)
    CHECK_EQ(ptr_op_sidx_assoc_read(A), 10)
    CHECK_EQ(ptr_op_sidx_assoc_read(ptr_null_list()), null)
    CHECK_EQ(ptr_op_sidx_obj_read(a), 10)
    CHECK_EQ(ptr_op_sidx_obj_read(ptr_null_box()), null)
    var/datum/ptr_box/empty = new("E")
    CHECK_EQ(ptr_op_sidx_obj_read(empty), null)

#ifdef HAS_CALL_DEREF
/proc/ptr_case_safe_list_read_assign_call_deref()
    ptr_reset()
    var/local_a = 10
    var/local_b = 200
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/b = new("B")
    a.L = list(&local_a)
    b.p = &local_b
    b.L = list(&local_b)
    b.x = 77

    ptr_op_safe_list_assign(a, b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    CHECK_EQ(ptr_op_safe_list_val_assign(a, b), 77)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    ptr_op_safe_list_assign(ptr_null_box(), b)
    CHECK_EQ(ptr_op_safe_list_val_assign(ptr_null_box(), b), null)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    ptr_reset()
    var/datum/ptr_mark/m = new("LM1")
    ptr_op_safe_list_del(ptr_null_box())
    CHECK_EQ(ptr_del_count, 0)
    a.L = list(&m)
    ptr_op_safe_list_del(a)
    CHECK_EQ(m, null)
    CHECK_EQ(ptr_del_count, 1)

    local_a = 10
    local_b = 200
    a.L = list(null)
    var/caught = 0
    try
        ptr_op_safe_list_assign(a, b)
    catch(var/exception/e)
        if(trimtext(e.name) == "bad pointer")
            caught = 1
    CHECK_EQ(caught, 1)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)
#endif

/proc/ptr_case_safe_nested_read_assign()
    var/local_a = 10
    var/local_o = 30
    var/ptr_a = &local_a
    var/ptr_o = &local_o
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/ao = new("AO")
    a.pp = &ptr_a
    a.o = ao
    ao.pp = &ptr_o

    CHECK_EQ(ptr_op_nested_read(a), 10)
    CHECK_EQ(ptr_op_nested_read(ptr_null_box()), null)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(*ptr_a, 10)
    CHECK_EQ(ptr_op_nested_hop_read(a), 30)
    CHECK_EQ(local_o, 30)
    CHECK_EQ(*ptr_o, 30)
    CHECK_EQ(ptr_op_nested_cond(a), 1)
    CHECK_EQ(ptr_op_nested_cond(ptr_null_box()), 0)

#ifdef HAS_CALL_DEREF
/proc/ptr_case_safe_nested_read_assign_call_deref()
    var/local_a = 10
    var/local_b = 200
    var/ptr_a = &local_a
    var/ptr_b = &local_b
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/b = new("B")
    a.pp = &ptr_a
    b.pp = &ptr_b
    b.p = &local_b
    b.x = 77

    ptr_op_nested_assign(a, b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(*ptr_a, 77)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(*ptr_b, 200)

    local_a = 10
    local_b = 200
    CHECK_EQ(ptr_op_nested_val_assign(a, b), 77)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    ptr_op_nested_assign(ptr_null_box(), b)
    CHECK_EQ(ptr_op_nested_val_assign(ptr_null_box(), b), null)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    a.pp = null
    var/c1 = 0
    try
        ptr_op_nested_assign(a, b)
    catch(var/exception/e1)
        if(trimtext(e1.name) == "bad pointer")
            c1 = 1
    CHECK_EQ(c1, 1)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    var/null_inner = null
    a.pp = &null_inner
    var/c2 = 0
    try
        ptr_op_nested_assign(a, b)
    catch(var/exception/e2)
        if(trimtext(e2.name) == "bad pointer")
            c2 = 1
    CHECK_EQ(c2, 1)
    CHECK_EQ(null_inner, null)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(*ptr_b, 200)
#endif

#ifdef HAS_POINTER_UPDATES
/proc/ptr_case_safe_list_updates()
    ptr_reset()
    var/local_a = 10
    var/local_2d = 40
    var/local_b = 200
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/b = new("B")
    a.L = list(&local_a)
    b.p = &local_b
    b.L = list(&local_b)
    b.x = 77

    ptr_op_safe_list_add(a, b)
    CHECK_EQ(local_a, 87)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    CHECK_EQ(ptr_op_safe_list_val_add(a, b), 87)
    CHECK_EQ(local_a, 87)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    ptr_op_safe_list_into(a, b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    ptr_op_safe_list_into(ptr_null_box(), b)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    ptr_reset()
    local_a = 0
    local_b = 200
    CHECK_EQ(ptr_op_safe_list_or(ptr_null_box(), b), null)
    CHECK_EQ(ptr_se_count, 0)
    CHECK_EQ(local_b, 200)
    ptr_reset()
    local_a = 0
    local_b = 200
    CHECK_EQ(ptr_op_safe_list_or(a, b), 77)
    CHECK_EQ(ptr_se_count, 1)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    ptr_reset()
    local_a = 55
    local_b = 200
    CHECK_EQ(ptr_op_safe_list_or(a, b), 55)
    CHECK_EQ(ptr_se_count, 0)
    CHECK_EQ(local_a, 55)
    CHECK_EQ(local_b, 200)

    ptr_reset()
    local_a = 0
    local_b = 200
    CHECK_EQ(ptr_op_safe_list_and(a, b), 0)
    CHECK_EQ(ptr_se_count, 0)
    CHECK_EQ(local_b, 200)
    ptr_reset()
    local_a = 10
    local_b = 200
    CHECK_EQ(ptr_op_safe_list_and(ptr_null_box(), b), null)
    CHECK_EQ(ptr_se_count, 0)
    CHECK_EQ(local_b, 200)
    ptr_reset()
    local_a = 10
    local_b = 200
    CHECK_EQ(ptr_op_safe_list_and(a, b), 77)
    CHECK_EQ(ptr_se_count, 1)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)

    local_a = 10
    CHECK_EQ(ptr_op_safe_list_inc(a), 10)
    CHECK_EQ(local_a, 11)
    local_a = 10
    CHECK_EQ(ptr_op_safe_list_inc(ptr_null_box()), null)
    CHECK_EQ(local_a, 10)

    local_a = 10
    local_b = 200
    ptr_op_colon_list_assign(a, b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    ptr_op_colon_list_add(a, b)
    CHECK_EQ(local_a, 87)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    ptr_op_colon_list_assign(ptr_null_box(), b)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    local_2d = 40
    local_b = 200
    a.L = list(list(0, &local_2d))
    CHECK_EQ(ptr_op_safe_list2d_read(a), 40)
    ptr_op_safe_list2d_add(a, b)
    CHECK_EQ(local_2d, 117)
    CHECK_EQ(local_b, 200)

    ptr_reset()
    local_a = 10
    local_b = 200
    var/list/L = list(&local_a)
    ptr_op_sidx_assign(L, b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    ptr_reset()
    local_a = 10
    local_b = 200
    CHECK_EQ(ptr_op_sidx_val_assign(ptr_null_list(), b), null)
    CHECK_EQ(ptr_se_count, 0)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)
    ptr_reset()
    local_a = 10
    local_b = 200
    CHECK_EQ(ptr_op_sidx_val_assign(L, b), 77)
    CHECK_EQ(ptr_se_count, 1)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    ptr_reset()
    local_a = 10
    local_b = 200
    ptr_op_sidx_add(L, b)
    CHECK_EQ(ptr_se_count, 1)
    CHECK_EQ(local_a, 87)
    CHECK_EQ(local_b, 200)
    ptr_reset()
    local_a = 10
    local_b = 200
    ptr_op_sidx_add(ptr_null_list(), b)
    CHECK_EQ(ptr_se_count, 0)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    ptr_op_sidx_into(L, b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    ptr_op_sidx_into(ptr_null_list(), b)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    ptr_reset()
    local_a = 0
    local_b = 200
    CHECK_EQ(ptr_op_sidx_or(L, b), 77)
    CHECK_EQ(ptr_se_count, 1)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    ptr_reset()
    local_a = 55
    local_b = 200
    CHECK_EQ(ptr_op_sidx_or(L, b), 55)
    CHECK_EQ(ptr_se_count, 0)
    CHECK_EQ(local_a, 55)
    CHECK_EQ(local_b, 200)
    ptr_reset()
    local_a = 0
    local_b = 200
    CHECK_EQ(ptr_op_sidx_and(L, b), 0)
    CHECK_EQ(ptr_se_count, 0)
    CHECK_EQ(local_a, 0)
    CHECK_EQ(local_b, 200)
    ptr_reset()
    local_a = 10
    local_b = 200
    CHECK_EQ(ptr_op_sidx_and(L, b), 77)
    CHECK_EQ(ptr_se_count, 1)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    local_a = 77
    CHECK_EQ(ptr_op_sidx_inc(L), 77)
    CHECK_EQ(local_a, 78)
    local_a = 78
    CHECK_EQ(ptr_op_sidx_inc(ptr_null_list()), null)
    CHECK_EQ(local_a, 78)

    ptr_reset()
    local_b = 200
    var/datum/ptr_mark/m = new("IM1")
    ptr_op_sidx_del(ptr_null_list())
    CHECK_EQ(ptr_del_count, 0)
    var/list/Lm = list(&m)
    ptr_op_sidx_del(Lm)
    CHECK_EQ(m, null)
    CHECK_EQ(ptr_del_count, 1)
    CHECK_EQ(local_b, 200)

/proc/ptr_case_safe_call_deref()
    ptr_reset()
    var/local_a = 10
    var/local_o = 30
    var/local_b = 200
    var/local_bo = 230
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/ao = new("AO")
    var/datum/ptr_box/b = new("B")
    var/datum/ptr_box/bo = new("BO")
    a.p = &local_a
    a.o = ao
    ao.p = &local_o
    ao.L = list(&local_o)
    b.p = &local_b
    b.x = 77
    b.o = bo
    bo.p = &local_bo

    CHECK_EQ(ptr_op_call_deref_read(ptr_null_box()), null)
    CHECK_EQ(ptr_op_call_deref_neg(ptr_null_box()), 0)
    ptr_op_call_deref_assign(ptr_null_box(), b)
    ptr_op_call_deref_add(ptr_null_box(), b)
    CHECK_EQ(ptr_op_call_deref_double(ptr_null_box()), null)
    CHECK_EQ(ptr_op_call_deref_chain(ptr_null_box()), null)
    CHECK_EQ(ptr_op_colon_call_deref(ptr_null_box()), null)
    CHECK_EQ(ptr_call_count, 0)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    local_a = 10
    local_b = 200
    CHECK_EQ(ptr_op_call_deref_read(a), 10)
    CHECK_EQ(ptr_op_call_deref_neg(a), -10)
    CHECK_EQ(a.ptr_m_safe_src_gp(), 10)
    CHECK_EQ(ptr_op_colon_call_deref(a), 10)
    ptr_op_call_deref_assign(a, b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    ptr_op_call_deref_add(a, b)
    CHECK_EQ(local_a, 87)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    ptr_op_call_deref_arg_assign(a, b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)

    local_o = 30
    CHECK_EQ(ptr_op_call_deref_hop(a), 30)
    CHECK_EQ(ptr_op_call_deref_double(a), 30)
    CHECK_EQ(ptr_op_call_deref_chain(a), 30)

    local_o = 30
    local_b = 200
    local_bo = 230
    ptr_op_hop_call_add(a, b)
    CHECK_EQ(local_o, 107)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)
    local_o = 0
    local_b = 200
    local_bo = 230
    CHECK_EQ(ptr_op_hop_call_or(a, b), 77)
    CHECK_EQ(local_o, 77)
    CHECK_EQ(local_b, 200)
    local_o = 55
    local_b = 200
    local_bo = 230
    CHECK_EQ(ptr_op_hop_call_or(a, b), 55)
    CHECK_EQ(local_o, 55)
    local_o = 77
    CHECK_EQ(ptr_op_hop_call_inc(a), 77)
    CHECK_EQ(local_o, 78)
    local_o = 78
    CHECK_EQ(ptr_op_hop_call_list_read(a), 78)

    local_b = 200
    local_bo = 230
    a.o = null
    CHECK_EQ(ptr_op_call_deref_double(a), null)
    CHECK_EQ(ptr_op_call_deref_chain(a), null)

    CHECK_EQ(local_b, 200)
    CHECK_EQ(local_bo, 230)

/proc/ptr_case_safe_nested_updates()
    ptr_reset()
    var/local_a = 10
    var/local_b = 200
    var/ptr_a = &local_a
    var/ptr_b = &local_b
    var/ptr2_a = &ptr_a
    var/ptr2_b = &ptr_b
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/b = new("B")
    a.p = &ptr_a
    a.pp = &ptr_a
    a.L = list(&ptr_a)
    b.p = &ptr_b
    b.pp = &ptr_b
    b.L = list(&ptr_b)
    b.x = 77

    ptr_op_nested_add(a, b)
    CHECK_EQ(local_a, 87)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    CHECK_EQ(ptr_op_nested_val_add(a, b), 87)
    CHECK_EQ(local_a, 87)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    ptr_op_nested_into(a, b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    local_a = 10
    local_b = 200
    ptr_op_nested_into(ptr_null_box(), b)
    CHECK_EQ(local_a, 10)
    CHECK_EQ(local_b, 200)

    ptr_reset()
    local_a = 0
    local_b = 200
    CHECK_EQ(ptr_op_nested_or(ptr_null_box(), b), null)
    CHECK_EQ(ptr_se_count, 0)
    CHECK_EQ(local_b, 200)
    ptr_reset()
    local_a = 0
    local_b = 200
    CHECK_EQ(ptr_op_nested_or(a, b), 77)
    CHECK_EQ(ptr_se_count, 1)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    ptr_reset()
    local_a = 55
    local_b = 200
    CHECK_EQ(ptr_op_nested_or(a, b), 55)
    CHECK_EQ(ptr_se_count, 0)
    CHECK_EQ(local_a, 55)
    CHECK_EQ(local_b, 200)

    ptr_reset()
    local_a = 0
    local_b = 200
    CHECK_EQ(ptr_op_nested_and(a, b), 0)
    CHECK_EQ(ptr_se_count, 0)
    CHECK_EQ(local_b, 200)
    ptr_reset()
    local_a = 10
    local_b = 200
    CHECK_EQ(ptr_op_nested_and(ptr_null_box(), b), null)
    CHECK_EQ(ptr_se_count, 0)
    CHECK_EQ(local_b, 200)
    ptr_reset()
    local_a = 10
    local_b = 200
    CHECK_EQ(ptr_op_nested_and(a, b), 77)
    CHECK_EQ(ptr_se_count, 1)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)

    local_a = 10
    CHECK_EQ(ptr_op_nested_inc(a), 10)
    CHECK_EQ(local_a, 11)
    local_a = 10
    CHECK_EQ(ptr_op_nested_inc(ptr_null_box()), null)
    CHECK_EQ(local_a, 10)

    local_a = 11
    local_b = 200
    CHECK_EQ(ptr_op_nested_list_read(a), 11)
    ptr_op_nested_list_assign(a, b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    local_a = 15
    local_b = 200
    CHECK_EQ(ptr_op_nested_call_read(a), 15)
    ptr_op_nested_call_assign(a, b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(ptr_op_nested_call_read(ptr_null_box()), null)

    local_a = 19
    local_b = 200
    a.pp = &ptr2_a
    b.pp = &ptr2_b
    CHECK_EQ(ptr_op_nested3_read(a), 19)
    CHECK_EQ(ptr_op_nested3_read(ptr_null_box()), null)
    ptr_op_nested3_assign(a, b)
    CHECK_EQ(local_a, 77)
    CHECK_EQ(*ptr_a, 77)
    CHECK_EQ(*(*ptr2_a), 77)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(*ptr_b, 200)
    CHECK_EQ(*(*ptr2_b), 200)

    local_a = 19
    local_b = 200
    ptr_op_nested3_assign(ptr_null_box(), b)
    CHECK_EQ(local_a, 19)
    CHECK_EQ(local_b, 200)
#endif

/proc/ptr_case_safe_dot_pre_inc_dec()
    ptr_reset()
    var/datum/ptr_box/b = new("B", 300)
    var/datum/ptr_box/bo = new("BO", 400)
    b.o = bo
    b.L = list(500, 510)
    b.x = 77
    b.idx = 2

    ptr_sd_pre_inc_stmt(ptr_null_box())
    ptr_sd_pre_dec_stmt(ptr_null_box())
    CHECK_EQ(ptr_sd_pre_inc_val(ptr_null_box()), null)
    CHECK_EQ(ptr_sd_pre_dec_val(ptr_null_box()), null)
    CHECK_EQ(ptr_sd_pre_inc_child(ptr_null_box()), null)
    CHECK_EQ(ptr_sd_pre_dec_double(ptr_null_box()), null)
    CHECK_EQ(ptr_sd_pre_inc_call(ptr_null_box()), null)
    CHECK_EQ(ptr_sd_pre_inc_call_arg(ptr_null_box(), b), null)
    CHECK_EQ(ptr_sd_pre_inc_2call(ptr_null_box()), null)
    CHECK_EQ(ptr_sd_pre_inc_list_se(ptr_null_box()), null)
    CHECK_EQ(ptr_sd_pre_inc_list_box(ptr_null_box(), b), null)
    CHECK_EQ(ptr_sd_pre_inc_neg(ptr_null_box()), 0)
    CHECK_EQ(ptr_sd_pre_inc_not(ptr_null_box()), 1)
    CHECK_EQ(ptr_se_count, 0)
    CHECK_EQ(ptr_call_count, 0)
    ptr_reset()

    var/datum/ptr_box/mid = new("MID", 10)
    CHECK_EQ(ptr_sd_pre_dec_double(mid), null)

    var/datum/ptr_box/a = new("A", 10)
    var/datum/ptr_box/ao = new("AO", 20)
    var/datum/ptr_box/aoo = new("AOO", 30)
    a.o = ao
    ao.o = aoo
    a.L = list(100, 200)

    ptr_sd_pre_inc_stmt(a)
    CHECK_EQ(a.n, 11)
    ptr_sd_pre_dec_stmt(a)
    CHECK_EQ(a.n, 10)
    CHECK_EQ(ptr_sd_pre_inc_val(a), 11)
    CHECK_EQ(ptr_sd_pre_dec_val(a), 10)
    CHECK_EQ(ptr_sd_pre_inc_child(a), 21)
    CHECK_EQ(ptr_sd_pre_dec_double(a), 20)
    CHECK_EQ(ptr_sd_pre_inc_call(a), 21)
    CHECK_EQ(ptr_sd_pre_inc_call_arg(a, b), 22)
    CHECK_EQ(ptr_sd_pre_inc_2call(a), 31)
    CHECK_EQ(ptr_sd_pre_inc_list_se(a), 101)
    CHECK_EQ(ptr_sd_pre_inc_list_box(a, b), 201)
    CHECK_EQ(ptr_sd_pre_inc_neg(a), -11)
    var/datum/ptr_box/z = new("Z", -1)
    CHECK_EQ(ptr_sd_pre_inc_not(z), 1)
    CHECK_EQ(z.n, 0)
    CHECK_EQ(a.n, 11)
    CHECK_EQ(ao.n, 22)
    CHECK_EQ(aoo.n, 31)
    CHECK_EQ(a.L[1], 101)
    CHECK_EQ(a.L[2], 201)
    CHECK_EQ(ptr_se_count, 1)
    CHECK_EQ(ptr_call_count, 4)

    CHECK_EQ(b.n, 300)
    CHECK_EQ(bo.n, 400)
    CHECK_EQ(b.L[1], 500)
    CHECK_EQ(b.L[2], 510)

/proc/ptr_case_safe_dot_post_inc_dec()
    ptr_reset()
    var/datum/ptr_box/b = new("B", 300)
    var/datum/ptr_box/bo = new("BO", 400)
    b.o = bo
    b.L = list(500, 510)
    b.x = 77
    b.idx = 2

    ptr_sd_post_inc_stmt(ptr_null_box())
    ptr_sd_post_dec_stmt(ptr_null_box())
    CHECK_EQ(ptr_sd_post_inc_val(ptr_null_box()), null)
    CHECK_EQ(ptr_sd_post_dec_val(ptr_null_box()), null)
    CHECK_EQ(ptr_sd_post_inc_child(ptr_null_box()), null)
    CHECK_EQ(ptr_sd_post_dec_double(ptr_null_box()), null)
    CHECK_EQ(ptr_sd_post_inc_call(ptr_null_box()), null)
    CHECK_EQ(ptr_sd_post_inc_call_arg(ptr_null_box(), b), null)
    CHECK_EQ(ptr_sd_post_dec_2call(ptr_null_box()), null)
    CHECK_EQ(ptr_sd_post_inc_list_se(ptr_null_box()), null)
    CHECK_EQ(ptr_sd_post_inc_list_box(ptr_null_box(), b), null)
    CHECK_EQ(ptr_sd_post_inc_neg(ptr_null_box()), 0)
    CHECK_EQ(ptr_sd_post_inc_not(ptr_null_box()), 1)
    CHECK_EQ(ptr_sd_post_dec_bnot(ptr_null_box()), 16777215)
    CHECK_EQ(ptr_se_count, 0)
    CHECK_EQ(ptr_call_count, 0)
    ptr_reset()

    var/datum/ptr_box/mid = new("MID", 10)
    CHECK_EQ(ptr_sd_post_dec_double(mid), null)

    var/datum/ptr_box/a = new("A", 10)
    var/datum/ptr_box/ao = new("AO", 20)
    var/datum/ptr_box/aoo = new("AOO", 30)
    a.o = ao
    ao.o = aoo
    a.L = list(100, 200)

    ptr_sd_post_inc_stmt(a)
    CHECK_EQ(a.n, 11)
    ptr_sd_post_dec_stmt(a)
    CHECK_EQ(a.n, 10)
    CHECK_EQ(ptr_sd_post_inc_val(a), 10)
    CHECK_EQ(ptr_sd_post_dec_val(a), 11)
    CHECK_EQ(ptr_sd_post_inc_child(a), 20)
    CHECK_EQ(ptr_sd_post_dec_double(a), 21)
    CHECK_EQ(ptr_sd_post_inc_call(a), 20)
    CHECK_EQ(ptr_sd_post_inc_call_arg(a, b), 21)
    CHECK_EQ(ptr_sd_post_dec_2call(a), 30)
    CHECK_EQ(ptr_sd_post_inc_list_se(a), 100)
    CHECK_EQ(ptr_sd_post_inc_list_box(a, b), 200)
    CHECK_EQ(ptr_sd_post_inc_neg(a), -10)
    CHECK_EQ(a.n, 11)
    var/datum/ptr_box/z = new("Z", 0)
    CHECK_EQ(ptr_sd_post_inc_not(z), 1)
    CHECK_EQ(z.n, 1)
    var/datum/ptr_box/w = new("W", 10)
    CHECK_EQ(ptr_sd_post_dec_bnot(w), 16777205)
    CHECK_EQ(w.n, 9)

    CHECK_EQ(ao.n, 22)
    CHECK_EQ(aoo.n, 29)
    CHECK_EQ(a.L[1], 101)
    CHECK_EQ(a.L[2], 201)
    CHECK_EQ(ptr_se_count, 1)
    CHECK_EQ(ptr_call_count, 4)

    CHECK_EQ(b.n, 300)
    CHECK_EQ(bo.n, 400)
    CHECK_EQ(b.L[1], 500)
    CHECK_EQ(b.L[2], 510)

/proc/ptr_case_safe_colon_inc_dec()
    ptr_reset()
    ptr_sc_pre_inc_stmt(ptr_null_box())
    ptr_sc_pre_dec_stmt(ptr_null_box())
    CHECK_EQ(ptr_sc_pre_inc_val(ptr_null_box()), null)
    CHECK_EQ(ptr_sc_pre_dec_val(ptr_null_box()), null)
    CHECK_EQ(ptr_sc_pre_inc_child(ptr_null_box()), null)
    CHECK_EQ(ptr_sc_pre_dec_double(ptr_null_box()), null)
    CHECK_EQ(ptr_sc_pre_inc_call(ptr_null_box()), null)
    ptr_sc_post_inc_stmt(ptr_null_box())
    ptr_sc_post_dec_stmt(ptr_null_box())
    CHECK_EQ(ptr_sc_post_inc_val(ptr_null_box()), null)
    CHECK_EQ(ptr_sc_post_dec_val(ptr_null_box()), null)
    CHECK_EQ(ptr_sc_post_inc_child(ptr_null_box()), null)
    CHECK_EQ(ptr_sc_post_dec_double(ptr_null_box()), null)
    CHECK_EQ(ptr_sc_post_inc_call(ptr_null_box()), null)
    CHECK_EQ(ptr_call_count, 0)
    ptr_reset()

    var/datum/ptr_box/mid = new("MID", 10)
    CHECK_EQ(ptr_sc_pre_dec_double(mid), null)
    CHECK_EQ(ptr_sc_post_dec_double(mid), null)

    var/datum/ptr_box/a = new("A", 10)
    var/datum/ptr_box/ao = new("AO", 20)
    a.o = ao

    ptr_sc_pre_inc_stmt(a)
    CHECK_EQ(a.n, 11)
    ptr_sc_pre_dec_stmt(a)
    CHECK_EQ(a.n, 10)
    CHECK_EQ(ptr_sc_pre_inc_val(a), 11)
    CHECK_EQ(ptr_sc_pre_dec_val(a), 10)
    CHECK_EQ(ptr_sc_pre_inc_child(a), 21)
    CHECK_EQ(ptr_sc_pre_dec_double(a), 20)
    CHECK_EQ(ptr_sc_pre_inc_call(a), 21)

    ptr_sc_post_inc_stmt(a)
    CHECK_EQ(a.n, 11)
    ptr_sc_post_dec_stmt(a)
    CHECK_EQ(a.n, 10)
    CHECK_EQ(ptr_sc_post_inc_val(a), 10)
    CHECK_EQ(ptr_sc_post_dec_val(a), 11)
    CHECK_EQ(ptr_sc_post_inc_child(a), 21)
    CHECK_EQ(ptr_sc_post_dec_double(a), 22)
    CHECK_EQ(ptr_sc_post_inc_call(a), 21)

    CHECK_EQ(a.n, 10)
    CHECK_EQ(ao.n, 22)
    CHECK_EQ(ptr_call_count, 2)

/proc/ptr_case_safe_index_inc_dec()
    ptr_reset()
    var/datum/ptr_box/b = new("B")
    b.idx = 2
    b.L = list(500, 510)
    var/datum/ptr_box/empty = new("E")
    empty.L = null

    ptr_si_pre_inc_stmt(ptr_null_list())
    ptr_si_pre_dec_stmt(ptr_null_list())
    CHECK_EQ(ptr_si_pre_inc_val(ptr_null_list()), null)
    CHECK_EQ(ptr_si_pre_dec_val(ptr_null_list()), null)
    CHECK_EQ(ptr_si_pre_inc_se(ptr_null_list()), null)
    CHECK_EQ(ptr_si_pre_inc_box(ptr_null_list(), b), null)
    CHECK_EQ(ptr_si_pre_inc_assoc(ptr_null_list()), null)
    CHECK_EQ(ptr_si_pre_inc_nested_obj(ptr_null_box()), null)
    CHECK_EQ(ptr_si_pre_inc_nested_obj(empty), null)
    CHECK_EQ(ptr_si_pre_inc_2d(ptr_null_list()), null)

    ptr_si_post_inc_stmt(ptr_null_list())
    ptr_si_post_dec_stmt(ptr_null_list())
    CHECK_EQ(ptr_si_post_inc_val(ptr_null_list()), null)
    CHECK_EQ(ptr_si_post_dec_val(ptr_null_list()), null)
    CHECK_EQ(ptr_si_post_inc_se(ptr_null_list()), null)
    CHECK_EQ(ptr_si_post_inc_box(ptr_null_list(), b), null)
    CHECK_EQ(ptr_si_post_inc_assoc(ptr_null_list()), null)
    CHECK_EQ(ptr_si_post_inc_nested_obj(ptr_null_box()), null)
    CHECK_EQ(ptr_si_post_inc_nested_obj(empty), null)
    CHECK_EQ(ptr_si_post_inc_2d(ptr_null_list()), null)
    CHECK_EQ(ptr_se_count, 0)
    ptr_reset()

    var/list/L = list(10, 20)
    var/list/A = list("k" = 30, "c" = 300)
    var/datum/ptr_box/a = new("A")
    a.L = list(10, 20)
    var/list/M = list(list(1, 50))

    ptr_si_pre_inc_stmt(L)
    CHECK_EQ(L[1], 11)
    ptr_si_pre_dec_stmt(L)
    CHECK_EQ(L[1], 10)
    CHECK_EQ(ptr_si_pre_inc_val(L), 11)
    CHECK_EQ(ptr_si_pre_dec_val(L), 10)
    CHECK_EQ(ptr_si_pre_inc_se(L), 21)
    CHECK_EQ(ptr_si_pre_inc_box(L, b), 22)
    CHECK_EQ(ptr_si_pre_inc_assoc(A), 31)
    CHECK_EQ(ptr_si_pre_inc_nested_obj(a), 11)
    CHECK_EQ(ptr_si_pre_inc_2d(M), 51)

    ptr_si_post_inc_stmt(L)
    CHECK_EQ(L[1], 11)
    ptr_si_post_dec_stmt(L)
    CHECK_EQ(L[1], 10)
    CHECK_EQ(ptr_si_post_inc_val(L), 10)
    CHECK_EQ(ptr_si_post_dec_val(L), 11)
    CHECK_EQ(ptr_si_post_inc_se(L), 22)
    CHECK_EQ(ptr_si_post_inc_box(L, b), 23)
    CHECK_EQ(ptr_si_post_inc_assoc(A), 31)
    CHECK_EQ(ptr_si_post_inc_nested_obj(a), 11)
    CHECK_EQ(ptr_si_post_inc_2d(M), 51)

    CHECK_EQ(L[1], 10)
    CHECK_EQ(L[2], 24)
    CHECK_EQ(A["k"], 32)
    CHECK_EQ(a.L[1], 12)
    CHECK_EQ(M[1][2], 52)
    CHECK_EQ(ptr_se_count, 4)

    CHECK_EQ(A["c"], 300)
    CHECK_EQ(b.L[1], 500)
    CHECK_EQ(b.L[2], 510)

#endif

#ifdef HAS_SAFE_UPDATES
/datum/ptr_stepper
    var/ptr
    var/steps = 0

/datum/ptr_stepper/proc/operator++()
    steps++
    return ptr

/proc/ptr_box_eval(datum/ptr_box/a, list/counts)
    counts[1]++
    return a

/proc/ptr_rhs_eval(list/counts, val)
    counts[2]++
    return val

/proc/ptr_op_inc_deref_eval_assign(datum/ptr_box/a, list/counts, val)
    *ptr_box_eval(a, counts)?.p++ = ptr_rhs_eval(counts, val)

/proc/ptr_op_inc_deref_pre_assign(datum/ptr_box/a, val)
    *++a?.p = val

/proc/ptr_op_inc_deref_pre_assign_se(datum/ptr_box/a, list/counts, val)
    *++a?.p = ptr_rhs_eval(counts, val)

/proc/ptr_op_inc_deref_pre_assign_box(datum/ptr_box/a, datum/ptr_box/b)
    *++a?.p = b.x

/proc/ptr_op_inc_deref_add_lit(datum/ptr_box/a, val)
    *a?.p++ += val

/proc/ptr_op_inc_deref_add_se(datum/ptr_box/a, list/counts, val)
    *a?.p++ += ptr_rhs_eval(counts, val)

/proc/ptr_op_inc_deref_add_box(datum/ptr_box/a, datum/ptr_box/b)
    *a?.p++ += b.x

/proc/ptr_op_inc_deref_or_list(datum/ptr_box/a, list/L)
    *a?.p++ ||= L[1]

/proc/ptr_op_inc_deref_or_se(datum/ptr_box/a, list/counts, val)
    *a?.p++ ||= ptr_rhs_eval(counts, val)

/proc/ptr_op_inc_deref_post_inc(datum/ptr_box/a)
    return (*a?.p++)++

/proc/ptr_op_inc_deref_assign_box(datum/ptr_box/a, datum/ptr_box/b)
    *a?.p++ = b.x

/proc/ptr_case_safe_inc_deref()
    var/x = 5
    var/y = 10
    var/z = 0
    var/local_b = 200
    var/list/counts = list(0, 0)
    var/list/L = list(88)
    var/datum/ptr_box/a = new("A")
    var/datum/ptr_box/b = new("B")
    b.p = &local_b
    b.x = 123

    counts = list(0, 0)
    x = 5
    a.p = &x
    ptr_op_inc_deref_eval_assign(a, counts, 40)
    CHECK_EQ(x, 40)
    CHECK_EQ(a.p, 1)
    CHECK_EQ(counts[1], 1)
    CHECK_EQ(counts[2], 1)

    counts = list(0, 0)
    x = 5
    ptr_op_inc_deref_eval_assign(ptr_null_box(), counts, 99)
    CHECK_EQ(x, 5)
    CHECK_EQ(counts[1], 1)
    CHECK_EQ(counts[2], 0)

    var/datum/ptr_stepper/step = new
    step.ptr = &y
    y = 10
    a.p = step
    ptr_op_inc_deref_pre_assign(a, 50)
    CHECK_EQ(y, 50)
    CHECK_EQ(step.steps, 1)

    counts = list(0, 0)
    y = 10
    step.steps = 0
    ptr_op_inc_deref_pre_assign_se(ptr_null_box(), counts, 99)
    CHECK_EQ(y, 10)
    CHECK_EQ(step.steps, 0)
    CHECK_EQ(counts[2], 0)

    y = 10
    local_b = 200
    step.steps = 0
    a.p = step
    b.p = &local_b
    b.x = 123
    ptr_op_inc_deref_pre_assign_box(a, b)
    CHECK_EQ(y, 123)
    CHECK_EQ(step.steps, 1)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(isnum(b.p), 0)

    y = 50
    a.p = &y
    ptr_op_inc_deref_add_lit(a, 7)
    CHECK_EQ(y, 57)
    CHECK_EQ(a.p, 1)

    counts = list(0, 0)
    y = 50
    a.p = &y
    ptr_op_inc_deref_add_se(a, counts, 7)
    CHECK_EQ(y, 57)
    CHECK_EQ(a.p, 1)
    CHECK_EQ(counts[2], 1)

    counts = list(0, 0)
    y = 50
    ptr_op_inc_deref_add_se(ptr_null_box(), counts, 1)
    CHECK_EQ(y, 50)
    CHECK_EQ(counts[2], 0)

    y = 50
    local_b = 200
    a.p = &y
    b.p = &local_b
    b.x = 7
    ptr_op_inc_deref_add_box(a, b)
    CHECK_EQ(y, 57)
    CHECK_EQ(a.p, 1)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(isnum(b.p), 0)

    z = 0
    a.p = &z
    ptr_op_inc_deref_or_list(a, L)
    CHECK_EQ(z, 88)
    CHECK_EQ(a.p, 1)

    counts = list(0, 0)
    z = 88
    a.p = &z
    ptr_op_inc_deref_or_se(a, counts, 77)
    CHECK_EQ(z, 88)
    CHECK_EQ(a.p, 1)
    CHECK_EQ(counts[2], 0)

    counts = list(0, 0)
    z = 0
    a.p = &z
    ptr_op_inc_deref_or_se(a, counts, 77)
    CHECK_EQ(z, 77)
    CHECK_EQ(a.p, 1)
    CHECK_EQ(counts[2], 1)

    counts = list(0, 0)
    z = 0
    ptr_op_inc_deref_or_se(ptr_null_box(), counts, 1)
    CHECK_EQ(z, 0)
    CHECK_EQ(counts[2], 0)

    z = 88
    a.p = &z
    var/r = ptr_op_inc_deref_post_inc(a)
    CHECK_EQ(r, 88)
    CHECK_EQ(z, 89)
    CHECK_EQ(a.p, 1)

    z = 88
    var/rn = 999
    rn = ptr_op_inc_deref_post_inc(ptr_null_box())
    CHECK_EQ(rn, null)
    CHECK_EQ(z, 88)

    x = 5
    local_b = 200
    a.p = &x
    b.p = &local_b
    b.x = 123
    ptr_op_inc_deref_assign_box(a, b)
    CHECK_EQ(x, 123)
    CHECK_EQ(a.p, 1)
    CHECK_EQ(b.x, 123)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(isnum(b.p), 0)

    x = 5
    local_b = 200
    b.p = &local_b
    b.x = 123
    ptr_op_inc_deref_assign_box(ptr_null_box(), b)
    CHECK_EQ(x, 5)
    CHECK_EQ(local_b, 200)
    CHECK_EQ(isnum(b.p), 0)
#endif

#ifdef HAS_CALL_DEREF
#define CALL_DEREF_TEST(id, target) test(id, target)
#else
#define CALL_DEREF_TEST(id, target) skip(id, "516.1668-1672 call deref compile error")
#endif

#ifdef SAFE_CHAINS
#define SAFE_TEST(id, target, reports...) test(id, target, ##reports)
#ifdef HAS_CALL_DEREF
#define SAFE_CALL_DEREF_TEST(id, target) test(id, target)
#else
#define SAFE_CALL_DEREF_TEST(id, target) skip(id, "516.1668-1672 call deref compile error")
#endif
#else
#define SAFE_TEST(id, target, reports...) skip(id, CHAIN_SKIP, ##reports)
#define SAFE_CALL_DEREF_TEST(id, target) skip(id, CHAIN_SKIP)
#endif

#ifdef HAS_POINTER_UPDATES
#define POINTER_TEST(id, target) test(id, target)
#else
#define POINTER_TEST(id, target) skip(id, POINTER_SKIP)
#endif

#ifdef HAS_SAFE_UPDATES
#define UPDATE_TEST(id, target) test(id, target)
#else
#define UPDATE_TEST(id, target) skip(id, UPDATE_SKIP)
#endif

/proc/register_pointers()
    test("pointers/ref_sources", /proc/ptr_case_ref_sources)
    test("pointers/ordinary/assign_add_into", /proc/ptr_case_ord_assign_add_into)
    test("pointers/ordinary/compounds", /proc/ptr_case_ord_compounds)
    test("pointers/ordinary/logical_and_cache", /proc/ptr_case_ord_logical_and_cache)
    test("pointers/ordinary/src_dispatch", /proc/ptr_case_ord_src_dispatch)
    test("pointers/ordinary/colon_hops_nested_del", /proc/ptr_case_ord_colon_hops_nested_del)
    CALL_DEREF_TEST("pointers/ordinary/colon_hops_nested_del/call_deref", /proc/ptr_case_ord_colon_hops_nested_del_call_deref)
    test("pointers/ordinary/list_var_deref", /proc/ptr_case_ord_list_var_deref)
    test("pointers/ordinary/field_list_deref", /proc/ptr_case_ord_field_list_deref)
    test("pointers/ordinary/field_list_assign", /proc/ptr_case_ord_field_list_assign)
    POINTER_TEST("pointers/ordinary/field_list_add", /proc/ptr_case_ord_field_list_add)
    POINTER_TEST("pointers/ordinary/computed_updates", /proc/ptr_case_ord_computed_updates)
    test("pointers/guard_isnull_workarounds", /proc/ptr_case_guard_isnull_workarounds)
    test("pointers/ordinary/inc_dec", /proc/ptr_case_ord_inc_dec)
    SAFE_TEST("pointers/safe/dot_assign_stmt", /proc/ptr_case_safe_dot_assign_stmt, 2993744)
    SAFE_TEST("pointers/safe/dot_assign_val", /proc/ptr_case_safe_dot_assign_val)
    SAFE_TEST("pointers/safe/dot_add_stmt", /proc/ptr_case_safe_dot_add_stmt, 2993744)
    SAFE_TEST("pointers/safe/dot_add_val", /proc/ptr_case_safe_dot_add_val)
    SAFE_TEST("pointers/safe/dot_temp_rhs", /proc/ptr_case_safe_dot_temp_rhs)
    SAFE_TEST("pointers/safe/dot_read_outer_se", /proc/ptr_case_safe_dot_read_outer_se)
    SAFE_TEST("pointers/safe/dot_compounds", /proc/ptr_case_safe_dot_compounds)
    SAFE_TEST("pointers/safe/assign_into", /proc/ptr_case_safe_dot_assign_into)
    SAFE_TEST("pointers/safe/dot_logical_or", /proc/ptr_case_safe_dot_logical_or)
    SAFE_TEST("pointers/safe/dot_logical_and", /proc/ptr_case_safe_dot_logical_and)
    SAFE_TEST("pointers/safe/dot_deref_inc_dec", /proc/ptr_case_safe_dot_deref_inc_dec)
    SAFE_TEST("pointers/safe/src_and_del", /proc/ptr_case_safe_src_and_del)
    SAFE_TEST("pointers/safe/colon_assign_add", /proc/ptr_case_safe_colon_assign_add)
    SAFE_TEST("pointers/safe/colon_into_logical_del", /proc/ptr_case_safe_colon_into_logical_del)
    SAFE_TEST("pointers/safe/hop_dot", /proc/ptr_case_safe_hop_dot)
    SAFE_TEST("pointers/safe/hop_double_safe", /proc/ptr_case_safe_hop_double_safe)
    SAFE_TEST("pointers/safe/hop_colon_and_call", /proc/ptr_case_safe_hop_colon_and_call)
    SAFE_CALL_DEREF_TEST("pointers/safe/hop_colon_and_call/call_deref", /proc/ptr_case_safe_hop_colon_and_call_call_deref)
    SAFE_TEST("pointers/safe/list_read_assign", /proc/ptr_case_safe_list_read_assign)
    SAFE_CALL_DEREF_TEST("pointers/safe/list_read_assign/call_deref", /proc/ptr_case_safe_list_read_assign_call_deref)
    SAFE_TEST("pointers/safe/nested_read_assign", /proc/ptr_case_safe_nested_read_assign)
    SAFE_CALL_DEREF_TEST("pointers/safe/nested_read_assign/call_deref", /proc/ptr_case_safe_nested_read_assign_call_deref)
    UPDATE_TEST("pointers/safe/list_updates", /proc/ptr_case_safe_list_updates)
    UPDATE_TEST("pointers/safe/call_deref", /proc/ptr_case_safe_call_deref)
    UPDATE_TEST("pointers/safe/nested_updates", /proc/ptr_case_safe_nested_updates)
    SAFE_TEST("pointers/safe/dot_pre_inc_dec", /proc/ptr_case_safe_dot_pre_inc_dec, 2375652)
    SAFE_TEST("pointers/safe/dot_post_inc_dec", /proc/ptr_case_safe_dot_post_inc_dec, 2375652)
    SAFE_TEST("pointers/safe/colon_inc_dec", /proc/ptr_case_safe_colon_inc_dec, 2375652)
    SAFE_TEST("pointers/safe/index_inc_dec", /proc/ptr_case_safe_index_inc_dec)
#ifdef HAS_SAFE_UPDATES
    test("pointers/safe/inc_deref", /proc/ptr_case_safe_inc_deref, 2993698)
#else
    skip("pointers/safe/inc_deref", UPDATE_SKIP, 2993698)
#endif

#undef CALL_DEREF_TEST
#undef SAFE_CALL_DEREF_TEST
#undef SAFE_TEST
#undef POINTER_TEST
#undef UPDATE_TEST
