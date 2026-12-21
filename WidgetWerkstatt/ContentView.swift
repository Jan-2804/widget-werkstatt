import SwiftUI
import WidgetKit
import UIKit
import ConfettiSwiftUI
import Pow
import Shimmer
import Lottie

struct ContentView: View {
    @State private var settings: TimerSettings = TimerSettings.loadInApp()
    @State private var isSyncing = SharedConfig.isAppGroupAvailable

    @State private var confettiTrigger = 0
    @State private var celebrationID = 0
    @State private var didCelebrate = false

    @State private var showSaved = false
    @State private var hideSavedTask: Task<Void, Never>?

    private let heartbeat = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var theme: TimerTheme { settings.theme }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    previewCard
                    configCard
                    quickCard
                    syncCard
                    galleryCard
                    howToCard
                    footer
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(background.ignoresSafeArea())
            .navigationTitle("Widget-Werkstatt")
            .navigationBarTitleDisplayMode(.large)
            .overlay(alignment: .top) { savedBadge }
        }
        .preferredColorScheme(.dark)
        .confettiCannon(
            trigger: $confettiTrigger,
            num: 46,
            colors: settings.design == .christmasTree ? [.red, .green, .yellow, .white, .mint] : theme.confettiColors,
            confettiSize: 9,
            radius: 240
        )
        .onChange(of: settings) { _, newValue in
            persist(newValue)
        }
        .onReceive(heartbeat) { now in
            checkCompletion(now)
        }
        .onDisappear {
            hideSavedTask?.cancel()
        }
        .task {
            // Beim Start Einstellungen erneut in die App Group schreiben und das
            // Widget neu laden – falls der gemeinsame Speicher erst später bereit stand.
            resync()
        }
    }

    // MARK: Hintergrund der App

    private var background: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !settings.animationsEnabled)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            ZStack {
                theme.appGradient

                Circle()
                    .fill(RadialGradient(colors: [theme.primary.opacity(0.45), .clear], center: .center, startRadius: 10, endRadius: 260))
                    .frame(width: 520, height: 520)
                    .offset(
                        x: 130 + 26 * sin(t * 0.35),
                        y: -200 + 30 * cos(t * 0.27)
                    )

                Circle()
                    .fill(RadialGradient(colors: [theme.secondary.opacity(0.30), .clear], center: .center, startRadius: 10, endRadius: 220))
                    .frame(width: 440, height: 440)
                    .offset(
                        x: -140 + 30 * cos(t * 0.31),
                        y: 320 + 24 * sin(t * 0.23)
                    )
            }
            .animation(.easeInOut(duration: 0.6), value: settings.themeRaw)
        }
    }

    // MARK: Speichern-Hinweis

    private var savedBadge: some View {
        Group {
            if showSaved {
                HStack(spacing: 6) {
                    Image(systemName: isSyncing ? "arrow.triangle.2.circlepath.circle.fill" : "checkmark.circle.fill")
                    Text(isSyncing ? "Gespeichert · Widget aktualisiert" : "Gespeichert")
                }
                .font(.footnote.weight(.bold))
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().stroke(.white.opacity(0.14), lineWidth: 1))
                .shimmering()
                .padding(.top, 6)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
    }

    // MARK: Live-Vorschau (sieht aus wie das Widget)

    private var previewCard: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !settings.animationsEnabled)) { context in
            let now = context.date
            let values = TimerMath.values(from: now, to: settings.targetDate, unit: settings.unit)
            let components = settings.unit.components
            let lastComponent = components.last
            let reached = now >= settings.targetDate
            let phase = now.timeIntervalSinceReferenceDate

            ZStack {
                TimerBackdrop(design: settings.design, theme: theme, phase: phase)

                VStack(alignment: .leading, spacing: 12) {
                    // Kopfzeile
                    HStack(spacing: 8) {
                        Label("Live-Vorschau", systemImage: "sparkles")
                            .font(.subheadline.weight(.bold))
                            .shimmering(active: settings.animationsEnabled)

                        Spacer(minLength: 0)

                        Button {
                            celebrate()
                        } label: {
                            Image(systemName: "party.popper.fill")
                                .font(.system(size: 12, weight: .bold))
                                .frame(width: 30, height: 30)
                                .background(Circle().fill(.white.opacity(0.12)))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Animation abspielen")

                        Text((settings.title.isEmpty ? settings.unit.title : settings.displayTitle).uppercased())
                            .font(.caption.weight(.bold))
                            .tracking(1.0)
                            .lineLimit(1)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(.white.opacity(0.14)))
                    }

                    // Zahlen
                    HStack(alignment: .top, spacing: 8) {
                        ForEach(components) { component in
                            let value = values.value(for: component)
                            VStack(spacing: 4) {
                                Text("\(value)")
                                    .font(.system(size: 38, weight: .black, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.5)
                                    .contentTransition(.numericText(countsDown: !values.isPast))
                                    .animation(.snappy(duration: 0.25), value: value)
                                    .changeEffect(
                                        .spray(origin: .center) {
                                            Image(systemName: "sparkle")
                                                .font(.system(size: 11, weight: .bold))
                                                .foregroundStyle(theme.secondary)
                                        },
                                        value: value,
                                        isEnabled: settings.animationsEnabled && component == lastComponent
                                    )
                                Text(component.longLabel.uppercased())
                                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                                    .tracking(0.8)
                                    .foregroundStyle(.white.opacity(0.65))
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }

                    PulsingBar(date: now, theme: theme, animated: settings.animationsEnabled)

                    if settings.design == .christmasTree {
                        HStack(alignment: .center, spacing: 12) {
                            ChristmasTreeView(phase: phase, progress: values.cycleProgress)
                                .frame(width: 104, height: 132)

                            VStack(alignment: .leading, spacing: 6) {
                                if reached {
                                    Label("Ziel erreicht 🎉", systemImage: "checkmark.seal.fill")
                                        .font(.footnote.weight(.bold))
                                        .foregroundStyle(theme.secondary)
                                } else {
                                    Text("Ziel: \(settings.targetDate.timerTargetLabel)")
                                        .font(.footnote.weight(.semibold))
                                }

                                Text("Die Lichter gehen mit jeder Minute mehr an – im Widget wie hier.")
                                    .font(.caption2)
                                    .foregroundStyle(.white.opacity(0.65))
                                    .fixedSize(horizontal: false, vertical: true)

                                if reached && settings.animationsEnabled {
                                    LottieView(animation: .named("success"))
                                        .playing(loopMode: .playOnce)
                                        .resizable()
                                        .frame(width: 54, height: 40)
                                        .id(celebrationID)
                                }
                            }
                            Spacer(minLength: 0)
                        }
                    } else if reached {
                        HStack(spacing: 10) {
                            if settings.animationsEnabled {
                                LottieView(animation: .named("success"))
                                    .playing(loopMode: .playOnce)
                                    .resizable()
                                    .frame(width: 48, height: 48)
                                    .id(celebrationID)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Ziel erreicht 🎉")
                                    .font(.footnote.weight(.bold))
                                Text("Der Timer zählt jetzt hoch.")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 0)
                        }
                    } else {
                        Text("Ziel: \(settings.targetDate.timerTargetLabel)")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(18)
            }
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(.white.opacity(0.12), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.35), radius: 18, y: 8)
        }
    }

    // MARK: Einstellungen

    private var configCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Widget einstellen")
                .font(.headline)

            Text("Diese Werte gelten für alle Timer-Widgets, die du auf dem Home- oder Sperrbildschirm hinzufügst.")
                .font(.footnote)
                .foregroundStyle(.secondary)

            // Design
            VStack(alignment: .leading, spacing: 10) {
                Text("Design")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)

                HStack(spacing: 10) {
                    ForEach(TimerDesign.allCases) { item in
                        Button {
                            withAnimation(.snappy(duration: 0.35)) {
                                settings.design = item
                            }
                        } label: {
                            VStack(spacing: 6) {
                                Text(item.emoji)
                                    .font(.system(size: 26))
                                Text(item.title)
                                    .font(.caption2.weight(.semibold))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(.white.opacity(item == settings.design ? 0.16 : 0.06))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(item == settings.design ? theme.primary : .clear, lineWidth: 1.5)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                Text(settings.design.subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .contentTransition(.opacity)
                    .animation(.snappy, value: settings.designRaw)
            }

            // Beschriftung
            VStack(alignment: .leading, spacing: 6) {
                Text("Beschriftung")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                TextField("z. B. Weihnachten, Sommerferien …", text: $settings.title)
                    .font(.subheadline.weight(.semibold))
                    .textFieldStyle(.plain)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.white.opacity(0.08)))
                    .submitLabel(.done)
            }

            DatePicker(
                "Zielzeitpunkt",
                selection: $settings.targetDate,
                displayedComponents: [.date, .hourAndMinute]
            )
            .font(.subheadline.weight(.semibold))

            // Höchste Stelle
            VStack(alignment: .leading, spacing: 8) {
                Text("Höchste Stelle")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)

                Picker("Höchste Stelle", selection: $settings.unitRaw) {
                    ForEach(TimerUnit.allCases) { item in
                        Text(item.title).tag(item.rawValue)
                    }
                }
                .pickerStyle(.segmented)

                Text("Angezeigt werden immer drei Stellen: \(settings.unit.components.map { $0.longLabel }.joined(separator: ", ")).")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .contentTransition(.opacity)
                    .animation(.snappy, value: settings.unitRaw)
            }

            // Farbe
            VStack(alignment: .leading, spacing: 10) {
                Text("Farbe")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)

                HStack(spacing: 10) {
                    ForEach(TimerTheme.allCases) { item in
                        Button {
                            withAnimation(.snappy(duration: 0.35)) {
                                settings.theme = item
                            }
                        } label: {
                            VStack(spacing: 6) {
                                ZStack {
                                    Circle()
                                        .fill(
                                            LinearGradient(
                                                colors: [item.primary, item.secondary],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        )
                                        .frame(width: 38, height: 38)
                                    if item == settings.theme {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 13, weight: .black))
                                            .foregroundStyle(.white)
                                            .transition(.scale.combined(with: .opacity))
                                    }
                                }
                                .overlay(
                                    Circle()
                                        .stroke(.white.opacity(item == settings.theme ? 0.9 : 0.15), lineWidth: item == settings.theme ? 2 : 1)
                                )

                                Text(item.title)
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(item == settings.theme ? .primary : .secondary)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Toggle(isOn: $settings.animationsEnabled) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Animationen")
                        .font(.subheadline.weight(.semibold))
                    Text("Schnee, funkelnde Lichter, Konfetti und Glanz – in der App und im Widget.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .tint(theme.primary)
        }
        .padding(18)
        .background(cardBackground)
    }

    // MARK: Schnellwahl

    private var quickCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Schnellwahl")
                .font(.headline)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                quickButton("+1 Tag", seconds: 86_400)
                quickButton("+1 Woche", seconds: 604_800)
                quickButton("+1 Monat", seconds: 2_592_000)
                quickButton("+1 Jahr", seconds: 31_536_000)
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                quickButton("+1 Stunde", seconds: 3_600)
                quickButton("+10 Minuten", seconds: 600)
                quickButton("+1 Minute", seconds: 60)
                quickButton("Jetzt", seconds: 0)
            }
        }
        .padding(18)
        .background(cardBackground)
    }

    private func quickButton(_ title: String, seconds: TimeInterval) -> some View {
        Button {
            withAnimation(.snappy) {
                settings.targetDate = Date().addingTimeInterval(seconds)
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

    // MARK: Synchronisierung

    private var syncCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("App ↔ Widget")
                .font(.headline)

            HStack(alignment: .top, spacing: 10) {
                Circle()
                    .fill(isSyncing ? Color.green : Color.orange)
                    .frame(width: 9, height: 9)
                    .padding(.top, 5)

                VStack(alignment: .leading, spacing: 3) {
                    Text(isSyncing ? "Synchronisierung aktiv" : "Synchronisierung nicht verfügbar")
                        .font(.subheadline.weight(.bold))
                    Text(isSyncing
                         ? "Alles, was du hier einstellst, landet sofort im Timer-Widget. Mit „Nur dieses Widget“ beim Bearbeiten des Widgets kannst du einzelne Widgets trotzdem abweichend einstellen."
                         : "Deine Signatur erlaubt dieser Installation keinen Zugriff auf den gemeinsamen Speicher. Stelle das Widget dann direkt ein: Widget lange drücken → „Widget bearbeiten“ → Quelle „Nur dieses Widget“ und dort Zielzeitpunkt, höchste Stelle und Design wählen. Tipp: In AltStore die App einmal aktualisieren („Refresh All“), damit AltStore die App Group einrichten kann.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if isSyncing, let groupUsed = SharedConfig.resolvedAppGroupID {
                Text("App Group: \(groupUsed)")
                    .font(.caption2.monospaced())
                    .foregroundStyle(.secondary.opacity(0.8))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }

            Text("App \(appVersion) · Widget-Code \(TimerVersion.tag)")
                .font(.caption2.monospaced())
                .foregroundStyle(.secondary.opacity(0.7))

            Button {
                WidgetCenter.shared.reloadAllTimelines()
                flashSaved()
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            } label: {
                Label("Widget jetzt aktualisieren", systemImage: "arrow.clockwise")
                    .font(.subheadline.weight(.bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(theme.primary.opacity(0.28)))
            }
            .buttonStyle(.plain)
        }
        .padding(18)
        .background(cardBackground)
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
                .foregroundStyle(active ? theme.primary : .secondary)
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
                            .background(Capsule().fill(theme.primary.opacity(0.25)))
                            .foregroundStyle(theme.primary)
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

            step(1, "Hier in der App Zielzeitpunkt, höchste Stelle, Design und Farbe einstellen.")
            step(2, "Home-Bildschirm lange drücken, bis die Symbole wackeln.")
            step(3, "Oben links auf „+“ tippen und nach „Widget-Werkstatt“ suchen.")
            step(4, "Timer-Widget in der gewünschten Größe hinzufügen – es übernimmt automatisch deine Einstellungen.")
            step(5, "Nur für ein einzelnes Widget etwas anderes? Widget lange drücken → „Widget bearbeiten“ → Quelle „Nur dieses Widget“.")
        }
        .padding(18)
        .background(cardBackground)
    }

    private func step(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(number)")
                .font(.system(size: 12, weight: .heavy, design: .rounded))
                .frame(width: 22, height: 22)
                .background(Circle().fill(theme.primary.opacity(0.28)))
            Text(text)
                .font(.footnote)
                .foregroundStyle(.primary.opacity(0.85))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var footer: some View {
        VStack(spacing: 6) {
            Text("Widget-Werkstatt · Version \(appVersion)")
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text("Animationen: ConfettiSwiftUI, Pow, SwiftUI-Shimmer & Lottie (Open Source)")
                .font(.caption2)
                .foregroundStyle(.secondary.opacity(0.7))
                .multilineTextAlignment(.center)
        }
        .padding(.top, 4)
    }

    // MARK: Logik

    private func persist(_ value: TimerSettings) {
        let shared = value.saveFromApp()
        isSyncing = shared
        WidgetCenter.shared.reloadAllTimelines()
        flashSaved()
    }

    /// Wie `persist`, aber ohne Hinweis – für den App-Start.
    private func resync() {
        isSyncing = settings.saveFromApp()
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func flashSaved() {
        withAnimation(.snappy(duration: 0.3)) { showSaved = true }
        hideSavedTask?.cancel()
        hideSavedTask = Task {
            try? await Task.sleep(nanoseconds: 1_800_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                withAnimation(.easeOut(duration: 0.3)) { showSaved = false }
            }
        }
    }

    private func checkCompletion(_ now: Date) {
        let reached = now >= settings.targetDate
        if reached && !didCelebrate {
            didCelebrate = true
            celebrate()
        } else if !reached && didCelebrate {
            didCelebrate = false
        }
    }

    private func celebrate() {
        guard settings.animationsEnabled else { return }
        confettiTrigger += 1
        celebrationID += 1
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.2.0"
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
    let theme: TimerTheme
    var animated: Bool = true

    var body: some View {
        GeometryReader { geo in
            let t = date.timeIntervalSinceReferenceDate
            let progress = animated ? 0.62 + 0.34 * sin(t * 2.4) : 0.8
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.white.opacity(0.10))
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [theme.primary, theme.secondary],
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
