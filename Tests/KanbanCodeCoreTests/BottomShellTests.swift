import Testing
@testable import KanbanCodeCore

@Suite("The shell under a card's content")
struct BottomShellTests {
    @Test("the bottom shell is told apart from tab shells by its name")
    func naming() {
        #expect(TmuxLink.isBottomShell("repo-card_1" + TmuxLink.bottomShellSuffix))
        #expect(!TmuxLink.isBottomShell("repo-card_1-sh1"))
        #expect(!TmuxLink.isBottomShell("repo-card_1"))
    }

    @Test("closing the bottom shell removes it from the card, tab shells stay")
    @MainActor
    func killBottom() {
        var state = AppState()
        let bottom = "repo-card_1" + TmuxLink.bottomShellSuffix
        state.links["card_1"] = Link(
            id: "card_1", projectPath: "/p", column: .inProgress, source: .manual,
            tmuxLink: TmuxLink(sessionName: "repo-card_1", extraSessions: ["repo-card_1-sh1", bottom]))
        _ = Reducer.reduce(state: &state, action: .killTerminal(cardId: "card_1", sessionName: bottom))
        #expect(state.links["card_1"]?.tmuxLink?.extraSessions == ["repo-card_1-sh1"])
    }
}
