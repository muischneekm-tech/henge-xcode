import Foundation

/// Manages discovered Xcode projects.
final class Projects: ObservableObject {
    static let shared = Projects()
    @Published var items: [Project] = []

    private init() {}

    func collectProjects() {
        // Scan Documents for .xcodeproj folders
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let files = (try? FileManager.default.contentsOfDirectory(at: docs,
            includingPropertiesForKeys: nil)) ?? []
        for url in files where url.pathExtension == "xcodeproj" {
            if !items.contains(where: { $0.path == url }) {
                items.append(Project(name: url.deletingPathExtension().lastPathComponent, path: url))
            }
        }
    }
}
