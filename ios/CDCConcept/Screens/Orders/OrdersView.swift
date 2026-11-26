import SwiftUI

/// Orders has its own tab, so order history is never hard to find.
struct OrdersView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                if !model.ordersInProgress.isEmpty {
                    SectionLabel("In progress")
                    ForEach(model.ordersInProgress) { order in
                        OrderRow(order: order)
                    }
                }
                SectionLabel("Past orders")
                ForEach(model.pastOrders) { order in
                    OrderRow(order: order)
                }
            }
            .fixTag("FIX · Orders has its own tab, guest orders included")
            .padding(.horizontal, Theme.gutter)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .screenBackground()
        .navigationTitle("Orders")
    }
}

struct OrderRow: View {
    @Environment(AppModel.self) private var model
    let order: Order

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            NavigationLink(value: Route.order(order.id)) {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        Text(order.id).font(.headline)
                        Pill(text: order.mode.title, tone: order.mode == .dineIn ? .dineIn : .takeaway)
                        if order.isGuest {
                            Pill(text: "Guest · on this phone", tone: .gray)
                        }
                    }
                    Text("\(order.placedAt.formatted(.dateTime.day().month(.abbreviated))) · \(model.branch(order.branchID).zh) · \(model.summary(of: order))")
                        .font(.caption)
                        .foregroundStyle(Theme.mute)
                        .lineLimit(2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            VStack(alignment: .trailing, spacing: 4) {
                Text(Money.format(order.total)).font(.headline)
                Text(order.stageTitle)
                    .font(.caption)
                    .foregroundStyle(order.status == .awaitingPayment ? Theme.warn : Theme.mute)
                if order.status == .collected {
                    Button("Reorder") { model.reorder(order.id) }
                        .buttonStyle(SmallButtonStyle(filled: false))
                }
            }
        }
        .card()
    }
}
