import WidgetKit
import SwiftUI

// MARK: - Eintrag & Zeitplan

struct TimerEntry: TimelineEntry {
    let date: Date
    let targetDate: Date
    let unit: TimerUnit
}

struct TimerProvider: AppIntentTimelineProvider {
    private let hourlyStep: TimeInterval = 60

    func placeholder(in context: Context) -> TimerEntry {
        TimerEntry(date: Date(), targetDate: TimerConfigIntent.defaultTarget, unit: .days)
    }

    func snapshot(for configuration: TimerConfigIntent, in context: Context) async -> TimerEntry {
        TimerEntry(date: Date(), targetDate: configuration.targetDate, unit: configuration.unit)
    }

    func timeline(for configuration: TimerConfigIntent, in context: Context) async -> Timeline<TimerEntry> {
        let now = Date()
        let target = configuration.targetDate
        let unit = configuration.unit

        // Stunden: Minuten und Sekunden ticken nativ über Text(timerInterval:),
        // deshalb reicht ein Eintrag – neu berechnet wird stündlich bzw. kurz
        // nachdem das Ziel erreicht wurde.
        if unit == .hours {
            let entry = TimerEntry(date: now, targetDate: target, unit: unit)
            var next = now.addingTimeInterval(3600)
            if target > now, target < next {
                next = target.addingTimeInterval(5)
            }
            if target <= now, now.timeIntervalSince(target) < 60 {
                next = now.addingTimeInterval(10)
            }
            return Timeline(entries: [entry], policy: .after(next))
        }

        // Alle anderen Stufen: Einträge im passenden Takt vorausberechnen,
        // damit die Zahlen ohne Nachladen weiterzählen.
        let step: TimeInterval
        let count: Int
        switch unit {
        case .days:
            step = 60
            count = 60          // eine Minute, eine Stunde weit
        case .weeks:
            step = 900
            count = 48          // 15 Minuten, zwölf Stunden weit
        case .months, .years:
            step = 3600
            count = 24          // stündlich, einen Tag weit
        case .hours:
            step = hourlyStep
            count = 1
        }

        let entries: [TimerEntry] = (0..<count).map { index in
            TimerEntry(
                date: now.addingTimeInterval(Double(index) * step),
                targetDate: target,
                unit: unit
            )
        }
        return Timeline(entries: entries, policy: .after(now.addingTimeInterval(Double(count) * step)))
    }
}

// MARK: - Widget

struct TimerWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TimerEntry

    private var breakdown: TimerBreakdown {
        TimerMath.breakdown(from: entry.date, to: entry.targetDate)
    }

    private var isPast: Bool {
        entry.targetDate <= entry.date
    }

    var body: some View {
        content
            .containerBackground(for: .widget) {
                if family == .accessoryRectangular || family == .accessoryCircular || family == .accessoryInline {
                    Color.clear
                } else {
                    TimerWidgetBackground()
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .accessoryRectangular:
            accessoryRectangular
        case .systemSmall:
            mainCard(numberSize: 28, showFooter: false)
        case .systemLarge:
            mainCard(numberSize: 52, showFooter: true)
        default:
            mainCard(numberSize: 44, showFooter: true)
        }
    }

    // MARK: Große Kacheln

    private func mainCard(numberSize: CGFloat, showFooter: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            header

            Spacer(minLength: 0)

            if entry.unit == .hours {
                liveTicker(size: numberSize)
            } else {
                columns(numberSize: numberSize)
            }

            Spacer(minLength: 0)

            if showFooter {
                footer
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var header: some View {
        HStack(spacing: 6) {
            Image(systemName: "sparkles")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(TimerPalette.cyan)
                .symbolEffect(.pulse, options: .repeating)

            Text(entry.unit.title.uppercased())
                .font(.system(size: 10, weight: .heavy, design: .rounded))
                .tracking(1.4)
                .foregroundStyle(.white.opacity(0.62))

            Spacer(minLength: 0)

            if isPast {
                Text("ZIEL ERREICHT")
                    .font(.system(size: 8, weight: .heavy, design: .rounded))
                    .tracking(0.8)
                    .foregroundStyle(TimerPalette.cyan)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(TimerPalette.cyan.opacity(0.16)))
            }
        }
    }

    private func columns(numberSize: CGFloat) -> some View {
        HStack(alignment: .top, spacing: 6) {
            ForEach(entry.unit.components) { component in
                VStack(spacing: 2) {
                    Text("\(breakdown.value(for: component))")
                        .font(.system(size: numberSize, weight: .black, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.4)
                        .contentTransition(.numericText(countsDown: !breakdown.isPast))

                    Text(component.shortLabel)
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .tracking(0.7)
                        .foregroundStyle(.white.opacity(0.55))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func liveTicker(size: CGFloat) -> some View {
        let lower = isPast ? entry.targetDate : entry.date
        let upper = isPast
            ? max(entry.date.addingTimeInterval(60 * 60 * 24 * 365 * 30), entry.targetDate)
            : max(entry.targetDate, entry.date)

        return VStack(spacing: 3) {
            Text(timerInterval: lower...upper, countsDown: !isPast, showsHours: true)
                .font(.system(size: size, weight: .black, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .frame(maxWidth: .infinity)

            Text("STD · MIN · SEK")
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .tracking(0.7)
                .foregroundStyle(.white.opacity(0.55))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity)
        }
    }

    private var footer: some View {
        HStack(spacing: 6) {
            Image(systemName: isPast ? "checkmark.seal.fill" : "flag.checkered")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(TimerPalette.accent)

            Text(isPast
                 ? "Seit \(entry.targetDate.timerTargetLabel) – zählt hoch"
                 : "Ziel: \(entry.targetDate.timerTargetLabel)")
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.6))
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
                    .symbolEffect(.pulse, options: .repeating)
                Text("Timer · \(entry.unit.title)")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(.secondary)

            if entry.unit == .hours {
                let lower = isPast ? entry.targetDate : entry.date
                let upper = isPast
                    ? max(entry.date.addingTimeInterval(60 * 60 * 24 * 365 * 30), entry.targetDate)
                    : max(entry.targetDate, entry.date)
                Text(timerInterval: lower...upper, countsDown: !isPast, showsHours: true)
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            } else {
                Text(breakdown.values(for: entry.unit.components).map { String($0) }.joined(separator: " : "))
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .contentTransition(.numericText(countsDown: !breakdown.isPast))
            }

            Text(entry.targetDate.timerTargetLabel)
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct TimerWidgetBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.09, green: 0.07, blue: 0.20),
                    Color(red: 0.04, green: 0.06, blue: 0.15)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(
                    RadialGradient(
                        colors: [TimerPalette.accent.opacity(0.62), TimerPalette.accent.opacity(0.0)],
                        center: .center,
                        startRadius: 2,
                        endRadius: 150
                    )
                )
                .frame(width: 300, height: 300)
                .offset(x: 90, y: -110)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [TimerPalette.cyan.opacity(0.42), TimerPalette.cyan.opacity(0.0)],
                        center: .center,
                        startRadius: 2,
                        endRadius: 130
                    )
                )
                .frame(width: 260, height: 260)
                .offset(x: -100, y: 130)
        }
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
        .description("Countdown bis zu deinem Ziel – mit Jahren, Monaten, Wochen, Tagen oder Stunden als höchster Stelle und zwei weiteren Stellen.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular])
    }
}
