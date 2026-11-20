import Testing

@testable import KanbanCode

/// The wheel goes to the program in the pane the way tmux's WheelUpPane
/// rule gives it: full screen or mouse-reporting programs read it, others
/// scroll tmux history in copy-mode.
@Suite("Wheel over a terminal")
struct WheelPassthroughTests {
    @Test("Claude Code's full screen with mouse reporting reads the wheel")
    func fullScreen() {
        #expect(TerminalCache.readsWheel(paneFlags: "1 1"))
        #expect(TerminalCache.readsWheel(paneFlags: "1 0"))
        #expect(TerminalCache.readsWheel(paneFlags: "0 1"))
    }

    @Test("a plain shell scrolls tmux history")
    func shell() {
        #expect(!TerminalCache.readsWheel(paneFlags: "0 0"))
        #expect(!TerminalCache.readsWheel(paneFlags: ""))
    }
}
