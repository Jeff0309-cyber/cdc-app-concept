import SwiftUI

struct BranchPickerView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Picker("Branches", selection: model.binding(\.branchTab)) {
                    Text("Nearby").tag(BranchTab.nearby)
                    Text("Favourites (\(model.favourites.count))").tag(BranchTab.favourites)
                    Text("Recent").tag(BranchTab.recent)
                }
                .pickerStyle(.segmented)

                VStack(spacing: 12) {
                    if model.branchList.isEmpty {
                        Text("Tap ♥ on a branch to save it here.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.mute)
                            .padding(.vertical, 30)
                    }
                    ForEach(model.branchList) { branch in
                        BranchRow(branch: branch) {
                            model.branchID = branch.id
                            dismiss()
                            model.flash("Branch set to \(branch.zh)")
                        }
                    }
                }
                .fixTag("FIX · Every favourite is listed, not just 1", active: model.branchTab == .favourites)
            }
            .padding(Theme.gutter)
        }
        .screenBackground()
        .navigationTitle("Choose branch")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct BranchRow: View {
    @Environment(AppModel.self) private var model
    let branch: Branch
    let onPick: () -> Void

    var body: some View {
        let isFavourite = model.favourites.contains(branch.id)
        let isSelected = model.branchID == branch.id
        HStack(spacing: 10) {
            Button(action: onPick) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(branch.zh).font(.headline)
                        Text(branch.area).font(.caption).foregroundStyle(Theme.mute)
                    }
                    Text(branch.address).font(.caption).foregroundStyle(Theme.mute)
                    HStack(spacing: 6) {
                        Pill(text: "\(branch.km.formatted(.number.precision(.fractionLength(0...2)))) km")
                        Pill(text: "~\(branch.waitMinutes) min · \(branch.isBusy ? "Busy" : "Normal")",
                             systemImage: "clock", tone: branch.isBusy ? .warn : .ok)
                    }
                    .padding(.top, 2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button { model.toggleFavourite(branch.id) } label: {
                Image(systemName: isFavourite ? "heart.fill" : "heart")
                    .font(.title3)
                    .foregroundStyle(isFavourite ? Theme.red : Theme.idle)
                    .frame(width: 40, height: 40)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isFavourite ? "Remove \(branch.zh) from favourites" : "Add \(branch.zh) to favourites")
        }
        .card()
        .overlay(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous)
            .strokeBorder(isSelected ? Theme.brown : .clear, lineWidth: 2))
    }
}
