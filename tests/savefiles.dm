/proc/register_savefiles()
    test("savefile/directory", /proc/test_savefile_directory, 2986172)
    test("savefile/default", /proc/test_savefile_default, 2983319)
    test("savefile/default/null_vs_missing", /proc/test_savefile_default_null_vs_missing, 2983319)
    test("savefile/empty_string/plain", /proc/test_savefile_empty_string_plain, 2918495)
    test("savefile/empty_string/assoc_key", /proc/test_savefile_empty_string_assoc_key, 2918495)
    test("savefile/empty_string/assoc_value", /proc/test_savefile_empty_string_assoc_value, 2918495)
#if DM_BUILD >= 1648
    test("savefile/alist/type", /proc/test_savefile_alist_type, 2968195)
    test("savefile/alist/numeric", /proc/test_savefile_alist_numeric, 2968195)
    test("savefile/alist/legacy", /proc/test_savefile_alist_legacy, 2968195)
    test("savefile/alist/legacy_version", /proc/test_savefile_alist_legacy_version, 2968195)
#else
    unsupported("savefile/alist/type", "requires 516", 2968195)
    unsupported("savefile/alist/numeric", "requires 516", 2968195)
    unsupported("savefile/alist/legacy", "requires 516", 2968195)
    unsupported("savefile/alist/legacy_version", "requires 516", 2968195)
#endif
    test("savefile/buffer", /proc/check_savefile_buffer)
    test("savefile/export", /proc/check_savefile_export)
    test("savefile/hooks", /proc/check_savefile_hooks)
    test("savefile/refs/mutation_independence", /proc/check_savefile_refs_mutation_independence)
    test("savefile/default/explicit_null", /proc/check_savefile_default_explicit_null)
    test("savefile/issaved/globals", /proc/test_savefile_issaved_globals, 1980004)
    test("savefile/filters/aliased", /proc/test_savefile_filters_aliased, 2813483)
    test("savefile/export/icon_base64", /proc/test_savefile_export_icon_base64, 2685001)
    test("savefile/bounds/initial", /proc/test_savefile_bounds_initial, list(2572104, 2577205))

/datum/stored
    var/changed = "old"
    var/unchanged = "default"

/datum/stored_nullable
    var/changed = "old"
    var/unchanged = "default"
    var/cleared = "default"

/proc/test_savefile_default_null_vs_missing()
    var/savefile/file = new
    var/datum/stored_nullable/source = new
    source.changed = "new"
    source.cleared = null
    file["entry"] << source
    file.cd = "/entry/.0"
    var/list/before = file.dir.Copy()
    CHECK_EQ(before.Find("unchanged"), 0)
    CHECK_EQ(before.Find("cleared") > 0, 1)
    CHECK_EQ(file["unchanged"], null)
    CHECK_EQ(file["cleared"], null)
    file.cd = "/"
    var/datum/stored_nullable/result
    file["entry"] >> result
    CHECK_EQ(result.changed, "new")
    CHECK_EQ(result.unchanged, "default")
    CHECK_EQ(result.cleared, null)

/datum/stored_empty_plain
    var/list/items = list("")

/datum/stored_empty_key
    var/list/items = list("" = "sentinel")

/datum/stored_empty_value
    var/list/items = list("key" = "")

/proc/test_savefile_empty_string_plain()
    var/savefile/file = new
    var/datum/stored_empty_plain/source = new
    file["entry"] << source
    var/datum/stored_empty_plain/result
    file["entry"] >> result
    CHECK_EQ(result.items.len, 1)
    CHECK_EQ(istext(result.items[1]), 1)
    CHECK_EQ(result.items[1], "")
    CHECK_EQ(length(result.items[1]), 0)

/proc/test_savefile_empty_string_assoc_key()
    var/savefile/file = new
    var/datum/stored_empty_key/source = new
    file["entry"] << source
    var/datum/stored_empty_key/result
    file["entry"] >> result
    CHECK_EQ(result.items.len, 1)
    CHECK_EQ(istext(result.items[1]), 1)
    CHECK_EQ(result.items[1], "")
    CHECK_EQ(result.items[""], "sentinel")

/proc/test_savefile_empty_string_assoc_value()
    var/savefile/file = new
    var/datum/stored_empty_value/source = new
    file["entry"] << source
    var/datum/stored_empty_value/result
    file["entry"] >> result
    CHECK_EQ(result.items.len, 1)
    CHECK_EQ(result.items[1], "key")
    CHECK_EQ(istext(result.items["key"]), 1)
    CHECK_EQ(result.items["key"], "")
    CHECK_EQ(length(result.items["key"]), 0)

/proc/test_savefile_directory()
    var/savefile/file = new
    file["players/sample/name"] << "test"
    file.cd = "/players"
    var/list/entries = file.dir
    CHECK_EQ(entries.Find("sample"), 1)
    CHECK_EQ("sample" in entries, 1)
    CHECK_EQ("other" in entries, 0)
    CHECK_EQ(entries.Copy().Find("sample"), 1)

/proc/test_savefile_default()
    var/savefile/file = new
    var/datum/stored/source = new
    source.changed = "new"
    file["entry"] << source
    CHECK_EQ(file["entry/.0/changed"], "new")
    CHECK_EQ(file["entry/.0/unchanged"], null)
    var/datum/stored/result
    file["entry"] >> result
    CHECK_EQ(result.changed, "new")
    CHECK_EQ(result.unchanged, "default")

#if DM_BUILD >= 1648
/proc/test_savefile_alist_type()
    var/savefile/file = new
    var/alist/items = alist("a" = 2)
    file["items"] << items
    var/value
    file["items"] >> value
    CHECK_EQ(istype(value, /alist), 1)
    CHECK_EQ(value["a"], 2)

/proc/test_savefile_alist_numeric()
    var/savefile/file = new
    file["items"] << alist(10 = "ten", "10" = "text")
    var/value
    file["items"] >> value
    CHECK_EQ(value["10"], "text")
    CHECK_EQ(value[10], "ten")

/proc/test_savefile_alist_legacy()
    var/savefile/file = new
    file.byond_build = 1659
    file["items"] << alist("a" = 2)
    var/value
    file["items"] >> value
    CHECK_EQ(istype(value, /alist), 0)
    CHECK_EQ(value["a"], 2)

/proc/test_savefile_alist_legacy_version()
    var/savefile/file = new
    file.byond_version = 515
    file["items"] << alist("a" = 2)
    var/value
    file["items"] >> value
    CHECK_EQ(istype(value, /alist), 0)
    CHECK_EQ(islist(value), 1)
    CHECK_EQ(value["a"], 2)
#endif

/proc/check_savefile_buffer()
    var/savefile/f = new
    f << 12
    f << "value"
    CHECK_EQ(f.eof, 1)
    f.eof = 0
    var/n
    f >> n
    CHECK_EQ(n, 12)
    CHECK_EQ(f.eof, 0)
    f >> n
    CHECK_EQ(n, "value")
    CHECK_EQ(f.eof, 1)

/proc/check_savefile_export()
    var/savefile/f = new
    f["dir/key"] << "a=b"
    f["dir/n"] << 13
    f.cd = "/dir"
    var/exported = f.ExportText()
    CHECK_EQ(istext(exported), 1)
    CHECK_EQ(f.cd, "/dir")
    var/savefile/copy = new
    copy.ImportText("/", exported)
    CHECK_EQ(copy["key"], "a=b")
    CHECK_EQ(copy["n"], 13)
    CHECK_EQ(copy.byond_version, 0)
    CHECK_EQ(copy.byond_build, 0)

/datum/record
    var/name
    var/tmp/seen

    Write(savefile/f)
        ..()
        f["stamp"] << 123

    Read(savefile/f)
        ..()
        f["stamp"] >> seen

/proc/check_savefile_hooks()
    var/datum/record/s = new
    s.name = "original"
    var/savefile/f = new
    f["item"] << s
    s.name = "modified"
    var/datum/record/copy
    f["item"] >> copy
    CHECK_EQ(copy.name, "original")
    CHECK_EQ(copy.seen, 123)
    CHECK_EQ(copy == s, 0)

/datum/sf_cycle_root
    var/label = "root_default"
    var/datum/sf_cycle_child/left
    var/datum/sf_cycle_child/right
    var/list/list_a
    var/list/list_b

/datum/sf_cycle_child
    var/label = "child_default"
    var/datum/sf_cycle_root/parent

/proc/check_sf_cycle_graph(datum/sf_cycle_root/restored, datum/sf_cycle_root/orig, list/orig_sub, tag)
    CHECK_EQ(istype(restored, /datum/sf_cycle_root), 1)
    CHECK_EQ(restored == orig, 0)
    CHECK_EQ(restored.left == orig.left, 0)
    CHECK_EQ(restored.left == restored.right, 1)
    CHECK_EQ(restored.left.parent == restored, 1)
    CHECK_EQ(restored.list_a == restored.list_b, 1)
    CHECK_EQ(restored.list_a == orig_sub, 0)
    CHECK_EQ(restored.label, "root_saved")
    CHECK_EQ(restored.left.label, "child_saved")
    CHECK_EQ(restored.list_a[1], "elem_saved")
    restored.left.label = "child_[tag]"
    CHECK_EQ(restored.right.label, "child_[tag]")
    restored.label = "root_[tag]"
    CHECK_EQ(restored.left.parent.label, "root_[tag]")
    restored.list_a[1] = "elem_[tag]"
    CHECK_EQ(restored.list_b[1], "elem_[tag]")
    CHECK_EQ(orig.label, "root_after_save")
    CHECK_EQ(orig.left.label, "child_after_save")
    CHECK_EQ(orig_sub[1], "elem_after_save")

/proc/check_savefile_refs_mutation_independence()
    var/datum/sf_cycle_root/orig = new
    var/datum/sf_cycle_child/child = new
    var/list/orig_sub = list("elem_saved", 2)
    orig.label = "root_saved"
    child.label = "child_saved"
    orig.left = child
    orig.right = child
    child.parent = orig
    orig.list_a = orig_sub
    orig.list_b = orig_sub

    var/savefile/f = new
    f["graph"] << orig

    orig.label = "root_after_save"
    child.label = "child_after_save"
    orig_sub[1] = "elem_after_save"

    var/datum/sf_cycle_root/r1
    var/datum/sf_cycle_root/r2
    f["graph"] >> r1
    f["graph"] >> r2

    check_sf_cycle_graph(r1, orig, orig_sub, "r1")
    check_sf_cycle_graph(r2, orig, orig_sub, "r2")
    CHECK_EQ(r1 == r2, 0)
    CHECK_EQ(r1.left == r2.left, 0)
    CHECK_EQ(r1.label, "root_r1")
    CHECK_EQ(r1.left.label, "child_r1")

    del r2.left
    del r2
    del r1.left
    del r1
    del child
    del orig

/datum/sf_nonnull_defaults
    var/text_field = "keep_me"
    var/num_field = 42
    var/untouched = "still_here"

/proc/check_savefile_default_explicit_null()
    var/datum/sf_nonnull_defaults/nulled = new
    nulled.text_field = null
    nulled.num_field = null
    var/datum/sf_nonnull_defaults/omitted = new

    var/savefile/f = new
    f["nulled"] << nulled
    f["omitted"] << omitted

    var/datum/sf_nonnull_defaults/r_nulled
    var/datum/sf_nonnull_defaults/r_omitted
    f["nulled"] >> r_nulled
    f["omitted"] >> r_omitted

    CHECK_EQ(isnull(r_nulled.text_field), 1)
    CHECK_EQ(isnull(r_nulled.num_field), 1)
    CHECK_EQ(r_nulled.untouched, "still_here")

    CHECK_EQ(r_omitted.text_field, "keep_me")
    CHECK_EQ(r_omitted.num_field, 42)
    CHECK_EQ(r_omitted.untouched, "still_here")

    var/exported = f.ExportText("/")
    var/savefile/f_text = new
    f_text.ImportText("/", exported)
    var/datum/sf_nonnull_defaults/t_nulled
    var/datum/sf_nonnull_defaults/t_omitted
    f_text["nulled"] >> t_nulled
    f_text["omitted"] >> t_omitted

    CHECK_EQ(isnull(t_nulled.text_field), 1)
    CHECK_EQ(isnull(t_nulled.num_field), 1)
    CHECK_EQ(t_nulled.untouched, "still_here")
    CHECK_EQ(t_omitted.text_field, "keep_me")
    CHECK_EQ(t_omitted.num_field, 42)
    CHECK_EQ(t_omitted.untouched, "still_here")

var/nt_sf_saved_plain = "plain"
var/global/nt_sf_saved_global = "global"
var/tmp/nt_sf_saved_tmp = "tmp"

/proc/test_savefile_issaved_globals()
    var/local_value = "local"
    CHECK_EQ(isnull(issaved(nt_sf_saved_plain)), 0)
    CHECK_EQ(issaved(nt_sf_saved_plain), 0)
    CHECK_EQ(isnull(issaved(nt_sf_saved_global)), 0)
    CHECK_EQ(issaved(nt_sf_saved_global), 0)
    CHECK_EQ(isnull(issaved(nt_sf_saved_tmp)), 0)
    CHECK_EQ(issaved(nt_sf_saved_tmp), 0)
    CHECK_EQ(isnull(issaved(local_value)), 0)
    CHECK_EQ(issaved(local_value), 0)
    var/datum/record/r = new
    CHECK_EQ(issaved(r.name), 1)
    CHECK_EQ(issaved(r.seen), 0)

/proc/test_savefile_filters_aliased()
    var/obj/o = new
    var/savefile/f = new
    var/list/kinds = list("bloom", "color", "rays", "ripple", "blur", "alpha")
    for(var/kind in kinds)
        o.filters = filter(type = kind)
        f["item"] << o
        var/obj/restored
        f["item"] >> restored
        CHECK_EQ(istype(restored, /obj), 1)
        CHECK_EQ(length(restored.filters), 1)
        if(length(restored.filters))
            CHECK_EQ(restored.filters[1]:type, kind)
        del restored
    del o

/proc/nt_sf_make_icon(w, h, fill)
    var/icon/ic = icon('isolated/grid.gif')
    ic.Crop(1, 1, w, h)
    ic.DrawBox(null, 1, 1, w, h)
    ic.DrawBox(fill, 1, 1, 1, 1)
    return ic

/proc/test_savefile_export_icon_base64()
    var/savefile/src_f = new
    src_f["empty"] << icon()
    src_f["ic1"] << nt_sf_make_icon(1, 1, "#ff0000")
    src_f["ic2"] << nt_sf_make_icon(2, 2, "#00ff00")
    src_f["ic3"] << nt_sf_make_icon(3, 3, "#0000ff")
    src_f["ic5"] << nt_sf_make_icon(5, 5, "#ffff00")
    var/exported = src_f.ExportText("/")
    CHECK_EQ(istext(exported), 1)
    CHECK_EQ(length(exported) > 0, 1)

    var/savefile/dst_f = new
    dst_f.ImportText("/", exported)
    var/got_empty
    dst_f["empty"] >> got_empty
    CHECK_EQ(isicon(got_empty), 1)

    var/list/cases = list(
        list("ic1", 1, "#ff0000"),
        list("ic2", 2, "#00ff00"),
        list("ic3", 3, "#0000ff"),
        list("ic5", 5, "#ffff00"),
    )
    for(var/list/spec in cases)
        var/got
        dst_f[spec[1]] >> got
        CHECK_EQ(isicon(got), 1)
        var/icon/ic = icon(got)
        CHECK_EQ(ic.Width(), spec[2])
        CHECK_EQ(ic.Height(), spec[2])
        CHECK_EQ(ic.GetPixel(1, 1), spec[3])

/obj/sf_bounds_parts
    bound_x = 5
    bound_y = 6
    bound_width = 7
    bound_height = 8

/obj/sf_bounds_combined
    bounds = "6,7 to 12,14"

/proc/nt_sf_has_bounds_field(obj/subject)
    var/savefile/f = new
    f["entry"] << subject
    f.cd = "/entry/.0"
    var/list/entries = f.dir.Copy()
    return ("bounds" in entries)

/proc/test_savefile_bounds_initial()
    var/obj/sf_bounds_parts/fresh = new
    var/obj/sf_bounds_combined/comb = new
    CHECK_EQ(initial(fresh.bound_x), 5)
    CHECK_EQ(initial(fresh.bound_y), 6)
    CHECK_EQ(initial(fresh.bound_width), 7)
    CHECK_EQ(initial(fresh.bound_height), 8)
    CHECK_EQ(comb.bound_x, 5)
    CHECK_EQ(comb.bound_y, 6)
    CHECK_EQ(comb.bound_width, 7)
    CHECK_EQ(comb.bound_height, 8)
    CHECK_EQ(fresh.bounds, comb.bounds)
    CHECK_EQ(initial(fresh.bounds), fresh.bounds)
    CHECK_EQ(initial(comb.bounds), comb.bounds)

    CHECK_EQ(nt_sf_has_bounds_field(fresh), 0)
    CHECK_EQ(nt_sf_has_bounds_field(comb), 0)

    var/obj/sf_bounds_parts/changed = new
    changed.bound_x = 9
    CHECK_EQ(initial(changed.bound_x), 5)
    CHECK_EQ(initial(changed.bound_y), 6)
    CHECK_EQ(initial(changed.bound_width), 7)
    CHECK_EQ(initial(changed.bound_height), 8)
    CHECK_EQ(initial(changed.bounds), fresh.bounds)
    CHECK_EQ(nt_sf_has_bounds_field(changed), 1)

    var/savefile/saved = new
    saved["entry"] << changed
    var/obj/sf_bounds_parts/loaded
    saved["entry"] >> loaded
    CHECK_EQ(istype(loaded, /obj/sf_bounds_parts), 1)
    CHECK_EQ(loaded.bound_x, 9)
    CHECK_EQ(loaded.bound_y, 6)
    CHECK_EQ(loaded.bound_width, 7)
    CHECK_EQ(loaded.bound_height, 8)

    var/obj/sf_bounds_parts/restored = new
    restored.bound_x = 9
    restored.bound_x = initial(restored.bound_x)
    CHECK_EQ(restored.bounds, fresh.bounds)
    CHECK_EQ(nt_sf_has_bounds_field(restored), 0)

    del fresh
    del comb
    del changed
    del loaded
    del restored
