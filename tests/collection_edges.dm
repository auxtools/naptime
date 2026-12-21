/proc/register_collection_edges()
    test("lists/ranges/copy", /proc/ce_lists_ranges_copy)
    test("lists/ranges/cut", /proc/ce_lists_ranges_cut)
    test("lists/ranges/splice", /proc/ce_lists_ranges_splice)
    test("lists/ranges/find", /proc/ce_lists_ranges_find)
    test("lists/ranges/join", /proc/ce_lists_ranges_join)
    test("lists/mutate/insert_edges", /proc/ce_lists_mutate_insert_edges)
    test("lists/mutate/remove_edges", /proc/ce_lists_mutate_remove_edges)
    test("lists/mutate/swap_assoc", /proc/ce_lists_mutate_swap_assoc)
    test("lists/mutate/resize_assoc", /proc/ce_lists_mutate_resize_assoc)
    test("lists/mutate/resize_large", /proc/ce_lists_mutate_resize_large, 78062)
    test("lists/copy/nested", /proc/ce_lists_copy_nested, 2862757)
    test("lists/associations/edges", /proc/ce_lists_associations_edges)
    test("lists/operators/inplace", /proc/ce_lists_operators_inplace)
    test("lists/operators/intersect_values", /proc/ce_lists_operators_intersect_values, 1960893)
    test("lists/index/datum_rejected", /proc/ce_lists_index_datum_rejected, 2933249)
    test("lists/locate/base_types", /proc/ce_lists_locate_base_types, 2344098)
    test("lists/create/mixed_repeated_keys", /proc/ce_lists_create_mixed_repeated_keys, 2300313)
    test("lists/equivalence/shallow", /proc/ce_lists_equivalence_shallow, 2832775)
    test("lists/create/modified_arglist", /proc/ce_lists_create_modified_arglist)
    test("lists/params/edges", /proc/ce_lists_params_edges)
#if DM_BUILD >= 1648
    test("lists/pairs/snapshot", /proc/ce_lists_pairs_snapshot)
    test("alist/keys/types", /proc/ce_alist_keys_types)
    test("alist/keys/vector_identity", /proc/ce_alist_keys_vector_identity, 2990844)
#else
    unsupported("lists/pairs/snapshot", "requires 516")
    unsupported("alist/keys/types", "requires 516")
    unsupported("alist/keys/vector_identity", "requires 516", 2990844)
#endif
#if DM_BUILD >= 1659
    test("alist/copy/methods", /proc/ce_alist_copy_methods)
#elif DM_BUILD >= 1648
    skip("alist/copy/methods", "unsafe empty alist before 516.1659")
#else
    unsupported("alist/copy/methods", "requires 516")
#endif
#if DM_BUILD >= 1672
    test("alist/operators/sets", /proc/ce_alist_operators_sets)
#elif DM_BUILD >= 1648
    skip("alist/operators/sets", "numeric keys can hang before 516.1672")
#else
    unsupported("alist/operators/sets", "requires 516")
#endif
#if DM_VERSION > 516 || (DM_VERSION == 516 && DM_BUILD > 1693)
    test("alist/operators/xor", /proc/ce_alist_operators_xor)
#elif DM_VERSION == 516 && DM_BUILD >= 1648
    skip("alist/operators/xor", "unsafe alist xor on 516.1648 through 516.1693")
#else
    unsupported("alist/operators/xor", "requires 516")
#endif
    test("lists/special/islist", /proc/ce_lists_special_islist)
    test("lists/special/vars", /proc/ce_lists_special_vars)
    test("lists/special/vars_enumeration", /proc/ce_lists_special_vars_enumeration, 77754)
    test("lists/image/new_self_collect", /proc/ce_lists_image_new_self_collect, 2107172)
    test("lists/special/vars_intersect", /proc/ce_lists_special_vars_intersect, 2883595)
    test("lists/special/invalid_var_read", /proc/ce_lists_special_invalid_var_read, 2798257)
    test("lists/special/locate_ref", /proc/ce_lists_special_locate_ref, 2581462)
    test("lists/special/locate_ref_vars", /proc/ce_lists_special_locate_ref_vars, 2581462)
    test("lists/safe_list_mutations", /proc/ce_lists_safe_mutations, 2672736)
    test("lists/chain/keyed_member", /proc/ce_lists_chain_keyed_member, 2661309)
    test("lists/special/contents", /proc/ce_lists_special_contents)
    test("lists/special/overlays", /proc/ce_lists_special_overlays)
    test("lists/special/vis_contents", /proc/ce_lists_special_vis_contents)
    test("lists/special/verbs_args", /proc/ce_lists_special_verbs_args)
    test("savefile/cd/navigation", /proc/ce_savefile_cd_navigation)
    test("savefile/dir/mutations", /proc/ce_savefile_dir_mutations)
    test("savefile/eof/buffers", /proc/ce_savefile_eof_buffers)
    test("savefile/refs/graphs", /proc/ce_savefile_refs_graphs)
    test("savefile/nested/savefile", /proc/ce_savefile_nested_savefile)
    test("savefile/hooks/serialization", /proc/ce_savefile_hooks_serialization, 1878028)
    test("savefile/export/subtrees", /proc/ce_savefile_export_subtrees)
    test("savefile/locks/memory", /proc/ce_savefile_locks_memory)
    test("savefile/list_batch_roundtrip", /proc/ce_savefile_list_batch_roundtrip, 87374)

/datum/ce_item
    var/label = "default"
    var/count = 0
    var/tmp/scratch = "tmp_default"
    var/const/fixed = 42
    var/static/shared = 7

/datum/ce_item/sub
    var/extra = "sub_default"

/datum/ce_cat
    var/list/items

/datum/ce_cat/New()
    ..()
    items = list("meow" = list())

/datum/ce_node
    var/name = ""
    var/datum/ce_node/peer
    var/datum/ce_node/other
    var/list/nested

/datum/ce_custom_io
    var/normal = "default"
    var/payload = ""

    Write(savefile/f)
        f["custom"] << payload

    Read(savefile/f)
        f["custom"] >> payload

/obj/ce_actor
    icon_state = "init"

    verb/ce_ping()
        set hidden = 1
        return "ping"

/obj/ce_extra
    verb/ce_extra_verb()
        set hidden = 1
        return "extra"

/proc/ce_capture_error(list/L, mode, arg1, arg2)
    try
        if(mode == "copy")
            L.Copy(arg1, arg2)
        else if(mode == "cut")
            L.Cut(arg1, arg2)
        else if(mode == "find_end")
            L.Find("a", arg1, arg2)
        else if(mode == "insert")
            L.Insert(arg1, arg2)
        else if(mode == "insert_empty")
            L.Insert(arg1)
        else if(mode == "swap")
            L.Swap(arg1, arg2)
        else if(mode == "read")
            return L[arg1]
        else if(mode == "write")
            L[arg1] = arg2
        return null
    catch(var/exception/e)
        return trimtext(e.name)

/proc/ce_kw_helper(a = 1, b = 2, c = 3)
    return "[a]:[b]:[c]"

/proc/ce_args_helper(a = 1, b = 2)
    var/list/snap = args.Copy()
    var/initial_len = args.len
    args[1] = 99
    var/a_after_args = a
    a = 77
    var/args_after_a = args[1]
    snap[1] = 555
    return "[initial_len]:[a_after_args]:[args_after_a]:[b]:[a]:[snap[1]]"

/proc/ce_args_mutate(x, y)
    args[1] = "mutated"
    return "[x]:[y]"

/proc/ce_islist_args()
    return islist(args)

/proc/ce_lists_ranges_copy()
    var/list/L = list("a", "b", "c", "d", "e")
    CHECK_EQ(L.Copy(0, 3).Join(","), "a,b")
    CHECK_EQ(L.Copy(2, 2).len, 0)
    CHECK_EQ(L.Copy(4, 2).len, 0)
    CHECK_EQ(L.Copy(1, 6).Join(","), "a,b,c,d,e")
    CHECK_EQ(L.Copy(6, 6).len, 0)
    CHECK_EQ(ce_capture_error(L, "copy", -2, 0), "list index out of bounds")
    CHECK_EQ(ce_capture_error(L, "copy", 1, -1), "list index out of bounds")
    CHECK_EQ(ce_capture_error(L, "copy", -99, 2), "list index out of bounds")
    CHECK_EQ(ce_capture_error(L, "copy", 2, 99), "list index out of bounds")
    var/list/empty = list()
    CHECK_EQ(empty.Copy().len, 0)
    var/list/assoc = list("a" = 1, "b" = 2, "c" = 3)
    var/list/slice = assoc.Copy(2, 4)
    CHECK_EQ(slice.Join(","), "b,c")
    CHECK_EQ(slice["a"], null)
    CHECK_EQ(slice["b"], 2)
    CHECK_EQ(slice["c"], 3)

/proc/ce_lists_ranges_cut()
    var/list/L = list("a", "b", "c", "d", "e")
    var/list/c0 = L.Copy()
    c0.Cut(0, 3)
    CHECK_EQ(c0.Join(","), "c,d,e")
    var/list/ceq = L.Copy()
    ceq.Cut(2, 2)
    CHECK_EQ(ceq.Join(","), "a,b,c,d,e")
    var/list/crev = L.Copy()
    crev.Cut(4, 2)
    CHECK_EQ(crev.Join(","), "a,b,c,d,e")
    CHECK_EQ(ce_capture_error(L.Copy(), "cut", -2, 0), "list index out of bounds")
    CHECK_EQ(ce_capture_error(L.Copy(), "cut", 2, -1), "list index out of bounds")
    CHECK_EQ(ce_capture_error(L.Copy(), "cut", -99, 2), "list index out of bounds")
    CHECK_EQ(ce_capture_error(L.Copy(), "cut", 2, 99), "list index out of bounds")
    var/list/assoc = list("a" = 1, "b" = 2, "c" = 3, "d" = 4)
    assoc.Cut(2, 4)
    CHECK_EQ(assoc.Join(","), "a,d")
    CHECK_EQ(assoc["a"], 1)
    CHECK_EQ(assoc["b"], null)
    CHECK_EQ(assoc["c"], null)
    CHECK_EQ(assoc["d"], 4)

/proc/ce_lists_ranges_splice()
    var/list/L = list("a", "b", "c", "d", "e")
    var/list/s1 = L.Copy()
    s1.Splice(-2, 0, "X")
    CHECK_EQ(s1.Join(","), "a,b,c,X")
    var/list/s2 = L.Copy()
    s2.Splice(-3, -1, "X")
    CHECK_EQ(s2.Join(","), "a,b,X,e")
    var/list/s3 = L.Copy()
    s3.Splice(4, 2, "X")
    CHECK_EQ(s3.Join(","), "a,X,d,e")
    var/list/s4 = L.Copy()
    s4.Splice(-99, 2, "X")
    CHECK_EQ(s4.Join(","), "X,b,c,d,e")
    var/list/s5 = L.Copy()
    s5.Splice(99, 120, "X")
    CHECK_EQ(s5.Join(","), "a,b,c,d,e,X")
    var/list/s6 = L.Copy()
    s6.Splice(2, 99, "X")
    CHECK_EQ(s6.Join(","), "a,X")
    var/list/s7 = L.Copy()
    s7.Splice(2, 4)
    CHECK_EQ(s7.Join(","), "a,d,e")
    var/list/inner = list("m", "n")
    var/list/s8 = list("a", "b", "c")
    s8.Splice(2, 3, list("x", "y"), list(inner))
    CHECK_EQ(s8.len, 5)
    CHECK_EQ(s8[2], "x")
    CHECK_EQ(s8[3], "y")
    CHECK_EQ(s8[4] == inner, 1)
    CHECK_EQ(s8[5], "c")
    var/list/assoc = list("a" = 1, "b" = 2, "c" = 3)
    assoc.Splice(2, 3, "x")
    CHECK_EQ(assoc.Join(","), "a,x,c")
    CHECK_EQ(assoc["a"], 1)
    CHECK_EQ(assoc["b"], null)
    CHECK_EQ(assoc["c"], 3)

/proc/ce_lists_ranges_find()
    var/list/L = list("a", "b", "c", "b", "e")
    CHECK_EQ(L.Find("b"), 2)
    CHECK_EQ(L.Find("b", 3), 4)
    CHECK_EQ(L.Find("c", 1, 3), 0)
    CHECK_EQ(L.Find("c", 1, 4), 3)
    CHECK_EQ(L.Find("c", 4, 2), 0)
    CHECK_EQ(L.Find("e", -2, 0), 0)
    CHECK_EQ(L.Find("a", -99, 2), 0)
    CHECK_EQ(ce_capture_error(L, "find_end", 1, -1), "list index out of bounds")
    CHECK_EQ(ce_capture_error(L, "find_end", 2, 99), "list index out of bounds")
    var/list/with_null = list(1, null, 3)
    CHECK_EQ(with_null.Find(null), 2)

/proc/ce_lists_ranges_join()
    var/list/L = list("a", "b", "c", "d", "e")
    CHECK_EQ(L.Join(",", -2), "d,e")
    CHECK_EQ(L.Join(",", 1, -1), "a,b,c,d")
    CHECK_EQ(L.Join(",", -3, -1), "c,d")
    CHECK_EQ(L.Join(",", 4, 2), "")
    CHECK_EQ(L.Join(",", 2, 2), "")
    CHECK_EQ(L.Join(",", -99, 2), "a")
    CHECK_EQ(L.Join(",", 2, 99), "b,c,d,e")
    CHECK_EQ(jointext(L, "-", -2), "d-e")
    CHECK_EQ(jointext(L, "-", 1, -1), "a-b-c-d")
    CHECK_EQ(jointext(L, "-", 4, 2), "")
    CHECK_EQ(jointext(L, "-", -99, 2), "a")
    CHECK_EQ(jointext(L, "-", 2, 99), "b-c-d-e")
    CHECK_EQ(list().Join(","), "")
    CHECK_EQ(list("only").Join(","), "only")
    CHECK_EQ(list(1, null, "x").Join(":"), "1::x")
    CHECK_EQ(list("a", "b").Join(), "ab")
    CHECK_EQ(jointext(list("a", "b"), null), "ab")

/proc/ce_lists_mutate_insert_edges()
    var/list/L = list("a", "b")
    CHECK_EQ(L.Insert(0, "c"), 4)
    CHECK_EQ(L.Insert(4, "d"), 5)
    CHECK_EQ(L.Insert(-1, "e"), 6)
    CHECK_EQ(L.Join(","), "a,b,c,d,e")
    CHECK_EQ(ce_capture_error(L, "insert", 99, "z"), "list index out of bounds")
    CHECK_EQ(ce_capture_error(L, "insert_empty", 2), "not enough arguments")
    var/list/empty = list()
    CHECK_EQ(empty.Insert(1, "first"), 2)
    CHECK_EQ(empty.Join(","), "first")
    var/list/inner = list(1, 2)
    var/list/flat = list("start", "end")
    CHECK_EQ(flat.Insert(2, list("x", "y"), list(inner), "z"), 6)
    CHECK_EQ(flat.len, 6)
    CHECK_EQ(flat[2], "x")
    CHECK_EQ(flat[3], "y")
    CHECK_EQ(flat[4] == inner, 1)
    CHECK_EQ(flat[5], "z")
    CHECK_EQ(flat[6], "end")

/proc/ce_lists_mutate_remove_edges()
    var/list/inner = list(1, 2)
    var/list/added = list("a")
    added.Add(list("b", "c"), list(inner))
    CHECK_EQ(added.len, 4)
    CHECK_EQ(added[2], "b")
    CHECK_EQ(added[4] == inner, 1)
    var/list/assoc_add = list("a" = 1)
    assoc_add.Add(list("b" = 2, "a" = 9))
    CHECK_EQ(assoc_add.len, 3)
    CHECK_EQ(assoc_add["a"], 9)
    CHECK_EQ(assoc_add["b"], 2)
    var/list/rem = list("x", "y", "x", "z")
    CHECK_EQ(rem.Remove(list("x", "missing")), 1)
    CHECK_EQ(rem.Join(","), "x,y,z")
    CHECK_EQ(rem.Remove("missing", "none"), 0)
    var/list/rem_all = list(1, null, 2, 1, null, 3)
    CHECK_EQ(rem_all.RemoveAll(list(1, null), 99), 4)
    CHECK_EQ(rem_all.Join(","), "2,3")
    CHECK_EQ(rem_all.RemoveAll(99), 0)

/proc/ce_lists_mutate_swap_assoc()
    var/list/L = list("a" = 10, "b" = 20, "c" = 30)
    L.Swap(1, 3)
    CHECK_EQ(L.Join(","), "c,b,a")
    CHECK_EQ(L["a"], 10)
    CHECK_EQ(L["b"], 20)
    CHECK_EQ(L["c"], 30)
    L.Swap(2, 2)
    CHECK_EQ(L.Join(","), "c,b,a")
    CHECK_EQ(L["b"], 20)
    CHECK_EQ(ce_capture_error(L, "swap", -1, 1), "list index out of bounds")
    CHECK_EQ(ce_capture_error(L, "swap", 0, 1), "list index out of bounds")
    CHECK_EQ(ce_capture_error(L, "swap", 1, 99), "list index out of bounds")

/proc/ce_lists_mutate_resize_assoc()
    var/list/L = list("a" = 1, "b" = 2, "c" = 3)
    L.len = 2
    CHECK_EQ(L.Join(","), "a,b")
    CHECK_EQ(L["a"], 1)
    CHECK_EQ(L["b"], 2)
    CHECK_EQ(L["c"], null)
    L.len = 4
    CHECK_EQ(L[3], null)
    CHECK_EQ(L[4], null)
    CHECK_EQ(L["a"], 1)
    CHECK_EQ(ce_capture_error(L, "read", 0), "list index out of bounds")
    CHECK_EQ(ce_capture_error(L, "read", -1), "list index out of bounds")
    CHECK_EQ(ce_capture_error(L, "write", 0, "x"), "list index out of bounds")
    CHECK_EQ(ce_capture_error(L, "write", -1, "x"), "list index out of bounds")
    var/list/grid = new /list(2, 3)
    CHECK_EQ(grid.len, 2)
    CHECK_EQ(grid[1].len, 3)
    CHECK_EQ(grid[2].len, 3)
    CHECK_EQ(grid[1] == grid[2], 0)
    grid[1][2] = 99
    CHECK_EQ(grid[2][2], null)

/proc/ce_lists_copy_nested()
    var/list/sub = list(1, 2)
    var/list/orig = list(sub, "top")
    var/list/copied = orig.Copy()
    CHECK_EQ(copied == orig, 0)
    CHECK_EQ(copied[1] == sub, 1)
    copied[2] = "changed"
    CHECK_EQ(orig[2], "top")
    copied[1][1] = 99
    CHECK_EQ(orig[1][1], 99)
    var/list/assoc = list("k" = sub)
    var/list/assoc_copy = assoc.Copy()
    assoc_copy["k"][2] = 88
    CHECK_EQ(assoc["k"][2], 88)
    var/list/iter = list("a", "b", "c")
    var/seen = ""
    for(var/x in iter)
        seen += x
        if(x == "a")
            iter.Remove("b")
            iter.Add("d")
    CHECK_EQ(seen, "abc")
    CHECK_EQ(iter.Join(","), "a,c,d")
    var/datum/ce_item/di1 = new
    var/datum/ce_item/di2 = new
    di1.count = 10
    di2.count = 20
    var/list/mixed = list(1, di1, "two", di2)
    var/datum_sum = 0
    for(var/datum/ce_item/it in mixed)
        datum_sum += it.count
    CHECK_EQ(datum_sum, 30)

/proc/ce_lists_associations_edges()
    var/list/short_l = list(alpha = 1, beta = "two")
    CHECK_EQ(short_l["alpha"], 1)
    CHECK_EQ(short_l["beta"], "two")
    var/datum/ce_item/d = new
    var/list/L = list()
    L[d] = "datum_val"
    L[/obj] = "path_val"
    CHECK_EQ(L[d], "datum_val")
    CHECK_EQ(L[/obj], "path_val")
    var/len_before = L.len
    CHECK_EQ(L["missing"], null)
    CHECK_EQ(L.len, len_before)
    L["nullable"] = null
    CHECK_EQ("nullable" in L, 1)
    CHECK_EQ(L["nullable"], null)
    CHECK_EQ(L.len, 3)
    L["nullable"] = 5
    CHECK_EQ(L.len, 3)
    CHECK_EQ(L["nullable"], 5)
    var/list/ov = list("a" = 1, "b" = 2)
    CHECK_EQ(ov[1], "a")
    ov[1] = "z"
    CHECK_EQ(ov[1], "z")
    CHECK_EQ(ov["a"], null)
    CHECK_EQ(ov["z"], null)
    CHECK_EQ(ov["b"], 2)
    CHECK_EQ("x" in null, 0)
    CHECK_EQ("x" in 5, 0)
    CHECK_EQ("x" in "xyz", 0)
    CHECK_EQ(null in list(1, null, 2), 1)
    CHECK_EQ(null in list(1, 2), 0)
    var/obj/ce_actor/box = new
    var/obj/ce_actor/inside = new(box)
    var/obj/ce_actor/outside = new
    CHECK_EQ(inside in box, 1)
    CHECK_EQ(outside in box, 0)
    del outside
    del inside
    del box

/proc/ce_lists_operators_inplace()
    var/list/base = list(1, 2)
    var/list/alias = base
    var/list/fresh = base + 3
    CHECK_EQ(fresh == base, 0)
    CHECK_EQ(fresh.Join(","), "1,2,3")
    CHECK_EQ(base.Join(","), "1,2")
    var/list/inner = list(8, 9)
    base += 3
    base += list(inner)
    CHECK_EQ(alias == base, 1)
    CHECK_EQ(alias.len, 4)
    CHECK_EQ(alias[4] == inner, 1)
    base -= list(inner)
    CHECK_EQ(alias.Join(","), "1,2,3")
    base |= 3
    base |= 4
    CHECK_EQ(alias.Join(","), "1,2,3,4")
    base &= list(2, 4, 9)
    CHECK_EQ(alias.Join(","), "2,4")
    base ^= list(4, 5)
    CHECK_EQ(alias.Join(","), "2,5")
    CHECK_EQ((list(1, 1, 2) - list(1)).Join(","), "1,2")
    CHECK_EQ((list(1, 1, 2) | list(2, 3)).Join(","), "1,1,2,3")
    CHECK_EQ((list(1, 1, 2) & list(1)).Join(","), "1")
    CHECK_EQ((list(1, 1, 2) ^ list(1, 3)).Join(","), "1,2,3")
    var/list/a = list("a" = 1, "b" = 2)
    var/list/b = list("b" = 9, "c" = 3)
    var/list/u = a | b
    CHECK_EQ(u.Join(","), "a,b,c")
    CHECK_EQ(u["b"], 2)
    CHECK_EQ(u["c"], 3)
    var/list/inter = a & b
    CHECK_EQ(inter.Join(","), "b")
    CHECK_EQ(inter["b"], 2)
    var/list/sym = a ^ b
    CHECK_EQ(sym.Join(","), "a,c")
    CHECK_EQ(sym["a"], 1)
    CHECK_EQ(sym["c"], 3)
    var/list/plus = a + b
    CHECK_EQ(plus.Join(","), "a,b,b,c")
    CHECK_EQ(plus["b"], 9)
    CHECK_EQ(plus["c"], 3)
    var/list/sub = list("a" = 1, "b" = 2, "a") - list("a")
    CHECK_EQ(sub.Join(","), "a,b")
    CHECK_EQ(sub["a"], null)
    CHECK_EQ(sub["b"], 2)

/proc/ce_lists_equivalence_shallow()
    CHECK_EQ(list() ~= list(), 1)
    CHECK_EQ(list(1, 2) ~= list(1, 2), 1)
    CHECK_EQ(list(1, 2) ~= list(2, 1), 0)
    CHECK_EQ(list(1, 2) ~! list(1, 2, 3), 1)
    var/list/sub = list(1)
    CHECK_EQ(list(sub) ~= list(sub), 1)
    CHECK_EQ(list(list(1)) ~= list(list(1)), 0)
    CHECK_EQ(list(list(1)) ~! list(list(1)), 1)
    var/list/a = list("k" = 1, "m" = 2)
    var/list/b = list("k" = 1, "m" = 9)
#if DM_VERSION >= 516
    CHECK_EQ(a ~= b, 0)
    CHECK_EQ(a ~! b, 1)
#else
    CHECK_EQ(a ~= b, 1)
    CHECK_EQ(a ~! b, 0)
#endif

/proc/ce_lists_create_modified_arglist()
    var/list/empty = newlist()
    CHECK_EQ(empty.len, 0)
    var/list/items = newlist(/datum/ce_item{ label = "first"; count = 3 }, /datum/ce_item/sub{ label = "second"; extra = "ok" })
    CHECK_EQ(items.len, 2)
    var/datum/ce_item/i1 = items[1]
    var/datum/ce_item/sub/i2 = items[2]
    CHECK_EQ(i1.label, "first")
    CHECK_EQ(i1.count, 3)
    CHECK_EQ(i2.label, "second")
    CHECK_EQ(i2.extra, "ok")
    CHECK_EQ(ce_kw_helper(arglist(list())), "1:2:3")
    CHECK_EQ(ce_kw_helper(arglist(list(10, "c" = 30))), "10:2:30")
    var/list/call_args = list("orig", "keep")
    CHECK_EQ(ce_args_mutate(arglist(call_args)), "mutated:keep")
    CHECK_EQ(call_args[1], "orig")

/proc/ce_lists_params_edges()
    var/list/parsed = params2list("k=1;k=2&flag&n=42")
    CHECK_EQ(islist(parsed["k"]), 1)
    CHECK_EQ(length(parsed["k"]), 2)
    CHECK_EQ("1" in parsed["k"], 1)
    CHECK_EQ("2" in parsed["k"], 1)
    CHECK_EQ("flag" in parsed, 1)
    CHECK_EQ(parsed["flag"], "")
    CHECK_EQ(istext(parsed["n"]), 1)
    CHECK_EQ(parsed["n"], "42")
    var/datum/ce_item/d = new
    var/encoded = list2params(list("obj" = d, "num" = 7))
    var/list/decoded = params2list(encoded)
    CHECK_EQ(locate(decoded["obj"]) == d, 1)
    CHECK_EQ(decoded["num"], "7")

#if DM_BUILD >= 1648
/proc/ce_lists_pairs_snapshot()
    var/list/L = list("a" = 1, "b" = 2, "c" = 3)
    var/out = ""
    for(var/k, v in L)
        out += "[k]=[v];"
        if(k == "a")
            L["b"] = 99
            L -= "c"
            L["d"] = 4
    CHECK_EQ(out, "a=1;b=2;c=3;")
    CHECK_EQ(L["b"], 99)
    CHECK_EQ("c" in L, 0)
    CHECK_EQ(L["d"], 4)
    var/datum/ce_item/d = new
    var/list/typed = list("t1" = 10, "t2" = 30)
    typed[d] = 20
    var/text_sum = 0
    var/datum_sum = 0
    for(var/tk as text, tv in typed)
        text_sum += tv
    for(var/datum/ce_item/dk, dv in typed)
        datum_sum += dv
    CHECK_EQ(text_sum, 40)
    CHECK_EQ(datum_sum, 20)
    var/list/nums = list("a" = 2, "b" = "str", "c" = vector(1, 2), "d" = -3)
    CHECK_EQ(values_sum(nums), -1)
    CHECK_EQ(values_product(nums), -6)
    CHECK_EQ(values_dot(nums, list("a" = 5, "b" = 10, "d" = 2)), 4)
    CHECK_EQ(values_sum(list(1, 2, 3)), 0)
    CHECK_EQ(values_product(list("x" = "no")), 1)
    var/list/cut_u = list("a" = 1, "b" = 2, "c" = "bad", "d" = null, "e" = 3)
    CHECK_EQ(values_cut_under(cut_u, 2), 3)
    CHECK_EQ(cut_u.len, 2)
    CHECK_EQ(values_cut_under(cut_u, 2, 1), 1)
    CHECK_EQ(cut_u.len, 1)
    CHECK_EQ(cut_u["e"], 3)
    var/list/cut_o = list("a" = 1, "b" = 2, "c" = "bad", "d" = 3)
    CHECK_EQ(values_cut_over(cut_o, 2), 2)
    CHECK_EQ(cut_o.len, 2)
    CHECK_EQ(values_cut_over(cut_o, 2, 1), 1)
    CHECK_EQ(cut_o.len, 1)
    CHECK_EQ(cut_o["a"], 1)

/proc/ce_alist_keys_types()
    var/alist/short_a = alist(foo = 1, bar = 2)
    CHECK_EQ(short_a["foo"], 1)
    CHECK_EQ(short_a["bar"], 2)
    var/alist/dup = alist("x" = 1, "x" = 2)
    CHECK_EQ(length(dup), 1)
    CHECK_EQ(dup["x"], 2)
    var/datum/ce_item/d = new
    var/alist/a = alist(0 = "zero", "0" = "str0", -1 = "neg", "-1" = "strneg", 1.5 = "flt", "1.5" = "strflt")
    a[/obj] = "path"
    a[d] = "datum"
    CHECK_EQ(islist(a), 1)
    CHECK_EQ(istype(a, /alist), 1)
    CHECK_EQ(istype(a, /list), 0)
    CHECK_EQ(a[0], "zero")
    CHECK_EQ(a["0"], "str0")
    CHECK_EQ(a[-1], "neg")
    CHECK_EQ(a["-1"], "strneg")
    CHECK_EQ(a[1.5], "flt")
    CHECK_EQ(a["1.5"], "strflt")
    CHECK_EQ(a[/obj], "path")
    CHECK_EQ(a[d], "datum")
    CHECK_EQ(a.Find(0), 1)
    CHECK_EQ(a.Find("missing"), 0)
    a["null_val"] = null
    CHECK_EQ("null_val" in a, 1)
    CHECK_EQ(a["null_val"], null)
    a -= "null_val"
    CHECK_EQ("null_val" in a, 0)

/proc/ce_alist_keys_vector_identity()
    var/vector/v1 = vector(1, 2)
    var/vector/v2 = vector(1, 2)
    CHECK_EQ(v1 ~= v2, 1)
    CHECK_EQ(v1 == v2, 0)
    var/alist/a = alist("seed" = 0)
    a[v1] = "first"
    a[v2] = "second"
    a -= "seed"
    CHECK_EQ(length(a), 2)
    CHECK_EQ(v1 in a, 1)
    CHECK_EQ(v2 in a, 1)
    CHECK_EQ(a[v1], "first")
    CHECK_EQ(a[v2], "second")
    a[v1] = "updated"
    CHECK_EQ(length(a), 2)
    CHECK_EQ(a[v1], "updated")
    CHECK_EQ(a[v2], "second")
    v1.x = 9
    CHECK_EQ(length(a), 2)
    CHECK_EQ(v1 in a, 1)
    CHECK_EQ(a[v1], "updated")
    CHECK_EQ(a[v2], "second")
    var/vector/v3 = vector(9, 2)
    CHECK_EQ(v3 in a, 0)
    CHECK_EQ(a[v3], null)
#endif

#if DM_BUILD >= 1659
/proc/ce_alist_copy_methods()
    var/list/sub = list(1, 2)
    var/alist/a = alist("k" = sub, "n" = 5)
    var/alist/c = a.Copy()
    CHECK_EQ(istype(c, /alist), 1)
    CHECK_EQ(a ~= c, 1)
    CHECK_EQ(alist("a" = 1, "b" = 2) ~= alist("b" = 2, "a" = 1), 1)
    CHECK_EQ(alist("a" = 1, "b" = 2) ~! alist("a" = 1, "b" = 3), 1)
    c["n"] = 99
    CHECK_EQ(a["n"], 5)
    c["k"][1] = 77
    CHECK_EQ(a["k"][1], 77)
    CHECK_EQ(c.Remove("n"), 1)
    CHECK_EQ(c.Remove("n"), 0)
    CHECK_EQ(c.RemoveAll("k"), 1)
    CHECK_EQ(length(c), 0)
    var/alist/to_cut = alist("a" = 1, "b" = 2)
    to_cut.Cut()
    CHECK_EQ(length(to_cut), 0)
    var/alist/nk = alist()
    nk[null] = "null_key_val"
    CHECK_EQ(length(nk), 1)
    CHECK_EQ(null in nk, 1)
    CHECK_EQ(nk[null], "null_key_val")
    CHECK_EQ(values_dot(list("a" = 2, "b" = 3), alist("b" = 4, "c" = 5)), 12)
    var/alist/vcut = alist("a" = 1, "b" = 5, "c" = "bad")
    CHECK_EQ(values_cut_under(vcut, 2), 2)
    CHECK_EQ(length(vcut), 1)
    CHECK_EQ(vcut["b"], 5)
    var/alist/kw = alist("b" = 20, "c" = 30)
    CHECK_EQ(ce_kw_helper(arglist(kw)), "1:20:30")
    var/list/decoded = params2list(list2params(kw))
    CHECK_EQ(decoded.len, 2)
    CHECK_EQ(decoded["b"], "20")
    CHECK_EQ(decoded["c"], "30")
    CHECK_EQ(json_encode(alist("x" = 5)), "{\"x\":5}")
#endif

#if DM_BUILD >= 1672
/proc/ce_alist_operators_sets()
    var/alist/a1 = alist("a" = 1, "b" = 2, 10 = "ten")
    var/alist/a2 = alist("b" = 9, "c" = 3)
    var/alist/plus = a1 + a2
    CHECK_EQ(istype(plus, /alist), 1)
    CHECK_EQ(plus["a"], 1)
    CHECK_EQ(plus["b"], 2)
    CHECK_EQ(plus["c"], 3)
    CHECK_EQ(plus[10], "ten")
    var/alist/or_res = a1 | a2
    CHECK_EQ(istype(or_res, /alist), 1)
    CHECK_EQ(or_res["b"], 2)
    CHECK_EQ(or_res["c"], 3)
    var/alist/and_res = a1 & a2
    CHECK_EQ(istype(and_res, /alist), 1)
    CHECK_EQ(length(and_res), 1)
    CHECK_EQ(and_res["b"], 2)
    var/alist/sub_res = a1 - a2
    CHECK_EQ(istype(sub_res, /alist), 1)
    CHECK_EQ(length(sub_res), 2)
    CHECK_EQ("b" in sub_res, 0)
    var/alist/mut = a1.Copy()
    var/alist/alias = mut
    mut += a2
    CHECK_EQ(alias == mut, 1)
    CHECK_EQ(alias["c"], 3)
    mut &= a2
    CHECK_EQ(length(alias), 2)
    var/alist/snap = alist("k1" = 1, "k2" = 2, "k3" = 3)
    var/sum = 0
    var/count = 0
    for(var/k, v in snap)
        sum += v
        count++
        if(count == 1)
            snap["k1"] = 99
            snap["k2"] = 99
            snap -= "k3"
            snap["k4"] = 99
    CHECK_EQ(count, 3)
    CHECK_EQ(sum, 6)
#endif

#if DM_VERSION > 516 || (DM_VERSION == 516 && DM_BUILD > 1693)
/proc/ce_alist_operators_xor()
    var/alist/a1 = alist("a" = 1, "b" = 2, 10 = "ten")
    var/alist/a2 = alist("b" = 9, "c" = 3)
    var/alist/xor_res = a1 ^ a2
    CHECK_EQ(istype(xor_res, /alist), 1)
    CHECK_EQ(length(xor_res), 3)
    CHECK_EQ(xor_res["a"], 1)
    CHECK_EQ(xor_res["c"], 3)
    CHECK_EQ(xor_res[10], "ten")
    var/alist/mut = a2.Copy()
    var/alist/alias = mut
    mut ^= alist("b" = 1, "d" = 4)
    CHECK_EQ("b" in alias, 0)
    CHECK_EQ(alias["c"], 3)
    CHECK_EQ(alias["d"], 4)
#endif

/proc/ce_lists_special_islist()
    var/datum/ce_item/d = new
    var/obj/ce_actor/o = new
    var/savefile/f = new
    CHECK_EQ(islist(list()), 1)
    CHECK_EQ(islist(d.vars), 1)
    CHECK_EQ(islist(o.contents), 1)
    CHECK_EQ(islist(o.overlays), 1)
    CHECK_EQ(islist(o.underlays), 1)
    CHECK_EQ(islist(o.vis_contents), 1)
    CHECK_EQ(islist(o.vis_locs), 1)
    CHECK_EQ(islist(o.verbs), 1)
    CHECK_EQ(islist(o.locs), 1)
    CHECK_EQ(islist(world.contents), 1)
    CHECK_EQ(islist(f.dir), 1)
    CHECK_EQ(ce_islist_args(1, 2), 1)
#if DM_BUILD >= 1659
    CHECK_EQ(islist(alist()), 1)
#endif
    CHECK_EQ(islist(null), 0)
    CHECK_EQ(islist(123), 0)
    CHECK_EQ(islist("abc"), 0)
    CHECK_EQ(islist(d), 0)
    CHECK_EQ(islist(/list), 0)
    del o

/proc/ce_lists_special_vars()
    var/datum/ce_item/d = new
    d.vars["label"] = "via_vars"
    CHECK_EQ(d.label, "via_vars")
    CHECK_EQ(d.vars["label"], "via_vars")
    CHECK_EQ(ce_capture_error(d.vars, "read", "no_such_var"), "undefined variable /datum/ce_item/var/no_such_var")
    CHECK_EQ(d.vars.Find("label") > 0, 1)
    CHECK_EQ(ce_capture_error(d.vars, "write", "no_such_var", 5), "Undefined variable /datum/ce_item/var/no_such_var")
    CHECK_EQ(ce_capture_error(d.vars, "write", "type", /obj), "Undefined variable /datum/ce_item/var/type")
    var/list/snap = d.vars.Copy()
    CHECK_EQ(snap["label"], "via_vars")
    snap["label"] = "detached"
    CHECK_EQ(d.label, "via_vars")
#if DM_BUILD >= 1648
    var/found_label
    for(var/k, v in d.vars)
        if(k == "label")
            found_label = v
    CHECK_EQ(found_label, "via_vars")
#endif

/proc/ce_lists_special_vars_intersect()
    var/datum/ce_item/d = new
    d.label = "filtered_val"
    var/list/filtered = d.vars & list("label")
    CHECK_EQ(filtered.len, 1)
    CHECK_EQ(filtered[1], "label")
    CHECK_EQ(filtered["label"], "filtered_val")

/proc/ce_lists_special_invalid_var_read()
    var/obj/typed = list("icon" = "kept")
    var/dot_err
    try
        var/unused1 = typed.icon
        unused1 = unused1
    catch(var/exception/e1)
        dot_err = trimtext(e1.name)
    CHECK_EQ(istext(dot_err) && length(dot_err) > 0, 1)
    var/list/plain = list("icon_state" = "ok")
    CHECK_EQ(plain["icon_state"], "ok")
    var/colon_err
    try
        var/unused2 = plain:icon_state
        unused2 = unused2
    catch(var/exception/e2)
        colon_err = trimtext(e2.name)
    CHECK_EQ(istext(colon_err) && length(colon_err) > 0, 1)
    plain["fresh"] = 7
    CHECK_EQ(plain["fresh"], 7)
    CHECK_EQ(plain["icon_state"], "ok")

/proc/ce_lists_special_locate_ref()
    var/list/plain = list("ctrl")
    var/list/plain_ref = locate("\ref[plain]")
    CHECK_EQ(islist(plain_ref), 1)
    CHECK_EQ(plain_ref[1], "ctrl")
    var/turf/t = locate(1, 1, 1)
    var/list/c_ref = locate("\ref[t.contents]")
    CHECK_EQ(islist(c_ref), 1)
    var/obj/ce_actor/probe = new(t)
    CHECK_EQ(probe in c_ref, 1)
    del probe
    var/obj/ce_actor/host = new
    host.overlays += "ov_marker"
    var/list/o_ref = locate("\ref[host.overlays]")
    CHECK_EQ(islist(o_ref), 1)
    CHECK_EQ(o_ref.len, 1)
    del host

/proc/ce_lists_special_locate_ref_vars()
    var/turf/t = locate(1, 1, 1)
    var/prev_name = t.name
    t.name = "locate_ref_vars_sentinel"
    var/list/v_ref = locate("\ref[t.vars]")
    var/is_list = islist(v_ref)
    var/got_name = is_list ? v_ref["name"] : null
    t.name = prev_name
    CHECK_EQ(is_list, 1)
    CHECK_EQ(got_name, "locate_ref_vars_sentinel")

/proc/ce_lists_safe_mutations()
    var/list/live = list("a", "b", "c")
    var/list/absent
    CHECK_EQ(live?.Find("b"), 2)
    CHECK_EQ(absent?.Find("b"), null)
    live?.Remove("b")
    absent?.Remove("b")
    CHECK_EQ(live.Join(","), "a,c")
    live?.Cut()
    absent?.Cut()
    CHECK_EQ(live.len, 0)
    live = list(1, 2)
    live?.len = 0
    absent?.len = 0
    CHECK_EQ(live.len, 0)
    CHECK_EQ(absent, null)

/proc/ce_lists_chain_keyed_member()
    var/list/holder = list("cat" = new /datum/ce_cat)
    var/datum/ce_cat/orig = holder["cat"]
    holder["cat"].items["meow"] += "mew"
    CHECK_EQ(holder["cat"] == orig, 1)
    CHECK_EQ(istype(holder["cat"], /datum/ce_cat), 1)
    var/list/meow = holder["cat"].items["meow"]
    CHECK_EQ(meow.len, 1)
    CHECK_EQ(meow[1], "mew")
    holder["cat"].items["other"] = "mow"
    CHECK_EQ(holder["cat"].items["other"], "mow")
    CHECK_EQ(meow.len, 1)
    holder["cat"]:items["meow"] += "purr"
    CHECK_EQ(meow.len, 2)
    CHECK_EQ(meow[2], "purr")
    holder["cat"]?.items["safe"] = 7
    CHECK_EQ(holder["cat"].items["safe"], 7)
    var/list/empty_holder = list("cat" = null)
    empty_holder["cat"]?.items["safe"] = 9
    CHECK_EQ(empty_holder["cat"], null)

/proc/ce_lists_mutate_resize_large()
    var/list/a = new(65536)
    CHECK_EQ(a.len, 65536)
    a.len = 65537
    CHECK_EQ(a.len, 65537)
    a.Cut()
    var/list/b = new(65535)
    CHECK_EQ(b.len, 65535)
    ++b.len
    CHECK_EQ(b.len, 65536)
    ++b.len
    CHECK_EQ(b.len, 65537)
    b.Cut()

/proc/ce_lists_special_contents()
    var/obj/ce_actor/box1 = new
    var/obj/ce_actor/box2 = new
    var/obj/ce_actor/item1 = new
    var/obj/ce_actor/item2 = new
    CHECK_EQ(item1.locs.len, 0)
    CHECK_EQ(item1 in world.contents, 1)
    box1.contents += item1
    CHECK_EQ(item1.loc == box1, 1)
    CHECK_EQ(item1.locs.len, 1)
    CHECK_EQ(item1.locs[1] == box1, 1)
    box2.contents += item1
    CHECK_EQ(item1.loc == box2, 1)
    CHECK_EQ(item1 in box1.contents, 0)
    CHECK_EQ(item1 in box2.contents, 1)
    box2.contents += item2
    CHECK_EQ(ce_capture_error(box2.contents, "swap", 1, 2), "swap not allowed for this list")
    var/list/snap = box2.contents.Copy()
    snap -= item1
    CHECK_EQ(item1.loc == box2, 1)
    box2.contents -= item1
    CHECK_EQ(item1.loc, null)
    box2.contents = list(item1)
    CHECK_EQ(item1.loc == box2, 1)
    CHECK_EQ(item2.loc, null)
    box2.contents.Cut()
    CHECK_EQ(item1.loc, null)
    CHECK_EQ(box2.contents.len, 0)
    var/turf/t = locate(1, 1, 1)
    var/area/a = t.loc
    item1.loc = t
    CHECK_EQ(t in a.contents, 1)
    CHECK_EQ(item1 in a.contents, 1)
    CHECK_EQ(t in item1.locs, 1)
    var/before = world.contents.len
    del item1
    CHECK_EQ(world.contents.len, before - 1)
    del item2
    del box2
    del box1

/proc/ce_lists_special_overlays()
    var/obj/ce_actor/host = new
    var/obj/ce_actor/src_ov = new
    src_ov.icon_state = "before"
    host.overlays += src_ov
    src_ov.icon_state = "after"
    CHECK_EQ(host.overlays.len, 1)
    CHECK_EQ(host.overlays[1]:icon_state, "before")
    host.overlays.Add("second")
    CHECK_EQ(host.overlays.len, 2)
    CHECK_EQ(ce_capture_error(host.overlays, "swap", 1, 2), "swap not allowed for this list")
    var/list/snap = host.overlays.Copy()
    snap.Cut()
    CHECK_EQ(host.overlays.len, 2)
    host.overlays.Remove("second")
    CHECK_EQ(host.overlays.len, 1)
    host.overlays = list("a", "b")
    CHECK_EQ(host.overlays.len, 2)
    host.overlays.Cut()
    CHECK_EQ(host.overlays.len, 0)
    src_ov.icon_state = "u_before"
    host.underlays += src_ov
    src_ov.icon_state = "u_after"
    CHECK_EQ(host.underlays.len, 1)
    CHECK_EQ(host.underlays[1]:icon_state, "u_before")
    host.underlays.Add("u2")
    CHECK_EQ(ce_capture_error(host.underlays, "swap", 1, 2), "swap not allowed for this list")
    host.underlays.Cut()
    CHECK_EQ(host.underlays.len, 0)
    del src_ov
    del host

/proc/ce_attach_ephemeral_parent(obj/ce_actor/child)
    var/obj/ce_actor/ephemeral = new
    ephemeral.vis_contents += child
    CHECK_EQ(ephemeral in child.vis_locs, 1)

/proc/ce_attach_ephemeral_child(obj/ce_actor/parent)
    var/obj/ce_actor/ephemeral = new
    ephemeral.icon_state = "kept"
    parent.vis_contents += ephemeral

/proc/ce_lists_special_vis_contents()
    var/obj/ce_actor/parent = new
    var/obj/ce_actor/child = new
    ce_attach_ephemeral_child(parent)
    CHECK_EQ(parent.vis_contents.len, 1)
    CHECK_EQ(parent.vis_contents[1]:icon_state, "kept")
    parent.vis_contents.Cut()
    CHECK_EQ(parent.vis_contents.len, 0)
    ce_attach_ephemeral_parent(child)
    CHECK_EQ(child.vis_locs.len, 0)
    parent.vis_contents += child
    CHECK_EQ(child in parent.vis_contents, 1)
    CHECK_EQ(parent in child.vis_locs, 1)
    parent.vis_contents.Cut()
    CHECK_EQ(parent in child.vis_locs, 0)
    parent.vis_contents = list(child)
    CHECK_EQ(parent in child.vis_locs, 1)
    del child
    CHECK_EQ(parent.vis_contents.len, 0)
    var/obj/ce_actor/child2 = new
    parent.vis_contents += child2
    CHECK_EQ(parent in child2.vis_locs, 1)
    del parent
    CHECK_EQ(child2.vis_locs.len, 0)
    del child2

/proc/ce_lists_special_verbs_args()
    var/obj/ce_actor/a = new
    var/obj/ce_actor/b = new
    CHECK_EQ(/obj/ce_actor/verb/ce_ping in a.verbs, 1)
    CHECK_EQ(/obj/ce_actor/verb/ce_ping in b.verbs, 1)
    a.verbs += /obj/ce_extra/verb/ce_extra_verb
    CHECK_EQ(/obj/ce_extra/verb/ce_extra_verb in a.verbs, 1)
    CHECK_EQ(/obj/ce_extra/verb/ce_extra_verb in b.verbs, 0)
    a.verbs -= /obj/ce_actor/verb/ce_ping
    CHECK_EQ(/obj/ce_actor/verb/ce_ping in a.verbs, 0)
    CHECK_EQ(/obj/ce_actor/verb/ce_ping in b.verbs, 1)
    a.verbs.Cut()
    CHECK_EQ(a.verbs.len, 0)
    CHECK_EQ(b.verbs.len, 1)
    del a
    del b
    CHECK_EQ(ce_args_helper(5), "2:99:77:2:77:555")
    CHECK_EQ(ce_args_helper(5, 6), "2:99:77:6:77:555")

/proc/ce_savefile_cd_navigation()
    var/savefile/f = new
    CHECK_EQ(f.cd, "/")
    f.cd = "alpha/beta"
    CHECK_EQ(f.cd, "/alpha/beta")
    f.cd = "."
    CHECK_EQ(f.cd, "/alpha/beta")
    f.cd = ".."
    CHECK_EQ(f.cd, "/alpha")
    f.cd = "../.."
    CHECK_EQ(f.cd, "/")
    f.cd = ".."
    CHECK_EQ(f.cd, "/")
    f.cd = "/ghost/dir"
    CHECK_EQ(f.cd, "/ghost/dir")
    f.Flush()
    var/savefile/wrap = new
    wrap["inner"] << f
    var/raw_f
    wrap["inner"] >> raw_f
    var/savefile/re_f = new(raw_f)
    CHECK_EQ("ghost" in re_f.dir, 0)
    f.cd = "/real"
    f << "first"
    f << "second"
    f.cd = "/real"
    var/v1
    var/v2
    f >> v1
    f >> v2
    CHECK_EQ(v1, "first")
    CHECK_EQ(v2, "second")
    f.cd = "/real"
    f << "replaced"
    f.cd = "/real"
    var/v3
    var/v4
    f >> v3
    f >> v4
    CHECK_EQ(v3, "replaced")
    CHECK_EQ(v4, null)

/proc/ce_savefile_dir_mutations()
    var/savefile/f = new
    CHECK_EQ(islist(f.dir), 1)
    f.dir.Add("empty_dir")
    CHECK_EQ("empty_dir" in f.dir, 1)
    f["branch/leaf/val"] << 10
    f["branch/other"] << 20
    CHECK_EQ("branch" in f.dir, 1)
    var/list/snap = f.dir.Copy()
    snap.Cut()
    CHECK_EQ("branch" in f.dir, 1)
    f.dir.Remove("branch")
    CHECK_EQ("branch" in f.dir, 0)
    CHECK_EQ(f["branch/leaf/val"], null)
    f.dir.Add("d1")
    f.dir.Add("d2")
    f.dir -= "d1"
    CHECK_EQ("d1" in f.dir, 0)
    CHECK_EQ("d2" in f.dir, 1)
    f.dir.Cut()
    CHECK_EQ(f.dir.len, 0)

/proc/ce_savefile_eof_buffers()
    var/savefile/f = new
    CHECK_EQ(f.eof, 1)
    f << 10
    f << "mid"
    f << list(1, 2)
    CHECK_EQ(f.eof, 1)
    f.eof = 0
    CHECK_EQ(f.eof, 0)
    var/n
    var/s
    var/list/l
    var/extra
    f >> n
    f >> s
    f >> l
    CHECK_EQ(n, 10)
    CHECK_EQ(s, "mid")
    CHECK_EQ(l.Join(","), "1,2")
    CHECK_EQ(f.eof, 1)
    f >> extra
    CHECK_EQ(extra, null)
    CHECK_EQ(f.eof, 1)
    f.eof = 0
    f.eof = 1
    var/at_end
    f >> at_end
    CHECK_EQ(at_end, null)
    f.eof = -1
    CHECK_EQ(f.eof, 1)
    var/after_del
    f >> after_del
    CHECK_EQ(after_del, null)
    f.cd = "/stay"
    f["/other/buf"] << "one"
    CHECK_EQ(f.cd, "/stay")
    var/got
    f["/other/buf"] >> got
    CHECK_EQ(f.cd, "/stay")
    CHECK_EQ(got, "one")
    f["/other/buf"] << "two"
    CHECK_EQ(f["/other/buf"], "two")
    CHECK_EQ(f["/missing/path"], null)

/proc/ce_savefile_refs_graphs()
    var/savefile/f = new
    var/datum/ce_node/a = new
    var/datum/ce_node/b = new
    a.name = "A"
    b.name = "B"
    a.peer = b
    a.other = b
    b.peer = a
    b.other = b
    var/list/sub = list("x", "y")
    a.nested = list(sub, sub, "k" = list("p" = /obj, "n" = 7))
    f["graph"] << a
    var/datum/ce_node/ra
    f["graph"] >> ra
    CHECK_EQ(ra == a, 0)
    CHECK_EQ(ra.name, "A")
    CHECK_EQ(ra.peer.name, "B")
    CHECK_EQ(ra.peer == ra.other, 1)
    CHECK_EQ(ra.peer.peer == ra, 1)
    CHECK_EQ(ra.peer.other == ra.peer, 1)
    CHECK_EQ(ra.nested[1] == ra.nested[2], 1)
    CHECK_EQ(ra.nested[1].Join(","), "x,y")
    CHECK_EQ(ra.nested["k"]["p"], /obj)
    CHECK_EQ(ra.nested["k"]["n"], 7)
    del ra.peer
    del ra
    del a
    del b

/proc/ce_savefile_nested_savefile()
    var/savefile/inner = new
    inner["msg"] << "inside"
    inner["sub/num"] << 99
    var/savefile/outer = new
    outer["embedded"] << inner
    var/raw
    outer["embedded"] >> raw
    CHECK_EQ(isfile(raw), 1)
    var/savefile/reopened = new(raw)
    CHECK_EQ(reopened["msg"], "inside")
    CHECK_EQ(reopened["sub/num"], 99)
    reopened["msg"] << "edited"
    CHECK_EQ(inner["msg"], "inside")

/proc/ce_savefile_hooks_serialization()
    var/datum/ce_item/sub/s = new
    s.label = "changed"
    s.scratch = "changed_tmp"
    s.extra = "changed_sub"
    CHECK_EQ(issaved(s.label), 1)
    CHECK_EQ(issaved(s.scratch), 0)
#if DM_BUILD >= 1674
    CHECK_EQ(issaved(s.fixed), 0)
#endif
    CHECK_EQ(issaved(s.shared), 0)
    var/savefile/f = new
    f["sub"] << s
    var/loaded
    f["sub"] >> loaded
    CHECK_EQ(istype(loaded, /datum/ce_item/sub), 1)
    var/datum/ce_item/sub/ls = loaded
    CHECK_EQ(ls.label, "changed")
    CHECK_EQ(ls.scratch, "tmp_default")
    CHECK_EQ(ls.extra, "changed_sub")
    var/datum/ce_custom_io/cio = new
    cio.normal = "ignored"
    cio.payload = "custom_val"
    f["cio"] << cio
    var/datum/ce_custom_io/rcio
    f["cio"] >> rcio
    CHECK_EQ(rcio.normal, "default")
    CHECK_EQ(rcio.payload, "custom_val")
    var/obj/ce_actor/act = new
    act.verbs += /obj/ce_extra/verb/ce_extra_verb
    f["act"] << act
    var/obj/ce_actor/ract
    f["act"] >> ract
    CHECK_EQ(/obj/ce_extra/verb/ce_extra_verb in ract.verbs, 0)
    del ract
    del act

/proc/ce_savefile_export_subtrees()
    var/savefile/src_f = new
    src_f["keep/val"] << 1
    src_f["sub/text"] << "line1\n\"quoted\"\\slash"
    src_f["sub/deep/list"] << list("a" = 1, "b" = 2)
    var/datum/ce_item/d = new
    d.label = "exported"
    src_f["sub/obj"] << d
    src_f.cd = "/keep"
    var/txt = src_f.ExportText("/sub")
    CHECK_EQ(src_f.cd, "/keep")
    CHECK_EQ(istext(txt), 1)
    var/savefile/dst = new
    dst["sibling"] << "untouched"
    dst.ImportText("/target", txt)
    CHECK_EQ(dst["sibling"], "untouched")
    CHECK_EQ(dst["target/text"], "line1\n\"quoted\"\\slash")
    var/list/rl
    dst["target/deep/list"] >> rl
    CHECK_EQ(rl["a"], 1)
    CHECK_EQ(rl["b"], 2)
    var/datum/ce_item/rd
    dst["target/obj"] >> rd
    CHECK_EQ(rd.label, "exported")
    var/savefile/dst2 = new
    dst2.cd = "/here"
    dst2.ImportText(null, txt)
    CHECK_EQ(dst2["/here/text"], "line1\n\"quoted\"\\slash")

/proc/ce_savefile_locks_memory()
    var/savefile/f = new
    CHECK_EQ(istext(f.name) && length(f.name) > 0, 1)
    CHECK_EQ(f.byond_version, 0)
    CHECK_EQ(f.byond_build, 0)
    CHECK_EQ(f.Lock(0), 1)
    f["v"] << 42
    f.Flush()
    f.Unlock()
    CHECK_EQ(f["v"], 42)
    f["v2"] << 99
    CHECK_EQ(f["v2"], 99)
    CHECK_EQ(f.Lock(0), 1)
    f.Flush()
    f.Unlock()
    f.byond_version = 515
    f.byond_build = 1637
    CHECK_EQ(f.byond_version, 515)
    CHECK_EQ(f.byond_build, 1637)
    f["compat"] << list("a" = 1)
    var/list/back
    f["compat"] >> back
    CHECK_EQ(back["a"], 1)

/datum/ce_plain_rec
    var/amount = 42

/datum/ce_rec_wrap
    var/datum/ce_plain_rec/inner

/datum/ce_rec_wrap/New()
    ..()
    inner = new

/datum/ce_rec_wrap/proc/operator[](k)
    return inner

/datum/ce_rec_override
    var/amount = 77

/datum/ce_rec_override/proc/operator[](k)
    if(k == "amount")
        return amount
    return null

/proc/ce_lists_index_datum_rejected()
    var/datum/ce_rec_wrap/wrap = new
    var/datum/ce_plain_rec/rec = wrap["slot"]
    CHECK_EQ(rec.amount, 42)
    CHECK_EQ(rec.vars["amount"], 42)
    var/caught = 0
    var/read_val
    try
        read_val = rec["amount"]
    catch(var/exception/e)
        caught = istype(e)
    CHECK_EQ(caught, 1)
    CHECK_EQ(read_val, null)
    var/datum/ce_rec_override/ov = new
    CHECK_EQ(ov["amount"], 77)
    del ov
    del rec
    del wrap

/proc/ce_lists_operators_intersect_values()
    var/s = "shared"
    var/list/lit = list("shared") & list("shared")
    CHECK_EQ(lit.len, 1)
    CHECK_EQ(lit[1], "shared")
    var/list/var_hit = list(s) & list(s)
    CHECK_EQ(var_hit.len, 1)
    CHECK_EQ(var_hit[1], "shared")
    var/list/miss = list("alpha") & list("beta")
    CHECK_EQ(miss.len, 0)
    var/mob/actor = new
    var/list/mob_hit = list(actor) & list(actor)
    CHECK_EQ(mob_hit.len, 1)
    CHECK_EQ(mob_hit[1], actor)
    del actor

/obj/ce_enum_obj
    animate_movement = SLIDE_STEPS
    screen_loc = "1,1"
    mouse_opacity = 0

/mob/ce_enum_mob
    animate_movement = FORWARD_STEPS
    screen_loc = "2,3"
    mouse_opacity = 0

/proc/ce_count_var_name(datum/target, key)
    var/hits = 0
    for(var/v in target.vars)
        if(v == key)
            hits++
    return hits

/proc/ce_lists_special_vars_enumeration()
    var/mob/ce_enum_mob/m = new
    var/obj/ce_enum_obj/o = new
    CHECK_EQ(m.vars["screen_loc"], "2,3")
    CHECK_EQ("screen_loc" in m.vars, 1)
    CHECK_EQ(m.vars.Find("screen_loc") > 0, 1)
    CHECK_EQ(ce_count_var_name(m, "screen_loc"), 1)
    CHECK_EQ(m.vars["animate_movement"], FORWARD_STEPS)
    CHECK_EQ("animate_movement" in m.vars, 1)
    CHECK_EQ(m.vars.Find("animate_movement") > 0, 1)
    CHECK_EQ(ce_count_var_name(m, "animate_movement"), 1)
    CHECK_EQ(m.vars["mouse_opacity"], 0)
    CHECK_EQ("mouse_opacity" in m.vars, 1)
    CHECK_EQ(m.vars.Find("mouse_opacity") > 0, 1)
    CHECK_EQ(ce_count_var_name(m, "mouse_opacity"), 1)

    CHECK_EQ(o.vars["screen_loc"], "1,1")
    CHECK_EQ("screen_loc" in o.vars, 1)
    CHECK_EQ(o.vars.Find("screen_loc") > 0, 1)
    CHECK_EQ(ce_count_var_name(o, "screen_loc"), 1)
    CHECK_EQ(o.vars["animate_movement"], SLIDE_STEPS)
    CHECK_EQ("animate_movement" in o.vars, 1)
    CHECK_EQ(o.vars.Find("animate_movement") > 0, 1)
    CHECK_EQ(ce_count_var_name(o, "animate_movement"), 1)
    CHECK_EQ(o.vars["mouse_opacity"], 0)
    CHECK_EQ("mouse_opacity" in o.vars, 1)
    CHECK_EQ(o.vars.Find("mouse_opacity") > 0, 1)
    CHECK_EQ(ce_count_var_name(o, "mouse_opacity"), 1)
    del m
    del o

/image/ce_collect_before
    New(list/bucket)
        if(islist(bucket))
            bucket += src
        ..()

/image/ce_collect_after
    New(list/bucket)
        ..()
        if(islist(bucket))
            bucket += src

/proc/ce_lists_image_new_self_collect()
    var/list/before_list = list()
    var/list/after_list = list()
    var/image/b1 = new /image/ce_collect_before(before_list)
    var/image/b2 = new /image/ce_collect_before(before_list)
    var/image/a1 = new /image/ce_collect_after(after_list)
    var/image/a2 = new /image/ce_collect_after(after_list)
    CHECK_EQ(before_list.len, 2)
    CHECK_EQ(before_list[1] == b1, 1)
    CHECK_EQ(before_list[2] == b2, 1)
    CHECK_EQ(istype(before_list[1], /image), 1)
    CHECK_EQ(after_list.len, 2)
    CHECK_EQ(after_list[1] == a1, 1)
    CHECK_EQ(after_list[2] == a2, 1)
    CHECK_EQ(istype(after_list[1], /image), 1)
    var/list/via_add = list()
    via_add.Add(before_list)
    via_add.Add(after_list)
    CHECK_EQ(via_add.len, 4)
    CHECK_EQ(via_add[1] == b1 && via_add[2] == b2 && via_add[3] == a1 && via_add[4] == a2, 1)
    var/list/via_plus = before_list + after_list
    CHECK_EQ(via_plus.len, 4)
    CHECK_EQ(via_plus[1] == b1 && via_plus[2] == b2 && via_plus[3] == a1 && via_plus[4] == a2, 1)
    del b1
    del b2
    del a1
    del a2

/datum/ce_batch_item
    var/label = ""
    var/list/items

/datum/ce_batch_item/New(t, n)
    ..()
    label = t
    items = list(t, n)

/proc/ce_savefile_list_batch_roundtrip()
    var/list/batch = list()
    var/count = 256
    for(var/i in 1 to count)
        batch += new /datum/ce_batch_item("slot_[i]", i)
    var/savefile/f = new
    f["batch"] << batch
    var/list/restored
    f["batch"] >> restored
    CHECK_EQ(islist(restored), 1)
    CHECK_EQ(restored.len, count)
    var/datum/ce_batch_item/first = restored[1]
    var/datum/ce_batch_item/mid = restored[128]
    var/datum/ce_batch_item/last = restored[count]
    CHECK_EQ(istype(first), 1)
    CHECK_EQ(first.label, "slot_1")
    CHECK_EQ(islist(first.items) && first.items.len == 2 && first.items[1] == "slot_1" && first.items[2] == 1, 1)
    CHECK_EQ(istype(mid), 1)
    CHECK_EQ(mid.label, "slot_128")
    CHECK_EQ(islist(mid.items) && mid.items[2] == 128, 1)
    CHECK_EQ(istype(last), 1)
    CHECK_EQ(last.label, "slot_256")
    CHECK_EQ(islist(last.items) && last.items.len == 2 && last.items[1] == "slot_256" && last.items[2] == count, 1)
    batch.Cut()
    restored.Cut()

/proc/ce_lists_locate_base_types()
    var/obj/o1 = new
    var/mob/m1 = new
    var/list/lo = list(o1)
    var/list/lm = list(m1)
    var/oa = locate(/atom) in lo
    var/od = locate(/datum) in lo
    var/om = locate(/atom/movable) in lo
    var/obad = locate(/mob) in lo
    var/atom/oa_t = locate(/atom) in lo
    var/ma = locate(/atom) in lm
    var/md = locate(/datum) in lm
    var/mm = locate(/atom/movable) in lm
    var/mbad = locate(/obj) in lm
    var/atom/ma_t = locate(/atom) in lm
    CHECK_EQ(istype(o1, /atom), 1)
    CHECK_EQ(od == o1, 1)
    CHECK_EQ(om == o1, 1)
    CHECK_EQ(obad, null)
    CHECK_EQ(oa == o1, 1)
    CHECK_EQ(oa_t == o1, 1)
    CHECK_EQ(istype(m1, /atom), 1)
    CHECK_EQ(md == m1, 1)
    CHECK_EQ(mm == m1, 1)
    CHECK_EQ(mbad, null)
    CHECK_EQ(ma == m1, 1)
    CHECK_EQ(ma_t == m1, 1)

    var/turf/t = locate(2, 2, 1)
    o1.loc = t
    var/toa = locate(/atom) in t
    var/tod = locate(/datum) in t
    var/tom = locate(/atom/movable) in t
    var/tobad = locate(/mob) in t
    CHECK_EQ(tod == o1, 1)
    CHECK_EQ(tom == o1, 1)
    CHECK_EQ(tobad, null)
    CHECK_EQ(toa == o1, 1)
    o1.loc = null

    m1.loc = t
    var/tma = locate(/atom) in t
    var/tmd = locate(/datum) in t
    var/tmm = locate(/atom/movable) in t
    var/tmbad = locate(/obj) in t
    CHECK_EQ(tmd == m1, 1)
    CHECK_EQ(tmm == m1, 1)
    CHECK_EQ(tmbad, null)
    CHECK_EQ(tma == m1, 1)
    m1.loc = null
    del o1
    del m1

/proc/ce_lists_create_mixed_repeated_keys()
    var/list/ok1 = list("foo", "foo" = 2, "bar" = 3)
    CHECK_EQ(ok1["foo"], 2)
    CHECK_EQ(ok1["bar"], 3)
    var/list/ok2 = list("foo" = 1, "foo", "bar")
    CHECK_EQ(ok2.len, 3)
    var/err1 = ""
    var/list/b1
    try
        b1 = list("foo", "foo" = 2, "foo")
    catch(var/exception/e1)
        err1 = trimtext(e1.name)
    var/err2 = ""
    var/list/b2
    try
        b2 = list("foo", "foo" = 2, "bar")
    catch(var/exception/e2)
        err2 = trimtext(e2.name)
    var/err3 = ""
    var/list/b3
    try
        b3 = list("foo" = 1, "foo" = 2, "bar")
    catch(var/exception/e3)
        err3 = trimtext(e3.name)
    CHECK_EQ(err1, "")
    CHECK_EQ(islist(b1), 1)
    CHECK_EQ(err2, "")
    CHECK_EQ(islist(b2), 1)
    CHECK_EQ(err3, "")
    CHECK_EQ(islist(b3), 1)
