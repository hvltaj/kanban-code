import Foundation

/// Determines which Kanban column a link should be in based on its state.
/// Respects manual overrides — if the user dragged a card to a column, keep it there.
/// In Review and Done are the user's columns: only a drag puts a card there,
/// never a pull request, and a new prompt from the user takes it out again.
public enum AssignColumn {

    /// Assign a column to a link based on current state signals.
    /// `hasPR` and `allPRsDone` no longer decide the column; they are kept so
    /// callers need not change.
    /// `hasLiveSession` is whether one of the card's tmux sessions is running
    /// right now — the only signal strong enough to pull an archived card back.
    public static func assign(
        link: Link,
        activityState: ActivityState? = nil,
        hasPR: Bool = false,
        allPRsDone: Bool = false,
        hasWorktree: Bool = false,
        hasLiveSession: Bool = false
    ) -> KanbanCodeColumn {
        // A headless run (`claude -p` from a script) that no card claims is
        // reachable in All Sessions only, whatever its activity says.
        if link.isUnclaimedHeadless {
            return .allSessions
        }

        // Manual backlog override is sticky: the card was parked, or brought
        // back from the archive. Resume/launch (which clear the override)
        // move it out, and so does a turn running in the card's own live
        // session: the card is being worked on, from its terminal. Trailing
        // activity alone does not count: archiving or stopping kills the
        // session while its transcript still reads as fresh for minutes.
        if link.manualOverrides.column && link.column == .backlog
            && !(hasLiveSession && activityState == .activelyWorking) {
            return .backlog
        }

        // Archive is sticky unless the card's own tmux session is running.
        // A worktree is not enough: it can be shared and outlive the card,
        // and archiving kills the session while its transcript and trailing
        // hook events still read as fresh activity for minutes, which used
        // to resurrect a just-self-archived subagent. A legitimately
        // restarted archived card comes back because resume gives it a live
        // session again.
        if link.manuallyArchived && !hasLiveSession {
            return .allSessions
        }

        // A card the user put in In Review or Done stays there, also while
        // Claude works on it again; only a drag, launch, resume or a new
        // prompt from the user moves it.
        if link.manualOverrides.column && !link.manuallyArchived
            && (link.column == .done || link.column == .inReview) {
            return link.column
        }

        // Actively working always shows in progress unless the archive guard
        // above proved there is no live work signal.
        if activityState == .activelyWorking {
            return .inProgress
        }

        // Archive wins over everything else.
        if link.manuallyArchived {
            return .allSessions
        }

        // Manual drag override (non-terminal)
        if link.manualOverrides.column {
            return link.column
        }

        // Activity-based assignment
        if let state = activityState {
            switch state {
            case .activelyWorking:
                return .inProgress // Already handled above, but keep for exhaustive switch
            case .needsAttention:
                return .waiting
            case .idleWaiting:
                // Claude is idle/waiting for user — that's Waiting, not In Progress.
                // Only .activelyWorking should keep a card in In Progress.
                return .waiting
            case .ended:
                if hasWorktree { return .waiting }
                // No worktree: fall through to recency check below
            case .stale:
                break // No hook data: fall through to recency check below
            }
        }

        // GitHub issue source without a session yet → backlog
        if link.source == .githubIssue && link.sessionLink == nil {
            return .backlog
        }

        // Manual task without a session yet → backlog
        // BUT if tmuxLink is set and NOT shell-only, it's being actively launched → stay in progress
        if link.source == .manual && link.sessionLink == nil {
            if link.tmuxLink != nil && link.tmuxLink?.isShellOnly != true {
                KanbanCodeLog.info("assign-column", "Manual card \(link.id.prefix(12)) has tmuxLink → inProgress (launching)")
                return .inProgress
            }
            return .backlog
        }

        // Live tmux session → at least waiting (never allSessions)
        // A card with an active tmux session is still in-flight, even if
        // we haven't received hook data yet.
        if hasWorktree {
            return .waiting
        }

        // Recently active (within 24h) → waiting
        // These sessions are recent but not confirmed active by hooks/polling.
        // In Progress is reserved for hook-confirmed actively working sessions.
        // User can triage from here: drag to All Sessions to archive, or resume.
        if let lastActivity = link.lastActivity {
            let hoursSinceActivity = Date.now.timeIntervalSince(lastActivity) / 3600
            if hoursSinceActivity < 24 {
                return .waiting
            }
        }

        // Default: allSessions
        return .allSessions
    }
}
