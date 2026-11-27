import SwiftUI

/// Home, Starbucks-style: rewards first and your usual one tap away. At most five blocks:
/// live order (when there is one), Club 100, store bar, the behaviour engine's card, then one row
/// of drops and offers. "You said, we fixed" sits at the bottom as one slim card.
struct HomeView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let plan = model.plan
        let messages = model.inbox.thisWeek.count
        ScrollView {
            VStack(spacing: Space.l) {
                if let order = model.activeOrder {
                    LiveOrderCard(order: order)
                }
                VStack(spacing: Space.s) {
                    clubCard
                    StoreBar(branch: model.branch, readyText: readyText, isBusy: model.branch.isBusy) {
                        model.push(.branch)
                    }
                }
                if let plan {
                    PlanCard(plan: plan)
                        .id("\(model.customerID)-\(model.dayOffset)")
                } else {
                    NoPlanCard()
                }
                dropsAndOffers(leadIsDrops: plan?.lead == .drops)
                fixedLink
            }
            .padding(.horizontal, Space.m)
            .padding(.top, Space.s)
            .padding(.bottom, 96)  // room for the floating order button
        }
        .screenBackground()
        .navigationTitle(title)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                PitchMenu()
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { model.push(.inbox) } label: {
                    Image(systemName: messages > 0 ? "envelope.badge" : "envelope")
                }
                .accessibilityLabel(messages > 0 ? "Inbox, \(messages) new" : "Inbox")
            }
        }
    }

    private var title: String {
        model.isSignedIn ? "\(AppModel.greeting()), \(model.customer.name)" : AppModel.greeting()
    }

    private var readyText: String {
        if let table = model.tableNumber { return "Table \(table) · dine-in · collect when called" }
        let wait = "Ready in about \(model.branch.waitMinutes) min"
        return model.branch.isBusy ? "Busy now · \(wait.lowercased())" : wait
    }

    @ViewBuilder private var clubCard: some View {
        if !model.isSignedIn {
            Button { model.push(.signIn) } label: {
                HStack(spacing: Space.s) {
                    Image(systemName: "star.circle.fill").font(.title2).foregroundStyle(Color.rewards)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Join Club 100").font(Theme.heading()).foregroundStyle(Color.textPrimary)
                        Text("Points on every order, with just your phone number")
                            .font(.footnote)
                            .foregroundStyle(Color.textSecondary)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Color.textSecondary)
                }
                .padding(Space.m)
                .background(Color.rewardsSoft, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            }
            .buttonStyle(PressScale())
        } else if model.simulateOutage {
            // Club 100 is down: the same shape as the card, filled in when it's back.
            VStack(alignment: .leading, spacing: Space.s) {
                HStack {
                    Label("Club 100", systemImage: "star.circle.fill").font(Theme.heading())
                    Spacer()
                    PlaceholderBlock(height: 18, width: 90)
                }
                PlaceholderBlock(height: 8)
                Text("Points are catching up. Your orders still go through.")
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
            }
            .padding(Space.m)
            .background(Color.rewardsSoft, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .accessibilityElement(children: .combine)
        } else {
            RewardsCard(points: model.points, nextRewardAt: model.nextRewardAt, nextReward: model.nextRewardName) {
                model.push(.wallet)
            }
        }
    }

    /// One row: the drop and an offer. The member's segment decides which leads.
    private func dropsAndOffers(leadIsDrops: Bool) -> some View {
        HStack(alignment: .top, spacing: Space.s) {
            if !leadIsDrops {
                Button { model.tab = .drops } label: {
                    MiniCard(eyebrow: "Newstalgia drop", title: "1968 Baked Pork Chop Rice", retro: true) {
                        HStack(spacing: 3) {
                            Text("In")
                            DropCountdown().fontWeight(.semibold)
                        }
                    }
                }
                .buttonStyle(PressScale())
                .solutionTag("S3 · Newstalgia drops: a heritage rivals can't copy")
            }
            Button { model.isSignedIn ? model.push(.wallet) : model.push(.signIn) } label: {
                MiniCard(eyebrow: "Offer for you", title: offerTitle, retro: false) {
                    Text(model.isSignedIn ? "In your wallet" : "Sign in to see offers")
                }
            }
            .buttonStyle(PressScale())
            if leadIsDrops {
                Button { model.open(.menu); model.startGroupLunch() } label: {
                    MiniCard(eyebrow: "New", title: "Group lunch", retro: false) {
                        Text("One link, one ticket")
                    }
                }
                .buttonStyle(PressScale())
            }
        }
    }

    private var offerTitle: String {
        guard model.isSignedIn else { return "Member offers" }
        return model.walletCoupons.last?.title ?? "Nothing new this week"
    }

    private var fixedLink: some View {
        NavigationLink(value: Route.fixed) {
            HStack(spacing: Space.s) {
                Image(systemName: "checkmark.seal.fill").foregroundStyle(Color.success)
                Text("You said, we fixed · \(SampleData.reviews.count) app reviews answered")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(Color.textSecondary)
            }
            .frame(minHeight: Touch.minimum)
            .brandCard(padding: 12)
        }
        .buttonStyle(PressScale())
        .solutionTag("S2 · The feedback loop, made visible")
    }
}

/// A half-width card in the drops and offers row.
private struct MiniCard<Detail: View>: View {
    let eyebrow: String
    let title: String
    let retro: Bool
    @ViewBuilder var detail: () -> Detail

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Eyebrow(eyebrow)
            Text(title)
                .font(retro ? Theme.retro(.headline) : Theme.heading())
                .foregroundStyle(Color.textPrimary)
                .multilineTextAlignment(.leading)
                .lineLimit(2, reservesSpace: true)
            detail()
                .font(.caption)
                .foregroundStyle(Color.textSecondary)
                .lineLimit(1)
        }
        .brandCard(padding: 14)
        .contentShape(Rectangle())
    }
}

// MARK: - Pitch menu

/// The pitch tools in one small pill, so Home looks like a real app until a judge asks.
struct PitchMenu: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        Menu {
            Section("Sample customer") {
                ForEach(SampleData.customers) { customer in
                    Button { model.switchCustomer(customer.id) } label: {
                        if customer.id == model.customerID {
                            Label("\(customer.name) · \(model.segmentLabel(for: customer.id))", systemImage: "checkmark")
                        } else {
                            Text("\(customer.name) · \(model.segmentLabel(for: customer.id))")
                        }
                    }
                }
            }
            Section("Time") {
                Button("Move on 2 weeks", systemImage: "forward.fill") { model.skipTwoWeeks() }
                if model.dayOffset > 0 {
                    Button("Back to today", systemImage: "arrow.uturn.backward") { model.backToToday() }
                }
            }
            Section("Show") {
                Toggle("Show fixes (r1, S1 dots)", isOn: $model.showFixTags)
                Button("Review → fix map", systemImage: "checklist") { model.showFixMap = true }
                Button("Behaviour engine", systemImage: "gearshape.2") { model.push(.engine) }
                Button("Kitchen screen", systemImage: "frying.pan") { model.push(.kitchen) }
            }
            Section("Simulate") {
                Toggle("Payment hangs next time", isOn: $model.simulatePaymentHang)
                Toggle("Lunch-rush outage", isOn: model.outageBinding)
                Button("Scan a table QR", systemImage: "qrcode.viewfinder") { model.showTableScan = true }
            }
            Button("Reset demo data", systemImage: "arrow.counterclockwise", role: .destructive) { model.resetDemo() }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "slider.horizontal.3")
                Text(model.dayOffset > 0 ? "Pitch · +\(model.dayOffset)d" : "Pitch")
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Color.brandPrimary)
            .padding(.horizontal, 10)
            .frame(minHeight: 28)
            .overlay(Capsule().strokeBorder(Color.brandPrimary.opacity(0.5), lineWidth: 1))
        }
        .accessibilityLabel("Pitch demo menu. Customer: \(model.customer.name), \(model.segmentLabel(for: model.customerID))")
    }
}

// MARK: - The engine's card

/// The card the engine chose for this member, with the reason behind it.
struct PlanCard: View {
    @Environment(AppModel.self) private var model
    let plan: EnginePlan
    @State private var showWhy = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            switch plan.lead {
            case .streak: streak
            case .firstTaste: firstTaste
            case .usual: usual
            case .drops: drops
            case .winBack(let step): winBack(step)
            }
            DisclosureGroup("Why am I seeing this?", isExpanded: $showWhy) {
                Text(plan.why)
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 6)
            }
            .font(.footnote.weight(.semibold))
            .tint(.brandPrimary)
        }
        .brandCard()
        .solutionTag(plan.pitchTag)
    }

    private var usualItem: MenuItem? {
        plan.profile.usualItemID.map { model.item($0) }
    }

    // Loyal Regular: recognition, no discount.
    @ViewBuilder private var streak: some View {
        let weeks = plan.profile.streakWeeks
        let next = plan.profile.nextStreakMilestone
        Eyebrow("Regular · thanks for coming back")
        HStack(spacing: 12) {
            Text("\(weeks)")
                .font(Theme.title(.title3))
                .foregroundStyle(Color.brandPrimary)
                .frame(width: 46, height: 46)
                .background(Color.brandSoft, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(weeks > 0 ? "\(Phrase.weeks(weeks)) in a row" : "Good to see you again")
                    .font(Theme.heading())
                Text("\(Phrase.weeks(next - weeks)) more to your \(next)-week badge. Miss one week and it's kept.")
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
            }
        }
        ProgressBar(value: Double(weeks), total: Double(next), fill: .brandPrimary)
        if let usual = usualItem {
            Text("Your usual: \(usual.name) · \(Money.format(usual.price))")
                .font(.footnote)
                .foregroundStyle(Color.textSecondary)
            Button("Order my usual") { model.orderUsual() }
                .buttonStyle(PrimaryButtonStyle())
        }
    }

    // Curious Regular: first access to new dishes.
    @ViewBuilder private var firstTaste: some View {
        Eyebrow("First taste · before everyone else")
        Text(plan.dishes.isEmpty ? "You've tried everything new" : "New dishes you haven't tried")
            .font(Theme.heading(.title3))
        if plan.dishes.isEmpty {
            Text("You'll hear first when the next new dish arrives.")
                .font(.subheadline)
                .foregroundStyle(Color.textSecondary)
        }
        ForEach(plan.dishes) { dish in
            DishRow(item: dish)
        }
        if let offer = plan.offers.first, let dishID = offer.itemID {
            Label("\(offer.title) on \(model.item(dishID).name) is in your wallet", systemImage: "ticket")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color.success)
        }
    }

    // Occasional Habitual: the usual order at the usual time.
    @ViewBuilder private var usual: some View {
        let profile = plan.profile
        let lines = profile.usualLines
        Eyebrow(usualEyebrow(profile))
        if let item = usualItem {
            HStack(spacing: 12) {
                ItemTile(item: item, size: 64)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.name).font(Theme.heading())
                    Text(lines.map { model.item($0.itemID).zh }.joined(separator: " · "))
                        .font(.footnote)
                        .foregroundStyle(Color.textSecondary)
                }
                Spacer(minLength: 0)
                Text(Money.format(lines.reduce(0.0) { $0 + model.item($1.itemID).price * Double($1.quantity) }))
                    .font(Theme.heading())
                    .monospacedDigit()
            }
        }
        Button("Order again · 1 tap") { model.orderUsual() }
            .buttonStyle(PrimaryButtonStyle())
    }

    private func usualEyebrow(_ profile: BehaviourProfile) -> String {
        guard let minute = profile.usualMinuteOfDay else { return "Your usual" }
        if let day = profile.usualWeekday {
            return "Your usual · \(Phrase.weekdayPlural(day)) around \(Phrase.time(minute))"
        }
        return "Your usual · around \(Phrase.time(minute))"
    }

    // Occasional Explorer: limited drops first.
    @ViewBuilder private var drops: some View {
        Eyebrow("Limited drop · explorers first")
        Text("1968 Baked Pork Chop Rice").font(Theme.retro(.title2))
        HStack(spacing: 4) {
            Text("Drops Sat 11:00 ·")
            DropCountdown().fontWeight(.semibold)
        }
        .font(.footnote)
        .foregroundStyle(Color.brandPrimary)
        Text("You can reserve one before it opens to everyone. 150 per store per day.")
            .font(.subheadline)
            .foregroundStyle(Color.textSecondary)
        HStack(spacing: Space.s) {
            Button(model.reservedDrop ? "✓ Reserved" : "Reserve one") { model.toggleReservation() }
                .buttonStyle(PrimaryButtonStyle())
            Button("All drops") { model.tab = .drops }
                .buttonStyle(SecondaryButtonStyle())
        }
    }

    // Drifting: the win-back ladder.
    @ViewBuilder private func winBack(_ step: Int) -> some View {
        switch step {
        case 1:
            Eyebrow("New since your last visit")
            Text("Something new we think you'll like").font(Theme.heading(.title3))
            if let dish = plan.winBackDish {
                DishRow(item: dish)
            }
            NoteRow(systemImage: "tag.slash", text: "No coupon. Just something new.", tint: .textSecondary)
        case 2:
            Eyebrow("On us")
            Text("A free drink upgrade").font(Theme.heading(.title3))
            Text("It's in your wallet for your next order over $40.")
                .font(.subheadline)
                .foregroundStyle(Color.textSecondary)
            if let offer = plan.offers.first {
                Button("Order with my free upgrade") { model.useOffer(offer.id) }
                    .buttonStyle(PrimaryButtonStyle())
            }
        default:
            Eyebrow("Welcome back")
            Text("$8 off your next order").font(Theme.heading(.title3))
            Text("It's in your wallet for any order over $40, in any slot that isn't nearly full.")
                .font(.subheadline)
                .foregroundStyle(Color.textSecondary)
            if let offer = plan.offers.first {
                Button("Use $8 off") { model.useOffer(offer.id) }
                    .buttonStyle(PrimaryButtonStyle())
            }
        }
    }
}

/// Shown instead of the engine's card for guests, with personalisation off, or before there's enough history.
struct NoPlanCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if !model.isSignedIn {
            VStack(alignment: .leading, spacing: Space.s) {
                Eyebrow("Order as a guest")
                Text("Pick a dish, pay, and collect").font(Theme.heading(.title3))
                Text("Guest orders stay saved on this phone, and they're never used to personalise anything.")
                    .font(.subheadline)
                    .foregroundStyle(Color.textSecondary)
                Button("Start an order") { model.startOrder() }
                    .buttonStyle(PrimaryButtonStyle())
            }
            .brandCard()
        } else if !model.settings.personalisedPicks {
            VStack(alignment: .leading, spacing: Space.s) {
                Eyebrow("Personalisation is off")
                Text("Home looks the same for everyone").font(Theme.heading(.title3))
                Text("Nothing here is based on your orders. They're still saved in Orders.")
                    .font(.subheadline)
                    .foregroundStyle(Color.textSecondary)
                Button("Change in Privacy") { model.push(.privacy) }
                    .buttonStyle(SecondaryButtonStyle())
            }
            .brandCard()
            .solutionTag("S1 · Switched off means off")
        } else {
            VStack(alignment: .leading, spacing: Space.s) {
                Eyebrow("Getting to know you")
                Text("Home fits how you order after 3 visits").font(Theme.heading(.title3))
                Text("Until then, the Order tab shows what's popular.")
                    .font(.subheadline)
                    .foregroundStyle(Color.textSecondary)
            }
            .brandCard()
        }
    }
}

// MARK: - Small cards

/// A dish with its price, stock and an add button.
struct DishRow: View {
    @Environment(AppModel.self) private var model
    let item: MenuItem

    var body: some View {
        HStack(spacing: 12) {
            Button { model.push(.dish(item.id)) } label: {
                HStack(spacing: 12) {
                    ItemTile(item: item, size: 56)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.name).font(Theme.heading(.subheadline)).foregroundStyle(Color.textPrimary)
                        Text(item.zh).font(.caption).foregroundStyle(Color.textSecondary)
                        HStack(spacing: 6) {
                            Text(Money.format(item.price)).font(.subheadline.weight(.semibold)).monospacedDigit()
                            if item.isNew {
                                Pill(text: "New")
                            }
                            if let left = item.stockLimit {
                                Pill(text: "Only \(left) left", tone: .warn)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            QuantityControl(itemID: item.id)
        }
    }
}

/// The order being made right now, pinned to the top of Home (fix r3).
struct LiveOrderCard: View {
    @Environment(AppModel.self) private var model
    let order: Order

    var body: some View {
        Button { model.push(.order(order.id)) } label: {
            VStack(alignment: .leading, spacing: Space.s) {
                HStack(alignment: .firstTextBaseline) {
                    Eyebrow(order.stageTitle, color: .success)
                    Spacer()
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Color.textSecondary)
                }
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(order.id).font(Theme.title()).foregroundStyle(Color.textPrimary)
                    Text("\(model.branch(order.branchID).zh) · \(order.tableNumber.map { "Table \($0)" } ?? order.mode.title)")
                        .font(.footnote)
                        .foregroundStyle(Color.textSecondary)
                }
                if !order.isScheduled {
                    ProgressBar(value: Double(order.stage + 1), total: 3, fill: .brandAction)
                }
            }
            .brandCard()
        }
        .buttonStyle(PressScale())
        .fixTag("r3 · Your live order is pinned to Home")
    }
}
