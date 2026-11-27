import SwiftUI

// MARK: - Text

/// A small label above a card's title, e.g. "YOUR USUAL".
struct Eyebrow: View {
    let text: String
    var color: Color = .textSecondary

    init(_ text: String, color: Color = .textSecondary) {
        self.text = text
        self.color = color
    }

    var body: some View {
        Text(text.uppercased())
            .font(.caption2.weight(.semibold))
            .kerning(0.6)
            .foregroundStyle(color)
    }
}

/// The one section heading style: Title 3 semibold with an optional text-link action.
struct SectionHeader: View {
    let title: String
    var actionTitle: String?
    var action: (() -> Void)?

    init(_ title: String, actionTitle: String? = nil, action: (() -> Void)? = nil) {
        self.title = title
        self.actionTitle = actionTitle
        self.action = action
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(Theme.title(.title3))
                .tracking(Theme.tightTracking)
                .foregroundStyle(Color.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: Space.s)
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.brandPrimary)
                    .frame(minHeight: Touch.minimum)
            }
        }
        .padding(.top, Space.s)
    }
}

/// Kept for older call sites: a quieter, smaller section label.
struct SectionLabel: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        SectionHeader(text)
    }
}

/// An icon and one line of status text.
struct NoteRow: View {
    let systemImage: String
    let text: String
    var tint: Color = .success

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

// MARK: - Pills

/// Status colours only mean status: order type, stock, waits.
enum PillTone {
    case neutral, warn, ok, quiet, error, dineIn, takeaway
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
        .font(.caption2.weight(.semibold))
        .lineLimit(1)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .foregroundStyle(foreground)
        .background(background, in: Capsule())
    }

    private var foreground: Color {
        switch tone {
        case .neutral: .brandPrimary
        case .warn: .warning
        case .ok: .success
        case .quiet: .textSecondary
        case .error: .error
        case .dineIn, .takeaway: .onStatus
        }
    }

    private var background: Color {
        switch tone {
        case .neutral: .brandSoft
        case .warn: .warningSoft
        case .ok: .successSoft
        case .quiet: .placeholder
        case .error: .errorSoft
        case .dineIn: .dineIn
        case .takeaway: .takeaway
        }
    }
}

/// What a dish costs in Club 100 points. The rewards colour appears only on Club 100 things.
struct PointsCostPill: View {
    let points: Int

    var body: some View {
        Label("\(points) pts", systemImage: "star.fill")
            .font(.caption.weight(.semibold))
            .labelStyle(.titleAndIcon)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .foregroundStyle(Color.rewards)
            .background(Color.rewardsSoft, in: Capsule())
            .accessibilityLabel("Or \(points) Club 100 points")
    }
}

// MARK: - Chips

/// A filter or choice chip. Selected chips use the soft brand colour.
/// Looks 34 pt tall, takes a 44 pt touch.
struct Chip: View {
    let title: String
    var systemImage: String?
    let isOn: Bool
    let action: () -> Void

    init(title: String, systemImage: String? = nil, isOn: Bool, action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.isOn = isOn
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let systemImage {
                    Image(systemName: systemImage).imageScale(.small)
                }
                Text(title)
            }
            .font(.footnote.weight(.semibold))
            .lineLimit(1)
            .padding(.horizontal, 14)
            .frame(minHeight: 34)
            .foregroundStyle(isOn ? Color.brandPrimary : Color.textPrimary)
            .background(isOn ? Color.brandSoft : Color.surface, in: Capsule())
            .overlay(Capsule().strokeBorder(isOn ? Color.brandPrimary : Color.hairline, lineWidth: isOn ? 1.5 : 1))
            .frame(minHeight: Touch.minimum)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScale())
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
