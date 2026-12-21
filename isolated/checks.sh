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

_collect_fixture_loads() {
    local base_dir=$1 fixture=$2
    local root_file="$base_dir/${fixture}.dme"
    if [[ $fixture == *.mdme ]]; then root_file="$base_dir/$fixture"; fi
    local -a queue=("$root_file")
    local -A seen=()
    local cur cur_dir inc bname
    local out="|"
    while (( ${#queue[@]} )); do
        cur=${queue[0]}
        queue=("${queue[@]:1}")
        bname=${cur##*/}
        bname=${bname##*\\}
        if [[ -n ${seen[$bname]:-} ]]; then continue; fi
        seen[$bname]=1
        out+="${bname}|"
        [[ -f $cur ]] || continue
        cur_dir=$(dirname "$cur")
        while IFS= read -r inc; do
            inc=${inc%$'\r'}
            inc=${inc//\\//}
            queue+=("$cur_dir/$inc")
        done < <(LC_ALL=C sed -nE 's/^[[:space:]]*#[[:space:]]*include[[:space:]]+"([^"]+)"[[:space:]]*$/\1/p' "$cur")
    done
    printf '%s' "$out"
}

file_has_no_nul() {
    local file=$1
    [[ -f $file ]] || return 1
    local raw_bytes stripped_bytes
    raw_bytes=$(LC_ALL=C wc -c < "$file")
    stripped_bytes=$(LC_ALL=C tr -d '\0' < "$file" | LC_ALL=C wc -c)
    [[ $raw_bytes == "$stripped_bytes" ]]
}

diagnostics_are_distinct() {
    local logfile=${1:-log}
    file_has_no_nul "$logfile" || return 1
    local total unique
    total=$(LC_ALL=C grep -aEc '^(.+:[0-9]+:)?(error|warning)( \([^)]*\))?:|: cannot find file$|unable to open ' "$logfile" || true)
    unique=$(LC_ALL=C grep -aE '^(.+:[0-9]+:)?(error|warning)( \([^)]*\))?:|: cannot find file$|unable to open ' "$logfile" | LC_ALL=C sort -u | LC_ALL=C wc -l || true)
    [[ $total == "$unique" ]]
}

check_compiler_log_lines() {
    local logfile=$1 fixture=$2 allow_save=${3:-0} allow_lock_rsc=${4:-} allow_map_fail=${5:-0}
    file_has_no_nul "$logfile" || return 1
    local base_dir loads_list
    base_dir=$(dirname "$logfile")
    loads_list=$(_collect_fixture_loads "$base_dir" "$fixture")
    LC_ALL=C awk \
        -v fixture="$fixture" \
        -v want_ver="${version:-}" \
        -v allow_save="$allow_save" \
        -v allow_lock_rsc="$allow_lock_rsc" \
        -v allow_map_fail="$allow_map_fail" \
        -v allow_comment_line="${ALLOW_COMMENT_NOTE:-}" \
        -v loads_list="$loads_list" \
        '
        function is_compiler_notice(s) {
            if (index(s, "does not exist") > 0) return 1
            if (index(s, "Suppressing further errors") > 0) return 1
            if (index(s, "cannot open") > 0) return 1
            if (s ~ /^DM compiler version /) return 1
            if (s ~ /^loading /) return 1
            if (s ~ /^saving /) return 1
            if (s ~ /^Total time: /) return 1
            if (s ~ /^(BUG:|runtime error:)/) return 1
            if (s ~ /^(.+:[0-9]+:)?(error|warning)( \([^)]*\))?:/) return 1
            if (s ~ /^.+:[0-9]+:[ \t]*beginning of comment$/) return 1
            if (s ~ /: (cannot find file|invalid file)$/) return 1
            if (index(s, "unable to open ") > 0) return 1
            return 0
        }
        function basename_of(p, b) {
            b = p
            sub(/^.*[/\\]/, "", b)
            return b
        }
        BEGIN {
            summary_prefix = fixture ".dmb - "
            save_line = "saving " fixture ".dmb"
            banners = 0; saves = 0; times = 0; comments = 0; map_fails = 0; in_fail = 0
        }
        {
            sub(/\r$/, "")
            if (in_fail) {
                if (is_compiler_notice($0) || index($0, summary_prefix) == 1) exit 1
                if (substr($0, length($0), 1) == ".") in_fail = 0
                next
            }
            if ($0 ~ /^[ \t]*$/) next
            if ($0 ~ /^DM compiler version [0-9]+(\.[0-9]+)+$/) {
                banners++
                if (banners > 1) exit 1
                if (want_ver != "" && $0 != "DM compiler version " want_ver) exit 1
                next
            }
            if (index($0, "loading ") == 1) {
                p = substr($0, 9)
                p2 = p
                sub(/^[A-Za-z]:/, "", p2)
                if (index(p2, ":") > 0) exit 1
                b = basename_of(p2)
                if (b == "" || index(loads_list, "|" b "|") == 0) exit 1
                next
            }
            if (index($0, "saving ") == 1) {
                if (!allow_save || $0 != save_line) exit 1
                saves++
                if (saves > 1) exit 1
                next
            }
            if ($0 ~ /^Total time: [0-9]+:[0-9]{2}(:[0-9]{2})?$/) {
                times++
                if (times > 1) exit 1
                next
            }
            if (index($0, summary_prefix) == 1) {
                rest = substr($0, length(summary_prefix) + 1)
                if (rest ~ /^[0-9]+ errors?, [0-9]+ warnings? \([^()]*[0-9]:[0-9][^()]*\)$/) next
                exit 1
            }
            if ($0 ~ /^(.+:[0-9]+:)?(error|warning)( \([^)]*\))?:/ || $0 ~ /: cannot find file$/ || index($0, "unable to open ") > 0) next
            if (allow_lock_rsc != "" && index($0, "BUG: The file ") == 1 && length($0) > 28 && substr($0, length($0) - 13) == " is locked up!") {
                p = substr($0, 15, length($0) - 28)
                if (basename_of(p) == allow_lock_rsc) next
                exit 1
            }
            if (allow_comment_line != "") {
                suffix = ":" allow_comment_line ": beginning of comment"
                if (length($0) > length(suffix) && substr($0, length($0) - length(suffix) + 1) == suffix) {
                    p = substr($0, 1, length($0) - length(suffix))
                    if (basename_of(p) == fixture ".dme") {
                        comments++
                        if (comments > 1) exit 1
                        next
                    }
                }
            }
            if (allow_map_fail && index($0, "Failed to load map file ") == 1) {
                map_fails++
                if (map_fails > 1) exit 1
                rest = substr($0, 25)
                if (is_compiler_notice(rest)) exit 1
                if (substr($0, length($0), 1) != ".") in_fail = 1
                next
            }
            exit 1
        }
        END { if (in_fail) exit 1 }
        ' "$logfile"
}

_summary_allows_save() {
    local logfile=$1 fixture=$2 summary=$3
    if [[ ${ALLOW_DMB_SAVE:-0} == 1 && -s "$(dirname "$logfile")/${fixture}.dmb" ]]; then
        echo 1
    elif [[ $summary == '0 errors,'* && -s "$(dirname "$logfile")/${fixture}.dmb" ]]; then
        echo 1
    else
        echo 0
    fi
}

match_diagnostics_file() {
    local logfile=$1 fixture=$2 summary=$3
    shift 3
    file_has_no_nul "$logfile" || return 1
    ! grep -aEq '^(BUG:|runtime error:)' "$logfile" || return 1
    local allow_save
    allow_save=$(_summary_allows_save "$logfile" "$fixture" "$summary")
    check_compiler_log_lines "$logfile" "$fixture" "$allow_save" || return 1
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
    file_has_no_nul "$logfile" || return 1
    ! grep -aEq '^(BUG:|runtime error:)' "$logfile" || return 1
    local allow_save
    allow_save=$(_summary_allows_save "$logfile" "$fixture" "$summary")
    check_compiler_log_lines "$logfile" "$fixture" "$allow_save" "" 1 || return 1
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
    file_has_no_nul "$logfile" || return 1
    ! grep -aEq '^(BUG:|runtime error:)' "$logfile" || return 1
    local allow_save
    allow_save=$(_summary_allows_save "$logfile" "$fixture" "$summary")
    check_compiler_log_lines "$logfile" "$fixture" "$allow_save" || return 1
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
    elif (( $# == 3 || $# == 4 )); then
        local -a used=()
        local n=$# i matched p
        for ((i = 0; i < n; i++)); do used+=(0); done
        for p in "$@"; do
            matched=0
            for ((i = 0; i < n; i++)); do
                if (( ! used[i] )) && [[ ${actual_diags[i]} =~ $p ]]; then
                    used[i]=1
                    matched=1
                    break
                fi
            done
            (( matched )) || return 1
        done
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
    file_has_no_nul "$logfile" || return 1
    ! grep -aEq '^(BUG:|runtime error:)' "$logfile" || return 1
    local allow_save
    allow_save=$(_summary_allows_save "$logfile" "$fixture" "$summary")
    check_compiler_log_lines "$logfile" "$fixture" "$allow_save" || return 1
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
    file_has_no_nul "$logfile" || return 1
    local escaped_rsc=${rsc_name//./\\.}
    local bug_count lock_count
    bug_count=$(grep -aEc '^(BUG:|runtime error:)' "$logfile" || true)
    lock_count=$(grep -aEc "^BUG: The file (.*[/\\\\])?${escaped_rsc} is locked up!$" "$logfile" || true)
    [[ $bug_count == 1 && $lock_count == 1 ]] || return 1
    local allow_save
    allow_save=$(_summary_allows_save "$logfile" "$fixture" "$summary")
    check_compiler_log_lines "$logfile" "$fixture" "$allow_save" "$rsc_name" || return 1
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
    file_has_no_nul "$logfile" || return 1
    local escaped_rsc=${rsc_name//./\\.}
    local bug_count lock_count
    bug_count=$(grep -aEc '^(BUG:|runtime error:)' "$logfile" || true)
    lock_count=$(grep -aEc "^BUG: The file (.*[/\\\\])?${escaped_rsc} is locked up!$" "$logfile" || true)
    [[ $bug_count == 1 && $lock_count == 1 ]] || return 1
    local allow_save
    allow_save=$(_summary_allows_save "$logfile" "$fixture" "$summary")
    check_compiler_log_lines "$logfile" "$fixture" "$allow_save" "$rsc_name" || return 1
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

read_single_line_file() {
    local file=$1
    single_line_value=
    file_has_no_nul "$file" || return 1
    local nl_count cr_count
    nl_count=$(LC_ALL=C tr -cd '\n' < "$file" | LC_ALL=C wc -c)
    cr_count=$(LC_ALL=C tr -cd '\r' < "$file" | LC_ALL=C wc -c)
    if (( nl_count > 1 || cr_count > 1 || (cr_count == 1 && nl_count == 0) )); then return 1; fi
    if (( nl_count == 1 )); then
        [[ $(tail -c 1 "$file" | LC_ALL=C wc -l) == 1 ]] || return 1
    fi
    local line=
    IFS= read -r line < "$file" || true
    if (( cr_count == 1 )); then
        [[ $line == *$'\r' ]] || return 1
        line=${line%$'\r'}
    fi
    single_line_value=$line
}

check_single_line_file() {
    local file=$1 expected=$2
    read_single_line_file "$file" || return 1
    [[ $single_line_value == "$expected" ]]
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
        dd_err=$(LC_ALL=C tr -d '\0' < dd.out | grep -am1 -E '^(BUG:|runtime error:)')
        return 1
    fi
    if ! file_has_no_nul dd.out; then
        dd_err="embedded NUL byte in daemon output"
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

check_naptime_log_marker() {
    local prefix=$1 expected=$2 dmb_dir=${3:-.}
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
        dd_err=$(LC_ALL=C tr -d '\0' < dd.out | grep -am1 -E '^(BUG:|runtime error:)')
        return 1
    fi
    local log_file=""
    if [[ -e naptime.log && -e "$dmb_dir/naptime.log" && ! naptime.log -ef "$dmb_dir/naptime.log" ]]; then
        dd_err="multiple naptime.log files"
        return 1
    elif [[ -e naptime.log ]]; then
        log_file=naptime.log
    elif [[ -e "$dmb_dir/naptime.log" ]]; then
        log_file="$dmb_dir/naptime.log"
    else
        dd_err="missing naptime.log"
        return 1
    fi
    if ! check_single_line_file "$log_file" "$expected"; then
        dd_err="expected single-line '$expected' in $log_file"
        return 1
    fi
    check_daemon_marker "$prefix" || return $?
    if [[ $dd_marker != "$expected" ]]; then
        dd_err="expected '$expected' got '${dd_marker:-<missing>}'"
        return 1
    fi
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
