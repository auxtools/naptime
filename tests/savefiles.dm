/proc/register_savefiles()
    test("savefile/directory", /proc/test_savefile_directory, 2986172)
    test("savefile/default", /proc/test_savefile_default, 2983319)
#if DM_BUILD >= 1648
    test("savefile/alist/type", /proc/test_savefile_alist_type, 2968195)
    test("savefile/alist/numeric", /proc/test_savefile_alist_numeric, 2968195)
    test("savefile/alist/legacy", /proc/test_savefile_alist_legacy, 2968195)
#else
    unsupported("savefile/alist/type", "requires 516", 2968195)
    unsupported("savefile/alist/numeric", "requires 516", 2968195)
    unsupported("savefile/alist/legacy", "requires 516", 2968195)
#endif
    test("savefile/buffer", /proc/check_savefile_buffer)
    test("savefile/export", /proc/check_savefile_export)
    test("savefile/hooks", /proc/check_savefile_hooks)

/datum/stored
    var/changed = "old"
    var/unchanged = "default"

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
