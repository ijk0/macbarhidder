import SwiftUI

final class HiddenBarViewModel: ObservableObject {
    private let ruleStore: HiddenRuleStore

    init(ruleStore: HiddenRuleStore) {
        self.ruleStore = ruleStore
    }

    func move(from source: IndexSet, to destination: Int) {
        var ordered = ruleStore.hiddenOrder()
        ordered.move(fromOffsets: source, toOffset: destination)
        ruleStore.setOrder(ordered)
    }
}

struct HiddenBarView: View {
    @ObservedObject var viewModel: HiddenBarViewModel

    var body: some View {
        Text("Hidden Bar")
            .padding()
    }
}
