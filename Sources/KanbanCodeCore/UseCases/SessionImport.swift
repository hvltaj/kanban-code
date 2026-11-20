import Foundation

/// Sessions found on disk get no card of their own (Kanban lists what it
/// started); the user picks the ones that are tasks and imports them.
public enum SessionImport {
    /// Sessions no card has, newest first. Headless runs (`claude -p` from
    /// a script) and empty transcripts are left out.
    public static func importable(sessions: [String: Session], links: [String: Link]) -> [Session] {
        let claimed = Set(links.values.compactMap { $0.isTombstone ? nil : $0.sessionLink?.sessionId })
        return sessions.values
            .filter { !claimed.contains($0.id) && !$0.isHeadless && $0.messageCount > 0 }
            .sorted { $0.modifiedTime > $1.modifiedTime }
    }

    /// The card an imported session gets: named after the session, in its
    /// project, placed in Waiting by hand so an old transcript does not go
    /// straight back to All Sessions. Resuming it continues the conversation.
    public static func card(for session: Session, id: String = KSUID.generate(prefix: "card")) -> Link {
        var link = Link(
            id: id,
            name: String(session.displayTitle.prefix(120)),
            projectPath: session.projectPath,
            column: .waiting,
            lastActivity: session.modifiedTime,
            source: .manual,
            sessionLink: SessionLink(sessionId: session.id, sessionPath: session.jsonlPath)
        )
        link.manualOverrides.column = true
        link.assistant = session.assistant
        return link
    }
}
