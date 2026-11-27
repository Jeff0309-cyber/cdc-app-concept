import SwiftUI

/// Group lunch: one person shares a link, colleagues each pick a dish and pay their own way,
/// and the kitchen gets one ticket with one pickup slot. The organiser sees who has paid.
struct GroupLunchView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Group {
            if let lines = model.groupLines {
                content(lines)
            } else {
                ContentUnavailableView {
                    Label("No group order", systemImage: "person.3")
                } description: {
                    Text("Start one and share the link with your colleagues.")
                } actions: {
                    Button("Start a group lunch") { model.startGroupLunch() }
                        .buttonStyle(SmallButtonStyle(filled: true))
                }
            }
        }
        .screenBackground()
        .navigationTitle("Group lunch")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
    }

    private func content(_ lines: [GroupLine]) -> some View {
        @Bindable var model = model
        let slot = model.asapSlot?.label ?? "the next free slot"
        let mine = model.item(model.groupMyItemID)
        let others = lines.reduce(0.0) { $0 + model.item($1.itemID).price }
        return ScrollView {
            VStack(alignment: .leading, spacing: Space.l) {
                VStack(alignment: .leading, spacing: Space.s) {
                    Text("One ticket, one pickup").font(Theme.title(.title3))
                    Text("Everyone's dish is made together, ready by \(slot) at \(model.branch.zh).")
                        .font(.subheadline)
                        .foregroundStyle(Color.textSecondary)
                    ShareLink(item: "Join my Café de Coral group lunch at \(model.branch.zh): pick your dish and pay in the app before 12:15.") {
                        Label("Share the link", systemImage: "square.and.arrow.up")
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }
                .brandCard()

                VStack(alignment: .leading, spacing: Space.s) {
                    SectionHeader("Who's in · \(lines.count + 1)")
                    VStack(spacing: Space.s) {
                        HStack(spacing: Space.s) {
                            avatar("You")
                            VStack(alignment: .leading, spacing: 1) {
                                Text("You · organiser").font(.subheadline.weight(.semibold))
                                Menu {
                                    ForEach(model.menu.filter { $0.category.isMain && !$0.isSoldOut }) { item in
                                        Button("\(item.name) · \(Money.format(item.price))") { model.groupMyItemID = item.id }
                                    }
                                } label: {
                                    Label(mine.name, systemImage: "chevron.up.chevron.down")
                                        .font(.caption)
                                        .labelStyle(.titleAndIcon)
                                }
                            }
                            Spacer()
                            Text(Money.format(mine.price)).font(.subheadline.weight(.semibold)).monospacedDigit()
                        }
                        ForEach(lines) { line in
                            colleagueRow(line)
                        }
                    }
                    .brandCard()
                    if lines.count < SampleData.groupColleagues.count {
                        Button("Demo: a colleague opens the link", systemImage: "person.badge.plus") { model.colleagueJoins() }
                            .buttonStyle(GhostButtonStyle())
                    }
                }

                VStack(alignment: .leading, spacing: Space.s) {
                    Toggle(isOn: $model.groupCompanyAccount) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Pay with the company account").font(.subheadline.weight(.semibold))
                            Text("One receipt for the expense claim. Colleagues don't pay.")
                                .font(.caption)
                                .foregroundStyle(Color.textSecondary)
                        }
                    }
                    .tint(.success)
                    HStack {
                        Text(model.groupCompanyAccount ? "Company pays" : "You pay for your dish")
                        Spacer()
                        Text(Money.format(model.groupCompanyAccount ? mine.price + others : mine.price)).monospacedDigit()
                    }
                    .font(Theme.heading())
                    .padding(.top, Space.xs)
                    Text("Group total \(Money.format(mine.price + others))")
                        .font(.caption)
                        .foregroundStyle(Color.textSecondary)
                }
                .brandCard()
            }
            .padding(Space.m)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 4) {
                Button("Send one ticket to the kitchen") { model.sendGroupOrder() }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(!model.groupIsReady)
                if !model.groupIsReady {
                    Text(lines.isEmpty ? "Waiting for colleagues to join" : "Waiting for everyone to pay, or use the company account")
                        .font(.caption)
                        .foregroundStyle(Color.textSecondary)
                }
            }
            .padding(.horizontal, Space.m)
            .padding(.vertical, 10)
            .background(Color.canvas.opacity(0.97))
        }
    }

    private func colleagueRow(_ line: GroupLine) -> some View {
        let item = model.item(line.itemID)
        let covered = model.groupCompanyAccount
        return HStack(spacing: Space.s) {
            avatar(String(line.name.prefix(1)))
            VStack(alignment: .leading, spacing: 1) {
                Text(line.name).font(.subheadline.weight(.semibold))
                Text(item.name).font(.caption).foregroundStyle(Color.textSecondary).lineLimit(1)
            }
            Spacer(minLength: 4)
            if covered {
                Pill(text: "Company", tone: .neutral)
            } else if line.paid {
                Pill(text: "Paid · \(line.paidWith ?? "")", systemImage: "checkmark", tone: .ok)
            } else {
                Menu {
                    Button("Send a reminder", systemImage: "bell") { model.flash("Reminder sent to \(line.name)") }
                    Button("Demo: \(line.name) pays", systemImage: "checkmark.circle") { model.colleaguePays(line.name) }
                } label: {
                    Pill(text: "Not paid yet", tone: .warn)
                        .frame(minHeight: Touch.minimum)
                }
            }
        }
    }

    private func avatar(_ text: String) -> some View {
        Text(text)
            .font(.caption.weight(.bold))
            .foregroundStyle(Color.brandPrimary)
            .frame(width: 40, height: 40)
            .background(Color.brandSoft, in: Circle())
    }
}
