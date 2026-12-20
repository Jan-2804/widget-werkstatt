import SwiftUI

struct ContentView: View {
    @AppStorage("targetDate") private var targetTimestamp: Double = 0
    @AppStorage("unitRaw") private var unitRaw: String = TimerUnit.days.rawValue

    private var unit: TimerUnit {
        TimerUnit(rawValue: unitRaw) ?? .days
    }

    private var targetDate: Date {
        targetTimestamp > 0 ? Date(timeIntervalSince1970: targetTimestamp) : TimerConfigIntent.defaultTarget
    }

    private var accent: Color { TimerPalette.accent }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    previewCard
                    configCard
                    galleryCard
                    howToCard
                    footer
                }
                .padding(20)
            }
            .background(background.ignoresSafeArea())
            .navigationTitle("Widget-Werkstatt")
            .navigationBarTitleDisplayMode(.large)
            .onAppear {
                if targetTimestamp <= 0 {
                    targetTimestamp = TimerConfigIntent.defaultTarget.timeIntervalSince1970
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: Hintergrund

    private var background: some View {
        ZStack {
            Color(red: 0.05, green: 0.05, blue: 0.11)
            Circle()
                .fill(RadialGradient(colors: [accent.opacity(0.45), .clear], center: .center, startRadius: 10, endRadius: 260))
                .frame(width: 520, height: 520)
                .offset(x: 130, y: -200)
            Circle()
                .fill(RadialGradient(colors: [TimerPalette.cyan.opacity(0.28), .clear], center: .center, startRadius: 10, endRadius: 220))
                .frame(width: 440, height: 440)
                .offset(x: -140, y: 320)
        }
    }

    // MARK: Live-Vorschau

    private var previewCard: some View {
        TimelineView(.periodic(from: .now, by: 0.05)) { context in
            let breakdown = TimerMath.breakdown(from: context.date, to: targetDate)
            let components = unit.components

            VStack(spacing: 14) {
                HStack {
                    Label("Live-Vorschau", systemImage: "sparkles")
                        .font(.headline)
                    Spacer()
                    Text(unit.title.uppercased())
                        .font(.caption.weight(.bold))
                        .tracking(1.0)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(.white.opacity(0.12)))
                }

                HStack(alignment: .top, spacing: 8) {
                    ForEach(components) { component in
                        VStack(spacing: 4) {
                            Text("\(breakdown.value(for: component))")
                                .font(.system(size: 38, weight: .black, design: .rounded))
                                .monospacedDigit()
                                .lineLimit(1)
                                .minimumScaleFactor(0.5)
                                .contentTransition(.numericText(countsDown: !breakdown.isPast))
                                .animation(.snappy(duration: 0.25), value: breakdown.value(for: component))
                            Text(component.longLabel.uppercased())
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                .tracking(0.8)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }

                PulsingBar(date: context.date)

                Text(breakdown.isPast
                     ? "Ziel erreicht – der Timer zählt jetzt hoch."
                     : "Ziel: \(targetDate.timerTargetLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(18)
            .background(cardBackground)
        }
    }

    // MARK: Einstellungen

    private var configCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Timer einstellen")
                .font(.headline)

            DatePicker(
                "Zielzeitpunkt",
                selection: Binding(
                    get: { targetDate },
                    set: { targetTimestamp = $0.timeIntervalSince1970 }
                ),
                displayedComponents: [.date, .hourAndMinute]
            )
            .font(.subheadline.weight(.semibold))

            VStack(alignment: .leading, spacing: 8) {
                Text("Höchste Stelle")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)

                Picker("Höchste Stelle", selection: $unitRaw) {
                    ForEach(TimerUnit.allCases) { item in
                        Text(item.title).tag(item.rawValue)
                    }
                }
                .pickerStyle(.segmented)

                Text("Angezeigt werden immer drei Stellen: \(unit.components.map { $0.longLabel }.joined(separator: ", ")).")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                quickButton("+1 Tag", seconds: 86_400)
                quickButton("+1 Woche", seconds: 604_800)
                quickButton("+1 Monat", seconds: 2_592_000)
                quickButton("+1 Jahr", seconds: 31_536_000)
            }
        }
        .padding(18)
        .background(cardBackground)
    }

    private func quickButton(_ title: String, seconds: TimeInterval) -> some View {
        Button {
            withAnimation(.snappy) {
                targetTimestamp = targetDate.addingTimeInterval(seconds).timeIntervalSince1970
            }
        } label: {
            Text(title)
                .font(.subheadline.weight(.bold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Capsule().fill(.white.opacity(0.10)))
        }
        .buttonStyle(.plain)
    }

    // MARK: Widget-Galerie

    private var galleryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Widget-Galerie")
                .font(.headline)

            ForEach(WidgetCatalog.all) { widget in
                widgetRow(
                    icon: widget.systemImage,
                    title: widget.title,
                    subtitle: widget.subtitle,
                    active: widget.isActive
                )
            }
        }
        .padding(18)
        .background(cardBackground)
    }

    private func widgetRow(icon: String, title: String, subtitle: String, active: Bool) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(active ? accent : .secondary)
                .frame(width: 38, height: 38)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.white.opacity(0.08)))

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(title)
                        .font(.subheadline.weight(.bold))
                    if active {
                        Text("AKTIV")
                            .font(.system(size: 9, weight: .heavy, design: .rounded))
                            .tracking(0.8)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(accent.opacity(0.25)))
                            .foregroundStyle(accent)
                    }
                }
                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: Anleitung

    private var howToCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Widget hinzufügen")
                .font(.headline)

            step(1, "Home-Bildschirm lange drücken, bis die Symbole wackeln.")
            step(2, "Oben links auf „+“ tippen und nach „Widget-Werkstatt“ suchen.")
            step(3, "Timer-Widget in der gewünschten Größe hinzufügen.")
            step(4, "Widget lange drücken → „Widget bearbeiten“ → Zielzeitpunkt und höchste Stelle wählen.")
        }
        .padding(18)
        .background(cardBackground)
    }

    private func step(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(number)")
                .font(.system(size: 12, weight: .heavy, design: .rounded))
                .frame(width: 22, height: 22)
                .background(Circle().fill(accent.opacity(0.28)))
            Text(text)
                .font(.footnote)
                .foregroundStyle(.primary.opacity(0.85))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var footer: some View {
        Text("Widget-Werkstatt · Version \(appVersion)")
            .font(.caption2)
            .foregroundStyle(.secondary)
            .padding(.top, 4)
    }

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 24, style: .continuous)
            .fill(.white.opacity(0.06))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(.white.opacity(0.10), lineWidth: 1)
            )
    }
}

/// Weicher, pulsierender Lichtbalken – sorgt in der App für Bewegung.
struct PulsingBar: View {
    let date: Date

    var body: some View {
        GeometryReader { geo in
            let t = date.timeIntervalSinceReferenceDate
            let progress = 0.62 + 0.34 * sin(t * 2.4)
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.white.opacity(0.08))
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [TimerPalette.accent, TimerPalette.cyan],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(8, geo.size.width * progress))
            }
        }
        .frame(height: 6)
    }
}

#Preview {
    ContentView()
}
