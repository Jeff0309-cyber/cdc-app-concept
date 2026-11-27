import SwiftUI

/// The store's side, for the pitch: one queue for app, counter and delivery orders, sorted by
/// promised time, next to each 5-minute slot's capacity. It shows fixes r8, r12 and r14 from the kitchen.
struct KitchenView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.l) {
                Text("\(model.branch.zh) · lunch rush. One queue for app, counter and delivery orders, sorted by the time each was promised.")
                    .font(.subheadline)
                    .foregroundStyle(Color.textSecondary)
                capacity
                queue
                Text("Plan: a tablet in each kitchen runs this screen. The same capacity model decides which slots the app offers.")
                    .font(.caption)
                    .foregroundStyle(Color.textSecondary)
            }
            .padding(Space.m)
        }
        .background(Color.canvas.ignoresSafeArea())
        .navigationTitle("Kitchen screen")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var capacity: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text("Dishes per 5-minute slot").font(Theme.heading())
            ForEach(model.slots(.today)) { slot in
                HStack(spacing: Space.s) {
                    Text(slot.label).font(.footnote.weight(.semibold)).monospacedDigit().frame(width: 44, alignment: .leading)
                    ProgressBar(value: Double(slot.booked), total: Double(slot.capacity), fill: color(for: slot), track: .surface, height: 10)
                    Text(slot.isFull ? "Full" : "\(slot.booked)/\(slot.capacity)")
                        .font(.caption.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(slot.isFull || slot.isNearlyFull ? Color.warning : Color.textSecondary)
                        .frame(width: 44, alignment: .trailing)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(slot.label): \(slot.booked) of \(slot.capacity) dishes booked")
            }
        }
        .pitchCard()
        .fixTag("r12 · The kitchen's limit per slot spreads the lunch rush")
    }

    private func color(for slot: KitchenSlot) -> Color {
        if slot.isFull || slot.isNearlyFull { return .warning }
        return slot.isQuiet ? .success : .brandPrimary
    }

    private var queue: some View {
        let live = model.ordersInProgress.filter { !$0.isScheduled && $0.branchID == model.branchID }.map { order in
            KitchenTicket(id: order.id, channel: .app,
                          promised: model.slots(.today).first { $0.label == order.pickupLabel }?.minutes
                              ?? model.asapSlot?.minutes ?? 12 * 60 + 40,
                          items: order.lines.map { "\(model.item($0.itemID).zh) ×\($0.quantity)" }.joined(separator: " · "),
                          isLive: true)
        }
        let tickets = (SampleData.kitchenTickets + live).sorted { ($0.promised, $0.id) < ($1.promised, $1.id) }
        return VStack(alignment: .leading, spacing: Space.s) {
            Text("Queue").font(Theme.heading())
            ForEach(tickets) { ticket in
                HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                    Text(ticket.promisedLabel).font(.subheadline.weight(.semibold)).monospacedDigit()
                    Pill(text: ticket.channel.rawValue, tone: ticket.channel == .delivery ? .takeaway : ticket.channel == .app ? .neutral : .quiet)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(ticket.id + (ticket.isLive ? " · just paid in the app" : ""))
                            .font(.subheadline.weight(.semibold))
                        Text(ticket.items).font(.caption).foregroundStyle(Color.textSecondary)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 6)
                .padding(.horizontal, 10)
                .background(ticket.isLive ? Color.brandSoft : Color.surface, in: RoundedRectangle(cornerRadius: Radius.input, style: .continuous))
            }
        }
        .pitchCard()
        .fixTag("r14 · Staff see every order, whichever way it came in")
    }
}
