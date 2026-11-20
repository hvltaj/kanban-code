import Testing

@testable import KanbanCode

@Suite("Shell under the assistant")
struct ShellSplitTests {
    @Test("the divider's position sets the shell's share of the height")
    func dividerPosition() {
        #expect(abs(ShellSplit.fraction(forDividerAt: 650, height: 1000) - 0.35) < 0.0001)
        #expect(abs(ShellSplit.fraction(forDividerAt: 500, height: 1000) - 0.5) < 0.0001)
    }

    @Test("neither side can be dragged away")
    func clamped() {
        #expect(ShellSplit.fraction(forDividerAt: 1000, height: 1000) == ShellSplit.fractionRange.lowerBound)
        #expect(ShellSplit.fraction(forDividerAt: 0, height: 1000) == ShellSplit.fractionRange.upperBound)
        #expect(ShellSplit.fraction(forDividerAt: 10, height: 0) == ShellSplit.defaultFraction)
    }
}
