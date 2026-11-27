import SwiftUI

/// Chat ordering: say what you feel like, get real dishes from today's menu, add them to the same
/// cart, and confirm a normal checkout summary. The model never sets prices.
struct ChatOrderView: View {
    @Environment(AppModel.self) private var model
    @State private var messages: [Message] = []
    @State private var draft = ""
    @FocusState private var focused: Bool

    struct Message: Identifiable {
        let id = UUID()
        let fromCustomer: Bool
        let text: String
        var itemIDs: [String] = []
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: Space.m) {
                    bubble(Message(fromCustomer: false,
                                   text: "Tell me what you feel like and I'll pick from today's menu at \(model.branch.zh). Nothing is ordered until you confirm."))
                    FlowLayout(spacing: Space.s) {
                        ForEach(ChatOrdering.examples, id: \.self) { example in
                            Chip(title: example, isOn: false) { send(example) }
                        }
                    }
                    ForEach(messages) { message in
                        bubble(message).id(message.id)
                    }
                    Text("Demo: simple keyword rules stand in for the AI model, so it works offline. Prices always come from the menu.")
                        .font(.caption)
                        .foregroundStyle(Color.textSecondary)
                }
                .padding(Space.m)
            }
            .onChange(of: messages.count) {
                if let last = messages.last {
                    withAnimation(.easeOut(duration: Motion.large)) { proxy.scrollTo(last.id, anchor: .top) }
                }
            }
        }
        .screenBackground()
        .navigationTitle("Ask what to eat")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .safeAreaInset(edge: .bottom) { inputBar }
        .task {
            // Rehearsals: `-chatAsk "Something spicy under $65"` asks it straight away.
            if messages.isEmpty, let ask = UserDefaults.standard.string(forKey: "chatAsk") { send(ask) }
        }
    }

    private var inputBar: some View {
        VStack(spacing: Space.s) {
            if model.cartCount > 0 {
                Button { model.mode == nil ? (model.showModeSheet = true) : model.push(.checkout) } label: {
                    Text("Review order · \(model.cartCount) · \(Money.format(model.subtotal))").monospacedDigit()
                }
                .buttonStyle(PrimaryButtonStyle())
            }
            HStack(spacing: Space.s) {
                TextField("Something spicy under $65…", text: $draft)
                    .focused($focused)
                    .submitLabel(.send)
                    .onSubmit { send(draft) }
                    .padding(.horizontal, 14)
                    .frame(minHeight: Touch.minimum)
                    .background(Color.surface, in: Capsule())
                    .overlay(Capsule().strokeBorder(Color.hairline))
                Button { send(draft) } label: {
                    Image(systemName: "arrow.up")
                        .font(.headline)
                        .foregroundStyle(Color.onAction)
                        .frame(width: Touch.minimum, height: Touch.minimum)
                        .background(Color.brandAction, in: Circle())
                }
                .buttonStyle(PressScale())
                .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty)
                .accessibilityLabel("Send")
            }
        }
        .padding(.horizontal, Space.m)
        .padding(.vertical, 10)
        .background(Color.canvas.opacity(0.97))
    }

    private func send(_ text: String) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        draft = ""
        messages.append(Message(fromCustomer: true, text: text))
        let reply = ChatOrdering.reply(to: text, menu: model.menu)
        messages.append(Message(fromCustomer: false, text: reply.text, itemIDs: reply.itemIDs))
    }

    @ViewBuilder private func bubble(_ message: Message) -> some View {
        if message.fromCustomer {
            Text(message.text)
                .font(.body)
                .foregroundStyle(Color.onDeep)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color.brandDeep, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.leading, Space.xxl)
        } else {
            VStack(alignment: .leading, spacing: Space.s) {
                Label {
                    Text(message.text).font(.body).foregroundStyle(Color.textPrimary)
                } icon: {
                    Image(systemName: "sparkles").foregroundStyle(Color.brandPrimary)
                }
                ForEach(message.itemIDs, id: \.self) { id in
                    DishRow(item: model.item(id))
                        .padding(.top, Space.xs)
                }
            }
            .brandCard(padding: 14)
            .padding(.trailing, message.itemIDs.isEmpty ? Space.xxl : 0)
        }
    }
}
