source isolated/checks.sh
version=$(cat isolated/complete.log 2>/dev/null || cat complete.log)
version=${version%$'\r'}
if [[ ! $version =~ ^DM\ ([0-9.]+)\ \ DD\ ([0-9.]+)$ || ($build && $version != "DM $build  DD $build") ]]; then
    cat output
    exit 2
fi
echo "naptime  $version"
select_case world/log 2973720 || finish_checks
expected=0
if [[ $version == 'DM 516.1665  DD 516.1665' ]]; then expected=1; fi
if [[ $(grep -E '^(BUG:|runtime error:)' output) != 'runtime error: list index out of bounds' ]] ||
   ! grep -Fq '(/proc/log_error)' output; then
    cat output
    exit 2
fi
reason=
if grep -qx 'naptime log' output; then
    if ((expected)); then result=XPASS; else result=PASS; fi
else
    if ((expected)); then result=XFAIL; else result=FAIL; fi
    reason="Missing world.log output"
fi
record "$result" "$reason"
finish_checks
