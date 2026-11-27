import SwiftUI

/// Points and coupons live on the account, with a full history, so an app update can't wipe them.
struct WalletView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.l) {
                VStack(alignment: .leading, spacing: Space.s) {
                    if model.isSignedIn {
                        ClubPanel(name: model.customer.name, points: model.points, nextRewardAt: model.nextRewardAt,
                                  nextReward: model.nextRewardName,
                                  footnote: model.pendingPoints > 0
                                      ? "\(model.pendingPoints) pts are waiting for Club 100 to come back" : nil)
                    }
                    Label("Stored on your Club 100 account. App updates never reset your points or coupons.",
                          systemImage: "lock.shield")
                        .font(.footnote)
                        .foregroundStyle(Color.success)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.successSoft, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                        .fixTag("r11 · Stored on your account, so an update can't wipe it")
                }

                VStack(alignment: .leading, spacing: Space.s) {
                    SectionHeader("Coupons")
                    if model.walletCoupons.isEmpty {
                        Text(model.isSignedIn ? "No coupons right now." : "Sign in to see your coupons.")
                            .font(.subheadline)
                            .foregroundStyle(Color.textSecondary)
                    }
                    ForEach(model.walletCoupons) { coupon in
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(coupon.title).font(Theme.heading(.subheadline))
                                Text(coupon.detail).font(.caption).foregroundStyle(Color.textSecondary)
                                if coupon.id == SampleData.pointsCoupon.id {
                                    PointsCostPill(points: 200)
                                } else {
                                    Text(coupon.origin).font(.caption2.weight(.semibold)).foregroundStyle(Color.brandPrimary)
                                }
                            }
                            Spacer()
                            CouponStatusPill(status: coupon.status)
                        }
                        .brandCard()
                    }
                }

                if !model.couponHistory.isEmpty {
                    VStack(alignment: .leading, spacing: Space.s) {
                        SectionHeader("Used recently")
                        ForEach(model.couponHistory.prefix(3)) { order in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(order.couponTitle ?? "Coupon").font(Theme.heading(.subheadline))
                                    Text("On order \(order.id) · \(order.placedAt.formatted(.dateTime.day().month(.abbreviated)))")
                                        .font(.caption)
                                        .foregroundStyle(Color.textSecondary)
                                }
                                Spacer()
                                Pill(text: "Used", tone: .quiet)
                            }
                            .brandCard()
                        }
                    }
                }

                VStack(alignment: .leading, spacing: Space.s) {
                    SectionHeader("Points history")
                    VStack(spacing: Space.m) {
                        ForEach(Array(model.ledger.prefix(8))) { entry in
                            HStack(alignment: .firstTextBaseline) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(entry.detail).font(.subheadline)
                                    Text(entry.date.formatted(.dateTime.day().month(.abbreviated)))
                                        .font(.caption)
                                        .foregroundStyle(Color.textSecondary)
                                }
                                Spacer()
                                Text(entry.delta)
                                    .font(.subheadline.weight(.semibold))
                                    .monospacedDigit()
                                    .foregroundStyle(entry.delta.hasPrefix("+") ? Color.rewards : Color.textPrimary)
                            }
                        }
                    }
                    .brandCard()
                }
            }
            .padding(Space.m)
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
        }
    }
}
