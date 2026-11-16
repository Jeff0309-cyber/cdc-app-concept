import SwiftUI

/// Solution 1's win-back ladder: something new first, then a small gift, and a discount only as a last resort.
struct InboxView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                VStack(spacing: 12) {
                    InboxMessage(eyebrow: "NEW FOR YOU",
                                 title: "Teriyaki Eel & Chicken Baked Rice is here",
                                 message: "You order baked rice most weeks, so we wanted you to hear about it first.",
                                 why: "Step 1 of 3: something new that matches what you usually order. We try this before any discount.") {
                        Button("Add to order") { model.addAndOpenMenu("p3") }
                            .buttonStyle(SmallButtonStyle())
                    }
                    InboxMessage(eyebrow: "ON US",
                                 title: "Free drink upgrade this week",
                                 message: "Already in your wallet. Works with any set.",
                                 why: "Step 2 of 3: a small gift. A discount only comes later, and only if it's needed.") {
                        Button("View coupon") { model.push(.wallet) }
                            .buttonStyle(SmallButtonStyle(filled: false))
                    }
                }
                .solutionTag("S1 · Win-back ladder: new item → gift → discount last")
                HStack(spacing: 6) {
                    Image(systemName: "lock.shield")
                    Text("At most \(model.weeklyMessageCap) message\(model.weeklyMessageCap == 1 ? "" : "s") a week.")
                    Button("Change") { model.push(.privacy) }
                        .fontWeight(.bold)
                        .foregroundStyle(Theme.brownSoft)
                }
                .font(.caption)
                .foregroundStyle(Theme.green)
            }
            .padding(Theme.gutter)
        }
        .screenBackground()
        .navigationTitle("Inbox")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct InboxMessage<Action: View>: View {
    let eyebrow: String
    let title: String
    let message: String
    let why: String
    @ViewBuilder var action: () -> Action
    @State private var showWhy = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Eyebrow(eyebrow)
            Text(title).font(.headline)
            Text(message).font(.subheadline).foregroundStyle(Theme.mute)
            action()
            DisclosureGroup("Why am I seeing this?", isExpanded: $showWhy) {
                Text(why)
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
    }
}
