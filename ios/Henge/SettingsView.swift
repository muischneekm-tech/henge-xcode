import SwiftUI

/// The Settings tab: RAM, CPU count, JIT status, and engine knobs.
struct SettingsView: View {
    @ObservedObject private var jit = JITCoordinator.shared
    @State private var ramMB = "8192"
    @State private var cpus = "4"

    var body: some View {
        Form {
            Section("Guest") {
                TextField("RAM (MB)", text: $ramMB).keyboardType(.numberPad)
                TextField("CPUs", text: $cpus).keyboardType(.numberPad)
            }
            Section("JIT") {
                HStack { Text("Live"); Spacer(); Text(jit.isLive ? "yes" : "no").foregroundColor(jit.isLive ? .green : .red) }
                HStack { Text("Prewarmed"); Spacer(); Text(jit.prewarmed ? "yes" : "no") }
                Button("Prewarm JIT region") { JITBootstrap.shared.prewarm() }
                .disabled(jit.prewarmed)
            }
            Section("About") {
                Text("Henge-Xcode — a minimal fork of Henge that runs only enough macOS to use Xcode and build apps.")
                    .font(.footnote).foregroundColor(.secondary)
            }
        }
        .navigationTitle("Settings")
    }
}
