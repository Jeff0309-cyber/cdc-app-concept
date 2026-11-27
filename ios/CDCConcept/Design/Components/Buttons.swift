import SwiftUI

// MARK: - Press feedback

/// Shrinks a pressed control to 95% over 0.2 s, unless Reduce Motion is on.
struct PressScale: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        PressScaleBody(configuration: configuration)
    }
}

private struct PressScaleBody: View {
    let configuration: ButtonStyleConfiguration
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? Motion.pressScale : 1)
            .opacity(configuration.isPressed && reduceMotion ? 0.7 : 1)
            .animation(.easeOut(duration: Motion.press), value: configuration.isPressed)
    }
}

// MARK: - Pill buttons
// One filled pill per screen. Everything else is outlined or a text link.

/// The screen's one main action: a filled pill in the action colour.
struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        PillLabel(configuration: configuration, kind: .filled)
    }
}

/// An outlined pill for secondary actions.
struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        PillLabel(configuration: configuration, kind: .outlined)
    }
}

/// A text link with a full-size touch target.
struct GhostButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        PillLabel(configuration: configuration, kind: .text)
    }
}

/// A compact pill for actions inside cards ("Notify me", "Reorder").
/// It looks 36 pt tall but still takes a 44 pt touch.
struct SmallButtonStyle: ButtonStyle {
    var filled = false

    func makeBody(configuration: Configuration) -> some View {
        SmallPillLabel(configuration: configuration, filled: filled)
    }
}

private struct PillLabel: View {
    enum Kind { case filled, outlined, text }

    let configuration: ButtonStyleConfiguration
    let kind: Kind
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        configuration.label
            .font(Theme.heading())
            .multilineTextAlignment(.center)
            .frame(maxWidth: kind == .text ? nil : .infinity, minHeight: Touch.minimum)
            .padding(.horizontal, kind == .text ? Space.s : Space.l)
            .foregroundStyle(kind == .filled ? Color.onAction : Color.brandPrimary)
            .background {
                switch kind {
                case .filled: Capsule().fill(Color.brandAction)
                case .outlined: Capsule().strokeBorder(Color.brandPrimary, lineWidth: 1.5)
                case .text: EmptyView()
                }
            }
            .contentShape(Capsule())
            .scaleEffect(configuration.isPressed && !reduceMotion ? Motion.pressScale : 1)
            .animation(.easeOut(duration: Motion.press), value: configuration.isPressed)
            .opacity(isEnabled ? 1 : 0.4)
    }
}

private struct SmallPillLabel: View {
    let configuration: ButtonStyleConfiguration
    let filled: Bool
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        configuration.label
            .font(.footnote.weight(.semibold))
            .lineLimit(1)
            .padding(.horizontal, 14)
            .frame(minHeight: 36)
            .foregroundStyle(filled ? Color.onAction : Color.brandPrimary)
            .background {
                if filled {
                    Capsule().fill(Color.brandAction)
                } else {
                    Capsule().strokeBorder(Color.brandPrimary.opacity(0.6), lineWidth: 1)
                }
            }
            .frame(minHeight: Touch.minimum)
            .contentShape(Rectangle())
            .scaleEffect(configuration.isPressed && !reduceMotion ? Motion.pressScale : 1)
            .animation(.easeOut(duration: Motion.press), value: configuration.isPressed)
            .opacity(isEnabled ? 1 : 0.4)
    }
}

/// `PillButton("Order again") { … }`: the plan's shorthand for a pill button.
struct PillButton: View {
    let title: LocalizedStringKey
    var systemImage: String?
    var filled = true
    let action: () -> Void

    init(_ title: LocalizedStringKey, systemImage: String? = nil, filled: Bool = true, action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.filled = filled
        self.action = action
    }

    var body: some View {
        if filled {
            Button(action: action) { label }.buttonStyle(PrimaryButtonStyle())
        } else {
            Button(action: action) { label }.buttonStyle(SecondaryButtonStyle())
        }
    }

    @ViewBuilder private var label: some View {
        if let systemImage {
            Label(title, systemImage: systemImage)
        } else {
            Text(title)
        }
    }
}

// MARK: - Round controls

/// The 32 pt circle used by quantity steppers, inside a 44 pt touch target.
struct CircleIcon: View {
    let systemName: String
    let filled: Bool
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(filled ? Color.onAction : Color.brandPrimary)
            .frame(width: 32, height: 32)
            .background(filled ? Color.brandAction : Color.surface, in: Circle())
            .overlay(Circle().strokeBorder(filled ? Color.clear : Color.hairline, lineWidth: 1.5))
            .frame(width: Touch.minimum, height: Touch.minimum)
            .contentShape(Circle())
            .opacity(isEnabled ? 1 : 0.35)
    }
}

/// "+" button that turns into a − 1 + stepper. Respects the branch's live stock.
struct QuantityControl: View {
    @Environment(AppModel.self) private var model
    let itemID: String

    var body: some View {
        let quantity = model.quantity(of: itemID)
        let item = model.item(itemID)
        if quantity == 0 {
            Button { model.add(itemID) } label: {
                CircleIcon(systemName: "plus", filled: true)
            }
            .buttonStyle(PressScale())
            .accessibilityLabel("Add \(item.name)")
        } else {
            HStack(spacing: 0) {
                Button { model.remove(itemID) } label: {
                    CircleIcon(systemName: "minus", filled: false)
                }
                .accessibilityLabel("Remove one \(item.name)")
                Text("\(quantity)")
                    .font(.headline)
                    .monospacedDigit()
                    .frame(minWidth: 16)
                Button { model.add(itemID) } label: {
                    CircleIcon(systemName: "plus", filled: true)
                }
                .disabled(item.stockLimit.map { quantity >= $0 } ?? false)
                .accessibilityLabel("Add one \(item.name)")
            }
            .buttonStyle(PressScale())
        }
    }
}

/// A 56 pt circle in the action colour, laid over the tab bar: always one tap from a new order.
struct FloatingOrderButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "takeoutbag.and.cup.and.straw.fill")
                .font(.title2)
                .foregroundStyle(Color.onAction)
                .frame(width: 56, height: 56)
                .background(Circle().fill(Color.brandAction))
                .shadow(color: Theme.shadowNear, radius: 1, y: 1)
                .shadow(color: Theme.shadowFar, radius: 10, y: 5)
        }
        .buttonStyle(PressScale())
        .accessibilityLabel("Start an order")
    }
}
