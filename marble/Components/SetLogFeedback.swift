import SwiftUI

/// Capture values at commit time. A plan can immediately advance to another
/// exercise and Undo can invalidate the SwiftData object while this is visible.
struct LoggedSet: Identifiable {
    let id: UUID
    let performance: String
    let personalRecord: Bool

    init(_ entry: SetEntry, detail: SprintRepDetail? = nil, personalRecord: Bool = false) {
        id = entry.id
        performance = SetRowView.performanceText(entry, sprintDetail: detail)
        self.personalRecord = personalRecord
    }

    var title: String { personalRecord ? "Personal record" : "Set logged" }
    var message: String { "\(title) · \(performance)" }
}

@Observable @MainActor
final class SetLogFeedback {
    private(set) var latest: LoggedSet?
    private(set) var confirming = false
    @ObservationIgnored private var undoAction: (() -> Void)?
    var canUndo: Bool { latest != nil && undoAction != nil }

    /// The same gate covers taps on alternate save controls and the next
    /// guided target. It doesn't lock the fields or depend on workout dates.
    func confirm(_ set: LoggedSet, finalTarget: Bool = false, undo: (() -> Void)? = nil) {
        undoAction = undo
        latest = set
        confirming = true
        if set.personalRecord || finalTarget {
            MarbleHaptics.success()
        } else {
            MarbleHaptics.loggedSet()
        }
        AccessibilityNotification.Announcement(set.message).post()
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(600))
            guard self?.latest?.id == set.id else { return }
            self?.confirming = false
        }
    }

    func undo() {
        let action = undoAction
        clear()
        action?()
    }

    func clear() {
        undoAction = nil
        latest = nil
        confirming = false
    }
}

/// The mark settles into the receipt. Its ring doesn't occupy any layout
/// space, and reduced motion gets the same check and summary immediately.
struct SetLogMark: View {
    let record: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var settled = false

    var body: some View {
        Image(systemName: record ? "trophy.fill" : "checkmark.circle.fill")
            .font(.title2)
            .scaleEffect(settled || reduceMotion ? 1 : 0.55)
            .animation(reduceMotion ? nil : .spring(duration: 0.42, bounce: 0.36), value: settled)
            .background {
                if !reduceMotion {
                    Circle()
                        .stroke(lineWidth: 1.5)
                        .scaleEffect(settled ? 1.9 : 0.8)
                        .opacity(settled ? 0 : 0.6)
                        .animation(.easeOut(duration: 0.48), value: settled)
                }
            }
            .onAppear { settled = true }
            .accessibilityHidden(true)
    }
}

struct SetLogNotice: View {
    let feedback: SetLogFeedback
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        if let set = feedback.latest {
            HStack(spacing: MarbleSpacing.s) {
                SetLogMark(record: set.personalRecord).id(set.id)
                MetricSummaryText(set.message)
                    .font(MarbleTypography.rowTitle)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("SetLog.Notice")
                if feedback.canUndo {
                    Button {
                        feedback.undo()
                    } label: {
                        Text("Undo")
                            .font(MarbleTypography.button)
                            .padding(.horizontal, MarbleSpacing.s)
                            .frame(minHeight: 34)
                            .background(Theme.backgroundColor(for: colorScheme).opacity(0.16), in: Capsule())
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(MarblePressStyle())
                    .accessibilityIdentifier("SetLog.Undo")
                }
            }
            .padding(.horizontal, MarbleSpacing.m)
            .padding(.vertical, MarbleSpacing.s)
            .foregroundStyle(Theme.backgroundColor(for: colorScheme))
            .background(.primary, in: .rect(cornerRadius: 16))
            .padding()
            .allowsHitTesting(feedback.canUndo)
            .task(id: set.id) {
                do { try await Task.sleep(for: .seconds(feedback.canUndo ? 6 : 2)) } catch { return }
                if feedback.latest?.id == set.id { feedback.clear() }
            }
        }
    }
}
