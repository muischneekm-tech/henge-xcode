import SwiftUI

/// Source projects: list source files and folders the user dropped in Documents.
struct HomeView: View {
    @ObservedObject private var projects = Projects.shared
    @ObservedObject private var jit = JITCoordinator.shared
    @State private var selected: Project?
    @State private var showingBuild = false

    var body: some View {
        NavigationStack {
            List {
                Section("Source projects") {
                    if projects.items.isEmpty {
                        Text("No source files found. Drop .c, .cpp, .m, .mm, or .swift files into the app's Documents folder (via Files).")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(projects.items) { project in
                            Button {
                                selected = project
                                showingBuild = true
                            } label: {
                                HStack {
                                    Image(systemName: project.kind == .singleFile ? "doc.fill" : "folder.fill")
                                        .foregroundColor(.blue)
                                    Text(project.name)
                                    Spacer()
                                    Text(project.state).foregroundColor(.secondary).font(.caption)
                                }
                            }
                        }
                    }
                }
                Section("JIT (executable memory)") {
                    HStack { Text("MAP_JIT works"); Spacer(); Text(jit.canGrantOwnJIT ? "yes" : "no").foregroundColor(jit.canGrantOwnJIT ? .green : .red) }
                    HStack { Text("JIT live"); Spacer(); Text(jit.isLive ? "yes" : "no").foregroundColor(jit.isLive ? .green : .red) }
                    HStack { Text("Debugger attached"); Spacer(); Text(jit.debuggedFlag ? "yes" : "no").foregroundColor(jit.debuggedFlag ? .green : .orange) }
                    if !jit.isLive {
                        Button("Prewarm JIT region") { JITBootstrap.shared.prewarm() }
                            .disabled(jit.prewarmed)
                        if !jit.canGrantOwnJIT {
                            Text("On iOS 27 (TXM): open StikDebug first, then tap Prewarm again.")
                                .foregroundColor(.orange)
                                .font(.caption)
                        }
                    }
                }
                Section("How it works") {
                    Text("Henge-Xcode loads your source through the Mach-O translation layer and compiles it with clang / swiftc through the JIT. No macOS VM, no disk image, no ROM.")
                        .foregroundColor(.secondary)
                        .font(.footnote)
                }
            }
            .navigationTitle("Source")
            .sheet(isPresented: $showingBuild) {
                if let selected = selected {
                    BuildView(project: selected)
                }
            }
        }
    }
}
