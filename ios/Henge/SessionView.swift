import SwiftUI

/// The active Mac session: a dark overlay while macOS runs.
struct SessionView: View {
    @ObservedObject var mac: VirtualMac
    var onStop: () -> Void

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack {
                Text("macOS is running").font(.headline).foregroundColor(.white)
                Text(mac.name).foregroundColor(.secondary)
                Button("Stop Mac") {
                    mac.stop()
                    onStop()
                }
                .buttonStyle(.borderedProminent)
                .padding(.top)
            }
        }
        .ignoresSafeArea()
    }
}
