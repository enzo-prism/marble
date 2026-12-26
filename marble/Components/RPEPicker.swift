import SwiftUI

struct RPEPicker: View {
    @Binding var value: Int
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .subheadline) private var cellWidth: CGFloat = 44
    @State private var showAll = false

    @Environment(\.colorScheme) private var colorScheme

    private let quickRange = Array(6...10)
    private let fullRange = Array(1...10)

    private var columns: [GridItem] {
        if typeSize.isAccessibilitySize {
            return [GridItem(.adaptive(minimum: cellWidth), spacing: MarbleSpacing.xs)]
        }
        return Array(repeating: GridItem(.flexible(minimum: 44), spacing: MarbleSpacing.xs), count: 5)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.xs) {
            Text("Effort (optional RPE)")
                .font(MarbleTypography.sectionTitle)
                .foregroundStyle(Theme.primaryTextColor(for: colorScheme))

            LazyVGrid(columns: columns, alignment: .leading, spacing: MarbleSpacing.xs) {
                ForEach(showAll ? fullRange : quickRange, id: \.self) { rating in
                    Button {
                        value = value == rating ? 0 : rating
                        MarbleHaptics.selection()
                    } label: {
                        MetricChoice(title: "\(rating)", selected: value == rating, expands: true)
                    }
                    .buttonStyle(MarblePressStyle())
                    .accessibilityIdentifier("RPEPicker.\(rating)")
                    .accessibilityLabel("RPE \(rating)")
                }
            }

            Button {
                showAll.toggle()
            } label: {
                MarbleChipLabel(title: showAll ? "Show 6-10" : "Show 1-10", isSelected: false, isDisabled: false, isExpanded: false)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("RPEPicker.Toggle")
        }
        .accessibilityElement(children: .contain)
    }
}
