import SwiftUI

/// One scroll in a fixed order: order type, items, pickup slot, payment, total, Pay.
/// Pickup slots come from the kitchen's capacity, so a full slot can't be booked (fix r12).
struct CheckoutView: View {
    @Environment(AppModel.self) private var model
    @State private var showAllItems = false

    var body: some View {
        Group {
            if model.cart.isEmpty {
                ContentUnavailableView {
                    Label("Your cart is empty", systemImage: "takeoutbag.and.cup.and.straw")
                } actions: {
                    Button("Browse the menu") { model.open(.menu) }
                        .buttonStyle(SmallButtonStyle(filled: true))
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
        VStack(spacing: 0) {
            if model.mode != nil {
                OrderTypeBanner()
            }
            ScrollView {
                VStack(alignment: .leading, spacing: Space.l) {
                    if model.mode == nil {
                        chooseMode
                    }
                    section("Your order") { orderLines }
                    if model.mode == .takeaway {
                        greener
                    }
                    section(model.mode == .dineIn ? "Ready time" : "Pickup time") { pickup }
                    section("Coupon") { couponCard }
                    section("Pay with") { paymentGrid }
                    summary
                    if !model.isSignedIn {
                        NoteRow(systemImage: "checkmark.circle",
                                text: "Ordering as a guest. Your order is still saved in Orders on this phone.")
                    }
                }
                .padding(.horizontal, Space.m)
                .padding(.top, Space.m)
                .padding(.bottom, Space.l)
            }
            .safeAreaInset(edge: .bottom) { payBar }
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            SectionHeader(title)
            content()
        }
    }

    private var chooseMode: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text("Dine-in or takeaway?").font(Theme.heading())
            Text("Choose before you pay. There's no default.")
                .font(.footnote)
                .foregroundStyle(Color.textSecondary)
            ModeChooser()
        }
        .brandCard()
    }

    // MARK: Items

    private var orderLines: some View {
        let lines = model.cart
        let folded = lines.count > 3 && !showAllItems
        return VStack(spacing: Space.s) {
            ForEach(folded ? Array(lines.prefix(3)) : lines) { line in
                CheckoutLine(line: line)
            }
            if lines.count > 3 {
                Button(showAllItems ? "Show fewer" : "Show all \(lines.count) items") {
                    withAnimation(.easeOut(duration: Motion.large)) { showAllItems.toggle() }
                }
                .buttonStyle(GhostButtonStyle())
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .brandCard(padding: 12)
    }

    private var greener: some View {
        @Bindable var model = model
        return VStack(alignment: .leading, spacing: 4) {
            Toggle(isOn: $model.noCutlery) {
                Label("No cutlery · +5 pts", systemImage: "fork.knife")
            }
            Toggle(isOn: $model.ownContainer) {
                Label("I'll bring my own container · +10 pts", systemImage: "takeoutbag.and.cup.and.straw")
            }
        }
        .font(.subheadline)
        .tint(.success)
        .brandCard(padding: 12)
        .accessibilityElement(children: .contain)
    }

    // MARK: Pickup

    private var pickup: some View {
        @Bindable var model = model
        let day = model.pickupDay
        let slots = model.slots(day)
        let chosen = model.chosenSlot
        return VStack(alignment: .leading, spacing: 12) {
            Picker("Day", selection: Binding(get: { model.pickupDay }, set: { model.choosePickup(nil, day: $0) })) {
                ForEach(SlotDay.allCases, id: \.self) { day in
                    Text(day.title).tag(day)
                }
            }
            .pickerStyle(.segmented)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Space.s) {
                    if day == .today, let asap = model.asapSlot {
                        SlotChip(title: "ASAP", note: asap.label, isOn: model.pickupMinutes == nil, isFull: false) {
                            model.choosePickup(nil)
                        }
                    }
                    ForEach(slots) { slot in
                        SlotChip(title: slot.label, note: slot.note,
                                 isOn: model.pickupMinutes == slot.minutes && chosen?.day == slot.day,
                                 isFull: slot.isFull) {
                            if slot.isFull {
                                withAnimation(.easeOut(duration: Motion.large)) { model.fullSlotPrompt = slot }
                            } else {
                                model.choosePickup(slot)
                            }
                        }
                    }
                }
                .padding(.horizontal, Space.m)
                .padding(.vertical, 2)
            }
            .padding(.horizontal, -Space.m)
            .fixTag("r12 · Each slot has a kitchen limit, so the lunch rush is spread out")

            if let full = model.fullSlotPrompt {
                FullSlotCard(slot: full)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            Text(pickupNote(chosen))
                .font(.footnote)
                .foregroundStyle(chosen?.isNearlyFull == true ? Color.warning : Color.textSecondary)
        }
    }

    private func pickupNote(_ slot: KitchenSlot?) -> String {
        guard let slot else { return "Every slot today is full. Try tomorrow." }
        if slot.day == .tomorrow {
            return "Ready tomorrow at \(slot.label). The kitchen starts it so it's hot when you arrive."
        }
        if slot.isNearlyFull {
            return "\(slot.label) is nearly full. Offers pause here, so a quieter slot can save you more."
        }
        let place = model.tableNumber.map { "Table \($0) · we'll call your number" } ?? model.branch.zh
        return "Ready by \(slot.label) at \(place). The demo shows today's lunch rush."
    }

    // MARK: Coupon and payment

    private var couponCard: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            if model.walletCoupons.isEmpty {
                Text(model.isSignedIn ? "No coupons in your wallet right now." : "Sign in to use member coupons.")
                    .font(.subheadline)
                    .foregroundStyle(Color.textSecondary)
            }
            ForEach(model.walletCoupons) { coupon in
                CouponOption(coupon: coupon)
            }
            NoteRow(systemImage: "lock.shield",
                    text: "Your coupon is only spent once payment goes through. If payment fails, it stays in your wallet.")
        }
        .brandCard(padding: 12)
        .fixTag("r1 · The coupon is held, and only spent if payment succeeds")
    }

    private var paymentGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: Space.s), GridItem(.flexible(), spacing: Space.s)], spacing: Space.s) {
            ForEach(PaymentMethod.allCases) { method in
                PaymentOption(method: method, isOn: model.payment == method) {
                    model.payment = method
                }
            }
        }
        .fixTag("r9 · Google Pay is back, and Octopus pays in the Octopus app (r10)")
    }

    private var summary: some View {
        VStack(spacing: Space.s) {
            summaryRow("Subtotal", Money.format(model.subtotal))
            if model.discount > 0 {
                summaryRow("Coupon", "−\(Money.format(model.discount))")
                    .foregroundStyle(Color.success)
            }
            if model.isSignedIn, model.greenerPoints > 0 {
                summaryRow("Greener choices", "+\(model.greenerPoints) pts")
                    .foregroundStyle(Color.success)
            }
            summaryRow("Total", Money.format(model.total))
                .font(Theme.heading())
                .padding(.top, Space.xs)
        }
        .font(.subheadline)
        .brandCard()
    }

    private func summaryRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).monospacedDigit()
        }
    }

    private var payBar: some View {
        Button { model.placeOrder() } label: {
            Text(model.mode == nil
                 ? "Choose dine-in or takeaway"
                 : "Pay \(Money.format(model.total)) · \(model.payment.title)")
        }
        .buttonStyle(PrimaryButtonStyle())
        .padding(.horizontal, Space.m)
        .padding(.vertical, 10)
        .background(Color.canvas.opacity(0.97))
    }
}

// MARK: - Parts

private struct CheckoutLine: View {
    @Environment(AppModel.self) private var model
    let line: CartLine

    var body: some View {
        let item = model.item(line.itemID)
        HStack(spacing: 10) {
            ItemTile(item: item, size: 44)
            VStack(alignment: .leading, spacing: 1) {
                Text(item.name).font(.subheadline).lineLimit(2)
                Text((line.options ?? [item.zh]).joined(separator: " · "))
                    .font(.caption)
                    .foregroundStyle(Color.textSecondary)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 0) {
                Button { model.changeQuantity(of: line.id, by: -1) } label: {
                    CircleIcon(systemName: "minus", filled: false)
                }
                .accessibilityLabel("Remove one \(item.name)")
                Text("\(line.quantity)").font(.headline).monospacedDigit().frame(minWidth: 16)
                Button { model.changeQuantity(of: line.id, by: 1) } label: {
                    CircleIcon(systemName: "plus", filled: true)
                }
                .accessibilityLabel("Add one \(item.name)")
            }
            .buttonStyle(PressScale())
            Text(Money.format(roundToTenth(model.price(of: line))))
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .frame(width: 46, alignment: .trailing)
        }
    }
}

/// One pickup slot. Full slots stay visible, so you can see why, and offer alternatives when tapped.
private struct SlotChip: View {
    let title: String
    let note: String
    let isOn: Bool
    let isFull: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold)).monospacedDigit()
                Text(note).font(.caption2.weight(.semibold))
            }
            .frame(width: 74, height: 52)
            .foregroundStyle(isFull ? Color.textSecondary : isOn ? Color.brandPrimary : Color.textPrimary)
            .background(isFull ? Color.placeholder : isOn ? Color.brandSoft : Color.surface,
                        in: RoundedRectangle(cornerRadius: Radius.input, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Radius.input, style: .continuous)
                .strokeBorder(isOn ? Color.brandPrimary : Color.hairline, lineWidth: isOn ? 1.5 : 1))
        }
        .buttonStyle(PressScale())
        .accessibilityLabel("\(title), \(note)")
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// "12:30 is full": offered before payment, with a later slot here or the same time at a quieter branch nearby.
private struct FullSlotCard: View {
    @Environment(AppModel.self) private var model
    let slot: KitchenSlot

    var body: some View {
        let options = model.alternatives(to: slot)
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(alignment: .top) {
                Label("\(slot.label) is full at \(model.branch.zh)", systemImage: "clock.badge.exclamationmark")
                    .font(Theme.heading(.subheadline))
                    .foregroundStyle(Color.warning)
                Spacer()
                Button { withAnimation { model.fullSlotPrompt = nil } } label: {
                    Image(systemName: "xmark").font(.footnote.weight(.semibold)).foregroundStyle(Color.textSecondary)
                        .frame(width: Touch.minimum, height: 28)
                }
                .accessibilityLabel("Close")
            }
            Text("The kitchen can make \(slot.capacity) dishes every 5 minutes. Pick one of these instead:")
                .font(.footnote)
                .foregroundStyle(Color.textPrimary)
            if let later = options.later {
                Button("\(later.label) here · \(later.note.lowercased())") { model.choosePickup(later) }
                    .buttonStyle(SecondaryButtonStyle())
            }
            if let nearby = options.nearby {
                let km = model.branch.coordinate.kilometres(to: nearby.branch.coordinate)
                Button("\(slot.label) at \(nearby.branch.zh) · \(km.formatted(.number.precision(.fractionLength(1)))) km away") {
                    model.choosePickup(nearby.slot, at: nearby.branch.id)
                }
                .buttonStyle(SecondaryButtonStyle())
            }
        }
        .padding(Space.m)
        .background(Color.warningSoft, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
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
                    .foregroundStyle(isOn ? Color.brandPrimary : Color.textSecondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(coupon.title).font(.subheadline.weight(.semibold)).foregroundStyle(Color.textPrimary)
                    Text(eligible ? coupon.detail : model.requirement(for: coupon))
                        .font(.caption)
                        .foregroundStyle(Color.textSecondary)
                }
                Spacer()
                Text("−\(Money.format(coupon.value))").font(.subheadline.weight(.semibold)).monospacedDigit()
            }
            .frame(minHeight: Touch.minimum)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!eligible)
        .opacity(eligible ? 1 : 0.5)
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
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.textPrimary)
                if let note = method.note {
                    Text(note)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Color.success)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
            .padding(10)
            .background(isOn ? Color.brandSoft : Color.surface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .strokeBorder(isOn ? Color.brandPrimary : Color.hairline, lineWidth: isOn ? 2 : 1))
        }
        .buttonStyle(PressScale())
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
