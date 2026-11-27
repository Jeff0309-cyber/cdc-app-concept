import Foundation
import Testing
@testable import CDCConcept

/// The App 2.0 plan's new functions.
@MainActor
struct PlanFeatureTests {
    private func lunch() -> AppModel {
        let model = AppModel(storage: nil)
        model.mode = .takeaway
        model.add("p1")
        model.add("d2")
        return model
    }

    private func pay(_ model: AppModel) throws -> Order {
        model.placeOrder()
        let id = try #require(model.pendingOrderID)
        model.completePayment()
        return try #require(model.order(id))
    }

    // MARK: Capacity

    @Test("12:30 is full: ASAP skips full and nearly-full slots, and checkout offers a later slot or a quieter branch")
    func capacity() throws {
        let model = AppModel(storage: nil)
        let slots = model.slots(.today)
        let full = try #require(slots.first)
        #expect(full.label == "12:30" && full.isFull)
        #expect(slots[1].isNearlyFull)
        let asap = try #require(model.asapSlot)
        #expect(!asap.isFull && !asap.isNearlyFull)

        let options = model.alternatives(to: full)
        let later = try #require(options.later)
        #expect(later.minutes > full.minutes && !later.isNearlyFull)
        let nearby = try #require(options.nearby)
        #expect(nearby.branch.id != model.branchID && nearby.slot.label == "12:30" && !nearby.slot.isFull)

        model.choosePickup(nearby.slot, at: nearby.branch.id)
        #expect(model.branchID == nearby.branch.id)
        #expect(model.chosenSlot?.label == "12:30")
    }

    @Test("Engine offers pause in nearly-full slots; a coupon bought with points always works")
    func offersPauseNearCapacity() throws {
        let model = AppModel(storage: nil)
        model.switchCustomer("ben")
        let firstTaste = try #require(model.walletCoupons.first { $0.id.hasPrefix("first-") })
        let dish = try #require(firstTaste.itemID)
        model.mode = .takeaway
        model.add(dish)
        model.add("p1")
        #expect(model.isEligible(firstTaste))

        let nearlyFull = try #require(model.slots(.today).first { $0.isNearlyFull })
        model.choosePickup(nearlyFull)
        #expect(!model.isEligible(firstTaste))
        #expect(model.requirement(for: firstTaste).contains("nearly full"))
        #expect(model.isEligible(SampleData.pointsCoupon))
    }

    @Test("Order for tomorrow: booked for the slot, and the ticket says so")
    func tomorrow() throws {
        let model = lunch()
        model.choosePickup(model.slots(.tomorrow).first { $0.label == "12:30" })
        let order = try pay(model)
        #expect(order.isScheduled)
        #expect(order.pickupLabel == "12:30")
        #expect(order.stageTitle.contains("tomorrow"))
        #expect(model.pickupDay == .today)  // the next order starts from today again
    }

    // MARK: Dine-in, greener choices, problems

    @Test("Scanning a table QR means dine-in at that table; switching to takeaway clears it")
    func table() throws {
        let model = AppModel(storage: nil)
        model.seatAtTable(12)
        #expect(model.mode == .dineIn)
        #expect(model.tableNumber == 12)
        model.add("p1")
        let order = try pay(model)
        #expect(order.tableNumber == 12)
        model.choose(.takeaway)
        #expect(model.tableNumber == nil)
    }

    @Test("Greener choices earn points on takeaway orders")
    func greener() throws {
        let model = lunch()
        let before = model.points
        model.noCutlery = true
        model.ownContainer = true
        #expect(model.greenerPoints == 15)
        let order = try pay(model)
        #expect(order.greenerPoints == 15)
        #expect(model.points == before + Int(order.total.rounded()) + 15)
    }

    @Test("Problem with my order: remake or refund is recorded on the order")
    func problem() throws {
        let model = AppModel(storage: nil)
        let past = try #require(model.pastOrders.first { !$0.isGuest })
        model.reportProblem(past.id, issue: "Food was cold", remedy: .refund)
        #expect(model.order(past.id)?.problem?.remedy == .refund)
        #expect(model.order(past.id)?.problem?.issue == "Food was cold")
    }

    // MARK: Outage

    @Test("Lunch-rush outage: orders still go through, points wait and then arrive, each order has a unique key")
    func outage() throws {
        let model = lunch()
        let before = model.points
        model.setOutage(true)
        let order = try pay(model)
        #expect(order.status == .inProgress)
        #expect(order.pointsPending == true)
        #expect(order.orderKey?.count == 8)
        #expect(model.points == before)
        #expect(model.pendingPoints == Int(order.total.rounded()))
        model.setOutage(false)
        #expect(model.points == before + Int(order.total.rounded()))
        #expect(model.pendingPoints == 0)
    }

    // MARK: Group lunch

    @Test("Group lunch: ready when everyone has paid or the company pays; one ticket with everyone's dishes")
    func groupLunch() throws {
        let model = AppModel(storage: nil)
        model.startGroupLunch()
        #expect(!model.groupIsReady)
        model.colleagueJoins()
        model.colleagueJoins()
        #expect(model.groupIsReady)  // Cherry and Kelvin paid when they joined
        model.colleagueJoins()
        #expect(!model.groupIsReady)  // Mandy hasn't paid
        model.colleaguePays("Mandy")
        #expect(model.groupIsReady)

        model.groupCompanyAccount = true
        model.sendGroupOrder()
        let id = try #require(model.pendingOrderID)
        model.completePayment()
        let order = try #require(model.order(id))
        #expect(order.lines.count == 1)  // only the organiser's dish counts towards their own profile
        #expect(order.groupLines?.count == 3)
        #expect(order.companyAccount == true)
        let everyone = model.item(model.groupMyItemID).price + (order.groupLines ?? []).reduce(0) { $0 + model.item($1.itemID).price }
        #expect(order.total == roundToTenth(everyone))
        #expect(model.groupLines == nil)
    }

    // MARK: Dish page and menu

    @Test("Customiser: options add to the price, and different choices are separate lines")
    func customiser() {
        let model = AppModel(storage: nil)
        model.add("p1", options: ["Iced lemon tea +$3"], extra: 3)
        model.add("p1", options: ["Hot milk tea"], extra: 0)
        model.add("p1", options: ["Iced lemon tea +$3"], extra: 3)
        #expect(model.cart.count == 2)
        #expect(model.quantity(of: "p1") == 3)
        #expect(model.subtotal == 57 * 3 + 6)
        let iced = model.cart.first { $0.options == ["Iced lemon tea +$3"] }!
        model.changeQuantity(of: iced.id, by: -1)
        #expect(model.subtotal == 57 * 2 + 3)
    }

    @Test("Diet filters: spicy finds the spicy dishes, and there are no vegetarian mains yet")
    func dietFilters() {
        let spicy = SampleData.menu.filter { DietFilter.spicy.matches($0) }.map(\.id)
        #expect(Set(spicy) == ["p10", "p5", "p6"])
        #expect(!SampleData.menu.contains { $0.category.isMain && DietFilter.vegetarian.matches($0) })
        #expect(SampleData.menu.allSatisfy { $0.nutrition != nil })
    }

    @Test("Chat ordering suggests real, in-stock dishes within the asked price")
    func chatOrdering() {
        let menu = SampleData.menu
        let spicy = ChatOrdering.reply(to: "Something spicy under $65", menu: menu)
        #expect(Set(spicy.itemIDs) == ["p5", "p10"])  // the spicy curry chicken is sold out
        let light = ChatOrdering.reply(to: "A light lunch under 600 kcal", menu: menu)
        #expect(light.itemIDs == ["p9"])
        #expect(ChatOrdering.priceCap(in: "under 600 kcal") == nil)
        let chicken = ChatOrdering.reply(to: "Chicken, but no curry", menu: menu)
        #expect(!chicken.itemIDs.isEmpty)
        #expect(chicken.itemIDs.allSatisfy { id in
            let item = menu.first { $0.id == id }!
            return item.category != .curry && item.nutrition!.contains.contains(.chicken)
        })
        #expect(ChatOrdering.reply(to: "vegetarian main under $10", menu: menu).itemIDs.isEmpty)
    }

    // MARK: Guardrails

    @Test("A streak survives one missed week, but not two")
    func streakForgivesOneWeek() throws {
        let calendar = Calendar.current
        let now = Date()
        func visits(weeksAgo: [Int]) -> [Order] {
            weeksAgo.map { weeks in
                Order(id: "S\(weeks)", placedAt: calendar.date(byAdding: .day, value: -7 * weeks, to: now)!,
                      lines: [CartLine(itemID: "p1", quantity: 1)], total: 57, mode: .takeaway, branchID: "csw",
                      payment: .octopus, status: .collected, stage: 2)
            }
        }
        #expect(BehaviourEngine.streakWeeks(visits: visits(weeksAgo: [0, 1, 3, 4]), now: now, calendar: calendar) == 4)
        #expect(BehaviourEngine.streakWeeks(visits: visits(weeksAgo: [0, 2, 4]), now: now, calendar: calendar) == 2)
        #expect(BehaviourEngine.streakWeeks(visits: visits(weeksAgo: [0, 1, 2]), now: now, calendar: calendar) == 3)
    }

    @Test("Every plan function in the fix map has a screen to show")
    func planFeaturesHaveDemos() {
        let model = AppModel(storage: nil)
        for feature in SampleData.planFeatures {
            model.showFixMap = true
            model.show(feature.demo)
            #expect(!model.showFixMap)
        }
        #expect(SampleData.planFeatures.count == 9)
    }

    @Test("The floating order button hides while ordering")
    func orderButton() {
        let model = AppModel(storage: nil)
        #expect(model.showsOrderButton)
        model.push(.inbox)
        #expect(!model.showsOrderButton)
        model.open(.menu)
        #expect(!model.showsOrderButton)
    }
}
