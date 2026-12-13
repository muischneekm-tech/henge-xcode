import Foundation

/// An Xcode project: its path and name.
final class Project: ObservableObject, Identifiable, Equatable {
    let id = UUID()
    let name: String
    let path: URL
    @Published var state = "idle" // idle, building, built, failed

    init(name: String, path: URL) {
        self.name = name
        self.path = path
    }

    static func == (lhs: Project, rhs: Project) -> Bool { lhs.id == rhs.id }
}
