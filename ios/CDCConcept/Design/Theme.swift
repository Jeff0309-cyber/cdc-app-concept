import SwiftUI

/// The design system's rules in one place.
///
/// Colours come from `design/tokens.json` through the Asset Catalog, so every screen uses role
/// names such as `.brandPrimary`, `.canvas` or `.rewards`, each with a light and a dark value.
/// This is the only file allowed to use a raw colour; `DesignSystemTests` fails if another file does.
enum Theme {
    // MARK: Type
    // iOS text styles, so Easy Mode and Dynamic Type keep working. Weight and colour, not size
    // alone, separate heading levels.

    /// Section and screen headings: Title 2 semibold.
    static func title(_ style: Font.TextStyle = .title2) -> Font {
        .system(style, weight: .semibold)
    }

    /// Card titles: Headline semibold.
    static func heading(_ style: Font.TextStyle = .headline) -> Font {
        .system(style, weight: .semibold)
    }

    /// Newstalgia drops only: the one place for a retro serif.
    static func retro(_ style: Font.TextStyle = .title) -> Font {
        .system(style, design: .serif, weight: .bold)
    }

    /// Slightly tight letter spacing for headings.
    static let tightTracking: CGFloat = -0.3

    // MARK: Depth

    /// Cards use two soft shadows instead of one heavy one.
    static let shadowNear = Color.black.opacity(0.10)
    static let shadowFar = Color.black.opacity(0.06)

    /// A dish's tile colour, standing in for a food photo until real photography is shot.
    static func dishColor(_ hex: UInt32) -> Color {
        Color(hex: hex)
    }
}

extension Color {
    fileprivate init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: 1)
    }
}

enum Money {
    /// "$57" for whole dollars, "$9.9" otherwise.
    static func format(_ value: Double) -> String {
        value.rounded() == value ? "$\(Int(value))" : String(format: "$%.1f", value)
    }
}

func roundToTenth(_ value: Double) -> Double {
    (value * 10).rounded() / 10
}
