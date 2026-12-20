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
    /// Jahre → Jahre, Monate, Wochen · Monate → Monate, Wochen, Tage ·
    /// Wochen → Wochen, Tage, Stunden · Tage → Tage, Stunden, Minuten ·
    /// Stunden → Stunden, Minuten, Sekunden.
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

// MARK: - Berechnung

struct TimerBreakdown: Equatable {
    var years = 0
    var months = 0
    var weeks = 0
    var days = 0
    var hours = 0
    var minutes = 0
    var seconds = 0
    var isPast = false

    func value(for component: TimerComponent) -> Int {
        switch component {
        case .years: return years
        case .months: return months
        case .weeks: return weeks
        case .days: return days
        case .hours: return hours
        case .minutes: return minutes
        case .seconds: return seconds
        }
    }

    func values(for components: [TimerComponent]) -> [Int] {
        components.map { value(for: $0) }
    }
}

enum TimerMath {
    /// Zerlegt die Zeitspanne zwischen zwei Daten in Jahre, Monate, Wochen,
    /// Tage, Stunden, Minuten und Sekunden. Läuft das Ziel in der
    /// Vergangenheit, werden die Werte ab dem Ziel hochgezählt (`isPast`).
    static func breakdown(from start: Date, to end: Date, calendar: Calendar = .current) -> TimerBreakdown {
        let isPast = end < start
        let earlier = isPast ? end : start
        let later = isPast ? start : end

        let comps = calendar.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: earlier,
            to: later
        )

        var result = TimerBreakdown()
        result.years = comps.year ?? 0
        result.months = comps.month ?? 0
        let totalDays = comps.day ?? 0
        result.weeks = totalDays / 7
        result.days = totalDays % 7
        result.hours = comps.hour ?? 0
        result.minutes = comps.minute ?? 0
        result.seconds = comps.second ?? 0
        result.isPast = isPast
        return result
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

    init() {
        self.targetDate = TimerConfigIntent.defaultTarget
        self.unit = .days
        self.source = .appSettings
    }

    init(targetDate: Date, unit: TimerUnit, source: TimerSource = .appSettings) {
        self.targetDate = targetDate
        self.unit = unit
        self.source = source
    }

    static var defaultTarget: Date {
        let calendar = Calendar.current
        let now = Date()
        let nextYear = calendar.component(.year, from: now) + 1
        return calendar.date(from: DateComponents(year: nextYear, month: 1, day: 1, hour: 0, minute: 0, second: 0))
            ?? now.addingTimeInterval(60 * 60 * 24 * 100)
    }

    static var parameterSummary: some ParameterSummary {
        Summary("Timer – Quelle: \(\.$source)") {
            When(\.$source, .equalTo, .widgetSettings) {
                \.$targetDate
                \.$unit
            }
        }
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
