awk 'BEGIN {
    print "\"a\" = (/obj/mc_65536_item{testvar = \"mapped\"},/turf,/area)"
    print ""
    print "(1,1,1) = {\""
    row = ""
    for (x=0; x<257; x++) row = row "a"
    for (y=0; y<256; y++) print row
    print "\"}"
}' > map_c_65536_new.dmm
