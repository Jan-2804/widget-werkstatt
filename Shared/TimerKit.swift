import Foundation
import SwiftUI
import AppIntents
import WidgetKit

// MARK: - Bausteine des Timers

/// Alle Stellen, die ein Timer anzeigen kann – von Jahren bis Sekunden.
enum TimerComponent: String, CaseIterable, Identifiable {
    case years, months, weeks, days, hours, minutes, seconds

    var id: String { rawValue }

    var chainIndex: Int {
        switch self {
        case .years: return 0
        case .months: return 1
        case .weeks: return 2
        case .days: return 3
        case .hours: return 4
        case .minutes: return 5
        case .seconds: return 6
        }
    }

    /// Kompaktes Label für kleine Flächen (Widget).
    var shortLabel: String {
        switch self {
        case .years: return "JAHRE"
        case .months: return "MONATE"
        case .weeks: return "WOCHEN"
        case .days: return "TAGE"
        case .hours: return "STD"
        case .minutes: return "MIN"
        case .seconds: return "SEK"
        }
    }

    var longLabel: String {
        switch self {
        case .years: return "Jahre"
        case .months: return "Monate"
        case .weeks: return "Wochen"
        case .days: return "Tage"
        case .hours: return "Stunden"
        case .minutes: return "Minuten"
        case .seconds: return "Sekunden"
        }
    }
}

/// Wählbare höchste Stelle eines Timers.
enum TimerUnit: String, CaseIterable, Identifiable, AppEnum {
    case years, months, weeks, days, hours

    var id: String { rawValue }

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Höchste Stelle"

    static var caseDisplayRepresentations: [TimerUnit: DisplayRepresentation] = [
        .years: "Jahre",
        .months: "Monate",
        .weeks: "Wochen",
        .days: "Tage",
        .hours: "Stunden"
    ]

    var title: String {
        switch self {
        case .years: return "Jahre"
        case .months: return "Monate"
        case .weeks: return "Wochen"
        case .days: return "Tage"
        case .hours: return "Stunden"
        }
    }

    var component: TimerComponent {
        switch self {
        case .years: return .years
        case .months: return .months
        case .weeks: return .weeks
        case .days: return .days
        case .hours: return .hours
        }
    }

    /// Drei Stellen: die gewählte höchste Stelle plus die zwei nächstkleineren.
    var components: [TimerComponent] {
        let chain: [TimerComponent] = [.years, .months, .weeks, .days, .hours, .minutes, .seconds]
        let start = component.chainIndex
        let end = min(start + 2, chain.count - 1)
        return Array(chain[start...end])
    }

    /// Bei Stunden als höchster Stelle tickt die Anzeige live (Sekunden).
    var showsLiveTicker: Bool {
        self == .hours
    }
}

enum TimerVersion {
    /// Wird im Widget klein mit angezeigt, damit man sofort sieht, welcher
    /// Build auf dem Gerät läuft.
    static let tag = "v1.2.3"
}

// MARK: - Designs

/// Das Aussehen des Widgets – es gibt immer mehr Designs dazu.
enum TimerDesign: String, CaseIterable, Identifiable, AppEnum, Codable {
    case classic
    case christmasTree
    case winter

    var id: String { rawValue }

    static var typeDisplayRepresentation: TypeDisplayRepresentation = TypeDisplayRepresentation(name: "Design")

    static var caseDisplayRepresentations: [TimerDesign: DisplayRepresentation] = [
        .classic: DisplayRepresentation(title: "Klassisch", subtitle: "Leuchtende Farben, klare Zahlen"),
        .christmasTree: DisplayRepresentation(title: "Weihnachtsbaum", subtitle: "Geschmückter Baum mit Schneefall"),
        .winter: DisplayRepresentation(title: "Winterzauber", subtitle: "Eiskristall und Schneegestöber")
    ]

    var title: String {
        switch self {
        case .classic: return "Klassisch"
        case .christmasTree: return "Weihnachtsbaum"
        case .winter: return "Winterzauber"
        }
    }

    var emoji: String {
        switch self {
        case .classic: return "✨"
        case .christmasTree: return "🎄"
        case .winter: return "❄️"
        }
    }

    var subtitle: String {
        switch self {
        case .classic: return "Klare Zahlen mit wandernden Lichtflecken."
        case .christmasTree: return "Baum mit Stern, Lichtern und Schneefall – die Lichter gehen mit jeder Runde mehr an."
        case .winter: return "Drehendes Eiskristall im Schneegestöber."
        }
    }
}

// MARK: - Widget-Konfiguration

/// Woher ein Widget seine Werte bezieht.
enum TimerSource: String, CaseIterable, Identifiable, AppEnum {
    /// Die Einstellungen, die in der App „Widget-Werkstatt“ vorgenommen werden.
    case appSettings
    /// Eigene Werte nur für dieses eine Widget (langes Drücken → Widget bearbeiten).
    case widgetSettings

    var id: String { rawValue }

    static var typeDisplayRepresentation: TypeDisplayRepresentation = TypeDisplayRepresentation(name: "Quelle")

    static var caseDisplayRepresentations: [TimerSource: DisplayRepresentation] = [
        .appSettings: DisplayRepresentation(
            title: "Einstellungen der App",
            subtitle: "Übernehmen, was du in Widget-Werkstatt einstellst"
        ),
        .widgetSettings: DisplayRepresentation(
            title: "Nur dieses Widget",
            subtitle: "Eigene Werte für dieses Widget"
        )
    ]

    var title: String {
        switch self {
        case .appSettings: return "Aus der App"
        case .widgetSettings: return "Nur dieses Widget"
        }
    }
}

struct TimerConfigIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Timer"
    static var description = IntentDescription("Standardmäßig zeigt das Widget den Timer, den du in der App einstellst. Optional kannst du hier eigene Werte nur für dieses Widget wählen.")

    @Parameter(title: "Zielzeitpunkt", description: "Datum und Uhrzeit, auf die der Timer zuläuft.")
    var targetDate: Date

    @Parameter(title: "Höchste Stelle")
    var unit: TimerUnit

    @Parameter(title: "Quelle", default: .appSettings)
    var source: TimerSource

    @Parameter(title: "Design", default: .christmasTree)
    var design: TimerDesign

    init() {
        self.targetDate = TimerConfigIntent.defaultTarget
        self.unit = .days
        self.source = .appSettings
        self.design = .christmasTree
    }

    init(targetDate: Date, unit: TimerUnit, source: TimerSource = .appSettings, design: TimerDesign = .christmasTree) {
        self.targetDate = targetDate
        self.unit = unit
        self.source = source
        self.design = design
    }

    static var defaultTarget: Date {
        let calendar = Calendar.current
        let now = Date()
        let nextYear = calendar.component(.year, from: now) + 1
        return calendar.date(from: DateComponents(year: nextYear, month: 1, day: 1, hour: 0, minute: 0, second: 0))
            ?? now.addingTimeInterval(60 * 60 * 24 * 100)
    }

    static var parameterSummary: some ParameterSummary {
        Summary("Timer – Quelle: \(\.$source)")
    }
}

// MARK: - Berechnung

/// Die drei angezeigten Werte passend zur gewählten höchsten Stelle.
struct TimerValues: Equatable {
    let unit: TimerUnit
    let values: [Int]
    let isPast: Bool
    /// Fortschritt innerhalb der kleinsten angezeigten Stelle (0…1) – treibt die Deko-Animation.
    let cycleProgress: Double

    func value(for component: TimerComponent) -> Int {
        guard let index = unit.components.firstIndex(of: component), index < values.count else { return 0 }
        return values[index]
    }
}

enum TimerMath {
    /// Zerlegt die Zeitspanne zwischen Start und Ziel in genau drei Stellen,
    /// beginnend bei der gewählten höchsten Stelle. Beispiel „Stunden“:
    /// Gesamtstunden, Minuten, Sekunden (41 · 50 · 49). Beispiel „Tage“:
    /// Gesamttage, Stunden, Minuten.
    static func values(from start: Date, to end: Date, unit: TimerUnit, calendar: Calendar = .current) -> TimerValues {
        let isPast = end < start
        let earlier = isPast ? end : start
        let later = isPast ? start : end

        let comps = calendar.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: earlier,
            to: later
        )

        let years = comps.year ?? 0
        let months = comps.month ?? 0
        let days = comps.day ?? 0
        let hours = comps.hour ?? 0
        let minutes = comps.minute ?? 0
        let seconds = comps.second ?? 0

        let totalDays = calendar.dateComponents([.day], from: earlier, to: later).day ?? (days)
        let totalHours = calendar.dateComponents([.hour], from: earlier, to: later).hour ?? (days * 24 + hours)
        let totalMonths = years * 12 + months

        let values: [Int]
        let cycleProgress: Double

        switch unit {
        case .years:
            values = [years, months, days / 7]
            cycleProgress = 1 - Double(days % 7) / 7
        case .months:
            values = [totalMonths, days / 7, days % 7]
            cycleProgress = 1 - Double(days % 7) / 7
        case .weeks:
            values = [totalDays / 7, totalDays % 7, hours]
            cycleProgress = 1 - Double(hours) / 24
        case .days:
            values = [totalDays, hours, minutes]
            cycleProgress = 1 - Double(minutes) / 60
        case .hours:
            values = [totalHours, minutes, seconds]
            cycleProgress = 1 - Double(seconds) / 60
        }

        return TimerValues(
            unit: unit,
            values: values,
            isPast: isPast,
            cycleProgress: isPast ? 1 : min(max(cycleProgress, 0), 1)
        )
    }
}

// MARK: - Helfer

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

extension Date {
    /// Lesbares Ziel-Datum, z. B. „01.01.2027, 00:00“.
    var timerTargetLabel: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "de_DE")
        formatter.dateFormat = "dd.MM.yyyy, HH:mm"
        return formatter.string(from: self)
    }
}

enum TimerPalette {
    static let accent = Color(red: 0.49, green: 0.36, blue: 1.0)
    static let cyan = Color(red: 0.24, green: 0.82, blue: 0.95)
}
