import SwiftUI

/// Solution 3: Newstalgia and festival drops, built on the 1968 heritage that rivals can't copy.
struct DropsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                RetroDropCard()
                    .solutionTag("S3 · Newstalgia: a heritage rivals can't copy", radius: 20)
                SectionLabel("Coming up")
                ForEach(SampleData.upcomingDrops) { drop in
                    let isOn = model.notifyDrops.contains(drop.id)
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(drop.title).font(.subheadline.weight(.bold))
                            Text(drop.detail).font(.caption).foregroundStyle(Theme.mute)
                        }
                        Spacer()
                        Button(isOn ? "✓ On" : "Notify me") { model.toggleNotify(drop.id) }
                            .buttonStyle(SmallButtonStyle(filled: !isOn))
                    }
                    .card()
                }
                SectionLabel("Retro stamp card")
                StampCard()
                    .solutionTag("S3 · Weekend stamps bring visits back")
            }
            .padding(.horizontal, Theme.gutter)
            .padding(.top, 14)
            .padding(.bottom, 24)
        }
        .screenBackground()
        .navigationTitle("Drops")
    }
}

struct RetroDropCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(spacing: 8) {
            Text("NEWSTALGIA DROP #1 · SINCE 1968")
                .font(.system(.caption2, design: .rounded, weight: .heavy))
                .kerning(1.2)
            ZStack {
                Circle().fill(.white).frame(width: 104, height: 104)
                Circle().strokeBorder(Theme.red, lineWidth: 7).frame(width: 104, height: 104)
                Circle().strokeBorder(Theme.red, lineWidth: 2).frame(width: 118, height: 118)
                Text("焗").font(.system(size: 42, weight: .black, design: .rounded))
            }
            .padding(.vertical, 6)
            Text("1968 Baked Pork Chop Rice").font(Theme.title(.title3))
            Text("復刻1968焗豬扒飯 · $68").font(.footnote.weight(.bold))
            Text("The original 1968 recipe, served in a retro box. 150 per store per day.")
                .font(.footnote)
                .multilineTextAlignment(.center)
            HStack(spacing: 4) {
                Text("Drops Sat 11:00 ·")
                DropCountdown().fontWeight(.bold)
            }
            .font(.footnote)
            .foregroundStyle(Theme.yellowSoft)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(Theme.brown, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            if model.reservedDrop {
                Button("✓ Reserved at \(model.branch.zh) · set aside for you") { model.toggleReservation() }
                    .buttonStyle(SecondaryButtonStyle())
            } else {
                Button("Reserve one") { model.toggleReservation() }
                    .buttonStyle(PrimaryButtonStyle())
            }
            ShareLink(item: "I reserved the 1968 Baked Pork Chop Rice, Café de Coral's Newstalgia Drop #1 #Newstalgia #大家樂") {
                Label("Share story card", systemImage: "square.and.arrow.up")
            }
            .buttonStyle(GhostButtonStyle())
        }
        .foregroundStyle(Theme.brown)
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(Theme.paper, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.brown, lineWidth: 3))
    }
}

struct StampCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 4), spacing: 12) {
                ForEach(Array(SampleData.stamps.enumerated()), id: \.offset) { index, stamp in
                    stampView(stamp, collected: index < 3)
                }
            }
            Text("3 of 8 collected. Weekend and public-holiday visits earn double stamps.")
                .font(.caption)
                .foregroundStyle(Theme.mute)
        }
        .card()
    }

    private func stampView(_ text: String, collected: Bool) -> some View {
        Circle()
            .fill(collected ? Color(hex: 0xFFF1EE) : .clear)
            .aspectRatio(1, contentMode: .fit)
            .overlay(Circle().strokeBorder(collected ? Theme.red : Theme.idle,
                                           style: StrokeStyle(lineWidth: collected ? 3 : 2, dash: collected ? [] : [4, 3])))
            .overlay(
                Text(text)
                    .font(.system(.caption2, design: .rounded, weight: .heavy))
                    .foregroundStyle(collected ? Theme.red : Color(hex: 0xC9BBA6))
            )
            .rotationEffect(.degrees(collected ? -8 : 0))
            .accessibilityLabel("\(text) stamp, \(collected ? "collected" : "not collected yet")")
    }
}

/// Live countdown to the next Saturday 11:00 drop.
struct DropCountdown: View {
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            Text(Self.text(until: Self.nextDrop(after: context.date), from: context.date))
                .monospacedDigit()
        }
    }

    static func nextDrop(after now: Date) -> Date {
        var components = DateComponents()
        components.weekday = 7  // Saturday
        components.hour = 11
        components.minute = 0
        return Calendar.current.nextDate(after: now, matching: components, matchingPolicy: .nextTime) ?? now
    }

    static func text(until target: Date, from now: Date) -> String {
        let seconds = max(0, Int(target.timeIntervalSince(now)))
        return String(format: "%dd %02dh %02dm %02ds",
                      seconds / 86_400, seconds % 86_400 / 3_600, seconds % 3_600 / 60, seconds % 60)
    }
}
