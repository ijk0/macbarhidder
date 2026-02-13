import SwiftUI

final class PermissionOnboardingViewModel: ObservableObject {
    private let openSettings: () -> Void

    init(openSettings: @escaping () -> Void) {
        self.openSettings = openSettings
    }

    func didTapGrantAccess() {
        openSettings()
    }
}

struct PermissionOnboardingView: View {
    @ObservedObject var viewModel: PermissionOnboardingViewModel

    var body: some View {
        VStack(spacing: 12) {
            Text("Accessibility Access Required")
                .font(.headline)
            Button("Grant Access") {
                viewModel.didTapGrantAccess()
            }
        }
        .padding()
    }
}
