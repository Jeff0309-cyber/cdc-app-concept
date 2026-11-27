import SwiftUI
import Observation

enum PaymentPhase: Equatable {
    case processing, issue
}

enum ModeFollowUp {
    case none, usual
}

enum BranchTab: Hashable {
    case nearby, favourites, recent
}

/// A member's privacy choices, saved per member.
struct MemberSettings: Codable, Equatable {
    /// Use my orders to personalise Home, picks and offers.
    var personalisedPicks = true
    /// Send me offer messages in the Inbox.
    var offerMessages = true
    var weeklyMessageCap = 2
}

/// Everything the app keeps on the phone between launches.
struct SavedState: Codable {
    var seededAt: Date
    var customerID: String
    var dayOffset: Int
    /// Each member's recorded orders.
    var histories: [String: [Order]]
    /// Orders placed without signing in. Saved on the phone, never used to personalise.
    var guestOrders: [Order]
    var settings: [String: MemberSettings]
}

/// Reads and writes `SavedState` as a JSON file in Application Support.
struct DemoStorage {
    let url: URL

    static var standard: DemoStorage {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("CDCConcept", isDirectory: true)
        return DemoStorage(url: folder.appendingPathComponent("demo-state.json"))
    }

    func load() -> SavedState? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(SavedState.self, from: data)
    }

    func save(_ state: SavedState) {
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(state).write(to: url, options: .atomic)
        } catch {
            print("CDCConcept couldn't save the demo state: \(error)")
        }
    }
}

/// All app state and actions. Everything runs on sample data with no network calls,
/// so the concept works offline and behaves the same way in every pitch.
@MainActor
@Observable
final class AppModel {
    // MARK: Navigation
    var tab: AppTab = .home
    var paths: [AppTab: [Route]] = [:]

    // MARK: Ordering
    var mode: DiningMode?
    var branchID = "csw"
    var favourites = ["csw", "hkbc", "pakdat"]
    var branchTab: BranchTab = .nearby
    var category: MenuCategory = .signature
    let menu = SampleData.menu
    var cart: [CartLine] = []
    var appliedCouponID: String?
    var payment: PaymentMethod = .octopus
    /// The chosen pickup slot, in minutes after midnight. Nil means as soon as possible.
    var pickupMinutes: Int?
    var pickupDay: SlotDay = .today
    /// Dine-in at a table, from the table's QR code.
    var tableNumber: Int?
    var showTableScan = false
    /// Greener choices for takeaway. Each one is worth a few points.
    var noCutlery = false
    var ownContainer = false
    var menuSection: MenuSection = .menu
    var dietFilters: Set<DietFilter> = []
    var favouriteDishes: Set<String> = ["p1", "p4"]

    // MARK: Group lunch
    /// Colleagues who have joined the organiser's link. Nil when there's no group order.
    var groupLines: [GroupLine]?
    var groupMyItemID = "p1"
    var groupCompanyAccount = false
    @ObservationIgnored private var orderingForGroup = false

    // MARK: The order record (saved between launches)
    private(set) var customerID: String
    /// Days the pitch demo has moved time forward.
    private(set) var dayOffset: Int
    private(set) var histories: [String: [Order]]
    private(set) var guestOrders: [Order]
    private var settingsByCustomer: [String: MemberSettings]
    @ObservationIgnored private var seededAt: Date
    private let storage: DemoStorage?

    // MARK: Payment
    var paymentPhase: PaymentPhase?
    var pendingOrderID: String?
    var activeOrderID: String?

    // MARK: Account
    var isSignedIn = true
    var easyMode = false

    // MARK: Drops
    var reservedDrop = false
    var notifyDrops: Set<String> = []

    // MARK: Pitch demo
    var showFixTags = true
    var simulatePaymentHang = false
    var showFixMap = false
    /// Pitch: Club 100 and messages are down at the lunch rush. Orders still go through.
    private(set) var simulateOutage = false
    /// Pitch: the "12:30 is full" choice, opened straight away.
    var fullSlotPrompt: KitchenSlot?
    /// Pitch: opens "Problem with my order" on the order ticket.
    var problemOrderID: String?

    /// The running model, for Siri and Shortcuts.
    static weak var current: AppModel?

    // MARK: Transient UI
    var showModeSheet = false
    var modeFollowUp: ModeFollowUp = .none
    var toast: String?
    @ObservationIgnored private var toastToken = 0

    /// Loads the saved order record. Pass `storage: nil` for a fresh, unsaved model (used by tests).
    init(storage: DemoStorage? = .standard, now: Date = .now) {
        self.storage = storage
        var state = storage?.load() ?? Self.freshState(now: now)
        let everyOrder = state.histories.values.flatMap { $0 } + state.guestOrders
        let untouched = !everyOrder.contains { $0.placedAt > state.seededAt }
        if untouched && !Calendar.current.isDate(state.seededAt, inSameDayAs: now) {
            // Nobody has ordered since the demo was set up on an earlier day, so rebuild the stories around today.
            let fresh = Self.freshState(now: now)
            state.histories = fresh.histories
            state.guestOrders = fresh.guestOrders
            state.seededAt = now
            state.dayOffset = 0
        }
        if !SampleData.customers.contains(where: { $0.id == state.customerID }) {
            state.customerID = SampleData.customers[0].id
        }
        customerID = state.customerID
        dayOffset = state.dayOffset
        histories = state.histories.mapValues { Self.settled($0) }
        guestOrders = Self.settled(state.guestOrders)
        settingsByCustomer = state.settings
        seededAt = state.seededAt
    }

    nonisolated private static func freshState(now: Date) -> SavedState {
        SavedState(seededAt: now, customerID: SampleData.customers[0].id, dayOffset: 0,
                   histories: SampleData.histories(now: now), guestOrders: SampleData.guestOrders(now: now),
                   settings: [:])
    }

    /// Orders left from an earlier session: unpaid ones were never charged, and paid meals are long collected.
    nonisolated private static func settled(_ orders: [Order]) -> [Order] {
        orders.compactMap { order in
            guard order.status != .awaitingPayment else { return nil }
            var order = order
            order.status = .collected
            order.stage = 2
            return order
        }
    }

    // MARK: - Member and time

    /// Today, moved forward by the pitch demo's "Move on 2 weeks".
    var now: Date {
        Calendar.current.date(byAdding: .day, value: dayOffset, to: .now) ?? .now
    }

    var customer: SampleCustomer {
        SampleData.customers.first { $0.id == customerID } ?? SampleData.customers[0]
    }

    var settings: MemberSettings {
        settingsByCustomer[customerID] ?? MemberSettings()
    }

    /// The signed-in member's recorded orders.
    var memberOrders: [Order] {
        histories[customerID] ?? []
    }

    // MARK: - Behaviour engine

    var profile: BehaviourProfile {
        BehaviourEngine.profile(orders: memberOrders, menu: menu, now: now)
    }

    /// What the engine decided. Nil for guests, with personalisation off, and before there's enough history.
    var plan: EnginePlan? {
        guard isSignedIn, settings.personalisedPicks else { return nil }
        return BehaviourEngine.plan(for: profile, menu: menu)
    }

    var picks: [Pick] {
        guard let plan else { return SampleData.generalPicks }
        let personal = BehaviourEngine.picks(for: plan, menu: menu)
        return personal.isEmpty ? SampleData.generalPicks : personal
    }

    var inbox: Inbox {
        guard isSignedIn else { return Inbox() }
        return BehaviourEngine.inbox(plan: plan, messagesOn: settings.offerMessages, weeklyCap: settings.weeklyMessageCap,
                                     menu: menu, branches: SampleData.branches)
    }

    /// A short label for the pitch controls, e.g. "Curious Regular" or "Drifting · step 2 of 3".
    func segmentLabel(for id: String) -> String {
        if settingsByCustomer[id]?.personalisedPicks == false { return "Personalisation off" }
        let profile = BehaviourEngine.profile(orders: histories[id] ?? [], menu: menu, now: now)
        guard let segment = profile.segment else { return "New member" }
        if let drift = profile.drift { return "Drifting · step \(drift.step) of 3" }
        return segment.title
    }

    // MARK: - Lookups

    var branch: Branch { branch(branchID) }

    func branch(_ id: String) -> Branch {
        SampleData.branches.first { $0.id == id } ?? SampleData.branches[0]
    }

    func item(_ id: String) -> MenuItem {
        menu.first { $0.id == id } ?? menu[0]
    }

    /// Orders shown in the Orders tab, newest first. Guests only see the guest orders saved on this phone.
    var orders: [Order] {
        (isSignedIn ? memberOrders + guestOrders : guestOrders).sorted { $0.placedAt > $1.placedAt }
    }

    var ordersInProgress: [Order] { orders.filter { $0.status != .collected } }
    var pastOrders: [Order] { orders.filter { $0.status == .collected } }

    func order(_ id: String) -> Order? {
        (memberOrders + guestOrders).first { $0.id == id }
    }

    var pendingOrder: Order? {
        pendingOrderID.flatMap { order($0) }
    }

    /// The order being prepared right now, shown at the top of Home.
    var activeOrder: Order? {
        guard let id = activeOrderID, let order = order(id), order.status == .inProgress else { return nil }
        return order
    }

    func summary(of order: Order) -> String {
        order.lines.map { item($0.itemID).zh }.joined(separator: "、")
    }

    var cartCount: Int {
        cart.reduce(0) { $0 + $1.quantity }
    }

    func quantity(of itemID: String) -> Int {
        cart.filter { $0.itemID == itemID }.reduce(0) { $0 + $1.quantity }
    }

    func price(of line: CartLine) -> Double {
        (item(line.itemID).price + line.unitExtra) * Double(line.quantity)
    }

    var subtotal: Double {
        roundToTenth(cart.reduce(0.0) { $0 + price(of: $1) })
    }

    // MARK: - Wallet and points

    /// The coupon bought with points, plus whatever the engine offers this member now. Spent coupons drop out.
    var walletCoupons: [Coupon] {
        guard isSignedIn else { return [] }
        let spent = Set(memberOrders.filter { $0.status != .awaitingPayment }.compactMap(\.couponID))
        let pending = pendingOrder
        return ([SampleData.pointsCoupon] + (plan?.offers ?? []))
            .filter { !spent.contains($0.id) }
            .map { coupon in
                var coupon = coupon
                if let pending, pending.couponID == coupon.id {
                    coupon.status = .held(orderID: pending.id)
                }
                return coupon
            }
    }

    /// Orders where the member used a coupon, newest first.
    var couponHistory: [Order] {
        memberOrders.filter { $0.usedCoupon && $0.status != .awaitingPayment }.sorted { $0.placedAt > $1.placedAt }
    }

    var appliedCoupon: Coupon? {
        walletCoupons.first { $0.id == appliedCouponID }
    }

    /// Offers from the engine pause in nearly-full slots, so they move people to quieter times
    /// instead of adding to the rush. A coupon bought with points always works.
    func isPausedBySlot(_ coupon: Coupon) -> Bool {
        coupon.id != SampleData.pointsCoupon.id && (chosenSlot?.isNearlyFull ?? false)
    }

    func isEligible(_ coupon: Coupon) -> Bool {
        if isPausedBySlot(coupon) { return false }
        if let itemID = coupon.itemID, quantity(of: itemID) == 0 { return false }
        return subtotal >= coupon.minimumSpend
    }

    /// What a coupon still needs before it applies, e.g. "Spend $50 to use".
    func requirement(for coupon: Coupon) -> String {
        if isPausedBySlot(coupon) { return "Paused while \(chosenSlot?.label ?? "this slot") is nearly full. Pick a quieter time" }
        if let itemID = coupon.itemID, quantity(of: itemID) == 0 { return "Add \(item(itemID).name) to use" }
        return "Spend \(Money.format(coupon.minimumSpend)) to use"
    }

    var discount: Double {
        guard let coupon = appliedCoupon, isEligible(coupon) else { return 0 }
        return min(coupon.value, subtotal)
    }

    var total: Double {
        roundToTenth(max(0, subtotal - discount))
    }

    /// 400 welcome points, less 200 spent on the lunch coupon, plus 1 point per dollar on every order.
    var points: Int {
        let earned = memberOrders.filter { $0.status != .awaitingPayment && $0.pointsPending != true }
            .reduce(0) { $0 + Self.pointsEarned(by: $1) }
        return 400 - 200 + earned
    }

    /// Points waiting while Club 100 is down. They arrive when it's back.
    var pendingPoints: Int {
        memberOrders.filter { $0.status != .awaitingPayment && $0.pointsPending == true }
            .reduce(0) { $0 + Self.pointsEarned(by: $1) }
    }

    /// One point per dollar the member paid, plus any greener-choice points.
    /// On a company-paid group lunch, points come from the organiser's own dish only.
    static func pointsEarned(by order: Order) -> Int {
        let base = order.companyAccount == true
            ? order.lines.reduce(0.0) { sum, line in
                sum + (SampleData.menu.first { $0.id == line.itemID }?.price ?? 0) * Double(line.quantity)
            }
            : order.total
        return Int(base.rounded()) + (order.greenerPoints ?? 0)
    }

    /// Every 500 points earns a free lunch set.
    static let rewardStep = 500
    var nextRewardAt: Int { (points / Self.rewardStep + 1) * Self.rewardStep }
    let nextRewardName = "a free lunch set"

    var ledger: [LedgerEntry] {
        let calendar = Calendar.current
        var entries = memberOrders.filter { $0.status != .awaitingPayment }.map { order in
            let greener = (order.greenerPoints ?? 0) > 0 ? " · greener choice" : ""
            let pending = order.pointsPending == true ? " · pending until Club 100 is back" : ""
            return LedgerEntry(id: order.id, date: order.placedAt,
                               detail: "Order \(order.id) · \(branch(order.branchID).zh)\(greener)\(pending)",
                               delta: "+\(Self.pointsEarned(by: order)) pts")
        }
        let today = calendar.startOfDay(for: .now)
        if let bought = calendar.date(byAdding: .day, value: -3, to: today) {
            entries.append(LedgerEntry(id: "bought-c1", date: bought, detail: "Bought the $5 lunch coupon", delta: "−200 pts"))
        }
        if let update = calendar.date(byAdding: .day, value: -18, to: today) {
            entries.append(LedgerEntry(id: "update", date: update, detail: "App update 6.0 · balance checked, nothing changed",
                                       delta: "±0"))
        }
        return entries.sorted { $0.date > $1.date }
    }

    // MARK: - Pickup and branches

    /// The kitchen's 5-minute slots at a branch (the current one by default).
    func slots(_ day: SlotDay, at branchID: String? = nil) -> [KitchenSlot] {
        SampleData.slots(at: branch(branchID ?? self.branchID), day: day)
    }

    /// As soon as possible: the earliest slot today that isn't full or nearly full.
    var asapSlot: KitchenSlot? {
        slots(.today).first { !$0.isFull && !$0.isNearlyFull }
    }

    var chosenSlot: KitchenSlot? {
        if let minutes = pickupMinutes, let slot = slots(pickupDay).first(where: { $0.minutes == minutes }) {
            return slot
        }
        return pickupDay == .today ? asapSlot : slots(.tomorrow).first { $0.minutes == 12 * 60 + 30 }
    }

    /// When a slot is full: the next slot here with room, and the nearest branch with room at the same time.
    func alternatives(to slot: KitchenSlot) -> (later: KitchenSlot?, nearby: (branch: Branch, slot: KitchenSlot)?) {
        let later = slots(slot.day).first { $0.minutes > slot.minutes && !$0.isFull && !$0.isNearlyFull }
        let here = branch
        let others = SampleData.branches.filter { $0.id != here.id }
            .sorted { here.coordinate.kilometres(to: $0.coordinate) < here.coordinate.kilometres(to: $1.coordinate) }
        for other in others {
            if let match = SampleData.slots(at: other, day: slot.day).first(where: { $0.minutes == slot.minutes }),
               !match.isFull, !match.isNearlyFull {
                return (later, (other, match))
            }
        }
        return (later, nil)
    }

    func choosePickup(_ slot: KitchenSlot?, day: SlotDay = .today, at branchID: String? = nil) {
        if let branchID, branchID != self.branchID {
            self.branchID = branchID
            flash("Branch set to \(branch.zh)")
        }
        pickupDay = slot?.day ?? day
        pickupMinutes = slot?.minutes
        fullSlotPrompt = nil
        if let coupon = appliedCoupon, !isEligible(coupon) { appliedCouponID = nil }
    }

    /// Points for greener choices on this order: no cutlery 5, your own container 10. Takeaway only.
    var greenerPoints: Int {
        guard mode == .takeaway else { return 0 }
        return (noCutlery ? 5 : 0) + (ownContainer ? 10 : 0)
    }

    var branchList: [Branch] {
        switch branchTab {
        case .nearby: SampleData.branches.sorted { $0.km < $1.km }
        case .favourites: SampleData.branches.filter { favourites.contains($0.id) }
        case .recent: recentBranches
        }
    }

    /// Branches this member (or guest) ordered from, most recent first.
    var recentBranches: [Branch] {
        var seen = Set<String>()
        return orders.compactMap { order in
            guard seen.insert(order.branchID).inserted else { return nil }
            return SampleData.branches.first { $0.id == order.branchID }
        }
    }

    static func greeting(at date: Date = .now) -> String {
        let hour = Calendar.current.component(.hour, from: date)
        if hour < 12 { return "Good morning" }
        return hour < 18 ? "Good afternoon" : "Good evening"
    }

    // MARK: - Bindings

    func binding<Value>(_ keyPath: ReferenceWritableKeyPath<AppModel, Value>) -> Binding<Value> {
        Binding(get: { self[keyPath: keyPath] }, set: { self[keyPath: keyPath] = $0 })
    }

    /// A binding to one of the member's privacy settings. Changes are saved straight away.
    func settingBinding<Value>(_ keyPath: WritableKeyPath<MemberSettings, Value>) -> Binding<Value> {
        Binding(get: { self.settings[keyPath: keyPath] }, set: { value in
            var updated = self.settings
            updated[keyPath: keyPath] = value
            self.settingsByCustomer[self.customerID] = updated
            self.persist()
        })
    }

    func pathBinding(for tab: AppTab) -> Binding<[Route]> {
        Binding(get: { self.paths[tab] ?? [] }, set: { self.paths[tab] = $0 })
    }

    var isPayingBinding: Binding<Bool> {
        Binding(get: { self.paymentPhase != nil }, set: { if !$0 { self.paymentPhase = nil } })
    }

    // MARK: - Navigation

    func push(_ route: Route) {
        paths[tab, default: []].append(route)
    }

    func open(_ tab: AppTab, _ routes: [Route] = []) {
        self.tab = tab
        paths[tab] = routes
    }

    // MARK: - Ordering

    /// The floating order button shows where people start orders (Home, Drops, Orders), and hides once
    /// they're ordering or paying.
    var showsOrderButton: Bool {
        [.home, .drops, .orders].contains(tab) && (paths[tab] ?? []).isEmpty && paymentPhase == nil
    }

    /// The floating order button: back to your cart if it has something in it, otherwise the menu.
    func startOrder() {
        if cart.isEmpty {
            open(.menu)
        } else {
            open(.menu, [.checkout])
        }
    }

    /// Siri and Shortcuts: "Order my usual".
    func orderUsualFromSiri() {
        open(.home)
        orderUsual()
    }

    func choose(_ newMode: DiningMode) {
        mode = newMode
        if newMode == .takeaway { tableNumber = nil }
        if showModeSheet {
            showModeSheet = false
            if modeFollowUp == .usual {
                modeFollowUp = .none
                orderUsual()
                return
            }
        }
        flash("\(newMode.title) selected")
    }

    func add(_ itemID: String) {
        let menuItem = item(itemID)
        guard !menuItem.isSoldOut else { return }
        let current = quantity(of: itemID)
        if let limit = menuItem.stockLimit, current >= limit {
            flash("That's all the stock left at this branch")
            return
        }
        if let index = cart.firstIndex(where: { $0.itemID == itemID }) {
            cart[index].quantity += 1
        } else {
            cart.append(CartLine(itemID: itemID, quantity: 1))
            flash("\(menuItem.name) added")
        }
    }

    /// Adds a dish with the customiser's choices. Each different set of choices is its own line.
    func add(_ itemID: String, options: [String], extra: Double, quantity count: Int = 1) {
        let menuItem = item(itemID)
        guard !menuItem.isSoldOut, count > 0 else { return }
        if let limit = menuItem.stockLimit, quantity(of: itemID) + count > limit {
            flash("That's all the stock left at this branch")
            return
        }
        let line = CartLine(itemID: itemID, quantity: count, options: options.isEmpty ? nil : options,
                            extra: extra == 0 ? nil : extra)
        if let index = cart.firstIndex(where: { $0.id == line.id }) {
            cart[index].quantity += count
        } else {
            cart.append(line)
        }
        flash("\(menuItem.name) added")
    }

    /// The stepper on one checkout line, so dishes with different choices change separately.
    func changeQuantity(of lineID: String, by delta: Int) {
        guard let index = cart.firstIndex(where: { $0.id == lineID }) else { return }
        let menuItem = item(cart[index].itemID)
        if delta > 0, let limit = menuItem.stockLimit, quantity(of: menuItem.id) >= limit {
            flash("That's all the stock left at this branch")
            return
        }
        cart[index].quantity += delta
        if cart[index].quantity <= 0 { cart.remove(at: index) }
        if let coupon = appliedCoupon, !isEligible(coupon) { appliedCouponID = nil }
    }

    func toggleFavouriteDish(_ itemID: String) {
        if favouriteDishes.contains(itemID) {
            favouriteDishes.remove(itemID)
        } else {
            favouriteDishes.insert(itemID)
        }
    }

    /// Dishes from the member's past orders, most recent first.
    var previousDishes: [MenuItem] {
        var seen = Set<String>()
        return orders.flatMap { $0.lines.map(\.itemID) }.filter { seen.insert($0).inserted }.map { item($0) }
    }

    func remove(_ itemID: String) {
        guard let index = cart.lastIndex(where: { $0.itemID == itemID }) else { return }
        cart[index].quantity -= 1
        if cart[index].quantity <= 0 { cart.remove(at: index) }
        if let coupon = appliedCoupon, !isEligible(coupon) { appliedCouponID = nil }
    }

    /// "Sold out here, try this instead."
    func swapIn(_ itemID: String) {
        category = item(itemID).category
        add(itemID)
    }

    /// The member's usual order, from their history. Asks dine-in or takeaway first if it hasn't been chosen.
    func orderUsual() {
        guard mode != nil else {
            modeFollowUp = .usual
            showModeSheet = true
            return
        }
        let usual = profile.usualLines
        cart = usual.isEmpty ? [CartLine(itemID: "p1", quantity: 1)] : usual
        push(.checkout)
        flash("Your usual is ready to pay")
    }

    /// Applies an offer from the Inbox or Home, then goes to the quickest place to use it.
    func useOffer(_ couponID: String) {
        appliedCouponID = couponID
        if !cart.isEmpty {
            push(.checkout)
            return
        }
        let usual = profile.usualLines
        if mode != nil, !usual.isEmpty {
            cart = usual
            push(.checkout)
            flash("Your usual, with your offer applied")
        } else {
            open(.menu)
            flash("Your offer will apply at checkout")
        }
    }

    func toggleCoupon(_ id: String) {
        appliedCouponID = appliedCouponID == id ? nil : id
    }

    func toggleFavourite(_ id: String) {
        if let index = favourites.firstIndex(of: id) {
            favourites.remove(at: index)
        } else {
            favourites.append(id)
        }
    }

    func addAndOpenMenu(_ itemID: String) {
        if mode == nil { mode = .takeaway }
        category = item(itemID).category
        add(itemID)
        paths[.home] = []
        open(.menu)
    }

    func reorder(_ orderID: String) {
        guard let past = order(orderID) else { return }
        cart = past.lines
        mode = past.mode
        branchID = past.branchID
        push(.checkout)
        flash("Same order, same branch, ready to pay")
    }

    // MARK: - Payment

    private var highestOrderNumber: Int {
        let numbers = histories.values.flatMap { $0 }.compactMap { Int($0.id.dropFirst()) }
        return max(127, numbers.max() ?? 0)
    }

    private var highestGuestNumber: Int {
        max(3381, guestOrders.compactMap { Int($0.id.dropFirst(2)) }.max() ?? 0)
    }

    /// Records the order before payment starts. The coupon is only held, so a stuck payment can never lose
    /// the order or the coupon.
    func placeOrder() {
        guard let mode else {
            showModeSheet = true
            return
        }
        guard cartCount > 0 else { return }
        let member = isSignedIn
        let id = member ? "A\(highestOrderNumber + 1)" : "G-\(highestGuestNumber + 1)"
        let coupon = discount > 0 ? appliedCoupon : nil
        var newOrder = Order(id: id, placedAt: now, lines: cart, total: total, mode: mode, branchID: branchID,
                             payment: payment, status: .awaitingPayment, stage: 0, isGuest: !member,
                             couponID: coupon?.id, couponTitle: coupon?.title)
        newOrder.tableNumber = mode == .dineIn ? tableNumber : nil
        newOrder.isForTomorrow = pickupDay == .tomorrow ? true : nil
        newOrder.pickupLabel = (pickupMinutes != nil || pickupDay == .tomorrow) ? chosenSlot?.label : nil
        newOrder.orderKey = String(UUID().uuidString.prefix(8))
        newOrder.pointsPending = member && simulateOutage ? true : nil
        if member, greenerPoints > 0 {
            newOrder.greenerPoints = greenerPoints
            newOrder.greenerChoices = [noCutlery ? "No cutlery" : nil, ownContainer ? "Own container" : nil].compactMap { $0 }
        }
        if orderingForGroup, let group = groupLines {
            newOrder.groupLines = group
            newOrder.companyAccount = groupCompanyAccount ? true : nil
            if groupCompanyAccount {
                newOrder.total = roundToTenth(total + group.reduce(0) { $0 + item($1.itemID).price })
            }
        }
        if member {
            histories[customerID, default: []].append(newOrder)
        } else {
            guestOrders.append(newOrder)
        }
        pendingOrderID = id
        paymentPhase = .processing
        persist()

        let shouldHang = simulatePaymentHang
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(2.2))
            guard let self, self.paymentPhase == .processing, self.pendingOrderID == id else { return }
            if shouldHang {
                self.simulatePaymentHang = false
                self.paymentPhase = .issue
            } else {
                self.completePayment()
            }
        }
    }

    func completePayment() {
        guard let id = pendingOrderID else { return }
        updateOrder(id) { order in
            order.status = .inProgress
            order.stage = 0
        }
        let scheduled = order(id)?.isScheduled == true
        cart = []
        appliedCouponID = nil
        activeOrderID = id
        pendingOrderID = nil
        paymentPhase = nil
        if orderingForGroup {
            orderingForGroup = false
            groupLines = nil
            groupCompanyAccount = false
        }
        pickupMinutes = nil
        pickupDay = .today
        paths[tab] = []
        open(.orders, [.order(id)])
        persist()
        if scheduled {
            flash("Paid. Order \(id) is booked for tomorrow \(order(id)?.pickupLabel ?? ""). The kitchen starts it so it's ready when you arrive.")
        } else {
            flash("Paid. Order \(id) is saved in Orders.")
            startProgress(of: id)
        }
    }

    func keepWaiting() {
        paymentPhase = .processing
        let id = pendingOrderID
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.5))
            guard let self, self.paymentPhase == .processing, self.pendingOrderID == id else { return }
            self.completePayment()
        }
    }

    func payAnotherWay() {
        releasePendingOrder()
        paymentPhase = nil
        flash("You weren't charged, and your coupon is still applied. Pick another way to pay.")
    }

    func cancelPayment() {
        releasePendingOrder()
        appliedCouponID = nil
        paymentPhase = nil
        paths[tab] = []
        flash("Order cancelled. You weren't charged, and your coupon is back in your wallet.")
    }

    /// Drops an unpaid order. Its coupon goes back to "available" because nothing used it.
    private func releasePendingOrder() {
        orderingForGroup = false
        guard let id = pendingOrderID else { return }
        guestOrders.removeAll { $0.id == id }
        histories[customerID]?.removeAll { $0.id == id }
        pendingOrderID = nil
        persist()
    }

    private func updateOrder(_ id: String, _ change: (inout Order) -> Void) {
        if let index = guestOrders.firstIndex(where: { $0.id == id }) {
            change(&guestOrders[index])
            return
        }
        for key in [customerID] + histories.keys.filter({ $0 != customerID }) {
            guard var list = histories[key], let index = list.firstIndex(where: { $0.id == id }) else { continue }
            change(&list[index])
            histories[key] = list
            return
        }
    }

    private func startProgress(of id: String) {
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(5))
            self?.advance(id, to: 1)
            try? await Task.sleep(for: .seconds(7))
            self?.advance(id, to: 2)
        }
    }

    private func advance(_ id: String, to stage: Int) {
        updateOrder(id) { order in
            if order.status == .inProgress { order.stage = stage }
        }
        if stage == 2 && activeOrderID == id { flash("Order \(id) is ready for pickup") }
    }

    // MARK: - After the order

    /// "Problem with my order": remake or refund in two taps, sent to the branch.
    func reportProblem(_ orderID: String, issue: String, remedy: Remedy) {
        guard let past = order(orderID) else { return }
        updateOrder(orderID) { $0.problem = OrderProblem(issue: issue, remedy: remedy, reportedAt: now) }
        problemOrderID = nil
        persist()
        let place = branch(past.branchID).zh
        switch remedy {
        case .remake:
            flash("Sent to \(place). Show order \(orderID) at the counter and they'll make it again.")
        case .refund:
            flash("Refund of \(Money.format(past.total)) requested. It goes back to \(past.payment.title) in 1 to 3 days.")
        }
    }

    // MARK: - Dine-in at the table

    /// Scanning the QR code on a table: dine-in at that table, order and pay from the seat.
    func seatAtTable(_ number: Int, branchID: String = "csw") {
        self.branchID = branchID
        tableNumber = number
        mode = .dineIn
        showTableScan = false
        flash("Table \(number) at \(branch.zh). Order and pay here, then collect when your number is called.")
    }

    // MARK: - Group lunch

    /// Starts a group order. Colleagues join through a shared link and each pay their own way.
    func startGroupLunch() {
        groupLines = []
        groupCompanyAccount = false
        groupMyItemID = profile.usualLines.first?.itemID ?? "p1"
        push(.groupLunch)
    }

    /// Pitch: the next colleague opens the link and picks a dish.
    func colleagueJoins() {
        guard var lines = groupLines, lines.count < SampleData.groupColleagues.count else { return }
        let next = SampleData.groupColleagues[lines.count]
        lines.append(next)
        groupLines = lines
        flash("\(next.name) picked \(item(next.itemID).name)\(next.paid ? " and paid" : "")")
    }

    func colleaguePays(_ name: String) {
        guard let index = groupLines?.firstIndex(where: { $0.name == name }) else { return }
        groupLines?[index].paid = true
        groupLines?[index].paidWith = "PayMe"
        flash("\(name) paid with PayMe")
    }

    var groupIsReady: Bool {
        guard let lines = groupLines, !lines.isEmpty else { return false }
        return groupCompanyAccount || lines.allSatisfy(\.paid)
    }

    /// One ticket and one pickup slot for the whole group. The organiser pays for their own dish,
    /// or for everyone when the company account is on.
    func sendGroupOrder() {
        guard groupIsReady else { return }
        if mode == nil { mode = .takeaway }
        cart = [CartLine(itemID: groupMyItemID, quantity: 1)]
        appliedCouponID = nil
        orderingForGroup = true
        placeOrder()
    }

    // MARK: - Drops and account

    func toggleReservation() {
        reservedDrop.toggle()
        flash(reservedDrop ? "Reserved. One portion is set aside for you." : "Reservation cancelled")
    }

    func toggleNotify(_ id: String) {
        if notifyDrops.contains(id) {
            notifyDrops.remove(id)
        } else {
            notifyDrops.insert(id)
        }
    }

    func signIn() {
        isSignedIn = true
        flash("Signed in with just your phone number")
    }

    func continueAsGuest() {
        isSignedIn = false
        flash("Continuing as a guest. Your orders are still saved.")
    }

    func signOut() {
        isSignedIn = false
    }

    // MARK: - Pitch controls

    /// Signs in as another sample customer. Everything personal on screen comes from that customer's orders.
    func switchCustomer(_ id: String) {
        guard SampleData.customers.contains(where: { $0.id == id }) else { return }
        releasePendingOrder()
        customerID = id
        isSignedIn = true
        cart = []
        appliedCouponID = nil
        activeOrderID = nil
        paymentPhase = nil
        reservedDrop = false
        groupLines = nil
        tableNumber = nil
        pickupMinutes = nil
        pickupDay = .today
        // Old routes may point at the previous customer's orders. The engine screen stays open if it's showing.
        let keepEngine = paths[tab]?.last == .engine
        paths = [:]
        if keepEngine { paths[tab] = [.engine] }
        persist()
    }

    /// Pitch: Club 100 and messages go down at the lunch rush. Orders still go through, points wait,
    /// and arrive once it's back.
    func setOutage(_ on: Bool) {
        simulateOutage = on
        guard !on else {
            flash("Outage on: Club 100 and messages are down. Ordering still works.")
            return
        }
        let arriving = pendingPoints
        for key in Array(histories.keys) {
            histories[key] = histories[key]?.map { order in
                var order = order
                order.pointsPending = nil
                return order
            }
        }
        persist()
        flash(arriving > 0 ? "Club 100 is back. \(arriving) waiting points have arrived." : "Club 100 and messages are back.")
    }

    var outageBinding: Binding<Bool> {
        Binding(get: { self.simulateOutage }, set: { self.setOutage($0) })
    }

    /// Moves the simulated date on 2 weeks with no visits, so judges can watch the win-back ladder advance.
    func skipTwoWeeks() {
        dayOffset += 14
        persist()
        flash("Moved on 2 weeks to \(now.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))). No visits in between.")
    }

    func backToToday() {
        dayOffset = 0
        persist()
        flash("Back to today")
    }

    /// Restores every customer's starting history and settings, for the next rehearsal.
    func resetDemo(announce: Bool = true) {
        let fresh = Date.now
        histories = SampleData.histories(now: fresh)
        guestOrders = SampleData.guestOrders(now: fresh)
        settingsByCustomer = [:]
        seededAt = fresh
        dayOffset = 0
        cart = []
        appliedCouponID = nil
        activeOrderID = nil
        pendingOrderID = nil
        paymentPhase = nil
        reservedDrop = false
        groupLines = nil
        tableNumber = nil
        pickupMinutes = nil
        pickupDay = .today
        noCutlery = false
        ownContainer = false
        dietFilters = []
        menuSection = .menu
        fullSlotPrompt = nil
        problemOrderID = nil
        if simulateOutage { simulateOutage = false }
        persist()
        if announce { flash("Demo reset. Every customer is back to their starting history.") }
    }

    private func persist() {
        storage?.save(SavedState(seededAt: seededAt, customerID: customerID, dayOffset: dayOffset,
                                 histories: histories, guestOrders: guestOrders, settings: settingsByCustomer))
    }

    // MARK: - Toast

    func flash(_ message: String) {
        toastToken += 1
        let token = toastToken
        withAnimation(.easeOut(duration: 0.2)) { toast = message }
        AccessibilityNotification.Announcement(message).post()
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(2.6))
            guard let self, self.toastToken == token else { return }
            withAnimation(.easeIn(duration: 0.2)) { self.toast = nil }
        }
    }

    // MARK: - Pitch demo jumps

    /// Jumps to the screen that answers a review, or that shows one of the three solutions.
    func show(_ target: DemoTarget) {
        showFixMap = false
        if target != .signIn { isSignedIn = true }
        switch target {
        case .paymentHang:
            seedCart()
            appliedCouponID = SampleData.pointsCoupon.id
            simulatePaymentHang = true
            open(.menu, [.checkout])
        case .chargedNoTicket:
            seedCart()
            simulatePaymentHang = true
            open(.menu, [.checkout])
        case .checkout:
            seedCart()
            open(.menu, [.checkout])
        case .octopus:
            seedCart()
            payment = .octopus
            open(.menu, [.checkout])
        case .orders, .guestOrders:
            open(.orders)
        case .homeAskMode:
            // The one-tap usual asks dine-in or takeaway first, with nothing chosen for you.
            mode = nil
            open(.home)
            modeFollowUp = .usual
            showModeSheet = true
        case .menuAskMode:
            mode = nil
            open(.menu)
        case .favourites:
            branchTab = .favourites
            open(.home, [.branch])
        case .stock:
            if mode == nil { mode = .takeaway }
            category = .curry
            open(.menu)
        case .wallet:
            open(.me, [.wallet])
        case .signIn:
            open(.me, [.signIn])
        case .pastOrder:
            if let latest = pastOrders.first(where: { !$0.isGuest }) {
                open(.orders, [.order(latest.id)])
            } else {
                open(.orders)
            }
        case .home:
            open(.home)
        case .inbox:
            open(.home, [.inbox])
        case .privacy:
            open(.me, [.privacy])
        case .feedback:
            if let latest = pastOrders.first(where: { !$0.isGuest }) {
                open(.orders, [.order(latest.id), .feedback(latest.id)])
            } else {
                open(.orders)
            }
        case .fixed:
            open(.me, [.fixed])
        case .drops:
            open(.drops)
        case .engine:
            open(.me, [.engine])
        case .customer(let id):
            switchCustomer(id)
            open(.home)
        case .capacity:
            seedCart()
            choosePickup(nil)
            fullSlotPrompt = slots(.today).first { $0.isFull }
            open(.menu, [.checkout])
        case .tomorrow:
            seedCart()
            choosePickup(slots(.tomorrow).first { $0.minutes == 12 * 60 + 30 })
            open(.menu, [.checkout])
        case .dish:
            if mode == nil { mode = .takeaway }
            open(.menu, [.dish("p1")])
        case .problem:
            if let latest = pastOrders.first(where: { !$0.isGuest }) {
                problemOrderID = latest.id
                open(.orders, [.order(latest.id)])
            } else {
                open(.orders)
            }
        case .table:
            open(.home)
            showTableScan = true
        case .kitchen:
            open(.me, [.kitchen])
        case .outage:
            if !simulateOutage { setOutage(true) }
            open(.home)
        case .group:
            open(.home)
            startGroupLunch()
            colleagueJoins()
            colleagueJoins()
        case .chat:
            if mode == nil { mode = .takeaway }
            open(.menu, [.chat])
        case .diet:
            if mode == nil { mode = .takeaway }
            menuSection = .menu
            dietFilters = [.spicy]
            open(.menu)
        }
    }

    private func seedCart() {
        if cart.isEmpty {
            cart = [CartLine(itemID: "p1", quantity: 1), CartLine(itemID: "d2", quantity: 1)]
        }
        if mode == nil { mode = .takeaway }
    }

    /// Launch arguments for rehearsals and screenshots, for example `-customer ivy -demoScreen home`.
    func applyLaunchArguments() {
        let defaults = UserDefaults.standard
        if defaults.bool(forKey: "resetDemo") { resetDemo(announce: false) }
        if let id = defaults.string(forKey: "customer") { switchCustomer(id) }
        if defaults.object(forKey: "personalise") != nil {
            settingsByCustomer[customerID, default: MemberSettings()].personalisedPicks = defaults.bool(forKey: "personalise")
            persist()
        }
        if defaults.object(forKey: "skipDays") != nil {
            dayOffset = max(0, defaults.integer(forKey: "skipDays"))
            persist()
        }
        if defaults.object(forKey: "fixTags") != nil { showFixTags = defaults.bool(forKey: "fixTags") }
        if defaults.bool(forKey: "easyMode") { easyMode = true }
        guard let screen = defaults.string(forKey: "demoScreen") else { return }
        if let review = SampleData.reviews.first(where: { $0.id == screen }) {
            show(review.demo)
            return
        }
        if let feature = SampleData.solutions.first(where: { $0.id == screen }) {
            show(feature.demo)
            return
        }
        switch screen {
        case "home": open(.home)
        case "drops": open(.drops)
        case "orders": open(.orders)
        case "me": open(.me)
        case "engine": show(.engine)
        case "inbox": show(.inbox)
        case "wallet": show(.wallet)
        case "privacy": show(.privacy)
        case "menu":
            if mode == nil { mode = .takeaway }
            open(.menu)
        case "checkout":
            show(.checkout)
        case "payissue":
            show(.paymentHang)
            placeOrder()
            simulatePaymentHang = false
            paymentPhase = .issue
        case "live", "livehome":
            show(.checkout)
            simulatePaymentHang = false
            placeOrder()
            completePayment()
            if screen == "livehome" { open(.home) }
        case "modesheet":
            mode = nil
            showModeSheet = true
        case "branches", "recent":
            branchTab = screen == "recent" ? .recent : .nearby
            open(.home, [.branch])
        case "capacity": show(.capacity)
        case "tomorrow": show(.tomorrow)
        case "dish": show(.dish)
        case "problem": show(.problem)
        case "table": show(.table)
        case "kitchen": show(.kitchen)
        case "outage": show(.outage)
        case "group": show(.group)
        case "chat": show(.chat)
        case "diet": show(.diet)
        case "fixmap":
            showFixMap = true
        default:
            break
        }
    }
}
