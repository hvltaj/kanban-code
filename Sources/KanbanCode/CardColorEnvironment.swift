import KanbanCodeCore
import SwiftUI

extension EnvironmentValues {
    /// The configured projects, for the project default of a card's color.
    @Entry var colorProjects: [Project] = []
}

extension KanbanCodeCard {
    /// The color the card is drawn with: its own, its project's, else its account's.
    func effectiveColor(projects: [Project]) -> CardColor? {
        CardColor.effective(for: link, layout: ClaudeConfigDirectories.current, projects: projects)
    }
}
