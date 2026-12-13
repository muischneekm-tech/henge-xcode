import SwiftUI

/// Source projects: list source files and folders the user dropped in Documents.
struct HomeView: View {
    @ObservedObject private var projects = Projects.shared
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
