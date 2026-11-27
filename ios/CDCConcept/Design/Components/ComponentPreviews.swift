import SwiftUI

// Every component in light mode, dark mode and Easy Mode (larger text), as the plan asks.
// Open this file in Xcode and use the canvas (Editor → Canvas) to see them side by side.

private struct ComponentGallery: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.l) {
                SectionHeader("Club 100", actionTitle: "See all") {}
                RewardsCard(points: 1012, nextRewardAt: 1500, nextReward: "a free lunch set")
                ClubPanel(name: "Mei", points: 1012, nextRewardAt: 1500, nextReward: "a free lunch set")
                StoreBar(branch: SampleData.branches[0], readyText: "Ready in about 6 min") {}
                VStack(spacing: Space.s) {
                    PillButton("Order again · 1 tap") {}
                    PillButton("All drops", filled: false) {}
                    Button("Cancel order") {}.buttonStyle(GhostButtonStyle())
                }
                HStack(spacing: Space.s) {
                    Chip(title: "Signatures 招牌", isOn: true) {}
                    Chip(title: "Curry 咖喱", isOn: false) {}
                }
                HStack(spacing: Space.s) {
                    Pill(text: "Only 2 left", tone: .warn)
                    Pill(text: "Available", tone: .ok)
                    Pill(text: "Dine-in", tone: .dineIn)
                    Pill(text: "Takeaway", tone: .takeaway)
                    PointsCostPill(points: 200)
                }
                HStack(alignment: .top, spacing: Space.s) {
                    ItemTile(item: SampleData.menu[0], stretches: true)
                    ItemTile(item: SampleData.menu[3], stretches: true)
                }
                ProgressBar(value: 2, total: 3, fill: .brandAction)
                PlaceholderBlock(height: 14)
                HStack {
                    Spacer()
                    FloatingOrderButton {}
                }
            }
            .padding(Space.m)
        }
        .screenBackground()
    }
}

#Preview("Light") {
    ComponentGallery()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    ComponentGallery()
        .preferredColorScheme(.dark)
}

#Preview("Easy Mode") {
    ComponentGallery()
        .dynamicTypeSize(.xxLarge)
}
