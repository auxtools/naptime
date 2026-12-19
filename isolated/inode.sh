exec unshare --user --map-root-user --mount --propagation private bash -s -- "$@" <<'PROBE'
set -eu
mount -t tmpfs -o size=16m,nosuid,nodev tmpfs inode || exit 77
mkdir inode/{lower,other,upper,work,source}
mount -t tmpfs -o size=1m,nosuid,nodev tmpfs inode/lower || exit 77
cp control.dme inode/lower/inode.dme
mount -t overlay -o lowerdir=inode/lower:inode/other,upperdir=inode/upper,workdir=inode/work,xino=on overlay inode/source || exit 77
cd inode/source
number=$(stat -c %i inode.dme)
if [[ ${#number} -le 10 && $number -le 4294967295 ]]; then exit 77; fi
echo "inode $number"
"$@" inode.dme || exit $?
[[ -s inode.dmb ]]
PROBE
