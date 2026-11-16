import SwiftUI

/// Red tags mark fixes for App Store complaints; green tags mark the deck's three AI solutions.
/// They're for the pitch, and can be switched off in Me → Pitch demo for clean screenshots.
enum DemoTagKind {
    case fix, solution

    var color: Color { self == .fix ? Theme.red : Theme.green }
}

struct DemoTagModifier: ViewModifier {
    @Environment(AppModel.self) private var model
    let text: String
    let kind: DemoTagKind
    let radius: CGFloat
    let active: Bool

    func body(content: Content) -> some View {
        let visible = model.showFixTags && active
        content
            .overlay {
                if visible {
                    RoundedRectangle(cornerRadius: radius + 3, style: .continuous)
                        .strokeBorder(kind.color.opacity(0.6), style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
                        .padding(-4)
                        .allowsHitTesting(false)
                }
            }
            .overlay(alignment: .topTrailing) {
                if visible {
                    Text(text)
                        .font(.system(size: 9.5, weight: .heavy))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(kind.color, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .offset(x: -10, y: -12)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
    }
}

extension View {
    func fixTag(_ text: String, radius: CGFloat = Theme.radius, active: Bool = true) -> some View {
        modifier(DemoTagModifier(text: text, kind: .fix, radius: radius, active: active))
    }

    func solutionTag(_ text: String, radius: CGFloat = Theme.radius, active: Bool = true) -> some View {
        modifier(DemoTagModifier(text: text, kind: .solution, radius: radius, active: active))
    }
}
