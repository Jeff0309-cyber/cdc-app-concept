import SwiftUI

/// Me: a Club 100 panel, then grouped lists (Account, Wallet and Club 100, Privacy, Help),
/// with the pitch demo last and set apart in neutral grey.
struct MeView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.l) {
                header
                group("Wallet and Club 100") {
                    MeRow(title: "Wallet and points history", systemImage: "wallet.pass", route: .wallet,
                          detail: model.isSignedIn ? "\(model.walletCoupons.count) coupon\(model.walletCoupons.count == 1 ? "" : "s")" : nil)
                    MeRow(title: "Inbox", systemImage: "envelope", route: .inbox)
                }
                group("Privacy") {
                    MeRow(title: "Privacy and messages", systemImage: "lock.shield", route: .privacy)
                }
                group("Help") {
                    MeRow(title: "You said, we fixed", systemImage: "checkmark.seal", route: .fixed)
                    Toggle(isOn: model.binding(\.easyMode)) {
                        Label {
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Easy Mode")
                                Text("Bigger text and buttons").font(.caption).foregroundStyle(Color.textSecondary)
                            }
                        } icon: {
                            Image(systemName: "textformat.size")
                        }
                    }
                    .tint(.success)
                    .frame(minHeight: Touch.minimum)
                    Button { model.flash("Traditional Chinese is next on the plan: every screen, through a String Catalog.") } label: {
                        HStack {
                            Label("Language", systemImage: "globe")
                            Spacer()
                            Text("English · 繁體中文 next").font(.subheadline).foregroundStyle(Color.textSecondary)
                        }
                        .frame(minHeight: Touch.minimum)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                if model.isSignedIn {
                    group("Account") {
                        HStack {
                            Label("+852 •••• \(model.customer.phoneTail)", systemImage: "phone")
                            Spacer()
                            Text("Phone only").font(.subheadline).foregroundStyle(Color.textSecondary)
                        }
                        .frame(minHeight: Touch.minimum)
                        Button { model.signOut() } label: {
                            Label("Sign out", systemImage: "rectangle.portrait.and.arrow.right")
                                .foregroundStyle(Color.error)
                                .frame(maxWidth: .infinity, minHeight: Touch.minimum, alignment: .leading)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                pitchCard
            }
            .padding(Space.m)
            .padding(.bottom, 72)
        }
        .screenBackground()
        .navigationTitle("Me")
    }

    @ViewBuilder private var header: some View {
        if model.isSignedIn {
            NavigationLink(value: Route.wallet) {
                ClubPanel(name: model.customer.name, points: model.points, nextRewardAt: model.nextRewardAt,
                          nextReward: model.nextRewardName,
                          footnote: model.pendingPoints > 0 ? "\(model.pendingPoints) pts on the way" : nil)
            }
            .buttonStyle(PressScale())
        } else {
            NavigationLink(value: Route.signIn) {
                HStack(spacing: 12) {
                    Image(systemName: "person.crop.circle.badge.plus")
                        .font(.title)
                        .foregroundStyle(Color.brandPrimary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("You're ordering as a guest").font(Theme.heading()).foregroundStyle(Color.textPrimary)
                        Text("Join Club 100 with just your phone number").font(.footnote).foregroundStyle(Color.textSecondary)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").foregroundStyle(Color.textSecondary)
                }
                .brandCard()
            }
            .buttonStyle(PressScale())
        }
    }

    private func group<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            SectionHeader(title)
            VStack(alignment: .leading, spacing: Space.xs) {
                content()
            }
            .font(.body)
            .foregroundStyle(Color.textPrimary)
            .brandCard(padding: 12)
        }
    }

    private var pitchCard: some View {
        @Bindable var model = model
        return VStack(alignment: .leading, spacing: Space.s) {
            Text("Pitch demo · Team 26210").font(Theme.heading()).foregroundStyle(Color.textPrimary)
            Text("Tools for the presentation. They aren't part of the app.")
                .font(.footnote)
                .foregroundStyle(Color.textSecondary)
            Toggle("Show fixes (r1, S1 dots)", isOn: $model.showFixTags)
            Toggle("Payment hangs next time", isOn: $model.simulatePaymentHang)
            Toggle("Lunch-rush outage", isOn: model.outageBinding)
            HStack(spacing: Space.s) {
                NavigationLink(value: Route.engine) { Text("Behaviour engine") }
                    .buttonStyle(SecondaryButtonStyle())
                NavigationLink(value: Route.kitchen) { Text("Kitchen screen") }
                    .buttonStyle(SecondaryButtonStyle())
            }
            Button("Review → fix map") { model.showFixMap = true }
                .buttonStyle(GhostButtonStyle())
        }
        .font(.subheadline)
        .tint(.pitchSolution)
        .pitchCard()
    }
}

struct MeRow: View {
    let title: String
    let systemImage: String
    let route: Route
    var detail: String?

    var body: some View {
        NavigationLink(value: route) {
            HStack {
                Label(title, systemImage: systemImage)
                Spacer()
                if let detail {
                    Text(detail).font(.subheadline).foregroundStyle(Color.textSecondary)
                }
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.textSecondary)
            }
            .frame(minHeight: Touch.minimum)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
