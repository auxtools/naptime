/proc/register_serialization()
    test("database/blob", /proc/ser_database_blob)
    test("database/execute/filename", /proc/ser_database_execute_filename)
    test("savefile/export/file", /proc/ser_savefile_export_file)
#if DM_BUILD == 1678
    skip("savefile/turf/autolocation", "unsafe turf remapping on 516.1678")
#else
    test("savefile/turf/autolocation", /proc/ser_savefile_turf_autolocation)
#endif
    test("savefile/icons/overlays", /proc/ser_savefile_icons_overlays, 2082593)
#if DM_BUILD >= 1648
    test("lists/values/cut_edges", /proc/ser_lists_values_cut_edges)
    test("lists/values/cut_plain", /proc/ser_lists_values_cut_plain)
#else
    unsupported("lists/values/cut_edges", "requires 516")
    unsupported("lists/values/cut_plain", "requires 516")
#endif
    test("lists/find/nested", /proc/ser_lists_find_nested)
    test("lists/find/nested_equiv", /proc/ser_lists_find_nested_equiv)

/proc/ser_safe_fdel(path)
    if(path && fexists(path))
        fdel(path)

/proc/ser_make_icon(w, h, c1, c2)
    var/icon/ico = icon('isolated/grid.gif')
    ico.Crop(1, 1, w, h)
    ico.DrawBox(null, 1, 1, w, h)
    if(c1)
        ico.DrawBox(c1, 1, 1, 1, 1)
    if(c2 && w >= 2 && h >= 2)
        ico.DrawBox(c2, 2, 2, 2, 2)
    return ico

/turf/ser_tile
    var/tag_val = "tile_default"
    var/tmp/scratch = "tmp_default"

/obj/ser_prop
    var/tag_val = "prop_default"

/obj/ser_visual

/datum/ser_record
    var/label = "default"
    var/amount = 0

/datum/ser_equiv
    var/code = 0

    proc/operator~=(datum/ser_equiv/other)
        return istype(other) && code == other.code

/proc/ser_database_blob_body(db_path, txt_path)
    var/icon/src_ico = ser_make_icon(2, 2, "#ff0000", "#00ff00")
    var/rsc_ico = fcopy_rsc(src_ico)
    CHECK_EQ(isfile(rsc_ico), 1)
    CHECK_EQ(isicon(rsc_ico), 1)

    CHECK_EQ(text2file("blob-payload-utf8-café", txt_path), 1)
    var/rsc_txt = fcopy_rsc(file(txt_path))
    CHECK_EQ(isfile(rsc_txt), 1)

    var/database/db = new(db_path)
    var/database/query/q = new("CREATE TABLE ser_blobs (id INTEGER PRIMARY KEY, label TEXT, raw BLOB)")
    CHECK_EQ(!!q.Execute(db), 1)

    q.Add("INSERT INTO ser_blobs (id, label, raw) VALUES (?, ?, ?)", 1, "icon_rsc", rsc_ico)
    CHECK_EQ(!!q.Execute(db), 1)
    CHECK_EQ(q.Error(), 0)

    q.Add("INSERT INTO ser_blobs (id, label, raw) VALUES (?, ?, ?)", 2, "icon_obj", src_ico)
    CHECK_EQ(!!q.Execute(db), 1)
    CHECK_EQ(q.Error(), 0)

    q.Add("INSERT INTO ser_blobs (id, label, raw) VALUES (?, ?, ?)", 3, "text_rsc", rsc_txt)
    CHECK_EQ(!!q.Execute(db), 1)
    CHECK_EQ(q.Error(), 0)

    q.Add("INSERT INTO ser_blobs (id, label, raw) VALUES (?, ?, ?)", 4, "null_blob", null)
    CHECK_EQ(!!q.Execute(db), 1)
    CHECK_EQ(q.Error(), 0)

    q.Add("SELECT id, typeof(raw), length(raw), raw FROM ser_blobs ORDER BY id ASC")
    CHECK_EQ(!!q.Execute(db), 1)

    CHECK_EQ(q.NextRow(), 1)
    CHECK_EQ(q.GetColumn(1), 1)
    CHECK_EQ(q.GetColumn(2), "blob")
    CHECK_EQ(q.GetColumn(3) > 0, 1)
    var/col1 = q.GetColumn(4)
    CHECK_EQ(isfile(col1), 1)
    var/icon/got1 = icon(col1)
    CHECK_EQ(got1.Width(), 2)
    CHECK_EQ(got1.Height(), 2)
    CHECK_EQ(got1.GetPixel(1, 1), "#ff0000")
    CHECK_EQ(got1.GetPixel(2, 2), "#00ff00")
    CHECK_EQ(got1.GetPixel(1, 2), null)
    var/list/row1 = q.GetRowData()
    CHECK_EQ(isfile(row1["raw"]), 1)
    var/icon/got1_row = icon(row1["raw"])
    CHECK_EQ(got1_row.GetPixel(1, 1), "#ff0000")
    CHECK_EQ(got1_row.GetPixel(2, 2), "#00ff00")

    CHECK_EQ(q.NextRow(), 1)
    CHECK_EQ(q.GetColumn(1), 2)
    CHECK_EQ(q.GetColumn(2), "blob")
    CHECK_EQ(q.GetColumn(3) > 0, 1)
    var/col2 = q.GetColumn(4)
    CHECK_EQ(isfile(col2), 1)
    var/icon/got2 = icon(col2)
    CHECK_EQ(got2.Width(), 2)
    CHECK_EQ(got2.Height(), 2)
    CHECK_EQ(got2.GetPixel(1, 1), "#ff0000")
    CHECK_EQ(got2.GetPixel(2, 2), "#00ff00")

    CHECK_EQ(q.NextRow(), 1)
    CHECK_EQ(q.GetColumn(1), 3)
    CHECK_EQ(q.GetColumn(2), "blob")
    CHECK_EQ(q.GetColumn(3) > 0, 1)
    var/col3 = q.GetColumn(4)
    CHECK_EQ(isfile(col3), 1)
    CHECK_EQ(trimtext(file2text(col3)), "blob-payload-utf8-café")
    var/list/row3 = q.GetRowData()
    CHECK_EQ(isfile(row3["raw"]), 1)
    CHECK_EQ(trimtext(file2text(row3["raw"])), "blob-payload-utf8-café")

    CHECK_EQ(q.NextRow(), 1)
    CHECK_EQ(q.GetColumn(1), 4)
    CHECK_EQ(q.GetColumn(2), "null")
    CHECK_EQ(q.GetColumn(4), null)
    var/list/row4 = q.GetRowData()
    CHECK_EQ("raw" in row4, 1)
    CHECK_EQ(row4["raw"], null)
    CHECK_EQ(q.NextRow(), 0)

/proc/ser_database_blob()
    var/db_path = "naptime-ser-blob-[world.process].sqlite"
    var/txt_path = "naptime-ser-blob-src-[world.process].txt"
    CHECK_EQ(fexists(db_path), 0)
    CHECK_EQ(fexists(txt_path), 0)
    if(fexists(db_path) || fexists(txt_path))
        return
    var/err
    try
        ser_database_blob_body(db_path, txt_path)
    catch(var/e)
        err = e
    ser_safe_fdel(txt_path)
    ser_safe_fdel(db_path)
    CHECK_EQ(fexists(db_path), 0)
    CHECK_EQ(fexists(txt_path), 0)
    if(err)
        throw err

/proc/ser_database_exec_write(db_path)
    var/database/query/q = new("CREATE TABLE ser_exec (id INTEGER PRIMARY KEY, val TEXT)")
    CHECK_EQ(!!q.Execute(db_path), 1)
    CHECK_EQ(q.Error(), 0)
    q.Add("INSERT INTO ser_exec (id, val) VALUES (?, ?), (?, ?)", 1, "alpha", 2, "beta")
    CHECK_EQ(!!q.Execute(), 1)
    CHECK_EQ(q.Error(), 0)
    CHECK_EQ(q.RowsAffected(), 2)

/proc/ser_database_exec_read(db_path)
    var/database/query/q = new("SELECT id, val FROM ser_exec ORDER BY id ASC")
    CHECK_EQ(!!q.Execute(db_path), 1)
    CHECK_EQ(q.Error(), 0)
    CHECK_EQ(q.NextRow(), 1)
    CHECK_EQ(q.GetColumn(1), 1)
    CHECK_EQ(q.GetColumn(2), "alpha")
    CHECK_EQ(q.NextRow(), 1)
    var/list/row = q.GetRowData()
    CHECK_EQ(row["id"], 2)
    CHECK_EQ(row["val"], "beta")
    CHECK_EQ(q.NextRow(), 0)

/proc/ser_database_execute_filename()
    var/db_path = "naptime-ser-exec-[world.process].sqlite"
    CHECK_EQ(fexists(db_path), 0)
    if(fexists(db_path))
        return
    var/err
    try
        ser_database_exec_write(db_path)
        CHECK_EQ(fexists(db_path), 1)
        ser_database_exec_read(db_path)
    catch(var/e)
        err = e
    ser_safe_fdel(db_path)
    CHECK_EQ(fexists(db_path), 0)
    if(err)
        throw err

/proc/ser_savefile_export_file_body(full_path, sub_path)
    var/savefile/src_f = new
    src_f["root_val"] << "top"
    src_f["sub/msg"] << "line1\n\"quoted\"\\slash"
    src_f["sub/num"] << 42
    src_f["sub/deep/items"] << list("a" = 1, "b" = "two")
    var/datum/ser_record/rec = new
    rec.label = "saved_rec"
    rec.amount = 99
    src_f["sub/rec"] << rec

    src_f.cd = "/root_val"
    var/full_ret = src_f.ExportText("/", file(full_path))
    CHECK_EQ(src_f.cd, "/root_val")
    CHECK_EQ(full_ret, null)
    CHECK_EQ(fexists(full_path), 1)
    var/cr = ascii2text(13)
    var/expected_full = src_f.ExportText("/")
    var/disk_full = file2text(full_path)
    CHECK_EQ(replacetext(disk_full, cr, ""), replacetext(expected_full, cr, ""))

    var/sub_ret = src_f.ExportText("/sub", file(sub_path))
    CHECK_EQ(src_f.cd, "/root_val")
    CHECK_EQ(sub_ret, null)
    CHECK_EQ(fexists(sub_path), 1)
    var/expected_sub = src_f.ExportText("/sub")
    var/disk_sub = file2text(sub_path)
    CHECK_EQ(replacetext(disk_sub, cr, ""), replacetext(expected_sub, cr, ""))

    var/savefile/dst_full = new
    dst_full.ImportText("/", disk_full)
    CHECK_EQ(dst_full["root_val"], "top")
    CHECK_EQ(dst_full["sub/msg"], "line1\n\"quoted\"\\slash")
    CHECK_EQ(dst_full["sub/num"], 42)
    var/list/rl
    dst_full["sub/deep/items"] >> rl
    CHECK_EQ(rl["a"], 1)
    CHECK_EQ(rl["b"], "two")
    var/datum/ser_record/rrec
    dst_full["sub/rec"] >> rrec
    CHECK_EQ(istype(rrec, /datum/ser_record), 1)
    CHECK_EQ(rrec.label, "saved_rec")
    CHECK_EQ(rrec.amount, 99)

    var/savefile/dst_sub = new
    dst_sub["keep"] << "intact"
    dst_sub.cd = "/keep"
    dst_sub.ImportText("/imported", disk_sub)
    CHECK_EQ(dst_sub.cd, "/keep")
    CHECK_EQ(dst_sub["/keep"], "intact")
    CHECK_EQ(dst_sub["/imported/msg"], "line1\n\"quoted\"\\slash")
    CHECK_EQ(dst_sub["/imported/num"], 42)

/proc/ser_savefile_export_file()
    var/full_path = "naptime-ser-exp-full-[world.process].txt"
    var/sub_path = "naptime-ser-exp-sub-[world.process].txt"
    CHECK_EQ(fexists(full_path), 0)
    CHECK_EQ(fexists(sub_path), 0)
    if(fexists(full_path) || fexists(sub_path))
        return
    var/err
    try
        ser_savefile_export_file_body(full_path, sub_path)
    catch(var/e)
        err = e
    ser_safe_fdel(full_path)
    ser_safe_fdel(sub_path)
    CHECK_EQ(fexists(full_path), 0)
    CHECK_EQ(fexists(sub_path), 0)
    if(err)
        throw err

/proc/ser_savefile_turf_autolocation()
    var/obj/ser_prop/prop
    var/obj/ser_prop/restored_prop
    var/err
    try
        var/turf/ser_tile/t = new /turf/ser_tile(locate(8, 7, 1))
        t.tag_val = "located_tile"
        t.scratch = "changed_tmp"

        var/savefile/f = new
        f["tile"] << t

        new /turf(locate(8, 7, 1))
        CHECK_EQ(istype(locate(8, 7, 1), /turf/ser_tile), 0)

        var/turf/restored
        f["tile"] >> restored
        CHECK_EQ(istype(restored, /turf/ser_tile), 1)
        CHECK_EQ(restored == locate(8, 7, 1), 1)
        CHECK_EQ(restored.x, 8)
        CHECK_EQ(restored.y, 7)
        CHECK_EQ(restored.z, 1)
        var/turf/ser_tile/rt = restored
        CHECK_EQ(rt.tag_val, "located_tile")
        CHECK_EQ(rt.scratch, "tmp_default")

        prop = new(locate(8, 7, 1))
        prop.tag_val = "moved_prop"
        f["prop"] << prop
        f["prop"] >> restored_prop
        CHECK_EQ(istype(restored_prop, /obj/ser_prop), 1)
        CHECK_EQ(restored_prop.loc, null)
        CHECK_EQ(restored_prop.x, 0)
        CHECK_EQ(restored_prop.y, 0)
        CHECK_EQ(restored_prop.z, 0)
        CHECK_EQ(restored_prop.tag_val, "moved_prop")
    catch(var/e)
        err = e
    if(restored_prop)
        del restored_prop
    if(prop)
        del prop
    new /turf(locate(8, 7, 1))
    if(err)
        throw err

/proc/ser_savefile_icons_overlays()
    var/obj/ser_visual/v
    var/obj/ser_visual/rv
    var/obj/ser_visual/src_ov
    var/err
    try
        var/icon/base_ico = ser_make_icon(2, 2, "#112233", null)
        var/icon/ov1 = ser_make_icon(2, 2, "#ff0000", null)
        var/icon/ov2 = ser_make_icon(2, 2, null, "#00ff00")
        var/icon/un1 = ser_make_icon(2, 2, "#0000ff", null)
        var/icon/un2 = ser_make_icon(2, 2, null, "#ffff00")

        var/savefile/f = new
        f["direct_icon"] << base_ico
        var/got_ico
        f["direct_icon"] >> got_ico
        CHECK_EQ(isicon(got_ico), 1)
        var/icon/d_ico = icon(got_ico)
        CHECK_EQ(d_ico.Width(), 2)
        CHECK_EQ(d_ico.Height(), 2)
        CHECK_EQ(d_ico.GetPixel(1, 1), "#112233")
        CHECK_EQ(d_ico.GetPixel(2, 2), null)

        src_ov = new
        src_ov.icon = ov2
        src_ov.icon_state = "badge"
        src_ov.pixel_x = 4
        src_ov.layer = FLOAT_LAYER - 1

        v = new
        v.icon = base_ico
        v.overlays += ov1
        v.overlays += src_ov
        v.overlays += "text_ov"
        v.underlays += un1
        v.underlays += un2
        CHECK_EQ(v.overlays.len, 3)
        CHECK_EQ(v.underlays.len, 2)

        f["vis"] << v
        f["vis"] >> rv
        CHECK_EQ(istype(rv, /obj/ser_visual), 1)
        CHECK_EQ(isicon(rv.icon), 1)
        var/icon/rb = icon(rv.icon)
        CHECK_EQ(rb.GetPixel(1, 1), "#112233")

        CHECK_EQ(rv.overlays.len, 3)
        CHECK_EQ(rv.underlays.len, 2)
        CHECK_EQ(isicon(rv.overlays[1]:icon), 1)
        var/icon/rov1 = icon(rv.overlays[1]:icon)
        CHECK_EQ(rov1.GetPixel(1, 1), "#ff0000")
        CHECK_EQ(rov1.GetPixel(2, 2), null)
        CHECK_EQ(isicon(rv.overlays[2]:icon), 1)
        var/icon/rov2 = icon(rv.overlays[2]:icon)
        CHECK_EQ(rov2.GetPixel(2, 2), "#00ff00")
        CHECK_EQ(rv.overlays[2]:icon_state, "badge")
        CHECK_EQ(rv.overlays[2]:pixel_x, 4)
        CHECK_EQ(rv.overlays[2]:layer, FLOAT_LAYER - 1)
        CHECK_EQ(rv.overlays[3]:icon_state, "text_ov")

        var/icon/run1 = icon(rv.underlays[1]:icon)
        var/icon/run2 = icon(rv.underlays[2]:icon)
        CHECK_EQ(run1.GetPixel(1, 1), "#0000ff")
        CHECK_EQ(run2.GetPixel(2, 2), "#ffff00")
    catch(var/e)
        err = e
    if(rv)
        del rv
    if(v)
        del v
    if(src_ov)
        del src_ov
    if(err)
        throw err

#if DM_BUILD >= 1648
/proc/ser_lists_values_cut_edges()
    var/list/l_over = list("ok" = 1, "eq" = 10, "nan" = 1.#IND, "pinf" = 1.#INF, "ninf" = -1.#INF, "nullv" = null, "str" = "bad", "vec" = vector(1, 2))
    CHECK_EQ(values_cut_over(l_over, 10), 5)
    CHECK_EQ(l_over.len, 3)
    CHECK_EQ(l_over["ok"], 1)
    CHECK_EQ(l_over["eq"], 10)
    CHECK_EQ(l_over["ninf"], -1.#INF)
    CHECK_EQ(values_cut_over(l_over, 10, 1), 1)
    CHECK_EQ(l_over.len, 2)
    CHECK_EQ("eq" in l_over, 0)

    var/list/l_under = list("ok" = 1, "eq" = -10, "nan" = 1.#IND, "pinf" = 1.#INF, "ninf" = -1.#INF, "nullv" = null, "str" = "bad", "vec" = vector(1, 2))
    CHECK_EQ(values_cut_under(l_under, -10), 5)
    CHECK_EQ(l_under.len, 3)
    CHECK_EQ(l_under["ok"], 1)
    CHECK_EQ(l_under["eq"], -10)
    CHECK_EQ(l_under["pinf"], 1.#INF)
    CHECK_EQ(values_cut_under(l_under, -10, 1), 1)
    CHECK_EQ(l_under.len, 2)
    CHECK_EQ("eq" in l_under, 0)

    var/alist/a_over = alist("ok" = 1, "nan" = 1.#IND, "pinf" = 1.#INF, "ninf" = -1.#INF)
    CHECK_EQ(values_cut_over(a_over, 10), 2)
    CHECK_EQ(length(a_over), 2)
    CHECK_EQ(a_over["ok"], 1)
    CHECK_EQ(a_over["ninf"], -1.#INF)
    CHECK_EQ(values_cut_over(a_over, -1.#INF, 0), 1)
    CHECK_EQ(length(a_over), 1)
    CHECK_EQ(a_over["ninf"], -1.#INF)
    CHECK_EQ(values_cut_over(a_over, -1.#INF, 1), 1)
    CHECK_EQ(length(a_over), 0)

    var/alist/a_under = alist("ok" = 1, "nan" = 1.#IND, "pinf" = 1.#INF, "ninf" = -1.#INF)
    CHECK_EQ(values_cut_under(a_under, -10), 2)
    CHECK_EQ(length(a_under), 2)
    CHECK_EQ(a_under["ok"], 1)
    CHECK_EQ(a_under["pinf"], 1.#INF)
    CHECK_EQ(values_cut_under(a_under, 1.#INF, 0), 1)
    CHECK_EQ(length(a_under), 1)
    CHECK_EQ(a_under["pinf"], 1.#INF)
    CHECK_EQ(values_cut_under(a_under, 1.#INF, 1), 1)
    CHECK_EQ(length(a_under), 0)

    var/list/empty_l = list()
    CHECK_EQ(values_cut_over(empty_l, 0), 0)
    CHECK_EQ(values_cut_under(empty_l, 0), 0)
    CHECK_EQ(values_cut_over(null, 0), 0)
    CHECK_EQ(values_cut_under(null, 0), 0)
    CHECK_EQ(values_cut_over("not_a_list", 0), 0)
    CHECK_EQ(values_cut_under(123, 0), 0)

/proc/ser_lists_values_cut_plain()
    var/list/plain1 = list(1, 2, 3)
    CHECK_EQ(values_cut_over(plain1, 0), 0)
    CHECK_EQ(plain1.len, 3)
    var/list/plain2 = list("a", "b")
    CHECK_EQ(values_cut_under(plain2, 0), 0)
    CHECK_EQ(plain2.len, 2)
#endif

/proc/ser_lists_find_nested()
    var/list/sub = list(1, 2)
    var/list/same = list(1, 2)
    var/list/diff = list(1, 3)
    var/list/outer = list(diff, sub, diff)
    CHECK_EQ(outer.Find(sub), 2)
    CHECK_EQ(outer.Find(sub, 1, 2), 0)
    CHECK_EQ(outer.Find(sub, 2, 3), 2)
    CHECK_EQ(outer.Find(sub, 3), 0)
    CHECK_EQ(sub in outer, 1)
    CHECK_EQ(same in outer, 0)

    var/list/deep1 = list(list(1))
    var/list/deep2 = list(list(1))
    var/list/deep_outer = list(deep1)
    CHECK_EQ(deep_outer.Find(deep1), 1)
    CHECK_EQ(deep_outer.Find(deep2), 0)

    var/list/assoc1 = list("k" = 1)
    var/list/assoc2 = list("k" = 2)
    var/list/assoc_outer = list(assoc1)
    CHECK_EQ(assoc_outer.Find(assoc1), 1)
    CHECK_EQ(assoc_outer.Find(assoc2), 0)

    var/datum/ser_equiv/e1 = new
    var/datum/ser_equiv/e2 = new
    e1.code = 7
    e2.code = 7
    var/list/eq_list = list(e1)
    CHECK_EQ(e1 ~= e2, 1)
    CHECK_EQ(e1 == e2, 0)
    CHECK_EQ(e1 in eq_list, 1)
    CHECK_EQ(e2 in eq_list, 0)
    CHECK_EQ(eq_list.Find(e1), 1)

/proc/ser_lists_find_nested_equiv()
    var/list/sub = list(1, 2)
    var/list/same = list(1, 2)
    var/list/outer = list(sub)
    CHECK_EQ(same in outer, 0)
    CHECK_EQ(outer.Find(same), DM_BUILD >= 1674)

    var/datum/ser_equiv/e1 = new
    var/datum/ser_equiv/e2 = new
    e1.code = 7
    e2.code = 7
    var/list/eq_list = list(e1)
    CHECK_EQ(e2 in eq_list, 0)
    CHECK_EQ(eq_list.Find(e2), DM_BUILD >= 1689)
