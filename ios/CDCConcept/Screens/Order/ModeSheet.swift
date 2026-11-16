import SwiftUI

/// Dine-in or takeaway, with no default and a close button.
struct ModeSheet: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Dine-in or takeaway?").font(Theme.heading(.title3))
                Spacer()
                Button { model.showModeSheet = false } label: {
                    Image(systemName: "xmark")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.ink)
                        .frame(width: 34, height: 34)
                        .background(Theme.cream, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close")
            }
            Text("No default. You choose every time.")
                .font(.subheadline)
                .foregroundStyle(Theme.mute)
            ModeChooser().padding(.top, 4)
        }
        .padding(20)
        .presentationDetents([.height(270), .medium])
        .presentationDragIndicator(.visible)
        .presentationBackground(.white)
    }
}
