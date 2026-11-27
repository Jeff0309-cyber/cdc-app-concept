import SwiftUI

/// Rating goes straight to the store manager (Solution 2's feedback-to-fix loop).
struct FeedbackView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let orderID: String
    @State private var rating = 0
    @State private var tags: Set<String> = []
    @State private var comment = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("How was order \(orderID)?").font(Theme.heading(.title3))
                    stars
                    SectionLabel("What stood out?")
                    FlowLayout(spacing: 8) {
                        ForEach(SampleData.feedbackTags, id: \.self) { tag in
                            Chip(title: tag, isOn: tags.contains(tag)) {
                                if tags.contains(tag) {
                                    tags.remove(tag)
                                } else {
                                    tags.insert(tag)
                                }
                            }
                        }
                    }
                    TextField("Anything else? (optional)", text: $comment, axis: .vertical)
                        .lineLimit(3...5)
                        .padding(10)
                        .background(Color.canvas, in: RoundedRectangle(cornerRadius: Radius.input, style: .continuous))
                    Button("Send to the store manager") {
                        model.flash("Sent to the store manager. Thank you!")
                        dismiss()
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(rating == 0)
                }
                .brandCard()
                .solutionTag("S2 · Goes straight to the store manager")
                NoteRow(systemImage: "checkmark.seal",
                        text: "Problems that keep coming up are listed in “You said, we fixed” once they're solved.")
            }
            .padding(Space.m)
        }
        .screenBackground()
        .navigationTitle("Rate your meal")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var stars: some View {
        HStack(spacing: 8) {
            ForEach(1...5, id: \.self) { value in
                Button { rating = value } label: {
                    Image(systemName: value <= rating ? "star.fill" : "star")
                        .font(.system(size: 32))
                        .foregroundStyle(value <= rating ? Color.brandAction : Color.textSecondary)
                        .frame(minWidth: Touch.minimum, minHeight: Touch.minimum)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(value) star\(value == 1 ? "" : "s")")
                .accessibilityAddTraits(value == rating ? .isSelected : [])
            }
        }
    }
}
