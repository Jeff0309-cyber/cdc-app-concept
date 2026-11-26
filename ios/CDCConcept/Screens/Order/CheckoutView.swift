import SwiftUI

struct CheckoutView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Group {
            if model.cart.isEmpty {
                ContentUnavailableView {
                    Label("Your cart is empty", systemImage: "takeoutbag.and.cup.and.straw")
                } actions: {
                    Button("Browse the menu") { model.open(.menu) }
                        .buttonStyle(SmallButtonStyle())
                }
            } else {
                form
            }
        }
        .screenBackground()
        .navigationTitle("Checkout")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)  // more room for the pay button
    }

    private var form: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                modeSection
                SectionLabel("Your order")
                orderLines
                SectionLabel("Pick-up time")
                slots
                SectionLabel("Coupon")
                couponCard
                SectionLabel("Pay with")
                paymentGrid
                summary
                if !model.isSignedIn {
                    NoteRow(systemImage: "checkmark.circle",
                            text: "Ordering as a guest. Your order is still saved in Orders on this phone.")
                }
                demoToggle
            }
            .padding(.horizontal, Theme.gutter)
            .padding(.top, 14)
            .padding(.bottom, 20)
        }
        .safeAreaInset(edge: .bottom) { payBar }
    }

    @ViewBuilder private var modeSection: some View {
        if model.mode != nil {
            ModeBanner()
        } else {
            Button { model.showModeSheet = true } label: {
                Text("Choose dine-in or takeaway to continue →")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.orange)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(.white, in: RoundedRectangle(cornerRadius: Theme.radius, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous)
                        .strokeBorder(Theme.orange, lineWidth: 1.5))
            }
            .buttonStyle(.plain)
        }
    }

    private var orderLines: some View {
        VStack(spacing: 0) {
            ForEach(model.cart) { line in
                CheckoutLine(line: line)
                if line.id != model.cart.last?.id {
                    Divider()
                }
            }
        }
        .card(padding: 12)
    }

    private var slots: some View {
        HStack(spacing: 8) {
            ForEach(model.pickupSlots) { slot in
                SlotButton(slot: slot, isOn: model.pickupSlot == slot.id) {
                    model.pickupSlot = slot.id
                }
            }
        }
        .fixTag("FIX · Pickup slots spread the lunch rush", radius: 12)
    }

    private var couponCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            if model.walletCoupons.isEmpty {
                Text(model.isSignedIn ? "No coupons in your wallet right now." : "Sign in to use member coupons.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.mute)
                    .padding(.vertical, 6)
                Divider()
            }
            ForEach(model.walletCoupons) { coupon in
                CouponOption(coupon: coupon)
                Divider()
            }
            NoteRow(systemImage: "lock.shield",
                    text: "Your coupon is only spent once payment goes through. If payment fails, it stays in your wallet.")
                .padding(.top, 10)
        }
        .card(padding: 12)
        .fixTag("FIX · Coupon held, only spent if payment succeeds")
    }

    private var paymentGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
            ForEach(PaymentMethod.allCases) { method in
                PaymentOption(method: method, isOn: model.payment == method) {
                    model.payment = method
                }
            }
        }
        .fixTag("FIX · Google Pay is back · Octopus pays in-app", radius: 12)
    }

    private var summary: some View {
        VStack(spacing: 8) {
            summaryRow("Subtotal", Money.format(model.subtotal))
            if model.discount > 0 {
                summaryRow("Coupon", "−\(Money.format(model.discount))")
                    .foregroundStyle(Theme.green)
            }
            Divider()
            summaryRow("Total", Money.format(model.total))
                .font(.headline)
        }
        .font(.subheadline)
        .card()
        .padding(.top, 10)
    }

    private func summaryRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
        }
    }

    private var demoToggle: some View {
        Toggle(isOn: model.binding(\.simulatePaymentHang)) {
            Text("Demo only: make this payment hang")
                .font(.caption)
                .foregroundStyle(Theme.mute)
        }
        .tint(Theme.green)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
            .strokeBorder(Color(hex: 0xC9B9A0), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])))
        .padding(.top, 10)
    }

    private var payBar: some View {
        Button { model.placeOrder() } label: {
            Text(model.mode == nil
                 ? "Choose dine-in or takeaway"
                 : "Pay \(Money.format(model.total)) · \(model.payment.title)")
        }
        .buttonStyle(PrimaryButtonStyle())
        .padding(.horizontal, Theme.gutter)
        .padding(.vertical, 10)
        .background(Theme.cream.opacity(0.97))
    }
}

private struct CheckoutLine: View {
    @Environment(AppModel.self) private var model
    let line: CartLine

    var body: some View {
        let item = model.item(line.itemID)
        HStack(spacing: 10) {
            ItemTile(item: item, size: 36)
            VStack(alignment: .leading, spacing: 1) {
                Text(item.name).font(.subheadline).lineLimit(2)
                Text(item.zh).font(.caption).foregroundStyle(Theme.mute)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            QuantityControl(itemID: item.id)
            Text(Money.format(roundToTenth(item.price * Double(line.quantity))))
                .font(.subheadline.weight(.bold))
                .frame(width: 50, alignment: .trailing)
        }
        .padding(.vertical, 8)
    }
}

private struct SlotButton: View {
    let slot: PickupSlot
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Text(slot.time).font(.subheadline.weight(.bold))
                Text(slot.note.isEmpty ? " " : slot.note)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(isOn ? Theme.yellowSoft : Theme.green)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .foregroundStyle(isOn ? .white : Theme.ink)
            .background(isOn ? Theme.brown : .white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(isOn ? Theme.brown : Theme.line, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

private struct CouponOption: View {
    @Environment(AppModel.self) private var model
    let coupon: Coupon

    var body: some View {
        let eligible = model.isEligible(coupon)
        let isOn = model.appliedCouponID == coupon.id
        Button { model.toggleCoupon(coupon.id) } label: {
            HStack(spacing: 10) {
                Image(systemName: isOn ? "largecircle.fill.circle" : "circle")
                    .font(.title3)
                    .foregroundStyle(isOn ? Theme.brown : Theme.idle)
                VStack(alignment: .leading, spacing: 2) {
                    Text(coupon.title).font(.subheadline.weight(.bold))
                    Text(eligible ? coupon.detail : model.requirement(for: coupon))
                        .font(.caption)
                        .foregroundStyle(Theme.mute)
                }
                Spacer()
                Text("−\(Money.format(coupon.value))").font(.subheadline.weight(.bold))
            }
            .padding(.vertical, 9)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!eligible)
        .opacity(eligible ? 1 : 0.45)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

private struct PaymentOption: View {
    let method: PaymentMethod
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 2) {
                Text(method.title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.ink)
                if let note = method.note {
                    Text(note)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Theme.green)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 38, alignment: .leading)
            .padding(10)
            .background(.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(isOn ? Theme.brown : Theme.line, lineWidth: isOn ? 2 : 1.5))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
