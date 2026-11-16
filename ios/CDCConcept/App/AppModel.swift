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
    var pickupSlot = "asap"

    // MARK: Payment, orders, wallet
    var paymentPhase: PaymentPhase?
    var pendingOrderID: String?
    var orders = SampleData.orders
    var activeOrderID: String?
    var coupons = SampleData.coupons
    var points = 1240
    var ledger = SampleData.ledger
    @ObservationIgnored private var nextOrderNumber = 128

    // MARK: Account and settings
    var isSignedIn = true
    var personalisedPicks = true
    var pushOffers = true
    var weeklyMessageCap = 2
    var easyMode = false

    // MARK: Drops
    var reservedDrop = false
    var notifyDrops: Set<String> = []

    // MARK: Pitch demo
    var showFixTags = true
    var simulatePaymentHang = false
    var showFixMap = false

    // MARK: Transient UI
    var showModeSheet = false
    var modeFollowUp: ModeFollowUp = .none
    var toast: String?
    @ObservationIgnored private var toastToken = 0

    // MARK: - Lookups

    var branch: Branch { branch(branchID) }

    func branch(_ id: String) -> Branch {
        SampleData.branches.first { $0.id == id } ?? SampleData.branches[0]
    }

    func item(_ id: String) -> MenuItem {
        menu.first { $0.id == id } ?? menu[0]
    }

    func order(_ id: String) -> Order? {
        orders.first { $0.id == id }
    }

    var activeOrder: Order? {
        activeOrderID.flatMap { order($0) }
    }

    var cartCount: Int {
        cart.reduce(0) { $0 + $1.quantity }
    }

    func quantity(of itemID: String) -> Int {
        cart.first { $0.itemID == itemID }?.quantity ?? 0
    }

    var subtotal: Double {
        roundToTenth(cart.reduce(0.0) { $0 + item($1.itemID).price * Double($1.quantity) })
    }

    var appliedCoupon: Coupon? {
        coupons.first { $0.id == appliedCouponID }
    }

    var discount: Double {
        guard let coupon = appliedCoupon, subtotal >= coupon.minimumSpend else { return 0 }
        return coupon.value
    }

    var total: Double {
        roundToTenth(max(0, subtotal - discount))
    }

    var availableCoupons: Int {
        coupons.filter { $0.status == .available }.count
    }

    var pickupSlots: [PickupSlot] {
        [
            PickupSlot(id: "asap", time: "ASAP", note: "~\(branch.waitMinutes) min"),
            PickupSlot(id: "1245", time: "12:45", note: "Quieter"),
            PickupSlot(id: "1300", time: "13:00", note: ""),
            PickupSlot(id: "1315", time: "13:15", note: "Quietest"),
        ]
    }

    var branchList: [Branch] {
        switch branchTab {
        case .nearby: SampleData.branches.sorted { $0.km < $1.km }
        case .favourites: SampleData.branches.filter { favourites.contains($0.id) }
        case .recent: ["csw", "hkbc"].map { branch($0) }
        }
    }

    var ordersInProgress: [Order] { orders.filter { $0.status != .collected } }
    var pastOrders: [Order] { orders.filter { $0.status == .collected } }

    func summary(of order: Order) -> String {
        order.lines.map { item($0.itemID).zh }.joined(separator: "、")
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

    func choose(_ newMode: DiningMode) {
        mode = newMode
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

    func remove(_ itemID: String) {
        guard let index = cart.firstIndex(where: { $0.itemID == itemID }) else { return }
        cart[index].quantity -= 1
        if cart[index].quantity <= 0 { cart.remove(at: index) }
        if let coupon = appliedCoupon, subtotal < coupon.minimumSpend { appliedCouponID = nil }
    }

    /// "Sold out here, try this instead."
    func swapIn(_ itemID: String) {
        category = item(itemID).category
        add(itemID)
    }

    /// One tap for the usual order. Asks dine-in or takeaway first if it hasn't been chosen.
    func orderUsual() {
        guard mode != nil else {
            modeFollowUp = .usual
            showModeSheet = true
            return
        }
        cart = [CartLine(itemID: "p1", quantity: 1)]
        push(.checkout)
        flash("Your usual is ready to pay")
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

    /// The order number is issued and saved before payment starts, and the coupon is only held,
    /// so a stuck payment can never lose the order or the coupon.
    func placeOrder() {
        guard let mode else {
            showModeSheet = true
            return
        }
        guard cartCount > 0 else { return }
        let id = "A\(nextOrderNumber)"
        nextOrderNumber += 1
        let amount = total
        var heldCouponID: String?
        if discount > 0, let coupon = appliedCoupon, let index = coupons.firstIndex(where: { $0.id == coupon.id }) {
            coupons[index].status = .held(orderID: id)
            heldCouponID = coupon.id
        }
        let newOrder = Order(id: id, date: "Today", lines: cart, total: amount, mode: mode, branchID: branchID,
                             payment: payment, status: .awaitingPayment, stage: 0, isGuest: !isSignedIn,
                             couponID: heldCouponID)
        orders.insert(newOrder, at: 0)
        pendingOrderID = id
        paymentPhase = .processing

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
        guard let id = pendingOrderID, let index = orders.firstIndex(where: { $0.id == id }) else { return }
        orders[index].status = .inProgress
        orders[index].stage = 0
        if let couponID = orders[index].couponID, let c = coupons.firstIndex(where: { $0.id == couponID }) {
            coupons[c].status = .used
            coupons[c].detail = "Used on order \(id)"
        }
        if isSignedIn {
            let earned = Int(orders[index].total.rounded())
            points += earned
            ledger.insert(LedgerEntry(date: "Today", detail: "Order \(id) · \(branch(orders[index].branchID).zh)",
                                      delta: "+\(earned) pts"), at: 0)
        }
        cart = []
        appliedCouponID = nil
        activeOrderID = id
        pendingOrderID = nil
        paymentPhase = nil
        paths[tab] = []
        open(.orders, [.order(id)])
        flash("Paid. Order \(id) is saved in Orders.")
        startProgress(of: id)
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

    private func releasePendingOrder() {
        guard let id = pendingOrderID else { return }
        if let couponID = order(id)?.couponID, let c = coupons.firstIndex(where: { $0.id == couponID }) {
            coupons[c].status = .available
        }
        orders.removeAll { $0.id == id }
        pendingOrderID = nil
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
        guard let index = orders.firstIndex(where: { $0.id == id }), orders[index].status == .inProgress else { return }
        orders[index].stage = stage
        if stage == 2 { flash("Order \(id) is ready for pickup") }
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

    // MARK: - Pitch demo

    /// Jumps to the screen that answers a review, or that shows one of the three solutions.
    func show(_ target: DemoTarget) {
        showFixMap = false
        switch target {
        case .paymentHang:
            seedCart()
            appliedCouponID = "c1"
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
        case .orders:
            open(.orders)
        case .homeAskMode:
            mode = nil
            open(.home)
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
            open(.orders, [.order("A119")])
        case .home:
            open(.home)
        case .inbox:
            open(.home, [.inbox])
        case .privacy:
            open(.me, [.privacy])
        case .feedback:
            open(.orders, [.order("A119"), .feedback("A119")])
        case .fixed:
            open(.me, [.fixed])
        case .drops:
            open(.drops)
        }
    }

    private func seedCart() {
        if cart.isEmpty {
            cart = [CartLine(itemID: "p1", quantity: 1), CartLine(itemID: "d2", quantity: 1)]
        }
        if mode == nil { mode = .takeaway }
    }

    /// Launch arguments for rehearsals and screenshots, for example `-demoScreen r1` or `-fixTags NO`.
    func applyLaunchArguments() {
        let defaults = UserDefaults.standard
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
        case "fixmap":
            showFixMap = true
        default:
            break
        }
    }
}
