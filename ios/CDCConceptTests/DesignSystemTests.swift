import Foundation
import Testing
import UIKit
@testable import CDCConcept

/// The design system's rules, checked on every test run.
struct DesignSystemTests {
    private func components(of name: String, style: UIUserInterfaceStyle) throws -> (r: CGFloat, g: CGFloat, b: CGFloat) {
        let colour = try #require(UIColor(named: name, in: .main, compatibleWith: nil), "Missing colour set \(name)")
        let resolved = colour.resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        #expect(resolved.getRed(&r, green: &g, blue: &b, alpha: &a))
        return (r, g, b)
    }

    private func luminance(_ c: (r: CGFloat, g: CGFloat, b: CGFloat)) -> Double {
        func channel(_ value: CGFloat) -> Double {
            let v = Double(value)
            return v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b)
    }

    @Test("Every colour token is in the Asset Catalog, with a light and a dark value")
    func everyTokenExists() throws {
        for token in ColorToken.allCases {
            _ = try components(of: token.rawValue, style: .light)
            _ = try components(of: token.rawValue, style: .dark)
        }
    }

    @Test("Every text colour reaches 4.5:1 on its background, in light and dark mode")
    func textContrast() throws {
        for style in [UIUserInterfaceStyle.light, .dark] {
            for pair in ColorToken.contrastPairs {
                let text = luminance(try components(of: pair.text.rawValue, style: style))
                let background = luminance(try components(of: pair.background.rawValue, style: style))
                let ratio = (max(text, background) + 0.05) / (min(text, background) + 0.05)
                #expect(ratio >= 4.5, "\(pair.text) on \(pair.background) is \(String(format: "%.2f", ratio)):1 in \(style == .dark ? "dark" : "light") mode")
            }
        }
    }

    @Test("Screens use colour tokens only: no raw colours outside Theme.swift")
    func noRawColours() throws {
        let sources = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("CDCConcept")
        let names = "white|black|red|orange|yellow|green|blue|gray|grey|purple|pink|brown|cyan|mint|teal|indigo"
        let rules = [
            #"Color\s*\(\s*(red|hex|white|hue|uiColor|\.sRGB)"#,
            #"UIColor\s*\("#,
            #"Color\.(\#(names)|primary|secondary)\b"#,
            #"[(,?:]\s*\.(\#(names)|primary|secondary)\b"#,
        ].map { try! NSRegularExpression(pattern: $0) }

        let files = try #require(FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil))
            .compactMap { $0 as? URL }
            .filter { $0.pathExtension == "swift" && $0.lastPathComponent != "Theme.swift" }
        #expect(files.count > 20, "Couldn't find the app's source files at \(sources.path)")

        var offenders: [String] = []
        for file in files {
            let lines = try String(contentsOf: file, encoding: .utf8).components(separatedBy: .newlines)
            for (number, line) in lines.enumerated() where !line.trimmingCharacters(in: .whitespaces).hasPrefix("//") {
                let range = NSRange(line.startIndex..., in: line)
                for rule in rules {
                    guard let match = rule.firstMatch(in: line, range: range), let found = Range(match.range, in: line) else { continue }
                    if line[..<found.lowerBound].hasSuffix("weight") || line.contains("weight: .black") { continue }  // a font weight, not a colour
                    offenders.append("\(file.lastPathComponent):\(number + 1): \(line.trimmingCharacters(in: .whitespaces))")
                }
            }
        }
        #expect(offenders.isEmpty, "Raw colours outside Theme.swift:\n\(offenders.joined(separator: "\n"))")
    }

    @Test("Spacing, corners and touch targets follow the plan")
    func sizes() {
        #expect(Space.m == 16)
        #expect(Radius.card == 12)
        #expect(Radius.input == 8)
        #expect(Touch.minimum >= 44)
        #expect(Motion.pressScale == 0.95)
        #expect(Motion.press == 0.2)
    }
}
