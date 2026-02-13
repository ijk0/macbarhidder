import SwiftUI

struct HiddenBarView: View {
    @ObservedObject var toggleController: BarToggleController

    var body: some View {
        VStack(spacing: 16) {
            Text("MacBarHidder")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Use Cmd+drag to arrange your menu bar icons around the separator.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            GroupBox("Status") {
                HStack {
                    Circle()
                        .fill(toggleController.isCollapsed ? .orange : .green)
                        .frame(width: 8, height: 8)
                    Text(toggleController.isCollapsed ? "Collapsed" : "Expanded")
                    Spacer()
                    Button(toggleController.isCollapsed ? "Expand" : "Collapse") {
                        toggleController.toggle()
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.vertical, 4)
            }

            GroupBox("How to Use") {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Hold Cmd and drag menu bar icons to rearrange them.", systemImage: "arrow.left.arrow.right")
                    Label("Icons to the left of the ‹ separator are hidden when collapsed.", systemImage: "eye.slash")
                    Label("Click the ‹ chevron to toggle visibility.", systemImage: "chevron.left")
                    Label("The bar auto-collapses after 3 seconds.", systemImage: "timer")
                }
                .font(.callout)
                .padding(.vertical, 4)
            }

            Spacer()
        }
        .padding()
        .frame(width: 400, height: 300)
    }
}
