#!/usr/bin/env bash
# Run only with a -DTG_TEST=ON build. Each process receives an isolated catalog.
set -euo pipefail
app=$(realpath "${1:?Pass the path of the TG_TEST executable}")
test -x "$app"
run=$(mktemp -d "${PWD}/album-run-XXXXXX")
echo "Synthetic offline album. Results in $run"
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software
for size in 1366 1024; do
    mkdir "$run/$size"
    (
        cd "$run/$size"
        export TG_ALBUM=$size XDG_CONFIG_HOME="$PWD/config" XDG_DATA_HOME="$PWD/data"
        "$app" --check 2>&1 | tee check.log
        grep -q '^PASS close through real application window' check.log
        "$app" --again 2>&1 | tee again.log
        grep -q '^PASS synthetic offline album' again.log
    )
done
for file in 001 002 003 004; do
    cmp "$run/1366"/album-export/*/"$file.png" "$run/1024"/album-export/*/"$file.png"
    echo "MATCH $file.png"
done
