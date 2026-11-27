import SwiftUI

// MARK: - Order type (fix r5)

/// Two big buttons with no default. Fixes "dine-in orders treated as takeaway".
struct ModeChooser: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        HStack(spacing: Space.s) {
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
            VStack(spacing: 4) {
                Image(systemName: mode.symbol).font(.title2)
                Text(mode.title).font(Theme.heading())
                Text(mode.chinese).font(.caption)
            }
            .frame(maxWidth: .infinity, minHeight: 92)
            .foregroundStyle(isOn ? Color.onStatus : Color.textPrimary)
            .background(isOn ? mode.color : Color.surface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .strokeBorder(isOn ? mode.color : Color.hairline, lineWidth: isOn ? 2 : 1))
            .contentShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        }
        .buttonStyle(PressScale())
        .accessibilityLabel("\(mode.title), \(mode.chinese)")
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// A full-width band in the order type's colour that stays on every ordering step.
struct OrderTypeBanner: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let mode = model.mode {
            HStack(spacing: Space.s) {
                Image(systemName: mode.symbol)
                Text("\(mode.title) \(mode == .dineIn ? "堂食" : "外賣")").fontWeight(.semibold)
                Text("· \(model.tableNumber.map { "Table \($0)" } ?? model.branch.zh)").lineLimit(1)
                Spacer(minLength: 4)
                Button("Change") { model.showModeSheet = true }
                    .font(.footnote.weight(.semibold))
                    .padding(.horizontal, 12)
                    .frame(minHeight: 30)
                    .overlay(Capsule().strokeBorder(Color.onStatus.opacity(0.7), lineWidth: 1))
                    .frame(minHeight: Touch.minimum)
                    .contentShape(Rectangle())
                    .buttonStyle(.plain)
            }
            .font(.subheadline)
            .foregroundStyle(Color.onStatus)
            .padding(.horizontal, Space.m)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(mode.color, ignoresSafeAreaEdges: [])  // a band under the bar, not behind it
            .fixTag("r5 · The order type stays on every step, in its own colour")
        }
    }
}

// MARK: - Store bar

/// Your branch and an honest ready time. Tap to change branch.
struct StoreBar: View {
    let branch: Branch
    let readyText: String
    var isBusy = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s) {
                Image(systemName: "mappin.circle.fill")
                    .font(.title3)
                    .foregroundStyle(Color.brandPrimary)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(branch.zh) · \(branch.area)")
                        .font(Theme.heading(.subheadline))
                        .foregroundStyle(Color.textPrimary)
                        .lineLimit(1)
                    Text(readyText)
                        .font(.footnote)
                        .foregroundStyle(isBusy ? Color.warning : Color.textSecondary)
                        .lineLimit(1)
                }
                Spacer(minLength: Space.xs)
                Text("Change")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.brandPrimary)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.textSecondary)
            }
            .frame(minHeight: Touch.minimum)
            .brandCard(padding: 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScale())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Change branch")
    }
}

// MARK: - Dish card

/// A dish in the two-column menu grid: photo first, stock pill top left on the photo, price bottom right.
struct ProductTile: View {
    @Environment(AppModel.self) private var model
    let item: MenuItem

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Button { model.push(.dish(item.id)) } label: {
                VStack(alignment: .leading, spacing: Space.s) {
                    ItemTile(item: item, stretches: true)
                        .overlay(alignment: .topLeading) { stockPill.padding(6) }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.name)
                            .font(Theme.heading(.subheadline))
                            .foregroundStyle(Color.textPrimary)
                            .lineLimit(2, reservesSpace: true)
                            .multilineTextAlignment(.leading)
                        Text(item.zh)
                            .font(.caption)
                            .foregroundStyle(Color.textSecondary)
                            .lineLimit(1)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(PressScale())
            .accessibilityHint("Opens the dish page")

            HStack {
                if item.isSoldOut, let swap = item.alternativeID {
                    Button("Try \(model.item(swap).zh)") { model.swapIn(swap) }
                        .buttonStyle(SmallButtonStyle())
                        .accessibilityLabel("Sold out. Try \(model.item(swap).name) instead")
                } else {
                    QuantityControl(itemID: item.id)
                }
                Spacer(minLength: 0)
                Text(Money.format(item.price))
                    .font(Theme.heading(.subheadline))
                    .monospacedDigit()
                    .foregroundStyle(Color.textPrimary)
            }
        }
        .brandCard(padding: 10)
    }

    @ViewBuilder private var stockPill: some View {
        switch item.stock {
        case .soldOut: Pill(text: "Sold out here", tone: .quiet)
        case .low(let left): Pill(text: "Only \(left) left", tone: .warn)
        case .plenty:
            if let tag = item.tag { Pill(text: tag, tone: .neutral) }
        }
    }
}

// MARK: - Bars and toasts

/// The cart summary above the tab bar: the menu's one filled pill.
struct CartBar: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Button { model.push(.checkout) } label: {
            HStack(spacing: Space.s) {
                Text("\(model.cartCount)")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Color.brandAction)
                    .frame(width: 28, height: 28)
                    .background(Color.onAction, in: Circle())
                Text("View order").font(Theme.heading())
                Spacer()
                Text(Money.format(model.subtotal)).font(Theme.heading()).monospacedDigit()
            }
            .foregroundStyle(Color.onAction)
            .padding(.horizontal, Space.m)
            .frame(minHeight: 52)
            .background(Color.brandAction, in: Capsule())
            .shadow(color: Theme.shadowFar, radius: 8, y: 3)
        }
        .buttonStyle(PressScale())
        .padding(.horizontal, Space.m)
        .padding(.top, Space.xs)
        .padding(.bottom, Space.s)
    }
}

struct ToastView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let message = model.toast {
            Text(message)
                .font(.subheadline)
                .foregroundStyle(Color.onDeep)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Space.m)
                .padding(.vertical, 12)
                .background(Color.brandDeep.opacity(0.96), in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                .padding(.horizontal, Space.m)
                .padding(.bottom, 70)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .allowsHitTesting(false)
        }
    }
}
