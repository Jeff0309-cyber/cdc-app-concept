# Café de Coral App 2.0: concept prototype

A redesigned Café de Coral ordering app, built by Team 26210 for the "Gateway to Tomorrow" case competition. It fixes 16 problems that customers raise in App Store and Google Play reviews, and it builds in the team's three AI solutions for winning back Gen Z. Solution 1 runs as a working behaviour engine: the app records each member's orders and decides what to show them from that history.

The repo has two versions of the concept: a native iPhone app (SwiftUI) and a simpler clickable web version. The behaviour engine is in the iPhone app only.

> **Student concept.** Not affiliated with or endorsed by Café de Coral Holdings Limited. Menu items and prices come from the current app (November 2026). The 30 branch addresses are real (see [Branches](#branches)). The sample customers, their orders, stock levels and wait times are made up, and the app makes no network calls.

| Home | Menu | Checkout | Payment hang |
|---|---|---|---|
| <img src="docs/screenshots/1-home.jpg" width="200" alt="Home for a Loyal Regular"> | <img src="docs/screenshots/2-menu.jpg" width="200" alt="Menu with live stock"> | <img src="docs/screenshots/3-checkout.jpg" width="200" alt="Checkout"> | <img src="docs/screenshots/4-payment-hang.jpg" width="200" alt="Payment taking longer than usual"> |

| Order ticket | Drops | Review → fix map | Behaviour engine |
|---|---|---|---|
| <img src="docs/screenshots/5-order.jpg" width="200" alt="Order ticket with QR code"> | <img src="docs/screenshots/6-drops.jpg" width="200" alt="Newstalgia drop"> | <img src="docs/screenshots/7-fix-map.jpg" width="200" alt="Review to fix map"> | <img src="docs/screenshots/8-engine.jpg" width="200" alt="Behaviour engine screen"> |

Red tags mark a fix for a review complaint. Green tags mark one of the three AI solutions. You can turn the tags off in the app.

## What's in this repo

| Folder | What it is |
|---|---|
| `ios/` | The iPhone app in SwiftUI (iOS 17 or later), with unit tests. Open `ios/CDCConcept.xcodeproj` in Xcode. |
| `docs/` | The web version (`docs/index.html`) and the screenshots in this README. |

## Run the iPhone app

1. Open `ios/CDCConcept.xcodeproj` in Xcode 16 or later.
2. Choose an iPhone simulator at the top of the Xcode window, then press **⌘R**.

To run it on your own iPhone, connect the phone and choose it as the run destination. Then select the **CDCConcept** target, open **Signing & Capabilities** and choose your own team. If Xcode says the bundle identifier isn't available, change `com.jeffreyriku3.cdcconcept` to something unique.

To run the tests, press **⌘U** in Xcode, or run this from the terminal. Change the simulator name if yours is different:

```bash
cd ios
xcodebuild test -project CDCConcept.xcodeproj -scheme CDCConcept \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

## Solution 1: the behaviour engine

The app records every order a member places: the day and time, the branch, the items, and whether a coupon was used. The record is kept on the phone between launches. From it, the app works out three things, and Home, the Inbox and the wallet change to match.

**1. The member's segment.** These are the deck's four segments, from two questions:

| | Same order (one dish is 60% or more of their last 10 visits) | Tries new things |
|---|---|---|
| **Visits often** (usually a week or less between visits) | **Loyal Regular**: a streak and a badge to aim for, no discount | **Curious Regular**: new dishes first, with $5 off one they haven't tried |
| **Visits rarely** | **Occasional Habitual**: their usual order at their usual day and time, ready in one tap | **Occasional Explorer**: limited and festival drops first |

**2. Whether they're drifting.** A member counts as drifting once the gap since their last visit passes twice their usual gap (and at least 14 days). The win-back ladder then replaces their normal Home, one step every 14 days without a visit:

1. Something new: a new dish that fits their taste. No discount.
2. A small gift: a free drink upgrade, about $3.
3. A discount: $8 off, the last resort.

Ordering again resets the ladder.

**3. What to hold back.** Loyal Regulars and Habituals get no discount, because most of their visits already happen without a coupon. Curious Regulars' coupon only works on a dish they haven't tried, so it pays for a trial rather than a visit they'd make anyway. This is the deck's north-star KPI, visits without a coupon, applied to each member.

Every personal card has a **Why am I seeing this?** link that gives the reason from the member's own history, for example "6 of your last 7 orders were HK Curry Beef Brisket Rice, usually on Saturdays around 12:30."

The **Privacy** switches really work. With "Personalise with my orders" off, Home looks the same for everyone and picks have no reasons. With "Offer messages" off, the Inbox is empty. The weekly limit (1 to 3 messages) cuts the Inbox and says how many were held back.

These are plain rules running on the phone. They stand in for the trained churn and uplift models in the deck, which would need Club 100's order history and a holdout group.

### The five sample customers

| Customer | Order history | What the engine decides |
|---|---|---|
| **Mei** | The same pork chop lunch every 3 days | Loyal Regular: a weeks-in-a-row streak, a badge to aim for and "Order my usual". No discount. |
| **Ben** | Twice a week, a different dish each time | Curious Regular: two new dishes first, with $5 off the one closest to Ben's taste. |
| **Kit** | Curry beef brisket, every other Saturday around 12:30 | Occasional Habitual: the usual order, for the usual day and time. |
| **Sam** | Every 10 days or so, always something different | Occasional Explorer: the limited drop leads, with early reservation. |
| **Ivy** | Hainan chicken every 5 days, then nothing for 20 days | Drifting: win-back step 1, a new chicken dish and no coupon. |

| Ben | Kit | Sam | Ivy, step 1 |
|---|---|---|---|
| <img src="docs/screenshots/s1-ben.jpg" width="200" alt="Curious Regular"> | <img src="docs/screenshots/s1-kit.jpg" width="200" alt="Occasional Habitual"> | <img src="docs/screenshots/s1-sam.jpg" width="200" alt="Occasional Explorer"> | <img src="docs/screenshots/s1-ivy-step1.jpg" width="200" alt="Drifting, step 1"> |

| Ivy, 2 weeks later | Ivy, 4 weeks later | Ivy's Inbox | Personalisation off |
|---|---|---|---|
| <img src="docs/screenshots/s1-ivy-step2.jpg" width="200" alt="Drifting, step 2"> | <img src="docs/screenshots/s1-ivy-step3.jpg" width="200" alt="Drifting, step 3"> | <img src="docs/screenshots/s1-ivy-inbox.jpg" width="200" alt="Inbox with the weekly limit and earlier steps"> | <img src="docs/screenshots/s1-privacy-off.jpg" width="200" alt="Home with personalisation off"> |

## Branches

The branch picker lists 30 real Café de Coral branches: 12 on Hong Kong Island, 10 in Kowloon and 8 in the New Territories.

- **Search** by branch name, district or street, in English or Chinese. "旺角", "mong kok" and "TST" all work.
- **Region chips** (All, HK Island, Kowloon, NT) filter the Nearby list.
- **Nearby** sorts by distance from a fixed demo location in Sai Wan. A real build would use the phone's location instead.
- **Recent** lists the branches the member actually ordered from, newest first, taken from their order history.

The Chinese addresses are copied exactly from the 165-branch list in [Weekend Weekly (新假期), 10 May 2023](https://www.weekendhk.com/dining/%E5%A4%A7%E5%AE%B6%E6%A8%82-%E6%97%A9%E9%A4%90-%E5%A4%96%E8%B3%A3-%E9%A4%90%E7%89%8C-%E4%B8%8B%E5%8D%88%E8%8C%B6-%E5%84%AA%E6%83%A0-ww02-1494205/). That list gives no branch names, so each branch is named after the building in its address. Coordinates come from Apple Maps. The English addresses are translations. Wait times and "Busy" are made up. Branches open and close, so check the list against the live app before a pitch. The data is in `SampleData.branches`.

| Nearby | Search | Recent (Sam) |
|---|---|---|
| <img src="docs/screenshots/9-branches.jpg" width="200" alt="Branch list, nearest first, with region chips"> | <img src="docs/screenshots/9-branches-search.jpg" width="200" alt="Searching 旺角 finds the Mong Kok branch"> | <img src="docs/screenshots/9-branches-recent.jpg" width="200" alt="Recent branches from Sam's orders"> |

## Presenting it

- **Pitch strip on Home:** switch between the five customers and **move on 2 weeks** without leaving Home. Judges can watch the same app treat each customer differently, and watch Ivy's ladder advance from a new dish to a free drink to $8 off.
- **Behaviour engine screen** (Me → Pitch demo, or the pitch strip menu): what the app recorded about the customer, where they sit in the segment grid and why, how close they are to drifting, and what the engine does and holds back.
- **Review → fix map** (the checklist button on Home): the five customers, every review complaint and every AI feature, each with a "Show me" button.
- **Simulate a payment hang** makes the next payment get stuck, to show that the order and the coupon are no longer lost.
- **Reset demo data** puts every customer back to their starting history. Orders you place while rehearsing are otherwise kept between launches.

You can also set things up when the app launches. In Xcode, go to **Product → Scheme → Edit Scheme → Run → Arguments**. A few arguments are already there; tick the ones you want.

| Launch argument | What it does |
|---|---|
| `-customer mei` (or `ben`, `kit`, `sam`, `ivy`) | Signs in as that sample customer |
| `-skipDays 14` | Starts that many days in the future, with no visits in between |
| `-resetDemo YES` | Restores every customer's starting history |
| `-personalise NO` | Turns personalisation off for the current customer |
| `-demoScreen r1` to `r16` | Opens the screen for each review fix in the table below |
| `-demoScreen s1a` to `s3b` | Opens each AI solution feature |
| `-demoScreen home`, `menu`, `drops`, `orders`, `me`, `inbox`, `wallet`, `privacy`, `engine` | Opens that screen |
| `-engineSection segment` (or `recorded`, `drift`, `decision`, `orders`) | Opens the engine screen at that section |
| `-demoScreen payissue` | The "payment is taking longer than usual" screen |
| `-demoScreen live` | A just-paid order moving from Paid to Cooking to Ready |
| `-demoScreen fixmap` | The review → fix map |
| `-demoScreen branches` (or `recent`) | Opens the branch picker on Nearby (or Recent) |
| `-branchSearch 旺角` | Opens the branch picker with that search typed in |
| `-branchRegion kowloon` (or `island`, `newTerritories`) | Opens the branch picker filtered to that region |
| `-fixTags NO` | Hides the red and green tags and the pitch strip |
| `-easyMode YES` | Starts in Easy Mode (larger text) |

## Open the web version

Open `docs/index.html` in any browser. It works offline and needs no setup. It covers the review fixes, the overall design and the full branch list with search, but not the behaviour engine.

To give it a public link, turn on GitHub Pages: **Settings → Pages → Deploy from a branch**, then choose `main` and the `/docs` folder. Anyone with the link can then see the page.

## Every review complaint, fixed

| | Complaint | Fix |
|---|---|---|
| r1 | Coupon disappears after payment processing hangs | Coupons are held during payment and spent only when it succeeds. A stuck payment offers Keep waiting, Pay another way or Cancel, and the coupon comes back. |
| r2 | Charged by Apple Pay but no ticket number in the app | The order number is issued before you pay and saved to Orders straight away. A charge with no order is refunded automatically. |
| r3 | The Order History page is hard to find | Orders has its own tab, and a live order card sits at the top of Home. |
| r4 | Guest orders aren't saved; close the app and the number is gone | Guest orders are saved on the phone and listed in Orders. They're never used to personalise anything. |
| r5 | Express order defaults to takeaway; dine-in orders treated as takeaway | Dine-in or takeaway is asked with no default before any order goes through, and a colour-coded banner stays on every order step. |
| r6 | The menu loads twice | You pick dine-in or takeaway before the menu loads, so it loads once. |
| r7 | Favourites shows only 1 branch out of 3 | Every favourite branch is listed, with live wait times. |
| r8 | Everything is out of stock; a pre-ordered dish was sold out on arrival | Live stock per branch ("Only 2 left"), a suggested swap for sold-out items, and pre-ordered portions set aside. |
| r9 | Google Pay removed; the Visa option doesn't work | Google Pay is back, and all 7 payment methods work, including a saved card. |
| r10 | The app often can't read Octopus | Octopus pays inside the Octopus app, so no card tap is needed. |
| r11 | Points and coupons wiped after an update | The wallet is stored on the account with a full points history. |
| r12 | Unstable for half an hour at lunch | Pickup slots spread the 12:30 rush, and quieter times are labelled. |
| r13 | Registration asks for too much personal information | Sign in with a phone number and a one-time code. Everything else is optional. |
| r14 | The store didn't know my order, even with the pickup number | Each order has a QR code that staff scan at the counter. |
| r15 | A pop-up after payment had no cancel button | Every pop-up has a close button, and nothing covers the order screen. |
| r16 | Slow and laggy; offers don't show up | Home opens on your usual order and saved offers, then live data fills in. |

## The three AI solutions in the app

| Solution | Where to find it |
|---|---|
| **S1 AI personal marketing** | The behaviour engine above: segments from each member's own orders, a different Home for each segment, the win-back ladder, "Why am I seeing this?", and Privacy switches that turn it off. See it on Home with the pitch strip, in the Inbox, in the wallet, and on the engine screen. |
| **S2 Social listening and feedback** | Orders → a finished order → Rate this meal, which goes to the store manager. Home → "You said, we fixed". |
| **S3 Brand reinvention** | Drops: the Newstalgia 1968 Baked Pork Chop Rice drop with a countdown, a reserve button and a story card to share, festival drops, and a retro stamp card with double stamps on weekends. Occasional Explorers see the drop first. |

## How it's built

- SwiftUI for iOS 17 and later, with no third-party packages and no network calls.
- `BehaviourEngine.swift` holds the Solution 1 rules as plain functions: it reads a list of orders and returns a profile (segment, usual order, drift) and a plan (what Home leads with, which offers to give, and the reasons). All the thresholds are in `BehaviourRules`, in one place.
- `AppModel` holds the app's state and actions. Orders, the chosen customer and each member's privacy settings are saved as a JSON file on the phone, so they survive relaunches.
- The sample customers' histories are generated back from today, so their stories hold whatever day you open the app.
- Order QR codes are generated with Core Image, so they really scan.
- Easy Mode raises the Dynamic Type size across the app.
- 25 unit tests use Swift Testing. They cover the payment and coupon fixes, each customer's segment and Home, the win-back ladder, the privacy switches, the weekly message limit, orders being kept between launches, and the branch list, search and Recent.

```
ios/
  CDCConcept/
    App/          app entry, tabs and navigation, AppModel (state, actions, saving)
    Models/       data types, BehaviourEngine (Solution 1) and the sample data
    Design/       colours, shared components, fix tags, QR code, flow layout
    Screens/      Home, Order, Orders, Drops, Me, and the pitch demo screens
  CDCConceptTests/
    AppModelTests.swift
docs/
  index.html      the web version
  screenshots/
```
