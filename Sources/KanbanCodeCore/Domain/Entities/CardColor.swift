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
        let target = (path as NSString).standardizingPath
        return projects
            .compactMap { project -> (depth: Int, color: CardColor)? in
                guard let color = project.color else { return nil }
                let folder = ((project.path as NSString).expandingTildeInPath as NSString).standardizingPath
                guard folder == "/" || target == folder || target.hasPrefix(folder + "/") else { return nil }
                return (folder.count, color)
            }
            .max { $0.depth < $1.depth }?
            .color
    }
}
