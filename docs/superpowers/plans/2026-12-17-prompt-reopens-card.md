# In Review and Done only by the user Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Kanban never moves a card to In Review or Done by itself; a user prompt in the card's session takes a card out of those columns.

**Architecture:** Drop the PR rules from `AssignColumn`; a new `Action.userPrompted(sessionId:)`, dispatched by `BackgroundOrchestrator` on `UserPromptSubmit`, lifts a manual In Review/Done placement in the reducer; `CoordinationStore` migrates existing In Review/Done cards to manual placements once, keyed by a version in `links.json`.

**Tech Stack:** Swift 6.2, Swift Testing (`@Test`, `#expect`), SwiftPM.

**Spec:** `docs/superpowers/specs/2026-12-17-prompt-reopens-card-design.md`

## Global Constraints

- Only a user drag (or in-app merge, see Task 1) puts a card in In Review or Done.
- PR badges, statuses and lookups stay unchanged; only the column logic changes.
- No change to Backlog, archive, launch or resume behaviour.
- Commits: Conventional Commits, one subject line, no Claude attribution.

## Review Focus

- A prompt for a session no card owns → nothing changes, no crash (Task 2 test).
- A prompt for a card in Waiting/In Progress/Backlog → placement untouched (Task 2 test).
- The startup replay of old hook events (`didInitialLoad == false`) must not lift placements (Task 2: dispatch only in the post-initial loop).
- A card dragged out of Done after migration is not put back on the next read (Task 3 test: migration runs once).
- `clearTmuxSessionsSnapshot` rewriting `links.json` keeps the version it read, so it cannot skip or repeat the migration (Task 3 test).

---

### Task 1: Column assignment without PR rules

**Files:**
- Modify: `Sources/KanbanCodeCore/UseCases/AssignColumn.swift`
- Modify: `Sources/KanbanCodeCore/UseCases/BoardStore.swift` (`case .markPRMerged`, ~line 2160)
- Test: `Tests/KanbanCodeCoreTests/AssignColumnTests.swift`, `Tests/KanbanCodeCoreTests/CardLifecycleTests.swift`, `Tests/KanbanCodeCoreTests/ManualReviewDoneTests.swift`

**Interfaces:**
- Produces: `AssignColumn.assign(...)` keeps its signature; `hasPR`/`allPRsDone` are still accepted but no longer decide the column.

- [ ] **Step 1: Rewrite the PR tests to the new rules**

In `AssignColumnTests` and `CardLifecycleTests`, change the tests that expect `.done` from `allPRsDone` or `.inReview` from `hasPR` to:
```swift
@Test("Merged PRs do not move a card to Done")
func allPRsDone() {
    let link = Link(sessionLink: SessionLink(sessionId: "s1"), lastActivity: .now)
    #expect(AssignColumn.assign(link: link, activityState: .idleWaiting, hasPR: true, allPRsDone: true) == .waiting)
}
@Test("An open PR does not move an idle card to In Review")
func openPRIdle() {
    let link = Link(sessionLink: SessionLink(sessionId: "s1"), lastActivity: .now)
    for state in [ActivityState.idleWaiting, .needsAttention] {
        #expect(AssignColumn.assign(link: link, activityState: state, hasPR: true) == .waiting)
    }
}
```
In `ManualReviewDoneTests`, add: a link dragged to `.inReview` with `allPRsDone: true` stays `.inReview`. Add a reducer test: `.markPRMerged` leaves `column == .done` and `manualOverrides.column == true`.

- [ ] **Step 2: Run, expect failures**

Run: `swift test --filter "AssignColumnTests|CardLifecycleTests|ManualReviewDone"` — Expected: the new expectations FAIL.

- [ ] **Step 3: Implement**

In `AssignColumn.assign`: the manual In Review branch returns `.inReview` (no `allPRsDone ? .done`); delete the "Terminal PR state" branch and the "PR exists and session not actively working → inReview" branch; update the doc comments. In `.markPRMerged` set `link.manualOverrides.column = true` (merging from the app is the user's call).

- [ ] **Step 4: Run the full suite**

Run: `swift test` — Expected: all pass. Any other test asserting automatic Done/In Review is updated to the spec's rules, not the code back.

- [ ] **Step 5: Commit** — `fix: only the user moves cards to In Review and Done`

### Task 2: A user prompt lifts an In Review/Done placement

**Files:**
- Modify: `Sources/KanbanCodeCore/UseCases/BoardStore.swift` (Action enum ~line 750; reducer)
- Modify: `Sources/KanbanCodeCore/UseCases/BackgroundOrchestrator.swift` (`case "UserPromptSubmit":` ~line 312)
- Test: `Tests/KanbanCodeCoreTests/ManualReviewDoneTests.swift`

**Interfaces:**
- Produces: `Action.userPrompted(sessionId: String)`; reducer helper `static func liftReviewDonePlacement(_ link: inout Link) -> Bool` (true if it changed the link).

- [ ] **Step 1: Write failing reducer tests**

```swift
@Test("a prompt takes a dragged card out of In Review and Done")
func promptLifts() {
    for column in [KanbanCodeColumn.inReview, .done] {
        var state = AppState()
        state.links["card_1"] = Link(id: "card_1", sessionLink: SessionLink(sessionId: "s1"))
        _ = Reducer.reduce(state: &state, action: .moveCard(cardId: "card_1", to: column))
        _ = Reducer.reduce(state: &state, action: .userPrompted(sessionId: "s1"))
        let link = state.links["card_1"]!
        #expect(!link.manualOverrides.column)
        #expect(link.column == .inProgress)
        #expect(AssignColumn.assign(link: link, activityState: .needsAttention) == .waiting)
    }
}
@Test("a prompt leaves other placements and unknown sessions alone")
func promptIgnoresOthers() { /* Backlog drag stays manual Backlog; Waiting drag unchanged; .userPrompted(sessionId: "nope") returns [] and changes no link */ }
```
Write `promptIgnoresOthers` with those three `#expect`s.

- [ ] **Step 2: Run, expect compile failure** (`userPrompted` missing).

- [ ] **Step 3: Implement**

Reducer: find the link whose `sessionLink?.sessionId == sessionId`; if `manualOverrides.column` and column is `.inReview`/`.done`, set `manualOverrides.column = false`, `column = .inProgress`, `updatedAt = .now`, return `[.upsertLink(link)]`; else `[]`. Orchestrator: in the post-initial-load `case "UserPromptSubmit":` add `await dispatch?(.userPrompted(sessionId: event.sessionId))` (dispatch is `@MainActor`; call it as the existing `.sendQueuedPrompt` call does). Update the doc comment on `settleManualColumn`.

- [ ] **Step 4: Run** `swift test` — Expected: all pass.

- [ ] **Step 5: Commit** — `feat: a new prompt takes a card out of In Review and Done`

### Task 3: Keep today's In Review/Done cards in place

**Files:**
- Modify: `Sources/KanbanCodeCore/Infrastructure/CoordinationStore.swift` (`LinksContainer` ~line 278, `readContainer`, `writeLinks`, `clearTmuxSessionsSnapshot`)
- Test: `Tests/KanbanCodeCoreTests/CoordinationStoreTests.swift`

**Interfaces:**
- Produces: `LinksContainer.columnRules: Int?` (JSON key `columnRules`); constant `static let currentColumnRules = 2`.

- [ ] **Step 1: Write failing tests**

```swift
@Test("old links.json: In Review and Done cards become manual placements once")
func migratesReviewDone() async throws {
    // write a links.json without columnRules holding cards in .done, .inReview, .waiting (all manualOverrides.column == false)
    // readLinks(): done & inReview have manualOverrides.column == true, waiting unchanged
    // the file on disk now has "columnRules" : 2
}
@Test("migration does not run again")
func migrationRunsOnce() async throws {
    // after migration, write a .done card with manualOverrides.column == false via writeLinks, readLinks again → still false
}
@Test("terminal cleanup keeps the version it read")
func snapshotKeepsVersion() { /* old file without columnRules → clearTmuxSessionsSnapshot rewrites it → file still has no columnRules */ }
```

- [ ] **Step 2: Run, expect failures.**

- [ ] **Step 3: Implement**

`LinksContainer(links:columnRules:)`; `writeLinks` writes `currentColumnRules`. In `readContainer`, if `(columnRules ?? 1) < currentColumnRules`, set `manualOverrides.column = true` on links in `.inReview`/`.done`, `writeLinks` them, log `"Kept N In Review/Done cards as manual placements"` under `store`. `clearTmuxSessionsSnapshot` re-encodes with the `columnRules` it decoded.

- [ ] **Step 4: Run** `swift test` — Expected: all pass. Then `swift build`.

- [ ] **Step 5: Commit** — `fix: cards already in In Review and Done keep their place`
