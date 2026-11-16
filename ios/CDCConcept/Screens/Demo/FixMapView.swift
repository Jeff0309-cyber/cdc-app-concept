import SwiftUI

/// The presenter's control panel: every review complaint and AI feature, each with a "Show me" jump.
struct FixMapView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Toggle("Show fix tags on screens", isOn: model.binding(\.showFixTags))
                    Toggle("Simulate a payment hang", isOn: model.binding(\.simulatePaymentHang))
                    Toggle("Easy Mode", isOn: model.binding(\.easyMode))
                } header: {
                    Text("Demo controls")
                } footer: {
                    Text("Red tags answer App Store complaints. Green tags are parts of our three AI solutions.")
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
                    Text("Student concept for the “Gateway to Tomorrow” case competition. Not an official Café de Coral product. Menu items and prices come from the current app (November 2026); stock, wait times and orders are simulated.")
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
