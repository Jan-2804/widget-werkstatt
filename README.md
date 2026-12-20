# Widget-Werkstatt

Animierte Widgets für iPhone & iPad – gebaut von Sky, erweiterbar um immer neue Widgets.

## Widgets

| Widget | Status | Beschreibung |
| --- | --- | --- |
| **Timer** | ✅ aktiv | Countdown auf einen frei wählbaren Zielzeitpunkt. Die höchste Stelle ist einstellbar: **Jahre, Monate, Wochen, Tage oder Stunden** – angezeigt werden immer die höchste Stelle plus zwei weitere (z. B. Stunden · Minuten · Sekunden). Einstellungen direkt in der App, live tickende Zahlen auf dem Home-Bildschirm, runde und rechteckige Varianten für den Sperrbildschirm. |
| Nächstes Widget | 🔜 | Kommt auf Zuruf dazu. |

## Einstellen direkt in der App

Alles, was das Timer-Widget anzeigt, wird in der **Widget-Werkstatt** eingestellt:

- **Zielzeitpunkt** (Datum + Uhrzeit) und Schnellwahl-Buttons (+1 Tag, +1 Woche, +1 Monat, +1 Jahr, +1 Stunde, +10 Minuten, +1 Minute, Jetzt)
- **Höchste Stelle**: Jahre, Monate, Wochen, Tage oder Stunden
- **Beschriftung** (z. B. „Weihnachten“) – erscheint als Titel im Widget
- **Farbe**: Aurora, Sunset, Ozean oder Neon
- **Animationen** an/aus

Jede Änderung wird sofort über die App Group (`group.com.janwilke.widgetwerkstatt`) gespeichert und lädt alle Widget-Timelines neu – das Widget zeigt also direkt die neuen Werte. Über **„Widget jetzt aktualisieren“** lässt sich das auch von Hand anstoßen.

**Einzelne Widgets abweichend einstellen:** Widget lange drücken → „Widget bearbeiten“ → Quelle **„Nur dieses Widget“** und dort eigene Werte wählen. Standard ist „Einstellungen der App“. Steht kein gemeinsamer Speicher zur Verfügung (je nach Signatur), fällt das Widget automatisch auf die eigenen Werte zurück; die App zeigt den Status im Abschnitt „App ↔ Widget“.

## Animationen (Open Source)

| Wo | Was | Paket |
| --- | --- | --- |
| App | Konfetti-Kanone zum Ziel-Ende und über den Party-Button | [ConfettiSwiftUI](https://github.com/simibac/ConfettiSwiftUI) |
| App | Funken (Spray) bei jedem Zählschritt der kleinsten Stelle, Glanz (Shine) beim Speichern | [Pow](https://github.com/EmergeTools/Pow) |
| App | Schimmer auf „Live-Vorschau“ und dem „Gespeichert“-Hinweis | [SwiftUI-Shimmer](https://github.com/markiv/SwiftUI-Shimmer) |
| App | Lottie-Erfolgsanimation, wenn das Ziel erreicht ist | [Lottie](https://github.com/airbnb/lottie-spm) |
| App | Gleitende Ziffern, wandernde Farbverläufe im Hintergrund, pulsierender Lichtbalken | SwiftUI |
| Widget | Live tickende Uhrzeit (Stunden-Einstellung), runder Sperrbildschirm-Timer mit animiertem Fortschrittsring | WidgetKit / `Text(timerInterval:)` |

Lizenzen und Quellen: siehe [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## Installation auf dem iPhone / iPad

### Über AltStore (empfohlen)

1. AltStore (oder SideStore) auf dem Gerät einrichten.
2. In AltStore unter **Sources → +** diese Quell-URL hinzufügen:

   `https://raw.githubusercontent.com/Jan-2804/widget-werkstatt/main/altstore/altstore.json`

3. **Widget-Werkstatt** installieren. AltStore signiert die App mit deiner Apple-ID und übernimmt die App-Group-Berechtigung für App und Widget.

### Direkt als IPA

Die neueste `WidgetWerkstatt.ipa` liegt unter [Releases](https://github.com/Jan-2804/widget-werkstatt/releases/latest) (oder als Workflow-Artefakt). Die IPA ist ad-hoc signiert (mit App-Group-Entitlements), damit AltStore die Berechtigungen erkennt, und wird beim Installieren neu signiert.

### Widget einrichten

1. In der App Zielzeitpunkt, höchste Stelle, Beschriftung, Farbe und Animationen einstellen.
2. Home-Bildschirm lange drücken → **+** → **Widget-Werkstatt** → Timer in der gewünschten Größe hinzufügen.
3. Alternativ: Sperrbildschirm bearbeiten und das runde oder rechteckige Timer-Widget hinzufügen.

## Aufbau

```
widget-werkstatt/
├── project.yml                        XcodeGen-Projektdefinition (App + Widget-Extension, SPM-Pakete)
├── Shared/
│   ├── TimerKit.swift                 Timer-Logik, Einheiten, AppIntent-Konfiguration
│   ├── TimerSettings.swift            Einstellungen, Farbthemen, App-Group-Speicher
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
