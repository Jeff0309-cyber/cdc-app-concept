import SwiftUI

/// Solution 3: Newstalgia and festival drops, built on the 1968 heritage that rivals can't copy.
/// The one place for a retro serif: the drop's title.
struct DropsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.l) {
                RetroDropCard()
                    .solutionTag("S3 · Newstalgia: a heritage rivals can't copy")
                VStack(alignment: .leading, spacing: Space.s) {
                    SectionHeader("Coming up")
                    ForEach(SampleData.upcomingDrops) { drop in
                        let isOn = model.notifyDrops.contains(drop.id)
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(drop.title).font(Theme.heading(.subheadline))
                                Text(drop.detail).font(.caption).foregroundStyle(Color.textSecondary)
                            }
                            Spacer()
                            Button(isOn ? "✓ On" : "Notify me") { model.toggleNotify(drop.id) }
                                .buttonStyle(SmallButtonStyle(filled: false))
                        }
                        .brandCard()
                    }
                }
                VStack(alignment: .leading, spacing: Space.s) {
                    SectionHeader("Retro stamp card")
                    StampCard()
                        .solutionTag("S3 · Weekend stamps bring visits back")
                }
            }
            .padding(.horizontal, Space.m)
            .padding(.top, Space.s)
            .padding(.bottom, 96)
        }
        .screenBackground()
        .navigationTitle("Drops")
    }
}

struct RetroDropCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(spacing: Space.s) {
            Text("NEWSTALGIA DROP #1 · SINCE 1968")
                .font(.caption2.weight(.semibold))
                .kerning(1.4)
                .foregroundStyle(Color.onDeepSecondary)
            ZStack {
                Circle().strokeBorder(Color.onDeep, lineWidth: 6).frame(width: 100, height: 100)
                Circle().strokeBorder(Color.onDeepSecondary, lineWidth: 1.5).frame(width: 114, height: 114)
                Text("焗").font(.system(size: 42, weight: .bold, design: .serif)).foregroundStyle(Color.onDeep)
            }
            .padding(.vertical, 4)
            .accessibilityHidden(true)
            Text("1968 Baked Pork Chop Rice")
                .font(Theme.retro(.title2))
                .foregroundStyle(Color.onDeep)
                .multilineTextAlignment(.center)
            Text("復刻1968焗豬扒飯 · $68").font(.footnote.weight(.semibold)).foregroundStyle(Color.onDeep)
            Text("The original 1968 recipe, served in a retro box. 150 per store per day.")
                .font(.footnote)
                .foregroundStyle(Color.onDeepSecondary)
                .multilineTextAlignment(.center)
            HStack(spacing: 4) {
                Text("Drops Sat 11:00 ·")
                DropCountdown().fontWeight(.semibold)
            }
            .font(.footnote)
            .foregroundStyle(Color.onDeep)
            .padding(.vertical, 6)
            if model.reservedDrop {
                Button("✓ Reserved at \(model.branch.zh)") { model.toggleReservation() }
                    .buttonStyle(SmallButtonStyle(filled: true))
                Text("One portion is set aside for you. Tap to cancel.")
                    .font(.caption)
                    .foregroundStyle(Color.onDeepSecondary)
            } else {
                Button("Reserve one") { model.toggleReservation() }
                    .buttonStyle(PrimaryButtonStyle())
            }
            ShareLink(item: "I reserved the 1968 Baked Pork Chop Rice, Café de Coral's Newstalgia Drop #1 #Newstalgia #大家樂") {
                Label("Share story card", systemImage: "square.and.arrow.up")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.onDeep)
                    .frame(minHeight: Touch.minimum)
            }
        }
        .padding(Space.l)
        .frame(maxWidth: .infinity)
        .background(Color.brandDeep, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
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
                .foregroundStyle(Color.textSecondary)
        }
        .brandCard()
    }

    private func stampView(_ text: String, collected: Bool) -> some View {
        Circle()
            .fill(collected ? Color.brandSoft : Color.clear)
            .aspectRatio(1, contentMode: .fit)
            .overlay(Circle().strokeBorder(collected ? Color.brandPrimary : Color.hairline,
                                           style: StrokeStyle(lineWidth: collected ? 3 : 2, dash: collected ? [] : [4, 3])))
            .overlay(
                Text(text)
                    .font(.system(.caption2, design: .serif, weight: .bold))
                    .foregroundStyle(collected ? Color.brandPrimary : Color.textSecondary)
            )
            .rotationEffect(.degrees(collected ? -8 : 0))
            .accessibilityLabel("\(text) stamp, \(collected ? "collected" : "not collected yet")")
    }
}

/// Live countdown to the next Saturday 11:00 drop. It counts to a real time, so it's never fake urgency.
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
