#!/bin/sh
# Testet die Dateiverwaltung ohne Editor, echte Exporte oder Spielstände.
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d /private/tmp/mourntoll-script.XXXXXXXX)
trap 'rm -rf "$tmp"' EXIT
export project="$tmp/Mein Projekt"
mkdir -p "$project"
cp -p build.sh "$project/"
cd "$project"
mkdir -p game art audio tests tools .build-tools build/alt/Mourntoll.app build/.mourntoll-work
touch project.godot export_presets.cfg .build-tools/macos.zip game/aktuell tools/horde.gd
touch build/alt/Mourntoll-macOS-arm64.zip build/alt/Atelier.zip build/alt/Bild.blend
mkdir build/alt/Mourntoll-1.app
touch build/.mourntoll-work/abgebrochen build/alt/Mourntoll-macOS-arm64.zip.tmp
ln -s "$tmp" build/extern
touch "$tmp/Mourntoll.zip"

export GODOT="$tmp/godot"
cat > "$GODOT" <<'STUB'
#!/bin/sh
set -eu
case "$1" in
    --version) echo 4.8.stable.official.test; exit 0 ;;
esac
test -f "$3/game/aktuell"
test -f "$3/tools/horde.gd"
test ! -e "$project/build/alt/Mourntoll.app"
test ! -e "$project/build/alt/Mourntoll-1.app"
test ! -e "$project/build/alt/Mourntoll-macOS-arm64.zip.tmp"
test ! -e "$project/build/alt/Mourntoll-macOS-arm64.zip"
test ! -e "$project/build/.mourntoll-work/abgebrochen"
test ! -e "$project/build/Mourntoll.app"
case "$4" in
    --import)
        touch "$3/imported"
        if [ -n "${FAIL_IMPORT:-}" ]; then echo "ERROR: Import"; fi
        ;;
    --script) test -f "$3/imported" ;;
    --export-release)
        mkdir -p "$6/Contents/MacOS"
        cp /usr/bin/true "$6/Contents/MacOS/Mourntoll"
        ;;
    *) exit 2 ;;
esac
STUB
chmod +x "$GODOT"
echo 'test -z "${FAIL_CHECK:-}"' > tests/check_macos.sh
cd "$tmp"
"$project/build.sh"
cd "$project/build"
test -x Mourntoll.app/Contents/MacOS/Mourntoll
unzip -tq Mourntoll-macOS-arm64.zip
touch Mourntoll.app/Marker
# Simuliere einen abrupten Abbruch vor dem nächsten Import.
mkdir .mourntoll-previous
mv Mourntoll.app Mourntoll-macOS-arm64.zip .mourntoll-previous/
if FAIL_IMPORT=1 ../build.sh; then exit 1; fi
test -f Mourntoll.app/Marker
if FAIL_CHECK=1 ../build.sh; then
    echo "Fehlerhafte App wurde übernommen" >&2
    exit 1
fi
test -f Mourntoll.app/Marker
test -f Mourntoll-macOS-arm64.zip
../build.sh
test ! -e Mourntoll.app/Marker
test ! -e .mourntoll-work
test ! -e .mourntoll-previous
test -f alt/Atelier.zip
test -f alt/Bild.blend
test -f "$tmp/Mourntoll.zip"
if GODOT="$tmp/fehlt" ../build.sh; then exit 1; fi
test -x Mourntoll.app/Contents/MacOS/Mourntoll
cd "$project"
mv build erhalten
ln -s erhalten build
if ./build.sh; then exit 1; fi
test -x erhalten/Mourntoll.app/Contents/MacOS/Mourntoll
echo "Build-Test bestanden"
