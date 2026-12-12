import Foundation

/// A small log that also writes to Documents/henge.log so the engine's stderr
/// (translated guest code, JIT events) survives a crash.
final class HengeLog {
    static let shared = HengeLog()
    private let file: FileHandle?
    private let queue = DispatchQueue(label: "henge.log")

    private init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let url = docs.appendingPathComponent("henge.log")
        if FileManager.default.createFile(atPath: url.path, contents: nil, attributes: nil) {
            self.file = try? FileHandle(forWritingTo: url)
            self.file?.seekToEndOfFile()
        } else {
            self.file = nil
        }
        // Also mirror the C side's stderr.
        setvbuf(stderr, nil, _IONBF, 0)
    }

    static func start() { _ = shared }

    static func log(_ tag: String, _ message: String) {
        let line = "[\(tag)] \(message)\n"
        print(line, terminator: "")
        shared.queue.async {
            shared.file?.write(line.data(using: .utf8)!)
        }
    }

    static func logFootprint(_ tag: String) {
        log(tag, "footprint: \(ProcessInfo.processInfo.physicalMemory / 1024 / 1024) MB physical")
    }
}
