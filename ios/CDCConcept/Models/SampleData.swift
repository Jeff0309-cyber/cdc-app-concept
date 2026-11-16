import Foundation

/// Everything the concept shows. Menu names and prices are copied from the current app
/// (November 2026). Stock levels, wait times and orders are made up for the demo.
enum SampleData {
    static let branches: [Branch] = [
        Branch(id: "hkbc", zh: "香港商業中心", area: "Sai Wan", address: "186-191 Connaught Road West", km: 0.44, waitMinutes: 6, isBusy: false),
        Branch(id: "north", zh: "北街", area: "Kennedy Town", address: "16 North Street", km: 0.60, waitMinutes: 9, isBusy: false),
        Branch(id: "pakdat", zh: "八達大廈", area: "Sai Ying Pun", address: "292 Queen's Road West", km: 0.87, waitMinutes: 14, isBusy: true),
        Branch(id: "infinitus", zh: "無限極廣場", area: "Sheung Wan", address: "199 Des Voeux Road Central", km: 1.98, waitMinutes: 11, isBusy: true),
        Branch(id: "csw", zh: "長沙灣道", area: "Sham Shui Po", address: "241 Cheung Sha Wan Road, 1/F", km: 4.2, waitMinutes: 7, isBusy: false),
    ]

    static let menu: [MenuItem] = [
        MenuItem(id: "p1", name: "Baked Pork Chop Rice Set", zh: "一哥焗豬扒飯餐", price: 57, category: .signature, glyph: "焗", colorHex: 0xE8962E, tag: "Signature"),
        MenuItem(id: "p2", name: "Four-Cheese Baked Bolognese", zh: "四重芝士焗肉醬意粉", price: 53, category: .signature, glyph: "芝", colorHex: 0xDA7A2E),
        MenuItem(id: "p3", name: "Teriyaki Eel & Chicken Baked Rice", zh: "和風照燒汁鰻魚雞扒焗飯", price: 59, category: .signature, glyph: "鰻", colorHex: 0xA85A24, stock: .low(left: 3), tag: "New"),
        MenuItem(id: "p4", name: "Boneless Hainan Chicken Set", zh: "去骨功夫海南雞", price: 58, category: .chicken, glyph: "雞", colorHex: 0xD8B23A),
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

    /// "Picked for you" on Home. Each pick says why it was picked.
    static let picks: [Pick] = [
        Pick(itemID: "p3", reason: "You order baked rice most weeks"),
        Pick(itemID: "p9", reason: "New high-protein set"),
        Pick(itemID: "d3", reason: "Trial price this week"),
    ]

    static let coupons: [Coupon] = [
        Coupon(id: "c1", title: "$5 off any lunch set", detail: "Spend $50+", value: 5, minimumSpend: 50, status: .available),
        Coupon(id: "c2", title: "Free drink upgrade", detail: "Any set · this week", value: 3, minimumSpend: 40, status: .available),
        Coupon(id: "c3", title: "$4 off breakfast", detail: "Redeemed Nov 3", value: 4, minimumSpend: 40, status: .used),
    ]

    static let orders: [Order] = [
        Order(id: "A119", date: "Nov 14", lines: [CartLine(itemID: "p1", quantity: 1)], total: 57, mode: .dineIn,
              branchID: "csw", payment: .octopus, status: .collected, stage: 2),
        Order(id: "A102", date: "Nov 7", lines: [CartLine(itemID: "p4", quantity: 1), CartLine(itemID: "s1", quantity: 1)], total: 67,
              mode: .takeaway, branchID: "hkbc", payment: .applePay, status: .collected, stage: 2),
        Order(id: "G-3381", date: "Nov 2", lines: [CartLine(itemID: "d2", quantity: 2)], total: 30, mode: .takeaway,
              branchID: "north", payment: .payMe, status: .collected, stage: 2, isGuest: true),
    ]

    static let ledger: [LedgerEntry] = [
        LedgerEntry(date: "Nov 14", detail: "Order A119 · 長沙灣道", delta: "+57 pts"),
        LedgerEntry(date: "Nov 7", detail: "Order A102 · 香港商業中心", delta: "+67 pts"),
        LedgerEntry(date: "Nov 3", detail: "Redeemed $4 breakfast coupon", delta: "−200 pts"),
        LedgerEntry(date: "Oct 30", detail: "App update 6.0 · balance checked, nothing changed", delta: "±0"),
    ]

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
                  demo: .orders),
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
                  fix: "The wallet is stored on the server with a full points history, so updates can't wipe it.",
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

    /// The deck's three AI solutions, as features you can tap in the app.
    static let solutions: [SolutionFeature] = [
        SolutionFeature(id: "s1a", tag: "S1", title: "Your usual, in one tap",
                        detail: "Occasional Habituals get their usual order at their usual time.", demo: .home),
        SolutionFeature(id: "s1b", tag: "S1", title: "Streaks for Loyal Regulars",
                        detail: "Recognition instead of discounts protects the 9.5% margin.", demo: .home),
        SolutionFeature(id: "s1c", tag: "S1", title: "Win-back ladder in the Inbox",
                        detail: "Something new first, then a small gift. A discount comes only as a last resort.", demo: .inbox),
        SolutionFeature(id: "s1d", tag: "S1", title: "Privacy and message cap",
                        detail: "Opt-in personalisation, at most 2 messages a week, and a “delete my data” option. Ready for PDPO.", demo: .privacy),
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
