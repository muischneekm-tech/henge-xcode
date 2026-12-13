import Foundation
import SwiftUI

/// Observes JIT state so the UI can show setup / ready / unavailable.
final class JITCoordinator: ObservableObject {
    static let shared = JITCoordinator()
    @Published var showSetup = false
    @Published var isLive = false
    @Published var prewarmed = false
    @Published var canGrantOwnJIT = false
    @Published var debuggedFlag = false

    private init() {
        // Check JIT capability once at launch.
        JITBootstrap.shared.checkJITCapability()
        canGrantOwnJIT = JITBootstrap.shared.canGrantOwnJIT
        debuggedFlag = JITBootstrap.shared.debuggedFlag
        isLive = JITBootstrap.shared.isLive
        prewarmed = JITBootstrap.shared.prewarmed
        showSetup = !isLive

        NotificationCenter.default.addObserver(
            self, selector: #selector(jitChanged), name: .jitStateChanged, object: nil)
    }

    @objc private func jitChanged() {
        let b = JITBootstrap.shared
        isLive = b.isLive
        prewarmed = b.prewarmed
        canGrantOwnJIT = b.canGrantOwnJIT
        debuggedFlag = b.debuggedFlag
        showSetup = !isLive
    }
}

extension Notification.Name {
    static let jitStateChanged = Notification.Name("jitStateChanged")
}
