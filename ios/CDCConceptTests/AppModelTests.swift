import Testing
@testable import CDCConcept

/// The review fixes that live in app logic, checked so they can't quietly break.
@MainActor
struct AppModelTests {
    /// Takeaway, Baked Pork Chop Rice Set ($57) and Iced Lemon Tea ($15).
    private func lunchOrder() -> AppModel {
        let model = AppModel()
        model.mode = .takeaway
        model.add("p1")
        model.add("d2")
        return model
    }

    private func status(of couponID: String, in model: AppModel) -> CouponStatus? {
        model.coupons.first { $0.id == couponID }?.status
    }

    @Test("r1/r2: the order is saved and the coupon only held before payment finishes")
    func couponHeldWhilePaying() throws {
        let model = lunchOrder()
        model.toggleCoupon("c1")
        model.placeOrder()
        let id = try #require(model.pendingOrderID)
        #expect(model.order(id)?.status == .awaitingPayment)
        #expect(status(of: "c1", in: model) == .held(orderID: id))
        #expect(model.paymentPhase == .processing)
    }

    @Test("r1: cancelling a stuck payment returns the coupon and keeps the cart")
    func cancelReturnsCoupon() throws {
        let model = lunchOrder()
        model.toggleCoupon("c1")
        model.placeOrder()
        let id = try #require(model.pendingOrderID)
        model.cancelPayment()
        #expect(status(of: "c1", in: model) == .available)
        #expect(model.order(id) == nil)
        #expect(model.paymentPhase == nil)
        #expect(model.cartCount == 2)
    }

    @Test("r1: paying another way keeps the coupon applied")
    func payAnotherWayKeepsCoupon() {
        let model = lunchOrder()
        model.toggleCoupon("c1")
        model.placeOrder()
        model.payAnotherWay()
        #expect(model.appliedCouponID == "c1")
        #expect(status(of: "c1", in: model) == .available)
        #expect(model.discount == 5)
    }

    @Test("r2/r3: a successful payment spends the coupon, earns points and opens the order in Orders")
    func completingPayment() throws {
        let model = lunchOrder()
        model.toggleCoupon("c1")
        let pointsBefore = model.points
        model.placeOrder()
        let id = try #require(model.pendingOrderID)
        model.completePayment()
        #expect(status(of: "c1", in: model) == .used)
        #expect(model.order(id)?.status == .inProgress)
        #expect(model.points == pointsBefore + 67)  // $72 less the $5 coupon
        #expect(model.tab == .orders)
        #expect(model.paths[.orders] == [.order(id)])
        #expect(model.cart.isEmpty)
    }

    @Test("r4: guest orders are saved too")
    func guestOrdersSaved() throws {
        let model = lunchOrder()
        model.continueAsGuest()
        model.placeOrder()
        let id = try #require(model.pendingOrderID)
        model.completePayment()
        #expect(model.order(id)?.isGuest == true)
        #expect(model.ordersInProgress.contains { $0.id == id })
    }

    @Test("r5: nothing is ordered until dine-in or takeaway is chosen")
    func modeRequiredBeforePaying() {
        let model = AppModel()
        model.add("p1")
        model.placeOrder()
        #expect(model.showModeSheet)
        #expect(model.pendingOrderID == nil)
    }

    @Test("r5: the one-tap usual asks dine-in or takeaway first, then carries on")
    func usualAsksForModeFirst() {
        let model = AppModel()
        model.orderUsual()
        #expect(model.showModeSheet)
        #expect(model.cart.isEmpty)
        model.choose(.dineIn)
        #expect(model.mode == .dineIn)
        #expect(model.quantity(of: "p1") == 1)
        #expect(model.paths[.home] == [.checkout])
    }

    @Test("r7: Favourites lists every favourite branch")
    func favouritesListsAll() {
        let model = AppModel()
        model.branchTab = .favourites
        #expect(Set(model.branchList.map(\.id)) == ["csw", "hkbc", "pakdat"])
    }

    @Test("r8: sold-out items can't be added, and low stock caps the quantity")
    func stockLimits() {
        let model = AppModel()
        model.add("p6")  // sold out at this branch
        #expect(model.quantity(of: "p6") == 0)
        for _ in 0..<5 { model.add("p7") }  // only 2 left
        #expect(model.quantity(of: "p7") == 2)
    }

    @Test("A coupon drops off when the order falls below its minimum spend")
    func couponNeedsMinimumSpend() {
        let model = lunchOrder()
        model.toggleCoupon("c1")
        #expect(model.discount == 5)
        model.remove("p1")
        #expect(model.appliedCouponID == nil)
        #expect(model.discount == 0)
    }

    @Test("Every review and AI feature in the fix map has a screen to show")
    func everyFixHasADemo() {
        let model = AppModel()
        for review in SampleData.reviews {
            model.show(review.demo)
            #expect(!model.showFixMap)
        }
        #expect(SampleData.reviews.count == 16)
        #expect(SampleData.solutions.count == 8)
    }
}
