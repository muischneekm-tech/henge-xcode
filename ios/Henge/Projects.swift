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
}
