import SwiftUI

/// The Build tab: run xcodebuild inside the booted macOS and stream output.
struct BuildView: View {
    @State private var command = "xcodebuild -project MyApp.xcodeproj -scheme MyApp -configuration Debug"
    @State private var output = ""
    @State private var isRunning = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                TextEditor(text: $command)
                    .font(.system(.body, design: .monospaced))
                    .padding(8)
                    .frame(maxHeight: 80)
                Button {
                    isRunning = true
                    output = "running: \(command)\n"
                    // The real implementation sends this to the guest's xcodebuild
                    // via henge_tl.c / a host pipe and streams output back.
                    DispatchQueue.global().asyncAfter(deadline: .now() + 1) {
                        output += "\n[stub] xcodebuild inside macOS is not yet wired.\n"
                        output += "Fill in BuildView to send the command into the guest and stream its output.\n"
                        isRunning = false
                    }
                } label: {
                    Text("Run in macOS").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(isRunning)
                ScrollView {
                    Text(output).font(.system(.body, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                }
            }
            .navigationTitle("Xcode Build")
        }
    }
}
