import SwiftUI

/// Responsible-AI controls from the deck: opt-in personalisation, a weekly message cap, and data rights under the PDPO.
struct PrivacyView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 14) {
                    Toggle(isOn: model.binding(\.personalisedPicks)) {
                        rowLabel("Personalised picks", "Uses only your order history in this account")
                    }
                    Divider()
                    Toggle(isOn: model.binding(\.pushOffers)) {
                        rowLabel("Offers by notification", "Opt-in, never by SMS")
                    }
                    Divider()
                    VStack(alignment: .leading, spacing: 8) {
                        rowLabel("Messages per week, at most", "We'll never send more than this")
                        Picker("Messages per week", selection: model.binding(\.weeklyMessageCap)) {
                            ForEach(1...3, id: \.self) { count in
                                Text("\(count)").tag(count)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                }
                .tint(Theme.green)
                .card()
                .solutionTag("S1 · Responsible AI controls (PDPO)")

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
                .card(padding: 0)

                NoteRow(systemImage: "lock.shield", text: "Personalisation is opt-in. We never sell your data.")
            }
            .padding(Theme.gutter)
        }
        .screenBackground()
        .navigationTitle("Privacy and messages")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func rowLabel(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.subheadline.weight(.semibold))
            Text(detail).font(.caption).foregroundStyle(Theme.mute)
        }
    }

    private func row(_ title: String) -> some View {
        HStack {
            Text(title).font(.subheadline)
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(Theme.mute)
        }
        .padding(.vertical, 13)
        .contentShape(Rectangle())
    }
}
