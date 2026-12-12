import Foundation

/// Reads the app's entitlements (increased memory, extended addressing).
final class Entitlements {
    static let shared = Entitlements()
    let increasedMemory: Bool
    let extendedAddressing: Bool
    let memoryLimitAtLaunch: UInt64

    private init() {
        let dict = Bundle.main.object(forInfoDictionaryKey: "Entitlements") as? [String: Any] ?? [:]
        increasedMemory = dict["com.apple.developer.kernel.increased-memory-limit"] as? Bool == true
        extendedAddressing = dict["com.apple.developer.kernel.extended-virtual-addressing"] as? Bool == true
        memoryLimitAtLaunch = (dict["com.apple.developer.kernel.memory-limit"] as? NSNumber)?.uint64Value ?? 0
        HengeLog.log("entitlements", "increased=\(increasedMemory) extended=\(extendedAddressing) limit=\(memoryLimitAtLaunch >> 20) MB")
    }
}
