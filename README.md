# Café de Coral App 2.0: concept prototype

A redesigned Café de Coral ordering app, built by Team 26210 for the "Gateway to Tomorrow" case competition. It fixes 16 problems that customers raise in App Store and Google Play reviews, and it builds in the team's three AI solutions for winning back Gen Z.

The repo has two versions of the same concept: a native iPhone app (SwiftUI) and a clickable web version.

> **Student concept.** Not affiliated with or endorsed by Café de Coral Holdings Limited. Menu items and prices come from the current app (November 2026). Stock levels, wait times and orders are simulated, and the app makes no network calls.

| Home | Menu | Checkout | Payment hang |
|---|---|---|---|
| <img src="docs/screenshots/1-home.jpg" width="200" alt="Home screen"> | <img src="docs/screenshots/2-menu.jpg" width="200" alt="Menu with live stock"> | <img src="docs/screenshots/3-checkout.jpg" width="200" alt="Checkout"> | <img src="docs/screenshots/4-payment-hang.jpg" width="200" alt="Payment taking longer than usual"> |

| Order ticket | Drops | Inbox | Review → fix map |
|---|---|---|---|
| <img src="docs/screenshots/5-order.jpg" width="200" alt="Order ticket with QR code"> | <img src="docs/screenshots/6-drops.jpg" width="200" alt="Newstalgia drop"> | <img src="docs/screenshots/7-inbox.jpg" width="200" alt="Win-back inbox"> | <img src="docs/screenshots/8-fix-map.jpg" width="200" alt="Review to fix map"> |

Red tags mark a fix for a review complaint. Green tags mark one of the three AI solutions. You can turn the tags off in the app.

## What's in this repo

| Folder | What it is |
|---|---|
| `ios/` | The iPhone app in SwiftUI (iOS 17 or later), with unit tests. Open `ios/CDCConcept.xcodeproj` in Xcode. |
| `docs/` | The web version (`docs/index.html`) and the screenshots above. |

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

## Open the web version

Open `docs/index.html` in any browser. It works offline and needs no setup.

To give it a public link, turn on GitHub Pages: **Settings → Pages → Deploy from a branch**, then choose `main` and the `/docs` folder. Anyone with the link can then see the page.

## Presenting it

- Tap the **checklist button** at the top of Home, or go to **Me → Pitch demo**, to open the review → fix map. Tap any row to jump straight to the screen that fixes it.
- **Show fix tags** turns the red and green tags on or off. Turn them off for clean screenshots.
- **Simulate a payment hang** makes the next payment get stuck, to show that the order and the coupon are no longer lost.

You can also open a screen directly when the app launches. In Xcode, go to **Product → Scheme → Edit Scheme → Run → Arguments**. A few arguments are already there; tick the one you want.

| Launch argument | Opens |
|---|---|
| `-demoScreen r1` to `r16` | The screen for each review fix in the table below |
| `-demoScreen s1a` to `s3b` | Each AI solution feature |
| `-demoScreen payissue` | The "payment is taking longer than usual" screen |
| `-demoScreen live` | A just-paid order moving from Paid to Cooking to Ready |
| `-demoScreen home`, `menu`, `drops`, `orders`, `me` | That tab |
| `-demoScreen fixmap` | The review → fix map |
| `-fixTags NO` | Hides the red and green tags |
| `-easyMode YES` | Starts in Easy Mode (larger text) |

## Every review complaint, fixed

| | Complaint | Fix |
|---|---|---|
| r1 | Coupon disappears after payment processing hangs | Coupons are held during payment and spent only when it succeeds. A stuck payment offers Keep waiting, Pay another way or Cancel, and the coupon comes back. |
| r2 | Charged by Apple Pay but no ticket number in the app | The order number is issued before you pay and saved to Orders straight away. A charge with no order is refunded automatically. |
| r3 | The Order History page is hard to find | Orders has its own tab, and a live order card sits at the top of Home. |
| r4 | Guest orders aren't saved; close the app and the number is gone | Guest orders are saved on the phone and listed in Orders. |
| r5 | Express order defaults to takeaway; dine-in orders treated as takeaway | Dine-in or takeaway is asked with no default, and a colour-coded banner stays on every order step. |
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
| **S1 AI personal marketing** | Home: "Your usual" in one tap, a streak for regulars instead of a discount, and AI picks that say why they were picked. Inbox: the win-back ladder (something new, then a small gift, a discount only as a last resort). Me → Privacy: opt-in personalisation, a weekly message cap and data controls for the PDPO. |
| **S2 Social listening and feedback** | Orders → a finished order → Rate this meal, which goes to the store manager. Home → "You said, we fixed". |
| **S3 Brand reinvention** | Drops: the Newstalgia 1968 Baked Pork Chop Rice drop with a countdown, a reserve button and a story card to share, festival drops, and a retro stamp card with double stamps on weekends. |

## How it's built

- SwiftUI for iOS 17 and later, with no third-party packages and no network calls. All the data is in `SampleData.swift`.
- One `@Observable` model, `AppModel`, holds the state and actions. Each tab has its own navigation path, which is how "Show me" can jump to any screen.
- Order QR codes are generated with Core Image, so they really scan.
- Easy Mode raises the Dynamic Type size across the app.
- The unit tests use Swift Testing and cover the payment, coupon, dining-mode, favourites and stock fixes.

```
ios/
  CDCConcept/
    App/          app entry, tabs and navigation, AppModel (state and actions)
    Models/       data types and the sample data
    Design/       colours, shared components, fix tags, QR code, flow layout
    Screens/      Home, Order, Orders, Drops, Me and the pitch demo
  CDCConceptTests/
    AppModelTests.swift
docs/
  index.html      the web version
  screenshots/
```
