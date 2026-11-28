import SwiftUI

/// Cards in one column on compact width (every iPhone, iPhone Duo closed) and in two top-aligned
/// columns on regular width (iPhone Duo open). Compact shows leading then trailing, so callers keep
/// the one-column order by splitting their list into two contiguous halves. The layout switches
/// through `AnyLayout`, so the cards keep their identity and state when the device folds.
struct AdaptiveColumns<Leading: View, Trailing: View>: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    private let spacing: CGFloat
    private let leading: Leading
    private let trailing: Trailing

    init(spacing: CGFloat = 14, @ViewBuilder leading: () -> Leading, @ViewBuilder trailing: () -> Trailing) {
        self.spacing = spacing
        self.leading = leading()
        self.trailing = trailing()
    }

    var body: some View {
        let layout = sizeClass == .regular
            ? AnyLayout(HStackLayout(alignment: .top, spacing: 16))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: spacing))
        layout {
            VStack(alignment: .leading, spacing: spacing) { leading }
                .frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .leading, spacing: spacing) { trailing }
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

extension View {
    /// Keeps forms and long text at a comfortable line length on the wide inner display; no change
    /// on compact width.
    func readableWidth(_ maxWidth: CGFloat = 720) -> some View {
        modifier(ReadableWidth(maxWidth: maxWidth))
    }
}

private struct ReadableWidth: ViewModifier {
    @Environment(\.horizontalSizeClass) private var sizeClass
    let maxWidth: CGFloat

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: sizeClass == .regular ? maxWidth : .infinity)
            .frame(maxWidth: .infinity)
    }
}
