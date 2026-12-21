passed=0 failed=0 errors=0 skipped=0 unsupported=0 unavailable=0 known=0 unexpected=0 listed=0
select_case() {
    id=$1
    local report=${2:-}
    if [[ -n $filter && $id != "$filter" && ($params == *exact=1* || $id != "$filter/"*) ]]; then return 1; fi
    if [[ $params == *list=1* ]]; then
        local line=$id number
        for number in $report; do
            line+="  https://www.byond.com/forum/post/$number"
        done
        echo "$line"
        listed=$((listed+1))
        return 1
    fi
}
record() {
    case $1 in
        PASS) passed=$((passed+1)) ;;
        FAIL) failed=$((failed+1)) ;;
        ERROR) errors=$((errors+1)) ;;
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
    elif ((passed + failed + errors + skipped + unsupported + unavailable + known + unexpected)); then
        echo "$passed passed  $failed failed  $errors errors  $known known  $unexpected unexpected passes  $skipped skipped  $unsupported unsupported  $unavailable unavailable"
        if ((errors)); then result=ERROR code=2
        elif ((failed)); then result=FAIL code=1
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
    timeout -k 2 "${COMPILE_TIMEOUT:-30}" "${compiler[@]}" "$@" > log 2>&1 || status=$?
    if [[ $platform == windows ]]; then
        sed -i 's/\r$//' log
        local target=${!#}
        if [[ ( $target == *.dme || $target == *.mdme ) && ( $status == 0 || $status == 1 || ( ${#launcher[@]} == 0 && $status == 127 ) ) ]] &&
           grep -aEq ':[0-9]+:error( \([a-z_]+\))?:' log && grep -aFq ".dmb - " log; then
            status=255
        fi
    fi
}

check_compiler_log_lines() {
    local logfile=$1 fixture=$2 allow_lock_rsc=${3:-} allow_map_fail=${4:-0}
    local escaped=${fixture//./\\.}
    local lock_branch=
    if [[ -n $allow_lock_rsc ]]; then
        local escaped_rsc=${allow_lock_rsc//./\\.}
        lock_branch="|BUG: The file (.*[/\\\\])?${escaped_rsc} is locked up!"
    fi
    local allowed_re="^([[:space:]]*|DM compiler version [0-9]+(\\.[0-9]+)+|loading ([A-Za-z]:)?[^:]*\\.(dme|mdme|dm|dmm|dmf|dms|rsc)|saving ${escaped}\\.dmb|Total time: [0-9]+:[0-9]{2}(:[0-9]{2})?|${escaped}\\.dmb - [0-9]+ errors?, [0-9]+ warnings? \\([^()]*[0-9]:[0-9][^()]*\\)|(.+:[0-9]+:)?(error|warning)( \\([^)]*\\))?:.*|.+:[0-9]+: beginning of comment|.*: cannot find file|.*unable to open .*${lock_branch})\$"
    if (( allow_map_fail )); then
        local stripped
        stripped=$(LC_ALL=C awk -v summary_prefix="${fixture}.dmb - " '
            index($0, "Failed to load map file ") == 1 { in_fail = 1; next }
            in_fail && index($0, summary_prefix) == 1 { in_fail = 0 }
            in_fail { next }
            { print }
            END { if (in_fail) exit 1 }
        ' "$logfile") || return 1
        ! printf '%s\n' "$stripped" | LC_ALL=C grep -aEvq "$allowed_re"
    else
        ! LC_ALL=C grep -aEvq "$allowed_re" "$logfile"
    fi
}

match_diagnostics_file() {
    local logfile=$1 fixture=$2 summary=$3
    shift 3
    ! grep -aEq '^(BUG:|runtime error:)' "$logfile" || return 1
    check_compiler_log_lines "$logfile" "$fixture" || return 1
    local escaped=${fixture//./\\.}
    local summary_count exact_summary actual_diags expected_diags
    summary_count=$(grep -aEc '(\.dmb - |[0-9]+ errors?, [0-9]+ warnings?)' "$logfile" || true)
    [[ $summary_count == 1 ]] || return 1
    exact_summary=$(grep -aEc "^${escaped}\.dmb - ${summary} \([^()]*[0-9]:[0-9][^()]*\)$" "$logfile" || true)
    [[ $exact_summary == 1 ]] || return 1
    actual_diags=$(LC_ALL=C grep -aE '^(.+:[0-9]+:)?(error|warning)( \([^)]*\))?:|: cannot find file$|unable to open ' "$logfile" | LC_ALL=C sort || true)
    if (($#)); then
        expected_diags=$(printf '%s\n' "$@" | LC_ALL=C sort)
    else
        expected_diags=
    fi
    [[ $actual_diags == "$expected_diags" ]]
}

match_diagnostics() {
    match_diagnostics_file log "$@"
}

match_diagnostics_mapfail_file() {
    local logfile=$1 fixture=$2 summary=$3
    shift 3
    ! grep -aEq '^(BUG:|runtime error:)' "$logfile" || return 1
    check_compiler_log_lines "$logfile" "$fixture" "" 1 || return 1
    local escaped=${fixture//./\\.}
    local summary_count exact_summary actual_diags expected_diags
    summary_count=$(grep -aEc '(\.dmb - |[0-9]+ errors?, [0-9]+ warnings?)' "$logfile" || true)
    [[ $summary_count == 1 ]] || return 1
    exact_summary=$(grep -aEc "^${escaped}\.dmb - ${summary} \([^()]*[0-9]:[0-9][^()]*\)$" "$logfile" || true)
    [[ $exact_summary == 1 ]] || return 1
    actual_diags=$(LC_ALL=C grep -aE '^(.+:[0-9]+:)?(error|warning)( \([^)]*\))?:|: cannot find file$|unable to open ' "$logfile" | LC_ALL=C sort || true)
    if (($#)); then
        expected_diags=$(printf '%s\n' "$@" | LC_ALL=C sort)
    else
        expected_diags=
    fi
    [[ $actual_diags == "$expected_diags" ]]
}

match_diagnostics_re_file() {
    local logfile=$1 fixture=$2 summary=$3
    shift 3
    ! grep -aEq '^(BUG:|runtime error:)' "$logfile" || return 1
    check_compiler_log_lines "$logfile" "$fixture" || return 1
    local escaped=${fixture//./\\.}
    local summary_count exact_summary
    summary_count=$(grep -aEc '(\.dmb - |[0-9]+ errors?, [0-9]+ warnings?)' "$logfile" || true)
    [[ $summary_count == 1 ]] || return 1
    exact_summary=$(grep -aEc "^${escaped}\.dmb - ${summary} \([^()]*[0-9]:[0-9][^()]*\)$" "$logfile" || true)
    [[ $exact_summary == 1 ]] || return 1
    local -a actual_diags=()
    mapfile -t actual_diags < <(LC_ALL=C grep -aE '^(.+:[0-9]+:)?(error|warning)( \([^)]*\))?:|: cannot find file$|unable to open ' "$logfile" || true)
    [[ ${#actual_diags[@]} == $# ]] || return 1
    if (( $# == 1 )); then
        [[ ${actual_diags[0]} =~ $1 ]]
    elif (( $# == 2 )); then
        { [[ ${actual_diags[0]} =~ $1 ]] && [[ ${actual_diags[1]} =~ $2 ]]; } ||
        { [[ ${actual_diags[0]} =~ $2 ]] && [[ ${actual_diags[1]} =~ $1 ]]; }
    else
        return 1
    fi
}

match_diagnostics_re() {
    match_diagnostics_re_file log "$@"
}

match_diagnostics_ordered_file() {
    local logfile=$1 fixture=$2 summary=$3
    shift 3
    ! grep -aEq '^(BUG:|runtime error:)' "$logfile" || return 1
    check_compiler_log_lines "$logfile" "$fixture" || return 1
    local escaped=${fixture//./\\.}
    local summary_count exact_summary actual_diags expected_diags
    summary_count=$(grep -aEc '(\.dmb - |[0-9]+ errors?, [0-9]+ warnings?)' "$logfile" || true)
    [[ $summary_count == 1 ]] || return 1
    exact_summary=$(grep -aEc "^${escaped}\.dmb - ${summary} \([^()]*[0-9]:[0-9][^()]*\)$" "$logfile" || true)
    [[ $exact_summary == 1 ]] || return 1
    actual_diags=$(LC_ALL=C grep -aE '^(.+:[0-9]+:)?(error|warning)( \([^)]*\))?:|: cannot find file$|unable to open ' "$logfile" || true)
    if (($#)); then
        expected_diags=$(printf '%s\n' "$@")
    else
        expected_diags=
    fi
    [[ $actual_diags == "$expected_diags" ]]
}

match_diagnostics_ordered() {
    match_diagnostics_ordered_file log "$@"
}

match_diagnostics_locked_file() {
    local logfile=$1 fixture=$2 summary=$3 rsc_name=$4
    shift 4
    local escaped_rsc=${rsc_name//./\\.}
    local bug_count lock_count
    bug_count=$(grep -aEc '^(BUG:|runtime error:)' "$logfile" || true)
    lock_count=$(grep -aEc "^BUG: The file (.*[/\\\\])?${escaped_rsc} is locked up!$" "$logfile" || true)
    [[ $bug_count == 1 && $lock_count == 1 ]] || return 1
    check_compiler_log_lines "$logfile" "$fixture" "$rsc_name" || return 1
    local escaped=${fixture//./\\.}
    local summary_count exact_summary actual_diags expected_diags
    summary_count=$(grep -aEc '(\.dmb - |[0-9]+ errors?, [0-9]+ warnings?)' "$logfile" || true)
    [[ $summary_count == 1 ]] || return 1
    exact_summary=$(grep -aEc "^${escaped}\.dmb - ${summary} \([^()]*[0-9]:[0-9][^()]*\)$" "$logfile" || true)
    [[ $exact_summary == 1 ]] || return 1
    actual_diags=$(LC_ALL=C grep -aE '^(.+:[0-9]+:)?(error|warning)( \([^)]*\))?:|: cannot find file$|unable to open ' "$logfile" | LC_ALL=C sort || true)
    if (($#)); then
        expected_diags=$(printf '%s\n' "$@" | LC_ALL=C sort)
    else
        expected_diags=
    fi
    [[ $actual_diags == "$expected_diags" ]]
}

match_diagnostics_locked_re_file() {
    local logfile=$1 fixture=$2 summary=$3 rsc_name=$4
    shift 4
    local escaped_rsc=${rsc_name//./\\.}
    local bug_count lock_count
    bug_count=$(grep -aEc '^(BUG:|runtime error:)' "$logfile" || true)
    lock_count=$(grep -aEc "^BUG: The file (.*[/\\\\])?${escaped_rsc} is locked up!$" "$logfile" || true)
    [[ $bug_count == 1 && $lock_count == 1 ]] || return 1
    check_compiler_log_lines "$logfile" "$fixture" "$rsc_name" || return 1
    local escaped=${fixture//./\\.}
    local summary_count exact_summary
    summary_count=$(grep -aEc '(\.dmb - |[0-9]+ errors?, [0-9]+ warnings?)' "$logfile" || true)
    [[ $summary_count == 1 ]] || return 1
    exact_summary=$(grep -aEc "^${escaped}\.dmb - ${summary} \([^()]*[0-9]:[0-9][^()]*\)$" "$logfile" || true)
    [[ $exact_summary == 1 ]] || return 1
    local -a actual_diags=()
    mapfile -t actual_diags < <(LC_ALL=C grep -aE '^(.+:[0-9]+:)?(error|warning)( \([^)]*\))?:|: cannot find file$|unable to open ' "$logfile" || true)
    [[ ${#actual_diags[@]} == $# ]] || return 1
    if (( $# == 1 )); then
        [[ ${actual_diags[0]} =~ $1 ]]
    elif (( $# == 2 )); then
        { [[ ${actual_diags[0]} =~ $1 ]] && [[ ${actual_diags[1]} =~ $2 ]]; } ||
        { [[ ${actual_diags[0]} =~ $2 ]] && [[ ${actual_diags[1]} =~ $1 ]]; }
    else
        return 1
    fi
}

check_single_line_file() {
    local file=$1 expected=$2
    [[ -f $file ]] || return 1
    local raw_bytes stripped_bytes nl_count
    raw_bytes=$(wc -c < "$file")
    stripped_bytes=$(tr -d '\0' < "$file" | wc -c)
    [[ $raw_bytes == "$stripped_bytes" ]] || return 1
    nl_count=$(tr -cd '\n' < "$file" | wc -c)
    if (( nl_count > 1 )); then return 1; fi
    if (( nl_count == 1 )); then
        [[ $(tail -c 1 "$file" | wc -l) == 1 ]] || return 1
    fi
    local line=
    IFS= read -r line < "$file" || true
    line=${line%$'\r'}
    [[ $line == "$expected" ]]
}

merge_naptime_logs() {
    local base_log=$1 dmb_dir=$2 out_file=$3
    local dir_log="$dmb_dir/naptime.log"
    local merged="${out_file}.raw"
    cp "$base_log" "$merged"
    if [[ -s naptime.log ]]; then
        printf '\n' >> "$merged"
        cat naptime.log >> "$merged"
    fi
    if [[ -s $dir_log ]] && { [[ ! -e naptime.log ]] || [[ ! naptime.log -ef $dir_log ]]; }; then
        printf '\n' >> "$merged"
        cat "$dir_log" >> "$merged"
    fi
    tr -d '\r' < "$merged" | sed -E '/^The BYOND hub reports that port [0-9]+ is not reachable\.$/d' > "$out_file"
    rm -f "$merged"
}

run_project_daemon() {
    local dmb=$1
    local seconds=${2:-30}
    dd_status=0
    local dmb_dir
    dmb_dir=$(dirname "$dmb")
    rm -f dd.log dd.out dd.out.raw naptime.log "$dmb_dir/naptime.log"
    timeout -k 2 "$seconds" "${daemon[@]}" "$dmb" -close -invisible -quiet -safe -ip 127.0.0.1 > dd.log 2>&1 || dd_status=$?
    merge_naptime_logs dd.log "$dmb_dir" dd.out
}

check_daemon_marker() {
    local prefix=$1
    dd_err=
    dd_marker=
    if (( dd_status == 124 || dd_status >= 128 )); then
        dd_err="daemon timed out or exited abnormally (status $dd_status)"
        return 2
    fi
    if (( dd_status != 0 )); then
        dd_err="daemon exited $dd_status"
        return 2
    fi
    if grep -aEq '^(BUG:|runtime error:)' dd.out; then
        dd_err=$(grep -am1 -E '^(BUG:|runtime error:)' dd.out)
        return 1
    fi
    local count
    count=$(grep -aEc "$prefix" dd.out || true)
    if [[ $count != 1 ]]; then
        dd_err="expected 1 line matching '$prefix', found $count"
        return 1
    fi
    dd_marker=$(grep -am1 -E "$prefix" dd.out)
    return 0
}

check_compiler() {
    timeout -k 2 30 "${compiler[@]}" isolated/diagnostics/control.dme > control.log 2>&1 || { cat control.log; exit 2; }
    version=$(sed -n 's/^DM compiler version \([0-9.]*\).*/\1/p' control.log)
    if [[ ! -s isolated/diagnostics/control.dmb || -z $version || (-n $build && $version != "$build") ]]; then
        cat control.log
        exit 2
    fi
}
