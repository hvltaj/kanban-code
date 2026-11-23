import SwiftUI

/// Where the selected card's detail (its Claude window) opens.
enum DetailPlacement: String, CaseIterable, Identifiable {
    case right, bottom

    static let storageKey = "detailPlacement"
    /// The detail's default share of the height when it opens under the board.
    static let defaultBottomFraction = 0.6

    var id: String { rawValue }

    var title: String {
        switch self {
        case .right: "Right of the board"
        case .bottom: "Under the board"
        }
    }
}

/// Sizes of the assistant / shell split.
enum ShellSplit {
    static let defaultFraction = 0.35
    static let fractionRange: ClosedRange<Double> = 0.12...0.85

    static func clamped(_ fraction: Double) -> Double {
        min(max(fraction, fractionRange.lowerBound), fractionRange.upperBound)
    }

    /// The shell's share for a divider dragged to `y` in a view `height` tall.
    static func fraction(forDividerAt y: Double, height: Double) -> Double {
        guard height > 0 else { return defaultFraction }
        return clamped(1 - y / height)
    }
}

/// The assistant on top and the card's shell under it, split by a divider
/// the user drags. `fraction` is the shell's share of the height.
struct ShellSplitLayout<Top: View, Bottom: View>: View {

    @Binding var fraction: Double
    /// Without a bottom view the top takes the whole height; the layout
    /// stays the same so the top keeps its identity (and its terminals).
    var showsBottom = true
    var dividerHelp = "Drag to resize the terminal"
    @ViewBuilder var top: Top
    @ViewBuilder var bottom: Bottom

    private let dividerHeight: CGFloat = 6
    @State private var dragStartFraction: Double?

    var body: some View {
        GeometryReader { geo in
            let height = geo.size.height
            let clamped = ShellSplit.clamped(fraction)
            let divider = showsBottom ? dividerHeight : 0
            let bottomHeight = showsBottom ? max((height - divider) * clamped, 0) : 0
            let topHeight = max(height - divider - bottomHeight, 0)
            VStack(spacing: 0) {
                top
                    .frame(width: geo.size.width, height: topHeight)
                    .clipped()
                if showsBottom {
                    self.divider(height: height)
                    bottom
                        .frame(width: geo.size.width, height: bottomHeight)
                        .clipped()
                }
            }
        }
    }

    private func divider(height: Double) -> some View {
        ZStack {
            Rectangle().fill(Color.primary.opacity(0.001))
            Rectangle().fill(Color.primary.opacity(0.15)).frame(height: 1)
        }
        .frame(height: dividerHeight)
        .contentShape(Rectangle())
        .onHover { inside in
            if inside { NSCursor.resizeUpDown.push() } else { NSCursor.pop() }
        }
        .gesture(
            DragGesture(minimumDistance: 1, coordinateSpace: .local)
                .onChanged { value in
                    let start = dragStartFraction ?? fraction
                    if dragStartFraction == nil { dragStartFraction = fraction }
                    let startY = (1 - start) * height
                    fraction = ShellSplit.fraction(forDividerAt: startY + value.translation.height, height: height)
                }
                .onEnded { _ in dragStartFraction = nil }
        )
        .help(dividerHelp)
    }
}
