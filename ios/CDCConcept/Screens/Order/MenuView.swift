import SwiftUI

struct MenuView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Group {
            if model.mode == nil {
                askFirst
            } else {
                menuList
            }
        }
        .screenBackground()
        .navigationTitle("Order")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { model.push(.branch) } label: {
                    Label(model.branch.zh, systemImage: "mappin.and.ellipse")
                        .labelStyle(.titleAndIcon)
                }
            }
        }
    }

    /// Asked before the menu loads, so the menu only loads once.
    private var askFirst: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Text("Dine-in or takeaway?").font(Theme.heading(.title3))
                Text("We ask once, before the menu loads, so it only loads one time. There's no default.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.mute)
                ModeChooser().padding(.top, 6)
            }
            .card()
            .fixTag("FIX · Mode first, so the menu loads once")
            .padding(Theme.gutter)
        }
    }

    private var menuList: some View {
        VStack(spacing: 0) {
            VStack(spacing: 10) {
                ModeBanner().padding(.horizontal, Theme.gutter)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(MenuCategory.allCases) { category in
                            Chip(title: category.title, isOn: model.category == category) {
                                model.category = category
                            }
                        }
                    }
                    .padding(.horizontal, Theme.gutter)
                }
            }
            .padding(.vertical, 8)

            ScrollView {
                VStack(spacing: 10) {
                    Label("Live stock at \(model.branch.zh) · updated just now. Pre-orders are set aside for you.", systemImage: "clock")
                        .font(.caption)
                        .foregroundStyle(Theme.green)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixTag("FIX · Live stock per branch", radius: 8)
                        .padding(.top, 14)
                    ForEach(model.menu.filter { $0.category == model.category }) { item in
                        MenuRow(item: item)
                    }
                }
                .padding(.horizontal, Theme.gutter)
                .padding(.bottom, 20)
            }
        }
        .safeAreaInset(edge: .bottom) {
            if model.cartCount > 0 {
                CartBar()
            }
        }
    }
}

struct MenuRow: View {
    @Environment(AppModel.self) private var model
    let item: MenuItem

    var body: some View {
        HStack(spacing: 12) {
            ItemTile(item: item)
            VStack(alignment: .leading, spacing: 3) {
                Text(item.name).font(.subheadline.weight(.bold))
                Text(item.zh).font(.caption).foregroundStyle(Theme.mute)
                if item.isSoldOut {
                    soldOut
                } else {
                    HStack(spacing: 6) {
                        Text(Money.format(item.price)).font(.subheadline.weight(.bold))
                        if let left = item.stockLimit {
                            Pill(text: "Only \(left) left", tone: .warn)
                        }
                        if let tag = item.tag {
                            Pill(text: tag)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if !item.isSoldOut {
                QuantityControl(itemID: item.id)
            }
        }
        .card(padding: 10)
    }

    @ViewBuilder private var soldOut: some View {
        Pill(text: "Sold out at \(model.branch.zh)", tone: .gray)
        if let alternativeID = item.alternativeID {
            let alternative = model.item(alternativeID)
            Button { model.swapIn(alternativeID) } label: {
                Text("Try \(alternative.name) · \(Money.format(alternative.price)) →")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(Theme.orange)
                    .multilineTextAlignment(.leading)
            }
            .buttonStyle(.plain)
        }
    }
}
