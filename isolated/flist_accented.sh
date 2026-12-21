source isolated/checks.sh
select_case files/list/accented_parent 2639141 || finish_checks

(cd isolated && compile flist_accented.dme && printf '%s' "$status" > flist_accented.rc) || true
status=$(cat isolated/flist_accented.rc 2>/dev/null || echo 2)
version=$(sed -n 's/^DM compiler version \([0-9.]*\).*/\1/p' isolated/log | head -n 1)
if [[ $status != 0 || ! -s isolated/flist_accented.dmb || -z $version || (-n $build && $version != "$build") ]] ||
   ! match_diagnostics_file isolated/log flist_accented '0 errors, 0 warnings'; then
    cat isolated/log
    exit 2
fi

accent_dir=$(printf 'parent_caf\303\251')
ascii_dir="parent_ascii"
mkdir -p "$ascii_dir/savefiles"
if ! mkdir -p "$accent_dir/savefiles" 2>/dev/null; then
    echo "naptime  DM $version"
    record UNAVAILABLE "filesystem rejected accented directory name"
    finish_checks
fi

run_parent() {
    local target=$1
    cp isolated/flist_accented.dmb "$target/flist_accented.dmb"
    printf 'one\n' > "$target/savefiles/alpha.txt"
    printf 'two\n' > "$target/savefiles/beta.txt"
    rm -f "$target/run.log" "$target/output" "$target/naptime.log" "$target/complete.log" "$target/result.log"
    local rc=0
    (
        cd "$target" &&
        timeout -k 2 60 "${daemon[@]}" flist_accented.dmb -close -invisible -quiet -safe -ip 127.0.0.1 > run.log 2>&1
    ) || rc=$?
    (cd "$target" && merge_naptime_logs run.log . output)
    if (( rc != 0 )); then
        cat "$target/output"
        exit 2
    fi
    if grep -aEq '^(BUG:|runtime error:)' "$target/output"; then
        cat "$target/output"
        exit 2
    fi
}

run_parent "$ascii_dir"
run_parent "$accent_dir"

if ! read_single_line_file "$ascii_dir/complete.log"; then
    cat "$ascii_dir/output" "$accent_dir/output"
    exit 2
fi
ver_ascii=$single_line_value
if ! read_single_line_file "$accent_dir/complete.log"; then
    cat "$ascii_dir/output" "$accent_dir/output"
    exit 2
fi
ver_accent=$single_line_value
if [[ ! $ver_ascii =~ ^DM\ ([0-9.]+)\ \ DD\ ([0-9.]+)$ || "$ver_ascii" != "$ver_accent" || "$ver_ascii" != "DM $version  DD $version" ]]; then
    cat "$ascii_dir/output" "$accent_dir/output"
    exit 2
fi
echo "naptime  $ver_ascii"

expected="has_a=1 has_b=1 copied=1 has_c=1 names=alpha.txt,beta.txt,copy.txt"
if ! read_single_line_file "$ascii_dir/result.log"; then
    record FAIL "ASCII parent produced malformed result.log"
elif [[ "$single_line_value" != "$expected" ]]; then
    record FAIL "ASCII parent mismatch: got '$single_line_value'"
else
    res_ascii=$single_line_value
    if ! read_single_line_file "$accent_dir/result.log"; then
        record FAIL "Accented parent produced malformed result.log"
    elif [[ "$single_line_value" != "$res_ascii" ]]; then
        record FAIL "Accented parent mismatch: ascii='$res_ascii' accent='$single_line_value'"
    else
        record PASS
    fi
fi
finish_checks
