import Testing
@testable import KanbanCodeCore

/// Cards whose pull request Kanban cannot see (Bitbucket) reach In Review
/// and Done by the user's drag, and stay there.
@Suite("Manual In Review and Done without a pull request")
struct ManualReviewDoneTests {
    @Test("a card dragged to In Review or Done without a PR keeps its column")
    @MainActor
    func staysWhereDragged() {
        for target in [KanbanCodeColumn.inReview, .done] {
            var state = AppState()
            state.links["card_1"] = Link(id: "card_1", projectPath: "/p", column: .waiting, source: .manual)
            _ = Reducer.reduce(state: &state, action: .moveCard(cardId: "card_1", to: target))
            let link = state.links["card_1"]!
            #expect(link.column == target)
            // Only the user moves it out again, also while Claude works on it.
            for activity in [ActivityState.activelyWorking, .needsAttention, .idleWaiting, .ended, .stale] {
                #expect(AssignColumn.assign(link: link, activityState: activity) == target)
                #expect(AssignColumn.assign(link: link, activityState: activity, hasLiveSession: true) == target)
            }
        }
    }

    @Test("merged PRs leave a dragged In Review card in In Review")
    @MainActor
    func reviewStaysWithMergedPRs() {
        var state = AppState()
        state.links["card_1"] = Link(id: "card_1", projectPath: "/p", column: .waiting, source: .manual)
        _ = Reducer.reduce(state: &state, action: .moveCard(cardId: "card_1", to: .inReview))
        let link = state.links["card_1"]!
        #expect(AssignColumn.assign(link: link, activityState: .idleWaiting, hasPR: true, allPRsDone: true) == .inReview)
    }

    @Test("merging a PR from the app puts the card in Done as the user's placement")
    @MainActor
    func mergeFromAppIsManual() {
        var state = AppState()
        state.links["card_1"] = Link(id: "card_1", projectPath: "/p", column: .inReview, source: .manual,
                                     prLinks: [PRLink(number: 7, status: .approved)])
        _ = Reducer.reduce(state: &state, action: .markPRMerged(cardId: "card_1", prNumber: 7))
        let link = state.links["card_1"]!
        #expect(link.column == .done)
        #expect(link.manualOverrides.column)
        #expect(AssignColumn.assign(link: link, activityState: .idleWaiting, hasPR: true, allPRsDone: true) == .done)
    }
}

@Suite("Reconcile keeps a manual In Review or Done")
struct SettleManualColumnTests {
    private func dragged(to column: KanbanCodeColumn) -> Link {
        var link = Link(id: "card_1", projectPath: "/p", column: column, source: .manual,
                        tmuxLink: TmuxLink(sessionName: "s"))
        link.manualOverrides.column = true
        return link
    }

    @Test("idle activity of a live session does not undo In Review or Done")
    func idleKeepsPlacement() {
        for column in [KanbanCodeColumn.inReview, .done] {
            for activity in [ActivityState.needsAttention, .idleWaiting, .ended, .stale] {
                var link = dragged(to: column)
                Reducer.settleManualColumn(&link, activity: activity, hasLiveTmux: true)
                #expect(link.manualOverrides.column)
                #expect(AssignColumn.assign(link: link, activityState: activity, hasLiveSession: true) == column)
            }
        }
    }

    @Test("Claude working on the card again keeps the placement, before and after the turn")
    func workKeepsPlacement() {
        for column in [KanbanCodeColumn.inReview, .done] {
            var link = dragged(to: column)
            Reducer.settleManualColumn(&link, activity: .activelyWorking, hasLiveTmux: true)
            #expect(link.manualOverrides.column)
            UpdateCardColumn.update(link: &link, activityState: .activelyWorking, hasWorktree: true, hasLiveSession: true)
            #expect(link.column == column)
            Reducer.settleManualColumn(&link, activity: .needsAttention, hasLiveTmux: true)
            UpdateCardColumn.update(link: &link, activityState: .needsAttention, hasWorktree: true, hasLiveSession: true)
            #expect(link.column == column)
        }
    }

    @Test("a gone terminal is dropped, the placement stays")
    func deadTmux() {
        var link = dragged(to: .done)
        Reducer.settleManualColumn(&link, activity: nil, hasLiveTmux: false)
        #expect(link.tmuxLink == nil)
        #expect(link.manualOverrides.column)
    }

    @Test("Waiting still gives way to definitive activity, as before")
    func waitingGivesWay() {
        var link = dragged(to: .waiting)
        Reducer.settleManualColumn(&link, activity: .needsAttention, hasLiveTmux: true)
        #expect(!link.manualOverrides.column)
    }
}

@Suite("A new prompt takes a card out of In Review and Done")
struct UserPromptedTests {
    @Test("a prompt takes a dragged card out of In Review and Done")
    @MainActor
    func promptLifts() {
        for column in [KanbanCodeColumn.inReview, .done] {
            var state = AppState()
            state.links["card_1"] = Link(id: "card_1", projectPath: "/p", column: .waiting, source: .manual,
                                         sessionLink: SessionLink(sessionId: "s1"))
            _ = Reducer.reduce(state: &state, action: .moveCard(cardId: "card_1", to: column))
            let effects = Reducer.reduce(state: &state, action: .userPrompted(sessionId: "s1"))
            let link = state.links["card_1"]!
            #expect(!effects.isEmpty)
            #expect(!link.manualOverrides.column)
            #expect(link.column == .inProgress)
            #expect(AssignColumn.assign(link: link, activityState: .needsAttention) == .waiting)
        }
    }

    @Test("a prompt leaves other placements and unknown sessions alone")
    @MainActor
    func promptIgnoresOthers() {
        for column in [KanbanCodeColumn.backlog, .waiting] {
            var state = AppState()
            state.links["card_1"] = Link(id: "card_1", projectPath: "/p", column: .inProgress, source: .manual,
                                         sessionLink: SessionLink(sessionId: "s1"))
            _ = Reducer.reduce(state: &state, action: .moveCard(cardId: "card_1", to: column))
            let before = state.links["card_1"]!
            _ = Reducer.reduce(state: &state, action: .userPrompted(sessionId: "s1"))
            #expect(state.links["card_1"]! == before)
        }
        var state = AppState()
        state.links["card_1"] = Link(id: "card_1", projectPath: "/p", column: .inProgress, source: .manual,
                                     sessionLink: SessionLink(sessionId: "s1"))
        _ = Reducer.reduce(state: &state, action: .moveCard(cardId: "card_1", to: .done))
        let before = state.links["card_1"]!
        #expect(Reducer.reduce(state: &state, action: .userPrompted(sessionId: "nope")).isEmpty)
        #expect(state.links["card_1"]! == before)
    }
}
