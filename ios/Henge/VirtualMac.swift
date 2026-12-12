import Foundation

/// A virtual Mac: its identity, disk image, and running state.
final class VirtualMac: ObservableObject, Identifiable, Equatable {
    let id = UUID()
    let name: String
    let diskURL: URL
    @Published var state = "stopped" // stopped, starting, running, stopped

    init(name: String, diskURL: URL) {
        self.name = name
        self.diskURL = diskURL
    }

    static func == (lhs: VirtualMac, rhs: VirtualMac) -> Bool { lhs.id == rhs.id }

    /// Boot this Mac with the given settings.
    /// Fetches (or reuses the cached) AVPBooter ROM from Apple before starting the engine.
    /// Returns 0 on success.
    func boot(ramMB: UInt64 = 8192, cpus: Int = 4) async -> Int {
        state = "starting"

        // The ROM is Apple's; fetch it once and cache it in Application Support.
        let romURL: URL
        do {
            romURL = try await BootROM.file()
        } catch {
            HengeLog.log("vm", "boot ROM fetch failed: \(error.localizedDescription)")
            state = "stopped"
            return -1
        }

        var err = [CChar](repeating: 0, count: 256)
        let rc = henge_vm_boot(romURL.path, diskURL.path, nil, 0, 0, ramMB, Int32(cpus), &err, 256)
        if rc != 0 {
            let reason = String(cString: err)
            HengeLog.log("vm", "boot failed: \(reason)")
            state = "stopped"
        } else {
            state = "running"
        }
        return Int(rc)
    }

    func stop() {
        henge_vm_stop()
        state = "stopped"
    }
}
