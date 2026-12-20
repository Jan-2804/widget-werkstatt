import Foundation
import SwiftUI
import WidgetKit

// MARK: - App Group

/// Gemeinsamer Speicherort von App und Widget.
enum SharedConfig {
    /// Muss mit den Entitlements beider Targets und der AltStore-Quelle übereinstimmen.
    static let appGroupID = "group.com.janwilke.widgetwerkstatt"
    static let widgetKind = "WidgetWerkstattTimer"
    static let settingsKey = "timer.settings.v2"

    /// Liefert die geteilten UserDefaults – oder `nil`, wenn die Signatur keinen
    /// Zugriff auf die App Group erlaubt (z. B. bei manchen Sideload-Setups).
    static var sharedDefaults: UserDefaults? {
        guard FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) != nil else {
            return nil
        }
        return UserDefaults(suiteName: appGroupID)
    }

    static var isAppGroupAvailable: Bool {
        containerURL != nil
    }

    private static var containerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID)
    }
}

// MARK: - Farbthemen

enum TimerTheme: String, CaseIterable, Identifiable, Codable {
    case aurora
    case sunset
    case ocean
    case neon

    var id: String { rawValue }

    var title: String {
        switch self {
        case .aurora: return "Aurora"
        case .sunset: return "Sunset"
        case .ocean: return "Ozean"
        case .neon: return "Neon"
        }
    }

    var primary: Color {
        switch self {
        case .aurora: return Color(red: 0.49, green: 0.36, blue: 1.00)
        case .sunset: return Color(red: 1.00, green: 0.42, blue: 0.42)
        case .ocean: return Color(red: 0.13, green: 0.83, blue: 0.93)
        case .neon: return Color(red: 0.96, green: 0.45, blue: 0.71)
        }
    }

    var secondary: Color {
        switch self {
        case .aurora: return Color(red: 0.24, green: 0.82, blue: 0.95)
        case .sunset: return Color(red: 1.00, green: 0.72, blue: 0.42)
        case .ocean: return Color(red: 0.23, green: 0.51, blue: 0.96)
        case .neon: return Color(red: 0.75, green: 0.52, blue: 0.99)
        }
    }

    var topBackground: Color {
        switch self {
        case .aurora: return Color(red: 0.09, green: 0.07, blue: 0.20)
        case .sunset: return Color(red: 0.22, green: 0.07, blue: 0.14)
        case .ocean: return Color(red: 0.03, green: 0.12, blue: 0.22)
        case .neon: return Color(red: 0.13, green: 0.05, blue: 0.18)
        }
    }

    var bottomBackground: Color {
        switch self {
        case .aurora: return Color(red: 0.04, green: 0.06, blue: 0.15)
        case .sunset: return Color(red: 0.09, green: 0.04, blue: 0.10)
        case .ocean: return Color(red: 0.02, green: 0.06, blue: 0.14)
        case .neon: return Color(red: 0.06, green: 0.03, blue: 0.12)
        }
    }

    var appBackground: Color {
        switch self {
        case .aurora: return Color(red: 0.05, green: 0.05, blue: 0.11)
        case .sunset: return Color(red: 0.10, green: 0.04, blue: 0.08)
        case .ocean: return Color(red: 0.03, green: 0.06, blue: 0.11)
        case .neon: return Color(red: 0.07, green: 0.03, blue: 0.11)
        }
    }

    var widgetGradient: LinearGradient {
        LinearGradient(
            colors: [topBackground, bottomBackground],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var appGradient: LinearGradient {
        LinearGradient(
            colors: [topBackground, appBackground, bottomBackground],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var confettiColors: [Color] {
        [primary, secondary, .white, primary.opacity(0.85), secondary.opacity(0.85)]
    }
}

// MARK: - Einstellungen

/// Alles, was der Nutzer in der App einstellt und was das Widget anzeigt.
struct TimerSettings: Codable, Equatable {
    var targetDate: Date
    var unitRaw: String
    var title: String
    var themeRaw: String
    var animationsEnabled: Bool

    init(targetDate: Date, unit: TimerUnit, title: String = "", theme: TimerTheme = .aurora, animationsEnabled: Bool = true) {
        self.targetDate = targetDate
        self.unitRaw = unit.rawValue
        self.title = title
        self.themeRaw = theme.rawValue
        self.animationsEnabled = animationsEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case targetDate, unitRaw, title, themeRaw, animationsEnabled
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        targetDate = try container.decode(Date.self, forKey: .targetDate)
        unitRaw = try container.decodeIfPresent(String.self, forKey: .unitRaw) ?? TimerUnit.days.rawValue
        title = try container.decodeIfPresent(String.self, forKey: .title) ?? ""
        themeRaw = try container.decodeIfPresent(String.self, forKey: .themeRaw) ?? TimerTheme.aurora.rawValue
        animationsEnabled = try container.decodeIfPresent(Bool.self, forKey: .animationsEnabled) ?? true
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(targetDate, forKey: .targetDate)
        try container.encode(unitRaw, forKey: .unitRaw)
        try container.encode(title, forKey: .title)
        try container.encode(themeRaw, forKey: .themeRaw)
        try container.encode(animationsEnabled, forKey: .animationsEnabled)
    }

    var unit: TimerUnit {
        get { TimerUnit(rawValue: unitRaw) ?? .days }
        set { unitRaw = newValue.rawValue }
    }

    var theme: TimerTheme {
        get { TimerTheme(rawValue: themeRaw) ?? .aurora }
        set { themeRaw = newValue.rawValue }
    }

    var displayTitle: String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Timer" : trimmed
    }

    static func `default`() -> TimerSettings {
        TimerSettings(targetDate: TimerConfigIntent.defaultTarget, unit: .days)
    }

    // MARK: Laden & Speichern

    /// Liest die Einstellungen aus der App Group (für das Widget und die App).
    static func loadShared() -> TimerSettings? {
        guard let defaults = SharedConfig.sharedDefaults,
              let data = defaults.data(forKey: SharedConfig.settingsKey) else { return nil }
        return try? JSONDecoder().decode(TimerSettings.self, from: data)
    }

    /// Lädt in der App: bevorzugt aus der App Group, sonst aus den lokalen Einstellungen.
    static func loadInApp() -> TimerSettings {
        if let shared = loadShared() { return shared }
        if let data = UserDefaults.standard.data(forKey: SharedConfig.settingsKey),
           let local = try? JSONDecoder().decode(TimerSettings.self, from: data) {
            return local
        }
        return TimerSettings.default()
    }

    /// Speichert in der App. Gibt `true` zurück, wenn das Widget mitlesen kann.
    @discardableResult
    func saveFromApp() -> Bool {
        guard let data = try? JSONEncoder().encode(self) else { return false }
        UserDefaults.standard.set(data, forKey: SharedConfig.settingsKey)
        guard let defaults = SharedConfig.sharedDefaults else { return false }
        defaults.set(data, forKey: SharedConfig.settingsKey)
        return true
    }
}
