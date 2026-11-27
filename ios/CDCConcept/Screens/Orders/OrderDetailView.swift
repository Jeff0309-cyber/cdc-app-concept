import SwiftUI

/// The order ticket: the number and QR code first, everything else below, and no offers.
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
        .sheet(isPresented: Binding(get: { model.problemOrderID == orderID }, set: { if !$0 { model.problemOrderID = nil } })) {
            ProblemSheet(orderID: orderID).environment(model)
        }
    }

    private func content(_ order: Order) -> some View {
        VStack(spacing: Space.m) {
            ticket(order)
            if let problem = order.problem {
                problemNote(problem, order: order)
            }
            lines(order)
            NoteRow(systemImage: "checkmark.circle",
                    text: order.isGuest
                        ? "Saved in Orders on this phone (guest). You can close the app safely."
                        : "Saved in Orders. You can close the app safely.")
                .fixTag("r4 · Every order is saved, guest orders too")
            actions(order)
        }
        .padding(Space.m)
    }

    private func ticket(_ order: Order) -> some View {
        VStack(spacing: Space.s) {
            HStack(spacing: 6) {
                Pill(text: order.mode == .dineIn ? "Dine-in 堂食" : "Takeaway 外賣",
                     tone: order.mode == .dineIn ? .dineIn : .takeaway)
                Text([model.branch(order.branchID).zh, order.tableNumber.map { "Table \($0)" }].compactMap { $0 }.joined(separator: " · "))
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
            }
            Text(order.id)
                .font(.system(size: 56, weight: .bold))
                .monospacedDigit()
                .tracking(Theme.tightTracking)
                .foregroundStyle(Color.brandPrimary)
            Text(timeLine(order))
                .font(.footnote)
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
            QRCodeView(text: "CDC-ORDER:\(order.id):\(order.branchID)")
                .frame(width: 168, height: 168)
                .padding(Space.s)
                .background(Color.qrPaper, in: RoundedRectangle(cornerRadius: Radius.input, style: .continuous))
            Text(order.tableNumber == nil
                 ? "Show this at the counter. Staff scan it to see your order."
                 : "We'll call \(order.id) when it's ready. Collect it at the counter.")
                .font(.footnote)
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
            if order.isScheduled {
                Label("The kitchen starts it so it's ready at \(order.pickupLabel ?? "your time")", systemImage: "calendar.badge.clock")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.success)
            } else if order.status != .awaitingPayment {
                OrderProgress(stage: order.stage)
            }
        }
        .frame(maxWidth: .infinity)
        .brandCard()
        .fixTag("r14 · An order number and a QR code that staff scan")
    }

    private func timeLine(_ order: Order) -> String {
        let placed = "Placed " + order.placedAt.formatted(.dateTime.weekday(.wide).day().month(.wide).hour().minute())
        if order.isScheduled { return "Ready tomorrow at \(order.pickupLabel ?? "") · \(placed)" }
        if let slot = order.pickupLabel { return "Ready by \(slot) · \(placed)" }
        return placed
    }

    private func problemNote(_ problem: OrderProblem, order: Order) -> some View {
        Label {
            Text(problem.remedy == .remake
                 ? "\(problem.issue). A fresh one is being made: show \(order.id) at the counter."
                 : "\(problem.issue). Refund of \(Money.format(order.total)) to \(order.payment.title) in 1 to 3 days.")
        } icon: {
            Image(systemName: problem.remedy == .remake ? "arrow.triangle.2.circlepath" : "arrow.uturn.backward.circle")
        }
        .font(.subheadline)
        .foregroundStyle(Color.textPrimary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.m)
        .background(Color.successSoft, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }

    private func lines(_ order: Order) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            ForEach(order.lines) { line in
                let item = model.item(line.itemID)
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(line.quantity) × \(item.name)")
                        if let options = line.options {
                            Text(options.joined(separator: " · ")).font(.caption).foregroundStyle(Color.textSecondary)
                        }
                    }
                    Spacer()
                    Text(Money.format(roundToTenth((item.price + line.unitExtra) * Double(line.quantity)))).monospacedDigit()
                }
                .font(.subheadline)
            }
            if let group = order.groupLines, !group.isEmpty {
                Text("Same ticket, same pickup").font(.caption.weight(.semibold)).foregroundStyle(Color.textSecondary)
                    .padding(.top, Space.xs)
                ForEach(group) { colleague in
                    HStack {
                        Text("\(colleague.name) · \(model.item(colleague.itemID).name)")
                        Spacer()
                        Text(order.companyAccount == true ? "Company" : (colleague.paidWith ?? "Paid"))
                            .foregroundStyle(Color.textSecondary)
                    }
                    .font(.subheadline)
                }
            }
            if let greener = order.greenerChoices, !greener.isEmpty {
                Label("\(greener.joined(separator: " · ")) · +\(order.greenerPoints ?? 0) pts", systemImage: "leaf")
                    .font(.footnote)
                    .foregroundStyle(Color.success)
            }
            HStack {
                Text(paidLine(order))
                Spacer()
                Text(Money.format(order.total)).monospacedDigit()
            }
            .font(Theme.heading())
            .padding(.top, Space.xs)
            if let key = order.orderKey {
                Text("Order key \(key): sent once, so it can never be charged twice.")
                    .font(.caption2)
                    .foregroundStyle(Color.textSecondary)
            }
            if order.pointsPending == true {
                Label("Points are waiting for Club 100 to come back", systemImage: "clock.arrow.circlepath")
                    .font(.footnote)
                    .foregroundStyle(Color.warning)
            }
        }
        .brandCard()
    }

    private func paidLine(_ order: Order) -> String {
        if order.status == .awaitingPayment { return "To pay · \(order.payment.title)" }
        if order.companyAccount == true { return "Paid · company account, one receipt" }
        return "Paid · \(order.payment.title)"
    }

    @ViewBuilder private func actions(_ order: Order) -> some View {
        let done = order.status == .collected || order.stage >= 2
        VStack(spacing: Space.s) {
            if order.status != .awaitingPayment && done {
                Button("Rate this meal") { model.push(.feedback(order.id)) }
                    .buttonStyle(PrimaryButtonStyle())
            }
            if order.status != .awaitingPayment && order.problem == nil && !order.isScheduled {
                Button("Problem with my order", systemImage: "exclamationmark.bubble") { model.problemOrderID = order.id }
                    .buttonStyle(SecondaryButtonStyle())
            }
            Button("Add to Apple Wallet", systemImage: "wallet.pass") {
                model.flash("Concept: the order number would show on your lock screen and in Apple Wallet.")
            }
            .buttonStyle(GhostButtonStyle())
        }
    }
}

/// Paid → Cooking → Ready, as a progress bar in the action colour.
struct OrderProgress: View {
    let stage: Int
    private let titles = ["Paid", "Cooking", "Ready"]

    var body: some View {
        VStack(spacing: 6) {
            ProgressBar(value: Double(min(stage, 2) + 1), total: 3, fill: .brandAction, height: 10)
            HStack {
                ForEach(0..<3, id: \.self) { index in
                    Text(titles[index])
                        .font(.caption.weight(index <= stage ? .semibold : .regular))
                        .foregroundStyle(index <= stage ? Color.textPrimary : Color.textSecondary)
                        .frame(maxWidth: .infinity, alignment: index == 0 ? .leading : index == 2 ? .trailing : .center)
                }
            }
        }
        .padding(.top, Space.xs)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Order progress: \(titles[min(max(stage, 0), 2)])")
    }
}

/// "Problem with my order": what went wrong, then remake or refund. Two taps, sent to the branch.
struct ProblemSheet: View {
    @Environment(AppModel.self) private var model
    let orderID: String
    @State private var issue: String?

    private let issues = ["Something was missing", "Wrong dish", "Food was cold", "Something else"]

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            HStack {
                Text(issue == nil ? "What went wrong?" : "What would help?").font(Theme.title(.title3))
                Spacer()
                Button { model.problemOrderID = nil } label: {
                    Image(systemName: "xmark")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.textPrimary)
                        .frame(width: 32, height: 32)
                        .background(Color.placeholder, in: Circle())
                        .frame(width: Touch.minimum, height: Touch.minimum)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close")
            }
            if let issue {
                Text("\(issue). It goes straight to \(model.branch(model.order(orderID)?.branchID ?? model.branchID).zh).")
                    .font(.subheadline)
                    .foregroundStyle(Color.textSecondary)
                Button("Make it again", systemImage: "arrow.triangle.2.circlepath") {
                    model.reportProblem(orderID, issue: issue, remedy: .remake)
                }
                .buttonStyle(PrimaryButtonStyle())
                Button("Refund me", systemImage: "arrow.uturn.backward") {
                    model.reportProblem(orderID, issue: issue, remedy: .refund)
                }
                .buttonStyle(SecondaryButtonStyle())
            } else {
                ForEach(issues, id: \.self) { option in
                    Button { withAnimation(.easeOut(duration: Motion.fade)) { issue = option } } label: {
                        HStack {
                            Text(option).foregroundStyle(Color.textPrimary)
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(Color.textSecondary)
                        }
                        .font(.body)
                        .frame(minHeight: Touch.minimum)
                        .padding(.horizontal, Space.m)
                        .background(Color.canvas, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                    }
                    .buttonStyle(PressScale())
                }
            }
        }
        .padding(20)
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color.surface)
    }
}
