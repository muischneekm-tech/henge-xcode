import SwiftUI

/// The Macs tab: list available disk images and boot one.
struct HomeView: View {
    @Binding var running: VirtualMac?
    @Binding var tab: RootView.Tab
    @ObservedObject private var machines = Machines.shared

    var body: some View {
        NavigationStack {
            List {
                Section("Disk images") {
                    if machines.macs.isEmpty {
                        Text("No disk images found. Drop a .dmg or .iso into the app's Documents folder (via Files).")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(machines.macs) { mac in
                            Button {
                                if running == nil {
                                    running = mac
                                    Task {
                                        _ = await mac.boot()
                                    }
                                } else {
                                    tab = .macs
                                }
                            } label: {
                                HStack {
                                    Image(systemName: "externaldrive.fill")
                                    Text(mac.name)
                                    Spacer()
                                    Text(mac.state).foregroundColor(.secondary).font(.caption)
                                }
                            }
                            .disabled(running != nil)
                        }
                    }
                }
                Section("Build with Xcode") {
                    Text("Boot a Mac, then open the Build tab to run xcodebuild inside it.")
                        .foregroundColor(.secondary)
                        .font(.footnote)
                }
            }
            .navigationTitle("Macs")
            .toolbar {
                ToolbarItem(placement: .bottomBar) {
                    Button { tab = .build } label: { Label("Open Xcode build", systemImage: "hammer") }
                }
            }
        }
    }
}
