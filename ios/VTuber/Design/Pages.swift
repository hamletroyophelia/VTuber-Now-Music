import SwiftUI

/// The Cloud renderer has a single UI thread and a bounded per-frame budget.
/// Use a finite page there. Native LazyVStack can virtualize the full list.
enum Pages {
    #if os(iOS)
    static let size = Int.max
    static let rowPadding: CGFloat = 11
    #else
    static let size = 5
    static let rowPadding: CGFloat = 16
    #endif

    static func last(_ count: Int) -> Int { max(0, count - 1) / size }

    static func slice<T>(_ values: [T], page: Int) -> ArraySlice<T> {
        let index = min(max(0, page), last(values.count)) * size
        return values.dropFirst(index).prefix(size)
    }
}

struct PageLinks: View {
    let page: Int
    let count: Int
    let tint: Color
    let navigate: (Int) -> Void

    var body: some View {
        let last = Pages.last(count)
        let current = min(page, last)
        if last > 0 {
            HStack {
                Button { navigate(current - 1) } label: {
                    Text("上一页").actionLabel(minWidth: 70)
                }.disabled(current == 0)
                Spacer()
                Text("\(current + 1) / \(last + 1)").font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
                Spacer()
                Button { navigate(current + 1) } label: {
                    Text("下一页").actionLabel(minWidth: 70)
                }.disabled(current == last)
            }
            .font(.subheadline.weight(.semibold))
            .tint(tint).padding(.horizontal, 8)
        }
    }
}
