import SwiftUI

/// Dine-in at the table: scan the QR code on the table, order and pay from your seat,
/// then collect at the counter when your number is called.
struct TableScanSheet: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            HStack {
                Text("Scan the table's QR code").font(Theme.title(.title3))
                Spacer()
                Button { model.showTableScan = false } label: {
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
            viewfinder
            VStack(alignment: .leading, spacing: Space.s) {
                step("1", "Scan the code on your table")
                step("2", "Order and pay from your seat")
                step("3", "Collect at the counter when your number is called")
            }
            Button("Demo: scan table 12 at 長沙灣道") { model.seatAtTable(12) }
                .buttonStyle(PrimaryButtonStyle())
            Text("Guests can do this without installing the app: on iPhone the table's code can open an App Clip.")
                .font(.caption)
                .foregroundStyle(Color.textSecondary)
        }
        .padding(20)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color.surface)
    }

    /// The simulator has no camera, so the demo shows a viewfinder with a sample table code.
    private var viewfinder: some View {
        ZStack {
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .fill(Color.brandDeep)
            QRCodeView(text: "CDC-TABLE:csw:12")
                .frame(width: 132, height: 132)
                .padding(10)
                .background(Color.qrPaper, in: RoundedRectangle(cornerRadius: Radius.input, style: .continuous))
            ViewfinderCorners()
                .stroke(Color.brandAction, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .frame(width: 200, height: 200)
        }
        .frame(height: 240)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Camera viewfinder showing table 12's QR code")
    }

    private func step(_ number: String, _ text: String) -> some View {
        HStack(spacing: Space.s) {
            Text(number)
                .font(.footnote.weight(.bold))
                .foregroundStyle(Color.onDeep)
                .frame(width: 24, height: 24)
                .background(Color.brandDeep, in: Circle())
            Text(text).font(.subheadline).foregroundStyle(Color.textPrimary)
        }
    }
}

/// The four corner brackets of a camera viewfinder.
private struct ViewfinderCorners: Shape {
    func path(in rect: CGRect) -> Path {
        let length: CGFloat = 28
        var path = Path()
        for (x, y, dx, dy) in [(rect.minX, rect.minY, 1.0, 1.0), (rect.maxX, rect.minY, -1.0, 1.0),
                               (rect.minX, rect.maxY, 1.0, -1.0), (rect.maxX, rect.maxY, -1.0, -1.0)] {
            path.move(to: CGPoint(x: x, y: y + dy * length))
            path.addLine(to: CGPoint(x: x, y: y))
            path.addLine(to: CGPoint(x: x + dx * length, y: y))
        }
        return path
    }
}
