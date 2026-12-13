import Foundation

/// The JIT lifecycle. On iOS 27 (TXM) an app can only get executable memory from
/// an attached debugger (StikDebug or Henge's built-in StikJIT helper). We
/// prewarm one dual-mapped region at launch and hold it until the engine asks.
final class JITBootstrap {
    static let shared = JITBootstrap()

    /// The engine has a usable JIT region (dual-mapped or MAP_JIT).
    @objc dynamic var isLive = false
    /// We called henge_ios_jit_prewarm and it succeeded.
    @objc dynamic var prewarmed = false
    /// StikDebug is attached and can answer traps.
    @objc dynamic var debuggedFlag = false
    /// The device can execute memory it wrote itself (MAP_JIT route).
    @objc dynamic var canGrantOwnJIT = false
    /// The UI should show the JIT setup flow.
    var showSetup = false

    private init() {}

    /// Install SIGTRAP/SIGBUS guards so an unanswered brk degrades instead of
    /// killing the process. Call once, early.
    func installTrapGuard() {
        henge_ios_jit_install_trap_handler()
    }

    /// Check whether this device can run JIT without a debugger (MAP_JIT route).
    func checkJITCapability() {
        canGrantOwnJIT = henge_ios_jit_mapjit_works()
        if canGrantOwnJIT {
            HengeLog.log("jit", "MAP_JIT works: JIT available without debugger")
        } else {
            HengeLog.log("jit", "MAP_JIT unavailable: needs StikDebug / StikJIT on iOS 27+")
        }
    }

    /// Claim the JIT region up front (size in bytes; the engine asks for the
    /// same). Returns true on success.
    func prewarm() {
        guard !prewarmed else { return }
        let bytes: size_t = 768 * 1024 * 1024 // 768 MB, matches the engine default
        let ok = henge_ios_jit_prewarm(bytes)
        prewarmed = ok
        isLive = ok || henge_ios_jit_is_available()
        if ok { HengeLog.log("jit", "prewarmed \(bytes / 1024 / 1024) MB executable region") }
        else  { HengeLog.log("jit", "prewarm failed; JIT unavailable until debugger attaches") }
    }

    /// Called when StikDebug/StikJIT attaches (iOS 27 TXM). Retries prewarm
    /// now that a trap servicer is available.
    func debuggerAttached() {
        debuggedFlag = true
        henge_ios_jit_notify_debugger_attached()
        isLive = henge_ios_jit_is_available()
        prewarmed = isLive
        if isLive { HengeLog.log("jit", "debugger attached; JIT is now live") }
    }

    func suspendIfNeeded() { /* placeholder */ }
    func resumeIfNeeded() { /* placeholder */ }
}
