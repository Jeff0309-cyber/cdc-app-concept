import SwiftUI

enum DiningMode: String, Hashable, CaseIterable {
    case dineIn, takeaway

    var title: String { self == .dineIn ? "Dine-in" : "Takeaway" }
    var chinese: String { self == .dineIn ? "堂食" : "外賣自取" }
    var symbol: String { self == .dineIn ? "fork.knife" : "bag" }
    /// Brown for dine-in and orange for takeaway, so the two can't be confused at a glance.
    var color: Color { self == .dineIn ? Theme.brown : Theme.orange }
}

struct Branch: Identifiable, Hashable {
    let id: String
    let zh: String
    let area: String
    let address: String
    let km: Double
    let waitMinutes: Int
    let isBusy: Bool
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

    var color: Color { Color(hex: colorHex) }
    var isSoldOut: Bool { stock == .soldOut }

    var stockLimit: Int? {
        if case .low(let left) = stock { return left }
        return nil
    }
}

struct CartLine: Identifiable, Hashable {
    let itemID: String
    var quantity: Int
    var id: String { itemID }
}

enum CouponStatus: Hashable {
    case available
    /// Reserved while a payment is in flight. Only spent once the payment succeeds.
    case held(orderID: String)
    case used
}

struct Coupon: Identifiable, Hashable {
    let id: String
    let title: String
    var detail: String
    let value: Double
    let minimumSpend: Double
    var status: CouponStatus

    var isUsed: Bool { status == .used }
}

enum PaymentMethod: String, CaseIterable, Identifiable {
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

enum OrderStatus: Hashable {
    case awaitingPayment, inProgress, collected
}

struct Order: Identifiable, Hashable {
    let id: String
    var date: String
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

    var stageTitle: String {
        switch status {
        case .awaitingPayment: "Awaiting payment"
        case .collected: "Collected"
        case .inProgress: ["Paid · sent to kitchen", "Cooking", "Ready for pickup"][min(max(stage, 0), 2)]
        }
    }
}

struct LedgerEntry: Identifiable, Hashable {
    let id = UUID()
    let date: String
    let detail: String
    let delta: String
}

struct Pick: Identifiable {
    let itemID: String
    let reason: String
    var id: String { itemID }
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
enum DemoTarget {
    case paymentHang, chargedNoTicket, checkout, octopus, orders, homeAskMode, menuAskMode
    case favourites, stock, wallet, signIn, pastOrder, home, inbox, privacy, feedback, fixed, drops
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
