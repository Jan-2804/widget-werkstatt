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
    /// Einträge im 2-Sekunden-Takt – jedes Mal, wenn ein Eintrag „dran“ ist,
    /// zeichnet WidgetKit die Deko neu (Schnee fällt, Lichter funkeln).
    private let animationStep: TimeInterval = 2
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
        let count = max(2, Int(animationWindow / animationStep))

        let entries: [TimerEntry] = (0..<count).map { index in
            TimerEntry(
                date: now.addingTimeInterval(Double(index) * animationStep),
                targetDate: base.targetDate,
                unit: base.unit,
                title: base.title,
                theme: base.theme,
                design: base.design,
                fromAppSettings: base.fromAppSettings
            )
        }
        return Timeline(entries: entries, policy: .after(now.addingTimeInterval(Double(count) * animationStep)))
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

    /// Zeitraum für die nativ animierten Widget-Elemente (tickende Uhrzeit).
    private var tickerRange: ClosedRange<Date> {
        if isPast {
            let end = max(entry.date.addingTimeInterval(60 * 60 * 24 * 365 * 30), entry.targetDate)
            return entry.targetDate...max(end, entry.targetDate.addingTimeInterval(60))
        }
        let end = max(entry.targetDate.addingTimeInterval(1), entry.date.addingTimeInterval(60))
        return entry.date...end
    }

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

            Spacer(minLength: 0)

            if entry.design == .christmasTree {
                HStack(alignment: .bottom, spacing: 4) {
                    digitsOrTicker(size: 22, alignLeading: true)
                    ChristmasTreeView(phase: phase, progress: values.cycleProgress)
                        .frame(width: 40, height: 62)
                }
            } else {
                digitsOrTicker(size: 26, alignLeading: false)
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    // MARK: Mittlere Kachel

    private var mediumLayout: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 6) {
                header(compact: false)

                Spacer(minLength: 0)

                digitsOrTicker(size: 34, alignLeading: false)

                Spacer(minLength: 0)

                if entry.design != .christmasTree {
                    footer
                }
            }

            if entry.design == .christmasTree {
                ChristmasTreeView(phase: phase, progress: values.cycleProgress)
                    .frame(width: 82, height: 108)
            }
        }
    }

    // MARK: Große Kachel

    private var largeLayout: some View {
        VStack(alignment: .leading, spacing: 10) {
            header(compact: false)

            digitsOrTicker(size: 54, alignLeading: false)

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

    @ViewBuilder
    private func digitsOrTicker(size: CGFloat, alignLeading: Bool) -> some View {
        if entry.unit == .hours {
            VStack(alignment: alignLeading ? .leading : .center, spacing: 2) {
                Text(timerInterval: tickerRange, countsDown: !isPast, showsHours: true)
                    .font(.system(size: size * 1.1, weight: .black, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                    .frame(maxWidth: .infinity, alignment: alignLeading ? .leading : .center)

                Text("STD · MIN · SEK")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .tracking(0.7)
                    .foregroundStyle(.white.opacity(0.58))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(maxWidth: .infinity, alignment: alignLeading ? .leading : .center)
            }
        } else {
            HStack(alignment: .top, spacing: 4) {
                ForEach(entry.unit.components) { component in
                    VStack(spacing: 1) {
                        Text("\(values.value(for: component))")
                            .font(.system(size: size, weight: .black, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.4)
                            .contentTransition(.numericText(countsDown: !values.isPast))

                        Text(component.shortLabel)
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                            .tracking(0.7)
                            .foregroundStyle(.white.opacity(0.58))
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 6) {
            Image(systemName: isPast ? "checkmark.seal.fill" : "flag.checkered")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(entry.theme.primary)

            Text(isPast
                 ? "Seit \(entry.targetDate.timerTargetLabel) – zählt hoch"
                 : "Ziel: \(entry.targetDate.timerTargetLabel)")
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.62))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }

    // MARK: Sperrbildschirm

    private var accessoryRectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: "sparkles")
                    .font(.system(size: 10, weight: .bold))
                Text("\(entry.title) · \(entry.unit.title)")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .lineLimit(1)
            }
            .foregroundStyle(.secondary)

            if entry.unit == .hours {
                Text(timerInterval: tickerRange, countsDown: !isPast, showsHours: true)
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            } else {
                Text(values.values.map { String($0) }.joined(separator: " : "))
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .contentTransition(.numericText(countsDown: !values.isPast))
            }

            Text(entry.targetDate.timerTargetLabel)
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Runder Sperrbildschirm-Timer: der Fortschrittsring läuft nativ animiert mit.
    private var accessoryCircular: some View {
        Group {
            if entry.unit == .hours {
                ProgressView(timerInterval: tickerRange, countsDown: !isPast) {
                    EmptyView()
                } currentValueLabel: {
                    Text(timerInterval: tickerRange, countsDown: !isPast, showsHours: true)
                        .font(.system(size: 13, weight: .black, design: .rounded))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.4)
                }
                .progressViewStyle(.circular)
            } else {
                ProgressView(timerInterval: entry.date...max(entry.targetDate, entry.date.addingTimeInterval(1)), countsDown: !isPast) {
                    EmptyView()
                } currentValueLabel: {
                    VStack(spacing: 0) {
                        Text("\(values.values.first ?? 0)")
                            .font(.system(size: 20, weight: .black, design: .rounded))
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                        Text(entry.unit.component.shortLabel)
                            .font(.system(size: 8, weight: .bold, design: .rounded))
                            .tracking(0.5)
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                    }
                }
                .progressViewStyle(.circular)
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
        .description("Countdown in drei Designs – Klassisch, Weihnachtsbaum und Winterzauber – mit Schnee, funkelnden Lichtern und live tickenden Zahlen. Die Werte stellst du in der App ein.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular])
    }
}
