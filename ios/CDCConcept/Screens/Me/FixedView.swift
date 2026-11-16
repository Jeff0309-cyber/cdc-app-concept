import SwiftUI

/// "You said, we fixed": every review complaint next to what changed.
struct FixedView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text("Real complaints from App Store reviews, and what we changed.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.mute)
                ForEach(SampleData.reviews) { review in
                    VStack(alignment: .leading, spacing: 6) {
                        Text("“\(review.quote)”")
                            .font(.footnote)
                            .italic()
                            .foregroundStyle(Theme.mute)
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.green)
                            Text(review.fix).font(.subheadline)
                        }
                    }
                    .card()
                }
            }
            .padding(Theme.gutter)
        }
        .screenBackground()
        .navigationTitle("You said, we fixed")
        .navigationBarTitleDisplayMode(.inline)
    }
}
