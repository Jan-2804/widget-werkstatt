import SwiftUI

// MARK: - Zufall mit festem Startwert (damit Schnee & Sterne nicht springen)

/// Deterministischer „Zufall“ – gleicher Index ergibt immer denselben Wert (0…1).
func artRandom(_ index: Int, _ salt: Int) -> Double {
    let value = sin(Double(index) * 12.9898 + Double(salt) * 78.233) * 43758.5453
    return value - floor(value)
}

private func fraction(_ value: Double) -> Double {
    value - floor(value)
}

// MARK: - Hintergrund je Design

/// Der Hintergrund eines Timer-Widgets (bzw. der Vorschau in der App).
/// `phase` ist die Zeit in Sekunden – daraus werden alle Bewegungen berechnet,
/// damit dieselbe Ansicht im Widget (über Timeline-Einträge) und in der App
/// (mit 30 Bildern pro Sekunde) animiert aussieht.
struct TimerBackdrop: View {
    let design: TimerDesign
    let theme: TimerTheme
    let phase: Double

    var body: some View {
        ZStack {
            switch design {
            case .classic:
                theme.widgetGradient

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [theme.primary.opacity(0.62), theme.primary.opacity(0.0)],
                            center: .center,
                            startRadius: 2,
                            endRadius: 150
                        )
                    )
                    .frame(width: 300, height: 300)
                    .offset(
                        x: 90 + 16 * sin(phase * 0.6),
                        y: -110 + 14 * cos(phase * 0.45)
                    )

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [theme.secondary.opacity(0.42), theme.secondary.opacity(0.0)],
                            center: .center,
                            startRadius: 2,
                            endRadius: 130
                        )
                    )
                    .frame(width: 260, height: 260)
                    .offset(
                        x: -100 + 18 * cos(phase * 0.5),
                        y: 130 + 12 * sin(phase * 0.4)
                    )

            case .christmasTree:
                LinearGradient(
                    colors: [
                        Color(red: 0.03, green: 0.13, blue: 0.17),
                        Color(red: 0.02, green: 0.06, blue: 0.15)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                // Warmes Licht hinter dem Baum
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color(red: 1.0, green: 0.72, blue: 0.32).opacity(0.28), .clear],
                            center: .center,
                            startRadius: 2,
                            endRadius: 150
                        )
                    )
                    .frame(width: 320, height: 320)
                    .offset(x: 0, y: 120)

                StarFieldView(phase: phase)
                SnowfallView(phase: phase, count: 26)

            case .winter:
                LinearGradient(
                    colors: [
                        Color(red: 0.06, green: 0.20, blue: 0.38),
                        Color(red: 0.02, green: 0.06, blue: 0.16)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color(red: 0.55, green: 0.85, blue: 1.0).opacity(0.30), .clear],
                            center: .center,
                            startRadius: 2,
                            endRadius: 160
                        )
                    )
                    .frame(width: 340, height: 340)
                    .offset(x: -40, y: -60)

                Image(systemName: "snowflake")
                    .font(.system(size: 150, weight: .ultraLight))
                    .foregroundStyle(.white.opacity(0.14))
                    .rotationEffect(.degrees((phase * 9).truncatingRemainder(dividingBy: 360)))
                    .offset(x: 30, y: 10)

                SnowfallView(phase: phase, count: 30)
            }
        }
    }
}

// MARK: - Schneefall

/// Fallender Schnee: Position und Tempo hängen nur von der Zeit ab.
struct SnowfallView: View {
    let phase: Double
    var count: Int = 24

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(0..<count, id: \.self) { index in
                    let size = 1.4 + 2.8 * artRandom(index, 4)
                    let baseX = artRandom(index, 1)
                    let baseY = artRandom(index, 2)
                    let speed = 0.025 + 0.045 * artRandom(index, 3)
                    let drift = sin(phase * 1.4 + Double(index)) * 4
                    let y = fraction(baseY + phase * speed) * geo.size.height
                    let x = (baseX * geo.size.width + drift).truncatingRemainder(dividingBy: max(1, geo.size.width))

                    Circle()
                        .fill(.white.opacity(0.35 + 0.5 * artRandom(index, 5)))
                        .frame(width: size, height: size)
                        .position(x: x < 0 ? x + geo.size.width : x, y: y)
                }
            }
        }
        .clipped()
        .allowsHitTesting(false)
    }
}

// MARK: - Sterne (Weihnachtsbaum-Design)

struct StarFieldView: View {
    let phase: Double
    var count: Int = 14

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(0..<count, id: \.self) { index in
                    let x = artRandom(index, 11) * geo.size.width
                    let y = artRandom(index, 12) * geo.size.height * 0.62
                    let size = 1.0 + 1.8 * artRandom(index, 13)
                    let twinkle = 0.35 + 0.55 * (0.5 + 0.5 * sin(phase * 2.0 + Double(index) * 1.7))

                    Circle()
                        .fill(Color(red: 1.0, green: 0.93, blue: 0.7).opacity(twinkle))
                        .frame(width: size, height: size)
                        .position(x: x, y: y)
                }
            }
        }
        .clipped()
        .allowsHitTesting(false)
    }
}

// MARK: - Weihnachtsbaum

/// Umriss eines geschmückten Nadelbaums mit drei Etagen.
struct TreeShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width
        let h = rect.height

        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * w, y: rect.minY + y * h)
        }

        path.move(to: point(0.50, 0.00))
        path.addLine(to: point(0.67, 0.27))
        path.addLine(to: point(0.57, 0.27))
        path.addLine(to: point(0.80, 0.55))
        path.addLine(to: point(0.66, 0.55))
        path.addLine(to: point(0.94, 0.86))
        path.addLine(to: point(0.06, 0.86))
        path.addLine(to: point(0.34, 0.55))
        path.addLine(to: point(0.20, 0.55))
        path.addLine(to: point(0.43, 0.27))
        path.addLine(to: point(0.33, 0.27))
        path.closeSubpath()
        return path
    }
}

/// Geschmückter Weihnachtsbaum mit funkelndem Stern und Lichtern, die mit
/// jedem Zählschritt mehr angehen (`progress` 0…1).
struct ChristmasTreeView: View {
    let phase: Double
    let progress: Double

    /// Positionen der Kugeln im Baum (x, y jeweils 0…1 innerhalb des Baums).
    private static let ornamentSpots: [(Double, Double)] = [
        (0.50, 0.20), (0.43, 0.30), (0.58, 0.31), (0.50, 0.41),
        (0.37, 0.45), (0.63, 0.47), (0.45, 0.56), (0.56, 0.59),
        (0.31, 0.64), (0.69, 0.66), (0.50, 0.70), (0.39, 0.78),
        (0.62, 0.79), (0.50, 0.33), (0.70, 0.38), (0.30, 0.38)
    ]

    private static let ornamentColors: [Color] = [
        Color(red: 1.00, green: 0.36, blue: 0.36),
        Color(red: 1.00, green: 0.82, blue: 0.35),
        Color(red: 0.36, green: 0.86, blue: 1.00),
        Color(red: 1.00, green: 0.56, blue: 0.82),
        Color(red: 0.65, green: 1.00, blue: 0.62),
        Color(red: 1.00, green: 0.95, blue: 0.85)
    ]

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let treeHeight = h * 0.90
            let litCount = max(1, Int((Double(Self.ornamentSpots.count) * min(max(progress, 0.08), 1)).rounded()))
            let starPulse = 0.88 + 0.12 * sin(phase * 3.2)

            ZStack {
                // Stamm
                RoundedRectangle(cornerRadius: max(1, w * 0.03), style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.46, green: 0.27, blue: 0.14),
                                Color(red: 0.28, green: 0.15, blue: 0.07)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: w * 0.14, height: h * 0.16)
                    .position(x: w * 0.50, y: h * 0.93)

                // Baum
                TreeShape()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.20, green: 0.70, blue: 0.42),
                                Color(red: 0.05, green: 0.38, blue: 0.23)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        TreeShape()
                            .stroke(.white.opacity(0.16), lineWidth: max(0.6, w * 0.012))
                    )
                    .frame(width: w, height: treeHeight)
                    .position(x: w * 0.50, y: treeHeight * 0.50)

                // Kugeln
                ForEach(Array(Self.ornamentSpots.enumerated()), id: \.offset) { index, spot in
                    let color = Self.ornamentColors[index % Self.ornamentColors.count]
                    let diameter = max(3.0, w * 0.085)
                    let isLit = index < litCount
                    let twinkle = 0.55 + 0.45 * sin(phase * 2.6 + Double(index) * 1.9)

                    Circle()
                        .fill(color)
                        .frame(width: diameter, height: diameter)
                        .overlay(
                            Circle()
                                .fill(.white.opacity(isLit ? 0.55 : 0.15))
                                .frame(width: diameter * 0.32, height: diameter * 0.32)
                                .offset(x: -diameter * 0.18, y: -diameter * 0.18)
                        )
                        .opacity(isLit ? (0.62 + 0.38 * twinkle) : 0.22)
                        .shadow(color: isLit ? color.opacity(0.85 * twinkle) : .clear, radius: diameter * 0.55)
                        .position(x: spot.0 * w, y: spot.1 * treeHeight)
                }

                // Stern
                Image(systemName: "star.fill")
                    .font(.system(size: max(7.0, w * 0.20)))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [
                                Color(red: 1.00, green: 0.95, blue: 0.55),
                                Color(red: 1.00, green: 0.72, blue: 0.18)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .scaleEffect(starPulse)
                    .shadow(color: Color(red: 1.0, green: 0.85, blue: 0.35).opacity(0.85), radius: max(2.0, w * 0.05))
                    .position(x: w * 0.50, y: max(w * 0.10, h * 0.04))
            }
        }
        .aspectRatio(0.78, contentMode: .fit)
        .allowsHitTesting(false)
    }
}

// MARK: - Kleines Stern-Icon für Listen

struct TreeBadgeIcon: View {
    var body: some View {
        Image(systemName: "tree.fill")
            .font(.system(size: 18, weight: .bold))
            .foregroundStyle(Color(red: 0.35, green: 0.85, blue: 0.55))
    }
}
