import SwiftUI

/// One segment per target. A pass leaves a thin dash, so advancing the
/// cursor doesn't visually award a full set. The adjacent text states totals.
struct SetProgressTrack: View {
    let position: Int
    let total: Int
    var skipped: Set<Int> = []
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if total > 24 {
                // Keep long plans legible without creating hundreds of views.
                ProgressView(value: Double(max(0, min(position, total))), total: Double(total))
                    .tint(.primary)
            } else {
                HStack(spacing: 4) {
                    ForEach(0..<max(0, total), id: \.self) { index in
                        let passed = index < position
                        Capsule()
                            .fill(.primary.opacity(passed ? 1 : 0.13))
                            .frame(height: passed && skipped.contains(index) ? 2 : 7)
                            .overlay {
                                if position == index {
                                    Capsule().strokeBorder(.primary, lineWidth: 1.3)
                                }
                            }
                    }
                }
            }
        }
        .frame(height: 8)
        .animation(reduceMotion ? nil : .snappy(duration: 0.28), value: position)
        .accessibilityHidden(true)
    }
}
