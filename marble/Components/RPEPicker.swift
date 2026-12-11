import SwiftUI

struct RPEPicker: View {
    @Binding var value: Int
    @State private var showAll = false

    @Environment(\.colorScheme) private var colorScheme

    private let quickRange = Array(6...10)
    private let fullRange = Array(1...10)

    var body: some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.xs) {
            Text("Effort (optional RPE)")
                .font(MarbleTypography.sectionTitle)
                .foregroundStyle(Theme.primaryTextColor(for: colorScheme))

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: MarbleSpacing.xs), count: 5), spacing: MarbleSpacing.xs) {
                ForEach(showAll ? fullRange : quickRange, id: \.self) { rating in
                    Button {
                        value = value == rating ? 0 : rating
                    } label: {
                        MarbleChipLabel(title: "\(rating)", isSelected: value == rating, isDisabled: false, isExpanded: true)
                    }
                    .buttonStyle(.plain)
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
    }
}
