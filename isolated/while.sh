source isolated/checks.sh
check_compiler
if [[ ${version#*.} -ge 1690 && ${version#*.} -lt 1693 ]]; then
    compile isolated/while.dme
    if ((status)); then
        if [[ $status != 255 ]] || ! grep -Eq 'while.dme:[0-9]+:error: continueinner: label must be associated with a loop' log ||
           ! grep -Fq '1 error,' log; then
            cat log
            exit 2
        fi
        echo "naptime  DM $version"
        select_case flow/labels/while 2993174 || finish_checks
        record XFAIL "compiler rejects continue"
        finish_checks
    fi
    [[ -s isolated/while.dmb ]] || { cat log; exit 2; }
    compiled=1
fi
