import Foundation
import Testing
@testable import KanbanCodeCore

/// An account's launch command (`source ~/.zshrc.work`) runs before every
/// session of that account: credentials and tools of one client stay with
/// that client's sessions.
@Suite("Claude account launch command")
struct ClaudeAccountLaunchPreambleTests {
    private let home = "/home/u"

    private var layout: ClaudeConfigLayout {
        ClaudeConfigLayout(home: home, accounts: [
            ClaudeAccount(name: "OV", configDirectory: "~/.claude-ov", projectPaths: ["~/ov"],
                          launchPreamble: "source ~/.zshrc.ov"),
            ClaudeAccount(name: "VW", configDirectory: "~/.claude", projectPaths: ["~/vw"],
                          launchPreamble: "source ~/.zshrc.vw"),
            ClaudeAccount(name: "Plain", configDirectory: "~/.claude-plain", projectPaths: ["~/plain"]),
        ])
    }

    @Test("a new session in an account's folder runs the account's command")
    func newSession() {
        let launch = ClaudeAccountLaunch.forNewSession(
            assistant: .claude, isLocal: true, projectPath: "/home/u/ov/repos/koa", layout: layout)
        #expect(launch.environment == ["CLAUDE_CONFIG_DIR": "/home/u/.claude-ov"])
        #expect(launch.preamble(shell: nil) == "source ~/.zshrc.ov")
    }

    @Test("for ~/.claude the command runs after the variable is unset")
    func standardFolder() {
        let launch = ClaudeAccountLaunch.forNewSession(
            assistant: .claude, isLocal: true, projectPath: "/home/u/vw/repos/lz", layout: layout)
        #expect(launch.preamble(shell: "/bin/zsh") == "unset CLAUDE_CONFIG_DIR && source ~/.zshrc.vw")
    }

    @Test("a resume outside the account's projects does not run its command")
    func resumeElsewhere() throws {
        let root = (NSTemporaryDirectory() as NSString).appendingPathComponent("preamble-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(atPath: root) }
        for folder in [".claude", ".claude-ov"] {
            let transcript = root + "/\(folder)/projects/-p/\(folder).jsonl"
            try FileManager.default.createDirectory(
                atPath: (transcript as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
            FileManager.default.createFile(atPath: transcript, contents: Data())
        }
        let layout = ClaudeConfigLayout(home: root, accounts: [
            ClaudeAccount(name: "OV", configDirectory: root + "/.claude-ov", projectPaths: [root + "/ov"],
                          launchPreamble: "source ~/.zshrc.ov"),
            ClaudeAccount(name: "VW", configDirectory: root + "/.claude", projectPaths: [root + "/vw"],
                          launchPreamble: "source ~/.zshrc.vw"),
        ])
        func resume(_ folder: String, in project: String) -> String? {
            ClaudeAccountLaunch.forResume(
                assistant: .claude, isLocal: true, sessionId: folder,
                sessionPath: root + "/\(folder)/projects/-p/\(folder).jsonl",
                projectPath: root + project, layout: layout).preamble(shell: "/bin/zsh")
        }
        #expect(resume(".claude", in: "/repos/ranger") == "unset CLAUDE_CONFIG_DIR")
        #expect(resume(".claude", in: "/vw/lz") == "unset CLAUDE_CONFIG_DIR && source ~/.zshrc.vw")
        #expect(resume(".claude-ov", in: "/repos/ranger") == nil)
        #expect(resume(".claude-ov", in: "/ov/koa") == "source ~/.zshrc.ov")
    }

    @Test("a resume runs the command of the account whose folder holds the transcript")
    func resume() throws {
        let root = (NSTemporaryDirectory() as NSString).appendingPathComponent("preamble-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(atPath: root) }
        let transcript = root + "/.claude-ov/projects/-p/abc.jsonl"
        try FileManager.default.createDirectory(
            atPath: (transcript as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
        FileManager.default.createFile(atPath: transcript, contents: Data())
        let layout = ClaudeConfigLayout(home: root, accounts: [
            ClaudeAccount(name: "OV", configDirectory: root + "/.claude-ov", projectPaths: [root + "/ov"],
                          launchPreamble: "source ~/.zshrc.ov"),
        ])
        let launch = ClaudeAccountLaunch.forResume(
            assistant: .claude, isLocal: true, sessionId: "abc", sessionPath: transcript,
            projectPath: root + "/ov/koa", layout: layout)
        #expect(launch.preamble(shell: nil) == "source ~/.zshrc.ov")
    }

    @Test("an account without a command, and a folder no account claims, run nothing extra")
    func noCommand() {
        #expect(ClaudeAccountLaunch.forNewSession(
            assistant: .claude, isLocal: true, projectPath: "/home/u/plain/x", layout: layout).preamble(shell: nil) == nil)
        #expect(ClaudeAccountLaunch.forNewSession(
            assistant: .claude, isLocal: true, projectPath: "/home/u/other", layout: layout).preamble(shell: nil) == nil)
    }

    @Test("a remote card does not run the Mac's command")
    func remote() {
        #expect(ClaudeAccountLaunch.forNewSession(
            assistant: .claude, isLocal: false, projectPath: "/home/u/ov/x", layout: layout).preamble(shell: nil) == nil)
    }

    @Test("a card's shell runs the command of the account claiming its folder")
    func shellCommand() {
        #expect(layout.shellLaunchCommand(forPath: "/home/u/ov/repos/koa") == "source ~/.zshrc.ov")
        #expect(layout.shellLaunchCommand(forPath: "/home/u/vw/repos/lz/.claude/worktrees/x") == "source ~/.zshrc.vw")
        #expect(layout.shellLaunchCommand(forPath: "/home/u/plain/x") == nil)
        #expect(layout.shellLaunchCommand(forPath: "/home/u/other") == nil)
    }

    @Test("the command is kept in settings, and a blank one reads as none")
    func coding() throws {
        let account = ClaudeAccount(name: "OV", configDirectory: "~/.claude-ov", launchPreamble: "source ~/.zshrc.ov")
        let decoded = try JSONDecoder().decode(ClaudeAccount.self, from: JSONEncoder().encode(account))
        #expect(decoded.launchPreamble == "source ~/.zshrc.ov")
        let blank = try JSONDecoder().decode(
            ClaudeAccount.self, from: Data(#"{"configDirectory":"~/.c","launchPreamble":"  "}"#.utf8))
        #expect(blank.launchPreamble == nil)
        let old = try JSONDecoder().decode(ClaudeAccount.self, from: Data(#"{"configDirectory":"~/.c"}"#.utf8))
        #expect(old.launchPreamble == nil)
    }
}
