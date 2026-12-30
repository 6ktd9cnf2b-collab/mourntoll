#!/bin/sh
# Aus dem Projektordner mit dem eigenen macOS-Export aufrufen.
set -eu

app=${1:-build/Mourntoll.app}
codesign --verify --deep --strict "$app"
test -f "$app/Contents/Resources/Mourntoll.pck"
test ! -e "$app/Contents/Resources/override.cfg"

work=$(mktemp -d /private/tmp/mourntoll-check.XXXXXXXX)
trap 'rm -rf "$work"' EXIT
mkdir "$work/tmp"
ditto "$app" "$work/Mourntoll.app"
cp tests/release_check.gd "$work/"
cd "$work"

# Nur die temporäre Kopie erhält den externen Test-Autoload.
printf '[autoload]\nController="*%s/release_check.gd"\n' "$work" > Mourntoll.app/Contents/Resources/override.cfg

check_release() {
    profile="$work/$1"
    mkdir -p "$profile"
    log="$profile/$2.log"
    if ! /usr/bin/sandbox-exec -p '(version 1)(allow default)(deny network*)(deny file-read* file-write* (subpath "/Users"))' \
        /usr/bin/env -i HOME="$profile" CFFIXED_USER_HOME="$profile" TMPDIR="$work/tmp" PATH=/usr/bin:/bin \
        "$work/Mourntoll.app/Contents/MacOS/Mourntoll" --headless --fixed-fps 60 --quit-after 30000 -- "$2" \
        > "$log" 2>&1
    then
        cat "$log"
        exit 1
    fi
    cat "$log"
    grep -q '^RELEASE OK ' "$log"
    if grep -Eq 'ERROR:|WARNING:' "$log"; then
        exit 1
    fi
}

check_release first --seed=13
check_release first --check-win
check_release first --check-home
check_release second --seed=42
