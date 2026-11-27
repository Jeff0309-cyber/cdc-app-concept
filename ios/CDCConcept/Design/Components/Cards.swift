import SwiftUI

// MARK: - Surfaces

extension View {
    /// The one card style: white surface, 12 pt corners, 16 pt padding, two soft shadows, no outline.
    func brandCard(padding: CGFloat = Space.m) -> some View {
        frame(maxWidth: .infinity, alignment: .leading)
            .padding(padding)
            .background(Color.surface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .shadow(color: Theme.shadowNear, radius: 0.5, y: 0.5)
            .shadow(color: Theme.shadowFar, radius: 8, y: 3)
    }

    /// Pitch tools (the engine and fix map) use plain grey cards, so judges can tell them from the product.
    func pitchCard(padding: CGFloat = Space.m) -> some View {
        frame(maxWidth: .infinity, alignment: .leading)
            .padding(padding)
            .background(Color.pitchSurface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }

    /// The warm page background behind every screen.
    func screenBackground() -> some View {
        background(Color.canvas.ignoresSafeArea())
            .scrollContentBackground(.hidden)
    }
}

/// A grey block the same shape as the content it stands in for, shown while live data loads.
struct PlaceholderBlock: View {
    var height: CGFloat = 16
    var width: CGFloat?

    var body: some View {
        RoundedRectangle(cornerRadius: 6, style: .continuous)
            .fill(Color.placeholder)
            .frame(width: width, height: height)
            .frame(maxWidth: width == nil ? .infinity : nil, alignment: .leading)
            .accessibilityHidden(true)
    }
}

// MARK: - Dish tile

/// A coloured tile with the dish's key character, standing in for a food photo.
/// One shape everywhere: a rounded rectangle, 4:3 when it fills a card.
struct ItemTile: View {
    let item: MenuItem
    var size: CGFloat = 56
    var stretches = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.tile, style: .continuous)
        Group {
            if stretches {
                shape.fill(Theme.dishColor(item.colorHex))
                    .aspectRatio(4 / 3, contentMode: .fit)
                    .overlay { glyph(size: 40) }
            } else {
                shape.fill(Theme.dishColor(item.colorHex))
                    .frame(width: size, height: size * 3 / 4)
                    .overlay { glyph(size: size * 0.36) }
            }
        }
        .saturation(item.isSoldOut ? 0 : 1)
        .opacity(item.isSoldOut ? 0.5 : 1)
        .accessibilityHidden(true)
    }

    private func glyph(size: CGFloat) -> some View {
        Text(item.glyph)
            .font(.system(size: size, weight: .bold))
            .foregroundStyle(Color.onStatus)
            .shadow(color: Theme.shadowNear, radius: 2)
    }
}

// MARK: - Club 100

/// The Club 100 card at the top of Home. The only place on Home the rewards colour appears.
struct RewardsCard: View {
    let points: Int
    let nextRewardAt: Int
    let nextReward: String
    var action: () -> Void = {}

    var body: some View {
        let toGo = max(0, nextRewardAt - points)
        Button(action: action) {
            VStack(alignment: .leading, spacing: Space.s) {
                HStack(alignment: .firstTextBaseline) {
                    Label("Club 100", systemImage: "star.circle.fill")
                        .font(Theme.heading())
                        .foregroundStyle(Color.textPrimary)
                    Spacer()
                    Text("\(points.formatted()) pts")
                        .font(Theme.title(.title3))
                        .monospacedDigit()
                        .foregroundStyle(Color.rewards)
                }
                ProgressBar(value: Double(points), total: Double(nextRewardAt), fill: .rewards, track: .surface)
                Text(toGo == 0 ? "\(nextReward) is ready in your wallet" : "\(toGo) pts to \(nextReward)")
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
            }
            .padding(Space.m)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.rewardsSoft, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .strokeBorder(Color.rewards.opacity(0.35), lineWidth: 1))
            .contentShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        }
        .buttonStyle(PressScale())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens your wallet")
    }
}

/// The Club 100 panel on Me and in the wallet: the deep brand colour with rewards-colour progress.
struct ClubPanel: View {
    let name: String
    let points: Int
    let nextRewardAt: Int
    let nextReward: String
    var footnote: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text("CLUB 100")
                .font(.caption.weight(.semibold))
                .kerning(1.2)
                .foregroundStyle(Color.onDeepSecondary)
            HStack(alignment: .firstTextBaseline) {
                Text(name).font(Theme.title()).foregroundStyle(Color.onDeep)
                Spacer()
                Text("\(points.formatted()) pts")
                    .font(Theme.title(.title3))
                    .monospacedDigit()
                    .foregroundStyle(Color.onDeep)
            }
            ProgressBar(value: Double(points), total: Double(nextRewardAt), fill: .rewards, track: .onDeep.opacity(0.18))
            Text(points >= nextRewardAt ? "\(nextReward) ready to use" : "\(nextRewardAt - points) pts to \(nextReward)")
                .font(.footnote)
                .foregroundStyle(Color.onDeepSecondary)
            if let footnote {
                Text(footnote).font(.caption).foregroundStyle(Color.onDeepSecondary)
            }
        }
        .padding(Space.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.brandDeep, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// A rounded progress bar.
struct ProgressBar: View {
    let value: Double
    let total: Double
    var fill: Color = .brandAction
    var track: Color = .placeholder
    var height: CGFloat = 8

    var body: some View {
        GeometryReader { proxy in
            let fraction = total > 0 ? min(1, max(0, value / total)) : 0
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                Capsule().fill(fill).frame(width: max(height, proxy.size.width * fraction))
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}
