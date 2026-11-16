import SwiftUI

/// Design tokens. The yellow and brown follow the current app, so the concept feels familiar.
enum Theme {
    static let yellow = Color(hex: 0xF7B500)
    static let yellowSoft = Color(hex: 0xFFD34D)
    static let brown = Color(hex: 0x4A2511)
    static let brownSoft = Color(hex: 0x7A3E12)
    static let cream = Color(hex: 0xFFF8E7)
    static let paper = Color(hex: 0xF4E3C1)
    static let ink = Color(hex: 0x1F1A17)
    static let mute = Color(hex: 0x7A6F66)
    static let line = Color(hex: 0xEFE6D6)
    static let idle = Color(hex: 0xD8CFC2)
    static let green = Color(hex: 0x1E8E5A)
    static let greenSoft = Color(hex: 0xE3F3EA)
    static let red = Color(hex: 0xC8372D)
    static let orange = Color(hex: 0xE8731A)
    static let warn = Color(hex: 0xB2510C)
    static let warnSoft = Color(hex: 0xFDECD9)

    static let radius: CGFloat = 18
    static let gutter: CGFloat = 16

    static func title(_ style: Font.TextStyle = .title2) -> Font {
        .system(style, design: .rounded, weight: .heavy)
    }

    static func heading(_ style: Font.TextStyle = .headline) -> Font {
        .system(style, design: .rounded, weight: .bold)
    }
}

extension Color {
    init(hex: UInt32) {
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
