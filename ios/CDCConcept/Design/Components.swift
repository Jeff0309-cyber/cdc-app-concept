import SwiftUI

// MARK: - Layout helpers

extension View {
    /// The white rounded card used across the app.
    func card(padding: CGFloat = 14) -> some View {
        frame(maxWidth: .infinity, alignment: .leading)
            .padding(padding)
            .background(.white, in: RoundedRectangle(cornerRadius: Theme.radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).strokeBorder(Theme.line))
    }

    /// Cream page background behind scrolling content.
    func screenBackground() -> some View {
        background(Theme.cream.ignoresSafeArea())
    }
}

// MARK: - Text

struct Eyebrow: View {
    let text: String
    var color: Color = Theme.brownSoft

    init(_ text: String, color: Color = Theme.brownSoft) {
        self.text = text
        self.color = color
    }

    var body: some View {
        Text(text)
            .font(.system(.caption2, design: .rounded, weight: .heavy))
            .kerning(0.8)
            .foregroundStyle(color)
    }
}

struct SectionLabel: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text.uppercased())
            .font(.system(.caption, design: .rounded, weight: .heavy))
            .kerning(0.6)
            .foregroundStyle(Theme.mute)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 10)
            .padding(.horizontal, 2)
    }
}

struct NoteRow: View {
    let systemImage: String
    let text: String
    var tint: Color = Theme.green

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: systemImage)
            Text(text)
        }
        .font(.caption)
        .foregroundStyle(tint)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

enum PillTone {
    case neutral, warn, ok, gray, dineIn, takeaway
}

struct Pill: View {
    let text: String
    var systemImage: String? = nil
    var tone: PillTone = .neutral

    var body: some View {
        HStack(spacing: 3) {
            if let systemImage {
                Image(systemName: systemImage).imageScale(.small)
            }
            Text(text)
        }
        .font(.system(.caption2, design: .rounded, weight: .bold))
        .lineLimit(1)
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .foregroundStyle(foreground)
        .background(background, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
    }

    private var foreground: Color {
        switch tone {
        case .neutral: Theme.brownSoft
        case .warn: Theme.warn
        case .ok: Theme.green
        case .gray: Color(hex: 0x666666)
        case .dineIn, .takeaway: .white
        }
    }

    private var background: Color {
        switch tone {
        case .neutral: Theme.cream
        case .warn: Theme.warnSoft
        case .ok: Theme.greenSoft
        case .gray: Color(hex: 0xEEEEEE)
        case .dineIn: Theme.brown
        case .takeaway: Theme.orange
        }
    }
}

// MARK: - Food tile

/// A coloured tile with the dish's key character, standing in for food photos.
struct ItemTile: View {
    let item: MenuItem
    var size: CGFloat = 56
    var stretches = false

    var body: some View {
        RoundedRectangle(cornerRadius: min(size * 0.25, 16), style: .continuous)
            .fill(item.color)
            .overlay {
                Text(item.glyph)
                    .font(.system(size: size * 0.42, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
            }
            .frame(width: stretches ? nil : size, height: size)
            .frame(maxWidth: stretches ? .infinity : nil)
            .saturation(item.isSoldOut ? 0 : 1)
            .opacity(item.isSoldOut ? 0.5 : 1)
            .accessibilityHidden(true)
    }
}

// MARK: - Controls

struct CircleIcon: View {
    let systemName: String
    let filled: Bool
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(Theme.brown)
            .frame(width: 32, height: 32)
            .background(filled ? Theme.yellow : .white, in: Circle())
            .overlay(Circle().strokeBorder(Theme.yellow, lineWidth: 1.5))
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
            .buttonStyle(.plain)
            .accessibilityLabel("Add \(item.name)")
        } else {
            HStack(spacing: 8) {
                Button { model.remove(itemID) } label: {
                    CircleIcon(systemName: "minus", filled: false)
                }
                .accessibilityLabel("Remove one \(item.name)")
                Text("\(quantity)")
                    .font(.headline)
                    .monospacedDigit()
                    .frame(minWidth: 14)
                Button { model.add(itemID) } label: {
                    CircleIcon(systemName: "plus", filled: true)
                }
                .disabled(item.stockLimit.map { quantity >= $0 } ?? false)
                .accessibilityLabel("Add one \(item.name)")
            }
            .buttonStyle(.plain)
        }
    }
}

struct Chip: View {
    let title: String
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .lineLimit(1)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .foregroundStyle(isOn ? .white : Theme.ink)
                .background(isOn ? Theme.brown : .white, in: Capsule())
                .overlay(Capsule().strokeBorder(isOn ? Theme.brown : Theme.line))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

// MARK: - Dining mode

/// Two big buttons with no default. Fixes "dine-in orders treated as takeaway".
struct ModeChooser: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        HStack(spacing: 10) {
            ForEach(DiningMode.allCases, id: \.self) { mode in
                ModeButton(mode: mode, isOn: model.mode == mode) { model.choose(mode) }
            }
        }
    }
}

private struct ModeButton: View {
    let mode: DiningMode
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: mode.symbol).font(.title2)
                Text(mode.title).font(Theme.heading())
                Text(mode.chinese).font(.caption).opacity(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .foregroundStyle(isOn ? .white : Theme.ink)
            .background(isOn ? mode.color : Theme.cream, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(isOn ? mode.color : Theme.line, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(mode.title), \(mode.chinese)")
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// Colour-coded banner that stays on every ordering step.
struct ModeBanner: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let mode = model.mode {
            HStack(spacing: 8) {
                Image(systemName: mode.symbol)
                Text("\(mode.title) \(mode == .dineIn ? "堂食" : "外賣")").fontWeight(.bold)
                Text("· \(model.branch.zh)").lineLimit(1)
                Spacer(minLength: 4)
                Button("Change") { model.showModeSheet = true }
                    .font(.footnote.weight(.bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(.white.opacity(0.22), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .buttonStyle(.plain)
            }
            .font(.subheadline)
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(mode.color, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .fixTag("FIX · Mode banner stays on every step", radius: 12)
        }
    }
}

// MARK: - Bars and toasts

struct CartBar: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Button { model.push(.checkout) } label: {
            HStack(spacing: 10) {
                Text("\(model.cartCount)")
                    .font(.subheadline.weight(.heavy))
                    .foregroundStyle(Theme.brown)
                    .frame(width: 28, height: 28)
                    .background(Theme.yellow, in: Circle())
                Text("View order").font(Theme.heading())
                Spacer()
                Text(Money.format(model.subtotal)).font(Theme.heading())
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(Theme.brown, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, Theme.gutter)
        .padding(.top, 4)
        .padding(.bottom, 8)
    }
}

struct ToastView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let message = model.toast {
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(Theme.ink.opacity(0.94), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .padding(.horizontal, Theme.gutter)
                .padding(.bottom, 70)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .allowsHitTesting(false)
        }
    }
}

// MARK: - Button styles

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        StyledButtonLabel(configuration: configuration, kind: .primary)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        StyledButtonLabel(configuration: configuration, kind: .secondary)
    }
}

struct GhostButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        StyledButtonLabel(configuration: configuration, kind: .ghost)
    }
}

private struct StyledButtonLabel: View {
    enum Kind { case primary, secondary, ghost }

    let configuration: ButtonStyleConfiguration
    let kind: Kind
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        configuration.label
            .font(Theme.heading())
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .padding(.horizontal, 12)
            .foregroundStyle(kind == .ghost ? Theme.brownSoft : Theme.brown)
            .background(fill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(kind == .secondary ? Theme.line : .clear, lineWidth: 1.5))
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.45)
            .contentShape(Rectangle())
    }

    private var fill: Color {
        switch kind {
        case .primary: Theme.yellow
        case .secondary: .white
        case .ghost: .clear
        }
    }
}

/// Small capsule button, for "Notify me", "Reorder" and inbox actions.
struct SmallButtonStyle: ButtonStyle {
    var filled = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.footnote, design: .rounded, weight: .bold))
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .foregroundStyle(Theme.brown)
            .background(filled ? Theme.yellow : Theme.cream, in: Capsule())
            .overlay(Capsule().strokeBorder(filled ? Color.clear : Theme.line))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}
