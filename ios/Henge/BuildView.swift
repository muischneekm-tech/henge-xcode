import SwiftUI

/// Build view: compile source through the TL-emulated clang/swiftc and stream output.
struct BuildView: View {
    let project: Project
    @State private var output = ""
    @State private var isBuilding = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollViewReader { proxy in
                    ScrollView {
                        Text(output)
                            .font(.system(.body, design: .monospaced))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding()
                            .id("output")
                    }
                }
                HStack {
                    Button("Build") {
                        isBuilding = true
                        output = "building \(project.name) via TL JIT...\n"
                        DispatchQueue.global().async {
                            let result = buildProject(project)
                            DispatchQueue.main.async {
                                output += result
                                output += "\nbuild finished (exit \(result.contains("error") ? "fail" : "ok")).\n"
                                isBuilding = false
                                proxy.scrollTo("output", anchor: .bottom)
                            }
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(isBuilding)
                    if isBuilding {
                        Button("Cancel") { }
                            .disabled(true)
                    }
                }
                .padding()
            }
            .navigationTitle("Build: \(project.name)")
        }
    }

    /// Compile the project through the TL-emulated toolchain.
    private func buildProject(_ project: Project) -> String {
        var result = ""

        // The host/xcode-tl.c entry point loads a Mach-O and runs it.
        // For source files, we first need to compile them to Mach-O via
        // the TL-emulated clang, then run the result.
        //
        // For now: invoke xcode-tl with "clang" and the source file(s).
        var args = ["clang"]
        switch project.kind {
        case .singleFile:
            args.append(project.url.path)
            args.append("-o")
            args.append("\(project.url.deletingPathExtension().path)_out")
        case .folder:
            // Collect all source files in the folder
            let contents = (try? FileManager.default.contentsOfDirectory(at: project.url,
                includingPropertiesForKeys: nil)) ?? []
            for f in contents where ["c", "cpp", "m", "mm", "swift"].contains(f.pathExtension.lowercased()) {
                args.append(f.path)
            }
            args.append("-o")
            args.append("\(project.url.path)/build_out")
        }

        args.append("-arch")
        args.append("arm64")
        args.append("-mmacosx-version-min=15.0")

        // Call into the TL: load clang Mach-O and run main with args
        // This goes through host/xcode-tl.c which uses tl_load + tl_run_main
        result += "invoking: \(args.joined(separator: " "))\n"

        // For now this is a stub — the actual TL clang invocation
        // is wired through host/xcode-tl.c's tl_load + tl_run_main
        result += "\n[stub] TL clang invocation not yet connected to host/xcode-tl.c\n"
        result += "Wire tl_load(\"clang\") + tl_run_main() to actually compile.\n"

        return result
    }
}
