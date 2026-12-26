import SwiftUI
import SwiftData

/// The in-app rest countdown, shown as a tab-bar bottom accessory while a rest
/// timer runs. Mirrors the Lock Screen Live Activity so the user never has to
/// leave the app mid-workout to see their rest. The system supplies the glass
/// capsule; content stays solid, monochrome, and one line tall.
struct RestTimerPillView: View {
    let rest: ActiveRest
    let onEnd: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(spacing: MarbleSpacing.s) {
            RestRing(rest: rest)

            if placement != .inline && !typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Resting")
                        .font(MarbleTypography.smallLabel)
                        .textCase(.uppercase)
                        .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    Text(rest.exerciseName)
                        .font(MarbleTypography.rowSubtitle.weight(.semibold))
                        .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                        .lineLimit(1)
                }
            }

            Spacer(minLength: MarbleSpacing.xs)

            countdown
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .frame(maxWidth: 92, alignment: .trailing)
                .font(MarbleTypography.rowTitle.monospacedDigit())
                .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                .lineLimit(1)

            if placement != .inline { ExtendRestButton(rest: rest) }
            Button {
                MarbleHaptics.lightImpact()
                onEnd()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("End Rest")
            .accessibilityIdentifier("RestPill.End")
        }
        .padding(.horizontal, MarbleSpacing.m)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("RestPill")
        .accessibilityLabel("Rest timer, \(rest.exerciseName)")
    }

    /// A self-updating countdown. The range's lower bound is clamped so a render
    /// after the rest has elapsed can't form an invalid (lower > upper) range.
    private var countdown: some View {
        Text(timerInterval: min(Date.now, rest.endsAt)...rest.endsAt, countsDown: true)
            .multilineTextAlignment(.trailing)
    }
}

/// Now-playing chrome for an active workout when rest is not running.
/// Tapping it opens the secondary active-workout sheet. Rest always wins.
struct SessionAccessoryView: View {
    let session: WorkoutSession
    let onOpen: () -> Void

    var rest: ActiveRest? = nil
    var onEnd: (() -> Void)? = nil
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.modelContext) private var context

    var body: some View {
        let cue = GuidedWorkout.cue(for: session, in: context)
        let title = cue?.next ?? session.title
        let progress = cue?.finished == false ? cue?.progress : nil
        let spoken = ["Resume workout", progress, title, rest == nil ? "Elapsed" : "Rest remaining"]
            .compactMap { $0 }.joined(separator: ", ")
        HStack(spacing: MarbleSpacing.xs) {
            Button(action: onOpen) {
                HStack(spacing: MarbleSpacing.s) {
                    if let rest {
                        RestRing(rest: rest)
                    } else {
                        Image(systemName: "figure.strengthtraining.traditional")
                            .font(.system(size: 17, weight: .semibold)).accessibilityHidden(true)
                    }
                    if typeSize.isAccessibilitySize || placement == .inline {
                        Text("Resume").font(.body.weight(.semibold)).dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    } else {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(progress ?? (rest != nil ? "Resting" : "Training"))
                                .font(MarbleTypography.smallLabel)
                            Text(title).font(MarbleTypography.rowSubtitle.weight(.semibold)).lineLimit(1)
                        }
                    }
                    Spacer(minLength: 2)
                    Group {
                        if let rest {
                            Text(timerInterval: min(Date.now, rest.endsAt)...rest.endsAt, countsDown: true)
                                .multilineTextAlignment(.trailing)
                        } else if typeSize.isAccessibilitySize {
                            Image(systemName: "chevron.right").accessibilityHidden(true)
                        } else if TestHooks.isAppStoreScreenshotting {
                            Text("48:12")
                        } else {
                            Text(session.startedAt, style: .timer).multilineTextAlignment(.trailing)
                        }
                    }
                    .font(MarbleTypography.rowTitle.monospacedDigit())
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .frame(maxWidth: 92, alignment: .trailing)
                    .lineLimit(1)
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
            }
            .accessibilityIdentifier("SessionPill")
            .accessibilityLabel(spoken)
            .accessibilityValue(rest.map { Text($0.endsAt, style: .timer) } ?? Text(session.startedAt, style: .timer))
            if let rest, let onEnd {
                if placement != .inline && !typeSize.isAccessibilitySize { ExtendRestButton(rest: rest) }
                Button {
                    MarbleHaptics.lightImpact()
                    onEnd()
                } label: {
                    Image(systemName: "xmark.circle.fill").frame(width: 44, height: 44)
                }.accessibilityLabel("End Rest").accessibilityIdentifier("RestPill.End")
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, MarbleSpacing.m)
        .foregroundStyle(.primary)
    }
}

extension View {
    /// Rest pill while a timer runs; otherwise the active-session pill.
    /// Skipped under UI testing unless `MARBLE_ENABLE_REST_PILL` is set — the
    /// accessory perturbs tab-bar hit targets for unrelated flows.
    @ViewBuilder
    func marbleSessionAccessory(
        rest: ActiveRest?,
        session: WorkoutSession?,
        onEndRest: @escaping () -> Void,
        onOpenSession: @escaping () -> Void
    ) -> some View {
        let showsRest = rest != nil
        let showsSession = rest == nil && session != nil
        let isEnabled = showsRest || showsSession

        if TestHooks.isUITesting && !TestHooks.enableRestPillInUITests {
            self
        } else if #available(iOS 26.1, *) {
            self.tabViewBottomAccessory(isEnabled: isEnabled) {
                if let session, let rest {
                    SessionAccessoryView(session: session, onOpen: onOpenSession, rest: rest, onEnd: onEndRest)
                } else if let rest {
                    RestTimerPillView(rest: rest, onEnd: onEndRest)
                } else if let session {
                    SessionAccessoryView(session: session, onOpen: onOpenSession)
                }
            }
        } else if let session, let rest {
            self.tabViewBottomAccessory {
                SessionAccessoryView(session: session, onOpen: onOpenSession, rest: rest, onEnd: onEndRest)
            }
        } else if let rest {
            self.tabViewBottomAccessory {
                RestTimerPillView(rest: rest, onEnd: onEndRest)
            }
        } else if let session {
            self.tabViewBottomAccessory {
                SessionAccessoryView(session: session, onOpen: onOpenSession)
            }
        } else {
            self
        }
    }

    @ViewBuilder
    func marbleRestPillAccessory(rest: ActiveRest?, onEnd: @escaping () -> Void) -> some View {
        marbleSessionAccessory(rest: rest, session: nil, onEndRest: onEnd, onOpenSession: {})
    }
}
