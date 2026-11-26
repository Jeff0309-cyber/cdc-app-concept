import Foundation
import Testing
@testable import CDCConcept

/// The review fixes that live in app logic, checked so they can't quietly break.
@MainActor
struct AppModelTests {
    /// Mei, takeaway, Baked Pork Chop Rice Set ($57) and Iced Lemon Tea ($15). Nothing is saved to disk.
    private func lunchOrder() -> AppModel {
        let model = AppModel(storage: nil)
        model.mode = .takeaway
        model.add("p1")
        model.add("d2")
        return model
    }

    private func status(of couponID: String, in model: AppModel) -> CouponStatus? {
        model.walletCoupons.first { $0.id == couponID }?.status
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
        #expect(status(of: "c1", in: model) == nil)  // spent, so it has left the wallet
        #expect(model.couponHistory.first?.id == id)
        #expect(model.order(id)?.status == .inProgress)
        #expect(model.points == pointsBefore + 67)  // $72 less the $5 coupon
        #expect(model.tab == .orders)
        #expect(model.paths[.orders] == [.order(id)])
        #expect(model.cart.isEmpty)
    }

    @Test("r4: guest orders are saved too, but never used to personalise")
    func guestOrdersSaved() throws {
        let model = lunchOrder()
        model.continueAsGuest()
        model.placeOrder()
        let id = try #require(model.pendingOrderID)
        model.completePayment()
        #expect(model.order(id)?.isGuest == true)
        #expect(model.ordersInProgress.contains { $0.id == id })
        #expect(model.plan == nil)
        #expect(!model.memberOrders.contains { $0.id == id })
    }

    @Test("r5: nothing is ordered until dine-in or takeaway is chosen")
    func modeRequiredBeforePaying() {
        let model = AppModel(storage: nil)
        model.add("p1")
        model.placeOrder()
        #expect(model.showModeSheet)
        #expect(model.pendingOrderID == nil)
    }

    @Test("r5: the one-tap usual asks dine-in or takeaway first, then orders the usual from history")
    func usualAsksForModeFirst() {
        let model = AppModel(storage: nil)
        model.orderUsual()
        #expect(model.showModeSheet)
        #expect(model.cart.isEmpty)
        model.choose(.dineIn)
        #expect(model.mode == .dineIn)
        #expect(model.quantity(of: "p1") == 1)  // Mei's usual
        #expect(model.paths[.home] == [.checkout])
    }

    @Test("r7: Favourites lists every favourite branch")
    func favouritesListsAll() {
        let model = AppModel(storage: nil)
        model.branchTab = .favourites
        #expect(Set(model.branchList.map(\.id)) == ["csw", "hkbc", "pakdat"])
    }

    @Test("Branch list: 30 real branches across all three regions, nearest first")
    func branchListCoversHongKong() {
        let model = AppModel(storage: nil)
        let ids = SampleData.branches.map(\.id)
        #expect(Set(ids).count == ids.count)
        #expect(Set(["hkbc", "north", "pakdat", "infinitus", "csw"]).isSubset(of: ids))  // seeds use these
        for region in Region.allCases {
            #expect(SampleData.branches.contains { $0.region == region })
        }
        let nearby = model.branchList
        #expect(nearby.count == SampleData.branches.count)
        #expect(nearby.first?.id == "hkbc")
        #expect(zip(nearby, nearby.dropFirst()).allSatisfy { $0.km <= $1.km })
        #expect(nearby.last?.region == .newTerritories)
    }

    @Test("Branch search: English, Chinese, nicknames and regions")
    func branchSearch() {
        let matches = { (query: String) in SampleData.branches.filter { $0.matches(query) }.map(\.id) }
        #expect(matches("旺角") == ["argyle"])
        #expect(matches("mong kok") == ["argyle"])
        #expect(matches("TST") == ["starhouse"])
        #expect(matches("星光行") == ["starhouse"])
        #expect(matches("新界").count == SampleData.branches.filter { $0.region == .newTerritories }.count)
        #expect(matches("  ").count == SampleData.branches.count)
        #expect(matches("Narnia").isEmpty)
    }

    @Test("Recent branches come from the member's own orders, newest first")
    func recentBranchesFromOrders() {
        let model = AppModel(storage: nil)
        model.switchCustomer("sam")
        model.branchTab = .recent
        let recent = model.branchList.map(\.id)
        #expect(recent.first == "north")
        #expect(recent.contains("starhouse"))
        #expect(Set(recent).count == recent.count)
    }

    @Test("r8: sold-out items can't be added, and low stock caps the quantity")
    func stockLimits() {
        let model = AppModel(storage: nil)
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
        let model = AppModel(storage: nil)
        for target in SampleData.reviews.map(\.demo) + SampleData.solutions.map(\.demo) {
            model.showFixMap = true
            model.show(target)
            #expect(!model.showFixMap)
        }
        #expect(SampleData.reviews.count == 16)
        #expect(SampleData.solutions.count == 11)
    }
}

/// Solution 1: the behaviour engine reads each member's orders and decides what they see.
@MainActor
struct BehaviourEngineTests {
    @Test("Each sample customer lands in the segment their orders describe")
    func sampleSegments() {
        let model = AppModel(storage: nil)
        let expected: [String: Segment] = [
            "mei": .loyalRegular, "ben": .curiousRegular, "kit": .occasionalHabitual,
            "sam": .occasionalExplorer, "ivy": .loyalRegular,
        ]
        for (id, segment) in expected {
            model.switchCustomer(id)
            #expect(model.profile.segment == segment, "\(id)")
            #expect((model.profile.drift != nil) == (id == "ivy"), "\(id)")
        }
    }

    @Test("Each segment gets its own Home: streak, first taste, usual, drops, win-back")
    func eachSegmentLeadsDifferently() {
        let model = AppModel(storage: nil)
        let expected: [String: EnginePlan.Lead] = [
            "mei": .streak, "ben": .firstTaste, "kit": .usual, "sam": .drops, "ivy": .winBack(step: 1),
        ]
        for (id, lead) in expected {
            model.switchCustomer(id)
            #expect(model.plan?.lead == lead, "\(id)")
        }
    }

    @Test("A Loyal Regular gets recognition, and no discount from the engine")
    func loyalRegularNoDiscount() throws {
        let model = AppModel(storage: nil)
        model.switchCustomer("mei")
        let plan = try #require(model.plan)
        #expect(plan.offers.isEmpty)
        #expect(plan.profile.streakWeeks >= 4)
        #expect(model.walletCoupons.map(\.id) == ["c1"])  // only the one bought with points
    }

    @Test("A Habitual's usual is read from history: dish, weekday and time")
    func habitualUsual() throws {
        let model = AppModel(storage: nil)
        model.switchCustomer("kit")
        let profile = model.profile
        #expect(profile.usualItemID == "p5")
        #expect(profile.usualWeekday == 7)  // Saturday
        #expect(profile.usualMinuteOfDay == 12 * 60 + 30)
        model.mode = .dineIn
        model.orderUsual()
        #expect(model.cart == profile.usualLines)
    }

    @Test("A Curious Regular's first-taste coupon only works on the new dish")
    func firstTasteCoupon() throws {
        let model = AppModel(storage: nil)
        model.switchCustomer("ben")
        model.mode = .takeaway
        let offer = try #require(model.plan?.offers.first)
        #expect(offer.itemID == "p3")
        model.add("p1")
        model.toggleCoupon(offer.id)
        #expect(model.discount == 0)
        model.add("p3")
        #expect(model.discount == 5)
    }

    @Test("The win-back ladder: a new dish, then a gift, then a discount")
    func winBackLadder() throws {
        let model = AppModel(storage: nil)
        model.switchCustomer("ivy")
        var plan = try #require(model.plan)
        #expect(plan.lead == .winBack(step: 1))
        #expect(plan.offers.isEmpty)
        #expect(plan.winBackDish?.id == "p10")  // new, and chicken is what Ivy orders
        model.skipTwoWeeks()
        plan = try #require(model.plan)
        #expect(plan.lead == .winBack(step: 2))
        #expect(plan.offers.first?.title == "Free drink upgrade")
        #expect(model.inbox.earlier.map(\.id) == ["winback-1"])
        model.skipTwoWeeks()
        plan = try #require(model.plan)
        #expect(plan.lead == .winBack(step: 3))
        #expect(plan.offers.first?.value == 8)
    }

    @Test("A slower usual rhythm means a longer wait before drifting")
    func driftThresholdFollowsRhythm() {
        let model = AppModel(storage: nil)
        model.switchCustomer("kit")  // every 2 weeks, so drifting only after 28 days
        model.skipTwoWeeks()
        #expect(model.profile.drift == nil)
        model.switchCustomer("mei")  // every 3 days, so 2 weeks away is already drifting
        #expect(model.profile.drift?.step == 1)
    }

    @Test("Ordering again records the visit and resets the ladder")
    func orderingResetsLadder() throws {
        let model = AppModel(storage: nil)
        model.switchCustomer("ivy")
        model.skipTwoWeeks()
        let gift = try #require(model.plan?.offers.first)
        model.mode = .dineIn
        model.add("p4")
        model.toggleCoupon(gift.id)
        model.placeOrder()
        let id = try #require(model.pendingOrderID)
        model.completePayment()
        let order = try #require(model.order(id))
        #expect(order.lines.map(\.itemID) == ["p4"])
        #expect(order.branchID == model.branchID)
        #expect(order.couponID == gift.id)
        #expect(model.profile.drift == nil)
        #expect(model.plan?.lead == .streak)
        #expect(!model.walletCoupons.contains { $0.id == gift.id })
    }

    @Test("Personalisation off: the same Home and picks as everyone, and no engine offers")
    func personalisationOff() {
        let model = AppModel(storage: nil)
        model.switchCustomer("ben")
        model.settingBinding(\.personalisedPicks).wrappedValue = false
        #expect(model.plan == nil)
        #expect(model.picks.allSatisfy { !$0.isPersonal })
        #expect(model.walletCoupons.map(\.id) == ["c1"])
        #expect(!model.inbox.thisWeek.contains { $0.id == "first-taste" })
        #expect(model.segmentLabel(for: "ben") == "Personalisation off")
    }

    @Test("The weekly limit caps the Inbox, and messages off means none at all")
    func messageCap() {
        let model = AppModel(storage: nil)
        model.switchCustomer("mei")
        model.settingBinding(\.weeklyMessageCap).wrappedValue = 1
        #expect(model.inbox.thisWeek.count == 1)
        #expect(model.inbox.heldBack >= 1)
        model.settingBinding(\.offerMessages).wrappedValue = false
        #expect(model.inbox.thisWeek.isEmpty)
    }

    @Test("Orders, the chosen customer and settings are kept between launches")
    func keptBetweenLaunches() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("cdc-test-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let storage = DemoStorage(url: url)

        let first = AppModel(storage: storage)
        first.switchCustomer("kit")
        first.settingBinding(\.weeklyMessageCap).wrappedValue = 3
        first.mode = .takeaway
        first.add("p5")
        first.placeOrder()
        let id = try #require(first.pendingOrderID)
        first.completePayment()

        let second = AppModel(storage: storage)
        #expect(second.customerID == "kit")
        #expect(second.order(id)?.status == .collected)  // a meal from an earlier session is long collected
        #expect(second.settings.weeklyMessageCap == 3)
        #expect(second.profile.visitCount == first.profile.visitCount)
    }
}
