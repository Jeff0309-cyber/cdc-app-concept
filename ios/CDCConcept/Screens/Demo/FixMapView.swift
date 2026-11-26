import SwiftUI

/// The presenter's control panel: the sample customers, every review complaint and every AI feature,
/// each with a "Show me" jump.
struct FixMapView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Toggle("Show fix tags and pitch controls", isOn: model.binding(\.showFixTags))
                    Toggle("Simulate a payment hang", isOn: model.binding(\.simulatePaymentHang))
                    Toggle("Easy Mode", isOn: model.binding(\.easyMode))
                } header: {
                    Text("Demo controls")
                } footer: {
                    Text("Red tags answer App Store complaints. Green tags are parts of our three AI solutions.")
                }

                Section {
                    ForEach(SampleData.customers) { customer in
                        Button { model.show(.customer(customer.id)) } label: {
                            CustomerOption(customer: customer,
                                           label: model.segmentLabel(for: customer.id),
                                           isSelected: customer.id == model.customerID && model.isSignedIn)
                        }
                        .buttonStyle(.plain)
                    }
                    Button("Move on 2 weeks", systemImage: "forward.fill") { model.skipTwoWeeks() }
                    if model.dayOffset > 0 {
                        Button("Back to today (now +\(model.dayOffset) days)", systemImage: "arrow.uturn.backward") {
                            model.backToToday()
                        }
                    }
                    Button("Open the behaviour engine", systemImage: "gearshape.2") { model.show(.engine) }
                } header: {
                    Text("Behaviour engine · Solution 1")
                } footer: {
                    Text("Each customer has their own recorded orders, and Home changes to match. Moving on 2 weeks shows the win-back ladder advancing.")
                }

                Section("Every complaint, fixed (\(SampleData.reviews.count))") {
                    ForEach(SampleData.reviews) { review in
                        Button { model.show(review.demo) } label: {
                            ReviewFixRow(review: review)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Section("Our three solutions, built in") {
                    ForEach(SampleData.solutions) { feature in
                        Button { model.show(feature.demo) } label: {
                            SolutionRow(feature: feature)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Section {
                    Button("Reset demo data", systemImage: "arrow.counterclockwise", role: .destructive) {
                        model.resetDemo()
                    }
                } footer: {
                    Text("Puts every customer back to their starting history and settings, for the next rehearsal.")
                }

                Section {
                    Text("Student concept for the “Gateway to Tomorrow” case competition. Not an official Café de Coral product. Menu items and prices come from the current app (November 2026). Customers, orders, stock and wait times are simulated.")
                        .font(.caption)
                        .foregroundStyle(Theme.mute)
                }
            }
            .tint(Theme.green)
            .navigationTitle("Review → fix map")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

private struct CustomerOption: View {
    let customer: SampleCustomer
    let label: String
    let isSelected: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(customer.name).font(.subheadline.weight(.bold))
                    Pill(text: label, tone: label.hasPrefix("Drifting") ? .warn : .neutral)
                }
                Text(customer.story).font(.caption).foregroundStyle(Theme.mute)
            }
            Spacer(minLength: 0)
            if isSelected {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.green)
            }
        }
        .padding(.vertical, 2)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}

private struct ReviewFixRow: View {
    let review: ReviewFix

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                if review.stars > 0 {
                    Text(String(repeating: "★", count: review.stars) + String(repeating: "☆", count: 5 - review.stars))
                        .foregroundStyle(Color(hex: 0xE0A100))
                }
                Text("\(review.id.uppercased()) · \(review.source)").foregroundStyle(Theme.mute)
            }
            .font(.caption)
            Text("“\(review.quote)”").font(.subheadline).italic()
            Text("→ \(review.fix)").font(.footnote).foregroundStyle(Theme.green)
            Text("Show me ›").font(.footnote.weight(.bold)).foregroundStyle(Theme.brownSoft)
        }
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}

private struct SolutionRow: View {
    let feature: SolutionFeature

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                Text(feature.tag)
                    .font(.caption2.weight(.heavy))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Theme.green, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                Text(feature.title).font(.subheadline.weight(.bold))
            }
            Text(feature.detail).font(.footnote).foregroundStyle(Theme.mute)
            Text("Show me ›").font(.footnote.weight(.bold)).foregroundStyle(Theme.brownSoft)
        }
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}
