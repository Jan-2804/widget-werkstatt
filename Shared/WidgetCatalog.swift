import Foundation

/// Ein Eintrag in der Widget-Galerie der App.
/// Neue Widgets werden hier registriert und in `WidgetWerkstattWidgetBundle` verdrahtet.
struct WidgetDescriptor: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let systemImage: String
    let isActive: Bool
}

enum WidgetCatalog {
    static let all: [WidgetDescriptor] = [
        WidgetDescriptor(
            id: "timer",
            title: "Timer",
            subtitle: "Countdown mit Jahren, Monaten, Wochen, Tagen oder Stunden – in drei Designs (Klassisch, Weihnachtsbaum, Winterzauber) mit Schnee, funkelnden Lichtern und live tickenden Zahlen.",
            systemImage: "timer",
            isActive: true
        ),
        WidgetDescriptor(
            id: "next",
            title: "Nächstes Widget",
            subtitle: "Sag Sky, welches Widget du als Nächstes willst – es kommt hier einfach dazu.",
            systemImage: "plus.circle.dashed",
            isActive: false
        )
    ]
}
