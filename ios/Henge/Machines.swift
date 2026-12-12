import Foundation

/// Manages the set of virtual Macs: boot, stop, and collect imported disk images.
final class Machines: ObservableObject {
    static let shared = Machines()
    @Published var macs: [VirtualMac] = []

    private init() {}

    /// Import any disk images the user placed in Documents (called at launch and
    /// on reappearing).
    func collectImports() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let files = (try? FileManager.default.contentsOfDirectory(at: docs,
            includingPropertiesForKeys: nil)) ?? []
        for url in files where url.pathExtension.lowercased() == "dmg" ||
                                    url.pathExtension.lowercased() == "iso" {
            if !macs.contains(where: { $0.diskURL == url }) {
                macs.append(VirtualMac(name: url.lastPathComponent, diskURL: url))
            }
        }
    }

    func boot(_ mac: VirtualMac) {
        guard let running = macs.first(where: { $0 === running }) else { return }
        // Boot is triggered from the session view instead.
    }

    private(set) var running: VirtualMac?
}
