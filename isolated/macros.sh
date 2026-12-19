awk 'BEGIN {
    print "    INIT(entries, list("
    for (i=0;i<1500;i++) printf "\"key_%05d\" = \"xxxxxxxxxxxxxxxxxxxxxxxxxxxxx\"%s\n", i, i<1499 ? "," : "))"
}' > large.dm
