import SwiftUI

/// Only this small arc redraws each second. A timer-style circular
/// ProgressView renders as an indeterminate spinner in the iOS sheet.
struct RestRing: View {
    let rest: ActiveRest
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if reduceMotion || rest.startedAt == nil {
                Image(systemName: "timer")
                    .font(.system(size: 18, weight: .semibold))
            } else {
                TimelineView(.periodic(from: .now, by: 1)) { tick in
                    let remaining = rest.fractionRemaining(at: tick.date) ?? 0
                    ZStack {
                        Circle().stroke(.primary.opacity(0.18), lineWidth: 3)
                        Circle()
                            .trim(from: 0, to: remaining)
                            .stroke(.primary, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                    }
                    .padding(2)
                }
            }
        }
        .frame(width: 24, height: 24)
        .accessibilityHidden(true)
    }
}

struct ExtendRestButton: View {
    let rest: ActiveRest

    var body: some View {
        Button {
            if RestActivityController.shared.extendIfCurrent(rest) {
                MarbleHaptics.lightImpact()
            }
        } label: {
            Text("+30s")
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .fixedSize()
                .padding(.horizontal, MarbleSpacing.xs)
                .frame(minWidth: 44, minHeight: 32)
                .background(.primary.opacity(0.09), in: Capsule())
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(MarblePressStyle())
        .accessibilityLabel("Add 30 seconds to rest")
        .accessibilityIdentifier("RestPill.Extend")
    }
}
