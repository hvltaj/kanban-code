import AppKit
import Testing

@testable import KanbanCode

/// ⌘W closes the terminal tab of the open card; the red close button hides
/// the window (the app keeps running in the menu bar with its sessions).
@Suite("Closing the main window")
struct WindowCloseActionTests {
    @Test("⌘W, a key press, closes the terminal tab and keeps the window")
    func keyPressClosesTab() {
        #expect(AppDelegate.windowCloseAction(for: .keyDown) == .closeTerminalTab)
    }

    @Test("the red close button, a click, hides the window")
    func clickHidesWindow() {
        #expect(AppDelegate.windowCloseAction(for: .leftMouseUp) == .hideWindow)
        #expect(AppDelegate.windowCloseAction(for: .leftMouseDown) == .hideWindow)
    }

    @Test("a close with no event (a script, the Window menu by mouse) hides the window")
    func noEventHidesWindow() {
        #expect(AppDelegate.windowCloseAction(for: nil) == .hideWindow)
    }
}
