import SwiftUI

/// Dine-in or takeaway, with no default and a close button.
struct ModeSheet: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            HStack {
                Text("Dine-in or takeaway?").font(Theme.title(.title3))
                Spacer()
                Button { model.showModeSheet = false } label: {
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
            Text("No default. You choose every time.")
                .font(.subheadline)
                .foregroundStyle(Color.textSecondary)
            ModeChooser().padding(.top, Space.xs)
            Button("At a table? Scan its QR code", systemImage: "qrcode.viewfinder") {
                model.showModeSheet = false
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(0.45))
                    model.showTableScan = true
                }
            }
            .buttonStyle(GhostButtonStyle())
        }
        .padding(20)
        .presentationDetents([.height(320), .medium])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color.surface)
    }
}
