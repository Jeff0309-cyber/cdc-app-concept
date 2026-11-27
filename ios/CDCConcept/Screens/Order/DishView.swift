import SwiftUI

/// The dish page and customiser: a big photo on a warm backdrop, then name and price, options as
/// pill chips, nutrition and allergens, and one sticky "Add" pill showing the live price.
struct DishView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let itemID: String
    @State private var choices: [String: String] = [:]
    @State private var quantity = 1

    var body: some View {
        let item = model.item(itemID)
        ScrollView {
            VStack(alignment: .leading, spacing: Space.l) {
                ItemTile(item: item, stretches: true)
                    .padding(Space.l)
                    .background(Color.brandSoft, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                    .overlay(alignment: .topLeading) { stockPill(item).padding(12) }

                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(item.name)
                            .font(Theme.title())
                            .tracking(Theme.tightTracking)
                            .foregroundStyle(Color.textPrimary)
                        Spacer(minLength: Space.s)
                        Text(Money.format(item.price))
                            .font(Theme.title(.title3))
                            .monospacedDigit()
                    }
                    Text(item.zh).font(.subheadline).foregroundStyle(Color.textSecondary)
                    if item.category.isMain {
                        Text("Set meal, comes with a drink").font(.footnote).foregroundStyle(Color.textSecondary)
                    }
                }

                ForEach(item.options) { group in
                    VStack(alignment: .leading, spacing: Space.s) {
                        Text(group.title).font(Theme.heading()).foregroundStyle(Color.textPrimary)
                        FlowLayout(spacing: Space.s) {
                            ForEach(group.choices) { choice in
                                Chip(title: choice.label, isOn: selected(in: group) == choice.name) {
                                    choices[group.id] = choice.name
                                }
                            }
                        }
                    }
                }

                if let nutrition = item.nutrition {
                    nutritionCard(nutrition)
                }
            }
            .padding(Space.m)
            .padding(.bottom, Space.l)
        }
        .screenBackground()
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                let isFavourite = model.favouriteDishes.contains(itemID)
                Button { model.toggleFavouriteDish(itemID) } label: {
                    Image(systemName: isFavourite ? "heart.fill" : "heart")
                }
                .accessibilityLabel(isFavourite ? "Remove from favourites" : "Add to favourites")
            }
        }
        .safeAreaInset(edge: .bottom) { addBar(item) }
    }

    // MARK: Options

    private func selected(in group: OptionGroup) -> String {
        choices[group.id] ?? group.choices.first?.name ?? ""
    }

    /// What goes on the order: the set's drink always, other choices only when they differ from normal.
    private func chosenOptions(for item: MenuItem) -> (labels: [String], extra: Double) {
        var labels: [String] = []
        var extra = 0.0
        for group in item.options {
            let name = selected(in: group)
            guard let choice = group.choices.first(where: { $0.name == name }) else { continue }
            extra += choice.extra
            if group.id == "drink" || choice.name != group.choices.first?.name {
                labels.append(choice.label)
            }
        }
        return (labels, extra)
    }

    // MARK: Parts

    @ViewBuilder private func stockPill(_ item: MenuItem) -> some View {
        switch item.stock {
        case .soldOut: Pill(text: "Sold out at \(model.branch.zh)", tone: .quiet)
        case .low(let left): Pill(text: "Only \(left) left at \(model.branch.zh)", tone: .warn)
        case .plenty: if let tag = item.tag { Pill(text: tag) }
        }
    }

    private func nutritionCard(_ nutrition: Nutrition) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text("Nutrition and allergens").font(Theme.heading())
            HStack(spacing: Space.s) {
                Pill(text: "\(nutrition.kcal) kcal", systemImage: "bolt.heart", tone: .neutral)
                if nutrition.isSpicy { Pill(text: "Spicy", systemImage: "flame", tone: .warn) }
                if nutrition.isVegetarian { Pill(text: "Vegetarian", systemImage: "leaf", tone: .ok) }
            }
            Text(nutrition.contains.isEmpty
                 ? "No common allergens listed."
                 : "Contains: " + nutrition.contains.map(\.title).joined(separator: ", "))
                .font(.subheadline)
                .foregroundStyle(Color.textPrimary)
            Text("Sample values for the demo. The real figures would come from Café de Coral's nutrition list.")
                .font(.caption)
                .foregroundStyle(Color.textSecondary)
        }
        .brandCard()
    }

    private func addBar(_ item: MenuItem) -> some View {
        let chosen = chosenOptions(for: item)
        let inCart = model.quantity(of: item.id)
        let maxMore = item.stockLimit.map { max(0, $0 - inCart) } ?? 9
        return HStack(spacing: Space.s) {
            if item.isSoldOut {
                if let swapID = item.alternativeID {
                    Button("Sold out here · try \(model.item(swapID).name)") {
                        model.swapIn(swapID)
                        model.open(.menu)
                    }
                    .buttonStyle(PrimaryButtonStyle())
                } else {
                    Text("Sold out at \(model.branch.zh) today")
                        .font(Theme.heading())
                        .frame(maxWidth: .infinity, minHeight: Touch.minimum)
                }
            } else {
                HStack(spacing: 0) {
                    Button { quantity = max(1, quantity - 1) } label: { CircleIcon(systemName: "minus", filled: false) }
                        .disabled(quantity <= 1)
                        .accessibilityLabel("One fewer")
                    Text("\(quantity)").font(.headline).monospacedDigit().frame(minWidth: 18)
                    Button { quantity = min(maxMore, quantity + 1) } label: { CircleIcon(systemName: "plus", filled: false) }
                        .disabled(quantity >= maxMore)
                        .accessibilityLabel("One more")
                }
                .buttonStyle(PressScale())
                Button {
                    model.add(item.id, options: chosen.labels, extra: chosen.extra, quantity: quantity)
                    quantity = 1
                    dismiss()  // back to the menu, like Starbucks after "Add to order"
                } label: {
                    Text("Add · \(Money.format(roundToTenth((item.price + chosen.extra) * Double(quantity))))")
                        .monospacedDigit()
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(maxMore == 0)
            }
        }
        .padding(.horizontal, Space.m)
        .padding(.vertical, 10)
        .background(Color.canvas.opacity(0.97))
    }
}
