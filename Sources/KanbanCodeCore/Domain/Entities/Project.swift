import Foundation

/// A configured project (repository) that Kanban tracks.
public struct Project: Identifiable, Codable, Sendable, Equatable {
    public var id: String { path }
    public let path: String // Project directory (where Claude runs)
    public var name: String // Display name
    public var repoRoot: String? // Git repo root if different from path
    public var visible: Bool
    public var githubFilter: String? // Per-project gh filter, nil = inherit global default
    public var promptTemplate: String? // Per-project template, nil = inherit global
    public var githubIssuePromptTemplate: String? // Per-project issue template, nil = inherit global
    public var color: CardColor? // Default tint of cards inside this project, nil = account default
    public var badge: String? // Short label shown for sessions inside this project ("H"), nil = account name
    public var defaultAssistant: CodingAssistant? // Per-project default LLM/CLI assistant, nil = global default

    public init(
        path: String,
        name: String? = nil,
        repoRoot: String? = nil,
        visible: Bool = true,
        githubFilter: String? = nil,
        promptTemplate: String? = nil,
        githubIssuePromptTemplate: String? = nil,
        color: CardColor? = nil,
        badge: String? = nil,
        defaultAssistant: CodingAssistant? = nil
    ) {
        self.path = path
        self.name = name ?? (path as NSString).lastPathComponent
        self.repoRoot = repoRoot
        self.visible = visible
        self.githubFilter = githubFilter
        self.promptTemplate = promptTemplate
        self.githubIssuePromptTemplate = githubIssuePromptTemplate
        self.color = color
        self.badge = badge
        self.defaultAssistant = defaultAssistant
    }

    private enum CodingKeys: String, CodingKey {
        case path, name, repoRoot, visible, githubFilter, promptTemplate, githubIssuePromptTemplate, color, badge, defaultAssistant
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        path = try c.decode(String.self, forKey: .path)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? (path as NSString).lastPathComponent
        repoRoot = try c.decodeIfPresent(String.self, forKey: .repoRoot)
        visible = try c.decodeIfPresent(Bool.self, forKey: .visible) ?? true
        githubFilter = try c.decodeIfPresent(String.self, forKey: .githubFilter)
        promptTemplate = try c.decodeIfPresent(String.self, forKey: .promptTemplate)
        githubIssuePromptTemplate = try c.decodeIfPresent(String.self, forKey: .githubIssuePromptTemplate)
        // An unknown color reads as none rather than dropping the project.
        color = (try? c.decodeIfPresent(CardColor.self, forKey: .color)) ?? nil
        badge = try c.decodeIfPresent(String.self, forKey: .badge)
        // An unknown assistant reads as none rather than dropping the project.
        if let raw = try? c.decodeIfPresent(String.self, forKey: .defaultAssistant) {
            defaultAssistant = CodingAssistant(rawValue: raw)
        } else {
            defaultAssistant = nil
        }
    }

    /// The effective git repository root (repoRoot if set, otherwise path).
    public var effectiveRepoRoot: String {
        repoRoot ?? path
    }
}
