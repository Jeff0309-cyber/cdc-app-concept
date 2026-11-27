import SwiftUI

enum DiningMode: String, Hashable, CaseIterable, Codable {
    case dineIn, takeaway

    var title: String { self == .dineIn ? "Dine-in" : "Takeaway" }
    var chinese: String { self == .dineIn ? "堂食" : "外賣自取" }
    var symbol: String { self == .dineIn ? "fork.knife" : "bag" }
    /// Brown for dine-in and orange for takeaway, so the two can't be confused at a glance.
    var color: Color { self == .dineIn ? .dineIn : .takeaway }
}

/// The three regions Café de Coral groups its branch list by.
enum Region: String, CaseIterable, Identifiable, Hashable {
    case island, kowloon, newTerritories

    var id: String { rawValue }

    var title: String {
        switch self {
        case .island: "HK Island"
        case .kowloon: "Kowloon"
        case .newTerritories: "New Territories"
        }
    }

    /// Fits the filter chips on one line.
    var shortTitle: String { self == .newTerritories ? "NT" : title }

    var zh: String {
        switch self {
        case .island: "香港區"
        case .kowloon: "九龍區"
        case .newTerritories: "新界區"
        }
    }
}

struct Coordinate: Hashable {
    let latitude: Double
    let longitude: Double

    /// Straight-line (great-circle) distance in kilometres.
    func kilometres(to other: Coordinate) -> Double {
        let radians = Double.pi / 180
        let dLat = (other.latitude - latitude) * radians
        let dLon = (other.longitude - longitude) * radians
        let h = sin(dLat / 2) * sin(dLat / 2)
            + cos(latitude * radians) * cos(other.latitude * radians) * sin(dLon / 2) * sin(dLon / 2)
        return 2 * 6371 * asin(min(1, h.squareRoot()))
    }
}

struct Branch: Identifiable, Hashable {
    let id: String
    let zh: String
    let area: String
    let address: String
    /// The address exactly as Café de Coral's branch list gives it.
    let addressZH: String
    let region: Region
    let coordinate: Coordinate
    let waitMinutes: Int
    let isBusy: Bool

    /// Distance from the demo location. A real build would use the phone's location.
    var km: Double { SampleData.demoLocation.kilometres(to: coordinate) }

    var distanceText: String {
        let km = km
        if km < 1 { return "\(Int((km * 100).rounded()) * 10) m" }
        return km < 10
            ? "\(km.formatted(.number.precision(.fractionLength(1)))) km"
            : "\(Int(km.rounded())) km"
    }

    /// Short forms people type, e.g. "TST" for Tsim Sha Tsui.
    private static let nicknames: [String: String] = [
        "Tsim Sha Tsui": "TST", "Mong Kok": "MK", "Causeway Bay": "CWB", "Tseung Kwan O": "TKO",
        "Sham Shui Po": "SSP", "Kwun Tong": "KT", "Wong Tai Sin": "WTS", "To Kwa Wan": "TKW",
        "Tsuen Wan": "TW", "Yuen Long": "YL", "Tuen Mun": "TM",
    ]

    /// Matches the branch name, district, street (English or Chinese) or region.
    func matches(_ query: String) -> Bool {
        let query = query.trimmingCharacters(in: .whitespaces)
        if query.isEmpty { return true }
        let fields = [zh, area, address, addressZH, region.title, region.zh, Branch.nicknames[area] ?? ""]
        return fields.contains { $0.range(of: query, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
    }
}

enum MenuCategory: String, CaseIterable, Identifiable {
    case signature, chicken, curry, claypot, hotpot, healthy, drinks, snacks

    var id: String { rawValue }

    var title: String {
        switch self {
        case .signature: "Signatures 招牌"
        case .chicken: "Hainan Chicken 海南雞"
        case .curry: "Curry 咖喱"
        case .claypot: "Claypot 煲仔飯"
        case .hotpot: "Hotpot 火鍋"
        case .healthy: "Healthy 夠晒營"
        case .drinks: "Drinks 飲品"
        case .snacks: "Snacks 小食"
        }
    }

    /// How the category reads in a sentence: "You order curry most".
    var phrase: String {
        switch self {
        case .signature: "baked dishes"
        case .chicken: "Hainan chicken"
        case .curry: "curry"
        case .claypot: "claypot rice"
        case .hotpot: "hotpot"
        case .healthy: "lighter sets"
        case .drinks: "drinks"
        case .snacks: "snacks"
        }
    }

    /// Main dishes decide someone's taste. Drinks and snacks are add-ons.
    var isMain: Bool { self != .drinks && self != .snacks }
}

enum Stock: Hashable {
    case plenty
    case low(left: Int)
    case soldOut
}

struct MenuItem: Identifiable, Hashable {
    let id: String
    let name: String
    let zh: String
    let price: Double
    let category: MenuCategory
    let glyph: String
    let colorHex: UInt32
    var stock: Stock = .plenty
    var tag: String? = nil
    var alternativeID: String? = nil
    /// New on the menu. Used for first access and for win-back step 1.
    var isNew = false

    var color: Color { Theme.dishColor(colorHex) }
    var isSoldOut: Bool { stock == .soldOut }
    /// Sample nutrition and allergen data for the demo.
    var nutrition: Nutrition? { SampleData.nutrition[id] }
    /// The customiser's choices for this dish. Set meals come with a drink.
    var options: [OptionGroup] { category.isMain ? OptionGroup.setMeal : category == .drinks ? OptionGroup.drink : [] }

    var stockLimit: Int? {
        if case .low(let left) = stock { return left }
        return nil
    }
}

struct CartLine: Identifiable, Hashable, Codable {
    let itemID: String
    var quantity: Int
    /// Choices from the dish page, e.g. "Iced lemon tea +$3" or "Less sweet". Nil means the defaults.
    var options: [String]? = nil
    /// Extra cost per portion from those choices.
    var extra: Double? = nil

    var id: String { ([itemID] + (options ?? [])).joined(separator: "|") }
    var unitExtra: Double { extra ?? 0 }
}

// MARK: - Dish page

/// One group of choices on the dish page, e.g. the drink that comes with a set.
struct OptionGroup: Identifiable, Hashable {
    let id: String
    let title: String
    let choices: [Choice]

    struct Choice: Identifiable, Hashable {
        let name: String
        var extra: Double = 0
        var id: String { name }
        var label: String { extra > 0 ? "\(name) +\(Money.format(extra))" : name }
    }

    static let setMeal = [
        OptionGroup(id: "drink", title: "Drink with your set", choices: [
            Choice(name: "Hot milk tea"), Choice(name: "Hot lemon tea"), Choice(name: "Hot coffee"),
            Choice(name: "Iced lemon tea", extra: 3), Choice(name: "Iced milk tea", extra: 3), Choice(name: "No drink"),
        ]),
        OptionGroup(id: "sugar", title: "Sweetness", choices: [
            Choice(name: "Normal"), Choice(name: "Less sweet"), Choice(name: "No sugar"),
        ]),
    ]

    static let drink = [
        OptionGroup(id: "sugar", title: "Sweetness", choices: [
            Choice(name: "Normal"), Choice(name: "Less sweet"), Choice(name: "No sugar"),
        ]),
        OptionGroup(id: "ice", title: "Ice", choices: [
            Choice(name: "Normal ice"), Choice(name: "Less ice"), Choice(name: "No ice"),
        ]),
    ]
}

/// Sample nutrition for the demo. Real values would come from Café de Coral's nutrition list.
struct Nutrition: Hashable {
    let kcal: Int
    var contains: [Allergen] = []
    var isSpicy = false
    var isVegetarian = false
}

enum Allergen: String, CaseIterable, Hashable {
    case pork, beef, chicken, seafood, dairy, egg, gluten, soy, peanut

    var title: String { rawValue.capitalized }
}

/// The menu's dietary filters.
enum DietFilter: String, CaseIterable, Identifiable, Hashable {
    case spicy, vegetarian, noPork, noBeef, noSeafood, light

    var id: String { rawValue }

    var title: String {
        switch self {
        case .spicy: "Spicy 辣"
        case .vegetarian: "Vegetarian 素"
        case .noPork: "No pork"
        case .noBeef: "No beef"
        case .noSeafood: "No seafood"
        case .light: "Under 600 kcal"
        }
    }

    var systemImage: String {
        switch self {
        case .spicy: "flame"
        case .vegetarian: "leaf"
        case .light: "bolt.heart"
        default: "nosign"
        }
    }

    func matches(_ item: MenuItem) -> Bool {
        guard let n = item.nutrition else { return false }
        switch self {
        case .spicy: return n.isSpicy
        case .vegetarian: return n.isVegetarian
        case .noPork: return !n.contains.contains(.pork)
        case .noBeef: return !n.contains.contains(.beef)
        case .noSeafood: return !n.contains.contains(.seafood)
        case .light: return n.kcal < 600
        }
    }
}

/// The Order tab's sections.
enum MenuSection: String, CaseIterable, Identifiable {
    case menu, new, previous, favourites
    var id: String { rawValue }
    var title: String {
        switch self {
        case .menu: "Menu"
        case .new: "New"
        case .previous: "Previous"
        case .favourites: "Favourites"
        }
    }
}

// MARK: - Kitchen capacity

enum SlotDay: String, Hashable, Codable, CaseIterable {
    case today, tomorrow
    var title: String { self == .today ? "Today" : "Tomorrow" }
}

/// One 5-minute pickup slot at a branch: how many dishes the kitchen can make, and how many are booked.
struct KitchenSlot: Identifiable, Hashable {
    let day: SlotDay
    /// Minutes after midnight.
    let minutes: Int
    let booked: Int
    let capacity: Int

    var id: String { "\(day.rawValue)-\(minutes)" }
    var label: String { String(format: "%d:%02d", minutes / 60, minutes % 60) }
    var load: Double { Double(booked) / Double(capacity) }
    var isFull: Bool { booked >= capacity }
    /// Offers pause in slots this full, so they move people to quieter times instead of swamping the kitchen.
    var isNearlyFull: Bool { !isFull && load >= 0.9 }
    var isQuiet: Bool { load < 0.55 }

    var note: String {
        if isFull { return "Full" }
        if isNearlyFull { return "Almost full" }
        if isQuiet { return "Quiet" }
        return "\(capacity - booked) left"
    }
}

// MARK: - After the order

enum Remedy: String, Codable, Hashable {
    case remake, refund
}

/// "Problem with my order": what went wrong and what the customer asked for.
struct OrderProblem: Codable, Hashable {
    let issue: String
    let remedy: Remedy
    let reportedAt: Date
}

/// One ticket on the kitchen screen: app, counter and delivery orders share one queue.
struct KitchenTicket: Identifiable, Hashable {
    enum Channel: String { case app = "App", counter = "Counter", delivery = "Delivery" }
    let id: String
    let channel: Channel
    /// Promised time, minutes after midnight.
    let promised: Int
    let items: String
    var isLive = false
    var promisedLabel: String { String(format: "%d:%02d", promised / 60, promised % 60) }
}

/// A colleague's dish in a group lunch order.
struct GroupLine: Codable, Hashable, Identifiable {
    let name: String
    let itemID: String
    var paid: Bool
    var paidWith: String?
    var id: String { name }
}

enum CouponStatus: Hashable {
    case available
    /// Reserved while a payment is in flight. Only spent once the payment succeeds.
    case held(orderID: String)
}

/// An offer the behaviour engine has put in the member's wallet.
struct Coupon: Identifiable, Hashable {
    let id: String
    let title: String
    let detail: String
    let value: Double
    let minimumSpend: Double
    /// When set, the coupon only works on an order that includes this dish.
    var itemID: String? = nil
    var status: CouponStatus = .available
}

enum PaymentMethod: String, CaseIterable, Identifiable, Codable {
    case octopus, applePay, googlePay, card, payMe, alipayHK, weChatPay

    var id: String { rawValue }

    var title: String {
        switch self {
        case .octopus: "Octopus 八達通"
        case .applePay: "Apple Pay"
        case .googlePay: "Google Pay"
        case .card: "Visa / Mastercard"
        case .payMe: "PayMe"
        case .alipayHK: "AlipayHK"
        case .weChatPay: "WeChat Pay HK"
        }
    }

    var note: String? {
        switch self {
        case .octopus: "Pays in the Octopus app, no card tap"
        case .googlePay: "Back by request"
        case .card: "Saved card, 1 tap"
        default: nil
        }
    }
}

enum OrderStatus: Hashable, Codable {
    case awaitingPayment, inProgress, collected
}

/// One order. Paid orders are also the behaviour record: when, where, what, and whether a coupon was used.
struct Order: Identifiable, Hashable, Codable {
    let id: String
    var placedAt: Date
    var lines: [CartLine]
    var total: Double
    var mode: DiningMode
    var branchID: String
    var payment: PaymentMethod
    var status: OrderStatus
    /// 0 paid, 1 cooking, 2 ready.
    var stage: Int
    var isGuest = false
    var couponID: String? = nil
    var couponTitle: String? = nil
    /// Dine-in at a table: the number from the table's QR code.
    var tableNumber: Int? = nil
    /// The chosen pickup slot, e.g. "12:45". Nil means as soon as possible.
    var pickupLabel: String? = nil
    /// Ordered today for tomorrow. The kitchen starts it so it's ready at pickup.
    var isForTomorrow: Bool? = nil
    var problem: OrderProblem? = nil
    /// The unique key the order is sent with, so a retry can never make a second order or a second charge.
    var orderKey: String? = nil
    /// Points wait here while Club 100 is down, then arrive.
    var pointsPending: Bool? = nil
    /// Extra points for no cutlery or your own container.
    var greenerPoints: Int? = nil
    var greenerChoices: [String]? = nil
    /// Colleagues' dishes when this is a group lunch. `lines` holds only the organiser's own dish.
    var groupLines: [GroupLine]? = nil
    var companyAccount: Bool? = nil

    var usedCoupon: Bool { couponID != nil }
    var isScheduled: Bool { isForTomorrow == true }

    var stageTitle: String {
        switch status {
        case .awaitingPayment: return "Awaiting payment"
        case .collected: return "Collected"
        case .inProgress:
            if isScheduled { return "Scheduled for tomorrow \(pickupLabel ?? "")" }
            return ["Paid · sent to kitchen", "Cooking", "Ready for pickup"][min(max(stage, 0), 2)]
        }
    }
}

extension Coupon {
    /// Where the coupon came from, shown in the wallet.
    var origin: String {
        if id == SampleData.pointsCoupon.id { return "Bought with points" }
        if id.hasPrefix("first-") { return "First access for Curious Regulars" }
        if id.hasPrefix("gift-") { return "Win-back step 2" }
        if id.hasPrefix("welcome-back") { return "Win-back step 3" }
        return "Club 100"
    }
}

struct LedgerEntry: Identifiable, Hashable {
    let id: String
    let date: Date
    let detail: String
    let delta: String
}

/// A dish suggested on Home, with the reason it was suggested.
struct Pick: Identifiable, Hashable {
    let itemID: String
    let reason: String
    /// True when the reason comes from the member's own orders.
    var isPersonal = true
    var id: String { itemID }
}

/// A sample member for the pitch. Each one has a different order history.
struct SampleCustomer: Identifiable, Hashable {
    let id: String
    let name: String
    let story: String
    let phoneTail: String
}

struct UpcomingDrop: Identifiable {
    let id: String
    let title: String
    let detail: String
}


/// Where a "Show me" button in the review → fix map jumps to.
enum DemoTarget: Hashable {
    case paymentHang, chargedNoTicket, checkout, octopus, orders, guestOrders, homeAskMode, menuAskMode
    case favourites, stock, wallet, signIn, pastOrder, home, inbox, privacy, feedback, fixed, drops
    /// App 2.0 plan functions.
    case capacity, tomorrow, dish, problem, table, kitchen, outage, group, chat, diet
    /// The behaviour engine screen.
    case engine
    /// Home, signed in as one of the sample customers.
    case customer(String)
}

struct ReviewFix: Identifiable {
    let id: String
    /// 0 when the review was quoted without a star rating.
    let stars: Int
    let source: String
    let quote: String
    let fix: String
    let demo: DemoTarget
}

struct SolutionFeature: Identifiable {
    let id: String
    let tag: String
    let title: String
    let detail: String
    let demo: DemoTarget
}
