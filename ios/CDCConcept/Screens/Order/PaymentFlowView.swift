import SwiftUI

/// A calm bottom sheet while a payment confirms, and when it gets stuck: three pill buttons,
/// nothing lost (fixes r1 and r2).
struct PaymentFlowView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Group {
            if model.paymentPhase == .issue {
                issue
            } else {
                processing
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color.surface)
        .presentationDetents(model.paymentPhase == .issue ? [.height(560), .large] : [.height(320)])
        .presentationDragIndicator(.hidden)
        .presentationBackground(Color.surface)
        .interactiveDismissDisabled()
    }

    private var order: Order? {
        model.pendingOrderID.flatMap { model.order($0) }
    }

    private var processing: some View {
        VStack(spacing: Space.m) {
            ProgressView()
                .controlSize(.large)
                .tint(.brandPrimary)
                .padding(.top, Space.xl)
            Text("Confirming with \(order?.payment.title ?? "your bank")…")
                .font(Theme.title(.title3))
                .multilineTextAlignment(.center)
            Text("Order \(order?.id ?? "") is already saved in Orders.\nClosing the app will not lose it.")
                .font(.subheadline)
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
            if let key = order?.orderKey {
                Text("Sent once with key \(key), so a retry can never charge you twice.")
                    .font(.caption)
                    .foregroundStyle(Color.textSecondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(Space.l)
    }

    private var issue: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.m) {
                HStack(spacing: 12) {
                    Image(systemName: "hourglass")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(Color.warning)
                        .frame(width: 52, height: 52)
                        .background(Color.warningSoft, in: Circle())
                    Text("Payment is taking longer than usual")
                        .font(Theme.title())
                        .tracking(Theme.tightTracking)
                }
                .padding(.top, Space.l)
                VStack(alignment: .leading, spacing: 12) {
                    check("Order \(order?.id ?? "") is saved in Orders")
                    check(couponLine)
                    check("You haven't been charged yet. If a charge goes through without an order, it's refunded automatically within 24 hours.")
                }
                .padding(Space.m)
                .background(Color.canvas, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                .fixTag("r1 · The coupon is held, nothing is lost, and there's a clear way out")
                Button("Keep waiting") { model.keepWaiting() }
                    .buttonStyle(PrimaryButtonStyle())
                Button("Pay another way") { model.payAnotherWay() }
                    .buttonStyle(SecondaryButtonStyle())
                Button("Cancel order") { model.cancelPayment() }
                    .buttonStyle(GhostButtonStyle())
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, Space.l)
            .padding(.bottom, Space.l)
        }
    }

    private var couponLine: String {
        if let title = order?.couponTitle {
            return "Your coupon “\(title)” is held, not spent"
        }
        return "No coupon was used on this order"
    }

    private func check(_ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.success)
            Text(text).font(.subheadline).foregroundStyle(Color.textPrimary)
        }
    }
}
