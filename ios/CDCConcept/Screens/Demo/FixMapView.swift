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
                    Toggle("Show fixes (r1, S1 dots)", isOn: model.binding(\.showFixTags))
                    Toggle("Payment hangs next time", isOn: model.binding(\.simulatePaymentHang))
                    Toggle("Lunch-rush outage", isOn: model.outageBinding)
                    Toggle("Easy Mode", isOn: model.binding(\.easyMode))
                } header: {
                    Text("Demo controls")
                } footer: {
                    Text("Red dots answer App Store complaints (r1 to r16). Green dots are parts of our three AI solutions (S1 to S3). Tap a dot for its explanation.")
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
                    ForEach(SampleData.planFeatures) { feature in
                        Button { model.show(feature.demo) } label: {
                            SolutionRow(feature: feature)
                        }
                        .buttonStyle(.plain)
                    }
                } header: {
                    Text("App 2.0 plan: new functions")
                } footer: {
                    Text("From the Starbucks-style redesign plan: functions Starbucks doesn't have yet, or does worse.")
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
                        .foregroundStyle(Color.textSecondary)
                }
            }
            .tint(.pitchSolution)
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
                Text(customer.story).font(.caption).foregroundStyle(Color.textSecondary)
            }
            Spacer(minLength: 0)
            if isSelected {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.success)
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
                        .foregroundStyle(Color.warning)
                }
                Text("\(review.id.uppercased()) · \(review.source)").foregroundStyle(Color.textSecondary)
            }
            .font(.caption)
            Text("“\(review.quote)”").font(.subheadline).italic()
            Text("→ \(review.fix)").font(.footnote).foregroundStyle(Color.success)
            Text("Show me ›").font(.footnote.weight(.bold)).foregroundStyle(Color.brandPrimary)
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
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Color.onPitch)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(feature.tag == "2.0" ? Color.brandPrimary : Color.pitchSolution, in: Capsule())
                Text(feature.title).font(.subheadline.weight(.bold))
            }
            Text(feature.detail).font(.footnote).foregroundStyle(Color.textSecondary)
            Text("Show me ›").font(.footnote.weight(.bold)).foregroundStyle(Color.brandPrimary)
        }
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}
