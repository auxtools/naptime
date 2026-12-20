/proc/register_collections()
    test("lists/write/rejected", /proc/test_lists_write_rejected, 2991029)
    test("lists/write/rejected_null", /proc/test_lists_write_rejected_null, 2991029)
    test("lists/write/rejected_readonly", /proc/test_lists_write_rejected_readonly, 2991029)
    test("lists/equivalence/values", /proc/test_lists_equivalence_values)
#if DM_BUILD >= 1648
    test("lists/values/arithmetic", /proc/test_lists_values_arithmetic)
    test("lists/values/cut", /proc/test_lists_values_cut, 2990507)
    test("lists/values/cut_over_copy", /proc/test_lists_values_cut_over_copy, 2990507)
    test("lists/values/cut_under_copy", /proc/test_lists_values_cut_under_copy, 2990507)
    test("lists/pairs/plain", /proc/test_lists_pairs_plain, 2959401)
    test("lists/pairs/targets", /proc/test_lists_pairs_targets, 2983296)
    test("lists/pairs/null_list", /proc/test_lists_pairs_null_list, 2923714)
    test("alist/keys", /proc/test_alist_keys)
    test("alist/subtract/self", /proc/test_alist_subtract_self, 2988110)
    test("alist/subtract/self_direct", /proc/test_alist_subtract_self_direct, 2988110)
    test("alist/release/key", /proc/test_alist_release_key, 2990774)
    test("alist/release/key_remove", /proc/test_alist_release_key_remove, 2990774)
#else
    unsupported("lists/values/arithmetic", "requires 516")
    unsupported("lists/values/cut", "requires 516", 2990507)
    unsupported("lists/values/cut_over_copy", "requires 516", 2990507)
    unsupported("lists/values/cut_under_copy", "requires 516", 2990507)
    unsupported("lists/pairs/plain", "requires 516", 2959401)
    unsupported("lists/pairs/targets", "requires 516", 2983296)
    unsupported("lists/pairs/null_list", "requires 516", 2923714)
    unsupported("alist/keys", "requires 516")
    unsupported("alist/subtract/self", "requires 516", 2988110)
    unsupported("alist/subtract/self_direct", "requires 516", 2988110)
    unsupported("alist/release/key", "requires 516", 2990774)
    unsupported("alist/release/key_remove", "requires 516", 2990774)
#endif
#if DM_BUILD >= 1651
    test("alist/delete/key", /proc/test_alist_delete_key, 2960369)
#elif DM_BUILD >= 1648
    skip("alist/delete/key", "unsafe alist deletion before 516.1651", 2960369)
#else
    unsupported("alist/delete/key", "requires 516", 2960369)
#endif
#if DM_BUILD >= 1659
    test("alist/empty", /proc/test_alist_empty, 2966925)
#elif DM_BUILD >= 1648
    skip("alist/empty", "unsafe empty alist before 516.1659", 2966925)
#else
    unsupported("alist/empty", "requires 516", 2966925)
#endif
#if DM_BUILD >= 1672
    test("alist/merge/numeric", /proc/test_alist_merge_numeric, 2983424)
#elif DM_BUILD >= 1648
    skip("alist/merge/numeric", "numeric keys can hang before 516.1672", 2983424)
#else
    unsupported("alist/merge/numeric", "requires 516", 2983424)
#endif
#if DM_BUILD >= 1686
    test("lists/dimensions/object", /proc/test_lists_dimensions_object, 2989691)
#else
    skip("lists/dimensions/object", "unsafe dimension before 516.1686", 2989691)
#endif
#if DM_BUILD >= 1687
    test("lists/dimensions/negative", /proc/test_lists_dimensions_negative, 2990015)
#else
    skip("lists/dimensions/negative", "unsafe negative size before 516.1687", 2990015)
#endif
#if DM_BUILD >= 1689
    test("alist/pick", /proc/test_alist_pick, 2991929)
    test("flow/pick/zero", /proc/test_flow_pick_zero, list(2152255, 2991804))
#elif DM_BUILD >= 1648
    skip("alist/pick", "pick can crash before 516.1689", 2991929)
    skip("flow/pick/zero", "invalid bytecode before 516.1689", list(2152255, 2991804))
#else
    unsupported("alist/pick", "requires 516", 2991929)
    skip("flow/pick/zero", "invalid bytecode before 516.1689", list(2152255, 2991804))
#endif
#if DM_BUILD >= 1690
    test("alist/locate", /proc/test_alist_locate, 2993176)
    test("alist/visual/contents", /proc/test_alist_visual_contents, 2993176)
    test("alist/visual/contents_assign", /proc/test_alist_visual_contents_assign, 2993176)
#elif DM_BUILD >= 1648
    skip("alist/locate", "alist iteration can crash before 516.1690", 2993176)
    skip("alist/visual/contents", "alist iteration can crash before 516.1690", 2993176)
    skip("alist/visual/contents_assign", "alist iteration can crash before 516.1690", 2993176)
#else
    unsupported("alist/locate", "requires 516", 2993176)
    unsupported("alist/visual/contents", "requires 516", 2993176)
    unsupported("alist/visual/contents_assign", "requires 516", 2993176)
#endif
#if DM_BUILD >= 1648
    test("alist/values", /proc/test_alist_values)
#else
    unsupported("alist/values", "requires 516")
#endif
    test("lists/mutate/resize", /proc/check_lists_mutate_resize)
    test("lists/mutate/insert", /proc/check_lists_mutate_insert)
    test("lists/mutate/remove", /proc/check_lists_mutate_remove)
    test("lists/mutate/splice", /proc/check_lists_mutate_splice)
    test("lists/associations/copy", /proc/check_lists_associations_copy)
    test("lists/operators/sets", /proc/check_lists_operators_sets)
    test("lists/dimensions/independent", /proc/check_lists_dimensions_independent)
    test("lists/create/types", /proc/check_lists_create_types)

/proc/test_lists_write_rejected()
    var/datum/value = new
    var/before = refcount(value)
    var/list/items = list(null)
    var/message
    try
        items[2] = value
    catch(var/exception/e)
        message = trimtext(e.name)
    CHECK_EQ(message, "list index out of bounds")
    CHECK_EQ(items.len, 1)
    CHECK_EQ(refcount(value), before)

/proc/test_lists_write_rejected_null()
    var/datum/value = new
    var/before = refcount(value)
    var/list/items
    var/message
    try
        items[1] = value
    catch(var/exception/e)
        message = trimtext(e.name)
    CHECK_EQ(message, "cannot write to indexed value in this type of list")
    CHECK_EQ(items, null)
    CHECK_EQ(refcount(value), before)

/proc/test_lists_write_rejected_readonly()
    var/datum/value = new
    var/before = refcount(value)
    var/obj/holder = new
    var/message
    try
        holder.contents[1] = value
    catch(var/exception/e)
        message = trimtext(e.name)
    del holder
    CHECK_EQ(message, "cannot write to indexed value in this type of list")
    CHECK_EQ(refcount(value), before)

/proc/test_lists_equivalence_values()
    var/list/a = list("a" = 1, "b" = 2)
    var/list/b = a.Copy()
    CHECK_EQ(a ~= b, 1)
    b["b"] = 3
    CHECK_EQ(a ~= b, DM_VERSION >= 516 ? 0 : 1)
    CHECK_EQ(a ~! b, DM_VERSION >= 516 ? 1 : 0)

#if DM_BUILD >= 1648
/proc/test_lists_values_arithmetic()
    var/list/items = list("a" = -2, "b" = 4, "c" = "x", "d")
    CHECK_EQ(values_sum(items), 2)
    CHECK_EQ(values_product(items), -8)
    CHECK_EQ(values_dot(items, list("b" = 3, "a" = 2, "e" = 1)), 8)
    CHECK_EQ(values_sum(list()), 0)
    CHECK_EQ(values_product(list()), 1)
    CHECK_EQ(values_dot(items, list()), 0)
    CHECK_EQ(items.len, 4)

/proc/test_lists_values_cut()
    var/datum/key = new
    var/n = refcount(key)
    cut_keys(key)
    CHECK_EQ(refcount(key), n)

/proc/cut_keys(datum/key)
    var/list/items = list("a" = 1, "b" = 2, "c" = 3)
    items[key] = 0
    values_cut_under(items, 1)
    CHECK_EQ(items.len, 3)
    items[key] = 4
    values_cut_over(items, 3)
    CHECK_EQ(items.len, 3)
    values_cut_under(items, 1, 1)
    values_cut_over(items, 3, 1)
    CHECK_EQ(items.len, 1)
    CHECK_EQ(items["b"], 2)

/proc/test_lists_values_cut_over_copy()
    var/datum/key = new
    var/before = refcount(key)
    var/list/original = list("keep" = -1, "edge" = 0)
    cut_over_copied_key(original, key)
    CHECK_EQ(original.len, 3)
    CHECK_EQ(refcount(key) - before, 1)
    original.Cut()
    CHECK_EQ(refcount(key) - before, 0)

/proc/cut_over_copied_key(list/original, datum/key)
    original[key] = 5
    var/list/copied = original.Copy()
    CHECK_EQ(values_cut_over(copied, 0), 1)
    CHECK_EQ(copied.len, 2)
    CHECK_EQ(copied["keep"], -1)
    CHECK_EQ(copied["edge"], 0)
    CHECK_EQ(original[key], 5)
    CHECK_EQ(original["edge"], 0)

/proc/test_lists_values_cut_under_copy()
    var/datum/key = new
    var/before = refcount(key)
    var/list/original = list("keep" = 5, "edge" = 0)
    cut_under_copied_key(original, key)
    CHECK_EQ(original.len, 3)
    CHECK_EQ(refcount(key) - before, 1)
    original.Cut()
    CHECK_EQ(refcount(key) - before, 0)

/proc/cut_under_copied_key(list/original, datum/key)
    original[key] = -1
    var/list/copied = original.Copy()
    CHECK_EQ(values_cut_under(copied, 0), 1)
    CHECK_EQ(copied.len, 2)
    CHECK_EQ(copied["keep"], 5)
    CHECK_EQ(copied["edge"], 0)
    CHECK_EQ(original[key], -1)
    CHECK_EQ(original["edge"], 0)

/proc/test_lists_pairs_plain()
    var/list/items = list("a", "b")
    var/count = 0
    for(var/key, value in items)
        count++
        CHECK_EQ(key, items[count])
        CHECK_EQ(value, null)
    CHECK_EQ(count, 2)

/proc/lists_pairs_targets_loop()
    var/list/items = list("a", "b" = 5, "c" = "text")
    var/list/out = list(null, null)
    var/count = 0
    for(out[1], out[2] in items)
        count++
        CHECK_EQ(out[1], items[count])
        CHECK_EQ(out[2], items[out[1]])
    return count

/proc/test_lists_pairs_targets()
    CHECK_VALUE(lists_pairs_targets_loop(), 3)

/proc/test_lists_pairs_null_list()
    var/list/items
    var/alist/assoc
    var/count = 0
    for(var/k, v in items)
        count++
    for(var/ak, av in assoc)
        count++
    CHECK_EQ(count, 0)

/proc/test_alist_keys()
    var/alist/items = alist(7 = "a", "7" = "b")
    CHECK_EQ(items[1], null)
    CHECK_EQ(items[7], "a")
    CHECK_EQ(items["7"], "b")
    items[7] = "new"
    CHECK_EQ(length(items), 2)
    CHECK_EQ(items[7], "new")
    var/seen = 0
    for(var/key, value in items)
        CHECK_EQ(value, items[key])
        seen++
    CHECK_EQ(seen, 2)

/proc/test_alist_subtract_self()
    var/alist/items = alist("a" = 1, "b" = 2, "c" = 3)
    var/alias = items
    items -= alias
    CHECK_EQ(length(items), 0)
    CHECK_EQ("a" in items, 0)
    CHECK_EQ("b" in items, 0)
    CHECK_EQ("c" in items, 0)

/proc/test_alist_subtract_self_direct()
    var/alist/items = alist("a" = null, "b" = null, "c" = null)
    items -= items
    CHECK_EQ(length(items), 0)
    CHECK_EQ("a" in items, 0)
    CHECK_EQ("b" in items, 0)
    CHECK_EQ("c" in items, 0)
    CHECK_EQ(json_encode(items), "{}")
    var/list/plain = list("a" = null, "b" = null, "c" = null)
    plain -= plain
    CHECK_EQ(length(plain), 0)
    CHECK_EQ(json_encode(plain), "\[]")

/proc/test_alist_release_key()
    var/datum/key = new
    var/n = refcount(key)
    release_alist(key)
    CHECK_EQ(refcount(key) - n, 0)

/proc/release_alist(datum/key)
    var/alist/items = alist("a" = 0)
    items[key] = 1
    CHECK_EQ(items[key], 1)

/proc/test_alist_release_key_remove()
    var/datum/key = new
    var/n = refcount(key)
    var/alist/items = alist("keep" = 7)
    remove_alist_key(items, key)
    CHECK_EQ(refcount(key) - n, 0)
    CHECK_EQ(length(items), 1)
    CHECK_EQ(items["keep"], 7)
    CHECK_EQ(key in items, 0)

/proc/remove_alist_key(alist/items, datum/key)
    items[key] = 1
    CHECK_EQ(items[key], 1)
    items -= key
#endif

#if DM_BUILD >= 1651
/proc/test_alist_delete_key()
    var/datum/key = new
    var/alist/items = alist("a" = 3)
    items[key] = 2
    del key
    CHECK_EQ(length(items), 1)
    CHECK_EQ(items["a"], 3)
#endif

#if DM_BUILD >= 1659
/proc/test_alist_empty()
    var/list/items = list(1, 2, alist(), alist())
    CHECK_EQ(length(items[3]), 0)
    items[3]["x"] = 5
    CHECK_EQ(length(items[4]), 0)
#endif

#if DM_BUILD >= 1672
/proc/test_alist_merge_numeric()
    var/list/items = list("keep")
    items += alist(7 = 6, "key" = "value")
    CHECK_EQ(items.len, 3)
    CHECK_EQ(7 in items, 1)
    CHECK_EQ(items[1], "keep")
    CHECK_EQ(items["key"], "value")
#endif

#if DM_BUILD >= 1686
/proc/test_lists_dimensions_object()
    var/first = 2
    var/second = new /datum
    var/n = refcount(second)
    var/list/items[first][second]
    CHECK_EQ(length(items), 2)
    CHECK_EQ(length(items[1]), 0)
    CHECK_EQ(length(items[2]), 0)
    CHECK_EQ(refcount(second), n)
#endif

#if DM_BUILD >= 1687
/proc/test_lists_dimensions_negative()
    var/list/items[-1]
    var/list/other = new /list(-1)
    CHECK_EQ(length(items), 0)
    CHECK_EQ(length(other), 0)
#endif

#if DM_BUILD >= 1689
/proc/test_alist_pick()
    var/alist/items = alist("only" = 7)
    CHECK_EQ(pick(items), "only")
    CHECK_EQ(pick(list("only" = 7)), "only")

/proc/test_flow_pick_zero()
    var/value = pick(1;"a", 0;"b")
    CHECK_EQ(value, "a")
    CHECK_EQ(pick(0;1, 1;2, 0;3), 2)
#endif

#if DM_BUILD >= 1690
/proc/test_alist_locate()
    var/obj/item = new
    var/alist/items = alist("key" = item)
    CHECK_EQ((locate(/obj) in items), null)
    items[item] = 1
    CHECK_EQ((locate(/obj) in items), item)
    del item

/proc/test_alist_visual_contents()
    var/obj/holder = new
    var/obj/entry = new
    var/alist/items = alist("key" = entry)
    holder.vis_contents += items
    CHECK_EQ(length(holder.vis_contents), 0)
    items[entry] = 1
    holder.vis_contents += items
    CHECK_EQ(entry in holder.vis_contents, 1)
    del entry
    del holder

/proc/test_alist_visual_contents_assign()
    var/obj/holder = new
    var/obj/entry = new
    holder.vis_contents = list(alist("a" = 1))
    CHECK_EQ(length(holder.vis_contents), 0)
    holder.vis_contents = list(alist(entry = 1), entry)
    CHECK_EQ(length(holder.vis_contents), 1)
    CHECK_EQ(entry in holder.vis_contents, 1)
    del entry
    del holder
#endif

#if DM_BUILD >= 1648
/proc/test_alist_values()
    var/alist/items = alist(1 = 2, 5 = 7, "a" = 1)
    CHECK_EQ(values_sum(items), 10)
    CHECK_EQ(values_product(items), 14)
    CHECK_EQ(values_dot(items, alist(5 = 3, "a" = 4)), 25)
    values_cut_under(items, 2)
    values_cut_over(items, 7, 1)
    CHECK_EQ(length(items), 1)
    CHECK_EQ(items[1], 2)
#endif

/proc/check_lists_mutate_resize()
    var/list/items = list("a", "b")
    items.len = 4
    CHECK_EQ(items[1], "a")
    CHECK_EQ(items[4], null)
    items[4] = "end"
    items.len = 2
    CHECK_EQ(items.Find("end"), 0)
    CHECK_EQ(items.len, 2)
    items.len = 0
    CHECK_EQ(length(items), 0)

/proc/check_lists_mutate_insert()
    var/list/items = list("a", "d")
    CHECK_EQ(items.Insert(2, list("b", "c")), 4)
    CHECK_EQ(items.Join(""), "abcd")
    items.Add(list("e", "f"), "g")
    CHECK_EQ(items.Join("", 4), "defg")
    items.Swap(1, 7)
    CHECK_EQ(items.Join(""), "gbcdefa")
    CHECK_EQ(items.Find("b", 3), 0)

/proc/check_lists_mutate_remove()
    var/list/items = list(1, 2, 1, 3, 1)
    CHECK_EQ(items.Remove(1), 1)
    CHECK_EQ(items.Join(","), "1,2,1,3")
    CHECK_EQ(items.Remove(4), 0)
    CHECK_EQ(items.RemoveAll(1), 2)
    CHECK_EQ(items.Join(","), "2,3")
    items.Cut()
    CHECK_EQ(items.len, 0)

/proc/check_lists_mutate_splice()
    var/list/items = list("a", "b", "c", "d")
    items.Splice(2, 4, "x", "y", "z")
    CHECK_EQ(items.Join(""), "axyzd")
    items.Splice(1, 1, "p")
    CHECK_EQ(items.Copy(1, 4).Join(""), "pax")
    items.Cut(2, 5)
    CHECK_EQ(items.Join(""), "pzd")

/proc/check_lists_associations_copy()
    var/list/items = list("a" = 1, "b" = 2)
    items["a"] = 4
    CHECK_EQ(items.len, 2)
    CHECK_EQ(items[1], "a")
    var/list/copy = items.Copy(1, 2)
    CHECK_EQ(copy["a"], 4)
    CHECK_EQ(copy.Find("b"), 0)
    copy["a"] = 5
    CHECK_EQ(items["a"], 4)
    items -= "a"
    CHECK_EQ(items["a"], null)
    CHECK_EQ(items[1], "b")

/proc/check_lists_operators_sets()
    var/list/a = list(1, 2, 3)
    var/list/b = list(2, 4)
    var/list/result = a | b
    CHECK_EQ(result.Join(","), "1,2,3,4")
    result = a & b
    CHECK_EQ(result.Join(","), "2")
    result = a ^ b
    CHECK_EQ(result.Join(","), "1,3,4")
    result = a - b
    CHECK_EQ(result.Join(","), "1,3")
    result = a + b
    CHECK_EQ(result.Join(","), "1,2,3,2,4")
    CHECK_EQ(a.len, 3)
    CHECK_EQ(b.len, 2)

/proc/check_lists_dimensions_independent()
    var/list/rows[2][3]
    rows[1][2] = "a"
    CHECK_EQ(rows.len, 2)
    CHECK_EQ(rows[1].len, 3)
    CHECK_EQ(rows[2][2], null)
    CHECK_EQ(rows[1] == rows[2], 0)

/proc/check_lists_create_types()
    var/list/objects = newlist(/datum/language, /datum/language)
    CHECK_EQ(objects.len, 2)
    CHECK_EQ(istype(objects[1], /datum/language), 1)
    CHECK_EQ(objects[1] == objects[2], 0)
    objects[1]:data[1] = 8
    CHECK_EQ(objects[2]:data[1], 1)
