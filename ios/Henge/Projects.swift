import Foundation

/// Manages discovered source-code projects.
final class Projects: ObservableObject {
    static let shared = Projects()
    @Published var items: [Project] = []

    private init() {}

    /// Scan Documents for source files and source folders.
    func collectProjects() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let files = (try? FileManager.default.contentsOfDirectory(at: docs,
            includingPropertiesForKeys: nil)) ?? []

        for url in files {
            let ext = url.pathExtension.lowercased()
            // Single source files
            if ["c", "cpp", "m", "mm", "swift"].contains(ext) {
                if !items.contains(where: { $0.url == url }) {
                    items.append(Project(name: url.lastPathComponent, url: url, kind: .singleFile))
                }
            }
            // Folders that might contain sources
            else if url.hasDirectoryPath {
                let contents = (try? FileManager.default.contentsOfDirectory(at: url,
                    includingPropertiesForKeys: nil)) ?? []
                let hasSource = contents.contains { ["c", "cpp", "m", "mm", "swift"].contains($0.pathExtension.lowercased()) }
                if hasSource && !items.contains(where: { $0.url == url }) {
                    items.append(Project(name: url.lastPathComponent, url: url, kind: .folder))
                }
            }
        }
    }

    /// Import files picked via the document picker into Documents, then add
    /// them as projects.
    func importFiles(_ urls: [URL]) {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        for url in urls {
            let dest = docs.appendingPathComponent(url.lastPathComponent)
            try? FileManager.default.removeItem(at: dest)
            try? FileManager.default.copyItem(at: url, to: dest)

            let ext = url.pathExtension.lowercased()
            if ["c", "cpp", "m", "mm", "swift"].contains(ext) {
                if !items.contains(where: { $0.url == dest }) {
                    items.append(Project(name: url.lastPathComponent, url: dest, kind: .singleFile))
                }
            } else if url.hasDirectoryPath {
                let contents = (try? FileManager.default.contentsOfDirectory(at: url,
                    includingPropertiesForKeys: nil)) ?? []
                let hasSource = contents.contains { ["c", "cpp", "m", "mm", "swift"].contains($0.pathExtension.lowercased()) }
                if hasSource && !items.contains(where: { $0.url == dest }) {
                    items.append(Project(name: url.lastPathComponent, url: dest, kind: .folder))
                }
            }
        }
    }
}
