import SwiftUI
import UniformTypeIdentifiers

/// Attach the picker and its review destination to the screen, outside lazy List rows.
struct WorkoutFilePicker: ViewModifier {
    let route: WorkoutImportRoute
    @Binding var choosingFile: Bool
    @Binding var loading: Bool
    @Binding var error: String?
    @State private var file: TCXWorkoutFile?

    func body(content: Content) -> some View {
        content
            .fileImporter(isPresented: $choosingFile, allowedContentTypes: [UTType(filenameExtension: "tcx") ?? .data]) { result in
                Task {
                    loading = true
                    defer { loading = false }
                    do {
                        let url = try result.get()
                        error = nil
                        file = try await TCXWorkoutFile.read(url, source: route == .garmin ? .garminConnect : .strava)
                    } catch CocoaError.userCancelled {
                    } catch {
                        self.error = error.localizedDescription
                    }
                }
            }
            .navigationDestination(item: $file) { file in
                WorkoutSourceReview(route: route, provider: file)
            }
    }
}
