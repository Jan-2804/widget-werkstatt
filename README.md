# Widget-Werkstatt

Animierte Widgets für iPhone & iPad – gebaut von Sky, erweiterbar um immer neue Widgets.

## Widgets

| Widget | Status | Beschreibung |
| --- | --- | --- |
| **Timer** | ✅ aktiv | Countdown auf einen frei wählbaren Zielzeitpunkt. Die höchste Stelle ist einstellbar: **Jahre, Monate, Wochen, Tage oder Stunden** – angezeigt werden immer die höchste Stelle plus zwei weitere (z. B. Stunden · Minuten · Sekunden). Animierte Live-Vorschau in der App, live tickende Zahlen auf dem Home-Bildschirm und eine kompakte Variante für den Sperrbildschirm. |
| Nächstes Widget | 🔜 | Kommt auf Zuruf dazu. |

## Installation auf dem iPhone / iPad

### Über AltStore (empfohlen)

1. AltStore (oder SideStore) auf dem Gerät einrichten.
2. In AltStore unter **Sources → +** diese Quell-URL hinzufügen:

   `https://raw.githubusercontent.com/Jan-2804/widget-werkstatt/main/altstore/altstore.json`

3. **Widget-Werkstatt** installieren. AltStore signiert die App mit deiner Apple-ID.

### Direkt als IPA

Die neueste `WidgetWerkstatt.ipa` liegt unter [Releases](https://github.com/Jan-2804/widget-werkstatt/releases/latest) (oder als Workflow-Artefakt). Sie ist unsigniert und wird von AltStore beim Installieren signiert.

### Widget einrichten

1. Home-Bildschirm lange drücken → **+** → **Widget-Werkstatt** → Timer in der gewünschten Größe hinzufügen.
2. Widget lange drücken → **Widget bearbeiten** → Zielzeitpunkt und höchste Stelle wählen.
3. Alternativ: Sperrbildschirm bearbeiten und das rechteckige Timer-Widget hinzufügen.

## Aufbau

```
widget-werkstatt/
├── project.yml                        XcodeGen-Projektdefinition (App + Widget-Extension)
├── Shared/
│   ├── TimerKit.swift                 Timer-Logik, Einheiten, AppIntent-Konfiguration
│   └── WidgetCatalog.swift            Registry aller Widgets für die Galerie in der App
├── WidgetWerkstatt/                   App-Target (SwiftUI)
│   ├── WidgetWerkstattApp.swift
│   ├── ContentView.swift              Live-Vorschau, Einstellungen, Galerie, Anleitung
│   └── Assets.xcassets
├── WidgetWerkstattWidget/             WidgetKit-Extension
│   ├── WidgetWerkstattWidgetBundle.swift
│   └── TimerWidget.swift
├── altstore/
│   ├── altstore.json                  AltStore-Quelle (wird vom Workflow aktualisiert)
│   └── icon.png
├── tools/make_icon.py                 erzeugt das App-Icon
└── .github/workflows/build.yml        baut die IPA auf macOS und veröffentlicht das Release
```

## Ein neues Widget hinzufügen

1. Neues Widget in `Shared/` (Logik/Konfiguration) anlegen.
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

Für ein eigenes Gerät in Xcode unter *Signing & Capabilities* dein Team auswählen. Alternativ baut der GitHub-Actions-Workflow bei jedem Push auf `main` automatisch eine unsignierte IPA und legt ein Release an.
