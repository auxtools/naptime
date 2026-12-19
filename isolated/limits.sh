awk 'BEGIN {
    for (i=0; i<=65536; i++) print "/datum/prototype/group" int(i/32768) "/item" i
}' > types.dm

awk 'BEGIN {
    for (i=0; i<65200; i++) {
        if (i%400==0) print "/datum/filler" i
        print "    var/list/value" i " = list(" i ")"
    }
    print "/datum/base"
    for (i=0; i<300; i++) print "    var/list/v" i " = list(" i ")"
    print "/datum/base/child"
    for (i=0; i<300; i++) print "    v" i " = null"
    print "/proc/check_locals()"
    for (i=0; i<512; i++) {
        print "    var/local" i " = " i
        print "    CHECK_EQ(local" i ", " i ")"
    }
}' > variables.dm

awk 'BEGIN {
    for (i=0; i<512; i++) {
        print "/proc/read_static" i "()"
        print "    var/static/list/value" i " = list(" i ")"
        print "    return value" i "[1]"
    }
    print "/proc/check_statics()"
    for (i=0; i<512; i++) print "    CHECK_EQ(read_static" i "(), " i ")"
}' > statics.dm
