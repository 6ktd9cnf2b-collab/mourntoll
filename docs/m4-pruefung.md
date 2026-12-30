# Lokale Abnahme der macOS-Demo

## Getestete Fassung

| Merkmal | Ergebnis |
| --- | --- |
| Spiel und Exportprofil | [`771156e368eb3029c164ca137e571b1b0317f134`](https://github.com/6ktd9cnf2b-collab/mourntoll/commit/771156e368eb3029c164ca137e571b1b0317f134) |
| Engine | Godot 4.8 Standard, `4.8.stable.official.6b1d9928d`, GDScript |
| Vorlage | `templates/macos.zip` aus `Godot_v4.8-stable_export_templates.tpz`, Standardausgabe |
| SHA-256 der macOS-Vorlage | `f96640cbbf5c126cd32f021459a08635e184aa04a7d98aabf10cbaec97946197` |
| Rechner | Apple M2 Pro, arm64, macOS 27.3 (26C62), Mobile-Renderer mit Metal 4.0 |
| Ausgabe | `Mourntoll.app`, arm64, ad hoc signiert, lokal ohne Notarisierung |
| SHA-256 des geprüften Spielpakets | `98e1e4eb6a5ae88bc34d18ffeeee059885c0f7bdd632608a93604d497ccca4fb` |

Aus dem offiziellen Vorlagenarchiv wurde nur der macOS-Eintrag abgerufen.
Die ZIP-Prüfsummen und die eingebetteten Signaturen aller vier enthaltenen
Binärdateien wurden geprüft. Die Prüfsumme des gesamten Archivs wurde
wegen des Teilabrufs nicht verifiziert.

## Reproduktion

Vom Repository mit dem [Abnahmetest](../tests/check_macos.sh) aus starten.
Der Klon enthält den getesteten Stand des Spiels. Die Teststeuerung und
dieser Bericht kamen danach hinzu. Die ersten beiden Pfade an die lokalen
Installationsorte anpassen. Die Standardvorlage und die .NET-Vorlage sind
verschiedene Dateien.

```sh
GODOT="/Applications/Godot.app/Contents/MacOS/Godot"
TEMPLATE="$HOME/Library/Application Support/Godot/export_templates/4.8.stable/macos.zip"
work=$(mktemp -d /private/tmp/mourntoll-build.XXXXXXXX)
git clone --no-local . "$work/src"
git -C "$work/src" switch --detach 771156e368eb3029c164ca137e571b1b0317f134
git -C "$work/src" status --short --branch
mkdir -p "$work/out" "$work/profile" "$work/tmp"
templates="$work/profile/Library/Application Support/Godot/export_templates/4.8.stable"
mkdir -p "$templates"
shasum -a 256 "$TEMPLATE"
ln -s "$TEMPLATE" "$templates/macos.zip"
app="$work/out/Mourntoll.app"
(
  set -e
  export HOME="$work/profile" CFFIXED_USER_HOME="$work/profile" TMPDIR="$work/tmp"
  "$GODOT" --version
  "$GODOT" --headless --path "$work/src" --import
  "$GODOT" --headless --path "$work/src" --script tests/run.gd
  "$GODOT" --headless --path "$work/src" --export-release macOS "$app"
)
codesign --verify --deep --strict "$app"
file "$app/Contents/MacOS/Mourntoll"
shasum -a 256 "$app/Contents/Resources/Mourntoll.pck"
mkdir "$work/boot"
/usr/bin/sandbox-exec -p '(version 1)(allow default)(deny network*)(deny file-read* file-write* (subpath "/Users"))' \
  /usr/bin/env -i HOME="$work/boot" CFFIXED_USER_HOME="$work/boot" TMPDIR="$work/tmp" PATH=/usr/bin:/bin \
  "$app/Contents/MacOS/Mourntoll" --resolution 1280x800 --quit-after 140
sh tests/check_macos.sh "$app"
git -C "$work/src" status --short --branch
```

Der erste Start verwendet die unveränderte App ohne Editor und ohne
Netzwerkzugriff. Der nachfolgende Test kopiert die App in ein temporäres
Verzeichnis. Nur diese Kopie erhält eine zusätzliche `override.cfg` für die
[externe Steuerung](../tests/release_check.gd). Sie sendet Mausklicks an
die laufende Release-Szene. Binärdatei und Spielpaket bleiben unverändert.
Die zusätzliche Konfiguration gehört nicht zur signierten App. Der Test
entfernt die Kopie und seine beiden Testprofile beim Verlassen.

## Ergebnisse

- Sauberer Klon vor und nach Import, Tests und Export. 1.734 Prüfungen ohne
  Fehler. Die Warnung zu Seed 2828 gehört zum Test des Ersatzplans.
- Alle 41 Laufzeitressourcen ließen sich aus dem Spielpaket laden. Enthalten
  sind 34 Skripte, eine Szene, ein Shader und fünf [Musikstücke](klang.md).
  Die übrigen Einträge sind Importdaten, Verweise und Engine-Metadaten.
  Keine Teststeuerung, Spielstände, Zugangsdaten oder Quelldokumentation im Paket.
- Die unveränderte App startete mit Metal ohne Editor bei gesperrtem Netzwerk.
  Die Signaturprüfung war auch nach dem Entpacken des lokalen ZIPs erfolgreich.
- Den gesteuerten Durchlauf sowohl mit Metal bei 1280 × 800 als auch ohne
  Fenster geprüft. Der erste Start mit Seed 13 führte vom Dorf über Pause,
  Niederlage und Neustart zum ersten Sieg. Der Pilger legte den Glockenbrecher
  an, erreichte alle drei Ebenen und besiegte den Erzgießer.
- Beim zweiten Start führte **Fortsetzen** in die befriedete Glockenkammer.
  Nach der Heimkehr und einem weiteren Prozessstart blieben der Abschluss im
  Dorf, der Glockenbrecher mit 13 Schaden, 134 Münzen und 500 EP erhalten.
- In einem zweiten leeren Profil erreichte Seed 42 den ersten Sieg mit
  38 Münzen und 100 EP. Im geprüften Ablauf gab es keinen Absturz,
  Spielstandverlust oder blockierten Übergang.

## Manuelle Abnahme

Der Projektverantwortliche hat den [Spieltest ohne Anleitung](bedienung.md#spieltest-ohne-anleitung)
sowie den [Musiktest und die Kopfhörerprobe](klang.md#manuelle-abnahme) als
bestanden bestätigt. Zusammen mit dem vollständigen Durchlauf der lokalen
Demo ohne Editor sind damit die Abschlussbedingungen der Roadmap erfüllt.

## Grenzen und Nachprüfung

Beim beschleunigten Lauf ohne Fenster meldete Godot beim sofortigen Beenden
nach dem letzten Klick noch aktive MP3- und WAV-Stimmen. Bei normalem Betrieb
mit Metal trat das nicht auf. Die Teststeuerung gibt die Szene frei und wartet
550 ms Echtzeit auf den Audiotreiber. Der erneute Lauf blieb ohne Meldung.

Andere Rechner, Intel-Macs und weitere Betriebssysteme wurden nicht getestet.
Es gab keine Veröffentlichung.
