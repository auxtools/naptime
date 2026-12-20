source isolated/checks.sh
version=$(cat isolated/complete.log 2>/dev/null || cat complete.log)
version=${version%$'\r'}
if [[ ! $version =~ ^DM\ ([0-9.]+)\ \ DD\ ([0-9.]+)$ || ($build && $version != "DM $build  DD $build") ]]; then
    cat output
    exit 2
fi
echo "naptime  $version"
select_case world/delete/immediate 2894866 || finish_checks
if ! grep -qx 'WDEL_BEFORE' output; then
    cat output
    exit 2
fi
if grep -qx 'WDEL_AFTER_YIELD' output; then
    record FAIL "del(world) did not stop before next tick"
elif grep -qx 'WDEL_AFTER_IMMEDIATE' output; then
    record XFAIL "del(world) continued executing same-tick statements after call"
else
    record XPASS ""
fi
finish_checks
