cp ../grid.gif locked.gif
touch -t 200001010000 locked.gif
compile locked.dme
if ((status)) || [[ ! -s locked.dmb || ! -s locked.rsc ]]; then cat log; exit 2; fi
timeout -k 2 30 "${daemon[@]}" locked.dmb -safe -close -invisible -ip 127.0.0.1 > daemon.log 2>&1 &
pid=$!
for ((i = 0; i < 100; i++)); do
    if [[ -s ready ]]; then break; fi
    sleep 0.1
done
if [[ ! -s ready ]]; then
    touch finished
    wait "$pid" || true
    cat daemon.log
    exit 2
fi
{ head -c 13 ../grid.gif; printf '\x01'; tail -c +15 ../grid.gif; } > locked.gif
compile locked.dme
touch finished
wait "$pid" || { cat daemon.log; exit 2; }
if grep -Eq '^(runtime error:|BUG:)' daemon.log; then cat daemon.log; exit 2; fi
if [[ $status != 255 ]] || ! grep -Eq '^BUG: The file .*locked\.rsc is locked up!' log; then
    cat log
    record FAIL
    return
fi
compile locked.dme
if ((status)) || ! grep -Fq '0 errors, 0 warnings' log; then cat log; exit 2; fi
record PASS
