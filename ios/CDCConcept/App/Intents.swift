import AppIntents

/// "Order my usual" for Siri, Shortcuts and Spotlight: the fastest path for regulars.
struct OrderMyUsualIntent: AppIntent {
    static let title: LocalizedStringResource = "Order my usual"
    static let description = IntentDescription("Opens the app with your usual order ready to pay. It asks dine-in or takeaway first.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        AppModel.current?.orderUsualFromSiri()
        return .result()
    }
}

struct CDCShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: OrderMyUsualIntent(),
                    phrases: ["Order my usual in \(.applicationName)", "Get my usual from \(.applicationName)"],
                    shortTitle: "Order my usual",
                    systemImageName: "takeoutbag.and.cup.and.straw")
    }
}
