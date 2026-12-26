import SwiftUI

nonisolated enum MarbleSpacing {
    static let xxxs: CGFloat = 4
    static let xxs: CGFloat = 6
    static let xs: CGFloat = 8
    static let s: CGFloat = 12
    static let m: CGFloat = 16
    static let l: CGFloat = 20
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32
}

enum MarbleCornerRadius {
    static let small: CGFloat = 8
    static let medium: CGFloat = 10
    static let large: CGFloat = 14
}

enum MarbleLayout {
    static let minimumTouchTarget: CGFloat = 44
    static let pagePadding: CGFloat = MarbleSpacing.m
    static let formMaxWidth: CGFloat = 680
    static let dashboardMaxWidth: CGFloat = 900
    static let rowInsets = EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16)
    static let rowIconSize: CGFloat = 26
    static let rowSpacing: CGFloat = MarbleSpacing.s
    static let rowInnerSpacing: CGFloat = MarbleSpacing.xxs
    static let chipMinHeight: CGFloat = 44
    static let quickLogCircleSize: CGFloat = 52
}

/// The iOS system face (SF Pro) uses the user's Dynamic Type and Bold Text
/// settings. Move content down one role without shrinking captions or controls.
enum MarbleTypography {
    static let hero = Font.title.weight(.semibold)
    static let screenTitle = Font.title3.weight(.semibold)
    static let heading = Font.headline
    static let body = Font.subheadline
    static let sectionTitle = body.weight(.semibold)
    static let rowTitle = body.weight(.medium)
    /// The two things read mid-set: what the exercise is, and the numbers.
    static let exerciseName = Font.body.weight(.semibold)
    static let numeral = Font.title2.weight(.semibold)
    static let setValue = Font.body.weight(.medium).monospacedDigit()
    static let rowSubtitle = Font.footnote
    static let caption = Font.caption
    static let rowMeta = caption
    static let emptyTitle = heading
    static let emptyMessage = body
    static let chip = body.weight(.medium)
    static let button = body.weight(.semibold)
    static let smallLabel = Font.caption2.weight(.medium)
}
