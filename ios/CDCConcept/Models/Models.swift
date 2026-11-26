import SwiftUI

enum DiningMode: String, Hashable, CaseIterable, Codable {
    case dineIn, takeaway

    var title: String { self == .dineIn ? "Dine-in" : "Takeaway" }
    var chinese: String { self == .dineIn ? "堂食" : "外賣自取" }
    var symbol: String { self == .dineIn ? "fork.knife" : "bag" }
    /// Brown for dine-in and orange for takeaway, so the two can't be confused at a glance.
    var color: Color { self == .dineIn ? Theme.brown : Theme.orange }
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

    var color: Color { Color(hex: colorHex) }
    var isSoldOut: Bool { stock == .soldOut }

    var stockLimit: Int? {
        if case .low(let left) = stock { return left }
        return nil
    }
}

struct CartLine: Identifiable, Hashable, Codable {
    let itemID: String
    var quantity: Int
    var id: String { itemID }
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

    var usedCoupon: Bool { couponID != nil }

    var stageTitle: String {
        switch status {
        case .awaitingPayment: "Awaiting payment"
        case .collected: "Collected"
        case .inProgress: ["Paid · sent to kitchen", "Cooking", "Ready for pickup"][min(max(stage, 0), 2)]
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

struct PickupSlot: Identifiable {
    let id: String
    let time: String
    let note: String
}

/// Where a "Show me" button in the review → fix map jumps to.
enum DemoTarget: Hashable {
    case paymentHang, chargedNoTicket, checkout, octopus, orders, guestOrders, homeAskMode, menuAskMode
    case favourites, stock, wallet, signIn, pastOrder, home, inbox, privacy, feedback, fixed, drops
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
