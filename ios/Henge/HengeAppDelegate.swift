import UIKit

class HengeAppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        // Keep the JIT region alive across backgrounding: StikDebug only grants
        // executable memory once, at launch.
        return true
    }

    func applicationWillResignActive(_ application: UIApplication) {
        JITBootstrap.shared.suspendIfNeeded()
    }

    func applicationDidBecomeActive(_ application: UIApplication) {
        JITBootstrap.shared.resumeIfNeeded()
    }
}
