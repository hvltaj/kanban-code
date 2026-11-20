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
            for activity in [ActivityState.needsAttention, .idleWaiting, .ended, .stale] {
                #expect(AssignColumn.assign(link: link, activityState: activity) == target)
            }
            // Claude working on it again pulls it back to In Progress.
            #expect(AssignColumn.assign(link: link, activityState: .activelyWorking, hasLiveSession: true) == .inProgress)
        }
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

    @Test("Claude working on the card again lifts the placement")
    func workLifts() {
        var link = dragged(to: .inReview)
        Reducer.settleManualColumn(&link, activity: .activelyWorking, hasLiveTmux: true)
        #expect(!link.manualOverrides.column)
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
