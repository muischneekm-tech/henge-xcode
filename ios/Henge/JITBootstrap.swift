import Foundation

/// JIT lifecycle: claims a dual-mapped executable region at launch.
final class JITBootstrap {
    static let shared = JITBootstrap()

    @objc dynamic var isLive = false
    @objc dynamic var prewarmed = false
    @objc dynamic var debuggedFlag = false
    @objc dynamic var canGrantOwnJIT = false

    private init() {}

    func installTrapGuard() {
        henge_ios_jit_install_trap_handler()
    }

    func prewarm() {
        guard !prewarmed else { return }
        let bytes: size_t = 768 * 1024 * 1024
        let ok = henge_ios_jit_prewarm(bytes)
        prewarmed = ok
        isLive = ok
        if ok { HengeLog.log("jit", "prewarmed \(bytes / 1024 / 1024) MB executable region") }
        else  { HengeLog.log("jit", "prewarm failed") }
    }
}
