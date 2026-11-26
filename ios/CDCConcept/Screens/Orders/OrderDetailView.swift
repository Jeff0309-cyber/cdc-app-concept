import SwiftUI

struct OrderDetailView: View {
    @Environment(AppModel.self) private var model
    let orderID: String

    var body: some View {
        ScrollView {
            if let order = model.order(orderID) {
                content(order)
            } else {
                ContentUnavailableView("Order not found", systemImage: "questionmark.circle")
            }
        }
        .screenBackground()
        .navigationTitle("Order \(orderID)")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func content(_ order: Order) -> some View {
        VStack(spacing: 16) {
            ticket(order)
            StageTracker(stage: order.status == .awaitingPayment ? -1 : order.stage)
            lines(order)
            NoteRow(systemImage: "checkmark.circle",
                    text: order.isGuest
                        ? "Saved in Orders on this phone (guest). You can close the app safely."
                        : "Saved in Orders. You can close the app safely.")
                .fixTag("FIX · Every order is saved, guest orders too", radius: 8)
            HStack(spacing: 10) {
                Button { model.flash("Added to Apple Wallet. Your number shows on the lock screen.") } label: {
                    Label("Add to Wallet", systemImage: "wallet.pass")
                }
                .buttonStyle(SecondaryButtonStyle())
                if order.status != .awaitingPayment && order.stage >= 2 {
                    Button("Rate this meal") { model.push(.feedback(order.id)) }
                        .buttonStyle(PrimaryButtonStyle())
                }
            }
        }
        .padding(Theme.gutter)
    }

    private func ticket(_ order: Order) -> some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                Pill(text: order.mode == .dineIn ? "DINE-IN 堂食" : "TAKEAWAY 外賣",
                     tone: order.mode == .dineIn ? .dineIn : .takeaway)
                Text(model.branch(order.branchID).zh)
                    .font(.caption)
                    .foregroundStyle(Theme.mute)
            }
            Text(order.id)
                .font(.system(size: 52, weight: .black, design: .rounded))
                .foregroundStyle(Theme.brown)
            Text(order.placedAt.formatted(.dateTime.weekday(.wide).day().month(.wide).hour().minute()))
                .font(.caption)
                .foregroundStyle(Theme.mute)
            QRCodeView(text: "CDC-ORDER:\(order.id):\(order.branchID)")
                .frame(width: 150, height: 150)
            Text("Show this at the counter. Staff scan it to see your order.")
                .font(.caption)
                .foregroundStyle(Theme.mute)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .card()
        .fixTag("FIX · Order number + QR code that staff scan")
    }

    private func lines(_ order: Order) -> some View {
        VStack(spacing: 8) {
            ForEach(order.lines) { line in
                let item = model.item(line.itemID)
                HStack {
                    Text("\(line.quantity) × \(item.name)")
                    Spacer()
                    Text(Money.format(roundToTenth(item.price * Double(line.quantity))))
                }
                .font(.subheadline)
            }
            Divider()
            HStack {
                Text(order.status == .awaitingPayment ? "To pay · \(order.payment.title)" : "Paid · \(order.payment.title)")
                Spacer()
                Text(Money.format(order.total))
            }
            .font(.headline)
        }
        .card()
    }
}

/// Paid → Cooking → Ready, with labels under each step.
struct StageTracker: View {
    let stage: Int
    private let titles = ["Paid", "Cooking", "Ready"]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<3, id: \.self) { index in
                if index > 0 {
                    Rectangle()
                        .fill(index <= stage ? Theme.green : Theme.line)
                        .frame(height: 3)
                }
                Circle()
                    .fill(index <= stage ? Theme.green : Theme.line)
                    .frame(width: 28, height: 28)
                    .overlay {
                        if index <= stage {
                            Image(systemName: "checkmark")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.white)
                        }
                    }
                    .overlay(alignment: .top) {
                        Text(titles[index])
                            .font(.caption.weight(index <= stage ? .bold : .regular))
                            .foregroundStyle(index <= stage ? Theme.ink : Theme.mute)
                            .fixedSize()
                            .offset(y: 34)
                    }
            }
        }
        .padding(.horizontal, 30)
        .padding(.bottom, 22)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Order progress: \(stage < 0 ? "awaiting payment" : titles[min(stage, 2)])")
    }
}
