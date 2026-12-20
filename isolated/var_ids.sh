awk 'BEGIN {
    for (i=0; i<65200; i++) {
        if (i%50==0) print "/datum/filler" i
        print "    var/field" i
    }
    for (i=0; i<500; i++) {
        print "/proc/read_local" i "()"
        print "    var/value" i " = " i+1
        print "    . = -1"
        print "    return value" i
    }
    for (i=0; i<500; i++) {
        print "/proc/read_uninit" i "()"
        print "    var/value" i
        print "    . = -1"
        print "    return value" i
    }
    print "/proc/check_var_ids()"
    print "    var/bad = 0"
    for (i=0; i<500; i++) print "    if(read_local" i "() != " i+1 ") bad++"
    print "    return bad"
    print "/proc/check_var_ids_uninit()"
    print "    var/bad = 0"
    for (i=0; i<500; i++) print "    if(!isnull(read_uninit" i "())) bad++"
    print "    return bad"
}' > var_ids.dm
