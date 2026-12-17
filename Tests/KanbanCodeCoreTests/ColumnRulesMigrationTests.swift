import Testing
import Foundation
@testable import KanbanCodeCore

/// Since In Review and Done are the user's columns, cards that sat there
/// before keep their place as if the user had put them there.
@Suite("links.json column rules migration")
struct ColumnRulesMigrationTests {
    private func makeTempDir() throws -> String {
        let dir = NSTemporaryDirectory() + "kanban-code-test-\(UUID().uuidString)"
        try FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        return dir
    }

    private struct OldContainer: Encodable { let links: [Link] }

    /// A links.json as versions before the column rules wrote it.
    private func writeOldFile(_ links: [Link], in dir: String) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try encoder.encode(OldContainer(links: links)).write(to: URL(fileURLWithPath: dir + "/links.json"))
    }

    private func fileJSON(_ dir: String) throws -> [String: Any] {
        let data = try Data(contentsOf: URL(fileURLWithPath: dir + "/links.json"))
        return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    private var oldLinks: [Link] {
        [
            Link(id: "done", projectPath: "/p", column: .done, source: .manual),
            Link(id: "review", projectPath: "/p", column: .inReview, source: .manual),
            Link(id: "waiting", projectPath: "/p", column: .waiting, source: .manual),
        ]
    }

    @Test("old links.json: In Review and Done cards become manual placements once")
    func migratesReviewDone() async throws {
        let dir = try makeTempDir()
        defer { try? FileManager.default.removeItem(atPath: dir) }
        try writeOldFile(oldLinks, in: dir)

        let links = try await CoordinationStore(basePath: dir).readLinks()
        let byId = Dictionary(uniqueKeysWithValues: links.map { ($0.id, $0) })
        #expect(byId["done"]?.manualOverrides.column == true)
        #expect(byId["review"]?.manualOverrides.column == true)
        #expect(byId["waiting"]?.manualOverrides.column == false)
        #expect(try fileJSON(dir)["columnRules"] as? Int == 2)
    }

    @Test("migration does not run again")
    func migrationRunsOnce() async throws {
        let dir = try makeTempDir()
        defer { try? FileManager.default.removeItem(atPath: dir) }
        try writeOldFile(oldLinks, in: dir)
        let store = CoordinationStore(basePath: dir)
        _ = try await store.readLinks()

        try await store.writeLinks([Link(id: "done", projectPath: "/p", column: .done, source: .manual)])
        let links = try await CoordinationStore(basePath: dir).readLinks()
        #expect(links.first?.manualOverrides.column == false)
    }

    @Test("terminal cleanup keeps the version it read")
    func snapshotKeepsVersion() throws {
        let dir = try makeTempDir()
        defer { try? FileManager.default.removeItem(atPath: dir) }
        var link = Link(id: "done", projectPath: "/p", column: .done, source: .manual)
        link.tmuxLink = TmuxLink(sessionName: "gone")
        try writeOldFile([link], in: dir)

        CoordinationStore.clearTmuxSessionsSnapshot(["gone"], basePath: dir)
        let json = try fileJSON(dir)
        #expect(json["columnRules"] == nil)
        #expect((json["links"] as? [[String: Any]])?.first?["tmuxLink"] == nil)
    }
}
