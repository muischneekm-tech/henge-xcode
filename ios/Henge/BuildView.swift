import SwiftUI

/// Build view: run xcodebuild inside the TL-emulated macOS and stream output.
struct BuildView: View {
    let project: Project
    @State private var output = ""
    @State private var isBuilding = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                TextEditor(text: $output)
                    .font(.system(.body, design: .monospaced))
                    .padding(8)
                    .frame(maxHeight: .infinity)
                HStack {
                    Button("Build") {
                        isBuilding = true
                        output = "building \(project.name)...\n"
                        DispatchQueue.global().asyncAfter(deadline: .now() + 0.5) {
                            output += "\n[stub] xcodebuild via TL is being wired up.\n"
                            output += "This will load clang/swiftc through the JIT translation layer.\n"
                            isBuilding = false
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(isBuilding)
                    Button("Cancel") { }
                    .disabled(true)
                }
                .padding()
            }
            .navigationTitle("Build: \(project.name)")
        }
    }
}
