# Widget-Werkstatt

Animierte Widgets für iPhone & iPad – gebaut von Sky, erweiterbar um immer neue Widgets.

## Widgets

| Widget | Status | Beschreibung |
| --- | --- | --- |
| **Timer** | ✅ aktiv | Countdown auf einen frei wählbaren Zielzeitpunkt. Die höchste Stelle ist einstellbar: **Jahre, Monate, Wochen, Tage oder Stunden** – angezeigt werden immer die höchste Stelle plus zwei weitere (z. B. Stunden · Minuten · Sekunden). Drei Designs (Klassisch, Weihnachtsbaum, Winterzauber), Schnee, funkelnde Lichter und live tickende Zahlen. |
| Nächstes Widget | 🔜 | Kommt auf Zuruf dazu. |

## Einstellen direkt in der App

Alles, was das Timer-Widget anzeigt, wird in der **Widget-Werkstatt** eingestellt:

- **Design**: ✨ Klassisch · 🎄 Weihnachtsbaum · ❄️ Winterzauber
- **Zielzeitpunkt** (Datum + Uhrzeit) und Schnellwahl-Buttons (+1 Tag, +1 Woche, +1 Monat, +1 Jahr, +1 Stunde, +10 Minuten, +1 Minute, Jetzt)
- **Höchste Stelle**: Jahre, Monate, Wochen, Tage oder Stunden
- **Beschriftung** (z. B. „Weihnachten“) – erscheint als Titel im Widget
- **Farbe**: Aurora, Sunset, Ozean oder Neon
- **Animationen** an/aus

Jede Änderung wird sofort in der App Group gespeichert und lädt alle Widget-Timelines neu. Der Abschnitt **„App ↔ Widget“** zeigt an, ob die Synchronisierung aktiv ist, welche App Group benutzt wird, und hat einen „Widget jetzt aktualisieren“-Button.

**Einzelne Widgets abweichend einstellen:** Widget lange drücken → „Widget bearbeiten“ → Quelle **„Nur dieses Widget“** und dort eigene Werte (Zielzeitpunkt, höchste Stelle, Design) wählen. Standard ist „Einstellungen der App“.

### Warum AltStore/SideStore eine angepasste App Group nutzen

AltStore und SideStore dürfen mit einer freien Apple-ID keine App Groups unter dem eigenen Namen anlegen. Sie hängen deshalb die Team-ID an jede Gruppe an (`group.com.janwilke.widgetwerkstatt.<TEAMID>`), tragen die App-ID ein und schreiben die tatsächlich zugewiesenen IDs in die Info.plist (`ALTAppGroups`). Die App liest diese Liste (plus die eigenen Entitlements) und nimmt die erste Gruppe, für die es auf dem Gerät wirklich einen Container gibt. So finden App und Widget auch beim Sideloading zueinander.

## Designs & Animationen

| Design | Was passiert im Widget |
| --- | --- |
| **Klassisch** | Farbverlauf mit zwei wandernden Lichtflecken, tickende Zahlen bei „Stunden“ |
| **Weihnachtsbaum** | Geschmückter Nadelbaum mit Stern; Lichter gehen mit jeder Runde (Minute/Stunde/Tag) mehr an und funkeln, Schnee fällt, Sterne flackern |
| **Winterzauber** | Drehendes Eiskristall, Schneegestöber, leuchtender Eiskern |

So funktionieren die Animationen im Widget (WidgetKit erlaubt keine freie 60-fps-Animation):

- **Zahlen**: Alle drei Stellen werden immer als drei Spalten mit Zahl und Einheit gezeichnet (z. B. STD · MIN · SEK). Die Werte kommen aus dem jeweiligen Timeline-Eintrag – bei „Stunden“ liefert der Zeitplan jede Sekunde einen Eintrag, damit die Sekunden sichtbar ticken; bei größeren Stellen alle 2 Sekunden.
- **Deko-Animation**: Der Zeitplan deckt 30 Minuten pro Neuladen ab (1.800 Einträge bei Stunden, 900 bei den übrigen Stellen, also 48 Neuladen pro Tag). Jeder Eintrag berechnet Schneefall, Funkeln, Stern-Puls und Lichterfortschritt aus seiner Uhrzeit – so bewegt sich das Widget sichtbar, ohne das Reload-Budget zu sprengen.
- **Sperrbildschirm**: Das runde Widget zeigt Fortschrittsring plus größte Stelle, das rechteckige alle drei Stellen mit Einheiten.
- **App-Vorschau**: Dieselben Artworks laufen in der App mit 30 Bildern pro Sekunde – die Vorschau sieht genauso aus wie das Widget.

Extras in der App: Konfetti (ConfettiSwiftUI), Funken bei jedem Zählschritt und Glanz beim Speichern (Pow), Schimmer (SwiftUI-Shimmer), Lottie-Erfolgsanimation (Lottie).

## Open Source

| Wo | Was | Paket |
| --- | --- | --- |
| App | Konfetti-Kanone zum Ziel-Ende und über den Party-Button | [ConfettiSwiftUI](https://github.com/simibac/ConfettiSwiftUI) |
| App | Funken (Spray) bei jedem Zählschritt, Glanz (Shine) beim Speichern | [Pow](https://github.com/EmergeTools/Pow) |
| App | Schimmer auf „Live-Vorschau“ und dem „Gespeichert“-Hinweis | [SwiftUI-Shimmer](https://github.com/markiv/SwiftUI-Shimmer) |
| App | Lottie-Erfolgsanimation, wenn das Ziel erreicht ist | [Lottie](https://github.com/airbnb/lottie-spm) |

Lizenzen und Quellen: siehe [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## Installation auf dem iPhone / iPad

### Über AltStore (empfohlen)

1. AltStore (oder SideStore) auf dem Gerät einrichten.
2. In AltStore unter **Sources → +** diese Quell-URL hinzufügen:

   `https://raw.githubusercontent.com/Jan-2804/widget-werkstatt/main/altstore/altstore.json`

3. **Widget-Werkstatt** installieren bzw. aktualisieren. AltStore legt die App Group automatisch an und trägt App und Widget-Extension ein.

### Direkt als IPA

Die neueste `WidgetWerkstatt.ipa` liegt unter [Releases](https://github.com/Jan-2804/widget-werkstatt/releases/latest) (oder als Workflow-Artefakt). Die IPA ist ad-hoc mit den App-Group-Entitlements signiert.

### Widget einrichten

1. In der App Design, Zielzeitpunkt, höchste Stelle, Beschriftung und Farbe einstellen.
2. Home-Bildschirm lange drücken → **+** → **Widget-Werkstatt** → Timer in der gewünschten Größe hinzufügen.
3. Alternativ: Sperrbildschirm bearbeiten und das runde oder rechteckige Timer-Widget hinzufügen.

## Aufbau

```
widget-werkstatt/
├── project.yml                        XcodeGen-Projektdefinition (App + Widget-Extension, SPM-Pakete)
├── Shared/
│   ├── TimerKit.swift                 Timer-Logik, Einheiten, Designs, AppIntent-Konfiguration
│   ├── TimerSettings.swift            Einstellungen, Farbthemen, App-Group-Erkennung
│   ├── TimerArtwork.swift             Designs: Weihnachtsbaum, Schneefall, Sterne, Hintergründe
│   └── WidgetCatalog.swift            Registry aller Widgets für die Galerie in der App
├── WidgetWerkstatt/                   App-Target (SwiftUI)
│   ├── WidgetWerkstattApp.swift
│   ├── ContentView.swift              Live-Vorschau, Einstellungen, Animationen, Galerie
│   ├── Animations/                    Lottie-Animationen (success.json, squares.json)
│   └── Assets.xcassets
├── WidgetWerkstattWidget/             WidgetKit-Extension
│   ├── WidgetWerkstattWidgetBundle.swift
│   └── TimerWidget.swift
├── Entitlements/
│   ├── App.entitlements               App Group für die App
│   └── Widget.entitlements            App Group für die Widget-Extension
├── altstore/
│   ├── altstore.json                  AltStore-Quelle (wird vom Workflow aktualisiert)
│   └── icon.png
├── tools/make_icon.py                 erzeugt das App-Icon
├── THIRD_PARTY_NOTICES.md             Open-Source-Pakete & Lizenzen
└── .github/workflows/build.yml        baut die IPA auf macOS und veröffentlicht das Release
```

## Ein neues Widget hinzufügen

1. Neues Widget in `Shared/` (Logik/Konfiguration) anlegen, Einstellungen in `TimerSettings.swift` ergänzen.
2. In `WidgetWerkstattWidget/` eine `Widget`-Struct schreiben und in `WidgetWerkstattWidgetBundle.body` eintragen.
3. In `Shared/WidgetCatalog.swift` einen Eintrag für die Galerie ergänzen.
4. `MARKETING_VERSION` in `project.yml` erhöhen, committen und pushen – der Workflow baut die IPA und aktualisiert die AltStore-Quelle.

## Selbst bauen

Voraussetzungen: macOS mit Xcode 16+, [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
brew install xcodegen
xcodegen generate
open WidgetWerkstatt.xcodeproj
```

Beim eigenen Build in Xcode unter *Signing & Capabilities* dein Team auswählen (die App Group muss in der Signatur enthalten sein, damit App und Widget sich austauschen können). Alternativ baut der GitHub-Actions-Workflow bei jedem Push auf `main` automatisch eine IPA und legt ein Release an.
