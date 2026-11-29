import Foundation

/// A local export can contain several activities. The review owns the parsed
/// summaries, so the security-scoped file can close before anything is saved.
nonisolated struct TCXWorkoutFile: WorkoutImportProvider, Identifiable, Hashable {
    let id = UUID()
    let source: ImportSource
    static func == (lhs: Self, rhs: Self) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    let filename: String
    let records: [WorkoutImportRecord]

    func authorizationStatus() async -> ImportAuthorizationStatus { .authorized }
    func authorize() async throws {}
    func fetchWorkouts(in range: ClosedRange<Date>?) async throws -> [WorkoutImportRecord] { records }

    @concurrent static func read(_ url: URL, source: ImportSource) async throws -> Self {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard url.pathExtension.lowercased() == "tcx" else { throw TCXError.unsupported }
        let limit = 32 * 1024 * 1024
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        let data = try handle.read(upToCount: limit + 1) ?? Data()
        guard data.count <= limit else { throw TCXError.tooLarge }
        return try decode(data, filename: url.lastPathComponent, source: source)
    }

    static func decode(_ data: Data, filename: String, source: ImportSource) throws -> Self {
        let delegate = TCXActivityReader(source: source)
        let parser = XMLParser(data: data)
        parser.shouldProcessNamespaces = true
        parser.shouldResolveExternalEntities = false
        parser.delegate = delegate
        guard parser.parse(), !delegate.records.isEmpty else { throw TCXError.invalid }
        return Self(source: source, filename: filename, records: delegate.records.sorted { $0.date > $1.date })
    }
}

private nonisolated enum TCXError: LocalizedError {
    case unsupported, tooLarge, invalid

    var errorDescription: String? {
        switch self {
        case .unsupported: "Choose a workout exported as a .tcx file."
        case .tooLarge: "This file is too large. Choose a TCX export under 32 MB."
        case .invalid: "Couldn’t read a completed activity. Export the activity as TCX and try again."
        }
    }
}

private nonisolated final class TCXActivityReader: NSObject, XMLParserDelegate {
    let source: ImportSource
    private(set) var records: [WorkoutImportRecord] = []
    private var seen = Set<String>()
    private var path: [String] = []
    private let activityPath = ["TrainingCenterDatabase", "Activities", "Activity"]
    private var value = ""
    private var sport = ""
    private var activityDate: Date?
    private var firstLapDate: Date?
    private var duration = 0.0
    private var meters = 0.0
    private var calories = 0.0
    private var maxHR = 0.0
    private var weightedHR = 0.0
    private var hrSeconds = 0.0
    private var lapDuration = 0.0
    private var lapHR = 0.0

    init(source: ImportSource) { self.source = source }

    func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?,
                qualifiedName: String?, attributes: [String: String]) {
        path.append(name)
        value = ""
        if path == activityPath {
            sport = attributes["Sport"] ?? "Other"
            activityDate = nil
            firstLapDate = nil
            duration = 0
            meters = 0
            calories = 0
            maxHR = 0
            weightedHR = 0
            hrSeconds = 0
        } else if path == activityPath + ["Lap"] {
            if firstLapDate == nil { firstLapDate = Self.date(attributes["StartTime"]) }
            lapDuration = 0
            lapHR = 0
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if value.count < 128 { value.append(contentsOf: string.prefix(128)) }
    }

    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        defer { path.removeLast(); value = "" }
        // Trackpoint distance is cumulative. Only lap summaries can be added.
        guard path.starts(with: activityPath), path.count <= 6 else { return }
        let field = value.trimmingCharacters(in: .whitespacesAndNewlines)
        let number = Double(field) ?? 0
        let amount = number.isFinite && (0...1_000_000_000).contains(number) ? number : 0
        switch Array(path.dropFirst(activityPath.count)) {
        case ["Id"]: activityDate = Self.date(field)
        case ["Lap", "TotalTimeSeconds"]: lapDuration = amount
        case ["Lap", "DistanceMeters"]: meters += amount
        case ["Lap", "Calories"]: calories += amount
        case ["Lap", "AverageHeartRateBpm", "Value"]: lapHR = amount
        case ["Lap", "MaximumHeartRateBpm", "Value"]: maxHR = max(maxHR, amount)
        case ["Lap"]:
            duration += lapDuration
            if lapHR > 0 { weightedHR += lapHR * lapDuration; hrSeconds += lapDuration }
        case []:
            guard let date = activityDate ?? firstLapDate, duration >= 0.5 else { parser.abortParsing(); return }
            let kind: ImportedActivityKind
            switch sport.lowercased() {
            case "running": kind = .running
            case "biking", "cycling": kind = .cycling
            default: kind = meters > 0 ? .otherCardio : .other
            }
            let key = "tcx-\(Int64((date.timeIntervalSince1970 * 1000).rounded()))-\(sport.lowercased())"
            guard seen.insert(key).inserted else { return }
            records.append(WorkoutImportRecord(
                source: source, externalID: key, date: date, title: kind.displayName, kind: kind,
                distanceMeters: meters >= 0.01 ? meters : nil, durationSeconds: Int(duration.rounded()),
                calories: calories > 0 ? calories : nil,
                averageHeartRate: hrSeconds > 0 ? weightedHR / hrSeconds : nil,
                maxHeartRate: maxHR > 0 ? maxHR : nil, sourceAppName: "TCX export"
            ))
        default: break
        }
    }

    private static func date(_ value: String?) -> Date? {
        guard let value else { return nil }
        return (try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(value))
            ?? (try? Date.ISO8601FormatStyle().parse(value))
    }
}
