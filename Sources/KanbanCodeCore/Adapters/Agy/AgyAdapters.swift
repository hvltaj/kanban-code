import Foundation

/// Minimal discovery adapter for Antigravity CLI (`agy`).
///
/// `agy` stores conversation state in SQLite databases under
/// `~/.gemini/antigravity-cli/conversations/`. Launching and resuming cards
/// works via tmux; transcript discovery can be added later without changing
/// the assistant model.
public final class AgySessionDiscovery: SessionDiscovery, @unchecked Sendable {
    public init() {}

    public func discoverSessions() async throws -> [Session] {
        []
    }

    public func discoverNewOrModified(since: Date) async throws -> [Session] {
        []
    }
}

/// Minimal activity detector for Antigravity CLI (`agy`).
public final class AgyActivityDetector: ActivityDetector, @unchecked Sendable {
    public init() {}

    public func handleHookEvent(_ event: HookEvent) async {}

    public func pollActivity(sessionPaths: [String: String]) async -> [String: ActivityState] {
        [:]
    }

    public func activityState(for sessionId: String) async -> ActivityState {
        .idleWaiting
    }
}

/// Minimal session store for Antigravity CLI (`agy`).
public final class AgySessionStore: SessionStore, @unchecked Sendable {
    public init() {}

    public func readTranscript(sessionPath: String) async throws -> [ConversationTurn] {
        []
    }

    public func forkSession(sessionPath: String, targetDirectory: String?) async throws -> String {
        throw SessionStoreError.writeNotSupported
    }

    public func truncateSession(sessionPath: String, afterTurn: ConversationTurn) async throws {
        throw SessionStoreError.writeNotSupported
    }

    public func searchSessions(query: String, paths: [String]) async throws -> [SearchResult] {
        []
    }
}
