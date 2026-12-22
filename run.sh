#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")"

usage() {
    cat <<'HELP'
Run naptime in a temporary directory.

./run.sh [options]
  -h, --help            Show this help and exit.
  --suite NAME          Run an isolated suite instead of the main suite.
                        Use diagnostics, progress, compiler_projects, or a .dme name in isolated/.
  --client              Run automated Dream Seeker client suites in client/ under Wine and Xvfb.
  --client-isolated     Run supervised isolated client units listed in client/isolated/manifest.json (requires --client).
  --client-suite NAME   Run a single automated client suite or isolated unit stem (requires --client).
  --interactive         Run manual Dream Seeker trials in client/interactive.dme (requires --client).
  --build VERSION       Run a build listed in builds.txt using BYOND_ROOT.
  --filter PREFIX       Select cases equal to PREFIX or starting with PREFIX/.
  --exact               Match only the case named by --filter.
  --seed N              Shuffle main-suite order using an integer from 0 to 32767.
                        The stack check always runs first.
  --list                List selected case IDs and forum links without running tests.
  --verbose             Print every case result and check totals.
  --trace               Print each individual check with file, line, and outcome.
  --wine                Run Windows BYOND binaries under Wine on Linux.

Use BYOND on PATH or set BYOND_BIN. For --build, put the binaries in
$BYOND_ROOT/<build>/<linux|windows>/byond/bin.

Exit codes
  0  Passed or listed cases
  1  Unexpected failure
  2  Runner or engine error
  3  A bug forced a skip, a known failure passed or no tests could run

Examples
  ./run.sh --filter pointers --verbose
  ./run.sh --build 515.1637 --seed 42
  ./run.sh --suite strings --list
  ./run.sh --client --client-suite skin --verbose
  ./run.sh --client --interactive --list
HELP
}

fail() {
    echo "$*" >&2
    exit 2
}

platform=linux
host_windows=0
launcher=()
if [[ $OSTYPE == msys* || $OSTYPE == mingw* || ${OS:-} == Windows_NT ]]; then
    platform=windows
    host_windows=1
    export PATH="/usr/bin:$PATH"
fi

world=naptime
client_mode=0
client_isolated=0
client_suite=
interactive_mode=0
build=
filter=
params=
while (( $# )); do
    option=$1
    shift
    case $option in
        -h|--help) usage; exit 0 ;;
        --wine) platform=windows; launcher=(wine); continue ;;
        --client) client_mode=1; continue ;;
        --client-isolated) client_isolated=1; continue ;;
        --interactive) interactive_mode=1; continue ;;
        --list|--trace|--verbose|--exact) params+="${option#--}=1&"; continue ;;
        --suite|--client-suite|--build|--filter|--seed) [[ -n ${1:-} && $1 != --* ]] || fail "Missing value for $option" ;;
        *) fail "Unknown option $option. Try --help." ;;
    esac
    case $option in
        --build) build=$1 ;;
        --filter) filter=$1 ;;
        --suite)
            [[ $1 =~ ^[a-z0-9_]+$ && ($1 == diagnostics || $1 == progress || $1 == compiler_projects || -f isolated/$1.dme) ]] ||
                fail "Unknown suite $1"
            world=isolated/$1 ;;
        --client-suite)
            [[ $1 =~ ^[a-z0-9_]+$ ]] || fail "Unknown client suite $1"
            client_suite=$1 ;;
        --seed)
            [[ $1 =~ ^(0|[1-9][0-9]{0,4})$ ]] && (( $1 <= 32767 )) || fail "Use a seed from 0 to 32767"
            params+="seed=$1&" ;;
    esac
    shift
done
if (( interactive_mode )); then
    [[ $client_mode == 1 ]] || fail "--interactive requires --client"
    [[ $client_isolated == 0 ]] || fail "Cannot combine --client-isolated with --interactive"
    [[ -z $client_suite ]] || fail "Cannot combine --interactive with --client-suite"
fi
if (( client_isolated )); then
    [[ $client_mode == 1 ]] || fail "--client-isolated requires --client"
fi
[[ -z $client_suite || $client_mode == 1 ]] || fail "--client-suite requires --client"
[[ $client_mode == 0 || $world == naptime ]] || fail "Cannot combine --suite with --client"
[[ ($world == naptime && $client_mode == 0) || $params != *seed=* ]] || fail "Only the main suite supports --seed"
[[ -z $filter || $filter =~ ^[a-z0-9_/]+$ ]] || fail "Invalid filter"
[[ $params != *exact=1* || -n $filter ]] || fail "--exact requires --filter"
if (( client_mode )); then
    if (( ! client_isolated )) && [[ -n $client_suite ]] && [[ $client_suite == interactive || ! -f client/$client_suite.dme ]]; then
        fail "Unknown client suite $client_suite"
    fi
    if (( host_windows )); then
        fail "Client mode on native Windows is not yet supported."
    fi
    platform=windows
fi

bin=${BYOND_BIN:-}
if [[ -n $build ]]; then
    [[ -n ${BYOND_ROOT:-} && $build =~ ^[0-9]+\.[0-9]+$ ]] && grep -Fxq "$build" builds.txt ||
        fail "Use a build in builds.txt and set BYOND_ROOT"
    bin="$BYOND_ROOT/$build/$platform/byond/bin"
fi
if [[ -n $bin ]]; then bin=$(cd "$bin" && pwd) || exit 2; fi

if (( interactive_mode )); then
    [[ -f client/interactive.dme ]] || fail "Missing client/interactive.dme"
    [[ -f client/wine_client.py ]] || fail "Missing client/wine_client.py"
    python_bin=${PYTHON:-python3}
    command -v "$python_bin" >/dev/null 2>&1 || fail "Missing Python interpreter $python_bin"
    if [[ $params == *list=1* ]]; then
        cmd=("$python_bin" client/wine_client.py --suite interactive --repo-root "$PWD" --params "${params}filter=$filter" --list)
        [[ -n $bin ]] && cmd+=(--bin-dir "$bin")
        [[ -n $build ]] && cmd+=(--build "$build")
        status=0
        "${cmd[@]}" || status=$?
        case $status in
            0|1|2|3) exit "$status" ;;
            *) exit 2 ;;
        esac
    fi
    if [[ ${GITHUB_ACTIONS:-} == true || ${CI:-} == true ]]; then
        fail "Interactive manual trials cannot run in unattended CI."
    fi
    if [[ -z ${DISPLAY:-} ]]; then
        fail "Interactive mode requires an operator-visible DISPLAY."
    fi
    artifacts_root=${NAPTIME_CLIENT_ARTIFACTS:-}
    if [[ -z $artifacts_root ]]; then
        if [[ -n ${NAPTIME_DEV:-} && -d $NAPTIME_DEV/local ]]; then
            artifacts_root="$NAPTIME_DEV/local/client-artifacts"
        elif [[ -d ../local ]]; then
            artifacts_root="$(cd ../local && pwd)/client-artifacts"
        else
            artifacts_root="$PWD/local/client-artifacts"
        fi
    fi
    mkdir -p "$artifacts_root"
    if [[ ! -f $artifacts_root/CACHEDIR.TAG ]]; then
        printf 'Signature: 8a477f597d28d172789f06886806bc55\n# This file is a directory cache tag created by naptime.\n' > "$artifacts_root/CACHEDIR.TAG"
    fi
    run_id="$(date -u +%Y%m%dT%H%M%SZ)-$$"
    manual_dir="$artifacts_root/manual/$run_id"
    mkdir -p "$manual_dir"
    manual_log="$manual_dir/outcomes.jsonl"
    export NAPTIME_INTERACTIVE_LOG="$manual_log"
    export NAPTIME_INTERACTIVE_RUN="$run_id"
    export NAPTIME_CLIENT_USE_EXISTING_DISPLAY=1
    cmd=(
        "$python_bin" client/wine_client.py
        --suite interactive
        --repo-root "$PWD"
        --params "${params}interactive=1&manual_run=${run_id}&filter=${filter}"
        --artifacts-dir "$artifacts_root"
        --save-artifacts always
    )
    [[ -n $bin ]] && cmd+=(--bin-dir "$bin")
    [[ -n $build ]] && cmd+=(--build "$build")
    status=0
    "${cmd[@]}" || status=$?
    echo "Manual interactive outcomes directory: $manual_dir" >&2
    case $status in
        0|1|2|3) exit "$status" ;;
        *) exit 2 ;;
    esac
fi

if (( client_mode )); then
    python_bin=${PYTHON:-python3}
    command -v "$python_bin" >/dev/null 2>&1 || fail "Missing Python interpreter $python_bin"
    if (( client_isolated )); then
        [[ -f client/isolated/manifest.json ]] || fail "Missing client/isolated/manifest.json"
        if [[ $params == *list=1* ]]; then
            list_cmd=("$python_bin" -m ci.report client-list --client-isolated)
            [[ -n $client_suite ]] && list_cmd+=(--client-suite "$client_suite")
            [[ -n $filter ]] && list_cmd+=(--filter "$filter")
            [[ $params == *exact=1* ]] && list_cmd+=(--exact)
            status=0
            "${list_cmd[@]}" || status=$?
            exit "$status"
        fi
        [[ -f client/wine_client.py ]] || fail "Missing client/wine_client.py"
        route_cmd=("$python_bin" -m ci.report client-suites --client-isolated)
        [[ -n $client_suite ]] && route_cmd+=(--client-suite "$client_suite")
        [[ -n $filter ]] && route_cmd+=(--filter "$filter")
        [[ $params == *exact=1* ]] && route_cmd+=(--exact)
        route_err=$(mktemp)
        route_status=0
        routed=$("${route_cmd[@]}" 2>"$route_err") || route_status=$?
        if (( route_status != 0 )); then
            if [[ -s $route_err ]]; then
                cat "$route_err" >&2
            else
                echo "Failed to resolve isolated client units (exit $route_status)" >&2
            fi
            rm -f "$route_err"
            exit 2
        fi
        rm -f "$route_err"
        client_suites=()
        while IFS= read -r suite_line; do
            [[ -n $suite_line ]] && client_suites+=("$suite_line")
        done <<< "$routed"
        (( ${#client_suites[@]} )) || fail "ERROR selection  no cases"
        client_params="${params}filter=$filter"
        client_exit=0
        for suite_name in "${client_suites[@]}"; do
            cmd=("$python_bin" client/wine_client.py --isolated-suite "$suite_name" --isolated-manifest "$PWD/client/isolated/manifest.json" --repo-root "$PWD" --params "$client_params")
            [[ -n $bin ]] && cmd+=(--bin-dir "$bin")
            [[ -n $build ]] && cmd+=(--build "$build")
            [[ -n ${NAPTIME_ISOLATED_RAW_LOG_DIR:-} ]] && cmd+=(--raw-log-dir "$NAPTIME_ISOLATED_RAW_LOG_DIR")
            status=0
            "${cmd[@]}" || status=$?
            case $status in
                0) ;;
                1) (( client_exit != 2 )) && client_exit=1 ;;
                3) (( client_exit == 0 )) && client_exit=3 ;;
                *) client_exit=2 ;;
            esac
        done
        exit "$client_exit"
    fi
    [[ -f client/wine_client.py ]] || fail "Missing client/wine_client.py"
    client_suites=()
    if [[ -n $client_suite ]]; then
        client_suites=("$client_suite")
    elif [[ -n $filter ]]; then
        route_cmd=("$python_bin" -m ci.report client-suites --filter "$filter")
        [[ $params == *exact=1* ]] && route_cmd+=(--exact)
        route_err=$(mktemp)
        route_status=0
        routed=$("${route_cmd[@]}" 2>"$route_err") || route_status=$?
        if (( route_status != 0 )); then
            if [[ -s $route_err ]]; then
                cat "$route_err" >&2
            else
                echo "Failed to resolve client suites for filter '$filter' (exit $route_status)" >&2
            fi
            rm -f "$route_err"
            exit 2
        fi
        rm -f "$route_err"
        while IFS= read -r suite_line; do
            [[ -n $suite_line ]] && client_suites+=("$suite_line")
        done <<< "$routed"
        (( ${#client_suites[@]} )) || fail "ERROR selection  no cases"
    else
        for dme in client/*.dme; do
            [[ -f $dme ]] || continue
            name=$(basename "$dme" .dme)
            [[ $name == interactive ]] && continue
            client_suites+=("$name")
        done
    fi
    (( ${#client_suites[@]} )) || fail "No automated client suites found in client/"
    client_params="${params}filter=$filter"
    client_exit=0
    for suite_name in "${client_suites[@]}"; do
        cmd=("$python_bin" client/wine_client.py --suite "$suite_name" --repo-root "$PWD" --params "$client_params")
        [[ -n $bin ]] && cmd+=(--bin-dir "$bin")
        [[ -n $build ]] && cmd+=(--build "$build")
        [[ $params == *list=1* ]] && cmd+=(--list)
        status=0
        "${cmd[@]}" || status=$?
        case $status in
            0) ;;
            1) (( client_exit != 2 )) && client_exit=1 ;;
            3) (( client_exit == 0 )) && client_exit=3 ;;
            *) client_exit=2 ;;
        esac
    done
    exit "$client_exit"
fi
if [[ $platform == windows ]]; then
    compiler=("${launcher[@]}" "${bin:+$bin/}dm.exe")
    daemon=("${launcher[@]}" "${bin:+$bin/}dd.exe")
else
    if [[ -n $bin ]]; then
        export LD_LIBRARY_PATH="$bin${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
        export PATH="$bin:$PATH"
    fi
    compiler=("${bin:+$bin/}DreamMaker")
    daemon=("${bin:+$bin/}DreamDaemon")
fi

# Compile in a fresh directory so a failed build cannot run an old DMB.
dir=$(mktemp -d)
trap 'rm -rf -- "$dir"' EXIT
cp -R naptime.dme framework compat tests isolated "$dir/"
cd "$dir"

compile_world() {
    timeout -k 2 "$2" "${compiler[@]}" "$1.dme" > build.log 2>&1 && [[ -s $1.dmb ]] ||
        { cat build.log; exit 2; }
}

before_build() {
    [[ -n $build && ${build#*.} -lt $1 ]]
}

compiled=0
case $world in
    isolated/files) params+="scratch=1&" ;;
    isolated/incremental|isolated/diagnostics|isolated/while|isolated/progress|isolated/compiler_projects|isolated/flist_accented) source "$world.sh" ;;
    isolated/peer)
        if [[ $params != *list=1* ]]; then compile_world isolated/peer/child 30; fi ;;
    isolated/http)
        if ! before_build 1664 && [[ $params != *list=1* ]]; then
            daemon=("${PYTHON:-python3}" isolated/http_fixture.py "${daemon[@]}")
        fi ;;
    isolated/insert)
        if [[ $platform == linux ]]; then
            daemon=(prlimit --core=0 --as=134217728 -- "${daemon[@]}")
            params+="limited=1&"
        fi ;;
    isolated/var_ids) before_build 1689 || (cd isolated && bash var_ids.sh) ;;
    isolated/late_member_vars) before_build 1689 || (cd isolated && bash late_member_vars.sh) ;;
    isolated/limits) before_build 1686 || (cd isolated && bash limits.sh) ;;
    isolated/macros) before_build 1688 || (cd isolated && bash macros.sh) ;;
    isolated/error_filename) (cd isolated && bash error_filename.sh) ;;
    isolated/map_c_65536_new) (cd isolated && bash map_c_65536_new.sh) ;;
    isolated/timezone) source "$world.sh" ;;
esac
if (( ! compiled )); then compile_world "$world" 60; fi
if [[ $world == isolated/limits ]] && grep -q "warning (unused_var)" build.log; then cat build.log; exit 1; fi
if [[ $world == isolated/var_ids || $world == isolated/late_member_vars ]] && grep -q "error (unused_var)" build.log; then cat build.log; exit 1; fi
timeout -k 2 60 "${daemon[@]}" "$world.dmb" -close -invisible -quiet -safe -ip 127.0.0.1 \
    -params "${params}filter=$filter" > run.log 2>&1 || { cat run.log; exit 2; }

# Some builds write the test output to a file.
for path in naptime.log isolated/naptime.log; do
    if [[ -s $path ]]; then cat "$path" >> run.log; fi
done
tr -d '\r' < run.log | sed -E '/^The BYOND hub reports that port [0-9]+ is not reachable\.$/d' > output
if [[ $world == isolated/logging ]]; then source isolated/logging.sh; fi
if [[ $world == isolated/world_del ]]; then source isolated/world_del.sh; fi

invalid_run() {
    cat output
    exit 2
}
grep -Fq "naptime  DM ${build:+$build  DD $build  }" output || invalid_run
diagnostic=$(grep -E "^(BUG:|runtime error:)" output || true)
if [[ -n $diagnostic ]]; then
    case "$world $diagnostic" in
        "isolated/http "*)
            [[ $params != *list=1* ]] || invalid_run
            grep -Fq 'naptime  DM 516.1664  DD 516.1664 ' output || invalid_run
            expected_diags=()
            for pair in "http/status:404" "http/status_204:204" "http/status_403:403"; do
                case_id=${pair%%:*}
                code=${pair#*:}
                if [[ -z $filter || $case_id == "$filter" || ($params != *exact=1* && $case_id == "$filter/"*) ]]; then
                    expected_diags+=("BUG: Http error: HTTP server returned unexpected status: $code")
                fi
            done
            (( ${#expected_diags[@]} )) || invalid_run
            expected_diag_text=$(printf '%s\n' "${expected_diags[@]}")
            [[ $diagnostic == "$expected_diag_text" ]] || invalid_run
            grep -Fq "  ${#expected_diags[@]} known " output || invalid_run
            if [[ $params == *verbose=1* ]] || grep -Eq '^XFAIL ' output; then
                pending=
                matched=0
                while IFS= read -r line; do
                    case $line in
                        "BUG: Http error: HTTP server returned unexpected status: 404")
                            [[ -z $pending ]] || invalid_run
                            pending=http/status ;;
                        "BUG: Http error: HTTP server returned unexpected status: 204")
                            [[ -z $pending ]] || invalid_run
                            pending=http/status_204 ;;
                        "BUG: Http error: HTTP server returned unexpected status: 403")
                            [[ -z $pending ]] || invalid_run
                            pending=http/status_403 ;;
                        "XFAIL http/status"|"XFAIL http/status  "*|"XFAIL http/status_204"|"XFAIL http/status_204  "*|"XFAIL http/status_403"|"XFAIL http/status_403  "*)
                            [[ -n $pending && ($line == "XFAIL $pending" || $line == "XFAIL $pending  "*) ]] || invalid_run
                            pending=
                            matched=$((matched + 1)) ;;
                        PASS\ *|FAIL\ *|ERROR\ *|XFAIL\ *|XPASS\ *|SKIP\ *|UNSUPPORTED\ *|UNAVAILABLE\ *)
                            [[ -z $pending ]] || invalid_run ;;
                    esac
                done < output
                [[ -z $pending && $matched == "${#expected_diags[@]}" ]] || invalid_run
            fi ;;
        "isolated/insert BUG: Out of memory.")
            grep -q '^1 passed ' output || invalid_run ;;
        "isolated/modpath_save BUG: Attempted to write ref type 41")
            grep -q '  1 known ' output || invalid_run ;;
        *) invalid_run ;;
    esac
elif [[ $world == isolated/http && $params != *list=1* ]] &&
     grep -Fq 'naptime  DM 516.1664  DD 516.1664 ' output; then
    if [[ $params == *verbose=1* ]] || grep -Eq '^XFAIL ' output; then
        if grep -Eq '^XFAIL http/(status|status_204|status_403)($|  )' output; then
            invalid_run
        fi
    elif ! grep -Fq '  0 known ' output; then
        invalid_run
    fi
fi
grep -Eq '^([0-9]+ passed .* unavailable|[0-9]+ cases)$' output || invalid_run
[[ $(tail -1 output) == DONE ]] || invalid_run
sed -n '/^naptime  DM /,$p' output
case $(tail -2 output | head -1) in
    'RESULT PASS') exit 0 ;;
    'RESULT FAIL') exit 1 ;;
    'RESULT NEUTRAL') exit 3 ;;
    *) exit 2 ;;
esac
