import Foundation

/// A light tint a card is drawn with. A card's own color wins over the
/// color of the deepest configured project holding it, which wins over the
/// default color of the Claude account claiming its project.
public enum CardColor: String, Codable, Sendable, CaseIterable, Identifiable {
    case red, orange, yellow, green, teal, blue, purple, pink, gray

    public var id: String { rawValue }

    public var displayName: String { rawValue.prefix(1).uppercased() + rawValue.dropFirst() }

    /// The color a card is drawn with: its own, else its project's, else
    /// its account's default.
    public static func effective(for link: Link, layout: ClaudeConfigLayout, projects: [Project] = []) -> CardColor? {
        if let own = link.color { return own }
        guard let path = link.worktreeLink?.path ?? link.projectPath else { return nil }
        if let projectColor = projectColor(forPath: path, projects: projects) { return projectColor }
        return layout.account(forPath: path)?.color
    }

    /// The color of the deepest colored project whose folder holds `path`.
    public static func projectColor(forPath path: String, projects: [Project]) -> CardColor? {
        deepestProject(holding: path, in: projects) { $0.color != nil }?.color
    }

    /// The deepest project whose folder holds `path` among those `matching`.
    static func deepestProject(holding path: String, in projects: [Project], matching: (Project) -> Bool) -> Project? {
        let target = (path as NSString).standardizingPath
        return projects
            .compactMap { project -> (depth: Int, project: Project)? in
                guard matching(project) else { return nil }
                let folder = ((project.path as NSString).expandingTildeInPath as NSString).standardizingPath
                guard folder == "/" || target == folder || target.hasPrefix(folder + "/") else { return nil }
                return (folder.count, project)
            }
            .max { $0.depth < $1.depth }?
            .project
    }
}

/// The short label a session is tagged with ("VW", "H"): the badge of the
/// deepest project holding it that has one, else the name of the Claude
/// account claiming its folder.
public struct OwnerBadge: Equatable, Sendable {
    public let name: String
    public let color: CardColor?

    public init(name: String, color: CardColor?) {
        self.name = name
        self.color = color
    }

    public static func badge(forPath path: String, layout: ClaudeConfigLayout, projects: [Project]) -> OwnerBadge? {
        let hasBadge: (Project) -> Bool = { !($0.badge ?? "").trimmingCharacters(in: .whitespaces).isEmpty }
        if let project = CardColor.deepestProject(holding: path, in: projects, matching: hasBadge),
           let name = project.badge?.trimmingCharacters(in: .whitespaces) {
            return OwnerBadge(name: name, color: project.color ?? CardColor.projectColor(forPath: path, projects: projects)
                ?? layout.account(forPath: path)?.color)
        }
        guard let account = layout.account(forPath: path) else { return nil }
        return OwnerBadge(name: account.name, color: CardColor.projectColor(forPath: path, projects: projects) ?? account.color)
    }
}
