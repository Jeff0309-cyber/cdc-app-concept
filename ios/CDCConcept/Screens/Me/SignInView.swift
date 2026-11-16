import SwiftUI

/// Phone number and a one-time code, nothing else. Fixes "asks for too much personal info".
struct SignInView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var phone = "9123 2316"
    @State private var codeSent = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                VStack(spacing: 2) {
                    Text("大家樂").font(.system(size: 36, weight: .black, design: .rounded)).foregroundStyle(Theme.brown)
                    Text("Club 100").font(.subheadline.weight(.bold)).foregroundStyle(Theme.mute)
                }
                .padding(.vertical, 10)

                VStack(alignment: .leading, spacing: 10) {
                    Text("MOBILE NUMBER")
                        .font(.system(.caption, design: .rounded, weight: .heavy))
                        .foregroundStyle(Theme.mute)
                    HStack(spacing: 0) {
                        Text("+852").font(.headline).padding(12).background(Theme.cream)
                        TextField("Phone number", text: $phone)
                            .keyboardType(.phonePad)
                            .font(.title3)
                            .padding(12)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Theme.line, lineWidth: 1.5))

                    if codeSent {
                        Text("6-DIGIT CODE SENT BY SMS")
                            .font(.system(.caption, design: .rounded, weight: .heavy))
                            .foregroundStyle(Theme.mute)
                            .padding(.top, 4)
                        HStack(spacing: 6) {
                            ForEach(Array("482913".enumerated()), id: \.offset) { _, digit in
                                Text(String(digit))
                                    .font(.title2.weight(.heavy))
                                    .frame(maxWidth: .infinity, minHeight: 46)
                                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Theme.line, lineWidth: 1.5))
                            }
                        }
                        Button("Verify and sign in") {
                            model.signIn()
                            dismiss()
                        }
                        .buttonStyle(PrimaryButtonStyle())
                    } else {
                        Button("Send code") { codeSent = true }
                            .buttonStyle(PrimaryButtonStyle())
                    }
                    NoteRow(systemImage: "checkmark.circle",
                            text: "That's all we need. Birthday and preferences are optional and can wait.")
                }
                .card()
                .fixTag("FIX · Phone number and code, nothing else")

                Button("Continue as guest") {
                    model.continueAsGuest()
                    dismiss()
                }
                .buttonStyle(GhostButtonStyle())
                Text("Guest orders are still saved on this phone.")
                    .font(.caption)
                    .foregroundStyle(Theme.green)
            }
            .padding(Theme.gutter)
        }
        .screenBackground()
        .navigationTitle("Sign in")
        .navigationBarTitleDisplayMode(.inline)
    }
}
