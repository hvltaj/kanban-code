import KanbanCodeCore
import SwiftUI

/// Lists the sessions found on disk that have no card and turns the picked
/// ones into cards (`Action.importSessions`).
struct ImportSessionDialog: View {
    @Binding var isPresented: Bool
    let sessions: [Session]
    let projects: [Project]
    let layout: ClaudeConfigLayout
    let onImport: ([String]) -> Void

    @State private var query = ""
    @State private var selection: Set<String> = []

    private var filtered: [Session] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return sessions }
        return sessions.filter { session in
            [session.displayTitle, session.firstPrompt ?? "", session.projectPath ?? "", session.id]
                .contains { $0.lowercased().contains(q) }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Import Session")
                .font(.app(.title3, weight: .semibold))
            Text("Sessions started outside Kanban get no card. Pick the ones that are tasks; each becomes a card in Waiting, and Resume continues the conversation.")
                .font(.app(.caption))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            TextField("Search title, prompt, folder or session ID", text: $query)
                .textFieldStyle(.roundedBorder)

            if filtered.isEmpty {
                Text(sessions.isEmpty ? "Every session already has a card." : "No session matches.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(filtered, id: \.id, selection: $selection) { session in
                    row(session)
                        .contentShape(Rectangle())
                        .onTapGesture(count: 2) { importNow([session.id]) }
                }
                .listStyle(.inset)
            }

            HStack {
                Text("\(filtered.count) session\(filtered.count == 1 ? "" : "s")")
                    .font(.app(.caption))
                    .foregroundStyle(.tertiary)
                Spacer()
                Button("Cancel") { isPresented = false }
                    .keyboardShortcut(.cancelAction)
                Button(selection.count > 1 ? "Import \(selection.count) Sessions" : "Import") {
                    importNow(Array(selection))
                }
                .keyboardShortcut(.defaultAction)
                .disabled(selection.isEmpty)
            }
        }
        .padding(20)
        .frame(width: 680, height: 520)
    }

    private func importNow(_ ids: [String]) {
        guard !ids.isEmpty else { return }
        onImport(ids)
        isPresented = false
    }

    @ViewBuilder
    private func row(_ session: Session) -> some View {
        let account = session.projectPath.flatMap { layout.account(forPath: $0) }
        VStack(alignment: .leading, spacing: 3) {
            Text(session.displayTitle)
                .font(.app(.body, weight: .medium))
                .lineLimit(1)
            HStack(spacing: 8) {
                if let account {
                    Text(account.name)
                        .font(.app(.caption2, weight: .semibold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1)
                        .background((account.color?.tint ?? .secondary).opacity(0.2), in: Capsule())
                }
                Label(projectLabel(session.projectPath), systemImage: "folder")
                    .lineLimit(1)
                Text(session.modifiedTime, style: .relative) + Text(" ago")
                Text("\(session.messageCount) msgs")
            }
            .font(.app(.caption))
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 3)
    }

    /// The configured project holding `path` (the deepest), else its last
    /// two folders.
    private func projectLabel(_ path: String?) -> String {
        guard let path else { return "unknown folder" }
        let match = projects
            .filter { path == $0.path || path.hasPrefix($0.path + "/") }
            .max { $0.path.count < $1.path.count }
        if let match { return match.name }
        return path.split(separator: "/").suffix(2).joined(separator: "/")
    }
}
