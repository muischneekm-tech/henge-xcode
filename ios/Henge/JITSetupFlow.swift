import SwiftUI

/// Explains how to get JIT (executable memory) on this device.
struct JITSetupFlow: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("JIT (executable memory)") {
                    Text("On iOS 27 (TXM), an app can only run translated code if a debugger grants it executable memory.")
                }
                Section("Options") {
                    Text("StikDebug (a jailbreak / on-device pairing debugger)")
                    Text("Henge's built-in StikJIT helper (iOS 26+)")
                    Text("TrollStore / jailbreak (iOS 17–25)")
                }
                Button("Done") { dismiss() }
            }
            .navigationTitle("JIT Setup")
        }
    }
}
