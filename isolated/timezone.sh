if [[ $params != *list=1* ]]; then
    if [[ $platform != linux ]]; then
        params+="nonlinux=1&"
    else
        compile_world isolated/timezone 60
        compiled=1
        tz_offset_out=""
        tz_probe_val=""
        tz_transition=0

        tz_read_offset() {
            local label="$1"
            local tz="$2"
            local z=""
            local rc=0
            if z=$(TZ="$tz" date +%z); then
                rc=0
            else
                rc=$?
            fi
            if (( rc != 0 )); then
                echo "timezone probe ($label): date failed with exit status $rc" >&2
                exit 2
            fi
            if [[ ! $z =~ ^[+-][0-9]{4}$ ]]; then
                echo "timezone probe ($label): malformed date offset '$z'" >&2
                exit 2
            fi
            tz_offset_out="$z"
        }

        tz_probe() {
            local label="$1"
            local tz="$2"
            local want_z="$3"
            local allow_transition="$4"
            local out_file="tz_probe_out.txt"
            rm -f "$out_file" "isolated/$out_file" tz_probe.log tz_probe.out naptime.log isolated/naptime.log

            tz_read_offset "$label-pre" "$tz"
            local before="$tz_offset_out"
            if [[ $before != "$want_z" ]]; then
                if (( allow_transition )); then
                    tz_transition=1
                    return 0
                fi
                echo "timezone probe ($label): unexpected pre-run offset '$before' (expected '$want_z')" >&2
                exit 2
            fi

            local rc=0
            if TZ="$tz" timeout -k 2 25 "${daemon[@]}" isolated/timezone.dmb -close -invisible -quiet -safe -ip 127.0.0.1 -params "probe=1&out=$out_file" > tz_probe.log 2>&1; then
                rc=0
            else
                rc=$?
            fi
            cp tz_probe.log tz_probe.merged
            if [[ -s naptime.log ]]; then
                printf '\n' >> tz_probe.merged
                cat naptime.log >> tz_probe.merged
            fi
            if [[ -s isolated/naptime.log ]] && { [[ ! -e naptime.log ]] || [[ ! naptime.log -ef isolated/naptime.log ]]; }; then
                printf '\n' >> tz_probe.merged
                cat isolated/naptime.log >> tz_probe.merged
            fi
            tr -d '\r' < tz_probe.merged | sed -E '/^The BYOND hub reports that port [0-9]+ is not reachable\.$/d' > tz_probe.out
            rm -f tz_probe.merged
            if (( rc != 0 )); then
                cat tz_probe.out >&2
                echo "timezone probe ($label): daemon exited with status $rc" >&2
                exit 2
            fi
            if grep -aEq '^(BUG:|runtime error:)' tz_probe.out; then
                cat tz_probe.out >&2
                echo "timezone probe ($label): unexpected daemon diagnostic" >&2
                exit 2
            fi

            tz_read_offset "$label-post" "$tz"
            local after="$tz_offset_out"
            if [[ $after != "$before" ]]; then
                if (( allow_transition )); then
                    tz_transition=1
                    return 0
                fi
                echo "timezone probe ($label): unexpected post-run offset '$after' (expected '$before')" >&2
                exit 2
            fi

            local found=""
            if [[ -e $out_file && -e isolated/$out_file ]]; then
                echo "timezone probe ($label): multiple probe output files" >&2
                exit 2
            elif [[ -e $out_file ]]; then
                found="$out_file"
            elif [[ -e isolated/$out_file ]]; then
                found="isolated/$out_file"
            else
                echo "timezone probe ($label): missing probe output" >&2
                exit 2
            fi
            if [[ ! -s $found ]]; then
                echo "timezone probe ($label): empty probe output" >&2
                exit 2
            fi

            local raw_len no_nul nl_count cr_count val
            raw_len=$(wc -c < "$found")
            no_nul=$(tr -d '\0' < "$found" | wc -c)
            if (( raw_len != no_nul )); then
                echo "timezone probe ($label): embedded NUL byte in probe output" >&2
                exit 2
            fi
            nl_count=$(tr -cd '\n' < "$found" | wc -c)
            cr_count=$(tr -cd '\r' < "$found" | wc -c)
            if (( nl_count > 1 || cr_count > 1 || (cr_count == 1 && nl_count == 0) )); then
                echo "timezone probe ($label): malformed line endings or multiple lines" >&2
                exit 2
            fi
            val=$(tr -d '\r\n' < "$found")
            if [[ ! $val =~ ^-?[0-9]+(\.[0-9]+)?$ ]] || (( ${#val} + nl_count + cr_count != raw_len )); then
                echo "timezone probe ($label): malformed numeric value '$val'" >&2
                exit 2
            fi
            local tail_bytes
            if (( cr_count == 1 )); then
                tail_bytes=$(tail -c 2 "$found" | od -An -tx1 | tr -d ' \n')
                if [[ $tail_bytes != "0d0a" ]]; then
                    echo "timezone probe ($label): misplaced CR/LF bytes in probe output" >&2
                    exit 2
                fi
            elif (( nl_count == 1 )); then
                tail_bytes=$(tail -c 1 "$found" | od -An -tx1 | tr -d ' \n')
                if [[ $tail_bytes != "0a" ]]; then
                    echo "timezone probe ($label): trailing text after newline in probe output" >&2
                    exit 2
                fi
            fi
            tz_probe_val="$val"
        }

        # Complementary seasonal rules ensure verified EDT (-0400) on every day of the year
        tz_dst_rule=""
        for rule in 'EST5EDT,M3.2.0/2,M11.1.0/2' 'EST5EDT,M9.1.0/2,M4.1.0/2'; do
            tz_read_offset "dst-select" "$rule"
            if [[ $tz_offset_out == "-0400" ]]; then
                tz_dst_rule="$rule"
                break
            fi
        done
        if [[ -z $tz_dst_rule ]]; then
            echo "timezone probe: neither seasonal DST rule produced -0400" >&2
            exit 2
        fi

        tz_dst=""
        tz_std=""
        tz_utc=""
        tz_probe "dst" "$tz_dst_rule" "-0400" 1
        tz_dst="$tz_probe_val"
        if (( ! tz_transition )); then
            tz_probe "std" "EST5" "-0500" 0
            tz_std="$tz_probe_val"
            tz_probe "utc" "UTC0" "+0000" 0
            tz_utc="$tz_probe_val"
        fi
        if (( tz_transition )); then
            params+="inconclusive=1&"
        else
            params+="dst=$tz_dst&std=$tz_std&utc=$tz_utc&"
        fi
    fi
fi
