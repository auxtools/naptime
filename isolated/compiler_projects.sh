source isolated/checks.sh
if [[ $params != *list=1* ]]; then
    check_compiler
    echo "naptime  DM $version"
    number=${version#*.}
fi

# --- Compiler Wave 6b ---
check_w6b_map_removed_var() {
    local proj=w6b_map_removed_var
    mkdir -p "$proj"
    printf '%s\n' '#include "m.dmm"' '/turf/t1' '/world/New()' '    del(world)' > "$proj/main.dme"
    printf '%s\n' '"a" = (/turf/t1{removed_var = 1})' '(1,1,1) = {"' 'a' '"}' > "$proj/m.dmm"
    (cd "$proj" && compile main.dme && printf '%s' "$status" > rc) || true
    status=$(cat "$proj/rc" 2>/dev/null || echo 2)
    if (( status == 124 || status >= 128 && status != 255 )); then
        record ERROR "compiler exited with status $status"
        return
    fi
    if [[ $status == 255 && ! -s $proj/main.dmb ]] &&
       match_diagnostics_mapfail_file "$proj/log" main '2 errors, 0 warnings' \
           'm.dmm:1:error: invalid variable name: removed_var' \
           'm.dmm:1:error: expected )'; then
        record PASS
    else
        record FAIL "expected removed map var error"
        cat "$proj/log"
    fi
}

check_w6b_extra_space_tab() {
    local proj=w6b_extra_space_tab
    mkdir -p "$proj"
    printf '/proc/p()\n\tvar/s = ""\n\ts += "A"\n \ts += "B"\n\ts += "C"\n\treturn s\n/world/New()\n\ttext2file("W6B_SPACE_TAB s=[p()]", "naptime.log")\n\tdel(world)\n' > "$proj/main.dme"
    (cd "$proj" && compile main.dme && printf '%s' "$status" > rc) || true
    status=$(cat "$proj/rc" 2>/dev/null || echo 2)
    if (( status == 124 || status >= 128 && status != 255 )); then
        record ERROR "compiler exited with status $status"
        return
    fi
    if [[ $status != 0 || ! -s $proj/main.dmb ]] || ! match_diagnostics_file "$proj/log" main '0 errors, 0 warnings'; then
        record FAIL "expected clean compile"
        cat "$proj/log"
        return
    fi
    run_project_daemon "$proj/main.dmb" 30
    local rc=0
    check_daemon_marker '^W6B_SPACE_TAB ' || rc=$?
    if (( rc == 2 )); then
        record ERROR "$dd_err"
        cat dd.out
        return
    fi
    if (( rc != 0 )) || [[ $dd_marker != 'W6B_SPACE_TAB s=ABC' ]]; then
        record FAIL "${dd_err:-expected W6B_SPACE_TAB s=ABC got '$dd_marker'}"
        cat dd.out
        return
    fi
    record PASS
}

check_w6b_slashed_block_close() {
    local proj=w6b_slashed_block_close
    mkdir -p "$proj"
    cat > "$proj/main.dme" <<'EOF'
/world/New()
    /*
    // */
    text2file("W6B_AFTER_OK", "naptime.log")
    del(world)
EOF
    (cd "$proj" && compile main.dme && printf '%s' "$status" > rc) || true
    status=$(cat "$proj/rc" 2>/dev/null || echo 2)
    if (( status == 124 || status >= 128 && status != 255 )); then
        record ERROR "compiler exited with status $status"
        return
    fi
    if [[ $status == 255 && ! -s $proj/main.dmb ]] &&
       ALLOW_COMMENT_NOTE=2 match_diagnostics_file "$proj/log" main '1 error, 0 warnings' \
           'main.dme:6:error: end of file reached inside of comment'; then
        record XFAIL "main.dme:6:error: end of file reached inside of comment"
        return
    fi
    if [[ $status == 0 && -s $proj/main.dmb ]] && match_diagnostics_file "$proj/log" main '0 errors, 0 warnings'; then
        run_project_daemon "$proj/main.dmb" 30
        local rc=0
        check_daemon_marker '^W6B_AFTER_OK' || rc=$?
        if (( rc == 2 )); then
            record ERROR "$dd_err"
            cat dd.out
            return
        fi
        if (( rc != 0 )) || [[ $dd_marker != 'W6B_AFTER_OK' ]]; then
            record FAIL "${dd_err:-expected W6B_AFTER_OK after closing block comment, got '$dd_marker'}"
            cat dd.out
            return
        fi
        record XPASS
        return
    fi
    record FAIL "unexpected compile outcome (status $status)"
    cat "$proj/log"
}

check_w6b_nonexistent_type_vars() {
    local proj=w6b_nonexistent_type_vars
    mkdir -p "$proj"
    cat > "$proj/main.dme" <<'EOF'
/datum/d
    var/nonexistent_type_xyz/x = "ok"
/world/New()
    var/datum/d/o = new
    text2file("W6B_1844695 V=[o.vars["x"]] C=[o:vars["x"]]", "naptime.log")
    del(o)
    del(world)
EOF
    (cd "$proj" && compile main.dme && printf '%s' "$status" > rc) || true
    status=$(cat "$proj/rc" 2>/dev/null || echo 2)
    if (( status == 124 || status >= 128 && status != 255 )); then
        record ERROR "compiler exited with status $status"
        return
    fi
    if [[ $status == 255 && ! -s $proj/main.dmb ]] &&
       match_diagnostics_re_file "$proj/log" main '1 error, 0 warnings' '^main\.dme:2:error: ((x|/datum/d/var/x): (undefined|unknown) (variable )?type(: /?nonexistent_type_xyz)?|(/?nonexistent_type_xyz): (undefined|unknown) type( path)?)$'; then
        record XPASS
        return
    fi
    if [[ $status != 0 || ! -s $proj/main.dmb ]] || ! match_diagnostics_file "$proj/log" main '0 errors, 0 warnings'; then
        record FAIL "unexpected compile outcome (status $status)"
        cat "$proj/log"
        return
    fi
    run_project_daemon "$proj/main.dmb" 30
    local rc=0
    check_daemon_marker '^W6B_1844695 ' || rc=$?
    if (( rc == 2 )); then
        record ERROR "$dd_err"
        cat dd.out
        return
    fi
    if (( rc != 0 )) || [[ $dd_marker != 'W6B_1844695 V=ok C=ok' ]]; then
        record FAIL "${dd_err:-expected W6B_1844695 V=ok C=ok got '$dd_marker'}"
        cat dd.out
        return
    fi
    record XFAIL "nonexistent-type var compiled and remained readable via vars"
}

check_w6b_warn_no_newline() {
    local proj=w6b_warn_no_newline
    mkdir -p "$proj"
    printf '#include "inc.dm"\n#warn "after_inc"\n/world/New()\n    del(world)\n' > "$proj/main.dme"
    printf '\n#warn "in_inc"' > "$proj/inc.dm"
    (cd "$proj" && compile main.dme && printf '%s' "$status" > rc) || true
    status=$(cat "$proj/rc" 2>/dev/null || echo 2)
    if (( status == 124 || status >= 128 && status != 255 )); then
        record ERROR "compiler exited with status $status"
        return
    fi
    if [[ $status == 0 && -s $proj/main.dmb ]] &&
       match_diagnostics_file "$proj/log" main '0 errors, 2 warnings' \
           'inc.dm:2:warning: #warn "in_inc"' \
           'main.dme:2:warning: #warn "after_inc"'; then
        record PASS
    else
        record FAIL "expected two #warn diagnostics"
        cat "$proj/log"
    fi
}

check_w6b_locked_new_dmi() {
    local proj=w6b_locked_new_dmi
    mkdir -p "$proj"
    "${PYTHON:-python3}" - "$proj" <<'PYDMI'
import pathlib, struct, sys, zlib
root = pathlib.Path(sys.argv[1])
def make_dmi(path, rgba):
    w = h = 32
    def chunk(ctype, data):
        return struct.pack(">I", len(data)) + ctype + data + struct.pack(">I", zlib.crc32(ctype + data) & 0xffffffff)
    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    desc = b'# BEGIN DMI\nversion = 4.0\n\twidth = 32\n\theight = 32\nstate = ""\n\tdirs = 1\n\tframes = 1\n# END DMI\n'
    ztxt = b"Description\x00\x00" + zlib.compress(desc)
    idat = zlib.compress((b"\x00" + bytes(rgba) * w) * h)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"zTXt", ztxt) + chunk(b"IDAT", idat) + chunk(b"IEND", b""))
make_dmi(root / "base.dmi", (0, 128, 255, 255))
make_dmi(root / "pie.dmi", (255, 128, 0, 255))
PYDMI
    cat > "$proj/main.dme" <<'EOF'
/obj
    icon = 'base.dmi'

/world/New()
    var/icon/i = icon('base.dmi')
    text2file("[i.Width()]", "ready")
    for(var/n = 1 to 150)
        if(fexists("finished"))
            break
        sleep(1)
    del(world)
EOF
    (cd "$proj" && compile main.dme && printf '%s' "$status" > rc) || true
    status=$(cat "$proj/rc" 2>/dev/null || echo 2)
    if [[ $status != 0 || ! -s $proj/main.dmb || ! -s $proj/main.rsc ]] || ! match_diagnostics_file "$proj/log" main '0 errors, 0 warnings'; then
        record ERROR "initial build failed (status $status)"
        cat "$proj/log"
        return
    fi
    rm -f "$proj/daemon.log" "$proj/daemon.out" "$proj/naptime.log"
    (cd "$proj" && timeout -k 2 30 "${daemon[@]}" main.dmb -safe -close -invisible -ip 127.0.0.1 > daemon.log 2>&1) &
    local pid=$! i
    for ((i = 0; i < 100; i++)); do
        if [[ -s $proj/ready ]]; then break; fi
        sleep 0.1
    done
    if [[ ! -s $proj/ready ]]; then
        touch "$proj/finished"
        wait "$pid" || true
        record ERROR "daemon did not become ready"
        cat "$proj/daemon.log"
        return
    fi
    if ! check_single_line_file "$proj/ready" "32"; then
        touch "$proj/finished"
        wait "$pid" || true
        record ERROR "unexpected ready value (expected single-line 32)"
        cat "$proj/daemon.log"
        return
    fi
    cp "$proj/main.dmb" "$proj/init.dmb"
    cat >> "$proj/main.dme" <<'EOF'

/obj/pie
    icon = 'pie.dmi'
EOF
    (cd "$proj" && compile main.dme && printf '%s' "$status" > rc) || true
    local locked_status
    locked_status=$(cat "$proj/rc" 2>/dev/null || echo 2)
    cp "$proj/log" "$proj/locked.log"
    local locked_dmb_unchanged=0
    if [[ -s $proj/main.dmb ]] && cmp -s "$proj/init.dmb" "$proj/main.dmb"; then
        locked_dmb_unchanged=1
    fi
    touch "$proj/finished"
    local drc=0
    wait "$pid" || drc=$?
    (cd "$proj" && merge_naptime_logs daemon.log . daemon.out)
    if (( drc != 0 )) || grep -aEq '^(runtime error:|BUG:)' "$proj/daemon.out"; then
        record ERROR "daemon exited unexpectedly (status $drc)"
        cat "$proj/daemon.out"
        return
    fi
    if (( locked_status == 124 || locked_status >= 128 && locked_status != 255 )); then
        record ERROR "locked compiler exited with status $locked_status"
        cat "$proj/locked.log"
        return
    fi
    if [[ $locked_status != 255 ]] || (( locked_dmb_unchanged != 1 )) ||
       grep -aFq 'saving main.dmb' "$proj/locked.log" ||
       ! match_diagnostics_locked_file "$proj/locked.log" main '1 error, 0 warnings' main.rsc "main.dme:14:error: 'pie.dmi': cannot find file"; then
        record FAIL "expected locked rsc diagnostic for new dmi without replacing main.dmb"
        cat "$proj/locked.log"
        return
    fi
    rm -f "$proj/main.dmb"
    (cd "$proj" && compile main.dme && printf '%s' "$status" > rc) || true
    status=$(cat "$proj/rc" 2>/dev/null || echo 2)
    if [[ $status != 0 || ! -s $proj/main.dmb || ! -s $proj/main.rsc ]] ||
       ! match_diagnostics_file "$proj/log" main '0 errors, 0 warnings' ||
       ! grep -aFq 'pie.dmi' "$proj/main.rsc"; then
        record FAIL "expected unlocked retry with pie.dmi to write fresh dmb and rsc"
        cat "$proj/log"
        return
    fi
    cat > "$proj/ctrl.dme" <<'EOF'
/obj/pie
    icon = 'missing_pie.dmi'
/world/New()
    del(world)
EOF
    (cd "$proj" && compile ctrl.dme && printf '%s' "$status" > rc) || true
    status=$(cat "$proj/rc" 2>/dev/null || echo 2)
    if [[ $status != 255 || -s $proj/ctrl.dmb ]] ||
       ! match_diagnostics_file "$proj/log" ctrl '1 error, 0 warnings' "ctrl.dme:2:error: 'missing_pie.dmi': cannot find file"; then
        record FAIL "expected plain missing-file error without lock notice on absent control"
        cat "$proj/log"
        return
    fi
    record PASS
}

check_w6b_locked_skin() {
    local proj=w6b_locked_skin
    mkdir -p "$proj"
    cat > "$proj/skin.dmf" <<'EOF'
macro "macro"
window "default"
    elem "default"
        type = MAIN
        pos = 0,0
        size = 640x480
        is-default = true
EOF
    touch -t 200001010000 "$proj/skin.dmf"
    cat > "$proj/main.dme" <<'EOF'
#include "skin.dmf"

/world
    visibility = 0
    sleep_offline = 0

/world/New()
    text2file("ok", "ready")
    for(var/n = 1 to 150)
        if(fexists("finished"))
            break
        sleep(1)
    del(world)
EOF
    (cd "$proj" && compile main.dme && printf '%s' "$status" > rc) || true
    status=$(cat "$proj/rc" 2>/dev/null || echo 2)
    if [[ $status != 0 || ! -s $proj/main.dmb || ! -s $proj/main.rsc ]] || ! match_diagnostics_file "$proj/log" main '0 errors, 0 warnings'; then
        record ERROR "initial build failed (status $status)"
        cat "$proj/log"
        return
    fi
    rm -f "$proj/daemon.log" "$proj/daemon.out" "$proj/naptime.log"
    (cd "$proj" && timeout -k 2 30 "${daemon[@]}" main.dmb -safe -close -invisible -ip 127.0.0.1 > daemon.log 2>&1) &
    local pid=$! i
    for ((i = 0; i < 100; i++)); do
        if [[ -s $proj/ready ]]; then break; fi
        sleep 0.1
    done
    if [[ ! -s $proj/ready ]]; then
        touch "$proj/finished"
        wait "$pid" || true
        record ERROR "daemon did not become ready"
        cat "$proj/daemon.log"
        return
    fi
    if ! check_single_line_file "$proj/ready" "ok"; then
        touch "$proj/finished"
        wait "$pid" || true
        record ERROR "unexpected ready value (expected single-line ok)"
        cat "$proj/daemon.log"
        return
    fi
    cp "$proj/main.dmb" "$proj/init.dmb"
    cat > "$proj/skin.dmf" <<'EOF'
macro "macro"
window "default"
    elem "default"
        type = MAIN
        pos = 0,0
        size = 800x600
        is-default = true
EOF
    (cd "$proj" && compile main.dme && printf '%s' "$status" > rc) || true
    local locked_status
    locked_status=$(cat "$proj/rc" 2>/dev/null || echo 2)
    cp "$proj/log" "$proj/locked.log"
    local locked_dmb_changed=0 locked_dmb_unchanged=0
    if [[ -s $proj/main.dmb ]]; then
        if cmp -s "$proj/init.dmb" "$proj/main.dmb"; then
            locked_dmb_unchanged=1
        else
            locked_dmb_changed=1
        fi
    fi
    touch "$proj/finished"
    local drc=0
    wait "$pid" || drc=$?
    (cd "$proj" && merge_naptime_logs daemon.log . daemon.out)
    if (( drc != 0 )) || grep -aEq '^(runtime error:|BUG:)' "$proj/daemon.out"; then
        record ERROR "daemon exited unexpectedly (status $drc)"
        cat "$proj/daemon.out"
        return
    fi
    if (( locked_status == 124 || locked_status >= 128 && locked_status != 255 )); then
        record ERROR "locked compiler exited with status $locked_status"
        cat "$proj/locked.log"
        return
    fi
    rm -f "$proj/main.dmb"
    (cd "$proj" && compile main.dme && printf '%s' "$status" > rc) || true
    status=$(cat "$proj/rc" 2>/dev/null || echo 2)
    if [[ $status != 0 || ! -s $proj/main.dmb || ! -s $proj/main.rsc ]] ||
       ! match_diagnostics_file "$proj/log" main '0 errors, 0 warnings' ||
       ! grep -aFq '800x600' "$proj/main.rsc"; then
        record FAIL "expected unlocked retry with updated skin.dmf to write fresh dmb and rsc"
        cat "$proj/log"
        return
    fi
    if [[ $locked_status == 0 ]] && (( locked_dmb_changed == 1 )) &&
       match_diagnostics_locked_file "$proj/locked.log" main '0 errors, 0 warnings' main.rsc 'skin.dmf: cannot find file' &&
       grep -aFxq 'saving main.dmb' "$proj/locked.log"; then
        record XFAIL "locked skin.dmf reported cannot find file with 0 errors, 0 warnings"
        return
    fi
    if [[ $locked_status == 255 ]] && (( locked_dmb_unchanged == 1 )) &&
       ! grep -aFq 'saving main.dmb' "$proj/locked.log" &&
       match_diagnostics_locked_re_file "$proj/locked.log" main '1 error, 0 warnings' main.rsc '^(skin\.dmf: cannot find file|main\.dme:1:error: ('\''skin\.dmf'\''|"skin\.dmf"|skin\.dmf): (cannot find file|unable to open file\.?)|main\.dme:1:error: unable to open "skin\.dmf"\.?)$'; then
        record XPASS
        return
    fi
    record FAIL "unexpected locked skin.dmf compile outcome (status $locked_status)"
    cat "$proj/locked.log"
}

select_case compiler/projects/w6b_map_removed_var 82900 && check_w6b_map_removed_var
select_case compiler/projects/w6b_extra_space_tab 1258538 && check_w6b_extra_space_tab
select_case compiler/projects/w6b_slashed_block_close 1535800 && check_w6b_slashed_block_close
select_case compiler/projects/w6b_nonexistent_type_vars 1844695 && check_w6b_nonexistent_type_vars
select_case compiler/projects/w6b_warn_no_newline 1984313 && check_w6b_warn_no_newline
select_case compiler/projects/w6b_locked_new_dmi 91209 && check_w6b_locked_new_dmi
select_case compiler/projects/w6b_locked_skin 85523 && check_w6b_locked_skin

# --- Compiler Wave 6c ---

PY=${PYTHON:-python3}
PROJ_HOME=$PWD
PROJ_ROOT="$PWD/w6c_projects"
mkdir -p "$PROJ_ROOT"

w6c_clean_compile() {
    local dmb=$1
    local stem=${dmb%.dmb}
    if (( status == 124 || status >= 128 && status != 255 )); then
        w6c_err="compiler timed out or exited abnormally (status $status)"
        return 2
    fi
    if [[ $status == 0 && -s $dmb ]] && match_diagnostics "$stem" '0 errors, 0 warnings'; then
        return 0
    fi
    w6c_err="compile failed (status $status)"
    return 1
}

w6c_run_expect() {
    local dir=$1 dme=$2 want=$3 timeout_s=${4:-30}
    local dmb="${dme%.dme}.dmb"
    if [[ $dme == *.mdme ]]; then dmb="$dme.dmb"; fi
    w6c_err=
    cd "$dir"
    compile "$dme"
    local rc=0
    w6c_clean_compile "$dmb" || rc=$?
    if (( rc != 0 )); then
        cd "$PROJ_HOME"
        return "$rc"
    fi
    run_project_daemon "$dmb" "$timeout_s"
    rc=0
    check_daemon_marker '^OUT=' || rc=$?
    cd "$PROJ_HOME"
    if (( rc != 0 )); then
        w6c_err=$dd_err
        return "$rc"
    fi
    if [[ $dd_marker != "$want" ]]; then
        w6c_err="expected '$want' got '${dd_marker:-<missing>}'"
        return 1
    fi
    return 0
}

w6c_run_expect_log() {
    local dir=$1 dme=$2 want=$3 timeout_s=${4:-30}
    local dmb="${dme%.dme}.dmb"
    if [[ $dme == *.mdme ]]; then dmb="$dme.dmb"; fi
    w6c_err=
    cd "$dir"
    compile "$dme"
    local rc=0
    w6c_clean_compile "$dmb" || rc=$?
    if (( rc != 0 )); then
        cd "$PROJ_HOME"
        return "$rc"
    fi
    run_project_daemon "$dmb" "$timeout_s"
    rc=0
    check_naptime_log_marker '^OUT=' "$want" "$(dirname "$dmb")" || rc=$?
    cd "$PROJ_HOME"
    if (( rc != 0 )); then
        w6c_err=$dd_err
        return "$rc"
    fi
    return 0
}

w6c_make_png() {
    "$PY" - "$@" <<'PY'
import struct, sys, zlib
path = sys.argv[1]
w = int(sys.argv[2])
h = int(sys.argv[3])
pixels = [tuple(int(c) for c in p.split(",")) for p in sys.argv[4:]]
def chunk(t, d):
    return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
ihdr = struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)
rows = bytearray()
for y in range(h):
    rows.append(0)
    for x in range(w):
        rows.extend(pixels[y * w + x])
png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(rows))) + chunk(b"IEND", b"")
open(path, "wb").write(png)
PY
}

check_xml_output() {
    local d="$PROJ_ROOT/xml_output"
    mkdir -p "$d"
    cat > "$d/xml_suite.dme" <<'DM'
/datum/x_parent
    var/txt_amp = "a & b"
    var/txt_url = "http://example.com?x=1&y=2&z=3"
    var/txt_html = "<b>\"q\"</b>"
    var/txt_quote = "Circuit Crate (\"Ripley\" APLU)"
    var/txt_slash = "a\\b"
    var/list/ordered = list("first", "second")
    var/list/assoc = list("k1" = "v1", "k2" = "v2")
/datum/x_parent/child
    ordered = list("override_one", "override_two")
DM
    cd "$d"
    compile -o xml_suite.dme
    if (( status == 124 || status >= 128 && status != 255 )); then
        cd "$PROJ_HOME"
        record ERROR "compiler exited $status"
        return
    fi
    if [[ $status != 0 || -s xml_suite.dmb ]]; then
        cd "$PROJ_HOME"
        record FAIL "XML generation failed (status $status)"
        return
    fi
    local msg= rc=0
    msg=$("$PY" - "$d/log" xml_suite "$version" <<'PY'
import re, sys, xml.etree.ElementTree as ET

text = open(sys.argv[1], "rb").read().decode("utf-8", errors="replace").replace("\r\n", "\n").replace("\r", "\n")
fixture, want_ver = sys.argv[2], sys.argv[3]
if any(l.startswith(("BUG:", "runtime error:")) for l in text.splitlines()):
    print("unexpected compiler notice")
    sys.exit(1)
start = text.find("<?xml")
dm_start = text.find("<dm>")
if start < 0 or dm_start < 0 or dm_start < start:
    print("missing XML declaration or <dm> root")
    sys.exit(1)
banner_re = re.compile(r"DM compiler version ([0-9]+(?:\.[0-9]+)+)")
load_re = re.compile(rf"loading (?:(?:[A-Za-z]:)?[^:\n]*[/\\])?{re.escape(fixture)}\.dme")
banners = 0
for line in text[:start].splitlines():
    s = line.strip()
    if not s:
        continue
    m = banner_re.fullmatch(s)
    if m:
        banners += 1
        if banners > 1 or (want_ver and m.group(1) != want_ver):
            print(f"unexpected compiler version banner before XML: {s}")
            sys.exit(1)
    elif not load_re.fullmatch(s):
        print(f"unexpected text before XML: {s}")
        sys.exit(1)
decl_end = text.find("?>", start)
if decl_end < 0 or decl_end >= dm_start or text[decl_end + 2:dm_start].strip():
    print("unexpected text between XML declaration and <dm>")
    sys.exit(1)
dm_end = text.find("</dm>", dm_start)
if dm_end < 0 or text[dm_end + 5:].strip():
    print("unexpected text after </dm>")
    sys.exit(1)
try:
    root = ET.fromstring(text[start:dm_end + 5])
except ET.ParseError as exc:
    print(f"invalid XML: {exc}")
    sys.exit(1)
if root.tag != "dm":
    print(f"unexpected root tag {root.tag}")
    sys.exit(1)

def node_name(el):
    return (el.text or "").strip()

def find_unique(parent, tag, name):
    if parent is None:
        return None
    matches = [el for el in parent if el.tag == tag and node_name(el) == name]
    return matches[0] if len(matches) == 1 else None

def unique_val(var_el):
    if var_el is None or len(var_el) != 1 or var_el[0].tag != "val" or (var_el[0].tail or "").strip():
        return None
    return var_el[0]

def unique_list(var_el):
    val = unique_val(var_el)
    if val is None or (val.text or "").strip() != "" or len(val) != 1 or val[0].tag != "list" or (val[0].tail or "").strip():
        return None
    lst = val[0]
    if (lst.text or "").strip() != "list":
        return None
    if any(c.tag != "item" or (c.tail or "").strip() for c in lst):
        return None
    return lst

datum = find_unique(root, "object", "datum")
x_parent = find_unique(datum, "object", "x_parent")
if x_parent is None:
    print("missing or duplicate datum/x_parent object node")
    sys.exit(1)

expected_strings = {
    "txt_amp": '"a & b"',
    "txt_url": '"http://example.com?x=1&y=2&z=3"',
    "txt_html": '"<b>\\"q\\"</b>"',
    "txt_quote": '"Circuit Crate (\\"Ripley\\" APLU)"',
    "txt_slash": '"a\\\\b"',
}
for name, want in expected_strings.items():
    el = unique_val(find_unique(x_parent, "var", name))
    if el is None or len(el) != 0:
        print(f"{name} missing or malformed <val>")
        sys.exit(1)
    got = (el.text or "").strip()
    if got != want:
        print(f"{name} mismatch: expected {want!r} got {got!r}")
        sys.exit(1)

ord_list = unique_list(find_unique(x_parent, "var", "ordered"))
if ord_list is None:
    print("parent ordered list missing or malformed")
    sys.exit(1)
if any(len(it) != 0 for it in ord_list):
    print("parent ordered item has unexpected child elements")
    sys.exit(1)
ord_items = [node_name(it) for it in ord_list]
if ord_items != ['"first"', '"second"']:
    print(f"parent ordered items mismatch: {ord_items!r}")
    sys.exit(1)

assoc_list = unique_list(find_unique(x_parent, "var", "assoc"))
if assoc_list is None:
    print("parent assoc list missing or malformed")
    sys.exit(1)
assoc_pairs = []
for it in assoc_list:
    if len(it) != 1 or it[0].tag != "val" or len(it[0]) != 0 or (it[0].tail or "").strip():
        print("parent assoc item has malformed <val>")
        sys.exit(1)
    assoc_pairs.append((node_name(it), (it[0].text or "").strip()))
if assoc_pairs != [('"k1"', '"v1"'), ('"k2"', '"v2"')]:
    print(f"parent assoc pairs mismatch: {assoc_pairs!r}")
    sys.exit(1)
print("OK")
PY
    ) || rc=$?
    cd "$PROJ_HOME"
    if (( rc == 0 )); then record PASS
    else record FAIL "$msg"; fi
}

check_xml_list_override() {
    local d="$PROJ_ROOT/xml_list_override"
    mkdir -p "$d"
    cat > "$d/xml_ovr.dme" <<'DM'
/datum/x_parent
    var/list/ordered = list("first", "second")
/datum/x_parent/child
    ordered = list("override_one", "override_two")
DM
    cd "$d"
    compile -o xml_ovr.dme
    if (( status == 124 || status >= 128 && status != 255 )); then
        cd "$PROJ_HOME"
        record ERROR "compiler exited $status"
        return
    fi
    if [[ $status != 0 || -s xml_ovr.dmb ]]; then
        cd "$PROJ_HOME"
        record FAIL "XML generation failed (status $status)"
        return
    fi
    local msg= rc=0
    msg=$("$PY" - "$d/log" xml_ovr "$version" <<'PY'
import re, sys, xml.etree.ElementTree as ET

text = open(sys.argv[1], "rb").read().decode("utf-8", errors="replace").replace("\r\n", "\n").replace("\r", "\n")
fixture, want_ver = sys.argv[2], sys.argv[3]
if any(l.startswith(("BUG:", "runtime error:")) for l in text.splitlines()):
    print("FAIL unexpected compiler notice")
    sys.exit(1)
start = text.find("<?xml")
dm_start = text.find("<dm>")
if start < 0 or dm_start < 0 or dm_start < start:
    print("FAIL missing XML declaration or <dm> root")
    sys.exit(1)
banner_re = re.compile(r"DM compiler version ([0-9]+(?:\.[0-9]+)+)")
load_re = re.compile(rf"loading (?:(?:[A-Za-z]:)?[^:\n]*[/\\])?{re.escape(fixture)}\.dme")
banners = 0
for line in text[:start].splitlines():
    s = line.strip()
    if not s:
        continue
    m = banner_re.fullmatch(s)
    if m:
        banners += 1
        if banners > 1 or (want_ver and m.group(1) != want_ver):
            print(f"FAIL unexpected compiler version banner before XML: {s}")
            sys.exit(1)
    elif not load_re.fullmatch(s):
        print(f"FAIL unexpected text before XML: {s}")
        sys.exit(1)
decl_end = text.find("?>", start)
if decl_end < 0 or decl_end >= dm_start or text[decl_end + 2:dm_start].strip():
    print("FAIL unexpected text between XML declaration and <dm>")
    sys.exit(1)
dm_end = text.find("</dm>", dm_start)
if dm_end < 0 or text[dm_end + 5:].strip():
    print("FAIL unexpected text after </dm>")
    sys.exit(1)
try:
    root = ET.fromstring(text[start:dm_end + 5])
except ET.ParseError as exc:
    print(f"FAIL invalid XML: {exc}")
    sys.exit(1)
if root.tag != "dm":
    print(f"FAIL unexpected root tag {root.tag}")
    sys.exit(1)
def node_name(el): return (el.text or "").strip()
def find_unique(parent, tag, name):
    if parent is None:
        return None
    matches = [el for el in parent if el.tag == tag and node_name(el) == name]
    return matches[0] if len(matches) == 1 else None
def unique_val(var_el):
    if var_el is None or len(var_el) != 1 or var_el[0].tag != "val" or (var_el[0].tail or "").strip():
        return None
    return var_el[0]
def unique_list(var_el):
    val = unique_val(var_el)
    if val is None or (val.text or "").strip() != "" or len(val) != 1 or val[0].tag != "list" or (val[0].tail or "").strip():
        return None
    lst = val[0]
    if (lst.text or "").strip() != "list":
        return None
    if any(c.tag != "item" or (c.tail or "").strip() for c in lst):
        return None
    return lst
datum = find_unique(root, "object", "datum")
x_parent = find_unique(datum, "object", "x_parent")
x_child = find_unique(x_parent, "object", "child")
if x_parent is None or x_child is None:
    print("FAIL missing or duplicate x_parent or child node")
    sys.exit(1)
p_list = unique_list(find_unique(x_parent, "var", "ordered"))
if p_list is None or any(len(it) != 0 for it in p_list):
    print("FAIL parent ordered list missing or malformed")
    sys.exit(1)
p_items = [node_name(it) for it in p_list]
if p_items != ['"first"', '"second"']:
    print(f"FAIL parent ordered items mismatch: {p_items!r}")
    sys.exit(1)
c_var = find_unique(x_child, "var", "ordered")
c_list = unique_list(c_var)
if c_list is not None:
    if any(len(it) != 0 for it in c_list):
        print("FAIL child list item has unexpected child elements")
        sys.exit(1)
    c_items = [node_name(it) for it in c_list]
    if c_items == ['"override_one"', '"override_two"']:
        print("XPASS")
        sys.exit(0)
    print(f"FAIL unexpected child list items: {c_items!r}")
    sys.exit(1)
c_val = unique_val(c_var)
if c_val is not None and len(c_val) == 0 and (c_val.text or "").strip() == '"override_one""override_two"':
    print('XFAIL child list override omits <list>/<item>: "override_one""override_two"')
    sys.exit(0)
print(f"FAIL unexpected child val: {None if c_val is None else (c_val.text or '').strip()!r}")
sys.exit(1)
PY
    ) || rc=$?
    cd "$PROJ_HOME"
    if (( rc != 0 )); then record FAIL "${msg#FAIL }"
    elif [[ $msg == XPASS ]]; then record XPASS
    elif [[ $msg == XFAIL* ]]; then record XFAIL "${msg#XFAIL }"
    else record FAIL "$msg"; fi
}

check_mdme_and_skin() {
    local d="$PROJ_ROOT/mdme_and_skin"
    mkdir -p "$d/sub"
    cat > "$d/sub/m.dmm" <<'DMM'
"a" = (/turf/w6c_mdme_mark)

(1,1,1) = {"
a
"}
DMM
    cat > "$d/skin_ok.dmf" <<'DMF'
macro "macro"
window "default"
    elem "default"
        type = MAIN
DMF
    local src
    src=$(cat <<'DM'
#include "sub/m.dmm"
#include "skin_ok.dmf"
/turf/w6c_mdme_mark
/world
    visibility = 0
/world/New()
    var/turf/t = locate(1, 1, 1)
    text2file("OUT=MDME_OK:[t.type]", "naptime.log")
    del(world)
DM
)
    printf '%s\n' "$src" > "$d/proj.mdme"
    printf '%s\n' "$src" > "$d/proj.m.dme"
    printf '#include "missing_skin.dmf"\n' > "$d/missing_skin.dme"

    local rc=0
    cd "$d"
    compile proj.mdme
    if (( status == 124 || status >= 128 && status != 255 )); then
        cd "$PROJ_HOME"; record ERROR "proj.mdme: compiler exited $status"; return
    fi
    sed -E '/^([A-Za-z]:)?[^:]*skin_ok\.dmf: invalid file$/d' log > log.clean
    if [[ $status != 0 || ! -s proj.mdme.dmb ]] || ! match_diagnostics_file log.clean proj.mdme '0 errors, 0 warnings'; then
        cd "$PROJ_HOME"; record FAIL "proj.mdme: compile failed (status $status)"; return
    fi
    run_project_daemon proj.mdme.dmb 30
    rc=0; check_daemon_marker '^OUT=' || rc=$?
    cd "$PROJ_HOME"
    if (( rc == 2 )); then record ERROR "proj.mdme: $dd_err"; return; fi
    if (( rc != 0 )); then record FAIL "proj.mdme: $dd_err"; return; fi
    if [[ $dd_marker != "OUT=MDME_OK:/turf/w6c_mdme_mark" ]]; then
        record FAIL "proj.mdme: expected 'OUT=MDME_OK:/turf/w6c_mdme_mark' got '${dd_marker:-<missing>}'"
        return
    fi
    if ! grep -Fq 'm.dmm' "$d/log" || ! grep -Fq 'skin_ok.dmf' "$d/log"; then
        record FAIL "proj.mdme: missing m.dmm or skin_ok.dmf load line in log"
        return
    fi

    rc=0
    w6c_run_expect "$d" proj.m.dme "OUT=MDME_OK:/turf/w6c_mdme_mark" || rc=$?
    if (( rc == 2 )); then record ERROR "proj.m.dme: $w6c_err"; return; fi
    if (( rc != 0 )); then record FAIL "proj.m.dme: $w6c_err"; return; fi
    if ! grep -Fq 'm.dmm' "$d/log" || ! grep -Fq 'skin_ok.dmf' "$d/log"; then
        record FAIL "proj.m.dme: missing m.dmm or skin_ok.dmf load line in log"
        return
    fi

    cd "$d"
    compile missing_skin.dme
    if (( status == 124 || status >= 128 && status != 255 )); then
        cd "$PROJ_HOME"
        record ERROR "missing_skin.dme exited $status"
        return
    fi
    if [[ $status != 255 || -s missing_skin.dmb ]] ||
       ! match_diagnostics missing_skin '1 error, 0 warnings' 'missing_skin.dme:1:error: unable to open "missing_skin.dmf".'; then
        cd "$PROJ_HOME"
        record FAIL "missing_skin.dme not diagnosed as expected"
        return
    fi
    cd "$PROJ_HOME"
    record PASS
}

check_const_mixed_add() {
    local d="$PROJ_ROOT/const_mixed_add"
    mkdir -p "$d"
    local exprs=(
        '20 + "foo"|var/a = 20; var/b = "foo"; var/r = a + b'
        '"three" + "four" + 7|var/a = "three"; var/b = "four"; var/c = 7; var/r = a + b + c'
        '7 + "three" + "four"|var/a = 7; var/b = "three"; var/c = "four"; var/r = a + b + c'
    )
    local i=0 entry c_expr v_stmt
    for entry in "${exprs[@]}"; do
        i=$((i+1))
        c_expr=${entry%%|*}
        v_stmt=${entry#*|}
        mkdir -p "$d/c$i"
        cat > "$d/c$i/p.dme" <<DM
/world
    visibility = 0
/world/New()
    var/c_err = ""
    var/v_err = ""
    var/c_val = "UNSET"
    var/v_val = "UNSET"
    try
        c_val = $c_expr
    catch(var/exception/e1)
        c_err = trimtext(e1.name)
    try
        $v_stmt
        v_val = r
    catch(var/exception/e2)
        v_err = trimtext(e2.name)
    var/ok_s = "three" + "four"
    var/ok_n = 20 + 7
    text2file("OUT=[c_val]|[v_val]|[c_err != "" && c_err == v_err]|[ok_s]|[ok_n]", "naptime.log")
    del(world)
DM
        local rc=0
        w6c_run_expect "$d/c$i" p.dme "OUT=UNSET|UNSET|1|threefour|27" || rc=$?
        if (( rc == 2 )); then record ERROR "expr $i: $w6c_err"; return; fi
        if (( rc != 0 )); then record FAIL "expr $i: $w6c_err"; return; fi
    done
    record PASS
}

check_subproject_icon_collision() {
    local d="$PROJ_ROOT/subproject_icon_collision"
    mkdir -p "$d"
    local mode p_col c_col hdr want xfail_want rc got xfail_hits=0 xpass_hits=0
    for mode in alone unique nofd_unique collide swapped reversed nofd_collide; do
        mkdir -p "$d/$mode/child"
        if [[ $mode == swapped ]]; then
            p_col="255,0,0"; c_col="0,255,0"
        else
            p_col="0,255,0"; c_col="255,0,0"
        fi
        if [[ $mode == unique || $mode == nofd_unique ]]; then
            w6c_make_png "$d/$mode/parent_apple.dmi" 1 1 "$p_col"
            w6c_make_png "$d/$mode/child/child_apple.dmi" 1 1 "$c_col"
        else
            w6c_make_png "$d/$mode/apple.dmi" 1 1 "$p_col"
            w6c_make_png "$d/$mode/child/apple.dmi" 1 1 "$c_col"
        fi

        if [[ $mode == alone ]]; then
            cat > "$d/$mode/child/c.dme" <<'DM'
#define FILE_DIR OFF
#define FILE_DIR .
/obj/apple
    icon = 'apple.dmi'
/world
    visibility = 0
/world/New()
    var/obj/apple/a = new
    var/icon/I = icon(a.icon)
    text2file("OUT=child=[I.GetPixel(1, 1)]", "naptime.log")
    del(world)
DM
            rc=0; w6c_run_expect "$d/$mode/child" c.dme "OUT=child=#ff0000" || rc=$?
            if (( rc == 2 )); then record ERROR "$mode: $w6c_err"; return; fi
            if (( rc != 0 )); then record FAIL "$mode: $w6c_err"; return; fi
        elif [[ $mode == unique || $mode == nofd_unique ]]; then
            if [[ $mode == unique ]]; then
                printf '#define FILE_DIR .\n/obj/child_apple\n\ticon = \x27child_apple.dmi\x27\n' > "$d/$mode/child/c.dme"
                hdr=$'#define FILE_DIR OFF\n#define FILE_DIR .\n#include "child/c.dme"'
            else
                printf '/obj/child_apple\n\ticon = \x27child_apple.dmi\x27\n' > "$d/$mode/child/c.dme"
                hdr='#include "child/c.dme"'
            fi
            cat > "$d/$mode/p.dme" <<DM
$hdr
/obj/parent_apple
    icon = 'parent_apple.dmi'
/world
    visibility = 0
/world/New()
    var/obj/parent_apple/p = new
    var/obj/child_apple/c = new
    var/icon/Ip = icon(p.icon)
    var/icon/Ic = icon(c.icon)
    text2file("OUT=parent=[Ip.GetPixel(1, 1)]|child=[Ic.GetPixel(1, 1)]", "naptime.log")
    del(world)
DM
            rc=0; w6c_run_expect "$d/$mode" p.dme "OUT=parent=#00ff00|child=#ff0000" || rc=$?
            if (( rc == 2 )); then record ERROR "$mode: $w6c_err"; return; fi
            if (( rc != 0 )); then record FAIL "$mode: $w6c_err"; return; fi
        else
            if [[ $mode == nofd_collide ]]; then
                printf '/obj/child_apple\n\ticon = \x27apple.dmi\x27\n' > "$d/$mode/child/c.dme"
                hdr=$'#include "child/c.dme"\n/obj/parent_apple\n\ticon = \x27apple.dmi\x27'
            elif [[ $mode == reversed ]]; then
                printf '#define FILE_DIR .\n/obj/child_apple\n\ticon = \x27apple.dmi\x27\n' > "$d/$mode/child/c.dme"
                hdr=$'#define FILE_DIR OFF\n#define FILE_DIR .\n/obj/parent_apple\n\ticon = \x27apple.dmi\x27\n#include "child/c.dme"'
            else
                printf '#define FILE_DIR .\n/obj/child_apple\n\ticon = \x27apple.dmi\x27\n' > "$d/$mode/child/c.dme"
                hdr=$'#define FILE_DIR OFF\n#define FILE_DIR .\n#include "child/c.dme"\n/obj/parent_apple\n\ticon = \x27apple.dmi\x27'
            fi
            cat > "$d/$mode/p.dme" <<DM
$hdr
/world
    visibility = 0
/world/New()
    var/obj/parent_apple/p = new
    var/obj/child_apple/c = new
    var/icon/Ip = icon(p.icon)
    var/icon/Ic = icon(c.icon)
    text2file("OUT=parent=[Ip.GetPixel(1, 1)]|child=[Ic.GetPixel(1, 1)]", "naptime.log")
    del(world)
DM
            if [[ $mode == swapped ]]; then
                want="OUT=parent=#ff0000|child=#00ff00"
                xfail_want="OUT=parent=#ff0000|child=#ff0000"
            else
                want="OUT=parent=#00ff00|child=#ff0000"
                xfail_want="OUT=parent=#00ff00|child=#00ff00"
            fi
            cd "$d/$mode"
            compile p.dme
            rc=0; w6c_clean_compile p.dmb || rc=$?
            if (( rc == 2 )); then cd "$PROJ_HOME"; record ERROR "$mode: $w6c_err"; return; fi
            if (( rc != 0 )); then cd "$PROJ_HOME"; record FAIL "$mode: $w6c_err"; return; fi
            run_project_daemon p.dmb 30
            rc=0; check_daemon_marker '^OUT=' || rc=$?
            cd "$PROJ_HOME"
            if (( rc == 2 )); then record ERROR "$mode: $dd_err"; return; fi
            if (( rc != 0 )); then record FAIL "$mode: $dd_err"; return; fi
            got=$dd_marker
            if [[ $got == "$xfail_want" ]]; then
                xfail_hits=$((xfail_hits+1))
            elif [[ $got == "$want" ]]; then
                xpass_hits=$((xpass_hits+1))
            else
                record FAIL "$mode: unexpected '$got'"
                return
            fi
        fi
    done
    if (( xfail_hits == 4 )); then
        record XFAIL "parent apple.dmi overrides child apple.dmi"
    elif (( xpass_hits == 4 )); then
        record XPASS
    else
        record FAIL "mixed colliding outcomes (xfail=$xfail_hits xpass=$xpass_hits)"
    fi
}

check_lib_rsc_archive() {
    local d="$PROJ_ROOT/lib_rsc_archive"
    mkdir -p "$d/lib_src" "$d/use_via_lib" "$d/use_direct" "$d/use_absent"
    w6c_make_png "$d/lib_src/two.dmi" 2 1 "255,0,0" "0,0,255"
    printf 'var/lib_marker = \x27two.dmi\x27\n' > "$d/lib_src/lib.dme"
    cd "$d/lib_src"
    compile lib.dme
    local rc=0; w6c_clean_compile lib.dmb || rc=$?
    cd "$PROJ_HOME"
    if (( rc == 2 )); then record ERROR "lib build: $w6c_err"; return; fi
    if (( rc != 0 )) || [[ ! -s "$d/lib_src/lib.rsc" ]]; then record FAIL "lib.rsc not created"; return; fi

    # 1 & 2. Consumer including lib.rsc via library DM file and direct environment include
    cp "$d/lib_src/lib.rsc" "$d/use_via_lib/lib.rsc"
    cat > "$d/use_via_lib/lib_api.dm" <<'DM'
#include "lib.rsc"
/proc/lib_px()
    var/icon/I = icon('two.dmi')
    return "[I.Width()]x[I.Height()]:[I.GetPixel(1, 1)]:[I.GetPixel(2, 1)]"
DM
    cat > "$d/use_via_lib/use.dme" <<'DM'
#include "lib_api.dm"
/world
    visibility = 0
/world/New()
    text2file("OUT=[lib_px()]", "naptime.log")
    del(world)
DM
    cp "$d/lib_src/lib.rsc" "$d/use_direct/lib.rsc"
    cat > "$d/use_direct/use.dme" <<'DM'
#include "lib.rsc"
/world
    visibility = 0
/world/New()
    var/icon/I = icon('two.dmi')
    text2file("OUT=[I.Width()]x[I.Height()]:[I.GetPixel(1, 1)]:[I.GetPixel(2, 1)]", "naptime.log")
    del(world)
DM
    # 3. Absent archive control must fail compilation cleanly
    cat > "$d/use_absent/use.dme" <<'DM'
#include "missing.rsc"
/world
    visibility = 0
DM
    cd "$d/use_absent"
    compile use.dme
    if (( status == 124 || status >= 128 && status != 255 )); then
        cd "$PROJ_HOME"; record ERROR "absent: compiler exited $status"; return
    fi
    if [[ $status != 255 || -s use.dmb ]] ||
       ! match_diagnostics use '1 error, 0 warnings' 'use.dme:1:error: unable to open "missing.rsc".'; then
        cd "$PROJ_HOME"; record FAIL "absent archive not diagnosed as expected"; return
    fi
    cd "$PROJ_HOME"

    local mode bad_cache_hits=0 clean_hits=0 got expected_bad_diag
    for mode in use_via_lib use_direct; do
        if [[ $mode == use_via_lib ]]; then
            expected_bad_diag="lib_api.dm:3:error (bad_cache_file): 'two.dmi': file found only in .rsc"
        else
            expected_bad_diag="use.dme:5:error (bad_cache_file): 'two.dmi': file found only in .rsc"
        fi
        cd "$d/$mode"
        compile use.dme
        if (( status == 124 || status >= 128 && status != 255 )); then
            cd "$PROJ_HOME"; record ERROR "$mode: compiler exited $status"; return
        fi
        if [[ $status == 0 && -s use.dmb ]] && match_diagnostics use '0 errors, 0 warnings'; then
            clean_hits=$((clean_hits+1))
        elif [[ ( $status == 0 || $status == 255 ) && -s use.dmb ]] &&
           ALLOW_DMB_SAVE=1 match_diagnostics use '1 error, 0 warnings' "$expected_bad_diag"; then
            bad_cache_hits=$((bad_cache_hits+1))
        else
            cd "$PROJ_HOME"; record FAIL "$mode: unexpected compile outcome (status $status)"; return
        fi
        run_project_daemon use.dmb 30
        rc=0; check_daemon_marker '^OUT=' || rc=$?
        cd "$PROJ_HOME"
        if (( rc == 2 )); then record ERROR "$mode: $dd_err"; return; fi
        if (( rc != 0 )); then record FAIL "$mode: $dd_err"; return; fi
        got=$dd_marker
        if [[ $got != "OUT=2x1:#ff0000:#0000ff" ]]; then
            record FAIL "$mode: expected 'OUT=2x1:#ff0000:#0000ff' got '${got:-<missing>}'"
            return
        fi
    done
    if (( bad_cache_hits == 2 )); then
        record XFAIL "error (bad_cache_file): 'two.dmi': file found only in .rsc"
    elif (( clean_hits == 2 )); then
        record XPASS
    else
        record FAIL "mixed archive outcomes (bad_cache=$bad_cache_hits clean=$clean_hits)"
    fi
}

check_unicode_include_paths() {
    local d="$PROJ_ROOT/unicode_include_paths"
    mkdir -p "$d"
    local pdir ord sub rc=0
    for pdir in "ascii_dir" "пк"; do
        for ord in ab ba; do
            sub="$d/${pdir}_${ord}"
            mkdir -p "$sub/sub" || { record UNAVAILABLE "filesystem rejected non-ASCII path"; return; }
            w6c_make_png "$sub/red.dmi" 1 1 "255,0,0"
            printf '/proc/w6c_a()\n\treturn "A"\n' > "$sub/a.dm"
            printf '/proc/w6c_b()\n\treturn "B"\n' > "$sub/sub/b.dm"
            printf 'S_OK' > "$sub/sentinel.txt"
            if [[ $ord == ab ]]; then
                printf '#include "a.dm"\n#include "sub/b.dm"\n' > "$sub/proj.dme"
            else
                printf '#include "sub/b.dm"\n#include "a.dm"\n' > "$sub/proj.dme"
            fi
            cat >> "$sub/proj.dme" <<'DM'
/world
    visibility = 0
/world/New()
    var/icon/I = icon('red.dmi')
    text2file("OUT=[w6c_a()]|[w6c_b()]|[I.GetPixel(1, 1)]|[file2text("sentinel.txt")]", "naptime.log")
    del(world)
DM
            rc=0; w6c_run_expect "$sub" proj.dme "OUT=A|B|#ff0000|S_OK" || rc=$?
            if (( rc == 2 )); then record ERROR "${pdir}/${ord}: $w6c_err"; return; fi
            if (( rc != 0 )); then record FAIL "${pdir}/${ord}: $w6c_err"; return; fi
        done
    done
    record PASS
}

check_linux_dir_resource_collision() {
    if [[ $platform != linux ]]; then
        record UNAVAILABLE "requires Linux"
        return
    fi
    local d="$PROJ_ROOT/linux_dir_resource_collision"
    local kind rc=0
    for kind in mob other; do
        mkdir -p "$d/$kind/$kind"
        w6c_make_png "$d/$kind/mob.dmi" 1 1 "255,0,0"
        cat > "$d/$kind/p.dme" <<'DM'
#define FILE_DIR .
/world
    visibility = 0
/world/New()
    var/icon/I = icon('mob.dmi')
    text2file("OUT=[I.GetPixel(1, 1)]", "naptime.log")
    del(world)
DM
        rc=0; w6c_run_expect "$d/$kind" p.dme "OUT=#ff0000" || rc=$?
        if (( rc == 2 )); then record ERROR "$kind: $w6c_err"; return; fi
        if (( rc != 0 )); then record FAIL "$kind: $w6c_err"; return; fi
    done
    record PASS
}

check_legacy_cp1252_a9() {
    local d="$PROJ_ROOT/legacy_cp1252_a9"
    mkdir -p "$d"
    "$PY" - "$d/enc.dme" <<'PY'
import sys
open(sys.argv[1], "wb").write(
    b'/world\n\tvisibility = 0\n/world/New()\n'
    b'\tvar/s_a9 = "\xa9"\n\tvar/u_a9 = "\xc2\xa9"\n'
    b'\ttext2file("OUT=[text2ascii_char(s_a9,1)]|[s_a9==u_a9]", "naptime.log")\n'
    b'\tdel(world)\n'
)
PY
    local rc=0
    w6c_run_expect "$d" enc.dme "OUT=169|1" || rc=$?
    if (( rc == 2 )); then record ERROR "$w6c_err"; return; fi
    if (( rc != 0 )); then record FAIL "$w6c_err"; return; fi
    record PASS
}

check_legacy_western_e9() {
    local d="$PROJ_ROOT/legacy_western_e9"
    mkdir -p "$d"
    local western_locale=""
    if [[ $platform == windows ]]; then
        if ! "$PY" -c 'import ctypes, sys; sys.exit(0 if ctypes.windll.kernel32.GetACP() == 1252 else 1)' >/dev/null 2>&1; then
            record UNAVAILABLE "requires CP1252 active code page"
            return
        fi
    else
        western_locale=$(locale -a 2>/dev/null | grep -iEm1 '^(en_US|C|fr_FR|de_DE|es_ES)\.(iso8859-?1|cp1252)$' || true)
        if [[ -z $western_locale ]]; then
            record UNAVAILABLE "requires Western single-byte locale (ISO-8859-1/CP1252)"
            return
        fi
    fi
    "$PY" - "$d/enc.dme" <<'PY'
import sys
open(sys.argv[1], "wb").write(
    b'/world\n\tvisibility = 0\n/world/New()\n'
    b'\tvar/s_e9 = "\xe9"\n\tvar/u_e9 = "\xc3\xa9"\n'
    b'\ttext2file("OUT=[text2ascii_char(s_e9,1)]|[s_e9==u_e9]", "naptime.log")\n'
    b'\tdel(world)\n'
)
PY
    local rc=0
    if [[ -n $western_locale ]]; then
        LC_ALL="$western_locale" w6c_run_expect "$d" enc.dme "OUT=233|1" || rc=$?
    else
        w6c_run_expect "$d" enc.dme "OUT=233|1" || rc=$?
    fi
    if (( rc == 2 )); then record ERROR "$w6c_err"; return; fi
    if (( rc != 0 )); then record FAIL "$w6c_err"; return; fi
    record PASS
}

check_override_before_def_paired() {
    local d="$PROJ_ROOT/override_before_def_paired"
    mkdir -p "$d/without" "$d/with"
    cat > "$d/without/p.dme" <<'DM'
/datum/ovr
    f()
        return 1
/datum/ovr/proc/f()
    return 2
/world
    visibility = 0
/world/New()
    var/datum/ovr/b = new
    text2file("OUT=[b.f()]", "naptime.log")
    del(world)
DM
    cat > "$d/with/p.dme" <<'DM'
/datum/ovr
    proc/unrelated()
        return 0
    f()
        return 1
/datum/ovr/proc/f()
    return 2
/world
    visibility = 0
/world/New()
    var/datum/ovr/b = new
    text2file("OUT=[b.f()]", "naptime.log")
    del(world)
DM
    local w_without w_with out_without out_with rc=0
    cd "$d/without"
    compile p.dme
    if (( status == 124 || status >= 128 && status != 255 )); then cd "$PROJ_HOME"; record ERROR "without: compiler exited $status"; return; fi
    if [[ $status == 0 && -s p.dmb ]] &&
       match_diagnostics p '0 errors, 2 warnings' \
           'p.dme:2:warning (override_before_def): f: procedure override precedes definition' \
           'p.dme:4:warning (override_before_def): f: definition is here'; then
        w_without=2
    elif [[ $status == 0 && -s p.dmb ]] && match_diagnostics p '0 errors, 0 warnings'; then
        w_without=0
    else
        cd "$PROJ_HOME"; record FAIL "without: unexpected compile outcome (status $status)"; return
    fi
    run_project_daemon p.dmb 30
    rc=0; check_daemon_marker '^OUT=' || rc=$?
    cd "$PROJ_HOME"
    if (( rc == 2 )); then record ERROR "without: $dd_err"; return; fi
    if (( rc != 0 )); then record FAIL "without: $dd_err"; return; fi
    out_without=$dd_marker

    cd "$d/with"
    compile p.dme
    if (( status == 124 || status >= 128 && status != 255 )); then cd "$PROJ_HOME"; record ERROR "with: compiler exited $status"; return; fi
    if [[ $status == 0 && -s p.dmb ]] && match_diagnostics p '0 errors, 0 warnings'; then
        w_with=0
    elif [[ $status == 0 && -s p.dmb ]] &&
       match_diagnostics p '0 errors, 2 warnings' \
           'p.dme:5:warning (override_before_def): f: procedure override precedes definition' \
           'p.dme:7:warning (override_before_def): f: definition is here'; then
        w_with=2
    else
        cd "$PROJ_HOME"; record FAIL "with: unexpected compile outcome (status $status)"; return
    fi
    run_project_daemon p.dmb 30
    rc=0; check_daemon_marker '^OUT=' || rc=$?
    cd "$PROJ_HOME"
    if (( rc == 2 )); then record ERROR "with: $dd_err"; return; fi
    if (( rc != 0 )); then record FAIL "with: $dd_err"; return; fi
    out_with=$dd_marker

    if [[ $out_without == "$out_with" && $w_without == "$w_with" && ( $out_without == "OUT=1" || $out_without == "OUT=2" ) ]]; then
        record XPASS
    elif [[ $out_without == "OUT=2" && $out_with == "OUT=1" && $w_without == 2 && $w_with == 0 ]]; then
        record XFAIL "unrelated proc suppresses override_before_def warnings ($w_without vs $w_with) and flips return ($out_without vs $out_with)"
    else
        record FAIL "unexpected paired override outcome: without=($w_without,$out_without) with=($w_with,$out_with)"
    fi
}

check_nested_raw_bracket_runtime() {
    local d="$PROJ_ROOT/nested_raw_bracket_runtime"
    mkdir -p "$d"
    cat > "$d/p.dme" <<'DM'
/world
    visibility = 0
/world/New()
    var/s = "["]"]"
    text2file("OUT=[length(s)]:[text2ascii(s,1)]", "naptime.log")
    del(world)
DM
    cd "$d"
    compile p.dme
    if (( status == 124 || status >= 128 && status != 255 )); then
        cd "$PROJ_HOME"; record ERROR "compiler exited $status"; return
    fi
    if [[ $status == 255 && ! -s p.dmb ]] &&
       match_diagnostics_ordered p '3 errors, 0 warnings' \
           'p.dme:4:error: unterminated text (expecting ")' \
           'p.dme:4:error: ]: expected }' \
           'p.dme:4:error: location of top-most unmatched {'; then
        cd "$PROJ_HOME"
        record XFAIL 'p.dme:4:error: unterminated text (expecting ")'
        return
    fi
    if [[ $status == 0 && -s p.dmb ]] && match_diagnostics p '0 errors, 0 warnings'; then
        run_project_daemon p.dmb 30
        local rc=0
        check_daemon_marker '^OUT=' || rc=$?
        cd "$PROJ_HOME"
        if (( rc == 2 )); then record ERROR "$dd_err"; return; fi
        if (( rc != 0 )); then record FAIL "$dd_err"; return; fi
        if [[ $dd_marker == "OUT=1:93" ]]; then
            record XPASS
        else
            record FAIL "accepted nested raw bracket produced '${dd_marker:-<missing>}' instead of OUT=1:93"
        fi
        return
    fi
    cd "$PROJ_HOME"
    record FAIL "unexpected compile status $status for nested raw bracket"
}

check_comparison_controls() {
    local d="$PROJ_ROOT/comparison_controls"
    mkdir -p "$d/c98056_src" "$d/c98056_ren" "$d/c2552825_plain" "$d/c2552825_esc" "$d/c2552825_nested"
    cat > "$d/c98056_src/p.dme" <<'DM'
/datum/t
    var/val = 10
    proc/f()
        var/early = src.val
        var/val = 20
        return "[early],[val],[src.val]"
/world
    visibility = 0
/world/New()
    var/datum/t/x = new
    text2file("OUT=[x.f()]", "naptime.log")
    del(world)
DM
    cat > "$d/c98056_ren/p.dme" <<'DM'
/datum/t
    var/val = 10
    proc/f()
        var/early = val
        var/val2 = 20
        return "[early],[val2],[src.val]"
/world
    visibility = 0
/world/New()
    var/datum/t/x = new
    text2file("OUT=[x.f()]", "naptime.log")
    del(world)
DM
    cat > "$d/c2552825_plain/p.dme" <<'DM'
/world
    visibility = 0
/world/New()
    var/s = "]"
    text2file("OUT=[length(s)]:[text2ascii(s,1)]", "naptime.log")
    del(world)
DM
    cat > "$d/c2552825_esc/p.dme" <<'DM'
/world
    visibility = 0
/world/New()
    var/s = "\]"
    text2file("OUT=[length(s)]:[text2ascii(s,1)]", "naptime.log")
    del(world)
DM
    cat > "$d/c2552825_nested/p.dme" <<'DM'
/world
    visibility = 0
/world/New()
    var/s = "["\]"]"
    text2file("OUT=[length(s)]:[text2ascii(s,1)]", "naptime.log")
    del(world)
DM
    local pair sub want rc=0
    for pair in "c98056_src|OUT=10,20,10" "c98056_ren|OUT=10,20,10" "c2552825_plain|OUT=1:93" "c2552825_esc|OUT=1:93" "c2552825_nested|OUT=1:93"; do
        sub=${pair%%|*}
        want=${pair#*|}
        rc=0; w6c_run_expect_log "$d/$sub" p.dme "$want" || rc=$?
        if (( rc == 2 )); then record ERROR "$sub: $w6c_err"; return; fi
        if (( rc != 0 )); then record FAIL "$sub: $w6c_err"; return; fi
    done
    record PASS
}

check_keyword_type_path_controls() {
    local d="$PROJ_ROOT/keyword_type_path_controls"
    local kw rc=0
    # Safe inherited controls on both keyword and suffixed paths; full override/newproc controls on suffixed paths only
    for kw in global static global_x static_x; do
        mkdir -p "$d/${kw}_inh" "$d/${kw}_mid"
        cat > "$d/${kw}_inh/p.dme" <<DM
/obj/proc/base_ref()
    return src
/obj/$kw
    name = "$kw"
/world
    visibility = 0
/world/New()
    var/obj/a = new /obj/$kw
    var/obj/b = new /obj/$kw
    text2file("OUT=[a.type]|[b.type]|[a.name]|[a != b]|[a.base_ref() == a]|[b.base_ref() == b]|[a.base_ref() != b]", "naptime.log")
    del(world)
DM
        rc=0; w6c_run_expect "$d/${kw}_inh" p.dme "OUT=/obj/$kw|/obj/$kw|$kw|1|1|1|1" || rc=$?
        if (( rc == 2 )); then record ERROR "${kw}_inh: $w6c_err"; return; fi
        if (( rc != 0 )); then record FAIL "${kw}_inh: $w6c_err"; return; fi

        cat > "$d/${kw}_mid/p.dme" <<DM
/obj/proc/base_ref()
    return src
/obj/without_proc_override/$kw
/world
    visibility = 0
/world/New()
    var/obj/a = new /obj/without_proc_override/$kw
    var/obj/b = new /obj/without_proc_override/$kw
    text2file("OUT=[a.type]|[b.type]|[a != b]|[a.base_ref() == a]|[b.base_ref() == b]|[a.base_ref() != b]", "naptime.log")
    del(world)
DM
        rc=0; w6c_run_expect "$d/${kw}_mid" p.dme "OUT=/obj/without_proc_override/$kw|/obj/without_proc_override/$kw|1|1|1|1" || rc=$?
        if (( rc == 2 )); then record ERROR "${kw}_mid: $w6c_err"; return; fi
        if (( rc != 0 )); then record FAIL "${kw}_mid: $w6c_err"; return; fi

        if [[ $kw == *_x ]]; then
            mkdir -p "$d/${kw}_ovr" "$d/${kw}_subinh" "$d/${kw}_new"
            cat > "$d/${kw}_ovr/p.dme" <<DM
/obj/proc/self_ref()
    return null
/obj/$kw
    self_ref()
        return src
/obj/$kw/sub
    self_ref()
        return src
/world
    visibility = 0
/world/New()
    var/obj/a = new /obj/$kw
    var/obj/b = new /obj/$kw/sub
    text2file("OUT=[a.self_ref() == a]|[b.self_ref() == b]|[a.self_ref() != b]", "naptime.log")
    del(world)
DM
            rc=0; w6c_run_expect "$d/${kw}_ovr" p.dme "OUT=1|1|1" || rc=$?
            if (( rc == 2 )); then record ERROR "${kw}_ovr: $w6c_err"; return; fi
            if (( rc != 0 )); then record FAIL "${kw}_ovr: $w6c_err"; return; fi

            cat > "$d/${kw}_subinh/p.dme" <<DM
/obj/proc/self_ref()
    return null
/obj/$kw
    self_ref()
        return src
/obj/$kw/sub
/world
    visibility = 0
/world/New()
    var/obj/a = new /obj/$kw/sub
    var/obj/b = new /obj/$kw/sub
    text2file("OUT=[a.self_ref() == a]|[b.self_ref() == b]|[a.self_ref() != b]", "naptime.log")
    del(world)
DM
            rc=0; w6c_run_expect "$d/${kw}_subinh" p.dme "OUT=1|1|1" || rc=$?
            if (( rc == 2 )); then record ERROR "${kw}_subinh: $w6c_err"; return; fi
            if (( rc != 0 )); then record FAIL "${kw}_subinh: $w6c_err"; return; fi

            cat > "$d/${kw}_new/p.dme" <<DM
/obj/$kw
    proc/mine()
        return src
/world
    visibility = 0
/world/New()
    var/obj/$kw/a = new
    var/obj/b = new /obj/$kw
    text2file("OUT=[a.mine() == a]|[b:mine() == b]|[a.mine() != b]", "naptime.log")
    del(world)
DM
            rc=0; w6c_run_expect "$d/${kw}_new" p.dme "OUT=1|1|1" || rc=$?
            if (( rc == 2 )); then record ERROR "${kw}_new: $w6c_err"; return; fi
            if (( rc != 0 )); then record FAIL "${kw}_new: $w6c_err"; return; fi
        fi
    done
    record PASS
}

check_keyword_type_path_unsafe_calls() {
    local d="$PROJ_ROOT/keyword_type_path_unsafe_calls"
    local kw shape sub compiled=0 rejected=0
    local -a compiled_dirs=()
    for kw in global static; do
        mkdir -p "$d/${kw}_ovr" "$d/${kw}_subinh" "$d/${kw}_newdyn"
        cat > "$d/${kw}_ovr/p.dme" <<DM
/obj/proc/self_ref()
    return null
/obj/$kw
    self_ref()
        return src
/world
    visibility = 0
/world/New()
    var/obj/a = new /obj/$kw
    var/obj/b = new /obj/$kw
    text2file("OUT=[a.self_ref() == a]|[b.self_ref() == b]|[a.self_ref() != b]", "naptime.log")
    del(world)
DM
        cat > "$d/${kw}_subinh/p.dme" <<DM
/obj/proc/self_ref()
    return null
/obj/$kw
    self_ref()
        return src
/obj/$kw/sub
/world
    visibility = 0
/world/New()
    var/obj/a = new /obj/$kw/sub
    var/obj/b = new /obj/$kw/sub
    text2file("OUT=[a.self_ref() == a]|[b.self_ref() == b]|[a.self_ref() != b]", "naptime.log")
    del(world)
DM
        cat > "$d/${kw}_newdyn/p.dme" <<DM
/obj/$kw
    proc/mine()
        return src
/world
    visibility = 0
/world/New()
    var/obj/a = new /obj/$kw
    var/obj/b = new /obj/$kw
    text2file("OUT=[a:mine() == a]|[b:mine() == b]|[a:mine() != b]", "naptime.log")
    del(world)
DM
        for shape in ovr subinh newdyn; do
            sub="$d/${kw}_${shape}"
            local decl_line=3
            if [[ $shape == newdyn ]]; then decl_line=1; fi
            cd "$sub"
            compile p.dme
            if (( status == 124 || status >= 128 && status != 255 )); then
                cd "$PROJ_HOME"; record ERROR "${kw}_${shape}: compiler exited $status"; return
            fi
            if [[ $status == 0 && -s p.dmb ]] && match_diagnostics p '0 errors, 0 warnings'; then
                compiled=$((compiled+1))
                compiled_dirs+=("${kw}_${shape}")
            elif [[ $status == 255 && ! -s p.dmb ]] &&
               match_diagnostics_re p '1 error, 0 warnings' "^p\\.dme:${decl_line}:error: (/obj/${kw}|${kw}): (reserved word|invalid type( name| path)?|invalid path|cannot define|syntax error)$"; then
                rejected=$((rejected+1))
            else
                cd "$PROJ_HOME"; record FAIL "${kw}_${shape}: unexpected compile outcome (status $status)"; return
            fi
            cd "$PROJ_HOME"
        done
    done
    if (( rejected == 6 )); then
        record PASS
        return
    fi
    if (( number <= 1694 )); then
        record SKIP "unsafe keyword type-path runtime calls on 515.1637 through 516.1694 ($compiled compiled, $rejected rejected)"
        return
    fi
    local name rc=0
    for name in "${compiled_dirs[@]}"; do
        cd "$d/$name"
        run_project_daemon p.dmb 30
        rc=0; check_daemon_marker '^OUT=' || rc=$?
        cd "$PROJ_HOME"
        if (( rc == 2 )); then record ERROR "$name: $dd_err"; return; fi
        if (( rc != 0 )); then record FAIL "$name: $dd_err"; return; fi
        if [[ $dd_marker != "OUT=1|1|1" ]]; then
            record FAIL "$name: expected OUT=1|1|1 got '${dd_marker:-<missing>}'"
            return
        fi
    done
    record PASS
}

check_unique_strings_limit() {
    local d="$PROJ_ROOT/unique_strings_limit"
    local variant count rc=0
    for variant in small large; do
        mkdir -p "$d/$variant"
        if [[ $variant == small ]]; then count=2; else count=656; fi
        "$PY" - "$d/$variant/p.dme" "$count" <<'PY'
import sys
out_path, procs = sys.argv[1], int(sys.argv[2])
lines = []
for p_i in range(procs):
    lines.append(f"/proc/str_p{p_i}()")
    lines.append("\tvar/first_s")
    lines.append("\tvar/last_s")
    for j in range(100):
        idx = p_i * 100 + j
        if j == 0:
            lines.append(f'\tfirst_s = "u65k_{idx}"')
        else:
            lines.append(f'\tlast_s = "u65k_{idx}"')
    lines.append('\treturn "[first_s]|[last_s]"')
last_p = procs - 1
lines.append(
    f'/world\n\tvisibility = 0\n/world/New()\n'
    f'\tvar/v_a = 11\n\tvar/v_b = 22\n'
    f'\ttext2file("OUT=[str_p0()]|[str_p{last_p}()]|[v_a + v_b]", "naptime.log")\n'
    f'\tdel(world)\n'
)
open(out_path, "w", encoding="utf-8").write("\n".join(lines) + "\n")
PY
        local want
        if [[ $variant == small ]]; then
            want="OUT=u65k_0|u65k_99|u65k_100|u65k_199|33"
        else
            want="OUT=u65k_0|u65k_99|u65k_65500|u65k_65599|33"
        fi
        rc=0; w6c_run_expect "$d/$variant" p.dme "$want" 45 || rc=$?
        if (( rc == 2 )); then record ERROR "$variant: $w6c_err"; return; fi
        if (( rc != 0 )); then record FAIL "$variant: $w6c_err"; return; fi
    done
    record PASS
}

check_list_initializers_limit() {
    if [[ $platform == windows ]] && (( number <= 1694 )); then
        record SKIP "compiler crashes above 65535 list initializers on Windows 515.1637 through 516.1694"
        return
    fi
    local d="$PROJ_ROOT/list_initializers_limit"
    local twin per_datum rc=0
    for twin in below_notail below_tail above_notail above_tail; do
        mkdir -p "$d/$twin"
        if [[ $twin == below_* ]]; then per_datum=65; else per_datum=66; fi
        "$PY" - "$d/$twin/p.dme" "$per_datum" "$twin" <<'PY'
import sys
out_path, per_datum, twin = sys.argv[1], int(sys.argv[2]), sys.argv[3]
with_tail = twin.endswith("_tail")
lines = []
for g in range(1000):
    lines.append(f"/datum/g{g}")
    for j in range(per_datum):
        lines.append(f"\tvar/list/l{j} = list({g * per_datum + j})")
lines.append('/datum/gl_parent\n\tvar/val = "parent"')
if with_tail:
    lines.append('/datum/gl_parent/child\n\tval = "child"\n\tvar/list/tail = list(99)')
    check_line = '\ttext2file("OUT=[c.val]|[c.tail[1]]|[last.l0[1]]|[last.l' + str(per_datum - 1) + '[1]]", "naptime.log")'
else:
    lines.append('/datum/gl_parent/child\n\tval = "child"')
    check_line = '\ttext2file("OUT=[c.val]|none|[last.l0[1]]|[last.l' + str(per_datum - 1) + '[1]]", "naptime.log")'
lines.append('/world\n\tvisibility = 0\n/world/New()\n\tvar/datum/gl_parent/child/c = new\n\tvar/datum/g999/last = new\n' + check_line + '\n\tdel(world)\n')
open(out_path, "w", encoding="utf-8").write("\n".join(lines) + "\n")
PY
        local want
        case $twin in
            below_notail) want="OUT=child|none|64935|64999" ;;
            below_tail)   want="OUT=child|99|64935|64999" ;;
            above_notail) want="OUT=child|none|65934|65999" ;;
            above_tail)   want="OUT=child|99|65934|65999" ;;
        esac
        rc=0; COMPILE_TIMEOUT=90 w6c_run_expect "$d/$twin" p.dme "$want" 45 || rc=$?
        if (( rc == 2 )); then record ERROR "$twin: $w6c_err"; return; fi
        if (( rc != 0 )); then record FAIL "$twin: $w6c_err"; return; fi
    done
    record PASS
}

check_map_rows_limit() {
    local d="$PROJ_ROOT/map_rows_limit"
    local variant rc=0
    for variant in small large; do
        mkdir -p "$d/$variant"
        "$PY" - "$d/$variant" "$variant" <<'PY'
import os, sys
d, variant = sys.argv[1], sys.argv[2]
if variant == "small":
    z_max, y_max, bound_row = 1, 16, 8
else:
    z_max, y_max, bound_row = 257, 256, 65537
total = z_max * y_max
with open(os.path.join(d, "rows.dmm"), "w", encoding="utf-8") as f:
    f.write('"a" = (/turf/t_first)\n"b" = (/turf/t_mid)\n"c" = (/turf/t_bound)\n"d" = (/turf/t_last)\n\n')
    row_idx = 0
    for z in range(1, z_max + 1):
        f.write(f'(1,1,{z}) = {{"\n')
        for y in range(y_max):
            row_idx += 1
            if row_idx == 1:
                ch = "a"
            elif row_idx == bound_row:
                ch = "c"
            elif row_idx == total:
                ch = "d"
            else:
                ch = "b"
            f.write(ch + "\n")
        f.write('"}\n')
if variant == "small":
    bx, by, bz = 1, y_max - bound_row + 1, 1
else:
    bx, by, bz = 1, y_max, z_max
with open(os.path.join(d, "p.dme"), "w", encoding="utf-8") as f:
    f.write(
        '#include "rows.dmm"\n/turf/t_first\n/turf/t_mid\n/turf/t_bound\n/turf/t_last\n'
        '/world\n\tvisibility = 0\n/world/New()\n'
        f'\tvar/turf/t1 = locate(1,{y_max},1)\n'
        f'\tvar/turf/t2 = locate({bx},{by},{bz})\n'
        f'\tvar/turf/t3 = locate(1,1,{z_max})\n'
        '\ttext2file("OUT=[t1.type]|[t2.type]|[t3.type]", "naptime.log")\n'
        '\tdel(world)\n'
    )
PY
        rc=0; w6c_run_expect "$d/$variant" p.dme "OUT=/turf/t_first|/turf/t_bound|/turf/t_last" 45 || rc=$?
        if (( rc == 2 )); then record ERROR "$variant: $w6c_err"; return; fi
        if (( rc != 0 )); then record FAIL "$variant: $w6c_err"; return; fi
    done
    record PASS
}

select_case compiler/projects/xml_output "1936045 1953312" && check_xml_output
select_case compiler/projects/xml_list_override 2704045 && check_xml_list_override
select_case compiler/projects/mdme_and_skin 2917046 && check_mdme_and_skin
select_case compiler/projects/const_mixed_add 2579500 && check_const_mixed_add
select_case compiler/projects/subproject_icon_collision 2017307 && check_subproject_icon_collision
select_case compiler/projects/lib_rsc_archive 2242515 && check_lib_rsc_archive
select_case compiler/projects/unicode_include_paths "2546187 2547931" && check_unicode_include_paths
select_case compiler/projects/linux_dir_resource_collision 2762922 && check_linux_dir_resource_collision
select_case compiler/projects/legacy_cp1252_a9 2521627 && check_legacy_cp1252_a9
select_case compiler/projects/legacy_western_e9 2518439 && check_legacy_western_e9
select_case compiler/projects/override_before_def_paired 2441385 && check_override_before_def_paired
select_case compiler/projects/nested_raw_bracket_runtime 2552825 && check_nested_raw_bracket_runtime
select_case compiler/projects/comparison_controls "98056 2552825" && check_comparison_controls
select_case compiler/projects/keyword_type_path_controls 2588075 && check_keyword_type_path_controls
select_case compiler/projects/keyword_type_path_unsafe_calls 2588075 && check_keyword_type_path_unsafe_calls
select_case compiler/projects/unique_strings_limit 1315764 && check_unique_strings_limit
select_case compiler/projects/list_initializers_limit 2580022 && check_list_initializers_limit
check_global_string_literal_bytes() {
    local d="$PROJ_ROOT/global_string_literal_bytes"
    mkdir -p "$d/unique_quoted" "$d/unique_brace" "$d/repeated_brace"
    cat > "$d/unique_quoted/p.dme" <<'DM'
var/test1 = "asdf"
/world
    visibility = 0
/world/New()
    text2file("OUT=[length(test1)]:[text2ascii(test1,1)],[text2ascii(test1,2)],[text2ascii(test1,3)],[text2ascii(test1,4)]", "naptime.log")
    del(world)
DM
    cat > "$d/unique_brace/p.dme" <<'DM'
var/test1 = {"qwer"}
/world
    visibility = 0
/world/New()
    text2file("OUT=[length(test1)]:[text2ascii(test1,1)],[text2ascii(test1,2)],[text2ascii(test1,3)],[text2ascii(test1,4)]", "naptime.log")
    del(world)
DM
    cat > "$d/repeated_brace/p.dme" <<'DM'
var/test1 = {"zxcv"}
var/test2 = {"zxcv"}
/world
    visibility = 0
/world/New()
    text2file("OUT=[length(test1)]:[text2ascii(test1,1)],[text2ascii(test1,2)],[text2ascii(test1,3)],[text2ascii(test1,4)]|[length(test2)]:[text2ascii(test2,1)],[text2ascii(test2,2)],[text2ascii(test2,3)],[text2ascii(test2,4)]", "naptime.log")
    del(world)
DM
    local pair sub want rc=0
    for pair in \
        "unique_quoted|OUT=4:97,115,100,102" \
        "unique_brace|OUT=4:113,119,101,114" \
        "repeated_brace|OUT=4:122,120,99,118|4:122,120,99,118"; do
        sub=${pair%%|*}
        want=${pair#*|}
        rc=0; w6c_run_expect_log "$d/$sub" p.dme "$want" || rc=$?
        if (( rc == 2 )); then record ERROR "$sub: $w6c_err"; return; fi
        if (( rc != 0 )); then record FAIL "$sub: $w6c_err"; return; fi
    done
    record PASS
}

check_mixed_indent_entered() {
    local d="$PROJ_ROOT/mixed_indent_entered"
    mkdir -p "$d/blank_above" "$d/stmt_above"
    "$PY" - "$d" <<'PY'
import os, sys
d = sys.argv[1]
open(os.path.join(d, "blank_above", "p.dme"), "wb").write(
    b"/world\n\tvisibility = 0\n/world/New()\n\tvar/list/m = list()\n\tif(1)\n\t\tm += \"a\"\n\n \t\tm += \"b\"\n\tm += \"c\"\n\ttext2file(\"OUT=[m.Join(\",\")]\", \"naptime.log\")\n\tdel(world)\n"
)
open(os.path.join(d, "stmt_above", "p.dme"), "wb").write(
    b"/world\n\tvisibility = 0\n/world/New()\n\tvar/list/m = list()\n\tif(1)\n\t\tm += \"a\"\n\t\tm += \"a2\"\n \t\tm += \"b\"\n\tm += \"c\"\n\ttext2file(\"OUT=[m.Join(\",\")]\", \"naptime.log\")\n\tdel(world)\n"
)
PY
    local pair sub want rc=0
    for pair in "blank_above|OUT=a,b,c" "stmt_above|OUT=a,a2,b,c"; do
        sub=${pair%%|*}
        want=${pair#*|}
        cd "$d/$sub"
        compile p.dme
        if (( status == 124 || status >= 128 && status != 255 )); then
            cd "$PROJ_HOME"; record ERROR "$sub: compiler exited $status"; return
        fi
        if [[ $status == 255 && ! -s p.dmb ]] &&
           match_diagnostics_re p '1 error, 0 warnings' '^p\.dme:8:error: (inconsistent indentation|bad indentation|mixed (spaces and tabs|indentation))$'; then
            cd "$PROJ_HOME"
            continue
        fi
        if [[ $status == 0 && -s p.dmb ]] && match_diagnostics p '0 errors, 0 warnings'; then
            run_project_daemon p.dmb 30
            rc=0; check_naptime_log_marker '^OUT=' "$want" . || rc=$?
            cd "$PROJ_HOME"
            if (( rc == 2 )); then record ERROR "$sub: $dd_err"; return; fi
            if (( rc != 0 )); then record FAIL "$sub: $dd_err"; return; fi
            continue
        fi
        cd "$PROJ_HOME"
        record FAIL "$sub: unexpected compile outcome (status $status)"
        return
    done
    record PASS
}

check_macro_chain_variants() {
    local d="$PROJ_ROOT/macro_chain_variants"
    mkdir -p "$d/bare" "$d/quoted"
    cat > "$d/bare/p.dme" <<'DM'
#define CONCAT(A, B) A##B
#define _APPLY(x) "[x]", _APPLY
#define _APPLY_END
#define INVOKE(SEQ) CONCAT(_APPLY##SEQ, _END)
/world
    visibility = 0
/world/New()
    var/a = "a"
    var/b = "b"
    var/list/out = list(INVOKE((1)(2)(a)(b)))
    text2file("OUT=[out.len]:[out.Join(",")]:[istext(out[1])][istext(out[2])][istext(out[3])][istext(out[4])]", "naptime.log")
    del(world)
DM
    cat > "$d/quoted/p.dme" <<'DM'
#define CONCAT(A, B) A##B
#define _APPLY(x) "[x]", _APPLY
#define _APPLY_END
#define INVOKE(SEQ) CONCAT(_APPLY##SEQ, _END)
/world
    visibility = 0
/world/New()
    var/list/out = list(INVOKE((1)(2)("a")("b")))
    text2file("OUT=[out.len]:[out.Join(",")]:[istext(out[1])][istext(out[2])][istext(out[3])][istext(out[4])]", "naptime.log")
    del(world)
DM
    local sub xfail_hits=0 xpass_hits=0 rc=0 err_line brace_line
    for sub in bare quoted; do
        if [[ $sub == bare ]]; then err_line=10; brace_line=8; else err_line=8; brace_line=8; fi
        cd "$d/$sub"
        compile p.dme
        if (( status == 124 || status >= 128 && status != 255 )); then
            cd "$PROJ_HOME"; record ERROR "$sub: compiler exited $status"; return
        fi
        if [[ $status == 255 && ! -s p.dmb ]] &&
           match_diagnostics p '4 errors, 0 warnings' \
               "p.dme:${err_line}:error: _END: missing comma ',' or right-paren ')'" \
               "p.dme:${err_line}:error: _END: expected end of statement" \
               "p.dme:${err_line}:error: ): expected }" \
               "p.dme:${brace_line}:error: location of top-most unmatched {"; then
            xfail_hits=$((xfail_hits+1))
            cd "$PROJ_HOME"
            continue
        fi
        if [[ $status == 0 && -s p.dmb ]] && match_diagnostics p '0 errors, 0 warnings'; then
            run_project_daemon p.dmb 30
            rc=0; check_naptime_log_marker '^OUT=' "OUT=4:1,2,a,b:1111" . || rc=$?
            cd "$PROJ_HOME"
            if (( rc == 2 )); then record ERROR "$sub: $dd_err"; return; fi
            if (( rc != 0 )); then record FAIL "$sub: $dd_err"; return; fi
            xpass_hits=$((xpass_hits+1))
            continue
        fi
        cd "$PROJ_HOME"
        record FAIL "$sub: unexpected compile outcome (status $status)"
        return
    done
    if (( xfail_hits == 2 )); then
        record XFAIL "_END: missing comma ',' or right-paren ')'"
    elif (( xpass_hits == 2 )); then
        record XPASS
    else
        record FAIL "mixed macro_chain outcomes (xfail=$xfail_hits xpass=$xpass_hits)"
    fi
}

select_case compiler/projects/map_rows_limit 2429224 && check_map_rows_limit
select_case compiler/projects/global_string_literal_bytes 2766027 && check_global_string_literal_bytes
select_case compiler/projects/mixed_indent_entered 2970135 && check_mixed_indent_entered
select_case compiler/projects/macro_chain_variants 2976632 && check_macro_chain_variants
finish_checks
