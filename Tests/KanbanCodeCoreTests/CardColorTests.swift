import Foundation
import Testing
@testable import KanbanCodeCore

@Suite("Card colors")
struct CardColorTests {
    private let layout = ClaudeConfigLayout(home: "/home/u", accounts: [
        ClaudeAccount(name: "OV", configDirectory: "~/.claude-ov", projectPaths: ["~/ov"], color: .blue),
        ClaudeAccount(name: "VW", configDirectory: "~/.claude", projectPaths: ["~/vw"], color: .red),
        ClaudeAccount(name: "Plain", configDirectory: "~/.claude-plain", projectPaths: ["~/plain"]),
    ])

    private func link(_ path: String?, color: CardColor? = nil) -> Link {
        var link = Link(id: "card_1", projectPath: path, column: .inProgress, source: .manual)
        link.color = color
        return link
    }

    @Test("a card takes the color of the account claiming its project")
    func accountDefault() {
        #expect(CardColor.effective(for: link("/home/u/ov/repos/koa"), layout: layout) == .blue)
        #expect(CardColor.effective(for: link("/home/u/vw/repos/lz"), layout: layout) == .red)
    }

    @Test("a card's own color wins over its account's")
    func ownColorWins() {
        #expect(CardColor.effective(for: link("/home/u/ov/x", color: .green), layout: layout) == .green)
    }

    @Test("no account color and no own color draws no tint")
    func none() {
        #expect(CardColor.effective(for: link("/home/u/plain/x"), layout: layout) == nil)
        #expect(CardColor.effective(for: link("/home/u/elsewhere"), layout: layout) == nil)
        #expect(CardColor.effective(for: link(nil), layout: layout) == nil)
    }

    @Test("a card's color is kept on disk, and an unknown one reads as none")
    func coding() throws {
        let data = try JSONEncoder().encode(link("/p", color: .teal))
        #expect(try JSONDecoder().decode(Link.self, from: data).color == .teal)
        var json = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        json["color"] = "chartreuse"
        let unknown = try JSONDecoder().decode(Link.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(unknown.color == nil)
        let account = ClaudeAccount(name: "OV", configDirectory: "~/.c", color: .blue)
        #expect(try JSONDecoder().decode(ClaudeAccount.self, from: JSONEncoder().encode(account)).color == .blue)
    }

    @Test("setting a color updates the card, and nil goes back to the default")
    @MainActor
    func reducer() throws {
        var state = AppState()
        state.links["card_1"] = link("/p")
        _ = Reducer.reduce(state: &state, action: .setCardColor(cardId: "card_1", color: .pink))
        #expect(state.links["card_1"]?.color == .pink)
        _ = Reducer.reduce(state: &state, action: .setCardColor(cardId: "card_1", color: nil))
        #expect(state.links["card_1"]?.color == nil)
    }

    @Test("a colored card counts as one someone touched")
    func claimed() {
        var discovered = Link(id: "card_2", projectPath: "/p", column: .allSessions, source: .discovered)
        #expect(discovered.isDiscoveryOnly)
        discovered.color = .yellow
        #expect(!discovered.isDiscoveryOnly)
        #expect(discovered.isClaimed)
    }

    @Test("a colored project wins over the account, its deepest folder wins, and the card's own color wins over both")
    func projectColor() {
        let projects = [
            Project(path: "/home/u/repos", name: "hvltaj", color: .green),
            Project(path: "/home/u/repos/special", color: .purple),
            Project(path: "/home/u/vw/repos", name: "VW ★"),
        ]
        #expect(CardColor.effective(for: link("/home/u/repos/etf"), layout: layout, projects: projects) == .green)
        #expect(CardColor.effective(for: link("/home/u/repos/special/x"), layout: layout, projects: projects) == .purple)
        #expect(CardColor.effective(for: link("/home/u/repos-other"), layout: layout, projects: projects) == nil)
        #expect(CardColor.effective(for: link("/home/u/vw/repos/lz"), layout: layout, projects: projects) == .red)
        #expect(CardColor.effective(for: link("/home/u/repos/etf", color: .pink), layout: layout, projects: projects) == .pink)
    }

    @Test("a project's color is kept on disk, an unknown one reads as none, and old projects still load")
    func projectCoding() throws {
        let data = try JSONEncoder().encode(Project(path: "/p", name: "P", color: .green))
        #expect(try JSONDecoder().decode(Project.self, from: data).color == .green)
        let unknown = try JSONDecoder().decode(Project.self, from: Data(#"{"path":"/p","name":"P","visible":true,"color":"chartreuse"}"#.utf8))
        #expect(unknown.color == nil && unknown.name == "P")
        let old = try JSONDecoder().decode(Project.self, from: Data(#"{"path":"/a/b","visible":false}"#.utf8))
        #expect(old.name == "b" && old.visible == false && old.color == nil)
    }

    @Test("a session is tagged with its project's badge, else its account's name")
    func ownerBadge() {
        let projects = [
            Project(path: "/home/u/repos", name: "H ★ wszystkie repo", color: .green, badge: "H"),
            Project(path: "/home/u/repos/etf", name: "H · etf"),
            Project(path: "/home/u/vw/repos", name: "VW ★"),
        ]
        #expect(OwnerBadge.badge(forPath: "/home/u/repos/etf/src", layout: layout, projects: projects) == OwnerBadge(name: "H", color: .green))
        #expect(OwnerBadge.badge(forPath: "/home/u/vw/repos/lz", layout: layout, projects: projects) == OwnerBadge(name: "VW", color: .red))
        #expect(OwnerBadge.badge(forPath: "/home/u/elsewhere", layout: layout, projects: projects) == nil)
        let decoded = try? JSONDecoder().decode(Project.self, from: JSONEncoder().encode(projects[0]))
        #expect(decoded?.badge == "H")
    }
}
