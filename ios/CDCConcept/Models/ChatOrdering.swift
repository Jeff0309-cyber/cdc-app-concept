import Foundation

/// Chat ordering for the demo: turns "something spicy under $65" into real menu items.
///
/// Simple keyword rules stand in for the AI model, so the pitch works offline and gives the same
/// answer every time. Whatever does the understanding, the rules around it stay the same: it can only
/// suggest dishes that are on the menu and in stock, prices always come from the menu, and nothing is
/// ordered until the customer confirms the normal checkout summary.
enum ChatOrdering {
    struct Reply: Equatable {
        let text: String
        let itemIDs: [String]
    }

    static let examples = ["Something spicy under $65", "A light lunch under 600 kcal", "Chicken, but no curry", "A cold drink"]

    static func reply(to message: String, menu: [MenuItem]) -> Reply {
        let text = message.lowercased()
        var items = menu.filter { !$0.isSoldOut }
        var understood: [String] = []

        func has(_ words: String...) -> Bool { words.contains { text.contains($0) } }
        func without(_ words: String...) -> Bool {
            words.contains { word in ["no ", "without ", "not ", "不要", "唔要", "走"].contains { text.contains($0 + word) } }
        }

        // What kind of thing: a drink, a snack, or (by default) a main dish.
        if has("drink", "tea", "coffee", "飲", "茶", "咖啡") {
            items = items.filter { $0.category == .drinks }
            understood.append("a drink")
            if has("cold", "iced", "凍") {
                items = items.filter { $0.name.lowercased().contains("iced") || $0.name.lowercased().contains(" ice") }
                understood.append("cold")
            }
        } else if has("snack", "tart", "dessert", "小食", "蛋撻") {
            items = items.filter { $0.category == .snacks }
            understood.append("a snack")
        } else {
            items = items.filter { $0.category.isMain }
        }

        if has("spicy", "hot and", "辣") {
            items = items.filter { $0.nutrition?.isSpicy == true }
            understood.append("spicy")
        }
        if has("light", "healthy", "kcal", "calorie", "輕", "健康") {
            items = items.filter { ($0.nutrition?.kcal ?? .max) < 600 }
            understood.append("under 600 kcal")
        }
        if has("vegetarian", "veggie", "素") {
            items = items.filter { $0.nutrition?.isVegetarian == true }
            understood.append("vegetarian")
        }

        let ingredients: [(words: [String], allergen: Allergen, name: String)] = [
            (["chicken", "雞"], .chicken, "chicken"), (["beef", "牛"], .beef, "beef"),
            (["pork", "豬"], .pork, "pork"), (["fish", "eel", "seafood", "鰻", "魚"], .seafood, "seafood"),
        ]
        for ingredient in ingredients {
            if ingredient.words.contains(where: { word in without(word) }) {
                items = items.filter { !($0.nutrition?.contains.contains(ingredient.allergen) ?? false) }
                understood.append("no \(ingredient.name)")
            } else if ingredient.words.contains(where: { text.contains($0) }) {
                items = items.filter { $0.nutrition?.contains.contains(ingredient.allergen) ?? false }
                understood.append(ingredient.name)
            }
        }
        if without("curry", "咖喱") {
            items = items.filter { $0.category != .curry }
            understood.append("no curry")
        } else if has("curry", "咖喱") {
            items = items.filter { $0.category == .curry }
            understood.append("curry")
        }

        if let cap = priceCap(in: text) {
            items = items.filter { $0.price <= cap }
            understood.append("under \(Money.format(cap))")
        }

        let picks = Array(items.sorted { $0.price < $1.price }.prefix(3))
        let summary = understood.isEmpty ? "what's good today" : understood.joined(separator: ", ")
        if picks.isEmpty {
            return Reply(text: "Nothing on today's menu is \(summary). Try asking for a bit less.", itemIDs: [])
        }
        return Reply(text: "For \(summary), here's what's on today. Tap + to add one. Prices are from the menu, and you'll confirm everything at checkout.",
                     itemIDs: picks.map(\.id))
    }

    /// "under $65", "below 50", "less than 60", "max $45", "$50". Not "under 600 kcal".
    static func priceCap(in text: String) -> Double? {
        // A number followed by "kcal" or "cal" is energy, not a price.
        let pattern = #"(?:under|below|less than|max|within|budget|cheaper than|<)\s*\$?\s*(\d+(?:\.\d+)?)(?![\d.])(?!\s*k?cal)|\$\s*(\d+(?:\.\d+)?)"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return nil }
        for group in 1...2 {
            if let range = Range(match.range(at: group), in: text), let value = Double(text[range]) {
                return value
            }
        }
        return nil
    }
}
