import SwiftUI

/// The Order tab, Starbucks-style: Menu, New, Previous and Favourites, then a two-column grid
/// of dish cards. Dine-in or takeaway is asked first, so the menu only loads once (fix r6).
struct MenuView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Group {
            if model.mode == nil {
                askFirst
            } else {
                menu
            }
        }
        .screenBackground()
        .navigationTitle("Order")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Menu {
                    Button("Ask what to eat", systemImage: "bubble.left.and.text.bubble.right") { model.push(.chat) }
                    Button("Group lunch", systemImage: "person.3") { model.startGroupLunch() }
                    Button("Order for tomorrow", systemImage: "calendar") {
                        model.pickupDay = .tomorrow
                        model.pickupMinutes = 12 * 60 + 30
                        model.flash("Pick your dishes. Tomorrow 12:30 is chosen at checkout.")
                    }
                    Button("Scan the table QR", systemImage: "qrcode.viewfinder") { model.showTableScan = true }
                } label: {
                    Label("More ways to order", systemImage: "ellipsis.circle")
                }
            }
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
            VStack(alignment: .leading, spacing: Space.s) {
                Text("Dine-in or takeaway?").font(Theme.title(.title3))
                Text("We ask once, before the menu loads, so it only loads one time. There's no default.")
                    .font(.subheadline)
                    .foregroundStyle(Color.textSecondary)
                ModeChooser().padding(.top, Space.xs)
                Button("At a table? Scan its QR code", systemImage: "qrcode.viewfinder") { model.showTableScan = true }
                    .buttonStyle(GhostButtonStyle())
            }
            .brandCard()
            .fixTag("r6 · Dine-in or takeaway first, so the menu loads once")
            .padding(Space.m)
        }
    }

    private var menu: some View {
        @Bindable var model = model
        return VStack(spacing: 0) {
            OrderTypeBanner()
            VStack(spacing: Space.s) {
                Picker("Section", selection: $model.menuSection) {
                    ForEach(MenuSection.allCases) { section in
                        Text(section.title).tag(section)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, Space.m)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Space.s) {
                        filterMenu
                        if model.menuSection == .menu {
                            ForEach(MenuCategory.allCases) { category in
                                Chip(title: category.title, isOn: model.category == category) {
                                    model.category = category
                                }
                            }
                        } else {
                            ForEach(Array(model.dietFilters).sorted { $0.rawValue < $1.rawValue }) { filter in
                                Chip(title: filter.title, systemImage: "xmark", isOn: true) {
                                    model.dietFilters.remove(filter)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, Space.m)
                }
            }
            .padding(.top, Space.s)

            ScrollView {
                VStack(alignment: .leading, spacing: Space.m) {
                    Label("Live stock at \(model.branch.zh), updated just now. Pre-orders are set aside for you.",
                          systemImage: "clock")
                        .font(.caption)
                        .foregroundStyle(Color.success)
                        .fixTag("r8 · Live stock for each branch")
                    if model.menuSection == .menu, model.category == MenuCategory.allCases.first, model.dietFilters.isEmpty {
                        PicksRow()
                    }
                    grid
                }
                .padding(.horizontal, Space.m)
                .padding(.top, Space.s)
                .padding(.bottom, Space.l)
            }
        }
        .safeAreaInset(edge: .bottom) {
            if model.cartCount > 0 {
                CartBar()
            }
        }
    }

    /// Diet filters in one chip, so the row stays short.
    private var filterMenu: some View {
        Menu {
            ForEach(DietFilter.allCases) { filter in
                Button {
                    if model.dietFilters.contains(filter) {
                        model.dietFilters.remove(filter)
                    } else {
                        model.dietFilters.insert(filter)
                    }
                } label: {
                    if model.dietFilters.contains(filter) {
                        Label(filter.title, systemImage: "checkmark")
                    } else {
                        Label(filter.title, systemImage: filter.systemImage)
                    }
                }
            }
            if !model.dietFilters.isEmpty {
                Button("Clear filters", role: .destructive) { model.dietFilters = [] }
            }
        } label: {
            let count = model.dietFilters.count
            Label(count == 0 ? "Filters" : "Filters · \(count)", systemImage: "line.3.horizontal.decrease")
                .font(.footnote.weight(.semibold))
                .padding(.horizontal, 14)
                .frame(minHeight: 34)
                .foregroundStyle(count > 0 ? Color.brandPrimary : Color.textPrimary)
                .background(count > 0 ? Color.brandSoft : Color.surface, in: Capsule())
                .overlay(Capsule().strokeBorder(count > 0 ? Color.brandPrimary : Color.hairline, lineWidth: count > 0 ? 1.5 : 1))
                .frame(minHeight: Touch.minimum)
        }
        .accessibilityLabel("Diet filters, \(model.dietFilters.count) on")
    }

    private var items: [MenuItem] {
        let base: [MenuItem]
        switch model.menuSection {
        case .menu: base = model.menu.filter { $0.category == model.category }
        case .new: base = model.menu.filter(\.isNew)
        case .previous: base = model.previousDishes
        case .favourites: base = model.menu.filter { model.favouriteDishes.contains($0.id) }
        }
        return base.filter { item in model.dietFilters.allSatisfy { $0.matches(item) } }
    }

    @ViewBuilder private var grid: some View {
        let items = items
        if items.isEmpty {
            Text(emptyText)
                .font(.subheadline)
                .foregroundStyle(Color.textSecondary)
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
                .padding(.vertical, Space.xl)
        } else {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(items) { item in
                    ProductTile(item: item)
                }
            }
        }
    }

    private var emptyText: String {
        if !model.dietFilters.isEmpty {
            let mains = model.menu.filter { item in item.category.isMain && model.dietFilters.allSatisfy { $0.matches(item) } }
            return mains.isEmpty && model.dietFilters.contains(.vegetarian)
                ? "No vegetarian mains on this menu yet. Drinks and snacks are under their own categories."
                : "Nothing here matches your filters. Try another category."
        }
        switch model.menuSection {
        case .menu: return "Nothing in this category today."
        case .new: return "Nothing new this month."
        case .previous: return "Dishes you order will show up here."
        case .favourites: return "Tap ♥ on a dish page to keep it here."
        }
    }
}

// MARK: - Featured row

/// "Picked for you": the behaviour engine's suggestions, each with its reason. Popular dishes for everyone else.
struct PicksRow: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let personal = model.plan != nil
        VStack(alignment: .leading, spacing: Space.s) {
            SectionHeader(personal ? "Picked for you" : "Popular this week")
                .solutionTag("S1 · Picks from your own orders, each with a reason", active: personal)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(model.picks) { pick in
                        PickCard(pick: pick)
                    }
                }
                .padding(.horizontal, Space.m)
                .padding(.vertical, 4)
            }
            .padding(.horizontal, -Space.m)
        }
    }
}

struct PickCard: View {
    @Environment(AppModel.self) private var model
    let pick: Pick

    var body: some View {
        let item = model.item(pick.itemID)
        VStack(alignment: .leading, spacing: 6) {
            Button { model.push(.dish(item.id)) } label: {
                VStack(alignment: .leading, spacing: 6) {
                    ItemTile(item: item, stretches: true)
                    Text(item.name)
                        .font(Theme.heading(.footnote))
                        .foregroundStyle(Color.textPrimary)
                        .lineLimit(2, reservesSpace: true)
                        .multilineTextAlignment(.leading)
                    Group {
                        if pick.isPersonal {
                            Label(pick.reason, systemImage: "sparkles")
                        } else {
                            Text(pick.reason)
                        }
                    }
                    .font(.caption2)
                    .foregroundStyle(pick.isPersonal ? Color.brandPrimary : Color.textSecondary)
                    .lineLimit(2, reservesSpace: true)
                    .multilineTextAlignment(.leading)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(PressScale())
            HStack {
                QuantityControl(itemID: item.id)
                Spacer(minLength: 4)
                Text(Money.format(item.price)).font(Theme.heading(.subheadline)).monospacedDigit()
            }
        }
        .brandCard(padding: 10)
        .frame(width: 168)
    }
}
