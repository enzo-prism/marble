import SwiftUI

struct ImportDetailSelection: Identifiable {
    let id = UUID()
    let details: ImportedWorkoutDetailView.Details
    /// Heart-rate series only makes sense for Apple Health workouts, where
    /// the window can be re-queried live.
    let loadsHeartRate: Bool
}

extension View {
    func importWorkoutDetails(_ detailSelection: Binding<ImportDetailSelection?>, healthProvider: HealthKitWorkoutProvider?) -> some View {
        self
            .sheet(item: detailSelection) { selection in
                NavigationStack {
                    ImportedWorkoutDetailView(
                        details: selection.details,
                        heartRateLoader: selection.loadsHeartRate ? { start, end in
                            await healthProvider?.heartRateSeries(start: start, end: end) ?? []
                        } : nil
                    )
                    .navigationTitle("Workout")
                    .navigationBarTitleDisplayMode(.inline)
                    .navigationBarGlassBackground()
                }
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .sheetGlassBackground()
            }
    }
}
