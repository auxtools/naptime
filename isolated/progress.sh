source isolated/checks.sh
select_case compiler/progress/maps 2964474 || finish_checks
if [[ $platform != linux ]] || before_build 1656; then
    check_compiler
    echo "naptime  DM $version"
    if (( ${version#*.} < 1656 )); then
        record UNSUPPORTED "requires 516.1656"
    else
        record UNAVAILABLE "requires Linux"
    fi
    finish_checks
fi
awk 'BEGIN {
    for (i=0;i<256;i++) row=row "a"
    for (z=1;z<=24;z++) {
        file="map" z ".dmm"
        print "#include \"" file "\""
        print "\"a\" = (/turf,/area)" > file
        print "(1,1," z ") = {\"" > file
        for (y=1;y<=256;y++) print row > file
        print "\"}" > file
        close(file)
    }
}' > progress.dme
export NAPTIME_DM="${compiler[0]}"
timeout -k 2 60 script -qec 'exec "$NAPTIME_DM" -verbose progress.dme' /dev/null > log 2>&1 || { tail -c 500 log; exit 2; }
version=$(sed -n 's/^DM compiler version \([0-9.]*\).*/\1/p' log)
if [[ ! -f progress.dmb || -z $version || (-n $build && $build != "$version") ]]; then
    tail -c 500 log
    exit 2
fi
echo "naptime  DM $version"
if (( ${version#*.} < 1656 )); then
    record UNSUPPORTED "requires 516.1656"
elif grep -aqE ' [1-9][0-9]?/24' log; then
    if [[ $version == 516.1656 ]]; then record XPASS; else record PASS; fi
elif [[ $version == 516.1656 ]] && grep -aq ' 0/24' log; then
    record XFAIL "Map progress stayed at 0/24"
else
    record FAIL "no map progress"
fi
finish_checks
