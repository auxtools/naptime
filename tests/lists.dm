var/idx_trace = ""
var/idx_recv_hits = 0
var/idx_key_hits = 0
var/idx_arg_hits = 0
var/idx_rhs_hits = 0
var/idx_hop_hits = 0
var/idx_gvar = 0

/proc/idx_reset()
    idx_trace = ""
    idx_recv_hits = 0
    idx_key_hits = 0
    idx_arg_hits = 0
    idx_rhs_hits = 0
    idx_hop_hits = 0
    idx_gvar = 0

/proc/idx_log(tag)
    if(idx_trace != "")
        idx_trace += ";"
    idx_trace += tag

/proc/idx_key_hit(val, tag)
    idx_key_hits++
    idx_log("k:[tag]")
    return val

/proc/idx_rhs_hit(val, tag)
    idx_rhs_hits++
    idx_log("r:[tag]")
    return val

/proc/idx_arg_hit(val, tag)
    idx_arg_hits++
    idx_log("a:[tag]")
    return val

/proc/idx_pick_node(datum/idx_node/n, tag)
    idx_recv_hits++
    idx_log("p:[tag]")
    return n

/proc/idx_pick_list(list/L, tag)
    idx_recv_hits++
    idx_log("pl:[tag]")
    return L

/proc/idx_swap_list(datum/idx_node/owner, list/alt, val)
    idx_log("swap_l")
    owner.idx_list = alt
    return val

/proc/idx_bump_key(datum/idx_node/holder, new_i, val)
    idx_log("bump_k")
    holder.idx_i = new_i
    return val

/proc/idx_shift_list(list/L, val)
    idx_log("shift")
    L.Insert(1, 900)
    return val

/proc/idx_pass(v)
    return v

/datum/idx_node
    var/idx_id = "anon"
    var/idx_x = 0
    var/idx_y = 10
    var/idx_z = 99
    var/idx_i = 1
    var/idx_i2 = 2
    var/idx_k = "k1"
    var/datum/idx_node/idx_child
    var/datum/idx_node/idx_next
    var/datum/idx_node/idx_ret
    var/list/idx_list
    var/list/idx_map
    var/list/idx_grid
    var/datum/idx_opbox/idx_box

/datum/idx_node/New(new_id, x_val = 0, y_val = 10, z_val = 99)
    idx_id = new_id
    idx_x = x_val
    idx_y = y_val
    idx_z = z_val
    idx_list = list()
    idx_map = list()
    idx_grid = list()

/datum/idx_node/proc/idx_hop(arg) as /datum/idx_node
    idx_hop_hits++
    var/s = isnull(arg) ? "null" : "[arg]"
    idx_log("hop:[idx_id]([s])")
    return idx_next ? idx_next : src

/datum/idx_node/proc/idx_take(arg) as /datum/idx_node
    idx_hop_hits++
    var/s = isnull(arg) ? "null" : "[arg]"
    idx_log("take:[idx_id]([s])")
    return idx_ret ? idx_ret : src

/datum/idx_node/proc/idx_take2(arg1, arg2) as /datum/idx_node
    idx_hop_hits++
    idx_log("take2:[idx_id]([arg1],[arg2])")
    return idx_ret ? idx_ret : src

/datum/idx_node/proc/idx_untyped(arg)
    idx_hop_hits++
    var/s = isnull(arg) ? "null" : "[arg]"
    idx_log("uhop:[idx_id]([s])")
    return idx_next ? idx_next : src

/datum/idx_node/proc/idx_get_null() as /datum/idx_node
    idx_hop_hits++
    idx_log("gn:[idx_id]")
    return null

/datum/idx_node/proc/idx_get_list(arg)
    idx_hop_hits++
    idx_log("gl:[idx_id]([arg])")
    return idx_list

/proc/idx_mk_canary_chain(a_x, ch_x) as /datum/idx_node
    var/datum/idx_node/a = new("A", a_x, 111, 121)
    var/datum/idx_node/ch = new("CH", ch_x, 211, 221)
    var/datum/idx_node/can = new("CAN", 901, 911, 921)
    a.idx_child = ch
    ch.idx_child = can
    return a

/proc/idx_h_list_or_stmt(list/L, i, list/M, j)
    L[i] ||= M[j]

/proc/idx_h_list_or_val(list/L, i, list/M, j)
    return (L[i] ||= M[j])

/proc/idx_h_list_and_stmt(list/L, i, list/M, j)
    L[i] &&= M[j]

/proc/idx_h_list_and_val(list/L, i, list/M, j)
    return (L[i] &&= M[j])

/proc/idx_h_list_or_postinc_stmt(list/L, i, list/C, j)
    L[i] ||= C[j]++

/proc/idx_h_list_or_postinc_val(list/L, i, list/C, j)
    return (L[i] ||= C[j]++)

/proc/idx_h_list_and_nested_or(list/L, i, list/C, j)
    L[i] &&= (C[j] ||= 1)

/proc/idx_h_field_list_or_postinc_stmt(datum/idx_node/h, i, list/C, j)
    h.idx_list[i] ||= C[j]++

/proc/idx_h_field_list_or_postinc_val(datum/idx_node/h, i, list/C, j)
    return (h.idx_list[i] ||= C[j]++)

/proc/idx_test_list_logical_cache_key()
    var/list/M = list(100, 200, 300)
    var/list/L1 = list(0, 20, 30)
    idx_h_list_or_stmt(L1, 1, M, 3)
    CHECK_EQ(L1[1], 300)
    CHECK_EQ(L1[2], 20)
    CHECK_EQ(L1[3], 30)
    CHECK_EQ(M[3], 300)

    var/list/L2 = list(0, 20, 30)
    CHECK_EQ(idx_h_list_or_val(L2, 1, M, 2), 200)
    CHECK_EQ(L2[1], 200)
    CHECK_EQ(L2[2], 20)
    CHECK_EQ(idx_h_list_or_val(L2, 1, M, 3), 200)
    CHECK_EQ(L2[1], 200)

    var/list/L3 = list(5, 20, 30)
    idx_h_list_and_stmt(L3, 1, M, 2)
    CHECK_EQ(L3[1], 200)
    CHECK_EQ(L3[2], 20)

    var/list/L4 = list(0, 20, 30)
    CHECK_EQ(idx_h_list_and_val(L4, 1, M, 2), 0)
    CHECK_EQ(L4[1], 0)
    CHECK_EQ(idx_h_list_and_val(L4, 2, M, 3), 300)
    CHECK_EQ(L4[2], 300)
    CHECK_EQ(L4[3], 30)

    var/list/C = list(10, 40, 70)
    var/list/L5 = list(0, 9, 8)
    idx_h_list_or_postinc_stmt(L5, 1, C, 2)
    CHECK_EQ(L5[1], 40)
    CHECK_EQ(L5[2], 9)
    CHECK_EQ(C[2], 41)

    var/list/L6 = list(0, 9, 8)
    CHECK_EQ(idx_h_list_or_postinc_val(L6, 1, C, 2), 41)
    CHECK_EQ(L6[1], 41)
    CHECK_EQ(C[2], 42)
    CHECK_EQ(idx_h_list_or_postinc_val(L6, 1, C, 2), 41)
    CHECK_EQ(C[2], 42)

    var/list/C2 = list(10, 0, 5)
    var/list/L7 = list(7, 9, 8)
    idx_h_list_and_nested_or(L7, 1, C2, 2)
    CHECK_EQ(L7[1], 1)
    CHECK_EQ(L7[2], 9)
    CHECK_EQ(C2[2], 1)

    var/datum/idx_node/h = new("H")
    h.idx_list = list(0, 50, 60)
    idx_h_field_list_or_postinc_stmt(h, 1, C, 3)
    CHECK_EQ(h.idx_list[1], 70)
    CHECK_EQ(h.idx_list[3], 60)
    CHECK_EQ(C[3], 71)
    h.idx_list[1] = 0
    CHECK_EQ(idx_h_field_list_or_postinc_val(h, 1, C, 3), 71)
    CHECK_EQ(h.idx_list[1], 71)
    CHECK_EQ(C[3], 72)

/proc/idx_h_lk_plain_or(list/L, datum/idx_node/k, datum/idx_node/b)
    return (L[k.idx_i] ||= b.idx_y)

/proc/idx_h_lk_plain_or_dirty(list/L, datum/idx_node/k, datum/idx_node/b, datum/idx_node/other)
    var/t = other.idx_z
    L[k.idx_i] ||= b.idx_y
    return t

/proc/idx_h_lk_plain_and(list/L, datum/idx_node/k, datum/idx_node/b)
    return (L[k.idx_i] &&= b.idx_y)

/proc/idx_h_lk_reuse_k(list/L, datum/idx_node/k)
    return (L[k.idx_i] ||= k.idx_y)

/proc/idx_h_lk_reuse_list_k(list/L, datum/idx_node/k)
    return (L[k.idx_i] ||= L[k.idx_i2])

/proc/idx_h_lk_obj_or_c(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c)
    return (a.idx_list[b.idx_i] ||= c.idx_y)

/proc/idx_h_lk_obj_and_c(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c)
    return (a.idx_list[b.idx_i] &&= c.idx_y)

/proc/idx_h_lk_obj_or_ay(datum/idx_node/a, datum/idx_node/b)
    return (a.idx_list[b.idx_i] ||= a.idx_y)

/proc/idx_h_lk_obj_or_by(datum/idx_node/a, datum/idx_node/b)
    return (a.idx_list[b.idx_i] ||= b.idx_y)

/proc/idx_h_lk_same_obj_list(datum/idx_node/a, datum/idx_node/b)
    return (a.idx_list[a.idx_i] ||= a.idx_list[b.idx_i])

/proc/idx_h_lk_same_obj_ay_dirty(datum/idx_node/a, datum/idx_node/other)
    var/t = other.idx_z
    var/r = (a.idx_list[a.idx_i] ||= a.idx_y)
    return t ? r : r

/proc/idx_h_lk_both_or(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c, datum/idx_node/d)
    return (a.idx_list[b.idx_i] ||= c.idx_list[d.idx_i])

/proc/idx_h_lk_both_or_dirty(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c, datum/idx_node/d, datum/idx_node/other)
    var/t = other.idx_z
    var/r = (a.idx_list[b.idx_i] ||= c.idx_list[d.idx_i])
    return t ? r : r

/proc/idx_h_lk_both_and(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c, datum/idx_node/d)
    return (a.idx_list[b.idx_i] &&= c.idx_list[d.idx_i])

/proc/idx_h_same_list_or_fresh(datum/idx_node/a)
    return (a.idx_list[1] ||= a.idx_list[2])

/proc/idx_h_same_list_or_dirty(datum/idx_node/a, datum/idx_node/other)
    var/t = other.idx_z
    var/r = (a.idx_list[1] ||= a.idx_list[2])
    return t ? r : r

/proc/idx_h_same_list_and_dirty(datum/idx_node/a, datum/idx_node/other)
    var/t = other.idx_z
    var/r = (a.idx_list[1] &&= a.idx_list[2])
    return t ? r : r

/proc/idx_test_list_obj_field_keys()
    var/datum/idx_node/oth = new("OTH", 0, 811, 821)
    var/datum/idx_node/bk = new("BK", 0, 211, 221)
    bk.idx_i = 2
    bk.idx_i2 = 1
    var/datum/idx_node/ck = new("CK", 0, 311, 321)
    ck.idx_i = 1
    ck.idx_list = list(351, 352, 353)
    var/datum/idx_node/dk = new("DK", 0, 411, 421)
    dk.idx_i = 2

    var/list/L1 = list(10, 0, 30)
    CHECK_EQ(idx_h_lk_plain_or(L1, bk, ck), 311)
    CHECK_EQ(L1[2], 311)
    CHECK_EQ(L1[1], 10)
    CHECK_EQ(idx_h_lk_plain_or(L1, bk, ck), 311)

    var/list/L2 = list(10, 0, 30)
    idx_h_lk_plain_or_dirty(L2, bk, ck, oth)
    CHECK_EQ(L2[2], 311)

    var/list/L3 = list(10, 25, 30)
    CHECK_EQ(idx_h_lk_plain_and(L3, bk, ck), 311)
    CHECK_EQ(L3[2], 311)
    var/list/L4 = list(10, 0, 30)
    CHECK_EQ(idx_h_lk_plain_and(L4, bk, ck), 0)
    CHECK_EQ(L4[2], 0)

    var/list/L5 = list(10, 0, 30)
    CHECK_EQ(idx_h_lk_reuse_k(L5, bk), 211)
    CHECK_EQ(L5[2], 211)
    var/list/L6 = list(10, 0, 30)
    CHECK_EQ(idx_h_lk_reuse_list_k(L6, bk), 10)
    CHECK_EQ(L6[2], 10)
    CHECK_EQ(L6[1], 10)

    var/datum/idx_node/a1 = new("A1", 0, 111, 121)
    a1.idx_i = 1
    a1.idx_list = list(11, 0, 13)
    CHECK_EQ(idx_h_lk_obj_or_c(a1, bk, ck), 311)
    CHECK_EQ(a1.idx_list[2], 311)
    CHECK_EQ(idx_h_lk_obj_and_c(a1, bk, dk), 411)
    CHECK_EQ(a1.idx_list[2], 411)

    a1.idx_list[2] = 0
    CHECK_EQ(idx_h_lk_obj_or_ay(a1, bk), 111)
    CHECK_EQ(a1.idx_list[2], 111)
    a1.idx_list[2] = 0
    CHECK_EQ(idx_h_lk_obj_or_by(a1, bk), 211)
    CHECK_EQ(a1.idx_list[2], 211)

    a1.idx_list = list(0, 19, 13)
    CHECK_EQ(idx_h_lk_same_obj_list(a1, bk), 19)
    CHECK_EQ(a1.idx_list[1], 19)
    a1.idx_list = list(0, 19, 13)
    CHECK_EQ(idx_h_lk_same_obj_ay_dirty(a1, oth), 111)
    CHECK_EQ(a1.idx_list[1], 111)

    var/datum/idx_node/a2 = new("A2", 0, 111, 121)
    a2.idx_list = list(11, 0, 13)
    CHECK_EQ(idx_h_lk_both_or(a2, bk, ck, dk), 352)
    CHECK_EQ(a2.idx_list[2], 352)
    CHECK_EQ(a2.idx_list[1], 11)
    CHECK_EQ(ck.idx_list[2], 352)
    CHECK_EQ(idx_h_lk_both_or(a2, bk, ck, dk), 352)

    a2.idx_list = list(11, 0, 13)
    CHECK_EQ(idx_h_lk_both_or_dirty(a2, bk, ck, dk, oth), 352)
    CHECK_EQ(a2.idx_list[2], 352)
    a2.idx_list = list(11, 29, 13)
    CHECK_EQ(idx_h_lk_both_and(a2, bk, ck, dk), 352)
    CHECK_EQ(a2.idx_list[2], 352)

    var/datum/idx_node/a3 = new("A3")
    a3.idx_list = list(0, 44)
    CHECK_EQ(idx_h_same_list_or_fresh(a3), 44)
    CHECK_EQ(a3.idx_list[1], 44)
    a3.idx_list = list(0, 44)
    CHECK_EQ(idx_h_same_list_or_dirty(a3, oth), 44)
    CHECK_EQ(a3.idx_list[1], 44)
    a3.idx_list = list(1, 55)
    CHECK_EQ(idx_h_same_list_and_dirty(a3, oth), 55)
    CHECK_EQ(a3.idx_list[1], 55)

/proc/idx_h_adj_read_a(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c, datum/idx_node/d)
    a.idx_list[b.idx_i] ||= c.idx_list[d.idx_i]
    return a.idx_z

/proc/idx_h_adj_read_b(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c, datum/idx_node/d)
    a.idx_list[b.idx_i] ||= c.idx_list[d.idx_i]
    return b.idx_z

/proc/idx_h_adj_read_c(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c, datum/idx_node/d)
    a.idx_list[b.idx_i] ||= c.idx_list[d.idx_i]
    return c.idx_z

/proc/idx_h_adj_read_d(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c, datum/idx_node/d)
    a.idx_list[b.idx_i] ||= c.idx_list[d.idx_i]
    return d.idx_z

/proc/idx_test_list_adjacent_reads()
    var/datum/idx_node/b = new("B", 0, 211, 221)
    b.idx_i = 2
    var/datum/idx_node/c = new("C", 0, 311, 321)
    c.idx_list = list(351, 352, 353)
    var/datum/idx_node/d = new("D", 0, 411, 421)
    d.idx_i = 2

    var/datum/idx_node/a_skip = new("AS", 0, 111, 121)
    a_skip.idx_list = list(11, 55, 13)
    var/datum/idx_node/a_take = new("AT", 0, 111, 121)
    a_take.idx_list = list(11, 0, 13)

    CHECK_EQ(idx_h_adj_read_a(a_skip, b, c, d), 121)
    CHECK_EQ(idx_h_adj_read_a(a_take, b, c, d), 121)
    CHECK_EQ(a_take.idx_list[2], 352)

    a_take.idx_list[2] = 0
    CHECK_EQ(idx_h_adj_read_b(a_skip, b, c, d), 221)
    CHECK_EQ(idx_h_adj_read_b(a_take, b, c, d), 221)

    a_take.idx_list[2] = 0
    CHECK_EQ(idx_h_adj_read_c(a_skip, b, c, d), 321)
    CHECK_EQ(idx_h_adj_read_c(a_take, b, c, d), 321)

    a_take.idx_list[2] = 0
    CHECK_EQ(idx_h_adj_read_d(a_skip, b, c, d), 421)
    CHECK_EQ(idx_h_adj_read_d(a_take, b, c, d), 421)

/proc/idx_h_assoc_lit_or(list/A, list/B)
    return (A["k"] ||= B["other"])

/proc/idx_h_assoc_lit_and(list/A, list/B)
    A["k"] &&= B["other"]

/proc/idx_h_assoc_field_or(list/A, list/B, datum/idx_node/k, datum/idx_node/m)
    return (A[k.idx_k] ||= B[m.idx_k])

/proc/idx_h_assoc_obj_or(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c, datum/idx_node/d)
    return (a.idx_map[b.idx_k] ||= c.idx_map[d.idx_k])

/proc/idx_h_assoc_obj_and(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c, datum/idx_node/d)
    return (a.idx_map[b.idx_k] &&= c.idx_map[d.idx_k])

/proc/idx_h_assoc_obj_reuse_a(datum/idx_node/a, datum/idx_node/b)
    return (a.idx_map[b.idx_k] ||= a.idx_y)

/proc/idx_h_assoc_obj_reuse_b(datum/idx_node/a, datum/idx_node/b)
    return (a.idx_map[b.idx_k] ||= b.idx_y)

/proc/idx_test_list_assoc_string_keys()
    var/list/A = list("k" = null, "keep" = 1)
    var/list/B = list("k" = 111, "other" = 222)
    CHECK_EQ(idx_h_assoc_lit_or(A, B), 222)
    CHECK_EQ(A["k"], 222)
    CHECK_EQ(A["keep"], 1)
    CHECK_EQ(A["other"], null)

    var/list/A2 = list("k" = "yes", "keep" = 1)
    var/list/B2 = list("k" = 111, "other" = 333)
    idx_h_assoc_lit_and(A2, B2)
    CHECK_EQ(A2["k"], 333)
    CHECK_EQ(A2["keep"], 1)
    CHECK_EQ(A2["other"], null)

    var/datum/idx_node/bk = new("BK", 0, 211, 221)
    bk.idx_k = "kb"
    var/datum/idx_node/ck = new("CK", 0, 311, 321)
    ck.idx_k = "kc"
    ck.idx_map = list("kc" = 361, "kd" = 362, "kb" = 363)
    var/datum/idx_node/dk = new("DK", 0, 411, 421)
    dk.idx_k = "kd"

    var/list/A3 = list("kb" = null, "keep" = 9)
    var/list/B3 = list("kd" = 477, "kb" = 999)
    CHECK_EQ(idx_h_assoc_field_or(A3, B3, bk, dk), 477)
    CHECK_EQ(A3["kb"], 477)
    CHECK_EQ(A3["kd"], null)
    CHECK_EQ(A3["keep"], 9)

    var/datum/idx_node/a = new("A", 0, 111, 121)
    a.idx_map = list("kb" = null, "keep" = 7)
    CHECK_EQ(idx_h_assoc_obj_or(a, bk, ck, dk), 362)
    CHECK_EQ(a.idx_map["kb"], 362)
    CHECK_EQ(a.idx_map["kd"], null)
    CHECK_EQ(a.idx_map["keep"], 7)

    a.idx_map["kb"] = 55
    CHECK_EQ(idx_h_assoc_obj_and(a, bk, ck, dk), 362)
    CHECK_EQ(a.idx_map["kb"], 362)

    a.idx_map["kb"] = null
    CHECK_EQ(idx_h_assoc_obj_reuse_a(a, bk), 111)
    CHECK_EQ(a.idx_map["kb"], 111)
    a.idx_map["kb"] = null
    CHECK_EQ(idx_h_assoc_obj_reuse_b(a, bk), 211)
    CHECK_EQ(a.idx_map["kb"], 211)

/proc/idx_h_objkey_or(list/M, datum/idx_node/k1, list/N, datum/idx_node/k2)
    return (M[k1] ||= N[k2])

/proc/idx_h_objkey_and(list/M, datum/idx_node/k1, list/N, datum/idx_node/k2)
    return (M[k1] &&= N[k2])

/proc/idx_h_objkey_field_or(datum/idx_node/a, datum/idx_node/k1, datum/idx_node/b, datum/idx_node/k2)
    return (a.idx_map[k1] ||= b.idx_map[k2])

/proc/idx_h_objkey_field_ops(datum/idx_node/a, datum/idx_node/k1, datum/idx_node/b, datum/idx_node/k2)
    a.idx_map[k1] = b.idx_map[k2]
    a.idx_map[k1] += b.idx_map[k2]
    return (a.idx_map[k1] := a.idx_map[k1] + 5)

/proc/idx_h_objkey_safe_or(list/M, datum/idx_node/k1, list/N, datum/idx_node/k2)
    return (M?[k1] ||= N[k2])

/proc/idx_h_objkey_safe_field_add(datum/idx_node/a, datum/idx_node/k1, datum/idx_node/b, datum/idx_node/k2)
    return (a?.idx_map[k1] += b.idx_map[k2])

/proc/idx_test_list_object_keys()
    var/datum/idx_node/k1 = new("K1")
    var/datum/idx_node/k2 = new("K2")
    var/datum/idx_node/k3 = new("K3")

    var/list/M = list()
    M[k1] = 0
    M[k3] = 99
    var/list/N = list()
    N[k1] = 555
    N[k2] = 77

    CHECK_EQ(idx_h_objkey_or(M, k1, N, k2), 77)
    CHECK_EQ(M[k1], 77)
    CHECK_EQ(M[k2], null)
    CHECK_EQ(M[k3], 99)
    CHECK_EQ(idx_h_objkey_or(M, k1, N, k2), 77)

    N[k2] = 88
    CHECK_EQ(idx_h_objkey_and(M, k1, N, k2), 88)
    CHECK_EQ(M[k1], 88)
    CHECK_EQ(M[k2], null)
    M[k1] = 0
    CHECK_EQ(idx_h_objkey_and(M, k1, N, k2), 0)
    CHECK_EQ(M[k1], 0)

    var/datum/idx_node/a = new("A")
    var/datum/idx_node/b = new("B")
    a.idx_map[k1] = null
    a.idx_map[k3] = 12
    b.idx_map[k2] = 30
    CHECK_EQ(idx_h_objkey_field_or(a, k1, b, k2), 30)
    CHECK_EQ(a.idx_map[k1], 30)
    CHECK_EQ(a.idx_map[k2], null)
    CHECK_EQ(idx_h_objkey_field_ops(a, k1, b, k2), 65)
    CHECK_EQ(a.idx_map[k1], 65)
    CHECK_EQ(a.idx_map[k3], 12)

    CHECK_EQ(idx_h_objkey_safe_or(null, k1, N, k2), null)
    M[k1] = 0
    CHECK_EQ(idx_h_objkey_safe_or(M, k1, N, k2), 88)
    CHECK_EQ(M[k1], 88)
    CHECK_EQ(M[k2], null)

    CHECK_EQ(idx_h_objkey_safe_field_add(null, k1, b, k2), null)
    CHECK_EQ(idx_h_objkey_safe_field_add(a, k1, b, k2), 95)
    CHECK_EQ(a.idx_map[k1], 95)
    CHECK_EQ(a.idx_map[k2], null)

/proc/idx_test_list_ops_plain_and_compound()
    var/datum/idx_node/a = new("A")
    var/datum/idx_node/b = new("B")
    var/datum/idx_node/c = new("C")
    var/datum/idx_node/d = new("D")
    a.idx_list = list(100, 10, 999)
    b.idx_i = 2
    c.idx_list = list(4, 3, 5)
    d.idx_i = 2

    a.idx_list[b.idx_i] = c.idx_list[d.idx_i]
    CHECK_EQ(a.idx_list[2], 3)
    var/rv = (a.idx_list[b.idx_i] = c.idx_list[1] + 16)
    CHECK_EQ(rv, 20)
    CHECK_EQ(a.idx_list[2], 20)

    a.idx_list[b.idx_i] := c.idx_list[3] + 15
    CHECK_EQ(a.idx_list[2], 20)
    rv = (a.idx_list[b.idx_i] := 24)
    CHECK_EQ(rv, 24)
    CHECK_EQ(a.idx_list[2], 24)

    a.idx_list[b.idx_i] += c.idx_list[1]
    CHECK_EQ(a.idx_list[2], 28)
    rv = (a.idx_list[b.idx_i] -= c.idx_list[2])
    CHECK_EQ(rv, 25)
    CHECK_EQ(a.idx_list[2], 25)
    a.idx_list[b.idx_i] *= c.idx_list[1]
    CHECK_EQ(a.idx_list[2], 100)
    rv = (a.idx_list[b.idx_i] /= c.idx_list[3])
    CHECK_EQ(rv, 20)
    CHECK_EQ(a.idx_list[2], 20)
    a.idx_list[b.idx_i] %= 6
    CHECK_EQ(a.idx_list[2], 2)
    a.idx_list[b.idx_i] = 17
    rv = (a.idx_list[b.idx_i] %%= c.idx_list[3])
    CHECK_EQ(rv, 2)
    CHECK_EQ(a.idx_list[2], 2)

    a.idx_list[b.idx_i] = 10
    a.idx_list[b.idx_i] |= c.idx_list[3]
    CHECK_EQ(a.idx_list[2], 15)
    rv = (a.idx_list[b.idx_i] &= 12)
    CHECK_EQ(rv, 12)
    a.idx_list[b.idx_i] ^= c.idx_list[3]
    CHECK_EQ(a.idx_list[2], 9)
    rv = (a.idx_list[b.idx_i] <<= 2)
    CHECK_EQ(rv, 36)
    a.idx_list[b.idx_i] >>= 1
    CHECK_EQ(a.idx_list[2], 18)

    var/branch = 0
    if(a.idx_list[b.idx_i] -= 18)
        branch = 1
    CHECK_EQ(branch, 0)
    CHECK_EQ(a.idx_list[2], 0)
    if(a.idx_list[b.idx_i] += 7)
        branch = 2
    CHECK_EQ(branch, 2)
    CHECK_EQ(a.idx_list[2], 7)

    CHECK_EQ(a.idx_list[1], 100)
    CHECK_EQ(a.idx_list[3], 999)
    CHECK_EQ(c.idx_list[2], 3)

/proc/idx_h_2d_or(list/M)
    return (M[1][2] ||= M[2][1])

/proc/idx_h_2d_and(list/M)
    return (M[1][2] &&= M[2][1])

/proc/idx_h_grid_or(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c, datum/idx_node/d, datum/idx_node/e)
    return (a.idx_grid[b.idx_i][c.idx_i] ||= d.idx_list[e.idx_i])

/proc/idx_h_grid_and(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c, datum/idx_node/d, datum/idx_node/e)
    return (a.idx_grid[b.idx_i][c.idx_i] &&= d.idx_list[e.idx_i])

/proc/idx_h_grid_safe_or(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c, datum/idx_node/d, datum/idx_node/e)
    return (a?.idx_grid[b.idx_i]?[c.idx_i] ||= d.idx_list[e.idx_i])

/proc/idx_h_grid_safe_add(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c, datum/idx_node/d, datum/idx_node/e)
    return (a?.idx_grid[b.idx_i]?[c.idx_i] += d.idx_list[e.idx_i])

/proc/idx_test_nested_2d_lists()
    var/list/M = list(list(1, 0), list(77, 88))
    CHECK_EQ(idx_h_2d_or(M), 77)
    CHECK_EQ(M[1][1], 1)
    CHECK_EQ(M[1][2], 77)
    CHECK_EQ(M[2][1], 77)
    CHECK_EQ(M[2][2], 88)

    var/list/M2 = list(list(1, 5), list(66, 88))
    CHECK_EQ(idx_h_2d_and(M2), 66)
    CHECK_EQ(M2[1][2], 66)
    CHECK_EQ(M2[2][1], 66)

    var/datum/idx_node/a = new("A")
    var/datum/idx_node/b = new("B")
    b.idx_i = 2
    var/datum/idx_node/c = new("C")
    c.idx_i = 1
    var/datum/idx_node/d = new("D")
    d.idx_list = list(451, 452, 453)
    var/datum/idx_node/e = new("E")
    e.idx_i = 3

    a.idx_grid = list(list(1, 2), list(0, 4))
    CHECK_EQ(idx_h_grid_or(a, b, c, d, e), 453)
    CHECK_EQ(a.idx_grid[2][1], 453)
    CHECK_EQ(a.idx_grid[2][2], 4)
    CHECK_EQ(a.idx_grid[1][1], 1)

    a.idx_grid[2][1] = 66
    CHECK_EQ(idx_h_grid_and(a, b, c, d, e), 453)
    CHECK_EQ(a.idx_grid[2][1], 453)

    a.idx_grid[b.idx_i][c.idx_i] = 10
    a.idx_grid[b.idx_i][c.idx_i] += d.idx_list[1]
    CHECK_EQ(a.idx_grid[2][1], 461)
    var/rv = (a.idx_grid[b.idx_i][c.idx_i] := 55)
    CHECK_EQ(rv, 55)
    CHECK_EQ(a.idx_grid[2][1], 55)

    a.idx_grid = list(list(1, 2), null)
    CHECK_EQ(idx_h_grid_safe_or(a, b, c, d, e), null)
    CHECK_EQ(idx_h_grid_safe_add(a, b, c, d, e), null)
    a.idx_grid = list(list(1, 2), list(0, 4))
    CHECK_EQ(idx_h_grid_safe_or(a, b, c, d, e), 453)
    CHECK_EQ(a.idx_grid[2][1], 453)
    CHECK_EQ(idx_h_grid_safe_add(a, b, c, d, e), 906)
    CHECK_EQ(a.idx_grid[2][1], 906)

/proc/idx_h_flf_or(datum/idx_node/a, datum/idx_node/b)
    return (a.idx_list[1]:idx_x ||= b.idx_list[2]:idx_y)

/proc/idx_h_flf_and(datum/idx_node/a, datum/idx_node/b)
    return (a.idx_list[1]:idx_x &&= b.idx_list[2]:idx_y)

/proc/idx_test_list_of_objects()
    var/datum/idx_node/a = new("A", 500, 10, 99)
    var/datum/idx_node/b = new("B", 600, 20, 99)
    var/datum/idx_node/ax = new("AX", 0, 1, 99)
    var/datum/idx_node/ax_ch = new("AXCH", 0, 2, 99)
    ax.idx_child = ax_ch
    var/datum/idx_node/b0 = new("B0", 0, 60, 99)
    var/datum/idx_node/by = new("BY", 0, 61, 99)
    a.idx_list = list(ax)
    b.idx_list = list(b0, by)

    CHECK_EQ(idx_h_flf_or(a, b), 61)
    CHECK_EQ(ax.idx_x, 61)
    CHECK_EQ(a.idx_x, 500)

    by.idx_y = 62
    CHECK_EQ(idx_h_flf_and(a, b), 62)
    CHECK_EQ(ax.idx_x, 62)

    a.idx_list[1].idx_child.idx_x = by.idx_y
    CHECK_EQ(ax_ch.idx_x, 62)
    a.idx_list[1].idx_child.idx_x += b.idx_y
    CHECK_EQ(ax_ch.idx_x, 82)
    ax_ch.idx_x = 0
    CHECK_EQ((a.idx_list[1].idx_child.idx_x ||= b.idx_y), 20)
    CHECK_EQ(ax_ch.idx_x, 20)
    CHECK_EQ((a.idx_list[1].idx_child.idx_x &&= by.idx_y), 62)
    CHECK_EQ(ax_ch.idx_x, 62)
    CHECK_EQ(a.idx_x, 500)
    CHECK_EQ(by.idx_x, 0)

    var/list/objs = list(ax, b0)
    var/r2 = (objs[1].idx_x = (objs[2].idx_x = 73))
    CHECK_EQ(r2, 73)
    CHECK_EQ(ax.idx_x, 73)
    CHECK_EQ(b0.idx_x, 73)

/proc/idx_test_list_of_objects_assign_into()
    var/datum/idx_node/a = new("A", 500, 10, 99)
    var/datum/idx_node/ax = new("AX", 62, 1, 99)
    var/datum/idx_node/ax_ch = new("AXCH", 82, 2, 99)
    var/datum/idx_node/ax_can = new("AXCAN", 901, 3, 99)
    ax.idx_child = ax_ch
    ax_ch.idx_child = ax_can
    a.idx_list = list(ax)

    var/rv = (a.idx_list[1].idx_child.idx_x := 90)
    CHECK_EQ(rv, 90)
    CHECK_EQ(ax_ch.idx_x, 90)
    CHECK_EQ(ax_can.idx_x, 901)
    CHECK_EQ(ax.idx_x, 62)
    CHECK_EQ(a.idx_x, 500)

    a.idx_list[1].idx_child.idx_x := 91
    CHECK_EQ(ax_ch.idx_x, 91)
    CHECK_EQ(ax_can.idx_x, 901)

/proc/idx_reset_deep_list(datum/idx_node/a, datum/idx_node/ax, datum/idx_node/ax_ch, datum/idx_node/ax_can, datum/idx_node/b, dst_x, rhs_y)
    a.idx_x = 500
    a.idx_child = ax
    a.idx_list = list(ax)
    ax.idx_x = 62
    ax.idx_child = ax_ch
    ax_ch.idx_x = dst_x
    ax_ch.idx_child = ax_can
    ax_can.idx_x = 901
    b.idx_y = rhs_y

/proc/idx_test_list_of_objects_deep_compound()
    var/datum/idx_node/a = new("A", 500, 10, 99)
    var/datum/idx_node/ax = new("AX", 62, 1, 99)
    var/datum/idx_node/ax_ch = new("AXCH", 20, 2, 99)
    var/datum/idx_node/ax_can = new("AXCAN", 901, 3, 99)
    var/datum/idx_node/b = new("B", 600, 7, 99)

    idx_reset_deep_list(a, ax, ax_ch, ax_can, b, 20, 7)
    var/r_add = (a.idx_list[1].idx_child.idx_x += b.idx_y)
    CHECK_EQ(r_add, 27)
    CHECK_EQ(ax_ch.idx_x, 27)
    CHECK_EQ(ax_can.idx_x, 901)

    idx_reset_deep_list(a, ax, ax_ch, ax_can, b, 25, 9)
    var/r_sub = (a.idx_list[1].idx_child.idx_x -= b.idx_y)
    CHECK_EQ(r_sub, 16)
    CHECK_EQ(ax_ch.idx_x, 16)
    CHECK_EQ(ax_can.idx_x, 901)

    idx_reset_deep_list(a, ax, ax_ch, ax_can, b, 6, 7)
    var/r_mul = (a.idx_list[1].idx_child.idx_x *= b.idx_y)
    CHECK_EQ(r_mul, 42)
    CHECK_EQ(ax_ch.idx_x, 42)
    CHECK_EQ(ax_can.idx_x, 901)

    idx_reset_deep_list(a, ax, ax_ch, ax_can, b, 36, 4)
    var/r_div = (a.idx_list[1].idx_child.idx_x /= b.idx_y)
    CHECK_EQ(r_div, 9)
    CHECK_EQ(ax_ch.idx_x, 9)
    CHECK_EQ(ax_can.idx_x, 901)

    idx_reset_deep_list(a, ax, ax_ch, ax_can, b, 29, 6)
    var/r_mod = (a.idx_list[1].idx_child.idx_x %= b.idx_y)
    CHECK_EQ(r_mod, 5)
    CHECK_EQ(ax_ch.idx_x, 5)
    CHECK_EQ(ax_can.idx_x, 901)

    idx_reset_deep_list(a, ax, ax_ch, ax_can, b, 23, 5)
    var/r_fmod = (a.idx_list[1].idx_child.idx_x %%= b.idx_y)
    CHECK_EQ(r_fmod, 3)
    CHECK_EQ(ax_ch.idx_x, 3)
    CHECK_EQ(ax_can.idx_x, 901)

    idx_reset_deep_list(a, ax, ax_ch, ax_can, b, 14, 11)
    var/r_and = (a.idx_list[1].idx_child.idx_x &= b.idx_y)
    CHECK_EQ(r_and, 10)
    CHECK_EQ(ax_ch.idx_x, 10)
    CHECK_EQ(ax_can.idx_x, 901)

    idx_reset_deep_list(a, ax, ax_ch, ax_can, b, 10, 5)
    var/r_or = (a.idx_list[1].idx_child.idx_x |= b.idx_y)
    CHECK_EQ(r_or, 15)
    CHECK_EQ(ax_ch.idx_x, 15)
    CHECK_EQ(ax_can.idx_x, 901)

    idx_reset_deep_list(a, ax, ax_ch, ax_can, b, 13, 6)
    var/r_xor = (a.idx_list[1].idx_child.idx_x ^= b.idx_y)
    CHECK_EQ(r_xor, 11)
    CHECK_EQ(ax_ch.idx_x, 11)
    CHECK_EQ(ax_can.idx_x, 901)

    idx_reset_deep_list(a, ax, ax_ch, ax_can, b, 5, 2)
    var/r_shl = (a.idx_list[1].idx_child.idx_x <<= b.idx_y)
    CHECK_EQ(r_shl, 20)
    CHECK_EQ(ax_ch.idx_x, 20)
    CHECK_EQ(ax_can.idx_x, 901)

    idx_reset_deep_list(a, ax, ax_ch, ax_can, b, 28, 2)
    var/r_shr = (a.idx_list[1].idx_child.idx_x >>= b.idx_y)
    CHECK_EQ(r_shr, 7)
    CHECK_EQ(ax_ch.idx_x, 7)
    CHECK_EQ(ax_can.idx_x, 901)

    idx_reset_deep_list(a, ax, ax_ch, ax_can, b, 12, 31)
    var/r_dir_ai = (a.idx_child.idx_child.idx_x := b.idx_y)
    CHECK_EQ(r_dir_ai, 31)
    CHECK_EQ(ax_ch.idx_x, 31)
    CHECK_EQ(ax_can.idx_x, 901)

    idx_reset_deep_list(a, ax, ax_ch, ax_can, b, 12, 8)
    var/r_dir_add = (a.idx_child.idx_child.idx_x += b.idx_y)
    CHECK_EQ(r_dir_add, 20)
    CHECK_EQ(ax_ch.idx_x, 20)
    CHECK_EQ(ax_can.idx_x, 901)

    idx_reset_deep_list(a, ax, ax_ch, ax_can, b, 13, 32)
    var/r_safe_ai = (a?.idx_list[1].idx_child.idx_x := b.idx_y)
    CHECK_EQ(r_safe_ai, 32)
    CHECK_EQ(ax_ch.idx_x, 32)
    CHECK_EQ(ax_can.idx_x, 901)

    idx_reset_deep_list(a, ax, ax_ch, ax_can, b, 13, 9)
    var/r_safe_add = (a?.idx_list[1].idx_child.idx_x += b.idx_y)
    CHECK_EQ(r_safe_add, 22)
    CHECK_EQ(ax_ch.idx_x, 22)
    CHECK_EQ(ax_can.idx_x, 901)

/proc/idx_h_vars_safe_or(datum/idx_node/a, datum/idx_node/b)
    return (a?.vars["idx_x"] ||= b.vars["idx_y"])

/proc/idx_h_vars_safe_and(datum/idx_node/a, datum/idx_node/b)
    return (a?.vars["idx_x"] &&= b.vars["idx_y"])

/proc/idx_h_vars_safe_add(datum/idx_node/a, datum/idx_node/b)
    return (a?.vars["idx_x"] += b.vars["idx_y"])

/proc/idx_h_vars_safe_assign_into(datum/idx_node/a, datum/idx_node/b)
    return (a?.vars["idx_x"] := b.vars["idx_y"])

/proc/idx_h_vars_safe_child_or(datum/idx_node/a, datum/idx_node/b)
    return (a?.idx_child.vars["idx_x"] ||= b.vars["idx_y"])

/proc/idx_h_vars_safe_null_skip(datum/idx_node/a)
    return (a?.vars[idx_key_hit("idx_x", "vnull")] ||= idx_rhs_hit(55, "vnull"))

/proc/idx_test_vars_access()
    idx_reset()
    var/datum/idx_node/a = new("A", 0, 10, 99)
    var/datum/idx_node/b = new("B", 700, 44, 99)

    a.vars["idx_x"] = b.vars["idx_y"]
    CHECK_EQ(a.idx_x, 44)
    a.vars["idx_x"] += b.idx_y
    CHECK_EQ(a.idx_x, 88)
    CHECK_EQ((a.vars["idx_x"] := 12), 12)
    CHECK_EQ(a.idx_x, 12)
    CHECK_EQ((a.vars["idx_x"] &&= b.vars["idx_y"]), 44)
    CHECK_EQ(a.idx_x, 44)
    a.idx_x = 0
    CHECK_EQ((a.vars["idx_x"] ||= b.vars["idx_y"]), 44)
    CHECK_EQ(a.idx_x, 44)
    CHECK_EQ(b.idx_x, 700)

    var/datum/idx_node/e1 = new("E1", 0, 11, 99)
    var/datum/idx_node/e2 = new("E2", 800, 33, 99)
    var/list/L = list(e1, e2)
    CHECK_EQ((L[1].vars["idx_x"] ||= L[2].vars["idx_y"]), 33)
    CHECK_EQ(e1.idx_x, 33)
    L[1].vars["idx_x"] += L[2].vars["idx_y"]
    CHECK_EQ(e1.idx_x, 66)
    CHECK_EQ(e2.idx_x, 800)

    idx_gvar = 0
    CHECK_EQ((global.vars["idx_gvar"] ||= b.vars["idx_y"]), 44)
    CHECK_EQ(idx_gvar, 44)
    global.vars["idx_gvar"] += 6
    CHECK_EQ(idx_gvar, 50)

    CHECK_EQ(idx_h_vars_safe_or(null, b), null)
    CHECK_EQ(idx_h_vars_safe_and(null, b), null)
    CHECK_EQ(idx_h_vars_safe_add(null, b), null)
    CHECK_EQ(idx_h_vars_safe_assign_into(null, b), null)
    CHECK_EQ(idx_h_vars_safe_null_skip(null), null)
    CHECK_EQ(idx_key_hits, 0)
    CHECK_EQ(idx_rhs_hits, 0)

    a.idx_x = 0
    CHECK_EQ(idx_h_vars_safe_or(a, b), 44)
    CHECK_EQ(a.idx_x, 44)
    b.idx_y = 51
    CHECK_EQ(idx_h_vars_safe_and(a, b), 51)
    CHECK_EQ(a.idx_x, 51)
    CHECK_EQ(idx_h_vars_safe_add(a, b), 102)
    CHECK_EQ(a.idx_x, 102)
    b.idx_y = 77
    CHECK_EQ(idx_h_vars_safe_assign_into(a, b), 77)
    CHECK_EQ(a.idx_x, 77)
    CHECK_EQ(b.idx_x, 700)

    var/datum/idx_node/p = idx_mk_canary_chain(101, 0)
    CHECK_EQ(idx_h_vars_safe_child_or(p, b), 77)
    CHECK_EQ(p.idx_child.idx_x, 77)
    CHECK_EQ(p.idx_child.idx_child.idx_x, 901)

/proc/idx_h_safe_idx_typed_call_eq(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c)
    a?.idx_list[1].idx_hop(b.idx_y).idx_x = c.idx_y

/proc/idx_h_safe_idx_typed_call_or(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c)
    return (a?.idx_list[1].idx_hop(b.idx_y).idx_x ||= c.idx_y)

/proc/idx_h_safe_idx_typed_call_add(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c)
    a?.idx_list[1].idx_hop(b.idx_y).idx_x += c.idx_y

/proc/idx_h_safe_idx_typed_call_into(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c)
    a?.idx_list[1].idx_hop(b.idx_y).idx_x := c.idx_y

/proc/idx_h_safe_idx_colon_call_eq(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c)
    a?.idx_list[1]:idx_hop(b.idx_y).idx_x = c.idx_y

/proc/idx_h_safe_idx_colon_call_add(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c)
    a?.idx_list[1]:idx_hop(b.idx_y):idx_x += c.idx_y

/proc/idx_h_safe_idx_untyped_call_or(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c)
    return (a?.idx_list[1].idx_untyped(b.idx_y).idx_x ||= c.idx_y)

/proc/idx_h_safe_idx_untyped_call_into(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c)
    a?.idx_list[1]:idx_untyped(b.idx_y):idx_x := c.idx_y

/proc/idx_h_safe_call_index_and(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c)
    return (a?.idx_get_list(b.idx_y)[2] &&= c.idx_y)

/proc/idx_h_safe_call_index_into(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c)
    a?.idx_get_list(b.idx_y)[1] := c.idx_y

/proc/idx_h_safe_call_field_list_add(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c)
    a?.idx_hop(b.idx_y).idx_list[2] += c.idx_y

/proc/idx_test_calls_after_index()
    idx_reset()
    var/datum/idx_node/a = new("A", 100, 10, 99)
    var/datum/idx_node/el = new("EL", 200, 20, 99)
    var/datum/idx_node/dst = new("DST", 0, 30, 99)
    el.idx_next = dst
    a.idx_list = list(el)
    a.idx_next = dst
    dst.idx_list = list(10, 20)

    var/datum/idx_node/b = new("B", 500, 7, 99)
    var/datum/idx_node/b_dst = new("BDST", 900, 8, 99)
    b.idx_next = b_dst
    b.idx_list = list(800, 801)

    var/datum/idx_node/c = new("C", 600, 55, 99)

    var/list/L = list(el)
    L[1].idx_hop(b.idx_y).idx_x = c.idx_y
    CHECK_EQ(dst.idx_x, 55)
    CHECK_EQ(b_dst.idx_x, 900)
    CHECK_EQ(idx_trace, "hop:EL(7)")

    idx_reset()
    L[1]:idx_hop(b.idx_y):idx_x += 5
    CHECK_EQ(dst.idx_x, 60)
    CHECK_EQ(idx_trace, "hop:EL(7)")

    idx_reset()
    dst.idx_x = 0
    idx_h_safe_idx_typed_call_eq(a, b, c)
    CHECK_EQ(dst.idx_x, 55)
    CHECK_EQ(b_dst.idx_x, 900)
    CHECK_EQ(idx_trace, "hop:EL(7)")

    idx_reset()
    dst.idx_x = 0
    CHECK_EQ(idx_h_safe_idx_typed_call_or(a, b, c), 55)
    CHECK_EQ(dst.idx_x, 55)
    CHECK_EQ(idx_trace, "hop:EL(7)")

    idx_reset()
    idx_h_safe_idx_typed_call_add(a, b, c)
    CHECK_EQ(dst.idx_x, 110)
    CHECK_EQ(idx_trace, "hop:EL(7)")

    idx_reset()
    c.idx_y = 71
    idx_h_safe_idx_typed_call_into(a, b, c)
    CHECK_EQ(dst.idx_x, 71)
    CHECK_EQ(a.idx_x, 100)
    CHECK_EQ(el.idx_x, 200)
    CHECK_EQ(idx_trace, "hop:EL(7)")

    idx_reset()
    c.idx_y = 33
    idx_h_safe_idx_colon_call_eq(a, b, c)
    CHECK_EQ(dst.idx_x, 33)
    idx_h_safe_idx_colon_call_add(a, b, c)
    CHECK_EQ(dst.idx_x, 66)
    CHECK_EQ(idx_trace, "hop:EL(7);hop:EL(7)")

    idx_reset()
    dst.idx_x = 0
    c.idx_y = 44
    CHECK_EQ(idx_h_safe_idx_untyped_call_or(a, b, c), 44)
    CHECK_EQ(dst.idx_x, 44)
    c.idx_y = 48
    idx_h_safe_idx_untyped_call_into(a, b, c)
    CHECK_EQ(dst.idx_x, 48)
    CHECK_EQ(idx_trace, "uhop:EL(7);uhop:EL(7)")

    idx_reset()
    var/datum/idx_node/la = new("LA")
    la.idx_list = list(10, 20)
    la.idx_next = dst
    c.idx_y = 88
    CHECK_EQ(idx_h_safe_call_index_and(null, b, c), null)
    CHECK_EQ(idx_h_safe_call_index_and(la, b, c), 88)
    CHECK_EQ(la.idx_list[2], 88)
    CHECK_EQ(la.idx_list[1], 10)
    c.idx_y = 91
    idx_h_safe_call_index_into(la, b, c)
    CHECK_EQ(la.idx_list[1], 91)
    CHECK_EQ(idx_trace, "gl:LA(7);gl:LA(7)")

    idx_reset()
    c.idx_y = 15
    idx_h_safe_call_field_list_add(la, b, c)
    CHECK_EQ(dst.idx_list[2], 35)
    CHECK_EQ(dst.idx_list[1], 10)
    CHECK_EQ(b.idx_list[2], 801)
    CHECK_EQ(idx_trace, "hop:LA(7)")

/proc/idx_test_side_effects_once()
    var/list/L = list(0, 20)
    idx_reset()
    L[idx_key_hit(1, "or_t")] ||= idx_rhs_hit(42, "or_t")
    CHECK_EQ(L[1], 42)
    CHECK_EQ(idx_trace, "k:or_t;r:or_t")

    idx_reset()
    var/r1 = (L[idx_key_hit(1, "or_s")] ||= idx_rhs_hit(99, "or_s"))
    CHECK_EQ(r1, 42)
    CHECK_EQ(idx_trace, "k:or_s")

    idx_reset()
    var/r2 = (L[idx_key_hit(1, "and_t")] &&= idx_rhs_hit(43, "and_t"))
    CHECK_EQ(r2, 43)
    CHECK_EQ(idx_trace, "k:and_t;r:and_t")

    idx_reset()
    L[1] = 0
    var/r3 = (L[idx_key_hit(1, "and_s")] &&= idx_rhs_hit(99, "and_s"))
    CHECK_EQ(r3, 0)
    CHECK_EQ(idx_trace, "k:and_s")

    idx_reset()
    L = list(10, 0)
    idx_pick_list(L, "pl")[idx_key_hit(2, "pl")] ||= idx_rhs_hit(55, "pl")
    CHECK_EQ(L[2], 55)
    CHECK_EQ(idx_recv_hits, 1)
    CHECK_EQ(idx_key_hits, 1)
    CHECK_EQ(idx_rhs_hits, 1)

    var/datum/idx_node/a = new("A")
    a.idx_list = list(0, 10)
    idx_reset()
    idx_pick_node(a, "pn").idx_list[idx_key_hit(1, "pn")] ||= idx_rhs_hit(66, "pn")
    CHECK_EQ(a.idx_list[1], 66)
    CHECK_EQ(idx_recv_hits, 1)
    CHECK_EQ(idx_key_hits, 1)
    CHECK_EQ(idx_rhs_hits, 1)

    idx_reset()
    idx_pick_node(a, "add").idx_list[idx_key_hit(1, "add")] += idx_rhs_hit(4, "add")
    CHECK_EQ(a.idx_list[1], 70)
    CHECK_EQ(idx_recv_hits, 1)
    CHECK_EQ(idx_key_hits, 1)
    CHECK_EQ(idx_rhs_hits, 1)

    idx_reset()
    a.idx_list[1] = 0
    var/r4 = (idx_pick_node(a, "sp")?.idx_list[idx_key_hit(1, "sp")] ||= idx_rhs_hit(77, "sp"))
    CHECK_EQ(r4, 77)
    CHECK_EQ(a.idx_list[1], 77)
    CHECK_EQ(idx_trace, "p:sp;k:sp;r:sp")

    idx_reset()
    var/r5 = (idx_pick_node(null, "spn")?.idx_list[idx_key_hit(1, "spn")] ||= idx_rhs_hit(88, "spn"))
    CHECK_EQ(r5, null)
    CHECK_EQ(idx_trace, "p:spn")

    idx_reset()
    a?.idx_list[idx_key_hit(1, "sadd")] += idx_rhs_hit(5, "sadd")
    CHECK_EQ(a.idx_list[1], 82)
    CHECK_EQ(idx_key_hits, 1)
    CHECK_EQ(idx_rhs_hits, 1)

    idx_reset()
    var/datum/idx_node/dst = new("DST", 10, 0, 0)
    a.idx_next = dst
    a?.idx_hop(idx_arg_hit(9, "ha")).idx_x += idx_rhs_hit(6, "hr")
    CHECK_EQ(dst.idx_x, 16)
    CHECK_EQ(idx_hop_hits, 1)
    CHECK_EQ(idx_arg_hits, 1)
    CHECK_EQ(idx_rhs_hits, 1)

/proc/idx_h_mut_key_or(datum/idx_node/a, datum/idx_node/b, list/M)
    return (a.idx_list[b.idx_i] ||= idx_bump_key(b, 3, M[3]))

/proc/idx_h_mut_key_safe_or(datum/idx_node/a, datum/idx_node/b, list/M)
    return (a?.idx_list[b.idx_i] ||= idx_bump_key(b, 3, M[3]))

/proc/idx_h_mut_owner_list_or(datum/idx_node/a, list/alt)
    a.idx_list[1] ||= idx_swap_list(a, alt, 88)

/proc/idx_h_mut_shift_list_or(list/L)
    return (L[2] ||= idx_shift_list(L, 99))

/proc/idx_test_rhs_mutates_target()
    idx_reset()
    var/list/M = list(101, 102, 103)
    var/datum/idx_node/a = new("A")
    a.idx_list = list(10, 0, 30)
    var/datum/idx_node/b = new("B")
    b.idx_i = 2
    CHECK_EQ(idx_h_mut_key_or(a, b, M), 103)
    CHECK_EQ(b.idx_i, 3)
    CHECK_EQ(a.idx_list[2], 103)
    CHECK_EQ(a.idx_list[3], 30)

    idx_reset()
    a.idx_list = list(10, 0, 30)
    b.idx_i = 2
    CHECK_EQ(idx_h_mut_key_safe_or(a, b, M), 103)
    CHECK_EQ(b.idx_i, 3)
    CHECK_EQ(a.idx_list[2], 103)
    CHECK_EQ(a.idx_list[3], 30)

    idx_reset()
    var/list/L1 = list(0, 2)
    var/list/L2 = list(0, 20)
    a.idx_list = L1
    idx_h_mut_owner_list_or(a, L2)
    CHECK_EQ(L1[1], 88)
    CHECK_EQ(L2[1], 0)
    CHECK_EQ(a.idx_list, L2)

    idx_reset()
    var/list/Ls = list(10, 0, 30)
    CHECK_EQ(idx_h_mut_shift_list_or(Ls), 99)
    CHECK_EQ(Ls.len, 4)
    CHECK_EQ(Ls[1], 900)
    CHECK_EQ(Ls[2], 99)
    CHECK_EQ(Ls[3], 0)
    CHECK_EQ(Ls[4], 30)

/proc/idx_h_key_or_outer_or(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c, datum/idx_node/d)
    return (a.idx_list[b.idx_i ||= c.idx_i] ||= d.idx_y)

/proc/idx_h_key_or_outer_eq(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c, datum/idx_node/d)
    a.idx_list[b.idx_i ||= c.idx_i] = d.idx_y

/proc/idx_h_key_or_same_a(datum/idx_node/a, datum/idx_node/b)
    return (a.idx_list[a.idx_i ||= b.idx_i] ||= a.idx_y)

/proc/idx_h_key_or_safe_outer(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c, datum/idx_node/d)
    return (a?.idx_list[b.idx_i ||= c.idx_i] ||= d.idx_y)

/proc/idx_test_nested_list_assign()
    var/list/L = list(1, 2, 3)
    var/list/M = list(10, 20, 30)
    var/r = (L[1] = (L[2] = 55))
    CHECK_EQ(r, 55)
    CHECK_EQ(L[1], 55)
    CHECK_EQ(L[2], 55)
    CHECK_EQ(L[3], 3)

    L[1] = (M[2] = 66)
    CHECK_EQ(L[1], 66)
    CHECK_EQ(M[2], 66)
    CHECK_EQ(M[1], 10)

    L = list(0, 0, 3)
    CHECK_EQ((L[1] ||= (L[2] ||= 77)), 77)
    CHECK_EQ(L[1], 77)
    CHECK_EQ(L[2], 77)

    L = list(0, 44, 3)
    CHECK_EQ((L[1] ||= (L[2] ||= 77)), 44)
    CHECK_EQ(L[1], 44)
    CHECK_EQ(L[2], 44)

    L = list(11, 0, 3)
    CHECK_EQ((L[1] ||= (L[2] ||= 77)), 11)
    CHECK_EQ(L[1], 11)
    CHECK_EQ(L[2], 0)

    L = list(1, 2, 3)
    CHECK_EQ((L[1] &&= (L[2] &&= 88)), 88)
    CHECK_EQ(L[1], 88)
    CHECK_EQ(L[2], 88)

    L = list(1, 0, 3)
    CHECK_EQ((L[1] &&= (L[2] &&= 88)), 0)
    CHECK_EQ(L[1], 0)
    CHECK_EQ(L[2], 0)

    L = list(0, 2, 3)
    CHECK_EQ((L[1] &&= (L[2] &&= 88)), 0)
    CHECK_EQ(L[1], 0)
    CHECK_EQ(L[2], 2)

    var/datum/idx_node/c = new("C", 0, 311, 321)
    c.idx_i = 2
    var/datum/idx_node/d = new("D", 0, 411, 421)

    var/datum/idx_node/a1 = new("A1", 0, 111, 121)
    a1.idx_list = list(11, 0, 13)
    var/datum/idx_node/b1 = new("B1", 0, 211, 221)
    b1.idx_i = 0
    CHECK_EQ(idx_h_key_or_outer_or(a1, b1, c, d), 411)
    CHECK_EQ(b1.idx_i, 2)
    CHECK_EQ(a1.idx_list[2], 411)
    CHECK_EQ(a1.idx_list[1], 11)

    var/datum/idx_node/a2 = new("A2", 0, 111, 121)
    a2.idx_list = list(11, 77, 13)
    var/datum/idx_node/b2 = new("B2", 0, 211, 221)
    b2.idx_i = 0
    CHECK_EQ(idx_h_key_or_outer_or(a2, b2, c, d), 77)
    CHECK_EQ(b2.idx_i, 2)
    CHECK_EQ(a2.idx_list[2], 77)

    var/datum/idx_node/a3 = new("A3", 0, 111, 121)
    a3.idx_list = list(11, 12, 13)
    var/datum/idx_node/b3 = new("B3", 0, 211, 221)
    b3.idx_i = 0
    idx_h_key_or_outer_eq(a3, b3, c, d)
    CHECK_EQ(b3.idx_i, 2)
    CHECK_EQ(a3.idx_list[2], 411)

    var/datum/idx_node/a4 = new("A4", 0, 111, 121)
    a4.idx_i = 0
    a4.idx_list = list(11, 0, 13)
    CHECK_EQ(idx_h_key_or_same_a(a4, c), 111)
    CHECK_EQ(a4.idx_i, 2)
    CHECK_EQ(a4.idx_list[2], 111)

    var/datum/idx_node/b5 = new("B5", 0, 211, 221)
    b5.idx_i = 0
    CHECK_EQ(idx_h_key_or_safe_outer(null, b5, c, d), null)
    CHECK_EQ(b5.idx_i, 0)
    var/datum/idx_node/a5 = new("A5", 0, 111, 121)
    a5.idx_list = list(11, 0, 13)
    CHECK_EQ(idx_h_key_or_safe_outer(a5, b5, c, d), 411)
    CHECK_EQ(b5.idx_i, 2)
    CHECK_EQ(a5.idx_list[2], 411)

/proc/idx_test_safe_null_skips()
    idx_reset()
    var/list/NL = null
    var/datum/idx_node/NA = null
    var/NU = null

    CHECK_EQ((NL?[idx_key_hit(1, "l1")] = idx_rhs_hit(10, "l1")), null)
    CHECK_EQ((NL?[idx_key_hit(1, "l2")] := idx_rhs_hit(10, "l2")), null)
    CHECK_EQ((NL?[idx_key_hit(1, "l3")] += idx_rhs_hit(10, "l3")), null)
    CHECK_EQ((NL?[idx_key_hit(1, "l4")] ||= idx_rhs_hit(10, "l4")), null)
    CHECK_EQ((NL?[idx_key_hit(1, "l5")] &&= idx_rhs_hit(10, "l5")), null)
    NL?[idx_key_hit(1, "l6")] = idx_rhs_hit(10, "l6")
    NL?[idx_key_hit(1, "l7")] ||= idx_rhs_hit(10, "l7")

    CHECK_EQ((NA?.idx_list[idx_key_hit(1, "a1")] = idx_rhs_hit(10, "a1")), null)
    CHECK_EQ((NA?.idx_list[idx_key_hit(1, "a2")] := idx_rhs_hit(10, "a2")), null)
    CHECK_EQ((NA?.idx_list[idx_key_hit(1, "a3")] += idx_rhs_hit(10, "a3")), null)
    CHECK_EQ((NA?.idx_list[idx_key_hit(1, "a4")] ||= idx_rhs_hit(10, "a4")), null)
    CHECK_EQ((NA?.idx_list[idx_key_hit(1, "a5")] &&= idx_rhs_hit(10, "a5")), null)

    var/datum/idx_node/no_list = new("NOLIST")
    no_list.idx_list = null
    CHECK_EQ((no_list?.idx_list?[idx_key_hit(1, "m1")] = idx_rhs_hit(10, "m1")), null)
    CHECK_EQ((no_list?.idx_list?[idx_key_hit(1, "m2")] := idx_rhs_hit(10, "m2")), null)
    CHECK_EQ((no_list?.idx_list?[idx_key_hit(1, "m3")] += idx_rhs_hit(10, "m3")), null)
    CHECK_EQ((no_list?.idx_list?[idx_key_hit(1, "m4")] ||= idx_rhs_hit(10, "m4")), null)
    CHECK_EQ((no_list?.idx_list?[idx_key_hit(1, "m5")] &&= idx_rhs_hit(10, "m5")), null)

    var/list/with_null = list(null)
    CHECK_EQ((with_null?[1]?.idx_x ||= idx_rhs_hit(10, "e1")), null)
    CHECK_EQ((with_null[1]?.idx_hop(idx_arg_hit(1, "e2")).idx_x = idx_rhs_hit(10, "e2")), null)

    CHECK_EQ((NU?:idx_x ||= idx_rhs_hit(10, "c1")), null)
    CHECK_EQ((NU?:idx_x &&= idx_rhs_hit(10, "c2")), null)
    CHECK_EQ((NU?:idx_list[idx_key_hit(1, "c3")] += idx_rhs_hit(10, "c3")), null)
    CHECK_EQ(NA?.idx_take(idx_arg_hit(5, "t1")), null)

    CHECK_EQ(idx_key_hits, 0)
    CHECK_EQ(idx_arg_hits, 0)
    CHECK_EQ(idx_rhs_hits, 0)
    CHECK_EQ(idx_trace, "")

    var/datum/idx_node/a = new("A")
    CHECK_EQ(a?.idx_get_null()?.idx_take(idx_arg_hit(6, "mid")), null)
    CHECK_EQ(idx_arg_hits, 0)
    CHECK_EQ(idx_trace, "gn:A")

/proc/idx_h_safe_obj_list_or(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c, datum/idx_node/d)
    return (a?.idx_list[b.idx_i] ||= c.idx_list[d.idx_i])

/proc/idx_h_safe_obj_list_and(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c, datum/idx_node/d)
    return (a?.idx_list[b.idx_i] &&= c.idx_list[d.idx_i])

/proc/idx_h_safe_obj_list_add(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c, datum/idx_node/d)
    a?.idx_list[b.idx_i] += c.idx_list[d.idx_i]

/proc/idx_h_safe_obj_list_eq(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c, datum/idx_node/d)
    a?.idx_list[b.idx_i] = c.idx_list[d.idx_i]

/proc/idx_h_safe_obj_list_reuse_a(datum/idx_node/a, datum/idx_node/b)
    return (a?.idx_list[b.idx_i] ||= a.idx_y)

/proc/idx_h_safe_hops_list_or(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c, datum/idx_node/d)
    return (a?.idx_child?.idx_list?[b.idx_i] ||= c.idx_list[d.idx_i])

/proc/idx_h_safe_hops_list_and(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c, datum/idx_node/d)
    return (a?.idx_child?.idx_list?[b.idx_i] &&= c.idx_list[d.idx_i])

/proc/idx_h_safe_elem_postinc_rhs(datum/idx_node/a, i, list/C, j)
    a?.idx_list[i] ||= C[j]++

/proc/idx_h_safe_child_elem_add_rhs(datum/idx_node/a, i, list/C, j)
    a?.idx_child.idx_list[i] ||= (C[j] += 1)

/proc/idx_h_safe_elem_pass_postinc_rhs(datum/idx_node/a, i, list/C, j)
    a?.idx_list[i] ||= idx_pass(C[j]++)

/proc/idx_test_safe_list_ops()
    var/datum/idx_node/b = new("B", 0, 7, 99)
    b.idx_i = 2
    b.idx_k = "kb"
    var/datum/idx_node/c = new("C", 0, 311, 321)
    c.idx_list = list(351, 352, 353)
    c.idx_map = list("kd" = 362)
    var/datum/idx_node/d = new("D", 0, 411, 421)
    d.idx_i = 2
    d.idx_k = "kd"

    var/list/L = list(10, 20)
    CHECK_EQ((L?[1] = b.idx_y), 7)
    CHECK_EQ((L?[1] := 12), 12)
    CHECK_EQ((L?[1] += b.idx_y), 19)
    CHECK_EQ((L?[1] -= 4), 15)
    L?[1] *= 2
    L?[1] |= 1
    L?[1] <<= 1
    CHECK_EQ(L[1], 62)
    CHECK_EQ(L[2], 20)

    var/list/A = list("k" = 200, "keep" = 5)
    CHECK_EQ((A?["k"] += b.idx_y), 207)
    A["k"] = null
    CHECK_EQ((A?["k"] ||= c.idx_map["kd"]), 362)
    CHECK_EQ(A["kd"], null)
    CHECK_EQ(A["keep"], 5)

    var/datum/idx_node/a = new("A", 0, 111, 121)
    a.idx_list = list(11, 0, 13)
    CHECK_EQ(idx_h_safe_obj_list_or(a, b, c, d), 352)
    CHECK_EQ(a.idx_list[2], 352)
    CHECK_EQ(c.idx_list[2], 352)

    c.idx_list[2] = 10
    idx_h_safe_obj_list_add(a, b, c, d)
    CHECK_EQ(a.idx_list[2], 362)
    CHECK_EQ(c.idx_list[2], 10)

    c.idx_list[2] = 44
    CHECK_EQ(idx_h_safe_obj_list_and(a, b, c, d), 44)
    CHECK_EQ(a.idx_list[2], 44)

    c.idx_list[2] = 99
    idx_h_safe_obj_list_eq(a, b, c, d)
    CHECK_EQ(a.idx_list[2], 99)

    a.idx_list[2] = 0
    CHECK_EQ(idx_h_safe_obj_list_reuse_a(a, b), 111)
    CHECK_EQ(a.idx_list[2], 111)

    var/datum/idx_node/p = new("P")
    var/datum/idx_node/ch = new("CH")
    CHECK_EQ(idx_h_safe_hops_list_or(p, b, c, d), null)
    p.idx_child = ch
    ch.idx_list = null
    CHECK_EQ(idx_h_safe_hops_list_or(p, b, c, d), null)
    ch.idx_list = list(1, 0, 3)
    CHECK_EQ(idx_h_safe_hops_list_or(p, b, c, d), 99)
    CHECK_EQ(ch.idx_list[2], 99)
    c.idx_list[2] = 123
    CHECK_EQ(idx_h_safe_hops_list_and(p, b, c, d), 123)
    CHECK_EQ(ch.idx_list[2], 123)

    var/list/C = list(10, 50, 80)
    a.idx_list = list(0, 2, 3)
    idx_h_safe_elem_postinc_rhs(a, 1, C, 2)
    CHECK_EQ(a.idx_list[1], 50)
    CHECK_EQ(a.idx_list[2], 2)
    CHECK_EQ(C[2], 51)

    ch.idx_list = list(0, 2, 3)
    idx_h_safe_child_elem_add_rhs(p, 1, C, 2)
    CHECK_EQ(ch.idx_list[1], 52)
    CHECK_EQ(ch.idx_list[2], 2)
    CHECK_EQ(C[2], 52)

    a.idx_list[1] = 0
    idx_h_safe_elem_pass_postinc_rhs(a, 1, C, 3)
    CHECK_EQ(a.idx_list[1], 80)
    CHECK_EQ(a.idx_list[3], 3)
    CHECK_EQ(C[3], 81)

/proc/idx_h_into_simple(datum/idx_node/a)
    a?.idx_x := 10

/proc/idx_h_into_val(datum/idx_node/a)
    return (a?.idx_x := 50)

/proc/idx_h_into_double_safe(datum/idx_node/a)
    a?.idx_child?.idx_x := 20

/proc/idx_h_into_triple_safe(datum/idx_node/a)
    a?.idx_child?.idx_child?.idx_x := 25

/proc/idx_h_into_list(datum/idx_node/a)
    a?.idx_list[1] := 50

/proc/idx_h_into_list_safe_key(datum/idx_node/a, list/L)
    a?.idx_list?[L[1]] := L[2]

/proc/idx_h_into_list_elem_dot(datum/idx_node/a)
    a?.idx_list[1].idx_x := 40

/proc/idx_h_into_list_elem_colon(datum/idx_node/a)
    a?.idx_list[1]:idx_x := 41

/proc/idx_h_into_multi_call(datum/idx_node/a)
    a?.idx_hop(1).idx_hop(2).idx_x := 30

/proc/idx_h_into_multi_call_safe(datum/idx_node/a)
    return (a?.idx_hop(1).idx_hop(2)?.idx_x := 31)

/proc/idx_h_into_call_list_val(datum/idx_node/a, datum/idx_node/b)
    return (a?.idx_hop(b.idx_y)?.idx_list[1] := 60)

/proc/idx_h_into_colon_double(u)
    u?:idx_child?:idx_x := 70

/proc/idx_test_safe_assign_into_targets()
    idx_reset()
    CHECK_CALL(idx_h_into_simple(null))
    CHECK_VALUE(idx_h_into_val(null), null)
    CHECK_CALL(idx_h_into_double_safe(null))
    CHECK_CALL(idx_h_into_list(null))
    CHECK_VALUE(idx_h_into_multi_call_safe(null), null)

    var/datum/idx_node/a = new("A", 1)
    CHECK_CALL(idx_h_into_simple(a))
    CHECK_EQ(a.idx_x, 10)
    CHECK_VALUE(idx_h_into_val(a), 50)
    CHECK_EQ(a.idx_x, 50)

    var/datum/idx_node/p = idx_mk_canary_chain(1, 2)
    CHECK_CALL(idx_h_into_double_safe(p))
    CHECK_EQ(p.idx_x, 1)
    CHECK_EQ(p.idx_child.idx_x, 20)
    CHECK_EQ(p.idx_child.idx_child.idx_x, 901)

    CHECK_CALL(idx_h_into_triple_safe(p))
    CHECK_EQ(p.idx_x, 1)
    CHECK_EQ(p.idx_child.idx_x, 20)
    CHECK_EQ(p.idx_child.idx_child.idx_x, 25)

    CHECK_CALL(idx_h_into_colon_double(p))
    CHECK_EQ(p.idx_x, 1)
    CHECK_EQ(p.idx_child.idx_x, 70)

    a.idx_x = 1
    a.idx_list = list(5, 6)
    CHECK_CALL(idx_h_into_list(a))
    CHECK_EQ(a.idx_list[1], 50)
    CHECK_EQ(a.idx_list[2], 6)
    CHECK_EQ(a.idx_x, 1)

    var/list/K = list(2, 88)
    CHECK_CALL(idx_h_into_list_safe_key(a, K))
    CHECK_EQ(a.idx_list[2], 88)
    CHECK_EQ(a.idx_list[1], 50)

    var/datum/idx_node/el = new("EL", 2)
    a.idx_x = 1
    a.idx_list = list(el)
    CHECK_CALL(idx_h_into_list_elem_dot(a))
    CHECK_EQ(a.idx_x, 1)
    CHECK_EQ(el.idx_x, 40)
    CHECK_CALL(idx_h_into_list_elem_colon(a))
    CHECK_EQ(a.idx_x, 1)
    CHECK_EQ(el.idx_x, 41)

    idx_reset()
    var/datum/idx_node/a1 = new("A1", 1)
    var/datum/idx_node/a2 = new("A2", 2)
    var/datum/idx_node/a3 = new("A3", 3)
    a1.idx_next = a2
    a2.idx_next = a3
    a2.idx_list = list(9, 10)
    CHECK_CALL(idx_h_into_multi_call(a1))
    CHECK_EQ(a1.idx_x, 1)
    CHECK_EQ(a2.idx_x, 2)
    CHECK_EQ(a3.idx_x, 30)
    CHECK_EQ(idx_trace, "hop:A1(1);hop:A2(2)")

    idx_reset()
    CHECK_VALUE(idx_h_into_multi_call_safe(a1), 31)
    CHECK_EQ(a1.idx_x, 1)
    CHECK_EQ(a2.idx_x, 2)
    CHECK_EQ(a3.idx_x, 31)

    var/datum/idx_node/b = new("B", 0, 7)
    CHECK_VALUE(idx_h_into_call_list_val(a1, b), 60)
    CHECK_EQ(a2.idx_list[1], 60)
    CHECK_EQ(a2.idx_list[2], 10)

/proc/idx_h_canary_or_stmt(datum/idx_node/a, datum/idx_node/b)
    a?.idx_child.idx_x ||= b.idx_y

/proc/idx_h_canary_or_val(datum/idx_node/a, datum/idx_node/b)
    return (a?.idx_child.idx_x ||= b.idx_y)

/proc/idx_h_canary_and_stmt(datum/idx_node/a, datum/idx_node/b)
    a?.idx_child.idx_x &&= b.idx_y

/proc/idx_h_canary_and_val(datum/idx_node/a, datum/idx_node/b)
    return (a?.idx_child.idx_x &&= b.idx_y)

/proc/idx_h_canary_colon_or(u, datum/idx_node/b)
    return (u?:idx_child.idx_x ||= b.idx_y)

/proc/idx_h_canary_list_or(list/L, datum/idx_node/b)
    return (L?[1].idx_child.idx_x ||= b.idx_y)

/proc/idx_h_canary_list_colon_and(list/L, datum/idx_node/b)
    return (L?[1]:idx_child:idx_x &&= b.idx_y)

/proc/idx_h_canary_call_or(datum/idx_node/a, datum/idx_node/b)
    return (a?.idx_hop(1).idx_child.idx_x ||= b.idx_y)

/proc/idx_h_canary_3step_or(datum/idx_node/a, datum/idx_node/b)
    a?.idx_child.idx_child.idx_x ||= b.idx_y

/proc/idx_h_canary_branch_tern(datum/idx_node/a, flag, datum/idx_node/b, datum/idx_node/c)
    return (a?.idx_child.idx_x ||= (flag ? b.idx_y : c.idx_y))

/proc/idx_h_canary_branch_or(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c)
    return (a?.idx_child.idx_x &&= (b.idx_x || c.idx_y))

/proc/idx_h_canary_branch_safe_rhs(datum/idx_node/a, datum/idx_node/b)
    a?.idx_child.idx_x ||= b?.idx_y

/proc/idx_h_canary_branch_nested_or(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c)
    a?.idx_child.idx_x ||= (b.idx_x ||= c.idx_y)

/proc/idx_test_safe_multi_field_canary()
    var/datum/idx_node/b = new("B", 0, 222, 99)
    var/datum/idx_node/c = new("C", 0, 333, 99)

    var/datum/idx_node/p = idx_mk_canary_chain(101, 0)
    idx_h_canary_or_stmt(p, b)
    CHECK_EQ(p.idx_child.idx_x, 222)
    CHECK_EQ(p.idx_child.idx_child.idx_x, 901)
    CHECK_EQ(p.idx_x, 101)

    var/datum/idx_node/p_nogrand = new("A", 101)
    p_nogrand.idx_child = new("CH", 0)
    idx_h_canary_or_stmt(p_nogrand, b)
    CHECK_EQ(p_nogrand.idx_child.idx_x, 222)

    p = idx_mk_canary_chain(101, 0)
    CHECK_EQ(idx_h_canary_or_val(p, b), 222)
    CHECK_EQ(p.idx_child.idx_x, 222)
    CHECK_EQ(p.idx_child.idx_child.idx_x, 901)

    p = idx_mk_canary_chain(101, 1)
    idx_h_canary_and_stmt(p, b)
    CHECK_EQ(p.idx_child.idx_x, 222)
    CHECK_EQ(p.idx_child.idx_child.idx_x, 901)

    p = idx_mk_canary_chain(101, 1)
    CHECK_EQ(idx_h_canary_and_val(p, b), 222)
    CHECK_EQ(p.idx_child.idx_x, 222)
    CHECK_EQ(p.idx_child.idx_child.idx_x, 901)

    p = idx_mk_canary_chain(101, 0)
    CHECK_EQ(idx_h_canary_colon_or(p, b), 222)
    CHECK_EQ(p.idx_child.idx_x, 222)
    CHECK_EQ(p.idx_child.idx_child.idx_x, 901)

    p = idx_mk_canary_chain(101, 0)
    var/list/L = list(p)
    CHECK_EQ(idx_h_canary_list_or(L, b), 222)
    CHECK_EQ(p.idx_child.idx_x, 222)
    CHECK_EQ(p.idx_child.idx_child.idx_x, 901)

    CHECK_EQ(idx_h_canary_list_colon_and(L, c), 333)
    CHECK_EQ(p.idx_child.idx_x, 333)
    CHECK_EQ(p.idx_child.idx_child.idx_x, 901)

    p = idx_mk_canary_chain(101, 0)
    p.idx_next = p
    CHECK_EQ(idx_h_canary_call_or(p, b), 222)
    CHECK_EQ(p.idx_child.idx_x, 222)
    CHECK_EQ(p.idx_child.idx_child.idx_x, 901)

    p.idx_next = null
    p = idx_mk_canary_chain(101, 55)
    p.idx_child.idx_child.idx_x = 0
    var/datum/idx_node/can4 = new("CAN4", 904)
    p.idx_child.idx_child.idx_child = can4
    idx_h_canary_3step_or(p, b)
    CHECK_EQ(p.idx_child.idx_child.idx_x, 222)
    CHECK_EQ(can4.idx_x, 904)

    p = idx_mk_canary_chain(101, 0)
    CHECK_EQ(idx_h_canary_branch_tern(p, 1, b, c), 222)
    CHECK_EQ(p.idx_child.idx_x, 222)
    CHECK_EQ(p.idx_child.idx_child.idx_x, 901)

    p = idx_mk_canary_chain(101, 0)
    CHECK_EQ(idx_h_canary_branch_tern(p, 0, b, c), 333)
    CHECK_EQ(p.idx_child.idx_x, 333)
    CHECK_EQ(p.idx_child.idx_child.idx_x, 901)

    p = idx_mk_canary_chain(101, 1)
    b.idx_x = 0
    CHECK_EQ(idx_h_canary_branch_or(p, b, c), 333)
    CHECK_EQ(p.idx_child.idx_x, 333)
    CHECK_EQ(p.idx_child.idx_child.idx_x, 901)

    p = idx_mk_canary_chain(101, 0)
    idx_h_canary_branch_safe_rhs(p, b)
    CHECK_EQ(p.idx_child.idx_x, 222)
    CHECK_EQ(p.idx_child.idx_child.idx_x, 901)

    p = idx_mk_canary_chain(101, 0)
    b.idx_x = 0
    idx_h_canary_branch_nested_or(p, b, c)
    CHECK_EQ(p.idx_child.idx_x, 333)
    CHECK_EQ(b.idx_x, 333)
    CHECK_EQ(p.idx_child.idx_child.idx_x, 901)

/proc/idx_h_sc_call_arg_read(datum/idx_node/a, datum/idx_node/b)
    return a?.idx_take(b.idx_y).idx_x

/proc/idx_h_sc_call_arg_write(datum/idx_node/a, datum/idx_node/b)
    a?.idx_take(b.idx_y).idx_x = 77

/proc/idx_h_sc_call_safe_arg_write(datum/idx_node/a, datum/idx_node/b)
    a?.idx_take(b?.idx_y)?.idx_x = 88

/proc/idx_h_sc_colon_call_arg_read(u, datum/idx_node/b)
    return u?:idx_take(b.idx_y):idx_x

/proc/idx_h_sc_colon_call_arg_write(u, datum/idx_node/b)
    u?:idx_take(b.idx_y):idx_x = 99

/proc/idx_h_sc_call_postinc_arg(datum/idx_node/a, list/C, i)
    a?.idx_hop(C[i]++).idx_x = 61

/proc/idx_h_sc_child_call_postinc_arg(datum/idx_node/a, list/C, i)
    a?.idx_child.idx_hop(C[i]++).idx_x = 62

/proc/idx_h_sc_call_nested_idx_arg(datum/idx_node/a, list/C, datum/idx_node/b)
    a?.idx_hop(C[b.idx_take(1).idx_i]).idx_x = 63

/proc/idx_h_sc_call_safe_nested_arg(datum/idx_node/a, datum/idx_node/b)
    a?.idx_hop(b?.idx_take(1).idx_y).idx_x = 64

/proc/idx_h_sc_multi_call_eq(datum/idx_node/a, datum/idx_node/b)
    a?.idx_hop(1).idx_hop(2).idx_x = b.idx_y

/proc/idx_h_sc_multi_call_safe_eq_val(datum/idx_node/a, datum/idx_node/b)
    return (a?.idx_hop(1).idx_hop(2)?.idx_x = b.idx_y)

/proc/idx_h_sc_multi_call_args_eq(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c)
    a?.idx_hop(b.idx_y).idx_hop(c.idx_y)?.idx_x = 55

/proc/idx_h_sc_second_call_arg_read(datum/idx_node/a, datum/idx_node/b)
    return a?.idx_hop(1).idx_child.idx_hop(b.idx_y).idx_x

/proc/idx_h_sc_multi_call_add(datum/idx_node/a, datum/idx_node/b)
    a?.idx_hop(1).idx_hop(2)?.idx_x += b.idx_y

/proc/idx_h_sc_multi_call_or(datum/idx_node/a, datum/idx_node/b)
    a?.idx_hop(1).idx_hop(2)?.idx_x ||= b.idx_y

/proc/idx_h_sc_multi_call_list_eq(datum/idx_node/a, datum/idx_node/b)
    a?.idx_hop(1).idx_hop(2)?.idx_list[1] = b.idx_y

/proc/idx_h_sc_triple_call_eq(datum/idx_node/a, datum/idx_node/b)
    a?.idx_hop(1).idx_hop(2).idx_hop(3)?.idx_x = b.idx_y

/proc/idx_h_sc_call_compound(datum/idx_node/a, datum/idx_node/b)
    a?.idx_hop(0).idx_x += b.idx_y
    a?.idx_hop(0).idx_x -= 2
    return (a?.idx_hop(0).idx_x *= 2)

/proc/idx_h_sc_colon_call_add(u, datum/idx_node/b)
    u?:idx_hop(0):idx_x += b.idx_y

/proc/idx_test_safe_call_arg_clobber()
    var/datum/idx_node/b = new("B", 500, 7, 99)
    var/datum/idx_node/bn = new("BN", 202, 70, 99)
    bn.idx_i = 2
    b.idx_ret = bn
    b.idx_next = bn
    var/datum/idx_node/c = new("C", 600, 3, 99)

    idx_reset()
    var/datum/idx_node/a = new("A", 100, 10, 99)
    var/datum/idx_node/an = new("AN", 101, 11, 99)
    a.idx_ret = an
    a.idx_next = an
    CHECK_EQ(idx_h_sc_call_arg_read(a, b), 101)
    CHECK_EQ(idx_trace, "take:A(7)")

    idx_reset()
    idx_h_sc_call_arg_write(a, b)
    CHECK_EQ(an.idx_x, 77)
    CHECK_EQ(bn.idx_x, 202)
    CHECK_EQ(idx_trace, "take:A(7)")

    idx_reset()
    idx_h_sc_call_safe_arg_write(a, b)
    CHECK_EQ(an.idx_x, 88)
    CHECK_EQ(bn.idx_x, 202)

    idx_reset()
    CHECK_EQ(idx_h_sc_colon_call_arg_read(a, b), 88)
    idx_h_sc_colon_call_arg_write(a, b)
    CHECK_EQ(an.idx_x, 99)
    CHECK_EQ(bn.idx_x, 202)
    CHECK_EQ(idx_trace, "take:A(7);take:A(7)")

    var/list/C = list(10, 20, 30)
    idx_reset()
    idx_h_sc_call_postinc_arg(a, C, 2)
    CHECK_EQ(an.idx_x, 61)
    CHECK_EQ(C[2], 21)
    CHECK_EQ(idx_trace, "hop:A(20)")

    idx_reset()
    var/datum/idx_node/p = new("P")
    p.idx_child = a
    idx_h_sc_child_call_postinc_arg(p, C, 2)
    CHECK_EQ(an.idx_x, 62)
    CHECK_EQ(C[2], 22)
    CHECK_EQ(idx_trace, "hop:A(21)")

    idx_reset()
    idx_h_sc_call_nested_idx_arg(a, C, b)
    CHECK_EQ(an.idx_x, 63)
    CHECK_EQ(bn.idx_x, 202)
    CHECK_EQ(idx_trace, "take:B(1);hop:A(22)")

    idx_reset()
    idx_h_sc_call_safe_nested_arg(a, b)
    CHECK_EQ(an.idx_x, 64)
    CHECK_EQ(bn.idx_x, 202)
    CHECK_EQ(idx_trace, "take:B(1);hop:A(70)")

    idx_reset()
    var/datum/idx_node/n1 = new("N1", 10)
    var/datum/idx_node/n2 = new("N2", 20)
    var/datum/idx_node/n3 = new("N3", 30)
    var/datum/idx_node/n4 = new("N4", 40)
    n1.idx_next = n2
    n2.idx_next = n3
    n3.idx_next = n4
    n3.idx_list = list(0, 9)
    n2.idx_child = n2

    idx_h_sc_multi_call_eq(n1, b)
    CHECK_EQ(n3.idx_x, 7)
    CHECK_EQ(b.idx_x, 500)
    CHECK_EQ(idx_trace, "hop:N1(1);hop:N2(2)")

    idx_reset()
    n3.idx_x = 30
    CHECK_EQ(idx_h_sc_multi_call_safe_eq_val(n1, b), 7)
    CHECK_EQ(n3.idx_x, 7)

    idx_reset()
    idx_h_sc_multi_call_args_eq(n1, b, c)
    CHECK_EQ(n3.idx_x, 55)
    CHECK_EQ(bn.idx_x, 202)
    CHECK_EQ(idx_trace, "hop:N1(7);hop:N2(3)")

    idx_reset()
    CHECK_EQ(idx_h_sc_second_call_arg_read(n1, b), 55)
    CHECK_EQ(idx_trace, "hop:N1(1);hop:N2(7)")

    idx_reset()
    idx_h_sc_multi_call_add(n1, b)
    CHECK_EQ(n3.idx_x, 62)
    n3.idx_x = 0
    idx_h_sc_multi_call_or(n1, b)
    CHECK_EQ(n3.idx_x, 7)
    idx_h_sc_multi_call_list_eq(n1, b)
    CHECK_EQ(n3.idx_list[1], 7)
    CHECK_EQ(n3.idx_list[2], 9)

    idx_reset()
    idx_h_sc_triple_call_eq(n1, b)
    CHECK_EQ(n4.idx_x, 7)
    CHECK_EQ(n1.idx_x, 10)
    CHECK_EQ(n2.idx_x, 20)
    CHECK_EQ(idx_trace, "hop:N1(1);hop:N2(2);hop:N3(3)")

    idx_reset()
    an.idx_x = 100
    CHECK_EQ(idx_h_sc_call_compound(a, b), 210)
    CHECK_EQ(an.idx_x, 210)
    CHECK_EQ(bn.idx_x, 202)
    idx_h_sc_colon_call_add(a, b)
    CHECK_EQ(an.idx_x, 217)
    CHECK_EQ(bn.idx_x, 202)
    n2.idx_child = null

/proc/idx_h_ord_call_same(datum/idx_node/outer, datum/idx_node/a)
    return outer.idx_take(a.idx_x ||= a.idx_y)

/proc/idx_h_ord_call_diff(datum/idx_node/outer, datum/idx_node/a, datum/idx_node/b)
    return outer.idx_take(a.idx_x ||= b.idx_y)

/proc/idx_h_ord_call_and_diff(datum/idx_node/outer, datum/idx_node/a, datum/idx_node/b)
    return outer.idx_take(a.idx_x &&= b.idx_y)

/proc/idx_h_ord_call_self_diff(datum/idx_node/outer, datum/idx_node/b)
    return outer.idx_take(outer.idx_x ||= b.idx_y)

/proc/idx_h_ord_call_self_same(datum/idx_node/outer)
    return outer.idx_take(outer.idx_x ||= outer.idx_y)

/proc/idx_h_ord_call2_after(datum/idx_node/outer, datum/idx_node/a, datum/idx_node/b)
    return outer.idx_take2(a.idx_x ||= b.idx_y, outer.idx_z)

/proc/idx_h_ord_call2_before(datum/idx_node/outer, datum/idx_node/a, datum/idx_node/b)
    return outer.idx_take2(outer.idx_z, a.idx_x ||= b.idx_y)

/proc/idx_h_ord_chain_call_z(datum/idx_node/a, datum/idx_node/c)
    return a.idx_child.idx_take(c.idx_x ||= a.idx_y).idx_z

/proc/idx_h_ord_pick_call(datum/idx_node/outer, datum/idx_node/a, datum/idx_node/b)
    return idx_pick_node(outer, "out").idx_take(a.idx_x ||= b.idx_y)

/proc/idx_h_ord_colon_call(u, datum/idx_node/a, datum/idx_node/b)
    return u:idx_take(a.idx_x ||= b.idx_y)

/proc/idx_h_safe_call_arg_or(datum/idx_node/a, datum/idx_node/b)
    return a?.idx_take(b.idx_x ||= b.idx_y)

/proc/idx_h_safe_call_arg_and(datum/idx_node/a, datum/idx_node/b)
    return a?.idx_take(b.idx_x &&= b.idx_y)

/proc/idx_h_safe_call_arg_dirty(datum/idx_node/a, datum/idx_node/b, datum/idx_node/other)
    var/t = other.idx_z
    var/r = a?.idx_take(b.idx_x ||= b.idx_y)
    return t ? r : r

/proc/idx_h_safe_call_arg_same(datum/idx_node/a)
    return a?.idx_take(a.idx_x ||= a.idx_y)

/proc/idx_h_safe_call_arg_chain_z(datum/idx_node/a, datum/idx_node/b)
    return a?.idx_take(b.idx_x ||= b.idx_y).idx_z

/proc/idx_h_safe_call2_arg_or(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c)
    return a?.idx_take2(b.idx_x ||= c.idx_y, a.idx_z)

/proc/idx_h_safe_ab_call_or(datum/idx_node/a, datum/idx_node/c)
    return a?.idx_child.idx_take(c.idx_x ||= a.idx_y)

/proc/idx_h_safe_ab_call_and(datum/idx_node/a, datum/idx_node/c)
    return a?.idx_child.idx_take(c.idx_x &&= a.idx_y)

/proc/idx_h_safe_ab_safe_call_or(datum/idx_node/a, datum/idx_node/c)
    return a?.idx_child?.idx_take(c.idx_x ||= a.idx_y)

/proc/idx_h_safe_ab_call_aby(datum/idx_node/a, datum/idx_node/c)
    return a?.idx_child.idx_take(c.idx_x ||= a.idx_child.idx_y)

/proc/idx_h_safe_ab_call_abx(datum/idx_node/a)
    return a?.idx_child.idx_take(a.idx_child.idx_x ||= a.idx_y)

/proc/idx_h_safe_colon_ab_call_or(u, c)
    return u?:idx_child:idx_take(c:idx_x ||= u:idx_y)

/proc/idx_test_call_arg_logical_receiver()
    var/datum/idx_node/oth = new("OTH", 801, 811, 821)
    var/datum/idx_node/ro = new("RO", 701, 711, 721)
    var/datum/idx_node/ra = new("RA", 702, 712, 722)
    var/datum/idx_node/rab = new("RAB", 703, 713, 723)

    idx_reset()
    var/datum/idx_node/o = new("OUT", 0, 511, 521)
    o.idx_ret = ro
    var/datum/idx_node/a1 = new("A1", 0, 111, 121)
    var/datum/idx_node/a2 = new("A2", 105, 111, 121)
    var/datum/idx_node/b = new("B", 201, 211, 221)
    CHECK_VALUE(idx_h_ord_call_same(o, a1), ro)
    CHECK_VALUE(idx_h_ord_call_same(o, a2), ro)
    CHECK_EQ(a1.idx_x, 111)
    CHECK_EQ(a2.idx_x, 105)
    CHECK_EQ(idx_trace, "take:OUT(111);take:OUT(105)")

    idx_reset()
    a1.idx_x = 0
    CHECK_CALL(idx_h_ord_call_diff(o, a1, b))
    CHECK_CALL(idx_h_ord_call_and_diff(o, a2, b))
    CHECK_CALL(idx_h_ord_call_self_diff(o, b))
    o.idx_x = 0
    CHECK_CALL(idx_h_ord_call_self_same(o))
    CHECK_EQ(a1.idx_x, 211)
    CHECK_EQ(a2.idx_x, 211)
    CHECK_EQ(o.idx_x, 511)
    CHECK_EQ(idx_trace, "take:OUT(211);take:OUT(211);take:OUT(211);take:OUT(511)")

    idx_reset()
    a1.idx_x = 0
    a2.idx_x = 0
    CHECK_CALL(idx_h_ord_call2_after(o, a1, b))
    CHECK_CALL(idx_h_ord_call2_before(o, a2, b))
    CHECK_EQ(idx_trace, "take2:OUT(211,521);take2:OUT(521,211)")

    idx_reset()
    var/datum/idx_node/pa = new("PA", 101, 111, 121)
    var/datum/idx_node/pab = new("PAB", 201, 211, 221)
    pab.idx_ret = rab
    pa.idx_child = pab
    var/datum/idx_node/c1 = new("C1", 0, 311, 321)
    CHECK_VALUE(idx_h_ord_chain_call_z(pa, c1), 723)
    CHECK_EQ(c1.idx_x, 111)
    a1.idx_x = 0
    a2.idx_x = 0
    CHECK_CALL(idx_h_ord_pick_call(o, a1, b))
    CHECK_CALL(idx_h_ord_colon_call(o, a2, b))
    CHECK_EQ(idx_trace, "take:PAB(111);p:out;take:OUT(211);take:OUT(211)")

    idx_reset()
    var/datum/idx_node/sa = new("SA", 101, 111, 121)
    sa.idx_ret = ra
    var/datum/idx_node/bn = new("BN", 0, 211, 221)
    var/datum/idx_node/b1 = new("B1", 0, 211, 221)
    var/datum/idx_node/b2 = new("B2", 205, 211, 221)
    CHECK_VALUE(idx_h_safe_call_arg_or(null, bn), null)
    CHECK_EQ(bn.idx_x, 0)
    CHECK_VALUE(idx_h_safe_call_arg_or(sa, b1), ra)
    CHECK_VALUE(idx_h_safe_call_arg_or(sa, b2), ra)
    CHECK_EQ(b1.idx_x, 211)
    CHECK_EQ(b2.idx_x, 205)
    CHECK_EQ(sa.idx_x, 101)
    CHECK_EQ(idx_trace, "take:SA(211);take:SA(205)")

    idx_reset()
    b1.idx_x = 205
    b2.idx_x = 0
    CHECK_VALUE(idx_h_safe_call_arg_and(null, b1), null)
    CHECK_EQ(b1.idx_x, 205)
    CHECK_VALUE(idx_h_safe_call_arg_and(sa, b1), ra)
    CHECK_VALUE(idx_h_safe_call_arg_and(sa, b2), ra)
    CHECK_EQ(b1.idx_x, 211)
    CHECK_EQ(b2.idx_x, 0)
    CHECK_EQ(idx_trace, "take:SA(211);take:SA(0)")

    idx_reset()
    b1.idx_x = 0
    CHECK_CALL(idx_h_safe_call_arg_dirty(sa, b1, oth))
    var/datum/idx_node/sas = new("SAS", 0, 115, 125)
    CHECK_CALL(idx_h_safe_call_arg_same(sas))
    CHECK_EQ(sas.idx_x, 115)
    b1.idx_x = 0
    CHECK_VALUE(idx_h_safe_call_arg_chain_z(null, b1), null)
    CHECK_EQ(b1.idx_x, 0)
    CHECK_VALUE(idx_h_safe_call_arg_chain_z(sa, b1), 722)
    var/datum/idx_node/c = new("C", 600, 3, 99)
    b2.idx_x = 0
    CHECK_CALL(idx_h_safe_call2_arg_or(sa, b2, c))
    CHECK_EQ(b2.idx_x, 3)
    CHECK_EQ(idx_trace, "take:SA(211);take:SAS(115);take:SA(211);take2:SA(3,121)")

    idx_reset()
    var/datum/idx_node/cn = new("CN", 0, 311, 321)
    var/datum/idx_node/c2 = new("C2", 0, 311, 321)
    var/datum/idx_node/c3 = new("C3", 305, 311, 321)
    CHECK_VALUE(idx_h_safe_ab_call_or(null, cn), null)
    CHECK_EQ(cn.idx_x, 0)
    CHECK_VALUE(idx_h_safe_ab_call_or(pa, c2), rab)
    CHECK_EQ(c2.idx_x, 111)
    CHECK_VALUE(idx_h_safe_ab_call_and(pa, c3), rab)
    CHECK_EQ(c3.idx_x, 111)
    var/datum/idx_node/no_ch = new("NOCH", 102, 112, 122)
    CHECK_VALUE(idx_h_safe_ab_safe_call_or(no_ch, cn), null)
    CHECK_EQ(cn.idx_x, 0)
    c2.idx_x = 0
    CHECK_VALUE(idx_h_safe_ab_safe_call_or(pa, c2), rab)
    CHECK_EQ(c2.idx_x, 111)
    c2.idx_x = 0
    CHECK_CALL(idx_h_safe_ab_call_aby(pa, c2))
    CHECK_EQ(c2.idx_x, 211)
    pab.idx_x = 0
    CHECK_CALL(idx_h_safe_ab_call_abx(pa))
    CHECK_EQ(pab.idx_x, 111)
    c2.idx_x = 0
    CHECK_VALUE(idx_h_safe_colon_ab_call_or(null, c2), null)
    CHECK_EQ(c2.idx_x, 0)
    CHECK_CALL(idx_h_safe_colon_ab_call_or(pa, c2))
    CHECK_EQ(c2.idx_x, 111)
    CHECK_EQ(idx_trace, "take:PAB(111);take:PAB(111);take:PAB(111);take:PAB(211);take:PAB(111);take:PAB(111)")

/proc/idx_h_branch_list_or(list/L, i, flag, list/M, list/N)
    return (L[i] ||= (flag ? M[1] : N[2]))

/proc/idx_h_branch_safe_list_or(datum/idx_node/a, datum/idx_node/b, flag, datum/idx_node/c, datum/idx_node/d)
    return (a?.idx_list[b.idx_i] ||= (flag ? c.idx_list[1] : d.idx_list[2]))

/proc/idx_h_branch_safe_list_if(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c)
    if(a?.idx_list[b.idx_i] ||= idx_rhs_hit(c.idx_y, "if_or"))
        return "T"
    return "F"

/proc/idx_h_branch_list_and_if(list/L, i, val)
    if(L[i] &&= idx_rhs_hit(val, "if_and"))
        return "T"
    return "F"

/proc/idx_test_branching_rhs_and_contexts()
    var/list/M = list(101, 102)
    var/list/N = list(201, 202)
    var/list/L = list(0, 9)
    CHECK_EQ(idx_h_branch_list_or(L, 1, 1, M, N), 101)
    CHECK_EQ(L[1], 101)
    CHECK_EQ(L[2], 9)
    L[1] = 0
    CHECK_EQ(idx_h_branch_list_or(L, 1, 0, M, N), 202)
    CHECK_EQ(L[1], 202)

    var/datum/idx_node/a = new("A")
    a.idx_list = list(10, 0, 30)
    var/datum/idx_node/b = new("B")
    b.idx_i = 2
    var/datum/idx_node/c = new("C", 0, 55, 99)
    c.idx_list = list(301, 302)
    var/datum/idx_node/d = new("D", 0, 66, 99)
    d.idx_list = list(401, 402)
    CHECK_EQ(idx_h_branch_safe_list_or(a, b, 1, c, d), 301)
    CHECK_EQ(a.idx_list[2], 301)
    a.idx_list[2] = 0
    CHECK_EQ(idx_h_branch_safe_list_or(a, b, 0, c, d), 402)
    CHECK_EQ(a.idx_list[2], 402)
    CHECK_EQ(idx_h_branch_safe_list_or(null, b, 1, c, d), null)

    idx_reset()
    CHECK_EQ(idx_h_branch_safe_list_if(null, b, c), "F")
    CHECK_EQ(idx_rhs_hits, 0)

    idx_reset()
    a.idx_list[2] = 0
    CHECK_EQ(idx_h_branch_safe_list_if(a, b, c), "T")
    CHECK_EQ(a.idx_list[2], 55)
    CHECK_EQ(idx_rhs_hits, 1)

    idx_reset()
    CHECK_EQ(idx_h_branch_safe_list_if(a, b, c), "T")
    CHECK_EQ(idx_rhs_hits, 0)

    idx_reset()
    a.idx_list[2] = 0
    c.idx_y = 0
    CHECK_EQ(idx_h_branch_safe_list_if(a, b, c), "F")
    CHECK_EQ(a.idx_list[2], 0)
    CHECK_EQ(idx_rhs_hits, 1)

    var/list/S = list(0, "", null, 1)
    CHECK_EQ((S[1] &&= 9), 0)
    CHECK_EQ((S[2] &&= "x"), "")
    CHECK_EQ((S[3] &&= 9), null)
    CHECK_EQ((S[1] ||= 5), 5)
    CHECK_EQ((S[2] ||= "ok"), "ok")
    CHECK_EQ((S[3] ||= 0), 0)
    CHECK_EQ(S[3], 0)

    idx_reset()
    CHECK_EQ(idx_h_branch_list_and_if(S, 4, 0), "F")
    CHECK_EQ(S[4], 0)
    CHECK_EQ(idx_rhs_hits, 1)
    S[4] = 1
    CHECK_EQ((S[4] &&= null), null)
    CHECK_EQ(S[4], null)

/proc/idx_h_snest_or_or(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c)
    return (a?.idx_x ||= (b?.idx_x ||= c.idx_y))

/proc/idx_h_snest_and_and(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c)
    return (a?.idx_x &&= (b?.idx_x &&= c.idx_y))

/proc/idx_h_snest_multi_or(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c)
    return (a?.idx_child.idx_x ||= (b?.idx_child.idx_x ||= c?.idx_child.idx_y))

/proc/idx_h_snest_ab_plain_or(datum/idx_node/a, datum/idx_node/c)
    return (a?.idx_child.idx_x = (c?.idx_x ||= a.idx_y))

/proc/idx_h_snest_ab_or_plain(datum/idx_node/a, datum/idx_node/c)
    return (a?.idx_child.idx_x ||= (c?.idx_y = a.idx_y))

/proc/idx_h_snest_add_or(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c)
    return (a?.idx_x += (b?.idx_y ||= c.idx_y))

/proc/idx_h_snest_or_add(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c)
    return (a?.idx_x ||= (b?.idx_y += c.idx_y))

/proc/idx_h_snest_list_or_or(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c)
    return (a?.idx_list[1] ||= (b?.idx_list[1] ||= c.idx_y))

/proc/idx_h_snest_adj_az(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c)
    a?.idx_x ||= (b?.idx_x ||= c.idx_y)
    return a?.idx_z

/proc/idx_h_snest_adj_bz(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c)
    a?.idx_x ||= (b?.idx_x ||= c.idx_y)
    return b?.idx_z

/proc/idx_test_safe_nested_mixes()
    var/datum/idx_node/c = new("C", 301, 311, 321)

    var/datum/idx_node/b0 = new("B0", 0, 211, 221)
    CHECK_VALUE(idx_h_snest_or_or(null, b0, c), null)
    CHECK_EQ(b0.idx_x, 0)

    var/datum/idx_node/a1 = new("A1", 105, 111, 121)
    var/datum/idx_node/b1 = new("B1", 0, 211, 221)
    CHECK_VALUE(idx_h_snest_or_or(a1, b1, c), 105)
    CHECK_EQ(b1.idx_x, 0)

    var/datum/idx_node/a2 = new("A2", 0, 111, 121)
    CHECK_VALUE(idx_h_snest_or_or(a2, null, c), null)
    CHECK_EQ(a2.idx_x, null)

    var/datum/idx_node/a3 = new("A3", 0, 111, 121)
    var/datum/idx_node/b3 = new("B3", 205, 211, 221)
    CHECK_VALUE(idx_h_snest_or_or(a3, b3, c), 205)
    CHECK_EQ(a3.idx_x, 205)

    var/datum/idx_node/a4 = new("A4", 0, 111, 121)
    var/datum/idx_node/b4 = new("B4", 0, 211, 221)
    CHECK_VALUE(idx_h_snest_or_or(a4, b4, c), 311)
    CHECK_EQ(a4.idx_x, 311)
    CHECK_EQ(b4.idx_x, 311)

    a4.idx_x = 105
    b4.idx_x = 205
    CHECK_VALUE(idx_h_snest_and_and(a4, null, c), null)
    CHECK_EQ(a4.idx_x, null)
    a4.idx_x = 105
    CHECK_VALUE(idx_h_snest_and_and(a4, b4, c), 311)
    CHECK_EQ(a4.idx_x, 311)
    CHECK_EQ(b4.idx_x, 311)

    var/datum/idx_node/pa = idx_mk_canary_chain(101, 0)
    var/datum/idx_node/pb = idx_mk_canary_chain(102, 0)
    var/datum/idx_node/pc = idx_mk_canary_chain(103, 0)
    pc.idx_child.idx_y = 333
    CHECK_VALUE(idx_h_snest_multi_or(pa, pb, pc), 333)
    CHECK_EQ(pa.idx_child.idx_x, 333)
    CHECK_EQ(pb.idx_child.idx_x, 333)
    CHECK_EQ(pa.idx_child.idx_child.idx_x, 901)
    CHECK_EQ(pb.idx_child.idx_child.idx_x, 901)

    var/datum/idx_node/p1 = idx_mk_canary_chain(101, 201)
    var/datum/idx_node/c2 = new("C2", 0, 311, 321)
    CHECK_VALUE(idx_h_snest_ab_plain_or(p1, c2), 111)
    CHECK_EQ(p1.idx_child.idx_x, 111)
    CHECK_EQ(c2.idx_x, 111)
    CHECK_EQ(p1.idx_child.idx_child.idx_x, 901)

    var/datum/idx_node/p2 = idx_mk_canary_chain(101, 0)
    var/datum/idx_node/c3 = new("C3", 301, 315, 321)
    CHECK_VALUE(idx_h_snest_ab_or_plain(p2, c3), 111)
    CHECK_EQ(p2.idx_child.idx_x, 111)
    CHECK_EQ(c3.idx_y, 111)
    CHECK_EQ(p2.idx_child.idx_child.idx_x, 901)

    var/datum/idx_node/m1 = new("M1", 10, 111, 121)
    var/datum/idx_node/m2 = new("M2", 201, 0, 221)
    CHECK_VALUE(idx_h_snest_add_or(m1, m2, c), 321)
    CHECK_EQ(m1.idx_x, 321)
    CHECK_EQ(m2.idx_y, 311)

    m1.idx_x = 0
    m2.idx_y = 20
    CHECK_VALUE(idx_h_snest_or_add(m1, m2, c), 331)
    CHECK_EQ(m1.idx_x, 331)
    CHECK_EQ(m2.idx_y, 331)

    var/datum/idx_node/la = new("LA")
    la.idx_list = list(0, 9)
    var/datum/idx_node/lb = new("LB")
    lb.idx_list = list(0, 9)
    CHECK_VALUE(idx_h_snest_list_or_or(null, lb, c), null)
    CHECK_EQ(lb.idx_list[1], 0)
    CHECK_VALUE(idx_h_snest_list_or_or(la, null, c), null)
    CHECK_EQ(la.idx_list[1], null)
    la.idx_list[1] = 0
    CHECK_VALUE(idx_h_snest_list_or_or(la, lb, c), 311)
    CHECK_EQ(la.idx_list[1], 311)
    CHECK_EQ(lb.idx_list[1], 311)
    CHECK_EQ(la.idx_list[2], 9)

    a1.idx_x = 0
    b1.idx_x = 0
    CHECK_VALUE(idx_h_snest_adj_az(a1, b1, c), 121)
    a1.idx_x = 0
    b1.idx_x = 0
    CHECK_VALUE(idx_h_snest_adj_bz(a1, b1, c), 221)
    CHECK_VALUE(idx_h_snest_adj_az(null, b1, c), null)
    CHECK_VALUE(idx_h_snest_adj_bz(a1, null, c), null)

/proc/idx_h_safe_list_elem_same_or(datum/idx_node/a)
    return (a?.idx_list[1].idx_x ||= a.idx_x)

/proc/idx_h_safe_list_elem_deep_eq(datum/idx_node/a, datum/idx_node/b)
    a?.idx_list[1].idx_child.idx_x = b.idx_y

/proc/idx_h_safe_same_or_dirty(datum/idx_node/a, datum/idx_node/other)
    var/t = other.idx_z
    var/r = (a?.idx_x ||= a.idx_y)
    return t ? r : r

/proc/idx_h_safe_same_safe_rhs_dirty(datum/idx_node/a, datum/idx_node/other)
    var/t = other.idx_z
    var/r = (a?.idx_x ||= a?.idx_y)
    return t ? r : r

/proc/idx_h_safe_same_and_dirty(datum/idx_node/a, datum/idx_node/other)
    var/t = other.idx_z
    var/r = (a?.idx_x &&= a.idx_y)
    return t ? r : r

/proc/idx_h_safe_list_elem_call_read(datum/idx_node/a, datum/idx_node/b)
    return a?.idx_list[1]:idx_take(b.idx_y):idx_x

/proc/idx_test_safe_list_element_chains()
    idx_reset()
    var/datum/idx_node/oth = new("OTH", 0, 0, 999)
    var/datum/idx_node/a = new("A", 77, 15, 99)
    var/datum/idx_node/el = new("EL", 0, 20, 99)
    var/datum/idx_node/el_ch = new("ELCH", 0, 30, 99)
    el.idx_child = el_ch
    a.idx_list = list(el)
    var/datum/idx_node/b = new("B", 500, 44, 99)

    CHECK_EQ(idx_h_safe_list_elem_same_or(a), 77)
    CHECK_EQ(el.idx_x, 77)
    CHECK_EQ(a.idx_x, 77)

    idx_h_safe_list_elem_deep_eq(a, b)
    CHECK_EQ(el_ch.idx_x, 44)
    CHECK_EQ(b.idx_x, 500)

    var/datum/idx_node/s1 = new("S1", 0, 15, 99)
    CHECK_EQ(idx_h_safe_same_or_dirty(s1, oth), 15)
    CHECK_EQ(s1.idx_x, 15)

    var/datum/idx_node/s2 = new("S2", 0, 16, 99)
    CHECK_EQ(idx_h_safe_same_safe_rhs_dirty(s2, oth), 16)
    CHECK_EQ(s2.idx_x, 16)

    var/datum/idx_node/s3 = new("S3", 1, 17, 99)
    CHECK_EQ(idx_h_safe_same_and_dirty(s3, oth), 17)
    CHECK_EQ(s3.idx_x, 17)

    idx_reset()
    var/datum/idx_node/el_ret = new("ELRET", 88, 0, 0)
    el.idx_ret = el_ret
    var/datum/idx_node/b_ret = new("BRET", 999, 0, 0)
    b.idx_ret = b_ret
    CHECK_EQ(idx_h_safe_list_elem_call_read(a, b), 88)
    CHECK_EQ(idx_trace, "take:EL(44)")

/datum/idx_opbox
    var/idx_id = "box"
    var/list/store
    var/get_hits = 0
    var/set_hits = 0
    var/last_get_key
    var/last_set_key

/datum/idx_opbox/New(new_id = "box")
    idx_id = new_id
    store = list()

/datum/idx_opbox/proc/reset_counts()
    get_hits = 0
    set_hits = 0
    last_get_key = null
    last_set_key = null

/datum/idx_opbox/proc/operator[](key)
    get_hits++
    last_get_key = key
    idx_log("og:[idx_id]([key])")
    return store[key]

/datum/idx_opbox/proc/operator[]=(key, value)
    set_hits++
    last_set_key = key
    idx_log("os:[idx_id]([key]=[value])")
    store[key] = value

/proc/idx_pick_box(datum/idx_opbox/b, tag)
    idx_recv_hits++
    idx_log("pb:[tag]")
    return b

/proc/idx_h_opbox_field_or_dirty(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c, datum/idx_node/d, datum/idx_node/other)
    var/t = other.idx_z
    var/r = (a.idx_box[b.idx_k] ||= c.idx_box[d.idx_k])
    return t ? r : r

/proc/idx_h_opbox_field_and(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c)
    return (a.idx_box[b.idx_k] &&= c.idx_y)

/proc/idx_h_opbox_field_add_stmt(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c, datum/idx_node/d)
    a.idx_box[b.idx_k] += c.idx_box[d.idx_k]

/proc/idx_h_opbox_field_or_adj_a(datum/idx_node/a, datum/idx_node/b, datum/idx_node/c, datum/idx_node/d)
    a.idx_box[b.idx_k] ||= c.idx_box[d.idx_k]
    return a.idx_z

/proc/idx_test_opindex_ops()
    var/datum/idx_opbox/b1 = new("B1")
    var/datum/idx_opbox/b2 = new("B2")
    var/datum/idx_node/rhs = new("RHS", 0, 311, 12)
    b1.store = list("k1" = 0, "k2" = 700, "keep" = 99)
    b2.store = list("k2" = 42, "k1" = 800, "k3" = 5)

    b1.reset_counts()
    b2.reset_counts()
    b1["k1"] = b2["k2"]
    CHECK_EQ(b1.store["k1"], 42)
    CHECK_EQ(b1.store["k2"], 700)
    CHECK_EQ(b1.store["keep"], 99)
    CHECK_EQ(b2.store["k1"], 800)
    CHECK_EQ(b1.get_hits, 0)
    CHECK_EQ(b1.set_hits, 1)
    CHECK_EQ(b1.last_set_key, "k1")
    CHECK_EQ(b2.get_hits, 1)
    CHECK_EQ(b2.set_hits, 0)
    CHECK_EQ(b2.last_get_key, "k2")

    b1.reset_counts()
    var/r_eq = (b1["k1"] = rhs.idx_y)
    CHECK_EQ(r_eq, 311)
    CHECK_EQ(b1.store["k1"], 311)
    CHECK_EQ(b1.get_hits, 0)
    CHECK_EQ(b1.set_hits, 1)
    CHECK_EQ(b1.last_set_key, "k1")

    b1.store["k1"] = 0
    b1.reset_counts()
    b2.reset_counts()
    var/r_ort = (b1["k1"] ||= b2["k2"])
    CHECK_EQ(r_ort, 42)
    CHECK_EQ(b1.store["k1"], 42)
    CHECK_EQ(b1.store["k2"], 700)
    CHECK_EQ(b2.store["k1"], 800)
    CHECK_EQ(b1.get_hits, 1)
    CHECK_EQ(b1.set_hits, 1)
    CHECK_EQ(b1.last_get_key, "k1")
    CHECK_EQ(b1.last_set_key, "k1")
    CHECK_EQ(b2.get_hits, 1)
    CHECK_EQ(b2.set_hits, 0)

    b1.reset_counts()
    b2.reset_counts()
    var/r_ors = (b1["k1"] ||= b2["k2"])
    CHECK_EQ(r_ors, 42)
    CHECK_EQ(b1.store["k1"], 42)
    CHECK_EQ(b1.get_hits, 1)
    CHECK_EQ(b1.set_hits, 0)
    CHECK_EQ(b1.last_get_key, "k1")
    CHECK_EQ(b2.get_hits, 0)
    CHECK_EQ(b2.set_hits, 0)

    b1.store["k1"] = 0
    b1.reset_counts()
    b1["k1"] ||= rhs.idx_y
    CHECK_EQ(b1.store["k1"], 311)
    CHECK_EQ(b1.get_hits, 1)
    CHECK_EQ(b1.set_hits, 1)
    CHECK_EQ(b1.last_get_key, "k1")
    CHECK_EQ(b1.last_set_key, "k1")

    b1.reset_counts()
    b2.reset_counts()
    var/r_at = (b1["k1"] &&= b2["k2"] + 3)
    CHECK_EQ(r_at, 45)
    CHECK_EQ(b1.store["k1"], 45)
    CHECK_EQ(b1.store["k2"], 700)
    CHECK_EQ(b2.store["k1"], 800)
    CHECK_EQ(b1.get_hits, 1)
    CHECK_EQ(b1.set_hits, 1)
    CHECK_EQ(b1.last_get_key, "k1")
    CHECK_EQ(b1.last_set_key, "k1")
    CHECK_EQ(b2.get_hits, 1)
    CHECK_EQ(b2.set_hits, 0)

    b1.store["k1"] = 0
    b1.reset_counts()
    b2.reset_counts()
    var/r_as = (b1["k1"] &&= b2["k2"])
    CHECK_EQ(r_as, 0)
    CHECK_EQ(b1.store["k1"], 0)
    CHECK_EQ(b1.get_hits, 1)
    CHECK_EQ(b1.set_hits, 0)
    CHECK_EQ(b1.last_get_key, "k1")
    CHECK_EQ(b2.get_hits, 0)

    b1.store["k1"] = 10
    b1.reset_counts()
    b2.reset_counts()
    b1["k1"] += b2["k2"]
    CHECK_EQ(b1.store["k1"], 52)
    CHECK_EQ(b1.store["k2"], 700)
    CHECK_EQ(b2.store["k1"], 800)
    CHECK_EQ(b1.get_hits, 1)
    CHECK_EQ(b1.set_hits, 1)
    CHECK_EQ(b1.last_get_key, "k1")
    CHECK_EQ(b1.last_set_key, "k1")
    CHECK_EQ(b2.get_hits, 1)
    CHECK_EQ(b2.set_hits, 0)

    b1.reset_counts()
    var/r_sub = (b1["k1"] -= rhs.idx_z)
    CHECK_EQ(r_sub, 40)
    CHECK_EQ(b1.store["k1"], 40)
    CHECK_EQ(b1.set_hits, 1)
    CHECK_EQ(b1.last_get_key, "k1")
    CHECK_EQ(b1.last_set_key, "k1")

    b1.store["k1"] = 10
    b1.reset_counts()
    b2.reset_counts()
    b1["k1"] |= b2["k3"]
    CHECK_EQ(b1.store["k1"], 15)
    CHECK_EQ(b1.get_hits, 1)
    CHECK_EQ(b1.set_hits, 1)
    CHECK_EQ(b1.last_get_key, "k1")
    CHECK_EQ(b1.last_set_key, "k1")
    CHECK_EQ(b2.get_hits, 1)
    CHECK_EQ(b2.set_hits, 0)
    CHECK_EQ(b1.store["keep"], 99)

/proc/idx_test_opindex_side_effects_and_fields()
    var/datum/idx_opbox/b1 = new("B1")
    var/datum/idx_opbox/b2 = new("B2")
    b1.store = list("k1" = 0, "k2" = 700, "keep" = 99)
    b2.store = list("k2" = 42, "k1" = 800)

    idx_reset()
    b1.reset_counts()
    b2.reset_counts()
    idx_pick_box(b1, "eq")[idx_key_hit("k1", "eq")] = idx_rhs_hit(b2["k2"], "eq")
    CHECK_EQ(b1.store["k1"], 42)
    CHECK_EQ(idx_recv_hits, 1)
    CHECK_EQ(idx_key_hits, 1)
    CHECK_EQ(idx_rhs_hits, 1)
    CHECK_EQ(b1.get_hits, 0)
    CHECK_EQ(b1.set_hits, 1)
    CHECK_EQ(b1.last_set_key, "k1")

    b1.store["k1"] = 0
    idx_reset()
    b1.reset_counts()
    b2.reset_counts()
    var/r_ot = (idx_pick_box(b1, "ot")[idx_key_hit("k1", "ot")] ||= idx_rhs_hit(b2["k2"], "ot"))
    CHECK_EQ(r_ot, 42)
    CHECK_EQ(b1.store["k1"], 42)
    CHECK_EQ(b1.store["k2"], 700)
    CHECK_EQ(idx_recv_hits, 1)
    CHECK_EQ(idx_key_hits, 1)
    CHECK_EQ(idx_rhs_hits, 1)
    CHECK_EQ(b1.get_hits, 1)
    CHECK_EQ(b1.set_hits, 1)
    CHECK_EQ(b1.last_get_key, "k1")
    CHECK_EQ(b1.last_set_key, "k1")
    CHECK_EQ(b2.set_hits, 0)

    idx_reset()
    b1.reset_counts()
    b2.reset_counts()
    var/r_os = (idx_pick_box(b1, "os")[idx_key_hit("k1", "os")] ||= idx_rhs_hit(b2["k2"], "os"))
    CHECK_EQ(r_os, 42)
    CHECK_EQ(idx_recv_hits, 1)
    CHECK_EQ(idx_key_hits, 1)
    CHECK_EQ(idx_rhs_hits, 0)
    CHECK_EQ(b1.get_hits, 1)
    CHECK_EQ(b1.set_hits, 0)
    CHECK_EQ(b2.get_hits, 0)

    b1.store["k1"] = 0
    idx_reset()
    b1.reset_counts()
    b2.reset_counts()
    var/r_as = (idx_pick_box(b1, "as")[idx_key_hit("k1", "as")] &&= idx_rhs_hit(b2["k2"], "as"))
    CHECK_EQ(r_as, 0)
    CHECK_EQ(idx_recv_hits, 1)
    CHECK_EQ(idx_key_hits, 1)
    CHECK_EQ(idx_rhs_hits, 0)
    CHECK_EQ(b1.get_hits, 1)
    CHECK_EQ(b1.set_hits, 0)

    idx_reset()
    b1.reset_counts()
    b2.reset_counts()
    idx_pick_box(b1, "ad")[idx_key_hit("k1", "ad")] += idx_rhs_hit(b2["k2"], "ad")
    CHECK_EQ(b1.store["k1"], 42)
    CHECK_EQ(idx_recv_hits, 1)
    CHECK_EQ(idx_key_hits, 1)
    CHECK_EQ(idx_rhs_hits, 1)
    CHECK_EQ(b1.get_hits, 1)
    CHECK_EQ(b1.set_hits, 1)
    CHECK_EQ(b1.last_get_key, "k1")
    CHECK_EQ(b1.last_set_key, "k1")

    idx_reset()
    b1.reset_counts()
    b2.reset_counts()
    var/r_adv = (idx_pick_box(b1, "av")[idx_key_hit("k1", "av")] += idx_rhs_hit(b2["k2"], "av"))
    CHECK_EQ(r_adv, 84)
    CHECK_EQ(b1.store["k1"], 84)
    CHECK_EQ(b1.store["k2"], 700)
    CHECK_EQ(idx_recv_hits, 1)
    CHECK_EQ(idx_key_hits, 1)
    CHECK_EQ(idx_rhs_hits, 1)
    CHECK_EQ(b1.set_hits, 1)
    CHECK_EQ(b1.last_get_key, "k1")
    CHECK_EQ(b1.last_set_key, "k1")

    var/datum/idx_node/a = new("A", 0, 111, 121)
    var/datum/idx_node/b = new("B", 0, 211, 221)
    var/datum/idx_node/c = new("C", 0, 311, 321)
    var/datum/idx_node/d = new("D", 0, 411, 421)
    var/datum/idx_node/oth = new("OTH", 0, 811, 821)
    a.idx_box = b1
    c.idx_box = b2
    b.idx_k = "k1"
    d.idx_k = "k2"

    b1.store["k1"] = 0
    b1.reset_counts()
    b2.reset_counts()
    CHECK_EQ(idx_h_opbox_field_or_dirty(a, b, c, d, oth), 42)
    CHECK_EQ(b1.store["k1"], 42)
    CHECK_EQ(b1.store["k2"], 700)
    CHECK_EQ(b2.store["k1"], 800)
    CHECK_EQ(b1.get_hits, 1)
    CHECK_EQ(b1.set_hits, 1)
    CHECK_EQ(b1.last_get_key, "k1")
    CHECK_EQ(b1.last_set_key, "k1")
    CHECK_EQ(b2.set_hits, 0)

    b1.reset_counts()
    CHECK_EQ(idx_h_opbox_field_and(a, b, c), 311)
    CHECK_EQ(b1.store["k1"], 311)
    CHECK_EQ(b1.get_hits, 1)
    CHECK_EQ(b1.set_hits, 1)
    CHECK_EQ(b1.last_set_key, "k1")

    b1.reset_counts()
    b2.reset_counts()
    idx_h_opbox_field_add_stmt(a, b, c, d)
    CHECK_EQ(b1.store["k1"], 353)
    CHECK_EQ(b1.store["k2"], 700)
    CHECK_EQ(b1.get_hits, 1)
    CHECK_EQ(b1.set_hits, 1)
    CHECK_EQ(b1.last_get_key, "k1")
    CHECK_EQ(b1.last_set_key, "k1")
    CHECK_EQ(b2.set_hits, 0)

    b1.store["k1"] = 0
    CHECK_EQ(idx_h_opbox_field_or_adj_a(a, b, c, d), 121)
    CHECK_EQ(b1.store["k1"], 42)
    CHECK_EQ(b1.store["keep"], 99)

/proc/register_lists()
    test("lists/list_logical_cache_key", /proc/idx_test_list_logical_cache_key)
    test("lists/list_obj_field_keys", /proc/idx_test_list_obj_field_keys)
    test("lists/list_adjacent_reads", /proc/idx_test_list_adjacent_reads)
    test("lists/list_assoc_string_keys", /proc/idx_test_list_assoc_string_keys)
    test("lists/list_object_keys", /proc/idx_test_list_object_keys)
    test("lists/list_ops_plain_and_compound", /proc/idx_test_list_ops_plain_and_compound)
    test("lists/nested_2d_lists", /proc/idx_test_nested_2d_lists)
    test("lists/list_of_objects", /proc/idx_test_list_of_objects)
    test("lists/list_of_objects_assign_into", /proc/idx_test_list_of_objects_assign_into)
    test("lists/list_of_objects_deep_compound", /proc/idx_test_list_of_objects_deep_compound)
    test("lists/vars_access", /proc/idx_test_vars_access)
    test("lists/calls_after_index", /proc/idx_test_calls_after_index)
    test("lists/side_effects_once", /proc/idx_test_side_effects_once)
    test("lists/rhs_mutates_target", /proc/idx_test_rhs_mutates_target)
    test("lists/nested_list_assign", /proc/idx_test_nested_list_assign)
    test("lists/safe_null_skips", /proc/idx_test_safe_null_skips)
    test("lists/safe_list_ops", /proc/idx_test_safe_list_ops)
    test("lists/safe_assign_into_targets", /proc/idx_test_safe_assign_into_targets)
    test("lists/safe_multi_field_canary", /proc/idx_test_safe_multi_field_canary, 2993673)
    test("lists/safe_call_arg_clobber", /proc/idx_test_safe_call_arg_clobber, 2993673)
    test("lists/call_arg_logical_receiver", /proc/idx_test_call_arg_logical_receiver)
    test("lists/branching_rhs_and_contexts", /proc/idx_test_branching_rhs_and_contexts)
    test("lists/safe_nested_mixes", /proc/idx_test_safe_nested_mixes)
    test("lists/safe_list_element_chains", /proc/idx_test_safe_list_element_chains)
    test("lists/opindex_ops", /proc/idx_test_opindex_ops)
    test("lists/opindex_side_effects_and_fields", /proc/idx_test_opindex_side_effects_and_fields)
