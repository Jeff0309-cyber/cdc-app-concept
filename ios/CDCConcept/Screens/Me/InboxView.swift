import SwiftUI

/// Messages chosen by the behaviour engine, cut to the member's weekly limit.
struct InboxView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let inbox = model.inbox
        let cap = model.settings.weeklyMessageCap
        ScrollView {
            VStack(alignment: .leading, spacing: Space.m) {
                if model.simulateOutage && model.isSignedIn {
                    VStack(alignment: .leading, spacing: Space.s) {
                        Label("Messages are queued", systemImage: "clock.arrow.circlepath")
                            .font(Theme.heading())
                            .foregroundStyle(Color.warning)
                        Text("The message service is down for a moment. Nothing is lost: messages arrive once it's back, and ordering still works.")
                            .font(.subheadline)
                            .foregroundStyle(Color.textPrimary)
                        PlaceholderBlock(height: 14)
                        PlaceholderBlock(height: 14, width: 180)
                    }
                    .padding(Space.m)
                    .background(Color.warningSoft, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                } else if !model.isSignedIn {
                    notice(title: "Sign in to get member messages",
                           detail: "Guests don't get messages, and guest orders are never used to personalise anything.",
                           button: "Sign in") { model.push(.signIn) }
                } else if !model.settings.offerMessages {
                    notice(title: "Offer messages are off",
                           detail: "You won't get any messages. Your orders are still saved in Orders.",
                           button: "Change in Privacy") { model.push(.privacy) }
                        .solutionTag("S1 · Switched off means off")
                } else {
                    SectionHeader("This week")
                    VStack(spacing: Space.m) {
                        if inbox.thisWeek.isEmpty {
                            Text("Nothing this week. Messages only come when something fits how you order.")
                                .font(.subheadline)
                                .foregroundStyle(Color.textSecondary)
                        }
                        ForEach(inbox.thisWeek) { item in
                            InboxMessageCard(item: item)
                        }
                    }
                    .solutionTag("S1 · Chosen from your orders, at most \(cap) a week")
                    HStack(spacing: 6) {
                        Image(systemName: "lock.shield")
                        Text(inbox.heldBack > 0
                             ? "\(inbox.heldBack) more held back by your limit of \(cap) a week."
                             : "At most \(cap) message\(cap == 1 ? "" : "s") a week.")
                        Button("Change") { model.push(.privacy) }
                            .fontWeight(.semibold)
                            .foregroundStyle(Color.brandPrimary)
                    }
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
                    if !inbox.earlier.isEmpty {
                        SectionHeader("Earlier steps")
                        VStack(spacing: Space.m) {
                            ForEach(inbox.earlier) { item in
                                InboxMessageCard(item: item)
                            }
                        }
                        .solutionTag("S1 · Win-back ladder: new dish → gift → discount last")
                    }
                }
            }
            .padding(Space.m)
        }
        .screenBackground()
        .navigationTitle("Inbox")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func notice(title: String, detail: String, button: String, action: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(Theme.heading(.title3))
            Text(detail).font(.subheadline).foregroundStyle(Color.textSecondary)
            Button(button, action: action)
                .buttonStyle(SmallButtonStyle())
        }
        .brandCard()
    }
}

struct InboxMessageCard: View {
    @Environment(AppModel.self) private var model
    let item: InboxItem
    @State private var showWhy = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Eyebrow(item.eyebrow)
            Text(item.title).font(Theme.heading())
            Text(item.body).font(.subheadline).foregroundStyle(Color.textSecondary)
            if let note = item.sentNote {
                Label(note, systemImage: "clock.arrow.circlepath")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.warning)
            }
            if let title = item.actionTitle, let action = item.action {
                Button(title) { perform(action) }
                    .buttonStyle(SmallButtonStyle())
            }
            DisclosureGroup("Why am I seeing this?", isExpanded: $showWhy) {
                Text(item.why)
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 6)
            }
            .font(.footnote.weight(.semibold))
            .tint(Color.brandPrimary)
            .padding(.top, 4)
        }
        .brandCard()
        .opacity(item.sentNote == nil ? 1 : 0.8)
    }

    private func perform(_ action: InboxItem.Action) {
        switch action {
        case .addDish(let id): model.addAndOpenMenu(id)
        case .orderUsual: model.orderUsual()
        case .useOffer(let id): model.useOffer(id)
        case .openDrops: model.open(.drops)
        case .openFixed: model.push(.fixed)
        }
    }
}
