import SwiftUI

/// Points and coupons live on the account, with a full history, so an app update can't wipe them.
struct WalletView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Label("Backed up to your Club 100 account. App updates never reset your points or coupons.",
                      systemImage: "lock.shield")
                    .font(.footnote)
                    .foregroundStyle(Theme.green)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(hex: 0xEEF8F2), in: RoundedRectangle(cornerRadius: Theme.radius, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).strokeBorder(Color(hex: 0xCDE9D8)))
                    .fixTag("FIX · Backed up, so updates can't wipe it")
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(model.points.formatted()).font(.system(size: 44, weight: .black, design: .rounded))
                    Text("pts").font(.headline)
                }
                .foregroundStyle(Theme.brown)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                SectionLabel("Coupons")
                ForEach(model.coupons) { coupon in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(coupon.title).font(.subheadline.weight(.bold))
                            Text(coupon.detail).font(.caption).foregroundStyle(Theme.mute)
                        }
                        Spacer()
                        CouponStatusPill(status: coupon.status)
                    }
                    .card()
                }
                SectionLabel("Points history")
                VStack(spacing: 0) {
                    ForEach(model.ledger) { entry in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.detail).font(.subheadline)
                                Text(entry.date).font(.caption).foregroundStyle(Theme.mute)
                            }
                            Spacer()
                            Text(entry.delta).font(.subheadline.weight(.bold))
                        }
                        .padding(.vertical, 8)
                        if entry.id != model.ledger.last?.id {
                            Divider()
                        }
                    }
                }
                .card()
            }
            .padding(Theme.gutter)
        }
        .screenBackground()
        .navigationTitle("Wallet")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct CouponStatusPill: View {
    let status: CouponStatus

    var body: some View {
        switch status {
        case .available: Pill(text: "Available", tone: .ok)
        case .held(let orderID): Pill(text: "Held · \(orderID)", tone: .warn)
        case .used: Pill(text: "Used", tone: .gray)
        }
    }
}
