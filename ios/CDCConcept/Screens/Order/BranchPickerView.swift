import SwiftUI

struct BranchPickerView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    // Launch arguments `-branchSearch 旺角` and `-branchRegion kowloon` preset these for rehearsals.
    @State private var query = UserDefaults.standard.string(forKey: "branchSearch") ?? ""
    @State private var region = UserDefaults.standard.string(forKey: "branchRegion").flatMap(Region.init(rawValue:))

    /// The region chips only filter the Nearby list.
    private var regionFilter: Region? { model.branchTab == .nearby ? region : nil }

    private var shown: [Branch] {
        model.branchList.filter { branch in
            (regionFilter == nil || branch.region == regionFilter) && branch.matches(query)
        }
    }

    private var isSearching: Bool { !query.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        let shown = shown
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Picker("Branches", selection: model.binding(\.branchTab)) {
                    Text("Nearby").tag(BranchTab.nearby)
                    Text("Favourites (\(model.favourites.count))").tag(BranchTab.favourites)
                    Text("Recent").tag(BranchTab.recent)
                }
                .pickerStyle(.segmented)

                if model.branchTab == .nearby {
                    regionChips
                }

                if let summary = summary(count: shown.count) {
                    Label(summary, systemImage: isSearching ? "magnifyingglass" : "location.fill")
                        .font(.caption)
                        .foregroundStyle(Color.textSecondary)
                }

                VStack(spacing: 12) {
                    if shown.isEmpty {
                        Text(emptyMessage)
                            .font(.subheadline)
                            .foregroundStyle(Color.textSecondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 30)
                    }
                    ForEach(shown) { branch in
                        BranchRow(branch: branch) {
                            model.branchID = branch.id
                            dismiss()
                            model.flash("Branch set to \(branch.zh)")
                        }
                    }
                }
                .fixTag("r7 · Every favourite branch is listed, not just 1", active: model.branchTab == .favourites)
            }
            .padding(Space.m)
        }
        .scrollDismissesKeyboard(.immediately)
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "Branch, district or street · 地區")
        .screenBackground()
        .navigationTitle("Choose branch")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var regionChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Space.s) {
                Chip(title: "All", isOn: region == nil) { region = nil }
                ForEach(Region.allCases) { option in
                    let count = SampleData.branches.filter { $0.region == option }.count
                    Chip(title: "\(option.shortTitle) \(count)", isOn: region == option) {
                        region = region == option ? nil : option
                    }
                    .accessibilityLabel("\(option.title), \(count) branches")
                }
            }
            .padding(.horizontal, Space.m)
        }
        .padding(.horizontal, -Space.m)
    }

    private func summary(count: Int) -> String? {
        if isSearching {
            return count == 0 ? nil : count == 1 ? "1 branch found" : "\(count) branches found"
        }
        switch model.branchTab {
        case .nearby: return "\(count) branches · nearest first from \(SampleData.demoLocationName) (demo location)"
        case .recent: return count == 0 ? nil : "From your order history, most recent first"
        case .favourites: return nil
        }
    }

    private var emptyMessage: String {
        if isSearching {
            return "No branch matches “\(query)”.\nTry a district such as Mong Kok or 旺角, or a street name."
        }
        switch model.branchTab {
        case .favourites: return "Tap ♥ on a branch to save it here."
        case .recent: return "Branches you order from will show up here."
        case .nearby: return "No branches in this area."
        }
    }
}

struct BranchRow: View {
    @Environment(AppModel.self) private var model
    let branch: Branch
    let onPick: () -> Void

    var body: some View {
        let isFavourite = model.favourites.contains(branch.id)
        let isSelected = model.branchID == branch.id
        HStack(spacing: Space.s) {
            // Line one: name, distance and wait. Line two: the address.
            Button(action: onPick) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(branch.zh).font(Theme.heading()).foregroundStyle(Color.textPrimary)
                        Text(branch.area).font(.caption).foregroundStyle(Color.textSecondary).lineLimit(1)
                        Spacer(minLength: 4)
                        Text(branch.distanceText).font(.footnote.weight(.semibold)).monospacedDigit()
                            .foregroundStyle(Color.textPrimary)
                        Text("· ~\(branch.waitMinutes) min").font(.footnote.weight(.semibold)).monospacedDigit()
                            .foregroundStyle(branch.isBusy ? Color.warning : Color.success)
                    }
                    Text(branch.address)
                        .font(.footnote)
                        .foregroundStyle(Color.textSecondary)
                        .lineLimit(2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(branch.zh), \(branch.area), \(branch.distanceText), about \(branch.waitMinutes) minutes\(branch.isBusy ? ", busy" : ""). \(branch.address)")
            .accessibilityHint(isSelected ? "Selected branch" : "Order from this branch")

            Button { model.toggleFavourite(branch.id) } label: {
                Image(systemName: isFavourite ? "heart.fill" : "heart")
                    .font(.title3)
                    .foregroundStyle(isFavourite ? Color.brandPrimary : Color.textSecondary)
                    .frame(width: Touch.minimum, height: Touch.minimum)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isFavourite ? "Remove \(branch.zh) from favourites" : "Add \(branch.zh) to favourites")
        }
        .brandCard()
        .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
            .strokeBorder(isSelected ? Color.brandPrimary : .clear, lineWidth: 2))
    }
}
