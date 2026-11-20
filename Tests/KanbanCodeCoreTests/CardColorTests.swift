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
}
