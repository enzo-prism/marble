import SwiftUI

/// First-run introduction: what Marble is and where the journal lives.
///
/// One screen on purpose. The weight unit is asked at the first weighted set
/// (`AddSetView`) and the weekly goal after the first finished workout
/// (`WeeklyGoalPrompt`), where each answer has an obvious use.
///
/// `ContentView` decides whether to show it (via `OnboardingGate`) and reacts to
/// `onFinish`.
struct OnboardingView: View {
    /// Called once the user finishes the last page. The caller is responsible
    /// for dismissing; `didCompleteOnboarding` is already written by then.
    let onFinish: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    init(onFinish: @escaping () -> Void) {
        self.onFinish = onFinish
    }

    var body: some View {
        ZStack {
            Theme.backgroundColor(for: colorScheme)
                .ignoresSafeArea()

            VStack(spacing: MarbleSpacing.l) {
                welcomePage
                startButton
                    .padding(.horizontal, MarbleLayout.pagePadding)
                    .padding(.bottom, MarbleSpacing.l)
            }
        }
        .interactiveDismissDisabled()
    }

    // MARK: - Page

    private var welcomePage: some View {
        pageLayout(
            symbol: "lock.shield",
            title: "Marble is yours alone",
            body: "Your journal is stored on this device. Workout parsing and dictation run on device. Siri, Apple Health, and sharing follow the privacy settings of Apple and the apps you choose.",
            detail: "Backups are files you export yourself, whenever you want one."
        )
    }

    // MARK: - Building blocks

    /// Symbol, headline, then supporting copy.
    /// Texts stay unclamped and vertically fixed so Dynamic Type can grow them
    /// without the accessibility audit flagging clipped lines.
    private func pageLayout(
        symbol: String,
        title: String,
        body copy: String,
        detail: String
    ) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MarbleSpacing.l) {
                Image(systemName: symbol)
                    .font(.system(size: 40, weight: .semibold))
                    .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: MarbleSpacing.s) {
                    Text(title)
                        .font(MarbleTypography.screenTitle)
                        .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(copy)
                        .font(MarbleTypography.body)
                        .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Text(detail)
                    .font(MarbleTypography.rowSubtitle)
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: MarbleSpacing.xxl)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, MarbleLayout.pagePadding)
            .padding(.top, MarbleSpacing.xxl)
        }
    }

    private var startButton: some View {
        Button {
            OnboardingGate.markComplete()
            MarbleHaptics.celebrate()
            onFinish()
        } label: {
            Text("Get Started")
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
        }
        .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true, prominence: .primary))
        .accessibilityIdentifier("Onboarding.Done")
    }
}

#Preview {
    OnboardingView(onFinish: {})
}
