import SwiftUI

/// Messages chosen by the behaviour engine, cut to the member's weekly limit.
struct InboxView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let inbox = model.inbox
        let cap = model.settings.weeklyMessageCap
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if !model.isSignedIn {
                    notice(title: "Sign in to get member messages",
                           detail: "Guests don't get messages, and guest orders are never used to personalise anything.",
                           button: "Sign in") { model.push(.signIn) }
                } else if !model.settings.offerMessages {
                    notice(title: "Offer messages are off",
                           detail: "You won't get any messages. Your orders are still saved in Orders.",
                           button: "Change in Privacy") { model.push(.privacy) }
                        .solutionTag("S1 · Switched off means off")
                } else {
                    SectionLabel("This week")
                    VStack(spacing: 12) {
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
                            .fontWeight(.bold)
                            .foregroundStyle(Theme.brownSoft)
                    }
                    .font(.caption)
                    .foregroundStyle(Theme.green)
                    if !inbox.earlier.isEmpty {
                        SectionLabel("Earlier steps")
                        VStack(spacing: 12) {
                            ForEach(inbox.earlier) { item in
                                InboxMessageCard(item: item)
                            }
                        }
                        .solutionTag("S1 · Win-back ladder: new dish → gift → discount last")
                    }
                }
            }
            .padding(Theme.gutter)
        }
        .screenBackground()
        .navigationTitle("Inbox")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func notice(title: String, detail: String, button: String, action: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(Theme.heading(.title3))
            Text(detail).font(.subheadline).foregroundStyle(Theme.mute)
            Button(button, action: action)
                .buttonStyle(SmallButtonStyle())
        }
        .card()
    }
}

struct InboxMessageCard: View {
    @Environment(AppModel.self) private var model
    let item: InboxItem
    @State private var showWhy = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Eyebrow(item.eyebrow)
            Text(item.title).font(.headline)
            Text(item.body).font(.subheadline).foregroundStyle(Theme.mute)
            if let note = item.sentNote {
                Label(note, systemImage: "clock.arrow.circlepath")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.warn)
            }
            if let title = item.actionTitle, let action = item.action {
                Button(title) { perform(action) }
                    .buttonStyle(SmallButtonStyle())
            }
            DisclosureGroup("Why am I seeing this?", isExpanded: $showWhy) {
                Text(item.why)
                    .font(.footnote)
                    .foregroundStyle(Theme.mute)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 6)
            }
            .font(.footnote.weight(.semibold))
            .tint(Theme.brownSoft)
            .padding(.top, 4)
        }
        .card()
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
