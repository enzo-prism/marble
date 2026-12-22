import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

struct WorkoutLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutActivityAttributes.self) { context in
            WorkoutActivityCard(context: context)
                .activityBackgroundTint(.black)
                .activitySystemActionForegroundColor(.white)
                .widgetURL(MarbleURLs.url("workout"))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.bottom) {
                    WorkoutActivityCard(context: context)
                }
            } compactLeading: {
                Image(systemName: "figure.strengthtraining.traditional")
            } compactTrailing: {
                if let end = context.state.restEndsAt, end > .now, !context.isStale {
                    Text(timerInterval: min(.now, end)...end, countsDown: true)
                        .monospacedDigit().frame(width: 46)
                } else if let cue = context.state.cue, !cue.finished {
                    Text("\(cue.position + 1)/\(cue.total)").monospacedDigit().accessibilityLabel(cue.progress)
                } else {
                    Text("\(context.state.setCount)").monospacedDigit().accessibilityLabel("\(context.state.setCount) sets")
                }
            } minimal: { Image(systemName: "figure.strengthtraining.traditional") }
            .widgetURL(MarbleURLs.url("workout"))
        }
        .supplementalActivityFamilies([.small])
    }
}

private struct WorkoutActivityCard: View {
    let context: ActivityViewContext<WorkoutActivityAttributes>
    @Environment(\.activityFamily) private var family
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.redactionReasons) private var redaction
    private var sessionID: UUID { context.attributes.sessionID }

    var body: some View {
        let state = context.state
        let cue = state.cue
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                if let cue { Text(cue.finished ? "Plan complete" : cue.progress) }
                else { Text(state.title).privacySensitive() }
                Spacer(minLength: 4)
                if let end = state.restEndsAt, end > .now, !context.isStale {
                    Text("Rest")
                    Text(timerInterval: min(.now, end)...end, countsDown: true)
                        .multilineTextAlignment(.trailing).frame(maxWidth: 72)
                } else {
                    Text(context.attributes.startedAt, style: .timer)
                        .multilineTextAlignment(.trailing).frame(maxWidth: 92).accessibilityLabel("Workout elapsed time")
                }
            }
            .font(.subheadline.monospacedDigit()).lineLimit(1)
            if state.expired(isStale: context.isStale, now: .now) {
                Text("Open Marble to update").font(.headline)
            } else {
                if let cue, !cue.finished {
                    Text("Next · " + cue.next).font(.headline).lineLimit(2).privacySensitive()
                } else if let cue, cue.finished {
                    Text(cue.skipped > 0 ? "\(state.setCount) logged · \(cue.skipped) skipped" : "\(state.setCount) logged")
                        .font(.headline).lineLimit(2)
                } else if let exercise = state.exerciseName {
                    Text("\(exercise) · \(state.setCount) logged").font(.headline).lineLimit(1).privacySensitive()
                } else {
                    Text(cue == nil ? "Ready for your first set" : "No sets logged").font(.subheadline)
                }
                if family != .small {
                    if let cue, let last = cue.last, !cue.finished, size <= .large {
                        Text("Last · " + last).font(.caption).lineLimit(1).privacySensitive()
                    }
                    if let end = state.restEndsAt, end > .now, !context.isStale {
                        HStack {
                            Button(intent: WorkoutRestActivityIntent(session: sessionID, deadline: end, extend: true)) { Text("+30s").frame(minWidth: 44, minHeight: 44) }
                                .accessibilityLabel("Add 30 seconds").accessibilityIdentifier("WorkoutActivity.ExtendRest")
                            Button(intent: WorkoutRestActivityIntent(session: sessionID, deadline: end, extend: false)) { Text("End Rest").frame(minHeight: 44) }
                                .accessibilityIdentifier("WorkoutActivity.EndRest")
                            if let cue { undoButton(cue) }
                        }
                    } else if let cue, !redaction.contains(.privacy) {
                        HStack {
                            if let target = cue.targetID, let revision = cue.revision, cue.allowsQuickLog {
                                Button(intent: PlannedSetActivityIntent(session: sessionID, target: target, revision: revision, undo: false)) {
                                    ViewThatFits(in: .horizontal) {
                                        Text("Log " + (cue.metrics ?? "set")).fixedSize()
                                        Text("Log set").fixedSize()
                                    }.frame(minHeight: 44)
                                }
                                .privacySensitive()
                                .accessibilityLabel("Log " + cue.next).accessibilityIdentifier("WorkoutActivity.Log")
                            }
                            if let target = cue.targetID {
                                Link(destination: MarbleURLs.url("workout/\(sessionID)/edit/\(target)")) {
                                    Image(systemName: "pencil").frame(width: 44, height: 44)
                                }.accessibilityLabel("Edit this set in Marble").accessibilityIdentifier("WorkoutActivity.Edit")
                            }
                            undoButton(cue)
                        }
                    }
                }
            }
        }
        .font(.subheadline)
        .foregroundStyle(.white)
        .tint(.white.opacity(0.22))
        .padding(10)
        .opacity(isLuminanceReduced ? 0.8 : 1)
    }

    @ViewBuilder private func undoButton(_ cue: WorkoutCue) -> some View {
        if let id = cue.undoID, let revision = cue.revision, !redaction.contains(.privacy) {
            Button(intent: PlannedSetActivityIntent(session: sessionID, target: id, revision: revision, undo: true)) {
                Image(systemName: "arrow.uturn.backward").frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityIdentifier("WorkoutActivity.Undo")
            .accessibilityLabel("Undo last confirmation")
        }
    }
}
