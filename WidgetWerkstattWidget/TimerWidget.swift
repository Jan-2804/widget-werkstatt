import WidgetKit
import SwiftUI

// MARK: - Eintrag & Zeitplan

struct TimerEntry: TimelineEntry {
    let date: Date
    let targetDate: Date
    let unit: TimerUnit
    let title: String
    let theme: TimerTheme
    let design: TimerDesign
    let fromAppSettings: Bool
}

struct TimerProvider: AppIntentTimelineProvider {
    /// Widgets dürfen nicht frei animieren. Deshalb liefert der Zeitplan viele
    /// Einträge – jedes Mal, wenn ein Eintrag „dran“ ist, zeichnet WidgetKit
    /// die Ansicht neu (Schnee fällt, Lichter funkeln, Zahlen ticken).
    private let animationWindow: TimeInterval = 1800

    func placeholder(in context: Context) -> TimerEntry {
        TimerEntry(
            date: Date(),
            targetDate: TimerConfigIntent.defaultTarget,
            unit: .days,
            title: "Timer",
            theme: .aurora,
            design: .christmasTree,
            fromAppSettings: true
        )
    }

    func snapshot(for configuration: TimerConfigIntent, in context: Context) async -> TimerEntry {
        entry(for: configuration, at: Date())
    }

    /// Wertet die Quelle aus: App-Einstellungen (App Group) oder die Werte,
    /// die direkt am Widget eingestellt wurden.
    private func entry(for configuration: TimerConfigIntent, at date: Date) -> TimerEntry {
        if configuration.source == .appSettings, let shared = TimerSettings.loadShared() {
            return TimerEntry(
                date: date,
                targetDate: shared.targetDate,
                unit: shared.unit,
                title: shared.displayTitle,
                theme: shared.theme,
                design: shared.design,
                fromAppSettings: true
            )
        }
        return TimerEntry(
            date: date,
            targetDate: configuration.targetDate,
            unit: configuration.unit,
            title: "Timer",
            theme: .aurora,
            design: configuration.design,
            fromAppSettings: false
        )
    }

    func timeline(for configuration: TimerConfigIntent, in context: Context) async -> Timeline<TimerEntry> {
        let now = Date()
        let base = entry(for: configuration, at: now)

        // Bei „Stunden“ sollen die Sekunden sichtbar ticken → jede Sekunde ein
        // Eintrag. Bei den größeren Stellen reicht alle 2 Sekunden für die Deko.
        let step: TimeInterval = base.unit == .hours ? 1 : 2
        let count = max(2, Int(animationWindow / step))

        let entries: [TimerEntry] = (0..<count).map { index in
            TimerEntry(
                date: now.addingTimeInterval(Double(index) * step),
                targetDate: base.targetDate,
                unit: base.unit,
                title: base.title,
                theme: base.theme,
                design: base.design,
                fromAppSettings: base.fromAppSettings
            )
        }
        return Timeline(entries: entries, policy: .after(now.addingTimeInterval(Double(count) * step)))
    }
}

// MARK: - Widget-Ansicht

struct TimerWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TimerEntry

    private var values: TimerValues {
        TimerMath.values(from: entry.date, to: entry.targetDate, unit: entry.unit)
    }

    private var isPast: Bool { entry.targetDate <= entry.date }

    /// Zeit in Sekunden – steuert Schneefall, Funkeln und Rotation.
    private var phase: Double { entry.date.timeIntervalSinceReferenceDate }

    var body: some View {
        content
            .containerBackground(for: .widget) {
                switch family {
                case .accessoryRectangular, .accessoryCircular, .accessoryInline:
                    Color.clear
                default:
                    TimerBackdrop(design: entry.design, theme: entry.theme, phase: phase)
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .accessoryRectangular:
            accessoryRectangular
        case .accessoryCircular:
            accessoryCircular
        case .systemSmall:
            smallLayout
        case .systemLarge:
            largeLayout
        default:
            mediumLayout
        }
    }

    // MARK: Kleine Kachel

    private var smallLayout: some View {
        VStack(alignment: .leading, spacing: 4) {
            header(compact: true)

            Spacer(minLength: 2)

            digits(size: 22)

            if entry.design == .christmasTree {
                ChristmasTreeView(phase: phase, progress: values.cycleProgress)
                    .frame(maxWidth: .infinity)
                    .frame(height: 38)
            }

            Spacer(minLength: 2)

            footer
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    // MARK: Mittlere Kachel

    private var mediumLayout: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 6) {
                header(compact: false)

                Spacer(minLength: 0)

                digits(size: 30)

                Spacer(minLength: 0)

                if entry.design != .christmasTree {
                    footer
                }
            }

            if entry.design == .christmasTree {
                ChristmasTreeView(phase: phase, progress: values.cycleProgress)
                    .frame(width: 72, height: 100)
            }
        }
    }

    // MARK: Große Kachel

    private var largeLayout: some View {
        VStack(alignment: .leading, spacing: 10) {
            header(compact: false)

            digits(size: 52)

            if entry.design == .christmasTree {
                ChristmasTreeView(phase: phase, progress: values.cycleProgress)
                    .frame(maxWidth: .infinity)
                    .frame(height: 150)
            } else {
                Spacer(minLength: 0)
                Image(systemName: entry.design == .winter ? "snowflake" : "sparkles")
                    .font(.system(size: 54, weight: .ultraLight))
                    .foregroundStyle(.white.opacity(0.22))
                    .rotationEffect(.degrees(entry.design == .winter ? phase * 12 : 0))
                    .frame(maxWidth: .infinity)
                Spacer(minLength: 0)
            }

            footer
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: Bausteine

    private func header(compact: Bool) -> some View {
        HStack(spacing: 5) {
            Image(systemName: "sparkles")
                .font(.system(size: compact ? 9 : 11, weight: .bold))
                .foregroundStyle(entry.theme.secondary)

            Text(entry.title.uppercased())
                .font(.system(size: compact ? 9 : 10, weight: .heavy, design: .rounded))
                .tracking(1.2)
                .foregroundStyle(.white.opacity(0.72))
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            Spacer(minLength: 0)

            if isPast {
                Text(compact ? "🎉" : "ZIEL ERREICHT")
                    .font(.system(size: 8, weight: .heavy, design: .rounded))
                    .tracking(0.8)
                    .foregroundStyle(entry.theme.secondary)
                    .padding(.horizontal, compact ? 4 : 6)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(entry.theme.secondary.opacity(0.16)))
            } else {
                Text(entry.unit.title.uppercased())
                    .font(.system(size: 8, weight: .heavy, design: .rounded))
                    .tracking(0.8)
                    .foregroundStyle(.white.opacity(0.6))
                    .padding(.horizontal, compact ? 4 : 6)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(.white.opacity(0.10)))
                    .lineLimit(1)
            }
        }
    }

    /// Immer drei Spalten mit Zahl und Einheit – auch bei „Stunden“.
    /// Die Werte kommen aus dem Timeline-Eintrag und ticken daher im Takt
    /// des Zeitplans (jede Sekunde bei Stunden).
    /// Drei Spalten mit Zahl und Einheit. Bewusst `Text(verbatim:)` mit festen
    /// Schriftgrößen und ohne `minimumScaleFactor` – so kann die Zahl weder
    /// leer formatiert noch auf Unsichtbarkeit herunterskaliert werden.
    private func digits(size: CGFloat) -> some View {
        // Aufbau wie in 1.1 (dort wurden die Zahlen auf dem Geraet korrekt
        // gezeichnet): die Spalte bekommt die volle Breite, nicht der Text.
        HStack(alignment: .top, spacing: 4) {
            ForEach(entry.unit.components) { component in
                VStack(spacing: 2) {
                    Text(verbatim: String(values.value(for: component)))
                        .font(.system(size: size, weight: .black, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    Text(verbatim: component.shortLabel)
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .tracking(0.6)
                        .foregroundStyle(.white.opacity(0.6))
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 5) {
            Image(systemName: isPast ? "checkmark.seal.fill" : "flag.checkered")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(entry.theme.primary)

            Text(verbatim: isPast
                 ? "Seit \(entry.targetDate.timerTargetLabel)"
                 : "Ziel: \(entry.targetDate.timerTargetLabel)")
                .font(.system(size: 9, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.62))
                .lineLimit(1)

            Spacer(minLength: 0)

            Text(verbatim: "\(TimerVersion.tag) \(entry.fromAppSettings ? "App" : "Widget")")
                .font(.system(size: 8, weight: .bold, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.40))
                .lineLimit(1)
        }
    }

    // MARK: Sperrbildschirm

    private var accessoryRectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: "sparkles")
                    .font(.system(size: 10, weight: .bold))
                Text(verbatim: "\(entry.title) · \(entry.unit.title)")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .lineLimit(1)
            }
            .foregroundStyle(.secondary)

            HStack(alignment: .firstTextBaseline, spacing: 5) {
                ForEach(entry.unit.components) { component in
                    HStack(alignment: .firstTextBaseline, spacing: 1) {
                        Text(verbatim: String(values.value(for: component)))
                            .font(.system(size: 18, weight: .black, design: .rounded))
                            .monospacedDigit()
                        Text(verbatim: component.shortLabel)
                            .font(.system(size: 7, weight: .bold, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                    .lineLimit(1)
                }
            }

            Text(entry.targetDate.timerTargetLabel)
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Runder Sperrbildschirm-Timer mit Fortschrittsring und der größten Stelle.
    private var accessoryCircular: some View {
        let progress = values.isPast ? 1.0 : values.cycleProgress
        return ZStack {
            Circle()
                .stroke(.white.opacity(0.22), lineWidth: 4)

            Circle()
                .trim(from: 0, to: max(0.03, min(1, progress)))
                .stroke(style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))

            VStack(spacing: 0) {
                Text(verbatim: String(values.values.first ?? 0))
                    .font(.system(size: 19, weight: .black, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(verbatim: entry.unit.component.shortLabel)
                    .font(.system(size: 7, weight: .bold, design: .rounded))
                    .tracking(0.4)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .widgetAccentable()
    }
}

// MARK: - Widget-Definition

struct TimerWidget: Widget {
    static let kind: String = "WidgetWerkstattTimer"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: Self.kind,
            intent: TimerConfigIntent.self,
            provider: TimerProvider()
        ) { entry in
            TimerWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Timer")
        .description("Countdown in drei Designs – Klassisch, Weihnachtsbaum und Winterzauber – mit Schnee, funkelnden Lichtern und tickenden Zahlen. Die Werte stellst du in der App ein.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular])
    }
}
