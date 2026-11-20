import Foundation
import Testing
@testable import KanbanCodeCore

private final class RecordingTmux: TmuxManagerPort, @unchecked Sendable {
    private let lock = NSLock()
    let live: [String]
    private var _killed: [String] = []
    var killed: [String] { lock.withLock { _killed } }
    init(live: [String]) { self.live = live }

    func listSessions() async throws -> [TmuxSession] {
        live.map { TmuxSession(name: $0, path: "/p", attached: false) }
    }
    func createSession(name: String, path: String, command: String?) async throws {}
    func killSession(name: String) async throws { lock.withLock { _killed.append(name) } }
    func findSessionForWorktree(sessions: [TmuxSession], worktreePath: String, branch: String?) -> TmuxSession? { nil }
    func sendPrompt(to sessionName: String, text: String) async throws {}
    func pastePrompt(to sessionName: String, text: String) async throws {}
    func pasteText(to sessionName: String, text: String) async throws {}
    func submitPrompt(to sessionName: String) async throws {}
    func capturePane(sessionName: String) async throws -> String { "" }
    func sendBracketedPaste(to sessionName: String) async throws {}
    func isAvailable() async -> Bool { true }
}

/// A resume clears the stale session of the conversation, never the card's
/// shells, whose names start with the same session name.
@Suite("Resume keeps the card's shells")
struct ResumeKeepsShellsTests {
    @Test("only the stale assistant session is killed, not -bottom or -shN shells")
    func keepsShells() async throws {
        let tmux = RecordingTmux(live: [
            "claude-cf2124d0" + TmuxLink.bottomShellSuffix,
            "claude-cf2124d0-sh1",
            "claude-cf2124d0",
        ])
        _ = try await LaunchSession(tmux: tmux).resume(
            sessionId: "cf2124d0-7c92-4647-abb4-8ef248b4f05c", projectPath: "/p", shellOverride: nil)
        #expect(tmux.killed == ["claude-cf2124d0"])
    }

    @Test("with only shells alive nothing is killed")
    func onlyShells() async throws {
        let tmux = RecordingTmux(live: ["claude-cf2124d0" + TmuxLink.bottomShellSuffix])
        _ = try await LaunchSession(tmux: tmux).resume(
            sessionId: "cf2124d0-7c92-4647-abb4-8ef248b4f05c", projectPath: "/p", shellOverride: nil)
        #expect(tmux.killed.isEmpty)
    }
}
