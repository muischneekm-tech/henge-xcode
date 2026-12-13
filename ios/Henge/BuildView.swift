import SwiftUI

/// Build view: compile source through the TL-emulated clang/swiftc and stream output.
struct BuildView: View {
    let project: Project
    @State private var output = ""
    @State private var isBuilding = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    Text(output)
                        .font(.system(.body, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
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

        // Call into the TL: load clang Mach-O and run main with args
        // This goes through host/xcode-tl.c's henge_tl_run_tool()
        var args = ["clang"]
        switch project.kind {
        case .singleFile:
            args.append(project.url.path)
            args.append("-o")
            args.append("\(project.url.deletingPathExtension().path)_out")
        case .folder:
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

        var cArgs = args.map { strdup($0) }
        let argCount = Int32(cArgs.count)
        let count = cArgs.count
        let rc: Int32 = cArgs.withUnsafeMutableBufferPointer { buffer in
            guard let base = buffer.baseAddress else { return -1 }
            return base.withMemoryRebound(to: UnsafePointer<CChar>?.self, capacity: count) { ptr in
                henge_tl_run_tool("clang", argCount, ptr)
            }
        }
        defer { cArgs.forEach { free($0) } }

        result += "exit code: \(rc)\n"

        return result
    }
}
