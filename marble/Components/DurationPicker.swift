import SwiftUI

struct DurationPicker: View {
    @Binding var durationSeconds: Int?
    let identifierPrefix: String

    init(durationSeconds: Binding<Int?>, identifierPrefix: String = "DurationPicker") {
        _durationSeconds = durationSeconds
        self.identifierPrefix = identifierPrefix
    }

    var body: some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.xs) {
            Text("Duration")
                .font(MarbleTypography.rowTitle)
                .accessibilityHidden(true)
            MetricGrid(keepTogether: true) {
                component("Hours", suffix: "h", values: 0...12, selection: hoursBinding)
                component("Minutes", suffix: "m", values: 0...59, selection: minutesBinding)
                component("Seconds", suffix: "s", values: 0...59, selection: secondsBinding)
            }
        }
    }

    private func component(_ name: String, suffix: String, values: ClosedRange<Int>, selection: Binding<Int>) -> some View {
        Menu {
            Picker(name, selection: selection) {
                ForEach(values, id: \.self) { value in
                    Text("\(value)\(suffix)").tag(value)
                }
            }
            .pickerStyle(.inline)
        } label: {
            MetricMenuLabel(value: "\(selection.wrappedValue)\(suffix)", expands: true)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(name))
        .accessibilityValue(Text("\(selection.wrappedValue)"))
        .accessibilityIdentifier("\(identifierPrefix).\(name)")
    }

    private var hoursBinding: Binding<Int> {
        Binding(
            get: { (durationSeconds ?? 0) / 3600 },
            set: { newValue in
                let belowHours = (durationSeconds ?? 0) % 3600
                durationSeconds = (newValue * 3600) + belowHours
            }
        )
    }

    private var minutesBinding: Binding<Int> {
        Binding(
            get: { ((durationSeconds ?? 0) % 3600) / 60 },
            set: { newValue in
                let hours = (durationSeconds ?? 0) / 3600
                let seconds = (durationSeconds ?? 0) % 60
                durationSeconds = (hours * 3600) + (newValue * 60) + seconds
            }
        )
    }

    private var secondsBinding: Binding<Int> {
        Binding(
            get: { (durationSeconds ?? 0) % 60 },
            set: { newValue in
                let wholeMinutes = (durationSeconds ?? 0) / 60
                durationSeconds = (wholeMinutes * 60) + newValue
            }
        )
    }
}
