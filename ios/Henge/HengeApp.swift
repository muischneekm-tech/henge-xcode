import SwiftUI

@main
struct HengeXcodeApp: App {
    @UIApplicationDelegateAdaptor(HengeAppDelegate.self) private var appDelegate

    init() {
        HengeLog.start()
        HengeLog.log("app", "Henge-Xcode: build apps with Xcode on iOS")
        JITBootstrap.shared.installTrapGuard()
        Projects.shared.collectProjects()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    @ObservedObject private var projects = Projects.shared
    @ObservedObject private var jit = JITCoordinator.shared
    @State private var selected: Project?
    @State private var showingBuild = false

    var body: some View {
        NavigationStack {
            List {
                Section("Projects") {
                    if projects.items.isEmpty {
                        Text("No Xcode projects found. Add one below.")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(projects.items) { project in
                            Button {
                                selected = project
                                showingBuild = true
                            } label: {
                                HStack {
                                    Image(systemName: "xcode.icon")
                                    Text(project.name)
                                    Spacer()
                                    Text(project.path.lastPathComponent)
                                        .foregroundColor(.secondary)
                                        .font(.caption)
                                }
                            }
                        }
                    }
                }
                Section("Add Project") {
                    Button("Select Xcode Project (.xcodeproj)") {
                        // Document picker would go here
                    }
                    .disabled(true) // document picker needs entitlements
                }
                Section("JIT") {
                    HStack { Text("Live"); Spacer(); Text(jit.isLive ? "yes" : "no").foregroundColor(jit.isLive ? .green : .red) }
                    HStack { Text("Prewarmed"); Spacer(); Text(jit.prewarmed ? "yes" : "no") }
                    Button("Prewarm JIT") { JITBootstrap.shared.prewarm() }
                        .disabled(jit.prewarmed)
                }
            }
            .navigationTitle("Henge-Xcode")
            .sheet(isPresented: $showingBuild) {
                if let selected = selected {
                    BuildView(project: selected)
                }
            }
        }
    }
}
