import SwiftUI
import ServiceManagement

struct SettingsView: View {
    @State private var autoCollapseDelay: Double
    @State private var launchAtLogin: Bool
    private let ruleStore: RuleStore

    init(ruleStore: RuleStore) {
        self.ruleStore = ruleStore
        _autoCollapseDelay = State(initialValue: ruleStore.autoCollapseDelay)
        _launchAtLogin = State(initialValue: SMAppService.mainApp.status == .enabled)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("MacBarHidder Settings")
                .font(.headline)

            Text("Hold \u{2318} and drag menu bar icons to arrange them.\nIcons to the left of | will be hidden.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Divider()

            HStack {
                Text("Auto-collapse delay:")
                Slider(value: $autoCollapseDelay, in: 1...10, step: 1) {
                    Text("")
                }
                .frame(width: 150)
                Text("\(Int(autoCollapseDelay))s")
                    .monospacedDigit()
                    .frame(width: 30)
            }
            .onChange(of: autoCollapseDelay) { val in
                ruleStore.autoCollapseDelay = val
            }

            Toggle("Launch at login", isOn: $launchAtLogin)
                .onChange(of: launchAtLogin) { enabled in
                    try? enabled ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
                }

            Divider()

            Button("Quit MacBarHidder") {
                NSApplication.shared.terminate(nil)
            }
        }
        .padding(20)
        .frame(width: 300)
    }
}
