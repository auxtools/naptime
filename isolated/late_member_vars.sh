awk 'BEGIN {
    for (i=0; i<65200; i++) {
        if (i%50==0) print "/datum/filler" i
        print "    var/field" i
    }
    print "/datum/late_member_holder"
    for (i=0; i<400; i++) print "    var/late_member" i " = " i
    print "/proc/check_late_members()"
    print "    var/datum/late_member_holder/h = new"
    print "    var/local_sentinel = 777"
    print "    . = -42"
    print "    h.late_member0 = 1001"
    print "    h.late_member399 = 1399"
    print "    var/bad = 0"
    print "    if(h.late_member0 != 1001) bad++"
    print "    if(h.late_member399 != 1399) bad++"
    print "    if(h.vars[\"late_member0\"] != 1001) bad++"
    print "    if(h.vars[\"late_member399\"] != 1399) bad++"
    print "    if(h.late_member1 != 1) bad++"
    print "    if(h.vars[\"late_member1\"] != 1) bad++"
    print "    if(local_sentinel != 777) bad++"
    print "    if(. != -42) bad++"
    print "    return bad"
}' > late_member_vars.dm
