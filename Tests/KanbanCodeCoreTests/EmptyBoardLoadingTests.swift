import Testing
import Foundation
@testable import KanbanCodeCore

/// Records `isLoading` while each reconcile discovers sessions.
private final class LoadingProbeDiscovery: SessionDiscovery, @unchecked Sendable {
    weak var store: BoardStore?
    private(set) var seen: [Bool] = []

    func discoverSessions() async throws -> [Session] {
        let loading = await MainActor.run { store?.state.isLoading ?? false }
        seen.append(loading)
        return []
    }

    func discoverNewOrModified(since: Date) async throws -> [Session] { [] }
}

/// A board with no cards showed "No sessions found" and hid it again on
/// every periodic reconcile: the loading state was raised whenever there
/// were no links, not only on the first pass.
@Suite("An empty board does not flash the loading state", .serialized)
@MainActor
struct EmptyBoardLoadingTests {
    @Test("only the first reconcile of an empty board shows loading")
    func onlyFirstReconcileLoads() async throws {
        let home = (NSTemporaryDirectory() as NSString).appendingPathComponent("empty-board-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(atPath: home) }
        let coordination = CoordinationStore(basePath: home)
        let discovery = LoadingProbeDiscovery()
        let store = BoardStore(
            effectHandler: EffectHandler(coordinationStore: coordination,
                                         queuedPromptJournal: QueuedPromptJournal(basePath: home)),
            discovery: discovery,
            coordinationStore: coordination
        )
        discovery.store = store
        store.dispatch(.localMachineLoaded(MachineIdentity(id: "MAC", name: "mac")))

        await store.reconcile()
        await store.reconcile()
        await store.reconcile()

        #expect(store.state.links.isEmpty)
        #expect(!store.state.isLoading)
        #expect(discovery.seen.count == 3)
        #expect(discovery.seen.dropFirst().allSatisfy { !$0 })
    }
}
