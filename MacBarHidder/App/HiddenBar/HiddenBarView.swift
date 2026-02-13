import SwiftUI

final class HiddenBarViewModel: ObservableObject {
    @Published private(set) var visibleItems: [InventoryItem] = []
    @Published private(set) var hiddenItems: [InventoryItem] = []
    @Published private(set) var lastRefreshSummary = "Not refreshed yet"

    private let ruleStore: HiddenRuleStore
    private let inventoryService: InventorySnapshotting

    init(
        ruleStore: HiddenRuleStore,
        inventoryService: InventorySnapshotting = EmptyInventoryService()
    ) {
        self.ruleStore = ruleStore
        self.inventoryService = inventoryService
    }

    func refresh() {
        let snapshot = inventoryService.snapshot(includeUnmovable: true)
        let hiddenSet = Set(snapshot.filter { ruleStore.isHidden($0.id) }.map(\.id))
        let orderedHiddenIDs = ruleStore.hiddenOrder()
        var snapshotByID = Dictionary(uniqueKeysWithValues: snapshot.map { ($0.id, $0) })

        var orderedHidden: [InventoryItem] = []
        for id in orderedHiddenIDs where hiddenSet.contains(id) {
            guard let item = snapshotByID.removeValue(forKey: id) else {
                continue
            }
            orderedHidden.append(item)
        }

        let unorderedHidden = snapshotByID.values
            .filter { hiddenSet.contains($0.id) }
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }

        hiddenItems = orderedHidden + unorderedHidden
        visibleItems = snapshot
            .filter { !hiddenSet.contains($0.id) }
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        lastRefreshSummary = "Found \(snapshot.count) item(s)"
    }

    func hide(itemID: String) {
        ruleStore.setHidden(id: itemID, hidden: true)
        refresh()
    }

    func unhide(itemID: String) {
        ruleStore.setHidden(id: itemID, hidden: false)
        refresh()
    }

    func move(from source: IndexSet, to destination: Int) {
        if hiddenItems.isEmpty {
            var orderedIDs = ruleStore.hiddenOrder()
            orderedIDs.move(fromOffsets: source, toOffset: destination)
            ruleStore.setOrder(orderedIDs)
            return
        }

        hiddenItems.move(fromOffsets: source, toOffset: destination)
        ruleStore.setOrder(hiddenItems.map(\.id))
    }
}

struct HiddenBarView: View {
    @ObservedObject var viewModel: HiddenBarViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("MacBarHidder")
                    .font(.title2)
                    .fontWeight(.semibold)
                Spacer()
                Button("Refresh") {
                    viewModel.refresh()
                }
            }

            Text(viewModel.lastRefreshSummary)
                .font(.footnote)
                .foregroundStyle(.secondary)

            HStack(alignment: .top, spacing: 16) {
                itemColumn(
                    title: "Visible Items",
                    emptyText: "No discoverable items.",
                    items: viewModel.visibleItems,
                    buttonTitle: "Hide",
                    action: viewModel.hide
                )

                itemColumn(
                    title: "Hidden Items",
                    emptyText: "No hidden items.",
                    items: viewModel.hiddenItems,
                    buttonTitle: "Unhide",
                    action: viewModel.unhide
                )
            }

            Text("Hide/Unhide updates persisted rules. AX movement is still limited by current adapter support.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
            .padding()
            .frame(minWidth: 860, minHeight: 520)
            .onAppear {
                viewModel.refresh()
            }
    }

    @ViewBuilder
    private func itemColumn(
        title: String,
        emptyText: String,
        items: [InventoryItem],
        buttonTitle: String,
        action: @escaping (String) -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)

            if items.isEmpty {
                Text(emptyText)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 220, alignment: .center)
                    .background(Color.gray.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            } else {
                List(items, id: \.id) { item in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title)
                                .lineLimit(1)
                            if let bundleID = item.owningAppBundleID {
                                Text(bundleID)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                        Spacer()
                        Button(buttonTitle) {
                            action(item.id)
                        }
                        .buttonStyle(.bordered)
                    }
                    .padding(.vertical, 2)
                }
                .frame(minHeight: 220)
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }
}

private struct EmptyInventoryService: InventorySnapshotting {
    func snapshot(includeUnmovable: Bool) -> [InventoryItem] {
        []
    }
}
