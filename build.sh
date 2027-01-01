#!/bin/sh
# Lokaler macOS-Build aus den aktuellen Projektquellen.
set -eu
CDPATH='' cd -P "$(dirname "$0")"

fail() {
    echo "$*" >&2
    exit 1
}

[ "$#" -eq 0 ] || fail "Aufruf: ./build.sh"
exec 9<build.sh
lockf -t 0 9 || fail "Ein anderer Build läuft bereits."

if [ -z "${GODOT:-}" ]; then
    for editor in "$PWD/.build-tools/Godot.app" /Applications/Godot.app "$HOME/Applications/Godot.app"; do
        GODOT="$editor/Contents/MacOS/Godot"
        [ ! -x "$GODOT" ] || break
    done
    [ -x "$GODOT" ] || GODOT=$(command -v godot || true)
fi
[ -x "$GODOT" ] || fail "Godot 4.8 Standard fehlt. Siehe README.md."
case "$("$GODOT" --version)" in
    4.8.stable.official.*) ;;
    *) fail "Benötigt wird Godot 4.8 Standard (stable)." ;;
esac
template="$PWD/.build-tools/macos.zip"
if [ ! -f "$template" ]; then
    template="$HOME/Library/Application Support/Godot/export_templates/4.8.stable/macos.zip"
fi
[ -r "$template" ] || fail "Die macOS-Exportvorlage für Godot 4.8 Standard fehlt."

app=Mourntoll.app
archive=Mourntoll-macOS-arm64.zip
work="$PWD/build/.mourntoll-work"
previous="$PWD/build/.mourntoll-previous"
[ ! -L build ] && [ ! -L "$previous" ] || fail "Der Build-Ordner darf kein Symlink sein."
[ ! -L "build/$app" ] && [ ! -L "build/$archive" ] || fail "Unerwarteter Symlink im Build."
mkdir -p "$previous"

restore_previous() {
    for name in "$app" "$archive"; do
        if [ -e "$previous/$name" ] && [ ! -e "build/$name" ]; then
            mv "$previous/$name" build/
        fi
    done
}

cleanup() {
    restore_previous
    rm -rf "$work"
    rmdir "$previous" 2>/dev/null || true
}

# Nach einem abgebrochenen Lauf zuerst die letzte funktionsfähige Ausgabe retten.
restore_previous
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
echo "Bereinige alte Exporte und temporäre Dateien …"
rm -rf "$work"
for name in "$app" "$archive"; do
    if [ -e "build/$name" ]; then
        rm -rf "$previous/$name"
        mv "build/$name" "$previous/"
    fi
done
find build -path 'build/.mourntoll-previous' -prune -o \
    -type d \( -name 'Mourntoll.app' -o -name 'Mourntoll-*.app' -o -name 'Mourntoll.app.tmp' \) \
    -prune -exec rm -rf {} + -o \
    -type f \( -name 'Mourntoll.zip' -o -name 'Mourntoll-macOS-*.zip' \
       -o -name 'Mourntoll.app.tmp' -o -name 'Mourntoll-macOS-*.zip.tmp' \) -exec rm -f {} +

# Frisches Godot-Profil und leere Importdaten, auch bei lokalen Quelländerungen.
src="$work/src"
export HOME="$work/home" CFFIXED_USER_HOME="$work/home" TMPDIR="$work/tmp"
templates="$HOME/Library/Application Support/Godot/export_templates/4.8.stable"
mkdir -p "$src" "$templates" "$TMPDIR"
touch "$work/.gdignore"
ln -s "$template" "$templates/macos.zip"
cp -R project.godot export_presets.cfg game art audio tests tools "$src/"

# Godot kann auch bei fehlgeschlagenen Ressourcenimporten Status 0 liefern.
run_editor() {
    log="$work/editor.log"
    if ! "$GODOT" --headless --path "$src" "$@" --quiet > "$log" 2>&1 ||
        grep -q 'ERROR:' "$log"; then
        cat "$log" >&2
        fail "Godot meldet Fehler beim Import oder Export."
    fi
}

echo "Importiere die Quellen …"
run_editor --import
echo "Teste das Spiel …"
"$GODOT" --headless --path "$src" --script tests/run.gd
echo "Exportiere und prüfe die macOS-App …"
run_editor --export-release macOS "$work/$app"
test -x "$work/$app/Contents/MacOS/Mourntoll"
sh tests/check_macos.sh "$work/$app"
ditto -c -k --sequesterRsrc --keepParent "$work/$app" "$work/$archive"
unzip -tq "$work/$archive"
mv "$work/$app" "$work/$archive" build/
rm -rf "$previous/$app" "$previous/$archive"
echo "Fertig: $PWD/build/$app und $PWD/build/$archive"
