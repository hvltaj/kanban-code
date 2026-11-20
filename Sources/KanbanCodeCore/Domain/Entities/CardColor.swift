import Foundation

/// A light tint a card is drawn with. A card's own color wins over the
/// default color of the Claude account claiming its project.
public enum CardColor: String, Codable, Sendable, CaseIterable, Identifiable {
    case red, orange, yellow, green, teal, blue, purple, pink, gray

    public var id: String { rawValue }

    public var displayName: String { rawValue.prefix(1).uppercased() + rawValue.dropFirst() }

    /// The color a card is drawn with: its own, else its account's default.
    public static func effective(for link: Link, layout: ClaudeConfigLayout) -> CardColor? {
        if let own = link.color { return own }
        guard let path = link.worktreeLink?.path ?? link.projectPath else { return nil }
        return layout.account(forPath: path)?.color
    }
}
