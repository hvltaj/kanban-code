import Foundation

/// Selectable CLI model option for an assistant (e.g. `agy models`).
public struct AssistantModelOption: Identifiable, Sendable, Equatable {
    public let id: String
    public let displayName: String

    public init(id: String, displayName: String) {
        self.id = id
        self.displayName = displayName
    }
}

/// Supported coding assistants that can be managed by Kanban Code.
public enum CodingAssistant: String, Codable, Sendable, CaseIterable {
    case claude
    case agy
    case gemini
    case codex

    /// Default CLI model for Gemini / Antigravity sessions (`agy`).
    public static let defaultGeminiModel = "gemini-helium-medium"

    /// Models returned by `agy models`.
    public static let agyModels: [AssistantModelOption] = [
        AssistantModelOption(id: "gemini-helium-low", displayName: "Gemini Helium (Low)"),
        AssistantModelOption(id: "gemini-helium-medium", displayName: "Gemini Helium (Medium)"),
        AssistantModelOption(id: "gemini-helium-high", displayName: "Gemini Helium (High)"),
        AssistantModelOption(id: "gemini-helium-xhigh", displayName: "Gemini Helium (XHigh)"),
        AssistantModelOption(id: "gemini-4-neon-low", displayName: "Gemini Neon (Low)"),
        AssistantModelOption(id: "gemini-4-neon-medium", displayName: "Gemini Neon (Medium)"),
        AssistantModelOption(id: "gemini-4-neon-high", displayName: "Gemini Neon (High)"),
        AssistantModelOption(id: "gemini-4-neon-xhigh", displayName: "Gemini Neon (XHigh)"),
        AssistantModelOption(id: "gemini-4-carbon-low", displayName: "Gemini Carbon (Low)"),
        AssistantModelOption(id: "gemini-4-carbon-medium", displayName: "Gemini Carbon (Medium)"),
        AssistantModelOption(id: "gemini-4-carbon-high", displayName: "Gemini Carbon (High)"),
        AssistantModelOption(id: "gemini-4-hydrogen-low", displayName: "Gemini Hydrogen (Low)"),
        AssistantModelOption(id: "gemini-4-hydrogen-medium", displayName: "Gemini Hydrogen (Medium)"),
        AssistantModelOption(id: "gemini-4-hydrogen-high", displayName: "Gemini Hydrogen (High)"),
        AssistantModelOption(id: "gemini-4-hydrogen-xhigh", displayName: "Gemini Hydrogen (XHigh)"),
        AssistantModelOption(id: "gemini-pro-orchestrator-neon", displayName: "Orchestrator (Neon)"),
        AssistantModelOption(id: "gemini-pro-orchestrator", displayName: "Orchestrator (Carbon)"),
        AssistantModelOption(id: "claude-opus-5-5-low", displayName: "Claude Opus 5.5 (Low)"),
        AssistantModelOption(id: "claude-opus-5-5-medium", displayName: "Claude Opus 5.5 (Medium)"),
        AssistantModelOption(id: "claude-opus-5-5-high", displayName: "Claude Opus 5.5 (High)"),
        AssistantModelOption(id: "claude-sonnet-5-5-low", displayName: "Claude Sonnet 5.5 (Low)"),
        AssistantModelOption(id: "claude-sonnet-5-5-medium", displayName: "Claude Sonnet 5.5 (Medium)"),
        AssistantModelOption(id: "claude-sonnet-5-5-high", displayName: "Claude Sonnet 5.5 (High)"),
    ]

    public var displayName: String {
        switch self {
        case .claude: "Claude Code"
        case .agy: "Antigravity CLI"
        case .gemini: "Gemini CLI"
        case .codex: "Codex CLI"
        }
    }

    /// True when this assistant launches through the `agy` CLI.
    public var usesAgyCLI: Bool {
        switch self {
        case .agy, .gemini: true
        case .claude, .codex: false
        }
    }

    /// True when the initial prompt should be passed directly at launch via `-i`
    /// rather than typed into the TUI afterwards via tmux send-keys/paste.
    public var supportsInitialPromptFlag: Bool {
        usesAgyCLI
    }

    /// Default CLI model passed via `--model` when no override is configured.
    public var defaultModel: String? {
        usesAgyCLI ? Self.defaultGeminiModel : nil
    }

    /// Known CLI models for this assistant.
    public var availableModels: [AssistantModelOption] {
        usesAgyCLI ? Self.agyModels : []
    }

    public var cliCommand: String {
        switch self {
        case .claude: "claude"
        case .agy, .gemini: "agy"
        case .codex: "codex"
        }
    }

    /// Text shown in the TUI when the assistant is ready for input.
    public var promptCharacter: String {
        switch self {
        case .claude: "❯"
        case .agy: ">"
        case .gemini: "Type your message"
        case .codex: "›"
        }
    }

    /// CLI flag to auto-approve all tool calls.
    public var autoApproveFlag: String {
        switch self {
        case .claude, .agy, .gemini: "--dangerously-skip-permissions"
        case .codex: "--dangerously-bypass-approvals-and-sandbox"
        }
    }

    /// CLI flag to resume a session.
    public var resumeFlag: String {
        switch self {
        case .claude, .agy, .gemini: "--resume"
        case .codex: "resume"
        }
    }

    /// Whether this assistant supports git worktree creation.
    public var supportsWorktree: Bool {
        switch self {
        case .claude: true
        case .agy, .gemini, .codex: false
        }
    }

    /// Whether this assistant supports image upload via clipboard paste.
    public var supportsImageUpload: Bool {
        switch self {
        case .claude: true
        case .agy, .gemini, .codex: false
        }
    }

    /// Whether this assistant exposes a hooks settings file Kanban can install into.
    public var supportsHooks: Bool {
        switch self {
        case .claude, .gemini: true
        case .agy, .codex: false
        }
    }

    /// Whether prompt text should be submitted with bracketed paste semantics.
    public var submitsPromptWithPaste: Bool {
        switch self {
        case .claude: false
        case .agy, .gemini, .codex: true
        }
    }

    /// Whether remote execution needs Kanban's bash wrapper first on PATH.
    public var requiresRemotePathWrapper: Bool {
        switch self {
        case .claude: false
        case .agy, .gemini, .codex: true
        }
    }

    /// Native session file extension used by this assistant.
    public var sessionFileExtension: String {
        switch self {
        case .claude, .codex: "jsonl"
        case .agy: "db"
        case .gemini: "json"
        }
    }

    /// Extra flags required for interactive startup in a tmux pane.
    ///
    /// Codex asks whether to update before it draws its composer when a newer
    /// release is out, and an unattended launch would wait on that question
    /// forever, so the startup update check is off.
    public var interactiveLaunchFlags: [String] {
        switch self {
        case .claude, .agy, .gemini: []
        case .codex: ["-c", "check_for_update_on_startup=false", "--no-alt-screen"]
        }
    }

    /// Name of the config directory under $HOME (e.g. ".claude", ".gemini").
    public var configDirName: String {
        switch self {
        case .claude: ".claude"
        case .agy: ".gemini/antigravity-cli"
        case .gemini: ".gemini"
        case .codex: ".codex"
        }
    }

    /// True if the given session file path lives under this assistant's config directory.
    /// Used by per-assistant activity detectors so they ignore paths that belong to
    /// another assistant — otherwise, Codex's mtime-only polling (which has no way
    /// of knowing a file is actually a Claude transcript) will fabricate
    /// `.activelyWorking` for any recently-modified Claude session, and the composite
    /// detector's highest-priority merge will let that win over the Claude detector's
    /// correct state. Symptom: archived Claude cards un-archive themselves.
    public func owns(sessionPath: String) -> Bool {
        owns(sessionPath: sessionPath, claudeLayout: ClaudeConfigDirectories.current)
    }

    /// `owns(sessionPath:)` against a given layout. Claude also owns the
    /// transcripts of every configured Claude config folder, which need not
    /// be named `.claude` (`CLAUDE_CONFIG_DIR=~/.claude-work`).
    public func owns(sessionPath: String, claudeLayout: ClaudeConfigLayout) -> Bool {
        if sessionPath.contains("/\(configDirName)/") { return true }
        guard self == .claude, !claudeLayout.isStandardOnly else { return false }
        return claudeLayout.directory(containingSession: sessionPath) != nil
    }

    /// The assistant whose config directory contains this session path, or nil
    /// if the path is not under any known assistant directory (e.g. test fixtures).
    public static func owner(ofSessionPath path: String) -> CodingAssistant? {
        owner(ofSessionPath: path, claudeLayout: ClaudeConfigDirectories.current)
    }

    public static func owner(ofSessionPath path: String, claudeLayout: ClaudeConfigLayout) -> CodingAssistant? {
        for assistant in CodingAssistant.allCases where assistant.owns(sessionPath: path, claudeLayout: claudeLayout) {
            return assistant
        }
        return nil
    }

    /// True if another assistant's config dir appears in this path. Detectors use
    /// this to drop clearly cross-assistant paths from polling while still
    /// accepting unowned test fixture paths.
    public func ownedByOther(sessionPath: String) -> Bool {
        ownedByOther(sessionPath: sessionPath, claudeLayout: ClaudeConfigDirectories.current)
    }

    public func ownedByOther(sessionPath: String, claudeLayout: ClaudeConfigLayout) -> Bool {
        guard let owner = CodingAssistant.owner(ofSessionPath: sessionPath, claudeLayout: claudeLayout) else { return false }
        return owner != self
    }

    /// Whether Kanban Code can read this assistant's live context usage and
    /// enforce per-card compaction thresholds.
    public var supportsContextThresholdSelfCompact: Bool {
        self == .claude
    }

    /// Symbol used to mark user turns in conversation history UI.
    public var historyPromptSymbol: String {
        switch self {
        case .claude: "❯"
        case .agy: ">"
        case .gemini: "✦"
        case .codex: "›"
        }
    }

    /// npm package name for installation.
    public var installCommand: String {
        switch self {
        case .claude: "npm install -g @anthropic-ai/claude-code"
        case .agy: "agy update"
        case .gemini: "npm install -g @google/gemini-cli"
        case .codex: "npm install -g @openai/codex"
        }
    }

    /// Environment variable used to override the API base URL for this assistant's backend.
    public var baseURLEnvKey: String? {
        switch self {
        case .claude: "ANTHROPIC_BASE_URL"
        case .codex:  "OPENAI_BASE_URL"
        case .agy, .gemini: nil
        }
    }

    /// Builds the tmux launch command, optionally wrapping with an `APIService`.
    ///
    /// Without service: `claude --dangerously-skip-permissions --worktree foo`
    /// With service:    `ollama launch claude --model qwen3 -- --dangerously-skip-permissions --worktree foo`
    public func launchCommand(
        skipPermissions: Bool,
        worktreeName: String?,
        service: APIService? = nil,
        modelOverride: String? = nil,
        prompt: String? = nil
    ) -> String {
        var prefix: [String] = []
        if let launcher = service?.launcherPrefix { prefix.append(contentsOf: launcher.split(separator: " ").map(String.init)) }
        prefix.append(cliCommand)
        if let model = modelOverride ?? service?.modelFlag {
            prefix += ["--model", shellEscapeCommandArgument(model)]
        }

        var flags: [String] = []
        if skipPermissions { flags.append(autoApproveFlag) }
        flags.append(contentsOf: interactiveLaunchFlags)
        if supportsWorktree, let worktreeName {
            flags += worktreeName.isEmpty ? ["--worktree"] : ["--worktree", worktreeName]
        }
        if supportsInitialPromptFlag, let prompt, !prompt.isEmpty {
            flags += ["-i", shellEscapeCommandArgument(prompt)]
        }

        let needsServiceSeparator = service?.launcherPrefix != nil
            || (service?.modelFlag != nil && modelOverride == nil)
        let sep: [String] = needsServiceSeparator ? ["--"] : []
        return (prefix + sep + flags).joined(separator: " ")
    }

    /// Builds the tmux resume command, optionally wrapping with an `APIService`.
    ///
    /// Without service: `claude --dangerously-skip-permissions --resume <id>`
    /// With service:    `ollama launch claude --model qwen3 -- --dangerously-skip-permissions --resume <id>`
    public func resumeCommand(
        sessionId: String,
        skipPermissions: Bool,
        service: APIService? = nil,
        modelOverride: String? = nil
    ) -> String {
        var prefix: [String] = []
        if let launcher = service?.launcherPrefix { prefix.append(contentsOf: launcher.split(separator: " ").map(String.init)) }
        prefix.append(cliCommand)
        if let model = modelOverride ?? service?.modelFlag {
            prefix += ["--model", shellEscapeCommandArgument(model)]
        }
        let needsServiceSeparator = service?.launcherPrefix != nil
            || (service?.modelFlag != nil && modelOverride == nil)
        let sep: [String] = needsServiceSeparator ? ["--"] : []

        switch self {
        case .codex:
            // "resume" subcommand goes after -- when a separator is present
            var flags = ["resume"]
            if skipPermissions { flags.append(autoApproveFlag) }
            flags.append(contentsOf: interactiveLaunchFlags)
            flags.append(sessionId)
            return (prefix + sep + flags).joined(separator: " ")
        case .claude, .agy, .gemini:
            var flags: [String] = []
            if skipPermissions { flags.append(autoApproveFlag) }
            flags.append(resumeFlag)
            flags.append(sessionId)
            return (prefix + sep + flags).joined(separator: " ")
        }
    }

    /// Wraps a built assistant command with the user's launch command template.
    ///
    /// `langwatch ${cli_command}` gives `langwatch claude --resume abc`, and a
    /// template with no placeholder is treated as a prefix, so a user who types
    /// only `langwatch` gets the same result. A missing, blank or
    /// bare-placeholder template returns the command unchanged.
    public static func applyCommandTemplate(_ command: String, template: String?) -> String {
        guard let template else { return command }
        let trimmed = template.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != AssistantCommandTemplate.placeholder else { return command }
        guard trimmed.contains(AssistantCommandTemplate.placeholder) else {
            return trimmed + " " + command
        }
        return trimmed.replacingOccurrences(of: AssistantCommandTemplate.placeholder, with: command)
    }

    private func shellEscapeCommandArgument(_ value: String) -> String {
        let safeCharacters = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "._:/@+-"))
        guard !value.isEmpty,
              value.unicodeScalars.allSatisfy({ safeCharacters.contains($0) }) else {
            return "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
        }
        return value
    }
}
