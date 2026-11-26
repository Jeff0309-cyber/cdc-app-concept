import SwiftUI

struct HomeView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let plan = model.plan
        let messages = model.inbox.thisWeek.count
        ScrollView {
            VStack(spacing: 16) {
                if model.showFixTags {
                    PitchStrip()
                }
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Theme.mute)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let order = model.activeOrder {
                    LiveOrderCard(order: order)
                }
                // The engine's decision leads. Dine-in or takeaway is still asked before any order goes through.
                if let plan {
                    PlanCard(plan: plan)
                        .id("\(model.customerID)-\(model.dayOffset)")
                } else {
                    NoPlanCard()
                }
                modeCard
                if plan?.lead != .drops {
                    dropCard
                }
                picks(personal: plan != nil)
                fixedLink
            }
            .padding(.horizontal, Theme.gutter)
            .padding(.top, 4)
            .padding(.bottom, 28)
        }
        .screenBackground()
        .navigationTitle(AppModel.greeting())
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { model.showFixMap = true } label: {
                    Image(systemName: "checklist")
                }
                .accessibilityLabel("Review fix map")
                Button { model.push(.inbox) } label: {
                    Image(systemName: messages > 0 ? "envelope.badge" : "envelope")
                }
                .accessibilityLabel(messages > 0 ? "Inbox, \(messages) new" : "Inbox")
            }
        }
    }

    private var subtitle: String {
        guard model.isSignedIn else { return "Guest · your orders are saved on this phone" }
        return "\(model.customer.name) · Club 100 · \(model.points.formatted()) pts"
    }

    private var modeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("How are you eating today?").font(Theme.heading(.title3))
            ModeChooser()
            Button { model.push(.branch) } label: {
                HStack(spacing: 8) {
                    Image(systemName: "mappin.and.ellipse")
                    Text("\(model.branch.zh) · \(model.branch.area)").lineLimit(1)
                    Spacer()
                    Text("~\(model.branch.waitMinutes) min").fontWeight(.bold).foregroundStyle(Theme.green)
                    Image(systemName: "chevron.right").foregroundStyle(Theme.mute)
                }
                .font(.subheadline)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Theme.cream, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .card()
        .fixTag("FIX · Dine-in or takeaway asked first, no default")
    }

    private var dropCard: some View {
        Button { model.tab = .drops } label: {
            VStack(alignment: .leading, spacing: 4) {
                Eyebrow("NEWSTALGIA DROP #1 · SINCE 1968", color: Theme.yellowSoft)
                Text("1968 Baked Pork Chop Rice").font(Theme.title(.title3))
                HStack(spacing: 4) {
                    Text("復刻1968焗豬扒飯 · drops in")
                    DropCountdown().fontWeight(.bold)
                }
                .font(.caption)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(LinearGradient(colors: [Theme.brown, Color(hex: 0x8A4615)], startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: RoundedRectangle(cornerRadius: Theme.radius, style: .continuous))
        }
        .buttonStyle(.plain)
        .solutionTag("S3 · Newstalgia drop")
    }

    private func picks(personal: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(personal ? "Picked for you" : "Popular this week")
                .font(Theme.heading(.title3))
                .frame(maxWidth: .infinity, alignment: .leading)
                .solutionTag("S1 · Picks from your own orders, each with a reason", radius: 8, active: personal)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(model.picks) { pick in
                        PickCard(pick: pick)
                    }
                }
                .padding(.horizontal, Theme.gutter)
                .padding(.vertical, 2)
            }
            .padding(.horizontal, -Theme.gutter)
        }
    }

    private var fixedLink: some View {
        NavigationLink(value: Route.fixed) {
            HStack(spacing: 10) {
                Image(systemName: "checkmark.seal.fill").font(.title2).foregroundStyle(Theme.green)
                VStack(alignment: .leading, spacing: 2) {
                    Text("You said, we fixed").font(.subheadline.weight(.bold))
                    Text("\(SampleData.reviews.count) app-review complaints, solved").font(.caption).foregroundStyle(Theme.mute)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(Theme.mute)
            }
            .card()
        }
        .buttonStyle(.plain)
        .solutionTag("S2 · The feedback loop, made visible")
    }
}

// MARK: - Pitch strip

/// Shown with the pitch tags: switch sample customer and move time on, without leaving Home.
struct PitchStrip: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Eyebrow("PITCH DEMO · BEHAVIOUR ENGINE", color: Theme.mute)
                Spacer()
                if model.dayOffset > 0 {
                    Text("+\(model.dayOffset) days")
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(Theme.warn)
                }
            }
            HStack(spacing: 8) {
                Menu {
                    Section("Sample customers") {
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
                    Section {
                        Button("Move on 2 weeks", systemImage: "forward.fill") { model.skipTwoWeeks() }
                        if model.dayOffset > 0 {
                            Button("Back to today", systemImage: "arrow.uturn.backward") { model.backToToday() }
                        }
                        Button("Open the behaviour engine", systemImage: "gearshape.2") { model.push(.engine) }
                        Button("Reset demo data", systemImage: "arrow.counterclockwise", role: .destructive) { model.resetDemo() }
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "person.crop.circle").font(.title3)
                        VStack(alignment: .leading, spacing: 0) {
                            Text(model.customer.name).font(.subheadline.weight(.bold))
                            Text(model.segmentLabel(for: model.customerID))
                                .font(.caption)
                                .foregroundStyle(Theme.mute)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 2)
                        Image(systemName: "chevron.up.chevron.down").font(.caption2.weight(.bold))
                    }
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Theme.line))
                }
                .accessibilityLabel("Sample customer: \(model.customer.name), \(model.segmentLabel(for: model.customerID))")
                Button { model.skipTwoWeeks() } label: {
                    Label("2 weeks", systemImage: "forward.fill")
                }
                .buttonStyle(SmallButtonStyle())
                .accessibilityLabel("Move on 2 weeks")
            }
        }
        .padding(10)
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .strokeBorder(Color(hex: 0xC9B9A0), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])))
    }
}

// MARK: - The engine's card

/// The card the engine chose for this member, with the reason behind it.
struct PlanCard: View {
    @Environment(AppModel.self) private var model
    let plan: EnginePlan
    @State private var showWhy = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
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
                    .foregroundStyle(Theme.mute)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 6)
            }
            .font(.footnote.weight(.semibold))
            .tint(Theme.brownSoft)
        }
        .card()
        .solutionTag(plan.pitchTag)
    }

    private var usualItem: MenuItem? {
        plan.profile.usualItemID.map { model.item($0) }
    }

    // Loyal Regular: recognition, no discount.
    @ViewBuilder private var streak: some View {
        let weeks = plan.profile.streakWeeks
        let next = plan.profile.nextStreakMilestone
        Eyebrow("REGULAR · THANKS FOR COMING BACK")
        HStack(spacing: 12) {
            Text("\(weeks)")
                .font(Theme.title(.title3))
                .foregroundStyle(Theme.brown)
                .frame(width: 46, height: 46)
                .background(Theme.yellow, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(weeks > 0 ? "\(Phrase.weeks(weeks)) in a row" : "Good to see you again")
                    .font(.subheadline.weight(.bold))
                Text("\(Phrase.weeks(next - weeks)) more to your \(next)-week badge")
                    .font(.caption)
                    .foregroundStyle(Theme.mute)
            }
        }
        ProgressView(value: Double(weeks), total: Double(next)).tint(Theme.yellow)
        if let usual = usualItem {
            Button("Order my usual · \(usual.name)") { model.orderUsual() }
                .buttonStyle(PrimaryButtonStyle())
        }
    }

    // Curious Regular: first access to new dishes.
    @ViewBuilder private var firstTaste: some View {
        Eyebrow("FIRST TASTE · BEFORE EVERYONE ELSE")
        Text(plan.dishes.isEmpty ? "You've tried everything new" : "New dishes you haven't tried")
            .font(Theme.heading(.title3))
        if plan.dishes.isEmpty {
            Text("You'll hear first when the next new dish arrives.")
                .font(.subheadline)
                .foregroundStyle(Theme.mute)
        }
        ForEach(plan.dishes) { dish in
            DishRow(item: dish)
        }
        if let offer = plan.offers.first, let dishID = offer.itemID {
            Label("\(offer.title) on \(model.item(dishID).name) is in your wallet", systemImage: "ticket")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.green)
        }
    }

    // Occasional Habitual: the usual order at the usual time.
    @ViewBuilder private var usual: some View {
        let profile = plan.profile
        let lines = profile.usualLines
        Eyebrow(usualEyebrow(profile))
        if let item = usualItem {
            HStack(spacing: 12) {
                ItemTile(item: item)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.name).font(.subheadline.weight(.bold))
                    Text(lines.map { model.item($0.itemID).zh }.joined(separator: " · "))
                        .font(.caption)
                        .foregroundStyle(Theme.mute)
                }
                Spacer(minLength: 0)
                Text(Money.format(lines.reduce(0.0) { $0 + model.item($1.itemID).price * Double($1.quantity) }))
                    .font(Theme.heading())
            }
        }
        Button("Order again · 1 tap") { model.orderUsual() }
            .buttonStyle(PrimaryButtonStyle())
    }

    private func usualEyebrow(_ profile: BehaviourProfile) -> String {
        guard let minute = profile.usualMinuteOfDay else { return "YOUR USUAL" }
        if let day = profile.usualWeekday {
            return "YOUR USUAL · \(Phrase.weekdayPlural(day).uppercased()) AROUND \(Phrase.time(minute))"
        }
        return "YOUR USUAL · AROUND \(Phrase.time(minute))"
    }

    // Occasional Explorer: limited drops first.
    @ViewBuilder private var drops: some View {
        Eyebrow("LIMITED DROP · EXPLORERS FIRST")
        Text("1968 Baked Pork Chop Rice").font(Theme.title(.title3))
        HStack(spacing: 4) {
            Text("Drops Sat 11:00 ·")
            DropCountdown().fontWeight(.bold)
        }
        .font(.footnote)
        .foregroundStyle(Theme.brownSoft)
        Text("You can reserve one before it opens to everyone. 150 per store per day.")
            .font(.subheadline)
            .foregroundStyle(Theme.mute)
        HStack(spacing: 10) {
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
            Eyebrow("NEW SINCE YOUR LAST VISIT")
            Text("Something new we think you'll like").font(Theme.heading(.title3))
            if let dish = plan.winBackDish {
                DishRow(item: dish)
            }
            NoteRow(systemImage: "tag.slash", text: "No coupon. Just something new.", tint: Theme.mute)
        case 2:
            Eyebrow("ON US")
            Text("A free drink upgrade").font(Theme.heading(.title3))
            Text("It's in your wallet for your next order over $40.")
                .font(.subheadline)
                .foregroundStyle(Theme.mute)
            if let offer = plan.offers.first {
                Button("Order with my free upgrade") { model.useOffer(offer.id) }
                    .buttonStyle(PrimaryButtonStyle())
            }
        default:
            Eyebrow("WELCOME BACK")
            Text("$8 off your next order").font(Theme.heading(.title3))
            Text("It's in your wallet for any order over $40.")
                .font(.subheadline)
                .foregroundStyle(Theme.mute)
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
            VStack(alignment: .leading, spacing: 8) {
                Eyebrow("CLUB 100")
                Text("Sign in for your usual order and member offers").font(Theme.heading(.title3))
                Text("Guest orders stay saved on this phone, and they're never used to personalise anything.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.mute)
                Button("Sign in") { model.push(.signIn) }
                    .buttonStyle(PrimaryButtonStyle())
            }
            .card()
        } else if !model.settings.personalisedPicks {
            VStack(alignment: .leading, spacing: 8) {
                Eyebrow("PERSONALISATION IS OFF")
                Text("Home looks the same for everyone").font(Theme.heading(.title3))
                Text("Nothing here is based on your orders. They're still saved in Orders.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.mute)
                Button("Change in Privacy") { model.push(.privacy) }
                    .buttonStyle(SecondaryButtonStyle())
            }
            .card()
            .solutionTag("S1 · Switched off means off")
        } else {
            VStack(alignment: .leading, spacing: 8) {
                Eyebrow("GETTING TO KNOW YOU")
                Text("Home fits how you order after 3 visits").font(Theme.heading(.title3))
                Text("Until then, here's what's popular.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.mute)
            }
            .card()
        }
    }
}

// MARK: - Small cards

/// A dish with its price, stock and an add button.
struct DishRow: View {
    let item: MenuItem

    var body: some View {
        HStack(spacing: 12) {
            ItemTile(item: item, size: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name).font(.subheadline.weight(.bold))
                Text(item.zh).font(.caption).foregroundStyle(Theme.mute)
                HStack(spacing: 6) {
                    Text(Money.format(item.price)).font(.subheadline.weight(.bold))
                    if item.isNew {
                        Pill(text: "New")
                    }
                    if let left = item.stockLimit {
                        Pill(text: "Only \(left) left", tone: .warn)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            QuantityControl(itemID: item.id)
        }
    }
}

struct LiveOrderCard: View {
    @Environment(AppModel.self) private var model
    let order: Order

    var body: some View {
        Button { model.push(.order(order.id)) } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Eyebrow(order.stageTitle.uppercased(), color: Theme.green)
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(order.id).font(Theme.title())
                        Text("\(model.branch(order.branchID).zh) · \(order.mode.title)").font(.caption).foregroundStyle(Theme.mute)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(Theme.mute)
            }
            .card()
        }
        .buttonStyle(.plain)
        .fixTag("FIX · Live order pinned to Home")
    }
}

struct PickCard: View {
    @Environment(AppModel.self) private var model
    let pick: Pick

    var body: some View {
        let item = model.item(pick.itemID)
        VStack(alignment: .leading, spacing: 6) {
            ItemTile(item: item, size: 84, stretches: true)
            Text(item.name)
                .font(.footnote.weight(.bold))
                .lineLimit(2, reservesSpace: true)
            Group {
                if pick.isPersonal {
                    Label(pick.reason, systemImage: "sparkles")
                } else {
                    Text(pick.reason)
                }
            }
            .font(.caption2)
            .foregroundStyle(pick.isPersonal ? Theme.brownSoft : Theme.mute)
            .lineLimit(2, reservesSpace: true)
            HStack {
                Text(Money.format(item.price)).font(.subheadline.weight(.bold))
                Spacer(minLength: 4)
                QuantityControl(itemID: item.id)
            }
        }
        .padding(10)
        .frame(width: 164)
        .background(.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.line))
    }
}
