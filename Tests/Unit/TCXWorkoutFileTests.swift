import SwiftData
import XCTest
@testable import marble

@MainActor
final class TCXWorkoutFileTests: MarbleTestCase {
    private let lap = """
        <Lap StartTime="2026-06-02T10:30:00Z"><TotalTimeSeconds>600</TotalTimeSeconds>
        <DistanceMeters>2000</DistanceMeters><Calories>100</Calories>
        <AverageHeartRateBpm><Value>130</Value></AverageHeartRateBpm>
        <MaximumHeartRateBpm><Value>155</Value></MaximumHeartRateBpm>
        <Track><Trackpoint><DistanceMeters>1900</DistanceMeters></Trackpoint></Track></Lap>
        """

    private func export(_ laps: String) -> Data {
        Data("""
        <TrainingCenterDatabase xmlns="http://www.garmin.com/xmlschemas/TrainingCenterDatabase/v2">
        <Activities><Activity Sport="Running"><Id>2026-06-02T10:30:00.000Z</Id>
        \(laps)</Activity></Activities></TrainingCenterDatabase>
        """.utf8)
    }

    func testMultiLapSummariesAndRepeatImport() async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).tcx")
        defer { try? FileManager.default.removeItem(at: url) }
        try export(lap + lap.replacingOccurrences(of: ">130<", with: ">140<")).write(to: url)
        let file = try await TCXWorkoutFile.read(url, source: .garminConnect)
        let record = try XCTUnwrap(file.records.first)
        XCTAssertEqual(record.kind, .running)
        XCTAssertEqual(record.distanceMeters, 4000)
        XCTAssertEqual(record.durationSeconds, 1200)
        XCTAssertEqual(record.averageHeartRate, 135)
        XCTAssertEqual(record.maxHeartRate, 155)
        XCTAssertEqual(record.calories, 200)
        let context = makeInMemoryContext()
        _ = try WorkoutImporter.importRecords([record], in: context)
        let renamed = try TCXWorkoutFile.decode(Data(contentsOf: url), filename: "renamed.tcx", source: .garminConnect)
        XCTAssertEqual(try WorkoutImporter.importRecords(renamed.records, in: context).skipped, 1)
        // A Strava export of the same run requires individual review.
        let strava = try TCXWorkoutFile.decode(Data(contentsOf: url), filename: "run.tcx", source: .strava)
        let review = ImportViewModel(providers: [strava])
        await review.fetch(.strava, into: context, lookbackDays: 0)
        XCTAssertEqual(review.states[.strava]?.possibleMatches, [record.externalID])
        review.toggleAllNew(in: .strava)
        XCTAssertTrue(review.selection.isEmpty)
        review.toggle(try XCTUnwrap(strava.records.first))
        XCTAssertEqual(review.selectedRecords().count, 1)
    }

    func testIncompleteExportsCannotProducePartialImports() {
        let data = export(lap)
        let truncated = Data(data.dropLast(8))
        for invalid in [truncated, export(""), Data("<Courses/>".utf8)] {
            XCTAssertThrowsError(try TCXWorkoutFile.decode(invalid, filename: "workout.tcx", source: .strava))
        }
    }
}
