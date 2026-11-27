import Foundation

// The Solution 1 engine. It reads a member's recorded orders and decides what to show them.
//
// These are plain rules running on the phone. They stand in for the trained churn and uplift
// models in the deck, which need Club 100's order history and a holdout group.

/// The deck's four segments: how often someone visits, crossed with how much their order varies.
enum Segment: String, CaseIterable, Hashable {
    case loyalRegular, curiousRegular, occasionalHabitual, occasionalExplorer

    init(visitsOften: Bool, sameOrder: Bool) {
        switch (visitsOften, sameOrder) {
        case (true, true): self = .loyalRegular
        case (true, false): self = .curiousRegular
        case (false, true): self = .occasionalHabitual
        case (false, false): self = .occasionalExplorer
        }
    }

    var title: String {
        switch self {
        case .loyalRegular: "Loyal Regular"
        case .curiousRegular: "Curious Regular"
        case .occasionalHabitual: "Occasional Habitual"
        case .occasionalExplorer: "Occasional Explorer"
        }
    }

    var visitsOften: Bool { self == .loyalRegular || self == .curiousRegular }
    var sameOrder: Bool { self == .loyalRegular || self == .occasionalHabitual }

    /// The deck's playbook for the segment.
    var playbook: String {
        switch self {
        case .loyalRegular: "Recognition and streaks, no discounts"
        case .curiousRegular: "First access and coupons on new items"
        case .occasionalHabitual: "Their usual order at their usual time"
        case .occasionalExplorer: "Limited and festival drops"
        }
    }
}

/// A member whose gap since their last visit is much longer than their normal gap.
struct Drift: Hashable {
    /// Win-back step: 1 something new, 2 a small gift, 3 a discount.
    let step: Int
    let daysSinceLastVisit: Int
    /// Days without a visit before the member counts as drifting.
    let thresholdDays: Int
    /// Days until the next step if there's still no visit. Nil at step 3.
    let daysToNextStep: Int?
}

/// The thresholds behind every decision, in one place so they're easy to tune.
enum BehaviourRules {
    /// With fewer visits than this there's no pattern to read yet.
    static let minimumVisits = 3
    /// How many of the latest visits count as "recent".
    static let recentVisits = 10
    /// "Visits often": the usual gap between visits is a week or less.
    static let oftenGapDays = 7.0
    /// "Same order": one dish makes up at least this share of recent orders.
    static let sameOrderShare = 0.6
    /// A usual day needs at least this share of recent visits on the same weekday.
    static let usualDayShare = 0.6
    /// Drifting starts once the gap passes twice the usual gap, and never before this many days.
    static let driftFloorDays = 14
    /// Each win-back step lasts this long before the next one.
    static let ladderStepDays = 14
    /// At most one first-taste coupon in this many days.
    static let firstTasteCooldownDays = 14
    /// Streak lengths that earn a badge, in weeks.
    static let streakMilestones = [4, 8, 12, 26, 52]
}

/// What the app has worked out from a member's recorded orders.
struct BehaviourProfile {
    var visitCount = 0
    /// How many visits the "recent" figures below are counted over (at most `recentVisits`).
    var recentCount = 0
    var lastVisit: Date?
    var daysSinceLastVisit: Int?
    /// Median gap between visit days.
    var usualGapDays: Double?
    /// The main dish ordered most often in recent visits.
    var usualItemID: String?
    var usualItemCount = 0
    /// What they ordered the last time they had their usual dish.
    var usualLines: [CartLine] = []
    var distinctDishes = 0
    var categoryCounts: [MenuCategory: Int] = [:]
    var favouriteCategory: MenuCategory?
    var usualMinuteOfDay: Int?
    /// 1 (Sunday) to 7 (Saturday), when most recent visits fall on the same day.
    var usualWeekday: Int?
    var usualBranchID: String?
    var streakWeeks = 0
    /// Recent visits made without any coupon. The deck's north-star KPI, for one member.
    var couponFreeCount = 0
    var triedItemIDs: Set<String> = []
    var usedCouponIDs: Set<String> = []
    var daysSinceFirstTasteCoupon: Int?
    var segment: Segment?
    var drift: Drift?

    var nextStreakMilestone: Int {
        BehaviourRules.streakMilestones.first { $0 > streakWeeks } ?? streakWeeks + 1
    }
}

/// What the engine decided for one member: what leads on Home, which offers exist, and why.
struct EnginePlan {
    enum Lead: Hashable {
        case streak, firstTaste, usual, drops
        case winBack(step: Int)
    }

    let profile: BehaviourProfile
    let segment: Segment
    let lead: Lead
    /// New dishes shown in the lead card.
    var dishes: [MenuItem] = []
    /// The dish used for win-back step 1. Kept at later steps so the Inbox can show the earlier message.
    var winBackDish: MenuItem? = nil
    var offers: [Coupon] = []
    /// Told to the customer under "Why am I seeing this?".
    let why: String
    /// The green pitch tag on the lead card.
    let pitchTag: String
    /// For the judges: what the engine does.
    let action: String
    /// For the judges: what it holds back, or what happens next.
    let withheld: String
}

/// One Inbox message.
struct InboxItem: Identifiable, Hashable {
    enum Action: Hashable {
        case addDish(String), orderUsual, useOffer(String), openDrops, openFixed
    }

    let id: String
    let eyebrow: String
    let title: String
    let body: String
    let why: String
    var actionTitle: String? = nil
    var action: Action? = nil
    /// Set on earlier win-back steps: when it was sent and what happened.
    var sentNote: String? = nil
}

struct Inbox {
    var thisWeek: [InboxItem] = []
    /// Messages that were ready to send but are held back by the weekly limit.
    var heldBack = 0
    /// Earlier steps of the win-back ladder.
    var earlier: [InboxItem] = []
}

enum BehaviourEngine {
    // MARK: - Reading the history

    static func profile(orders: [Order], menu: [MenuItem], now: Date, calendar: Calendar = .current) -> BehaviourProfile {
        let byID = Dictionary(uniqueKeysWithValues: menu.map { ($0.id, $0) })
        let visits = orders.filter { $0.status != .awaitingPayment }.sorted { $0.placedAt < $1.placedAt }
        var profile = BehaviourProfile()
        profile.visitCount = visits.count
        guard let last = visits.last else { return profile }

        let recent = Array(visits.suffix(BehaviourRules.recentVisits))
        profile.recentCount = recent.count
        profile.lastVisit = last.placedAt
        profile.daysSinceLastVisit = max(0, days(from: last.placedAt, to: now, calendar))
        profile.triedItemIDs = Set(visits.flatMap { $0.lines.map(\.itemID) })
        profile.usedCouponIDs = Set(visits.compactMap(\.couponID))
        profile.couponFreeCount = recent.filter { !$0.usedCoupon }.count
        profile.daysSinceFirstTasteCoupon = visits
            .filter { $0.couponID?.hasPrefix("first-") == true }
            .map { max(0, days(from: $0.placedAt, to: now, calendar)) }
            .min()

        // Usual gap: the median number of days between visit days.
        var visitDays: [Date] = []
        for visit in visits {
            let day = calendar.startOfDay(for: visit.placedAt)
            if visitDays.last != day { visitDays.append(day) }
        }
        let recentDays = Array(visitDays.suffix(BehaviourRules.recentVisits + 1))
        let gaps = zip(recentDays, recentDays.dropFirst()).map {
            Double(calendar.dateComponents([.day], from: $0, to: $1).day ?? 0)
        }
        profile.usualGapDays = median(gaps)

        // Usual order: the main dish of each recent visit.
        let mains = recent.map { mainDish(of: $0, in: byID) }
        if let usual = mostCommon(mains.compactMap { $0?.id }) {
            profile.usualItemID = usual.value
            profile.usualItemCount = usual.count
            if let index = mains.lastIndex(where: { $0?.id == usual.value }) {
                profile.usualLines = recent[index].lines
            }
        }
        profile.distinctDishes = Set(mains.compactMap { $0?.id }).count
        let categories = mains.compactMap { $0?.category }
        for category in categories {
            profile.categoryCounts[category, default: 0] += 1
        }
        // A favourite needs at least two orders, so one-off dishes don't count as a taste.
        if let top = mostCommon(categories), top.count >= 2 {
            profile.favouriteCategory = top.value
        }

        // Usual time, day and branch.
        let minutes = recent.map {
            Double(calendar.component(.hour, from: $0.placedAt) * 60 + calendar.component(.minute, from: $0.placedAt))
        }
        if let middle = median(minutes) {
            profile.usualMinuteOfDay = Int((middle / 15).rounded()) * 15
        }
        if let day = mostCommon(recent.map { calendar.component(.weekday, from: $0.placedAt) }),
           Double(day.count) / Double(recent.count) >= BehaviourRules.usualDayShare {
            profile.usualWeekday = day.value
        }
        profile.usualBranchID = mostCommon(recent.map(\.branchID))?.value
        profile.streakWeeks = streakWeeks(visits: visits, now: now, calendar: calendar)

        // Segment and drifting need a pattern: enough visits, on more than one day.
        guard visits.count >= BehaviourRules.minimumVisits, let gap = profile.usualGapDays else { return profile }
        let share = Double(profile.usualItemCount) / Double(recent.count)
        profile.segment = Segment(visitsOften: gap <= BehaviourRules.oftenGapDays,
                                  sameOrder: share >= BehaviourRules.sameOrderShare)

        let threshold = driftThreshold(forGap: gap)
        let sinceLast = profile.daysSinceLastVisit ?? 0
        if sinceLast > threshold {
            let overdue = sinceLast - threshold
            let step = min(3, (overdue - 1) / BehaviourRules.ladderStepDays + 1)
            let toNext = step < 3 ? BehaviourRules.ladderStepDays - (overdue - 1) % BehaviourRules.ladderStepDays : nil
            profile.drift = Drift(step: step, daysSinceLastVisit: sinceLast, thresholdDays: threshold, daysToNextStep: toNext)
        }
        return profile
    }

    /// Days without a visit before a member counts as drifting: twice their usual gap, and never less than 14.
    static func driftThreshold(forGap gap: Double) -> Int {
        max(Int((gap * 2).rounded(.up)), BehaviourRules.driftFloorDays)
    }

    // MARK: - Deciding what to do

    /// Win-back offers belong to one absence, so a later absence gets a fresh offer.
    static func giftCoupon(episode: String) -> Coupon {
        Coupon(id: "gift-drink-\(episode)", title: "Free drink upgrade", detail: "On us · any order over $40",
               value: 3, minimumSpend: 40)
    }

    static func welcomeBackCoupon(episode: String) -> Coupon {
        Coupon(id: "welcome-back-\(episode)", title: "Welcome back: $8 off", detail: "Any order over $40",
               value: 8, minimumSpend: 40)
    }

    static func firstTasteCoupon(for dish: MenuItem) -> Coupon {
        Coupon(id: "first-\(dish.id)", title: "First taste: $5 off", detail: "On \(dish.name)",
               value: 5, minimumSpend: 0, itemID: dish.id)
    }

    /// Nil when there isn't enough history to place the member in a segment.
    static func plan(for profile: BehaviourProfile, menu: [MenuItem]) -> EnginePlan? {
        guard let segment = profile.segment, let gap = profile.usualGapDays else { return nil }
        let recent = profile.recentCount
        let usualName = menu.first { $0.id == profile.usualItemID }?.name ?? "the same dish"
        let newDishes = newDishes(for: profile, menu: menu)

        // Drifting comes first: the win-back ladder replaces the segment's normal lead.
        if let drift = profile.drift {
            let dish = newDishes.first ?? untriedDishes(for: profile, menu: menu).first
            let away = Phrase.days(drift.daysSinceLastVisit)
            let episode = profile.lastVisit.map(episodeKey) ?? "none"
            switch drift.step {
            case 1:
                var why = "You usually visit \(Phrase.gap(gap)), and it's been \(away)."
                if let dish {
                    why += dish.category == profile.favouriteCategory
                        ? " You order \(dish.category.phrase) most, and this dish is new."
                        : " This dish is new since your last visit."
                }
                return EnginePlan(profile: profile, segment: segment, lead: .winBack(step: 1),
                                  dishes: dish.map { [$0] } ?? [], winBackDish: dish,
                                  why: why,
                                  pitchTag: "S1 · Drifting, step 1 of 3: something new, no discount",
                                  action: "Shows a new dish that matches their taste. No money off.",
                                  withheld: "No gift or discount yet. If there's still no visit in \(Phrase.days(drift.daysToNextStep ?? 0)), step 2 sends a free drink upgrade.")
            case 2:
                return EnginePlan(profile: profile, segment: segment, lead: .winBack(step: 2),
                                  winBackDish: dish, offers: [giftCoupon(episode: episode)],
                                  why: "It's been \(away) since your last visit, and you usually visit \(Phrase.gap(gap)).",
                                  pitchTag: "S1 · Drifting, step 2 of 3: a small gift",
                                  action: "Sends a low-cost gift: a free drink upgrade, worth about $3.",
                                  withheld: "Still no discount. If there's no visit in \(Phrase.days(drift.daysToNextStep ?? 0)), step 3 sends $8 off.")
            default:
                return EnginePlan(profile: profile, segment: segment, lead: .winBack(step: 3),
                                  winBackDish: dish, offers: [welcomeBackCoupon(episode: episode)],
                                  why: "It's been \(away) since your last visit, and you usually visit \(Phrase.gap(gap)).",
                                  pitchTag: "S1 · Drifting, step 3 of 3: discount, the last resort",
                                  action: "Sends $8 off. A new dish and a free gift came first and didn't bring them back.",
                                  withheld: "Nothing further. The ladder resets as soon as they order.")
            }
        }

        let couponFree = "\(profile.couponFreeCount) of their last \(recent) visits were made without a coupon"
        switch segment {
        case .loyalRegular:
            let why = profile.streakWeeks > 0
                ? "You've visited in each of the last \(Phrase.weeks(profile.streakWeeks)), \(Phrase.gap(gap))."
                : "You visit \(Phrase.gap(gap)), and \(profile.usualItemCount) of your last \(recent) orders were \(usualName)."
            return EnginePlan(profile: profile, segment: segment, lead: .streak,
                              why: why,
                              pitchTag: "S1 · Loyal Regular: recognition, no discount",
                              action: "Recognises a regular with a streak and a badge to aim for.",
                              withheld: "No discount: \(couponFree), so a coupon here would only give margin away.")
        case .curiousRegular:
            let coolingDown = (profile.daysSinceFirstTasteCoupon ?? .max) < BehaviourRules.firstTasteCooldownDays
            var offers: [Coupon] = []
            if let dish = newDishes.first, !coolingDown {
                let coupon = firstTasteCoupon(for: dish)
                if !profile.usedCouponIDs.contains(coupon.id) { offers = [coupon] }
            }
            return EnginePlan(profile: profile, segment: segment, lead: .firstTaste,
                              dishes: Array(newDishes.prefix(2)), offers: offers,
                              why: "You tried \(profile.distinctDishes) different dishes in your last \(recent) visits, and you haven't had these yet.",
                              pitchTag: "S1 · Curious Regular: first access to new items",
                              action: offers.isEmpty
                                  ? "Gives first access to new dishes."
                                  : "Gives first access to new dishes, with $5 off one of them.",
                              withheld: "No general discount. The coupon only works on a dish they haven't tried, so it pays for a trial, not for a visit they'd make anyway.")
        case .occasionalHabitual:
            var when = ""
            if let minute = profile.usualMinuteOfDay {
                when = profile.usualWeekday.map { ", usually on \(Phrase.weekdayPlural($0)) around \(Phrase.time(minute))" }
                    ?? ", usually around \(Phrase.time(minute))"
            }
            return EnginePlan(profile: profile, segment: segment, lead: .usual,
                              why: "\(profile.usualItemCount) of your last \(recent) orders were \(usualName)\(when).",
                              pitchTag: "S1 · Occasional Habitual: usual order, usual time",
                              action: "Puts their usual order one tap away and times the reminder for when they normally order.",
                              withheld: "No discount: \(couponFree). The nudge is convenience and timing.")
        case .occasionalExplorer:
            return EnginePlan(profile: profile, segment: segment, lead: .drops,
                              why: "You visit \(Phrase.gap(gap)) and tried \(profile.distinctDishes) different dishes in your last \(recent) visits, so we tell you about limited dishes first.",
                              pitchTag: "S1 · Occasional Explorer: limited drops first",
                              action: "Leads with limited and festival drops.",
                              withheld: "No discount: \(couponFree). A limited dish is the reason to visit.")
        }
    }

    /// New main dishes the member hasn't tried, closest to their taste first.
    static func newDishes(for profile: BehaviourProfile, menu: [MenuItem]) -> [MenuItem] {
        untriedDishes(for: profile, menu: menu).filter(\.isNew)
    }

    /// Main dishes the member hasn't tried and can order now, closest to their taste first.
    static func untriedDishes(for profile: BehaviourProfile, menu: [MenuItem]) -> [MenuItem] {
        menu.enumerated()
            .filter { $0.element.category.isMain && !$0.element.isSoldOut && !profile.triedItemIDs.contains($0.element.id) }
            .sorted { first, second in
                let a = profile.categoryCounts[first.element.category] ?? 0
                let b = profile.categoryCounts[second.element.category] ?? 0
                return a != b ? a > b : first.offset < second.offset
            }
            .map(\.element)
    }

    /// "Picked for you": up to three things the member hasn't tried, each with a reason from their history.
    static func picks(for plan: EnginePlan, menu: [MenuItem]) -> [Pick] {
        let profile = plan.profile
        let featured = Set(plan.dishes.map(\.id))
        let scored = menu.enumerated().compactMap { index, item -> (score: Int, index: Int, item: MenuItem)? in
            guard !item.isSoldOut, !profile.triedItemIDs.contains(item.id), !featured.contains(item.id) else { return nil }
            var score = 0
            if item.category == profile.favouriteCategory { score += 3 }
            if item.isNew { score += 2 }
            if (profile.categoryCounts[item.category] ?? 0) > 0 { score += 1 }
            return (score, index, item)
        }
        return scored
            .sorted { $0.score != $1.score ? $0.score > $1.score : $0.index < $1.index }
            .prefix(3)
            .map { entry in
                let reason: String
                if entry.item.category == profile.favouriteCategory {
                    reason = "You order \(entry.item.category.phrase) most"
                } else if entry.item.isNew {
                    reason = "New, and you haven't tried it"
                } else {
                    reason = "You haven't tried this yet"
                }
                return Pick(itemID: entry.item.id, reason: reason)
            }
    }

    // MARK: - Inbox

    /// This week's messages, cut to the member's weekly limit, plus earlier win-back steps.
    static func inbox(plan: EnginePlan?, messagesOn: Bool, weeklyCap: Int, menu: [MenuItem], branches: [Branch]) -> Inbox {
        guard messagesOn else { return Inbox() }
        let general = "Everyone who gets our messages receives this one. It isn't based on your orders."
        var candidates: [InboxItem] = []
        var earlier: [InboxItem] = []

        if let plan {
            let profile = plan.profile
            let usual = menu.first { $0.id == profile.usualItemID }
            switch plan.lead {
            case .streak:
                let left = profile.nextStreakMilestone - profile.streakWeeks
                candidates.append(InboxItem(
                    id: "streak", eyebrow: "REGULAR",
                    title: profile.streakWeeks > 1 ? "\(profile.streakWeeks) weeks in a row" : "Good to see you again",
                    body: "Thanks for coming back every week. \(Phrase.weeks(left)) more to your \(profile.nextStreakMilestone)-week badge.",
                    why: plan.why,
                    actionTitle: usual == nil ? nil : "Order my usual", action: usual == nil ? nil : .orderUsual))
            case .firstTaste:
                if let dish = plan.dishes.first {
                    let hasCoupon = plan.offers.contains { $0.itemID == dish.id }
                    candidates.append(InboxItem(
                        id: "first-taste", eyebrow: "FIRST TASTE",
                        title: "\(dish.name) is here early for you",
                        body: hasCoupon
                            ? "Try it before everyone else. $5 off your first one is in your wallet."
                            : "Try it before everyone else.",
                        why: plan.why, actionTitle: "Add to order", action: .addDish(dish.id)))
                }
            case .usual:
                if let usual {
                    let branch = branches.first { $0.id == profile.usualBranchID }
                    var body = "One tap and it's ordered."
                    if let branch { body = "Ready in about \(branch.waitMinutes) min at \(branch.zh)." }
                    var title = "Your usual \(usual.name)?"
                    if let minute = profile.usualMinuteOfDay { title = "\(usual.name) at \(Phrase.time(minute))?" }
                    candidates.append(InboxItem(
                        id: "usual", eyebrow: "YOUR USUAL", title: title, body: body,
                        why: plan.why, actionTitle: "Order my usual", action: .orderUsual))
                }
            case .drops:
                candidates.append(InboxItem(
                    id: "drop", eyebrow: "LIMITED DROP",
                    title: "1968 Baked Pork Chop Rice drops Saturday 11:00",
                    body: "The original 1968 recipe in a retro box. 150 per store per day, and you can reserve one now.",
                    why: plan.why, actionTitle: "Reserve one", action: .openDrops))
            case .winBack(let step):
                guard let drift = profile.drift else { break }
                let overdue = drift.daysSinceLastVisit - drift.thresholdDays
                candidates.append(winBackMessage(step: step, plan: plan))
                // Earlier steps stay visible, so the ladder reads as a history.
                for past in stride(from: step - 1, through: 1, by: -1) {
                    var item = winBackMessage(step: past, plan: plan)
                    let sent = overdue - 1 - BehaviourRules.ladderStepDays * (past - 1)
                    item.sentNote = "Sent \(Phrase.ago(sent)) · \(past == 1 ? "no visit since" : "not used")"
                    item.actionTitle = nil
                    item.action = nil
                    earlier.append(item)
                }
            }
        }

        if plan?.lead == .drops {
            candidates.append(InboxItem(
                id: "festival", eyebrow: "FESTIVAL DROP",
                title: "Winter Solstice poon choi for two",
                body: "Dec 21. Tap Notify me in Drops and we'll tell you when booking opens.",
                why: general, actionTitle: "See the drops", action: .openDrops))
        } else {
            candidates.append(InboxItem(
                id: "drop", eyebrow: "NEWSTALGIA DROP",
                title: "1968 Baked Pork Chop Rice drops Saturday 11:00",
                body: "The original 1968 recipe in a retro box. 150 per store per day.",
                why: general, actionTitle: "See the drop", action: .openDrops))
        }
        candidates.append(InboxItem(
            id: "fixes", eyebrow: "YOU SAID, WE FIXED",
            title: "16 fixes you asked for are live",
            body: "Coupons no longer vanish when a payment hangs, Google Pay is back, and every order is saved.",
            why: general, actionTitle: "See what changed", action: .openFixed))

        let cap = max(1, weeklyCap)
        return Inbox(thisWeek: Array(candidates.prefix(cap)), heldBack: max(0, candidates.count - cap), earlier: earlier)
    }

    private static func winBackMessage(step: Int, plan: EnginePlan) -> InboxItem {
        switch step {
        case 1:
            let dish = plan.winBackDish
            return InboxItem(id: "winback-1", eyebrow: "NEW SINCE YOUR LAST VISIT",
                             title: dish.map { "\($0.name) is new" } ?? "There's something new on the menu",
                             body: "No coupon, just something we think you'll like.",
                             why: plan.why,
                             actionTitle: dish == nil ? nil : "Add to order", action: dish.map { .addDish($0.id) })
        case 2:
            return InboxItem(id: "winback-2", eyebrow: "ON US",
                             title: "A free drink upgrade",
                             body: "It's in your wallet for your next order over $40.",
                             why: plan.why, actionTitle: "Use my free upgrade",
                             action: plan.offers.first.map { .useOffer($0.id) })
        default:
            return InboxItem(id: "winback-3", eyebrow: "WELCOME BACK",
                             title: "$8 off your next order",
                             body: "It's in your wallet for any order over $40.",
                             why: plan.why, actionTitle: "Use $8 off",
                             action: plan.offers.first.map { .useOffer($0.id) })
        }
    }

    /// The day of the last visit, e.g. "20261028". Names one absence.
    private static func episodeKey(_ date: Date) -> String {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d%02d%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    // MARK: - Helpers

    /// Whole calendar days from one moment to another.
    static func days(from start: Date, to end: Date, _ calendar: Calendar) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: start), to: calendar.startOfDay(for: end)).day ?? 0
    }

    /// The most expensive main dish in the order. Falls back to any item when there's no main.
    private static func mainDish(of order: Order, in byID: [String: MenuItem]) -> MenuItem? {
        let items = order.lines.compactMap { byID[$0.itemID] }
        let mains = items.filter { $0.category.isMain }
        return (mains.isEmpty ? items : mains).max { $0.price < $1.price }
    }

    /// The most common value. Ties go to the one seen most recently.
    private static func mostCommon<Value: Hashable>(_ values: [Value]) -> (value: Value, count: Int)? {
        var counts: [Value: Int] = [:]
        var lastSeen: [Value: Int] = [:]
        for (index, value) in values.enumerated() {
            counts[value, default: 0] += 1
            lastSeen[value] = index
        }
        let best = counts.max { ($0.value, lastSeen[$0.key] ?? 0) < ($1.value, lastSeen[$1.key] ?? 0) }
        return best.map { ($0.key, $0.value) }
    }

    private static func median(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let middle = sorted.count / 2
        return sorted.count.isMultiple(of: 2) ? (sorted[middle - 1] + sorted[middle]) / 2 : sorted[middle]
    }

    /// Weeks in a row with at least one visit. This week doesn't break a streak before it's over,
    /// and one missed week is forgiven, so a streak never turns into pressure. The missed week doesn't count.
    static func streakWeeks(visits: [Order], now: Date, calendar: Calendar) -> Int {
        guard let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)?.start else { return 0 }
        var weeksAgo: Set<Int> = []
        for visit in visits {
            guard let week = calendar.dateInterval(of: .weekOfYear, for: visit.placedAt)?.start else { continue }
            let dayCount = calendar.dateComponents([.day], from: week, to: thisWeek).day ?? 0
            weeksAgo.insert(Int((Double(dayCount) / 7).rounded()))
        }
        var streak = 0
        var forgiven = false
        var week = weeksAgo.contains(0) ? 0 : 1
        while true {
            if weeksAgo.contains(week) {
                streak += 1
            } else if !forgiven, streak > 0, weeksAgo.contains(week + 1) {
                forgiven = true  // one missed week keeps the streak alive
            } else {
                break
            }
            week += 1
        }
        return streak
    }
}

/// Turns numbers into the phrases used in reasons and explanations.
enum Phrase {
    private static let weekdays = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]

    /// "about every 2 days", "about once a week", "about every 3 weeks".
    static func gap(_ days: Double) -> String {
        let whole = Int(days.rounded())
        if whole <= 1 { return "almost every day" }
        if whole == 7 { return "about once a week" }
        if whole < 14 { return "about every \(whole) days" }
        return "about every \(Int((days / 7).rounded())) weeks"
    }

    /// Minutes since midnight as "12:30".
    static func time(_ minuteOfDay: Int) -> String {
        String(format: "%d:%02d", minuteOfDay / 60, minuteOfDay % 60)
    }

    /// 1 (Sunday) to 7 (Saturday) as "Saturdays".
    static func weekdayPlural(_ weekday: Int) -> String {
        weekdays[min(max(weekday, 1), 7) - 1] + "s"
    }

    static func days(_ count: Int) -> String {
        count == 1 ? "1 day" : "\(count) days"
    }

    static func weeks(_ count: Int) -> String {
        count == 1 ? "1 week" : "\(count) weeks"
    }

    static func ago(_ days: Int) -> String {
        switch days {
        case ...0: "today"
        case 1: "yesterday"
        default: "\(days) days ago"
        }
    }
}
