import SwiftUI

struct BoardView: View {
    @ObservedObject var store: AppStore
    @State private var lane: BoardLane = .today

    var body: some View {
        VStack(spacing: 0) {
            Picker("Board lane", selection: $lane) {
                ForEach(BoardLane.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(SegmentedPickerStyle())
            .padding()
            boardContent
        }
        .paperBackground()
        .navigationTitle("The first seven days")
    }

    @ViewBuilder private var boardContent: some View {
        if let plan = store.plan, PlanRules.canActivateBoard(plan) {
            let items = PlanRules.sevenDayItems(in: plan).filter { PlanRules.lane(for: $0) == lane }
            if items.isEmpty {
                EmptyLane(lane: lane)
            } else {
                List(items) { item in
                    BoardItemRow(item: item, onChange: store.replaceItem)
                        .listRowBackground(Theme.paperRaised)
                }.listStyle(InsetGroupedListStyle())
            }
        } else {
            BoardLockedView()
        }
    }
}

private struct BoardItemRow: View {
    let item: PlanItem
    let onChange: (PlanItem) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                Button(action: toggleComplete) {
                    Image(systemName: item.isComplete ? "checkmark.circle.fill" : "circle")
                        .font(.title2).foregroundColor(item.isComplete ? Theme.sage : Theme.secondaryInk)
                }
                .buttonStyle(PlainButtonStyle())
                .accessibilityLabel(item.isComplete ? "Mark incomplete" : "Mark complete")
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title).font(.headline).strikethrough(item.isComplete)
                    if !item.owner.isEmpty { Label(item.owner, systemImage: "person").font(.caption).foregroundColor(Theme.secondaryInk) }
                }
                Spacer()
                Text(item.category.title.uppercased()).font(.caption2).fontWeight(.bold).foregroundColor(Theme.accent)
            }
            if let date = item.dueDate { Label(Self.dateFormatter.string(from: date), systemImage: "clock").font(.subheadline) }
            if item.category == .questions {
                Button(item.providerContacted ? "Provider contacted" : "Mark provider contacted", action: toggleProviderContacted)
                    .font(.subheadline)
            }
        }.padding(.vertical, 6)
    }

    private func toggleComplete() {
        var updated = item; updated.isComplete.toggle(); onChange(updated)
    }
    private func toggleProviderContacted() {
        var updated = item; updated.providerContacted.toggle(); onChange(updated)
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()
}

private struct BoardLockedView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.seal").font(.system(size: 44)).foregroundColor(Theme.warning)
            Text("Review before the board opens").font(.system(.title2, design: .serif)).fontWeight(.bold)
            Text("Confirm each usable instruction, keep conflicts in Questions, and complete the who–what–when teach-back on the Review tab.")
                .multilineTextAlignment(.center).foregroundColor(Theme.secondaryInk)
        }.padding(32).frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct EmptyLane: View {
    let lane: BoardLane
    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: lane == .questions ? "questionmark.bubble" : "sun.max").font(.system(size: 40)).foregroundColor(Theme.sage)
            Text("Nothing in \(lane.title.lowercased())").font(.headline)
            Text(lane == .questions ? "Unresolved packet lines stay here until you contact the care team." : "Confirmed tasks will appear here when their timing matches this lane.")
                .multilineTextAlignment(.center).foregroundColor(Theme.secondaryInk)
        }.padding(32).frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
