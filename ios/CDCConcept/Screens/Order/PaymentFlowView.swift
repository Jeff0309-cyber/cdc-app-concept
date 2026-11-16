import SwiftUI

/// Shown over everything while a payment is confirming, and when it gets stuck.
struct PaymentFlowView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ZStack {
            Theme.cream.ignoresSafeArea()
            if model.paymentPhase == .issue {
                issue
            } else {
                processing
            }
        }
        .interactiveDismissDisabled()
    }

    private var order: Order? {
        model.pendingOrderID.flatMap { model.order($0) }
    }

    private var processing: some View {
        VStack(spacing: 14) {
            ProgressView()
                .controlSize(.large)
                .tint(Theme.brown)
            Text("Confirming with \(order?.payment.title ?? "your bank")…")
                .font(Theme.heading(.title3))
                .multilineTextAlignment(.center)
            Text("Order \(order?.id ?? "") is already saved in Orders.\nClosing the app will not lose it.")
                .font(.subheadline)
                .foregroundStyle(Theme.mute)
                .multilineTextAlignment(.center)
        }
        .padding(24)
    }

    private var issue: some View {
        ScrollView {
            VStack(spacing: 14) {
                Image(systemName: "exclamationmark")
                    .font(.title.weight(.heavy))
                    .foregroundStyle(Theme.warn)
                    .frame(width: 60, height: 60)
                    .background(Theme.warnSoft, in: Circle())
                    .padding(.top, 40)
                Text("Payment is taking longer than usual")
                    .font(Theme.title())
                    .multilineTextAlignment(.center)
                VStack(alignment: .leading, spacing: 12) {
                    check("Order \(order?.id ?? "") is saved in Orders")
                    check(couponLine)
                    check("You haven't been charged yet. If a charge goes through without an order, it's refunded automatically within 24 hours.")
                }
                .card()
                .fixTag("FIX · Coupon held, nothing lost, a clear way out")
                .padding(.top, 6)
                Button("Keep waiting") { model.keepWaiting() }
                    .buttonStyle(PrimaryButtonStyle())
                Button("Pay another way") { model.payAnotherWay() }
                    .buttonStyle(SecondaryButtonStyle())
                Button("Cancel order") { model.cancelPayment() }
                    .buttonStyle(GhostButtonStyle())
            }
            .padding(20)
        }
    }

    private var couponLine: String {
        if let couponID = order?.couponID, let coupon = model.coupons.first(where: { $0.id == couponID }) {
            return "Your coupon “\(coupon.title)” is held, not spent"
        }
        return "No coupon was used on this order"
    }

    private func check(_ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.green)
            Text(text).font(.subheadline)
        }
    }
}
