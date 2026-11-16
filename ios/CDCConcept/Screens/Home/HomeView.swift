import SwiftUI

struct HomeView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text(model.isSignedIn ? "Club 100 · \(model.points.formatted()) pts" : "Guest · your orders are saved on this phone")
                    .font(.subheadline)
                    .foregroundStyle(Theme.mute)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let order = model.activeOrder {
                    LiveOrderCard(order: order)
                }
                modeCard
                usualCard
                dropCard
                streakCard
                picks
                fixedLink
            }
            .padding(.horizontal, Theme.gutter)
            .padding(.top, 4)
            .padding(.bottom, 28)
        }
        .screenBackground()
        .navigationTitle(AppModel.greeting())
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { model.showFixMap = true } label: {
                    Image(systemName: "checklist")
                }
                .accessibilityLabel("Review fix map")
                Button { model.push(.inbox) } label: {
                    Image(systemName: "envelope.badge")
                }
                .accessibilityLabel("Inbox, 2 new messages")
            }
        }
    }

    private var modeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("How are you eating today?").font(Theme.heading(.title3))
            ModeChooser()
            Button { model.push(.branch) } label: {
                HStack(spacing: 8) {
                    Image(systemName: "mappin.and.ellipse")
                    Text("\(model.branch.zh) · \(model.branch.area)").lineLimit(1)
                    Spacer()
                    Text("~\(model.branch.waitMinutes) min").fontWeight(.bold).foregroundStyle(Theme.green)
                    Image(systemName: "chevron.right").foregroundStyle(Theme.mute)
                }
                .font(.subheadline)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Theme.cream, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .card()
        .fixTag("FIX · Dine-in or takeaway asked first, no default")
    }

    private var usualCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Eyebrow("YOUR USUAL · YOU OFTEN ORDER AROUND 12:30")
            HStack(spacing: 12) {
                ItemTile(item: model.item("p1"))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Baked Pork Chop Rice Set").font(.subheadline.weight(.bold))
                    Text("一哥焗豬扒飯餐 · hot milk tea, less sweet").font(.caption).foregroundStyle(Theme.mute)
                }
                Spacer(minLength: 0)
                Text("$57").font(Theme.heading())
            }
            Button("Order again · 1 tap") { model.orderUsual() }
                .buttonStyle(PrimaryButtonStyle())
        }
        .card()
        .solutionTag("S1 · Your usual, at your usual time")
    }

    private var dropCard: some View {
        Button { model.tab = .drops } label: {
            VStack(alignment: .leading, spacing: 4) {
                Eyebrow("NEWSTALGIA DROP #1 · SINCE 1968", color: Theme.yellowSoft)
                Text("1968 Baked Pork Chop Rice").font(Theme.title(.title3))
                HStack(spacing: 4) {
                    Text("復刻1968焗豬扒飯 · drops in")
                    DropCountdown().fontWeight(.bold)
                }
                .font(.caption)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(LinearGradient(colors: [Theme.brown, Color(hex: 0x8A4615)], startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: RoundedRectangle(cornerRadius: Theme.radius, style: .continuous))
        }
        .buttonStyle(.plain)
        .solutionTag("S3 · Newstalgia drop")
    }

    private var streakCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Text("3")
                    .font(Theme.title(.title3))
                    .foregroundStyle(Theme.brown)
                    .frame(width: 44, height: 44)
                    .background(Theme.yellow, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text("3-week streak").font(.subheadline.weight(.bold))
                    Text("One more visit this week unlocks the 1968 retro stamp").font(.caption).foregroundStyle(Theme.mute)
                }
            }
            ProgressView(value: 0.75).tint(Theme.yellow)
        }
        .card()
        .solutionTag("S1 · Recognition for regulars, not discounts")
    }

    private var picks: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Picked for you")
                .font(Theme.heading(.title3))
                .frame(maxWidth: .infinity, alignment: .leading)
                .solutionTag("S1 · AI picks, each with a reason", radius: 8)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(SampleData.picks) { pick in
                        PickCard(pick: pick)
                    }
                }
                .padding(.horizontal, Theme.gutter)
                .padding(.vertical, 2)
            }
            .padding(.horizontal, -Theme.gutter)
        }
    }

    private var fixedLink: some View {
        NavigationLink(value: Route.fixed) {
            HStack(spacing: 10) {
                Image(systemName: "checkmark.seal.fill").font(.title2).foregroundStyle(Theme.green)
                VStack(alignment: .leading, spacing: 2) {
                    Text("You said, we fixed").font(.subheadline.weight(.bold))
                    Text("\(SampleData.reviews.count) app-review complaints, solved").font(.caption).foregroundStyle(Theme.mute)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(Theme.mute)
            }
            .card()
        }
        .buttonStyle(.plain)
        .solutionTag("S2 · The feedback loop, made visible")
    }
}

struct LiveOrderCard: View {
    @Environment(AppModel.self) private var model
    let order: Order

    var body: some View {
        Button { model.push(.order(order.id)) } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Eyebrow(order.stageTitle.uppercased(), color: Theme.green)
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(order.id).font(Theme.title())
                        Text("\(model.branch(order.branchID).zh) · \(order.mode.title)").font(.caption).foregroundStyle(Theme.mute)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(Theme.mute)
            }
            .card()
        }
        .buttonStyle(.plain)
        .fixTag("FIX · Live order pinned to Home")
    }
}

struct PickCard: View {
    @Environment(AppModel.self) private var model
    let pick: Pick

    var body: some View {
        let item = model.item(pick.itemID)
        VStack(alignment: .leading, spacing: 6) {
            ItemTile(item: item, size: 84, stretches: true)
            Text(item.name)
                .font(.footnote.weight(.bold))
                .lineLimit(2, reservesSpace: true)
            Label(pick.reason, systemImage: "sparkles")
                .font(.caption2)
                .foregroundStyle(Theme.brownSoft)
                .lineLimit(2, reservesSpace: true)
            HStack {
                Text(Money.format(item.price)).font(.subheadline.weight(.bold))
                Spacer(minLength: 4)
                QuantityControl(itemID: item.id)
            }
        }
        .padding(10)
        .frame(width: 164)
        .background(.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.line))
    }
}
