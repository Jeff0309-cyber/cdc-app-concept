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
                    Text("大家樂").font(.system(size: 36, weight: .bold)).tracking(Theme.tightTracking).foregroundStyle(Color.brandPrimary)
                    Text("Club 100").font(.subheadline.weight(.bold)).foregroundStyle(Color.textSecondary)
                }
                .padding(.vertical, 10)

                VStack(alignment: .leading, spacing: 10) {
                    Text("MOBILE NUMBER")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.textSecondary)
                    HStack(spacing: 0) {
                        Text("+852").font(.headline).padding(12).background(Color.canvas)
                        TextField("Phone number", text: $phone)
                            .keyboardType(.phonePad)
                            .font(.title3)
                            .padding(12)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: Radius.input, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: Radius.input, style: .continuous).strokeBorder(Color.hairline, lineWidth: 1.5))

                    if codeSent {
                        Text("6-DIGIT CODE SENT BY SMS")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.textSecondary)
                            .padding(.top, 4)
                        HStack(spacing: 6) {
                            ForEach(Array("482913".enumerated()), id: \.offset) { _, digit in
                                Text(String(digit))
                                    .font(.title2.weight(.heavy))
                                    .frame(maxWidth: .infinity, minHeight: 46)
                                    .overlay(RoundedRectangle(cornerRadius: Radius.input, style: .continuous).strokeBorder(Color.hairline, lineWidth: 1.5))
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
                .brandCard()
                .fixTag("r13 · Just a phone number and a code, nothing else")

                Button("Continue as guest") {
                    model.continueAsGuest()
                    dismiss()
                }
                .buttonStyle(GhostButtonStyle())
                Text("Guest orders are still saved on this phone.")
                    .font(.caption)
                    .foregroundStyle(Color.success)
            }
            .padding(Space.m)
        }
        .screenBackground()
        .navigationTitle("Sign in")
        .navigationBarTitleDisplayMode(.inline)
    }
}
