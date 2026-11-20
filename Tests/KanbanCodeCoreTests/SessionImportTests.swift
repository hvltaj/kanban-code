import Foundation
import Testing
@testable import KanbanCodeCore

@Suite("Importing sessions found on disk")
struct SessionImportTests {
    private func session(_ id: String, minutesAgo: Double, messages: Int = 4, headless: Bool = false) -> Session {
        var s = Session(id: id, messageCount: messages, modifiedTime: Date.now.addingTimeInterval(-minutesAgo * 60))
        s.projectPath = "/home/u/ov/repos/koa"
        s.jsonlPath = "/home/u/.claude-ov/projects/-home-u-ov-repos-koa/\(id).jsonl"
        s.firstPrompt = "Fix the \(id) pipeline"
        if headless { s.entrypoint = Session.headlessEntrypoint }
        return s
    }

    @Test("only sessions without a card are offered, newest first, no headless or empty ones")
    func importable() {
        let sessions = [
            "a": session("a", minutesAgo: 30),
            "b": session("b", minutesAgo: 5),
            "c": session("c", minutesAgo: 1),
            "h": session("h", minutesAgo: 2, headless: true),
            "e": session("e", minutesAgo: 3, messages: 0),
        ]
        let links = ["card_1": Link(id: "card_1", source: .manual, sessionLink: SessionLink(sessionId: "c"))]
        #expect(SessionImport.importable(sessions: sessions, links: links).map(\.id) == ["b", "a"])
    }

    @Test("an imported session becomes a Waiting card linked to it, named after it")
    func card() {
        let link = SessionImport.card(for: session("a", minutesAgo: 60 * 48), id: "card_x")
        #expect(link.sessionLink?.sessionId == "a")
        #expect(link.sessionLink?.sessionPath?.hasSuffix("/a.jsonl") == true)
        #expect(link.projectPath == "/home/u/ov/repos/koa")
        #expect(link.name == "Fix the a pipeline")
        #expect(link.column == .waiting)
        #expect(link.manualOverrides.column)
        #expect(link.isClaimed)
        // An old transcript is not sent back to All Sessions.
        #expect(AssignColumn.assign(link: link, activityState: .stale) == .waiting)
    }

    @Test("importing adds a card per session, once")
    @MainActor
    func reducer() {
        var state = AppState()
        state.sessions = ["a": session("a", minutesAgo: 1), "b": session("b", minutesAgo: 2)]
        _ = Reducer.reduce(state: &state, action: .importSessions(sessionIds: ["a", "b", "missing"]))
        #expect(state.links.count == 2)
        _ = Reducer.reduce(state: &state, action: .importSessions(sessionIds: ["a"]))
        #expect(state.links.count == 2)
    }
}
