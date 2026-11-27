import SwiftUI

/// Responsible-AI controls from the deck. Each switch really changes what the app does with the member's orders.
struct PrivacyView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 14) {
                    Toggle(isOn: model.settingBinding(\.personalisedPicks)) {
                        rowLabel("Personalise with my orders",
                                 "Your usual, streaks, picks and offers. Off: Home is the same for everyone.")
                    }
                    Divider()
                    Toggle(isOn: model.settingBinding(\.offerMessages)) {
                        rowLabel("Offer messages", "Messages in your Inbox. Off: no messages at all.")
                    }
                    Divider()
                    VStack(alignment: .leading, spacing: 8) {
                        rowLabel("Messages per week, at most", "We'll never send more than this")
                        Picker("Messages per week", selection: model.settingBinding(\.weeklyMessageCap)) {
                            ForEach(1...3, id: \.self) { count in
                                Text("\(count)").tag(count)
                            }
                        }
                        .pickerStyle(.segmented)
                        .disabled(!model.settings.offerMessages)
                    }
                }
                .tint(Color.success)
                .brandCard()
                .solutionTag("S1 · Responsible AI controls (PDPO)")

                NoteRow(systemImage: "tray.full",
                        text: "Your orders are always saved in Orders, whatever you choose here. These switches decide whether we use them.")

                VStack(spacing: 0) {
                    Button { model.flash("A copy of your data will be emailed within 7 days") } label: {
                        row("Download my data")
                    }
                    Divider()
                    Button { model.flash("Request received. Your personal data will be deleted within 30 days") } label: {
                        row("Delete my personal data")
                    }
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 14)
                .brandCard(padding: 0)

                NoteRow(systemImage: "lock.shield", text: "Personalisation is opt-in. We never sell your data.")
            }
            .padding(Space.m)
        }
        .screenBackground()
        .navigationTitle("Privacy and messages")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func rowLabel(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.subheadline.weight(.semibold))
            Text(detail).font(.caption).foregroundStyle(Color.textSecondary)
        }
    }

    private func row(_ title: String) -> some View {
        HStack {
            Text(title).font(.subheadline)
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(Color.textSecondary)
        }
        .padding(.vertical, 13)
        .contentShape(Rectangle())
    }
}
