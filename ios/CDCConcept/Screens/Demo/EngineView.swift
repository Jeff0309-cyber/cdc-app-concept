import SwiftUI

/// For the judges: what the app recorded about a member, and how Solution 1 turns that into a decision.
struct EngineView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text("How Solution 1 decides what each member sees. Every number here comes from the orders recorded on this phone.")
                        .font(.subheadline)
                        .foregroundStyle(Color.textSecondary)
                    customerPicker
                    SectionLabel("Simulated date")
                    clock
                    details
                    SectionLabel("Recorded orders").id("orders")
                    ordersCard
                    Button("Reset demo data", role: .destructive) { model.resetDemo() }
                        .buttonStyle(SecondaryButtonStyle())
                        .padding(.top, 6)
                    Text("These are simple rules running on the phone. In production they'd be replaced by trained churn and uplift models, using Club 100's order history and a holdout group.")
                        .font(.caption)
                        .foregroundStyle(Color.textSecondary)
                }
                .padding(Space.m)
            }
            .task {
                // `-engineSection segment` (or recorded, drift, decision, orders) opens the screen at that section.
                guard let section = UserDefaults.standard.string(forKey: "engineSection") else { return }
                try? await Task.sleep(for: .milliseconds(300))
                proxy.scrollTo(section, anchor: .top)
            }
        }
        .screenBackground()
        .navigationTitle("Behaviour engine")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Customer

    private var customerPicker: some View {
        let label = model.segmentLabel(for: model.customerID)
        return VStack(alignment: .leading, spacing: 10) {
            Picker("Sample customer", selection: Binding(get: { model.customerID }, set: { model.switchCustomer($0) })) {
                ForEach(SampleData.customers) { customer in
                    Text(customer.name).tag(customer.id)
                }
            }
            .pickerStyle(.segmented)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(model.customer.name).font(.headline)
                Pill(text: label, tone: label.hasPrefix("Drifting") ? .warn : .neutral)
            }
            Text(model.customer.story)
                .font(.caption)
                .foregroundStyle(Color.textSecondary)
        }
        .pitchCard()
    }

    // MARK: - Time

    private var clock: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(model.now.formatted(.dateTime.weekday(.wide).day().month(.wide))).font(.headline)
                if model.dayOffset > 0 {
                    Pill(text: "+\(model.dayOffset) days", tone: .warn)
                }
            }
            Text("Move time on to see what happens when nobody visits. Nothing is ordered in between.")
                .font(.caption)
                .foregroundStyle(Color.textSecondary)
            HStack(spacing: 10) {
                Button("+2 weeks") { model.skipTwoWeeks() }
                    .buttonStyle(PrimaryButtonStyle())
                if model.dayOffset > 0 {
                    Button("Back to today") { model.backToToday() }
                        .buttonStyle(SecondaryButtonStyle())
                }
            }
        }
        .pitchCard()
    }

    // MARK: - The decision, step by step

    @ViewBuilder private var details: some View {
        if !model.isSignedIn {
            notice("Signed out. Guests aren't profiled, and guest orders are never used to personalise anything.")
        } else if !model.settings.personalisedPicks {
            notice("\(model.customer.name) has switched personalisation off, so the app builds no profile and no segment. Orders are still recorded below, for the Orders tab only.")
                .solutionTag("S1 · Switched off means off")
        } else {
            let profile = model.profile
            if let segment = profile.segment, let gap = profile.usualGapDays {
                SectionLabel("What the app recorded").id("recorded")
                recorded(profile, gap: gap)
                SectionLabel("Segment").id("segment")
                segmentCard(profile, segment: segment, gap: gap)
                SectionLabel("Drifting?").id("drift")
                driftCard(profile, gap: gap)
                if let plan = model.plan {
                    SectionLabel("Decision").id("decision")
                    decision(plan)
                }
            } else {
                notice("Only \(profile.visitCount) visits so far. The engine waits for \(BehaviourRules.minimumVisits) before it decides anything.")
            }
        }
    }

    private func notice(_ text: String) -> some View {
        Text(text)
            .font(.subheadline)
            .pitchCard()
    }

    private func recorded(_ profile: BehaviourProfile, gap: Double) -> some View {
        let recent = profile.recentCount
        let usualName = profile.usualItemID.map { model.item($0).name } ?? "None yet"
        var usualTime = "Varies"
        if let minute = profile.usualMinuteOfDay {
            usualTime = profile.usualWeekday.map { "\(Phrase.weekdayPlural($0)) around \(Phrase.time(minute))" }
                ?? "Around \(Phrase.time(minute))"
        }
        return VStack(spacing: 0) {
            fact("Visits recorded", "\(profile.visitCount)")
            Divider()
            fact("Last visit", Phrase.ago(profile.daysSinceLastVisit ?? 0))
            Divider()
            fact("Usual gap", Phrase.gap(gap))
            Divider()
            fact("Usual order", "\(usualName), \(profile.usualItemCount) of last \(recent)")
            Divider()
            fact("Different dishes", "\(profile.distinctDishes) in last \(recent)")
            Divider()
            fact("Usual time", usualTime)
            Divider()
            fact("Usual branch", profile.usualBranchID.map { model.branch($0).zh } ?? "Varies")
            Divider()
            fact("Weeks in a row", "\(profile.streakWeeks)")
            Divider()
            fact("Visits without a coupon", "\(profile.couponFreeCount) of last \(recent)")
        }
        .pitchCard(padding: 12)
    }

    private func fact(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).foregroundStyle(Color.textSecondary)
            Spacer(minLength: 12)
            Text(value).fontWeight(.semibold).multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
        .padding(.vertical, 8)
    }

    private func segmentCard(_ profile: BehaviourProfile, segment: Segment, gap: Double) -> some View {
        let recent = max(profile.recentCount, 1)
        let percent = Int((Double(profile.usualItemCount) / Double(recent) * 100).rounded())
        let usualName = profile.usualItemID.map { model.item($0).name } ?? "the top dish"
        return VStack(alignment: .leading, spacing: 12) {
            Grid(horizontalSpacing: 6, verticalSpacing: 6) {
                GridRow {
                    Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
                    gridHeader("Same order")
                    gridHeader("Tries new things")
                }
                GridRow {
                    gridHeader("Visits often")
                    cell(.loyalRegular, current: segment)
                    cell(.curiousRegular, current: segment)
                }
                GridRow {
                    gridHeader("Visits rarely")
                    cell(.occasionalHabitual, current: segment)
                    cell(.occasionalExplorer, current: segment)
                }
            }
            check(segment.visitsOften, "Visits often?",
                  "Usually \(Phrase.gap(gap)). Often means a week or less.")
            check(segment.sameOrder, "Same order?",
                  "\(usualName) in \(profile.usualItemCount) of the last \(profile.recentCount) visits (\(percent)%). Same order means 60% or more.")
            Text("Playbook: \(segment.playbook)")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color.brandPrimary)
        }
        .pitchCard()
    }

    private func gridHeader(_ text: String) -> some View {
        Text(text)
            .font(.caption2.weight(.heavy))
            .foregroundStyle(Color.textSecondary)
            .multilineTextAlignment(.center)
    }

    private func cell(_ segment: Segment, current: Segment) -> some View {
        let isCurrent = segment == current
        return Text(segment.title)
            .font(.caption.weight(.bold))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 44)
            .padding(6)
            .foregroundStyle(isCurrent ? Color.onDeep : Color.textPrimary)
            .background(isCurrent ? Color.brandDeep : Color.surface, in: RoundedRectangle(cornerRadius: Radius.input, style: .continuous))
            .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }

    private func check(_ passed: Bool, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: passed ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundStyle(passed ? Color.success : Color.textSecondary)
            VStack(alignment: .leading, spacing: 1) {
                Text("\(title) \(passed ? "Yes" : "No")").font(.subheadline.weight(.bold))
                Text(detail).font(.caption).foregroundStyle(Color.textSecondary)
            }
        }
    }

    private func driftCard(_ profile: BehaviourProfile, gap: Double) -> some View {
        let threshold = BehaviourEngine.driftThreshold(forGap: gap)
        let since = profile.daysSinceLastVisit ?? 0
        let step = profile.drift?.step ?? 0
        let stepDays = BehaviourRules.ladderStepDays
        return VStack(alignment: .leading, spacing: 12) {
            Text(profile.drift == nil ? "Not drifting" : "Drifting")
                .font(Theme.heading(.title3))
                .foregroundStyle(profile.drift == nil ? Color.success : Color.warning)
            Text("Last visit \(Phrase.ago(since)). \(model.customer.name) usually visits \(Phrase.gap(gap)), so \(Phrase.days(threshold)) without a visit counts as drifting: twice the usual gap, and never less than 14.")
                .font(.footnote)
                .foregroundStyle(Color.textSecondary)
            ladderRow(1, current: step, title: "Something new", detail: "A new dish that fits their taste. No discount.",
                      from: threshold + 1)
            ladderRow(2, current: step, title: "A small gift", detail: "A free drink upgrade, about $3.",
                      from: threshold + 1 + stepDays)
            ladderRow(3, current: step, title: "A discount", detail: "$8 off, only if the gift didn't work either.",
                      from: threshold + 1 + stepDays * 2)
            if let next = profile.drift?.daysToNextStep {
                Text("Next step in \(Phrase.days(next)) if there's still no visit.")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.warning)
            }
        }
        .pitchCard()
    }

    private func ladderRow(_ number: Int, current: Int, title: String, detail: String, from day: Int) -> some View {
        let isNow = number == current
        let isPast = number < current
        return HStack(alignment: .top, spacing: 10) {
            Text("\(number)")
                .font(.subheadline.weight(.heavy))
                .foregroundStyle(isNow ? Color.onDeep : isPast ? Color.surface : Color.textSecondary)
                .frame(width: 28, height: 28)
                .background(isNow ? Color.brandDeep : (isPast ? Color.textSecondary : Color.surface), in: Circle())
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.subheadline.weight(.bold))
                Text("\(detail) From day \(day) without a visit.")
                    .font(.caption)
                    .foregroundStyle(Color.textSecondary)
            }
            Spacer(minLength: 0)
            if isNow {
                Pill(text: "Now", tone: .warn)
            }
        }
    }

    private func decision(_ plan: EnginePlan) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label {
                Text(plan.action)
            } icon: {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.success)
            }
            Label {
                Text(plan.withheld)
            } icon: {
                Image(systemName: "hand.raised.fill").foregroundStyle(Color.warning)
            }
            if !plan.offers.isEmpty {
                Text("In the wallet: " + plan.offers.map(\.title).joined(separator: ", "))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.brandPrimary)
            }
            Text("Told to \(model.customer.name) under “Why am I seeing this?”: “\(plan.why)”")
                .font(.footnote)
                .italic()
                .foregroundStyle(Color.textSecondary)
            Button("See \(model.customer.name)'s Home") { model.open(.home) }
                .buttonStyle(SmallButtonStyle())
        }
        .font(.subheadline)
        .pitchCard()
        .solutionTag(plan.pitchTag)
    }

    // MARK: - The record itself

    private var ordersCard: some View {
        let orders = model.memberOrders.filter { $0.status != .awaitingPayment }.sorted { $0.placedAt > $1.placedAt }
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(orders.prefix(10)) { order in
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text(order.placedAt.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute()))
                            .font(.caption.weight(.bold))
                        Spacer()
                        Text("\(model.branch(order.branchID).zh) · \(order.mode.title)")
                            .font(.caption)
                            .foregroundStyle(Color.textSecondary)
                    }
                    Text(order.lines.map { "\($0.quantity) × \(model.item($0.itemID).name)" }.joined(separator: ", "))
                        .font(.footnote)
                    if let coupon = order.couponTitle {
                        Label(coupon, systemImage: "ticket")
                            .font(.caption)
                            .foregroundStyle(Color.brandPrimary)
                    }
                }
                .padding(.vertical, 8)
                Divider()
            }
            Text(orders.isEmpty
                 ? "No orders recorded yet."
                 : "Showing \(min(10, orders.count)) of \(orders.count). Each records the time, day, branch, items and any coupon used, and is kept on the phone between launches.")
                .font(.caption)
                .foregroundStyle(Color.textSecondary)
                .padding(.top, 8)
        }
        .pitchCard(padding: 12)
    }
}

