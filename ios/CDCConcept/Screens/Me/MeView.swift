import SwiftUI

struct MeView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                profile
                HStack(spacing: 10) {
                    statTile(value: model.points.formatted(), label: "points")
                    statTile(value: "\(model.walletCoupons.count)", label: "coupons")
                }
                settings
                pitchCard
            }
            .padding(Theme.gutter)
        }
        .screenBackground()
        .navigationTitle("Me")
    }

    @ViewBuilder private var profile: some View {
        if model.isSignedIn {
            HStack(spacing: 12) {
                avatar(String(model.customer.name.prefix(1)))
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(model.customer.name) · Club 100 member").font(.headline)
                    Text("+852 •••• \(model.customer.phoneTail) · signed in with phone only").font(.caption).foregroundStyle(Theme.mute)
                }
            }
            .card()
        } else {
            NavigationLink(value: Route.signIn) {
                HStack(spacing: 12) {
                    avatar("?")
                    VStack(alignment: .leading, spacing: 2) {
                        Text("You're ordering as a guest").font(.headline)
                        Text("Sign in with just your phone number →").font(.caption).foregroundStyle(Theme.mute)
                    }
                }
                .card()
            }
            .buttonStyle(.plain)
        }
    }

    private func avatar(_ letter: String) -> some View {
        Text(letter)
            .font(Theme.title(.title3))
            .foregroundStyle(Theme.brown)
            .frame(width: 48, height: 48)
            .background(Theme.yellow, in: Circle())
    }

    private func statTile(value: String, label: String) -> some View {
        NavigationLink(value: Route.wallet) {
            VStack(alignment: .leading, spacing: 2) {
                Text(value).font(Theme.title())
                Text(label).font(.caption).foregroundStyle(Theme.mute)
            }
            .card()
        }
        .buttonStyle(.plain)
    }

    private var settings: some View {
        VStack(spacing: 0) {
            MeRow(title: "Wallet and points history", systemImage: "wallet.pass", route: .wallet)
            Divider()
            MeRow(title: "Inbox", systemImage: "envelope", route: .inbox)
            Divider()
            MeRow(title: "Privacy and messages", systemImage: "lock.shield", route: .privacy)
            Divider()
            MeRow(title: "You said, we fixed", systemImage: "checkmark.seal", route: .fixed)
            Divider()
            Toggle(isOn: model.binding(\.easyMode)) {
                Label {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Easy Mode")
                        Text("Bigger text and buttons").font(.caption).foregroundStyle(Theme.mute)
                    }
                } icon: {
                    Image(systemName: "textformat.size")
                }
            }
            .tint(Theme.green)
            .padding(.vertical, 10)
            Divider()
            Button { model.flash("The language switches instantly, with no reload") } label: {
                HStack {
                    Label("Language", systemImage: "globe")
                    Spacer()
                    Text("EN · 繁").font(.subheadline.weight(.bold)).foregroundStyle(Theme.mute)
                }
                .padding(.vertical, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if model.isSignedIn {
                Divider()
                Button { model.signOut() } label: {
                    Label("Sign out", systemImage: "rectangle.portrait.and.arrow.right")
                        .foregroundStyle(Theme.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 12)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .card(padding: 0)
    }

    private var pitchCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Eyebrow("PITCH DEMO · TEAM 26210")
            Toggle("Show fix tags and pitch controls", isOn: model.binding(\.showFixTags))
            Toggle("Simulate a payment hang", isOn: model.binding(\.simulatePaymentHang))
            NavigationLink(value: Route.engine) {
                Label("Open the behaviour engine", systemImage: "gearshape.2")
            }
            .buttonStyle(PrimaryButtonStyle())
            Button("Open the review → fix map") { model.showFixMap = true }
                .buttonStyle(SecondaryButtonStyle())
        }
        .font(.subheadline)
        .tint(Theme.green)
        .card()
    }
}

struct MeRow: View {
    let title: String
    let systemImage: String
    let route: Route

    var body: some View {
        NavigationLink(value: route) {
            HStack {
                Label(title, systemImage: systemImage)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.mute)
            }
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
