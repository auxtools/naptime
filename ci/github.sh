#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
: "${GITHUB_REPOSITORY:?Run in GitHub Actions}" "${GITHUB_SHA:?Missing commit}"
status=0
output=$(./run.sh "$@" 2>&1) || status=$?
printf '%s\n' "$output"
case $status in
    0) conclusion=success ;;
    3) conclusion=neutral ;;
    *) conclusion=failure ;;
esac
gh api --silent --method POST "repos/$GITHUB_REPOSITORY/check-runs" \
    -f "name=naptime $*" -f "head_sha=$GITHUB_SHA" -f status=completed \
    -f "conclusion=$conclusion" -f "output[title]=naptime $conclusion" \
    -f "output[summary]=${output:0:12000}"
if [[ $conclusion == failure ]]; then exit "$status"; fi
