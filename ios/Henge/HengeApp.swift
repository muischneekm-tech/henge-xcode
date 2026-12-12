import SwiftUI

@main
struct HengeXcodeApp: App {
    @UIApplicationDelegateAdaptor(HengeAppDelegate.self) private var appDelegate

    init() {
        HengeLog.start()
        HengeLog.log("app", "Henge-Xcode: macOS emulator for building apps with Xcode")
        JITBootstrap.shared.installTrapGuard()
        Machines.shared.collectImports()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

struct RootView: View {
    @ObservedObject private var machines = Machines.shared
    @ObservedObject private var jit = JITCoordinator.shared
    @State private var running: VirtualMac?
    @State private var tab = Tab.macs

    var body: some View {
        ZStack {
            TabView(selection: $tab) {
                HomeView(running: $running, tab: $tab)
                    .tabItem { Label("Macs", systemImage: "macwindow") }
                    .tag(Tab.macs)
                BuildView()
                    .tabItem { Label("Build", systemImage: "hammer") }
                    .tag(Tab.build)
                SettingsView()
                    .tabItem { Label("Settings", systemImage: "gear") }
                    .tag(Tab.settings)
            }
            if let running {
                SessionView(mac: running) { self.running = nil }
                    .environment(\.colorScheme, .dark)
                    .transition(.opacity)
            }
            .sheet(isPresented: $jit.showSetup) { JITSetupFlow() }
            .task {
                for _ in 0..<100 {
                    guard !Task.isCancelled else { return }
                    if JITBootstrap.shared.prewarmed || JITBootstrap.shared.isLive {
                        jit.objectWillChange.send()
                        return
                    }
                    if JITBootstrap.shared.debuggedFlag || JITBootstrap.shared.canGrantOwnJIT {
                        JITBootstrap.shared.prewarm()
                        jit.objectWillChange.send()
                        return
                    }
                    do { try await Task.sleep(nanoseconds: 100_000_000) }
                    catch { return }
                }
            }
        }
    }
}

enum Tab: Hashable { case macs, build, settings }
