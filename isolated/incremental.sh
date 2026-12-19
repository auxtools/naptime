source isolated/checks.sh
write_icon() {
    cat > isolated/incremental_icon.dm <<EOF
#define INCREMENTAL_STEP $1
/obj/rsc_icon
    icon = '$2'
EOF
}
if [[ $params == *list=1* ]]; then
    cp isolated/grid.gif isolated/second.gif
    write_icon 2 second.gif
else
    cp isolated/grid.gif isolated/first.gif
    write_icon 1 first.gif
    compile isolated/incremental.dme
    if (( status )) || [[ ! -s isolated/incremental.dmb || ! -s isolated/incremental.rsc ]]; then
        cat log
        exit 2
    fi
    rm -f isolated/incremental.dmb
    mv isolated/first.gif isolated/second.gif
    write_icon 2 second.gif
fi
