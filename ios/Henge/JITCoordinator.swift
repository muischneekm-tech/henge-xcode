import Foundation
import SwiftUI

final class JITCoordinator: ObservableObject {
    static let shared = JITCoordinator()
    @Published var isLive = false
    @Published var prewarmed = false

    private init() {
        NotificationCenter.default.addObserver(
            self, selector: #selector(jitChanged), name: .jitStateChanged, object: nil)
    }

    @objc private func jitChanged() {
        let b = JITBootstrap.shared
        isLive = b.isLive
        prewarmed = b.prewarmed
    }
}

extension Notification.Name {
    static let jitStateChanged = Notification.Name("jitStateChanged")
}
