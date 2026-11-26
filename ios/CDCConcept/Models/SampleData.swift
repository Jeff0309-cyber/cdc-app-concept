import Foundation

/// Everything the concept shows. Menu names and prices are copied from the current app (November 2026).
/// The customers, their order histories, stock levels and wait times are made up for the demo.
enum SampleData {
    /// Where the demo pretends the phone is: Sai Wan, by HKU station.
    static let demoLocation = Coordinate(latitude: 22.2841, longitude: 114.1350)
    static let demoLocationName = "Sai Wan"

    /// Real branches. `addressZH` is copied from the 165-branch list in Weekend Weekly (新假期),
    /// "大家樂分店全港一覽", published 10 May 2023; coordinates are from Apple Maps.
    /// Wait times and "Busy" are made up for the demo. Check against the live app before a pitch,
    /// since branches open and close.
    static let branches: [Branch] = [
        // 香港區 HK Island
        branch("hkbc", "香港商業中心", "Sai Wan", "Hong Kong Commercial Centre, 186-191 Connaught Road West, 1/F",
               "西環干諾道西186-191號香港商業中心一樓119號舖", .island, 22.28711, 114.13589, wait: 6),
        branch("north", "北街", "Kennedy Town", "16-30 North Street, G/F",
               "堅尼地城北街16-30號建隆樓地下", .island, 22.28244, 114.12901, wait: 9),
        branch("pakdat", "八達大廈", "Sai Ying Pun", "292-298 Queen's Road West",
               "皇后大道西292-298號八達大廈中層地下", .island, 22.28673, 114.14212, wait: 14, busy: true),
        branch("infinitus", "無限極廣場", "Sheung Wan", "Infinitus Plaza, 199 Des Voeux Road Central, 1/F",
               "上環德輔道中199號無限極廣場一樓108號舖", .island, 22.28639, 114.15371, wait: 11, busy: true),
        branch("lungkee", "龍記大廈", "Sheung Wan", "267-275 Des Voeux Road Central, G/F & 1/F",
               "香港德輔道中267-275號龍記大廈地下(入口)及一樓", .island, 22.28688, 114.15176, wait: 8),
        branch("melbourne", "萬邦行", "Central", "Melbourne Plaza, 33 Queen's Road Central, G/F",
               "中環皇后大道中33號萬邦行地下G1-B部份及G2號舖", .island, 22.28224, 114.15660, wait: 15, busy: true),
        branch("wanchai", "新世紀廣場", "Wan Chai", "161-163 Wan Chai Road, 1/F",
               "灣仔道新世紀廣場161-163號一樓", .island, 22.27678, 114.17677, wait: 9),
        branch("percival", "軒尼詩大廈", "Causeway Bay", "48 Percival Street, 3/F",
               "銅鑼灣波斯富街48號 軒尼詩大廈3樓", .island, 22.27974, 114.18303, wait: 12, busy: true),
        branch("metropole", "新都城大廈", "North Point", "Metropole Building, 416-438 King's Road, G/F",
               "英皇道416-438號新都城大廈地下", .island, 22.29067, 114.19921, wait: 8),
        branch("quarrybay", "糖廠街", "Quarry Bay", "969-971 King's Road & 1-5 Tong Chong Street, G/F",
               "鰂魚涌英皇道969-971號及糖廠街1-5號地下H及I舖", .island, 22.28770, 114.21038, wait: 7),
        branch("cityplaza", "太古城中心", "Tai Koo", "Cityplaza, 18 Taikoo Shing Road, 1/F",
               "香港港島東太古城道18號太古城中心一樓121及122號舖", .island, 22.28585, 114.21770, wait: 13, busy: true),
        branch("aberdeen", "香港仔中心", "Aberdeen", "Aberdeen Centre Phase 3, G/F",
               "香港仔中心第三期地下15及16號商舖", .island, 22.24787, 114.15430, wait: 6),

        // 九龍區 Kowloon
        branch("starhouse", "星光行", "Tsim Sha Tsui", "Star House, 3 Salisbury Road, Basement",
               "尖沙咀梳士巴利道3號星光行地庫B7,B21,B22及B27", .kowloon, 22.29464, 114.16921, wait: 16, busy: true),
        branch("jordan", "百誠大廈", "Jordan", "31-37 Jordan Road, 1/F",
               "佐敦道31-37號百誠大廈一樓", .kowloon, 22.30546, 114.17048, wait: 9),
        branch("argyle", "旺角中心", "Mong Kok", "688 Nathan Road, Basement",
               "旺角彌敦道688號旺角中心第一期地庫", .kowloon, 22.32010, 114.16936, wait: 14, busy: true),
        branch("csw", "長沙灣道", "Sham Shui Po", "241 Cheung Sha Wan Road, 1/F",
               "長沙灣道241號桂祥大廈一樓", .kowloon, 22.33098, 114.16167, wait: 7),
        branch("taipord", "曉尚", "Sham Shui Po", "188 Tai Po Road, G/F",
               "九龍大埔道188號曉尚2,3,5-9號地舖", .kowloon, 22.33178, 114.16502, wait: 5),
        branch("kcplaza", "九龍城廣場", "Kowloon City", "Kowloon City Plaza, 128 Carpenter Road",
               "九龍城賈炳達道128號九龍城廣場UG09-10號", .kowloon, 22.33083, 114.18762, wait: 10),
        branch("tokwawan", "永德大廈", "To Kwa Wan", "77 Pak Tai Street, G/F & 1/F",
               "九龍北帝街77號永德大廈一樓全層及地下", .kowloon, 22.32196, 114.18862, wait: 8),
        branch("hongning", "冠天閣", "Kwun Tong", "11 Hong Ning Road, 1/F & 2/F",
               "觀塘康寧道11號冠天閣一樓及二樓", .kowloon, 22.31412, 114.22333, wait: 9),
        branch("millennium", "創紀之城一期", "Kwun Tong", "Millennium City 1, 388 Kwun Tong Road, G/F",
               "觀塘道388號創紀之城一期地下1B號舖", .kowloon, 22.31362, 114.22174, wait: 15, busy: true),
        branch("kaitak", "啟德花園", "Wong Tai Sin", "Kai Tak Garden, 121 Choi Hung Road, 1/F",
               "九龍黃大仙彩虹道121號啟德花園商場一樓8B及9號舖", .kowloon, 22.33725, 114.19483, wait: 7),

        // 新界區 New Territories
        branch("tsuenwan", "荃灣中心", "Tsuen Wan", "Tsuen Wan Centre, Blocks 15-17, G/F",
               "荃灣中心15-17座地下51-70號", .newTerritories, 22.37860, 114.10749, wait: 10),
        branch("kwaichung", "葵涌廣場", "Kwai Chung", "Kwai Chung Plaza, 1/F",
               "葵涌葵涌廣場13-18號一樓", .newTerritories, 22.35803, 114.12750, wait: 12, busy: true),
        branch("cityone", "沙田第一城", "Sha Tin", "City One Shatin, 1 Ngan Shing Street, 1/F",
               "沙田銀城街一號沙田第一城第一城中心一樓", .newTerritories, 22.38665, 114.20377, wait: 8),
        branch("uptown", "新達廣場", "Tai Po", "Uptown Plaza, 9 Nam Wan Road, 1/F",
               "大埔南運路9號新達廣場一樓53號舖", .newTerritories, 22.44395, 114.16965, wait: 9),
        branch("trend", "屯門時代廣場", "Tuen Mun", "Trend Plaza South Wing, 2 Tuen Lung Street, 1/F",
               "屯門屯隆街2號屯門時代廣場南翼1樓23 – 25號鋪", .newTerritories, 22.39319, 113.97576, wait: 11, busy: true),
        branch("fairview", "錦繡花園", "Yuen Long", "Fairview Park Town Centre, Block B, G/F",
               "元朗錦繡花園市中心B座地下A號舖", .newTerritories, 22.47222, 114.05257, wait: 5),
        branch("tsuilam", "翠林", "Tseung Kwan O", "Tsui Lam Shopping Centre, Shop 108",
               "將軍澳翠林邨商場108號舖", .newTerritories, 22.32216, 114.24784, wait: 6),
        branch("yattung", "逸東", "Tung Chung", "Yat Tung Shopping Centre, Shop 221",
               "東涌逸東商場221號商舖", .newTerritories, 22.28157, 113.93491, wait: 7),
    ]

    private static func branch(_ id: String, _ zh: String, _ area: String, _ address: String, _ addressZH: String,
                               _ region: Region, _ latitude: Double, _ longitude: Double,
                               wait: Int, busy: Bool = false) -> Branch {
        Branch(id: id, zh: zh, area: area, address: address, addressZH: addressZH, region: region,
               coordinate: Coordinate(latitude: latitude, longitude: longitude), waitMinutes: wait, isBusy: busy)
    }

    static let menu: [MenuItem] = [
        MenuItem(id: "p1", name: "Baked Pork Chop Rice Set", zh: "一哥焗豬扒飯餐", price: 57, category: .signature, glyph: "焗", colorHex: 0xE8962E, tag: "Signature"),
        MenuItem(id: "p2", name: "Four-Cheese Baked Bolognese", zh: "四重芝士焗肉醬意粉", price: 53, category: .signature, glyph: "芝", colorHex: 0xDA7A2E),
        MenuItem(id: "p3", name: "Teriyaki Eel & Chicken Baked Rice", zh: "和風照燒汁鰻魚雞扒焗飯", price: 59, category: .signature, glyph: "鰻", colorHex: 0xA85A24, stock: .low(left: 3), tag: "New", isNew: true),
        MenuItem(id: "p4", name: "Boneless Hainan Chicken Set", zh: "去骨功夫海南雞", price: 58, category: .chicken, glyph: "雞", colorHex: 0xD8B23A),
        MenuItem(id: "p10", name: "Mouth-watering Chicken, Soup & Rice", zh: "口水雞配原煲老火湯及白飯", price: 64, category: .chicken, glyph: "辣", colorHex: 0xB8432F, tag: "New", isNew: true),
        MenuItem(id: "p5", name: "HK Curry Beef Brisket Rice", zh: "港式咖喱牛筋腩飯", price: 60, category: .curry, glyph: "咖", colorHex: 0xC97F1A),
        MenuItem(id: "p6", name: "Curry Chicken Steak Rice", zh: "咖喱香煎雞扒飯", price: 52, category: .curry, glyph: "扒", colorHex: 0xB99326, stock: .soldOut, alternativeID: "p5"),
        MenuItem(id: "p7", name: "Spare Rib & Sausage Claypot Rice", zh: "鳳爪排骨臘腸燕麥米煲仔飯", price: 62, category: .claypot, glyph: "煲", colorHex: 0x963F1C, stock: .low(left: 2)),
        MenuItem(id: "p8", name: "Pork Bone Broth Pork Hotpot", zh: "豬骨湯豚肉鍋", price: 64, category: .hotpot, glyph: "鍋", colorHex: 0xBC5129),
        MenuItem(id: "p9", name: "Chicken Breast, Egg & Sweet Potato", zh: "香煎雞胸.烚蛋.甜薯雜菜", price: 46, category: .healthy, glyph: "營", colorHex: 0x5A9646, tag: "High protein"),
        MenuItem(id: "d1", name: "Hot Milk Tea", zh: "熱奶茶", price: 12, category: .drinks, glyph: "奶", colorHex: 0xA87240),
        MenuItem(id: "d2", name: "Iced Lemon Tea", zh: "凍檸檬茶", price: 15, category: .drinks, glyph: "檸", colorHex: 0xCF9A1B),
        MenuItem(id: "d3", name: "Coconut Coffee", zh: "椰青咖啡 · 試飲價", price: 9.9, category: .drinks, glyph: "椰", colorHex: 0x86654A, tag: "Trial price"),
        MenuItem(id: "d4", name: "Red Bean Ice", zh: "粒粒紅豆冰", price: 19, category: .drinks, glyph: "豆", colorHex: 0x8E2F3B, stock: .soldOut, alternativeID: "d2"),
        MenuItem(id: "s1", name: "Portuguese Egg Tart", zh: "葡式蛋撻", price: 9, category: .snacks, glyph: "撻", colorHex: 0xDDA735),
    ]

    /// Home's suggestions when personalisation is off, for guests, and for new members. The same for everyone.
    static let generalPicks: [Pick] = [
        Pick(itemID: "p3", reason: "Popular this week", isPersonal: false),
        Pick(itemID: "p10", reason: "New this month", isPersonal: false),
        Pick(itemID: "d3", reason: "Trial price this week", isPersonal: false),
    ]

    /// A reward the member bought with points. It isn't a marketing discount, so every member can hold one.
    static let pointsCoupon = Coupon(id: "c1", title: "$5 off any lunch set", detail: "Bought with 200 points · spend $50+",
                                     value: 5, minimumSpend: 50)

    // MARK: - Sample customers

    /// One customer per segment, plus one who has stopped coming. Their orders are what the engine reads.
    static let customers: [SampleCustomer] = [
        SampleCustomer(id: "mei", name: "Mei",
                       story: "Office worker in Sham Shui Po. The same pork chop lunch every few days.",
                       phoneTail: "2316"),
        SampleCustomer(id: "ben", name: "Ben",
                       story: "University student. Visits twice a week and orders something different each time.",
                       phoneTail: "4471"),
        SampleCustomer(id: "kit", name: "Kit",
                       story: "Saturday lunch every other week, nearly always the curry beef brisket.",
                       phoneTail: "8820"),
        SampleCustomer(id: "sam", name: "Sam",
                       story: "Drops in every week or two and goes for whatever's new.",
                       phoneTail: "1057"),
        SampleCustomer(id: "ivy", name: "Ivy",
                       story: "Had Hainan chicken every 5 days for two months, then stopped coming 20 days ago.",
                       phoneTail: "6392"),
    ]

    // MARK: - Order histories

    /// Every sample customer's order history, dated back from `now`.
    static func histories(now: Date, calendar: Calendar = .current) -> [String: [Order]] {
        Dictionary(uniqueKeysWithValues: customers.map { ($0.id, history(for: $0.id, now: now, calendar: calendar)) })
    }

    /// One guest order saved on the phone, which isn't linked to any member.
    static func guestOrders(now: Date, calendar: Calendar = .current) -> [Order] {
        let visit = SeedVisit(daysAgo: 15, time: "15:40", items: ["d2", "d2"], branch: "north", mode: .takeaway, payment: .payMe)
        return [makeOrder(id: "G-3381", visit: visit, isGuest: true, now: now, calendar: calendar)]
    }

    static func history(for customerID: String, now: Date, calendar: Calendar = .current) -> [Order] {
        let visits: [SeedVisit]
        switch customerID {
        case "mei": visits = meiVisits
        case "ben": visits = benVisits
        case "kit": visits = kitVisits(now: now, calendar: calendar)
        case "sam": visits = samVisits
        case "ivy": visits = ivyVisits
        default: visits = []
        }
        // Numbered oldest first.
        return visits
            .sorted { $0.daysAgo > $1.daysAgo }
            .enumerated()
            .map { index, visit in makeOrder(id: "A\(101 + index)", visit: visit, isGuest: false, now: now, calendar: calendar) }
    }

    private struct SeedVisit {
        let daysAgo: Int
        let time: String
        let items: [String]
        var branch = "csw"
        var mode: DiningMode = .dineIn
        var payment: PaymentMethod = .octopus
        var coupon: Coupon? = nil
    }

    private static let usedLunchCoupon = Coupon(id: "c0", title: "$5 off any lunch set", detail: "Bought with 200 points",
                                                value: 5, minimumSpend: 50)
    private static let usedFirstTaste = Coupon(id: "first-p9", title: "First taste: $5 off",
                                               detail: "On Chicken Breast, Egg & Sweet Potato", value: 5, minimumSpend: 0, itemID: "p9")

    /// Loyal Regular: every 3 days, the pork chop set 9 times out of 10, a coupon once.
    private static let meiVisits: [SeedVisit] = [
        SeedVisit(daysAgo: 1, time: "12:32", items: ["p1"]),
        SeedVisit(daysAgo: 4, time: "12:25", items: ["p1", "s1"]),
        SeedVisit(daysAgo: 7, time: "12:40", items: ["p1"]),
        SeedVisit(daysAgo: 10, time: "12:18", items: ["p4"]),
        SeedVisit(daysAgo: 13, time: "12:35", items: ["p1"]),
        SeedVisit(daysAgo: 16, time: "12:28", items: ["p1"], mode: .takeaway),
        SeedVisit(daysAgo: 19, time: "12:30", items: ["p1"]),
        SeedVisit(daysAgo: 22, time: "12:22", items: ["p1"], coupon: usedLunchCoupon),
        SeedVisit(daysAgo: 25, time: "12:45", items: ["p1", "s1"]),
        SeedVisit(daysAgo: 28, time: "12:33", items: ["p1"], branch: "hkbc"),
        SeedVisit(daysAgo: 31, time: "12:30", items: ["p1"]),
        SeedVisit(daysAgo: 34, time: "12:27", items: ["p1"]),
        SeedVisit(daysAgo: 37, time: "12:41", items: ["p1"]),
        SeedVisit(daysAgo: 40, time: "12:20", items: ["p1"]),
    ]

    /// Curious Regular: every 4 days, never the same dish more than 3 times in 9 visits.
    private static let benVisits: [SeedVisit] = [
        SeedVisit(daysAgo: 2, time: "18:45", items: ["p2", "d3"], branch: "hkbc", mode: .takeaway, payment: .applePay),
        SeedVisit(daysAgo: 6, time: "13:10", items: ["p9"], branch: "hkbc", payment: .applePay),
        SeedVisit(daysAgo: 10, time: "19:05", items: ["p5"], branch: "north", payment: .applePay),
        SeedVisit(daysAgo: 14, time: "12:50", items: ["p9", "d2"], branch: "hkbc", payment: .applePay),
        SeedVisit(daysAgo: 18, time: "18:30", items: ["p8"], branch: "hkbc", payment: .applePay),
        SeedVisit(daysAgo: 22, time: "13:15", items: ["p9"], branch: "hkbc", payment: .applePay, coupon: usedFirstTaste),
        SeedVisit(daysAgo: 26, time: "19:20", items: ["p1"], payment: .applePay),
        SeedVisit(daysAgo: 30, time: "12:40", items: ["p7"], branch: "hkbc", payment: .applePay),
        SeedVisit(daysAgo: 34, time: "18:50", items: ["p2"], branch: "hkbc", mode: .takeaway, payment: .applePay),
    ]

    /// Occasional Habitual: every other Saturday around 12:30, nearly always the curry beef brisket.
    private static func kitVisits(now: Date, calendar: Calendar) -> [SeedVisit] {
        // Days since the most recent Saturday, at least 3 so the last visit isn't today.
        var sinceSaturday = calendar.component(.weekday, from: now) % 7
        if sinceSaturday < 3 { sinceSaturday += 7 }
        let times = ["12:30", "12:20", "12:40", "12:35", "12:25", "12:30", "12:45"]
        return times.enumerated().map { index, time in
            SeedVisit(daysAgo: sinceSaturday + 14 * index, time: time,
                      items: index == 4 ? ["p6"] : ["p5", "d1"], payment: .payMe)
        }
    }

    /// Occasional Explorer: about every 10 days, a different dish every time, at different branches.
    private static let samVisits: [SeedVisit] = [
        SeedVisit(daysAgo: 5, time: "19:30", items: ["p4"], branch: "north", mode: .takeaway, payment: .weChatPay),
        SeedVisit(daysAgo: 15, time: "14:10", items: ["p8", "d3"], branch: "starhouse", payment: .weChatPay),
        SeedVisit(daysAgo: 26, time: "20:05", items: ["p7"], branch: "argyle", payment: .weChatPay),
        SeedVisit(daysAgo: 35, time: "13:40", items: ["p2"], branch: "percival", payment: .weChatPay),
        SeedVisit(daysAgo: 47, time: "18:55", items: ["p9"], branch: "north", mode: .takeaway, payment: .weChatPay),
        SeedVisit(daysAgo: 56, time: "15:20", items: ["p5"], branch: "cityplaza", payment: .weChatPay),
    ]

    /// Drifting: was a Loyal Regular (every 5 days, Hainan chicken), last visit 20 days ago.
    private static let ivyVisits: [SeedVisit] = [
        SeedVisit(daysAgo: 20, time: "13:05", items: ["p4"], branch: "pakdat", payment: .card),
        SeedVisit(daysAgo: 25, time: "12:55", items: ["p4", "d1"], branch: "pakdat", payment: .card),
        SeedVisit(daysAgo: 30, time: "13:10", items: ["p4"], branch: "pakdat", payment: .card),
        SeedVisit(daysAgo: 35, time: "13:00", items: ["p1"], branch: "pakdat", payment: .card),
        SeedVisit(daysAgo: 40, time: "12:50", items: ["p4"], branch: "pakdat", payment: .card),
        SeedVisit(daysAgo: 45, time: "13:15", items: ["p4", "s1"], branch: "pakdat", payment: .card),
        SeedVisit(daysAgo: 50, time: "13:05", items: ["p4"], branch: "pakdat", payment: .card),
        SeedVisit(daysAgo: 55, time: "12:55", items: ["p4"], branch: "pakdat", payment: .card),
        SeedVisit(daysAgo: 60, time: "13:00", items: ["p4"], branch: "pakdat", payment: .card),
        SeedVisit(daysAgo: 65, time: "13:10", items: ["p4"], branch: "pakdat", payment: .card),
        SeedVisit(daysAgo: 70, time: "12:45", items: ["p4"], branch: "pakdat", payment: .card),
    ]

    private static func makeOrder(id: String, visit: SeedVisit, isGuest: Bool, now: Date, calendar: Calendar) -> Order {
        let clock = visit.time.split(separator: ":").compactMap { Int($0) }
        let day = calendar.date(byAdding: .day, value: -visit.daysAgo, to: calendar.startOfDay(for: now)) ?? now
        let placedAt = calendar.date(bySettingHour: clock.first ?? 12, minute: clock.count > 1 ? clock[1] : 0,
                                     second: 0, of: day) ?? day
        var lines: [CartLine] = []
        for itemID in visit.items {
            if let index = lines.firstIndex(where: { $0.itemID == itemID }) {
                lines[index].quantity += 1
            } else {
                lines.append(CartLine(itemID: itemID, quantity: 1))
            }
        }
        let subtotal = lines.reduce(0.0) { sum, line in
            sum + (menu.first { $0.id == line.itemID }?.price ?? 0) * Double(line.quantity)
        }
        let total = roundToTenth(max(0, subtotal - (visit.coupon?.value ?? 0)))
        return Order(id: id, placedAt: placedAt, lines: lines, total: total, mode: visit.mode, branchID: visit.branch,
                     payment: visit.payment, status: .collected, stage: 2, isGuest: isGuest,
                     couponID: visit.coupon?.id, couponTitle: visit.coupon?.title)
    }

    // MARK: - Drops, feedback, reviews

    static let upcomingDrops: [UpcomingDrop] = [
        UpcomingDrop(id: "solstice", title: "Winter Solstice 冬至", detail: "Dec 21 · Poon choi for two"),
        UpcomingDrop(id: "cny", title: "CNY Golden Drop 新春", detail: "Feb · 3 days only"),
        UpcomingDrop(id: "dse", title: "DSE Last-Day Grad Set", detail: "Apr · Retro photo frame"),
    ]

    static let stamps = ["1968", "奶茶", "焗飯", "叉燒", "蛋撻", "紅豆冰", "海南雞", "2026"]

    static let feedbackTags = ["Food hot & fresh", "Quick", "Clean table", "Friendly staff",
                               "Long wait", "Food cold", "Wrong order", "App problem"]

    /// Real App Store and Google Play complaints about the current app, and how the concept answers each one.
    static let reviews: [ReviewFix] = [
        ReviewFix(id: "r1", stars: 1, source: "App Store · Nov 9",
                  quote: "Coupon disappears after payment processing hangs",
                  fix: "Coupons are held during payment and spent only when it succeeds. A stuck payment offers Keep waiting, Pay another way or Cancel, and the coupon comes back.",
                  demo: .paymentHang),
        ReviewFix(id: "r2", stars: 2, source: "App Store · Mar 14",
                  quote: "Charged by Apple Pay but no ticket number in the app",
                  fix: "The order number is issued before you pay and saved to Orders straight away. A charge with no order is refunded automatically.",
                  demo: .chargedNoTicket),
        ReviewFix(id: "r3", stars: 3, source: "App Store · May 15",
                  quote: "The Order History page is hard to find",
                  fix: "Orders has its own tab, and a live order card sits at the top of Home.",
                  demo: .orders),
        ReviewFix(id: "r4", stars: 0, source: "Review",
                  quote: "訪客模式下單後不會儲存訂單資料. Close the app and the number is gone",
                  fix: "Guest orders are saved on the phone and listed in Orders. No sign-up needed.",
                  demo: .guestOrders),
        ReviewFix(id: "r5", stars: 1, source: "App Store + review",
                  quote: "特快預訂預設外賣 · 2 of 4 dine-in orders treated as takeaway",
                  fix: "Home asks Dine-in or Takeaway with no default. A colour-coded banner (brown = dine-in, orange = takeaway) stays on every order step.",
                  demo: .homeAskMode),
        ReviewFix(id: "r6", stars: 1, source: "App Store · Aug 29",
                  quote: "Loads the menu twice: once, then again after eat-in or take-out",
                  fix: "You pick the mode before the menu loads, so it loads once.",
                  demo: .menuAskMode),
        ReviewFix(id: "r7", stars: 3, source: "App Store · Aug 4",
                  quote: "Favourites shows only 1 branch when I chose 3",
                  fix: "Every favourite branch is listed, with live wait times.",
                  demo: .favourites),
        ReviewFix(id: "r8", stars: 0, source: "Review",
                  quote: "揀咩都係 out of stock · pre-ordered dish sold out when I arrived",
                  fix: "Live stock for each branch (“Only 2 left”), a suggested swap for sold-out items, and pre-ordered portions set aside.",
                  demo: .stock),
        ReviewFix(id: "r9", stars: 1, source: "Review + App Store",
                  quote: "更新後冇咗 Google Pay · the Visa option doesn't actually work",
                  fix: "Google Pay is back, and all 7 payment methods work, including a saved card you pay with in one tap.",
                  demo: .checkout),
        ReviewFix(id: "r10", stars: 0, source: "Review",
                  quote: "只有呢個 app 經常讀唔到八達通",
                  fix: "Octopus pays app-to-app in the Octopus app, so no card tap is needed.",
                  demo: .octopus),
        ReviewFix(id: "r11", stars: 0, source: "Review",
                  quote: "更新後洗晒我啲分同優惠券",
                  fix: "The wallet is stored on the account with a full points history, so updates can't wipe it.",
                  demo: .wallet),
        ReviewFix(id: "r12", stars: 0, source: "Review",
                  quote: "Ordering is unstable for half an hour at lunch",
                  fix: "Pickup slots spread the 12:30 rush (quieter times are labelled), and the menu is kept on the phone.",
                  demo: .checkout),
        ReviewFix(id: "r13", stars: 1, source: "App Store",
                  quote: "Worst registration process ever: asks for too much personal info",
                  fix: "Sign in with a phone number and a one-time code. Everything else is optional.",
                  demo: .signIn),
        ReviewFix(id: "r14", stars: 3, source: "App Store",
                  quote: "The store had no idea what my order was, even with the pickup number",
                  fix: "Each order has a QR code. Staff scan it at the counter and see the order straight away.",
                  demo: .pastOrder),
        ReviewFix(id: "r15", stars: 3, source: "App Store · Oct 30",
                  quote: "After payment, a pop-up with no cancel button. I thought I'd lost my order",
                  fix: "Every pop-up has a close button, and nothing covers the order screen.",
                  demo: .pastOrder),
        ReviewFix(id: "r16", stars: 0, source: "Review",
                  quote: "Slow, laggy, offers don't show up",
                  fix: "Home opens straight onto your usual order and saved offers, then live data fills in.",
                  demo: .home),
    ]

    /// The deck's three AI solutions, as features you can open in the app.
    static let solutions: [SolutionFeature] = [
        SolutionFeature(id: "s1a", tag: "S1", title: "Behaviour engine",
                        detail: "Records every order and works out each member's segment from how often they visit and how much their order varies.",
                        demo: .engine),
        SolutionFeature(id: "s1b", tag: "S1", title: "Loyal Regular: a streak, no discount",
                        detail: "Mei orders the same lunch every few days. Home gives recognition, not money off.",
                        demo: .customer("mei")),
        SolutionFeature(id: "s1c", tag: "S1", title: "Curious Regular: new dishes first",
                        detail: "Ben orders something different each visit. Home shows new dishes first, with $5 off one not yet tried.",
                        demo: .customer("ben")),
        SolutionFeature(id: "s1d", tag: "S1", title: "Occasional Habitual: the usual order at the usual time",
                        detail: "Kit comes for curry on Saturdays. Home leads with that order, ready in one tap.",
                        demo: .customer("kit")),
        SolutionFeature(id: "s1e", tag: "S1", title: "Occasional Explorer: drops first",
                        detail: "Sam visits now and then for whatever's new. Home leads with the limited drop.",
                        demo: .customer("sam")),
        SolutionFeature(id: "s1f", tag: "S1", title: "Win-back ladder",
                        detail: "Ivy stopped coming. First a new dish, then a free drink, and $8 off only if there's still no visit. Move on 2 weeks to see each step.",
                        demo: .customer("ivy")),
        SolutionFeature(id: "s1g", tag: "S1", title: "Privacy switches that really switch it off",
                        detail: "Personalisation off gives the same Home as everyone, and the weekly limit caps messages.",
                        demo: .privacy),
        SolutionFeature(id: "s2a", tag: "S2", title: "Rate your meal → store manager",
                        detail: "Feeds the feedback-to-fix loop and adds to the social-listening data.", demo: .feedback),
        SolutionFeature(id: "s2b", tag: "S2", title: "“You said, we fixed”",
                        detail: "Shows Gen Z that complaints lead to real changes.", demo: .fixed),
        SolutionFeature(id: "s3a", tag: "S3", title: "Newstalgia and festival drops",
                        detail: "A countdown, a reserve button and an Instagram story card for free reach.", demo: .drops),
        SolutionFeature(id: "s3b", tag: "S3", title: "Retro stamp card",
                        detail: "Double stamps on weekends and holidays target the Shenzhen problem directly.", demo: .drops),
    ]
}
