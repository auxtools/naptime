passed=0 failed=0 skipped=0 unsupported=0 unavailable=0 known=0 unexpected=0 listed=0
select_case() {
    id=$1
    local report=${2:-}
    if [[ -n $filter && $id != "$filter" && ($params == *exact=1* || $id != "$filter/"*) ]]; then return 1; fi
    if [[ $params == *list=1* ]]; then
        echo "$id${report:+  https://www.byond.com/forum/post/$report}"
        listed=$((listed+1))
        return 1
    fi
}
record() {
    case $1 in
        PASS) passed=$((passed+1)) ;;
        FAIL) failed=$((failed+1)) ;;
        SKIP) skipped=$((skipped+1)) ;;
        UNSUPPORTED) unsupported=$((unsupported+1)) ;;
        UNAVAILABLE) unavailable=$((unavailable+1)) ;;
        XFAIL) known=$((known+1)) ;;
        XPASS) unexpected=$((unexpected+1)) ;;
        *) exit 2 ;;
    esac
    if [[ $params == *verbose=1* || $1 != PASS && $1 != XFAIL ]]; then
        echo "$1 $id${2:+  $2}"
    fi
}
finish_checks() {
    local result=PASS code=0
    if ((listed)); then
        echo "$listed cases"
    elif ((passed + failed + skipped + unsupported + unavailable + known + unexpected)); then
        echo "$passed passed  $failed failed  0 errors  $known known  $unexpected unexpected passes  $skipped skipped  $unsupported unsupported  $unavailable unavailable"
        if ((failed)); then result=FAIL code=1
        elif ((unexpected || skipped || passed + known == 0)); then result=NEUTRAL code=3; fi
    else
        echo "ERROR no cases"
        exit 2
    fi
    echo "RESULT $result"
    echo DONE
    exit "$code"
}

compile() {
    status=0
    timeout -k 2 30 "${compiler[@]}" "$@" > log 2>&1 || status=$?
    if [[ $platform == windows ]]; then
        sed -i 's/\r$//' log
        if [[ $1 == *.dme && ( $status == 0 || $status == 1 || ( ${#launcher[@]} == 0 && $status == 127 ) ) ]] &&
           grep -aEq ':[0-9]+:error( \([a-z_]+\))?:' log && grep -aFq ".dmb - " log; then
            status=255
        fi
    fi
}

check_compiler() {
    timeout -k 2 30 "${compiler[@]}" isolated/diagnostics/control.dme > control.log 2>&1 || { cat control.log; exit 2; }
    version=$(sed -n 's/^DM compiler version \([0-9.]*\).*/\1/p' control.log)
    if [[ ! -s isolated/diagnostics/control.dmb || -z $version || (-n $build && $version != "$build") ]]; then
        cat control.log
        exit 2
    fi
}
