import SwiftUI

struct SettingsView: View {
    @ObservedObject private var jit = JITCoordinator.shared

    var body: some View {
        Form {
            Section("JIT") {
                HStack { Text("Live"); Spacer(); Text(jit.isLive ? "yes" : "no").foregroundColor(jit.isLive ? .green : .red) }
                HStack { Text("Prewarmed"); Spacer(); Text(jit.prewarmed ? "yes" : "no") }
                Button("Prewarm JIT") { JITBootstrap.shared.prewarm() }
                    .disabled(jit.prewarmed)
            }
            Section("About") {
                Text("Henge-Xcode — build apps with Xcode on iOS, emulating only the macOS build tools you need.")
                    .font(.footnote).foregroundColor(.secondary)
            }
        }
        .navigationTitle("Settings")
    }
}
