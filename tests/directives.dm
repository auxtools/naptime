/proc/register_directives()
    test("compiler/macro/expansion", /proc/check_compiler_macro_expansion)
    test("compiler/macro/branches", /proc/check_compiler_macro_branches)
    test("compiler/pragma/warnings", /proc/check_compiler_pragma_warnings)
    test("compiler/pragma/multiple", /proc/check_compiler_pragma_multiple)
#if DM_BUILD >= 1648
    test("compiler/pragma/compatibility", /proc/check_compiler_pragma_compatibility, 2864591)
#else
    unsupported("compiler/pragma/compatibility", "requires 516.1648", 2864591)
#endif
    test("compiler/comments", /proc/check_compiler_comments)

#define NT_PAIR(x, y) ((x) * 10 + (y))
#define NT_NUMBER 4
#define NT_LABEL(x) #x
#define NT_JOIN(x, y) x ## y
#define NT_LINE __LINE__

/datum/directive
    proc/read_type()
        return __TYPE__

/proc/check_compiler_macro_expansion()
    var/value = NT_PAIR(1 + 2, NT_NUMBER)
    CHECK_EQ(value, 34)
    CHECK_EQ(NT_LABEL(word), "word")
    CHECK_EQ(NT_JOIN(val, ue), value)
    var/line = NT_LINE
    CHECK_EQ(__LINE__, line + 1)
    CHECK_EQ(copytext(__FILE__, -13), "directives.dm")
    var/datum/directive/d = new
    CHECK_EQ(d.read_type(), /datum/directive)
    CHECK_EQ(istype(d, __IMPLIED_TYPE__), 1)

/proc/check_compiler_macro_branches()
    var/n = 0
#if NT_NUMBER == 3
    n = -1
#elif defined(NT_NUMBER)
    n = NT_NUMBER
#else
    n = -2
#endif
    CHECK_EQ(n, 4)
#undef NT_NUMBER
#ifndef NT_NUMBER
    n++
#endif
#ifdef __MAIN__
    n = -3
#endif
    CHECK_EQ(n, 5)
    CHECK_EQ(NT_MAIN, 1)
#undef NT_PAIR
#undef NT_LINE
#undef NT_JOIN
#undef NT_LABEL

/proc/check_compiler_pragma_warnings()
#pragma push
#pragma ignore new_name
    CHECK_EQ(lentext("é"), 2)
#pragma pop

/proc/check_compiler_pragma_multiple()
    var/n = 0
#include "repeat.dm"
#include "repeat.dm"
    CHECK_EQ(n, 2)

#if DM_BUILD >= 1648
/proc/check_compiler_pragma_compatibility()
    var/actual = world.byond_version
    CHECK_EQ(DM_VERSION, actual)
    CHECK_EQ(cos(90), 0)
#pragma push
#pragma compatibility 515
    CHECK_EQ(DM_VERSION, 515)
    var/branch_515 = 0
#if DM_VERSION == 515
    branch_515 = 1
#endif
    CHECK_EQ(branch_515, 1)
    CHECK_EQ(cos(90) != 0, 1)
#pragma compatibility 999
    CHECK_EQ(DM_VERSION, actual)
#pragma compatibility 515
    CHECK_EQ(DM_VERSION, 515)
#pragma compatibility 0
    CHECK_EQ(DM_VERSION, actual)
    CHECK_EQ(cos(90), 0)
#pragma compatibility 515
    CHECK_EQ(DM_VERSION, 515)
#pragma compatibility -1
    CHECK_EQ(DM_VERSION, actual)
#pragma compatibility 515
    CHECK_EQ(DM_VERSION, 515)
#pragma push
#pragma compatibility 0
    CHECK_EQ(DM_VERSION, actual)
#pragma pop
    CHECK_EQ(DM_VERSION, 515)
#pragma pop
    CHECK_EQ(DM_VERSION, actual)
    CHECK_EQ(cos(90), 0)
    var/branch_restored = 0
#if DM_VERSION == 516
    branch_restored = 1
#endif
    CHECK_EQ(branch_restored, actual == 516)
#endif

/proc/check_compiler_comments()
    var/value = 2 /* + 4 */ * 3
    CHECK_EQ(value, 6)
    CHECK_EQ("a//b", "a/" + "/b")
