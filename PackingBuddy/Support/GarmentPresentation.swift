import SwiftUI
import PackingBuddyCore

// UI-only presentation helpers for garments (kept out of PackingBuddyCore, which
// stays free of SwiftUI).

extension GarmentColor {
    /// An approximate on-screen swatch for the garment color.
    var swatch: Color {
        switch self {
        case .black: return .black
        case .white: return Color(white: 0.92)
        case .gray: return Color(white: 0.55)
        case .navy: return Color(red: 0.10, green: 0.16, blue: 0.36)
        case .blue: return .blue
        case .lightBlue: return Color(red: 0.53, green: 0.81, blue: 0.92)
        case .red: return .red
        case .burgundy: return Color(red: 0.5, green: 0.0, blue: 0.13)
        case .green: return .green
        case .olive: return Color(red: 0.5, green: 0.5, blue: 0.0)
        case .yellow: return .yellow
        case .orange: return .orange
        case .brown: return .brown
        case .tan: return Color(red: 0.82, green: 0.71, blue: 0.55)
        case .purple: return .purple
        case .pink: return .pink
        }
    }
}

extension GarmentModel {
    /// Human-readable label, e.g. "Navy Pants" or a custom garment's own name.
    var displayName: String {
        if type == .custom {
            return customName.isEmpty ? "Custom" : customName
        }
        return "\(color.rawValue) \(type.rawValue)"
    }

    /// Short laundry summary for the suitcase list. Pluralized manually because
    /// this is a runtime `String` (SwiftUI only auto-inflects string literals).
    var wearDescription: String {
        if noWashRequired { return "No washing needed" }
        guard let limit = wearDaysBeforeDirty else { return "" }
        return "Wash after \(limit) \(limit == 1 ? "wear" : "wears")"
    }
}

extension GarmentStatus {
    var label: String {
        switch self {
        case .clean: return "Clean"
        case .dirty: return "Dirty"
        case .noWash: return "No wash"
        }
    }

    var tint: Color {
        switch self {
        case .clean: return .green
        case .dirty: return .orange
        case .noWash: return .secondary
        }
    }
}
