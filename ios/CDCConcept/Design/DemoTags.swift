import SwiftUI

/// Pitch markers: a small numbered dot on each fix and each AI solution, e.g. "r5" or "S1".
/// Tap a dot for the one-line explanation. Red dots mark fixes for App Store complaints (r1 to r16),
/// green dots mark the deck's three AI solutions (S1 to S3). They're part of the demo, not the brand,
/// and the "Show fixes" switch in the pitch menu hides them all.
enum DemoTagKind {
    case fix, solution

    var color: Color { self == .fix ? .pitchFix : .pitchSolution }
    var title: String { self == .fix ? "Review fix" : "AI solution" }
}

struct PitchDotModifier: ViewModifier {
    @Environment(AppModel.self) private var model
    let code: String
    let explanation: String
    let kind: DemoTagKind
    let active: Bool
    @State private var showing = false

    func body(content: Content) -> some View {
        content.overlay(alignment: .topTrailing) {
            if model.showFixTags && active {
                Button { showing = true } label: {
                    Text(code)
                        .font(.caption2.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(Color.onPitch)
                        .padding(.horizontal, 6)
                        .frame(minWidth: 24, minHeight: 20)
                        .background(kind.color, in: Capsule())
                        .overlay(Capsule().strokeBorder(Color.surface, lineWidth: 1.5))
                        .frame(minWidth: Touch.minimum, minHeight: Touch.minimum)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .offset(x: 12, y: -14)
                .popover(isPresented: $showing, attachmentAnchor: .point(.center)) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(kind.title) \(code)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(kind.color)
                        Text(explanation)
                            .font(.subheadline)
                            .foregroundStyle(Color.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(Space.m)
                    .frame(width: 260, alignment: .leading)
                    .presentationCompactAdaptation(.popover)
                }
                .accessibilityLabel("\(kind.title) \(code)")
                .accessibilityHint(explanation)
            }
        }
    }
}

extension View {
    /// A red pitch dot for a review fix. Write the text as "r5 · What the fix does".
    func fixTag(_ text: String, active: Bool = true) -> some View {
        let (code, explanation) = Self.split(text)
        return modifier(PitchDotModifier(code: code, explanation: explanation, kind: .fix, active: active))
    }

    /// A green pitch dot for an AI solution. Write the text as "S1 · What it does".
    func solutionTag(_ text: String, active: Bool = true) -> some View {
        let (code, explanation) = Self.split(text)
        return modifier(PitchDotModifier(code: code, explanation: explanation, kind: .solution, active: active))
    }

    private static func split(_ text: String) -> (String, String) {
        guard let range = text.range(of: " · ") else { return ("•", text) }
        return (String(text[..<range.lowerBound]), String(text[range.upperBound...]))
    }
}
