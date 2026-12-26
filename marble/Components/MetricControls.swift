import SwiftUI

/// Measure digit and unit widths, including Bold Text. Distribute spare
/// space evenly across each row so the final preset always fits.
struct MetricGrid: Layout {
    var maximumColumns = 6
    var keepTogether = false
    private let gap = MarbleSpacing.xs

    private func grid(_ width: CGFloat?, _ subviews: Subviews) -> (size: CGSize, columns: Int, height: CGFloat) {
        guard !subviews.isEmpty else { return (.zero, 1, 0) }
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        let widest = max(44, ceil(sizes.map(\.width).max() ?? 0))
        let height = max(44, ceil(sizes.map(\.height).max() ?? 0))
        let count = subviews.count
        let limit = min(maximumColumns, count)
        let idealWidth = CGFloat(limit) * (widest + gap) - gap
        let available = width.flatMap { $0.isFinite ? max(0, $0) : nil } ?? idealWidth
        let capacity = max(1, Int((min(available, idealWidth) + gap) / (widest + gap)))
        let rows = keepTogether && capacity < count ? count : (count + capacity - 1) / capacity
        let columns = (count + rows - 1) / rows
        return (CGSize(width: available, height: CGFloat(rows) * (height + gap) - gap), columns, height)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        grid(proposal.width, subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let (_, columns, height) = grid(bounds.width, subviews)
        for (index, view) in subviews.enumerated() {
            let row = index / columns
            let count = min(columns, subviews.count - row * columns)
            let width = max(0, (bounds.width + gap) / CGFloat(count) - gap)
            let point = CGPoint(x: bounds.minX + CGFloat(index % columns) * (width + gap),
                                y: bounds.minY + CGFloat(row) * (height + gap))
            view.place(at: point, anchor: .topLeading, proposal: ProposedViewSize(width: width, height: height))
        }
    }
}

/// The visible unit and its disclosure arrow form one inseparable menu target.
struct MetricMenuLabel: View {
    let value: String
    var expands = false
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(spacing: MarbleSpacing.xs) {
            Text(value)
                .font(.body.weight(.medium).monospacedDigit())
            Image(systemName: "chevron.down")
                .font(.caption2.weight(.bold))
                .foregroundStyle(Theme.secondaryTextColor(for: scheme))
        }
        .fixedSize()
        .foregroundStyle(Theme.primaryTextColor(for: scheme))
        .padding(.horizontal, MarbleSpacing.s)
        .padding(.vertical, MarbleSpacing.xs)
        .frame(minWidth: 44, maxWidth: expands ? .infinity : nil, minHeight: 44)
        .background(Theme.controlFillColor(for: scheme), in: .rect(cornerRadius: MarbleCornerRadius.medium))
        .contentShape(Rectangle())
    }
}

struct DistanceInput: View {
    @Binding var distance: Double?
    @Binding var unit: DistanceUnit
    let fieldID: String
    let unitID: String
    var title = "Distance"

    var body: some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.xs) {
            Text(title)
                .font(MarbleTypography.rowTitle)
                .accessibilityHidden(true)
            HStack(spacing: MarbleSpacing.s) {
                OptionalNumberField(title: "0", formatter: Formatters.distance, value: $distance,
                                    accessibilityIdentifier: fieldID, valueFont: MarbleTypography.setValue)
                    .accessibilityLabel(Text(title))
                Menu {
                    Picker("Distance unit", selection: $unit) {
                        ForEach(DistanceUnit.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                    .pickerStyle(.inline)
                } label: {
                    MetricMenuLabel(value: unit.symbol)
                }
                .buttonStyle(.plain)
                .fixedSize()
                .accessibilityLabel("Distance unit")
                .accessibilityValue(unit.title)
                .accessibilityIdentifier(unitID)
            }
        }
    }
}

/// Decimal sprint times use a full-width field when the label and a usable
/// editing width can't sit side by side.
struct SprintSecondsInput: View {
    let title: String
    @Binding var seconds: Double?
    let identifier: String
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .body) private var inputWidth = 108.0

    var body: some View {
        let stacked = typeSize >= .xxLarge
        let layout = stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: MarbleSpacing.xs))
            : AnyLayout(HStackLayout(spacing: MarbleSpacing.s))
        layout {
            Text(title)
                .font(MarbleTypography.rowTitle)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityHidden(true)
            HStack(spacing: MarbleSpacing.xs) {
                OptionalNumberField(title: "0.0", formatter: Formatters.sprintSeconds,
                                    value: $seconds, accessibilityIdentifier: identifier,
                                    valueFont: MarbleTypography.setValue)
                    .accessibilityLabel("\(title) in seconds")
                    .frame(width: stacked ? nil : inputWidth)
                Text("sec")
                    .font(MarbleTypography.rowSubtitle)
                    .fixedSize()
                    .accessibilityHidden(true)
            }
        }
    }
}

/// Prefer one line. If it won't fit, wrap between measurements without
/// leaving a separator or a unit alone on the next line.
struct MetricSummaryText: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            Text(text).fixedSize()
            Text(Self.multiline(text))
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityLabel(Text(text))
    }

    static func multiline(_ text: String) -> String {
        text.replacingOccurrences(of: " · ", with: "\n")
            .replacingOccurrences(of: #"(?<=\d) (?=(?:kg|lb|reps?|m|km|mi|ft|yd|sec)\b)"#,
                                  with: "\u{00a0}", options: .regularExpression)
    }
}
