import Foundation

/// A source-code project: a folder or single source file the user dropped in.
final class Project: ObservableObject, Identifiable, Equatable {
    let id = UUID()
    let name: String
    let url: URL
    var kind: ProjectKind
    @Published var state = "idle" // idle, building, built, failed

    enum ProjectKind {
        case singleFile   // one .c/.m/.cpp/.swift file
        case folder       // folder with sources
    }

    init(name: String, url: URL, kind: ProjectKind) {
        self.name = name
        self.url = url
        self.kind = kind
    }

    static func == (lhs: Project, rhs: Project) -> Bool { lhs.id == rhs.id }
}
