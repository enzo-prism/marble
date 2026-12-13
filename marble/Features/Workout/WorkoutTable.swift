import Foundation

/// The plan boundary is deliberately distinct from a completed-workout export.
/// No model inference, no partially accepted rows, no implicit load unit.
nonisolated enum WorkoutTable {
    static let prompt = """
    Format this workout for Marble. Return only one plain-text code block. First line: Marble: Workout name. Then one line per exercise or change in target, in training order. Use exactly these five fields separated by | and no column headings:
    Exercise name | sets x reps | weight in lb or kg or BW | rest in seconds with s | coaching cue
    Example:
    Marble: Lower body
    Front squat | 1x5 | 45 lb | 60s | Warm-up
    Front squat | 3x3 | 145 lb | 180s | Elbows up
    Use exact targets. Repeat the name for warm-ups or changing weights. Optional target effort belongs in the cue as RPE 7. No extra lines or pipes inside fields.
    """

    struct Issue: LocalizedError {
        let line: Int
        let problem: String
        var errorDescription: String? { "Line \(line) · \(problem)" }
    }

    private static func clean(_ text: String) -> String {
        text.replacingOccurrences(of: "**", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func columns(_ line: String) -> [String] {
        let separator = line.contains("|") ? "|" : "\t"
        let row = line.trimmingCharacters(in: CharacterSet(charactersIn: "|"))
        return row.components(separatedBy: separator).map(clean)
    }

    private static func isHeader(_ line: String) -> Bool {
        let fields = columns(line.lowercased())
        return fields.count >= 4 && fields[0] == "exercise" &&
            fields[1].contains("set") && fields[1].contains("rep") && fields[3].contains("rest")
    }

    static func recognizes(_ text: String) -> Bool {
        for part in text.prefix(2048).split(whereSeparator: \.isNewline).prefix(5) {
            let line = clean(String(part))
            if line.lowercased().hasPrefix("marble:") || isHeader(line) { return true }
        }
        // A system text paste can append a plan below a long journal note.
        // Keep that mixed input away from completed-workout import as well.
        return text.contains("|") && text.range(of: "marble:", options: .caseInsensitive) != nil
    }

    static func parse(_ text: String) throws -> ParsedWorkoutDraft {
        guard text.utf8.count <= 128_000 else { throw Issue(line: 1, problem: "Paste one shorter workout at a time.") }
        var title = ""
        var exercises: [ParsedExerciseDraft] = []
        var total = 0
        var headerSeen = false
        for (offset, raw) in text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).enumerated() {
            let line = clean(String(raw))
            func issue(_ message: String) -> Issue { Issue(line: offset + 1, problem: message) }
            if line.isEmpty || ["```", "```txt", "```text", "```markdown", "```plaintext"].contains(line.lowercased()) { continue }
            if exercises.isEmpty && !headerSeen {
                if isHeader(line) { headerSeen = true; continue }
                if title.isEmpty && !line.contains("|") && !line.contains("\t") {
                    title = clean(line.lowercased().hasPrefix("marble:") ? String(line.dropFirst(7))
                        : line.trimmingCharacters(in: CharacterSet(charactersIn: "#")))
                    guard !title.isEmpty, title.count <= 160 else { throw issue("Give this workout a short title.") }
                    continue
                }
            }
            let fields = columns(line)
            if headerSeen && exercises.isEmpty && fields.allSatisfy({ $0.wholeMatch(of: /:?-{2,}:?/) != nil }) { continue }
            guard (4...5).contains(fields.count), !fields[0].isEmpty, fields[0].count <= 160 else {
                throw issue("Use Exercise | Sets x reps | Weight | Rest | Cue.")
            }
            guard let count = fields[1].lowercased().wholeMatch(of: /([0-9]+)\s*[×x]\s*([0-9]+)/),
                  let sets = Int(count.1), let reps = Int(count.2), (1...100).contains(sets),
                  (1...100_000).contains(reps), total + sets <= 500 else {
                throw issue("Use sets × reps, e.g. 3×5. Limit each row to 100 sets and each workout to 500.")
            }
            total += sets
            var cues: [String] = []
            var weight: Double?
            var unit: WeightUnit = .lb
            let load = fields[2].lowercased()
            if !["bw", "bodyweight", "body weight"].contains(load) {
                guard let match = load.wholeMatch(of: /([0-9]+(?:\.[0-9]+)?)(?:\s*[-–—]\s*([0-9]+(?:\.[0-9]+)?))?\s*(lbs?|kgs?)(?:\s+initially)?/),
                      let low = Double(match.1), (0...1_000_000).contains(low) else {
                    throw issue("Specify a load such as 155 lb, 60 kg or BW. Convert percentages to weights first.")
                }
                weight = low
                unit = match.3.hasPrefix("kg") ? .kg : .lb
                if let high = match.2 {
                    guard let upper = Double(high), (low...1_000_000).contains(upper) else { throw issue("Check the weight range.") }
                    cues.append("Range \(fields[2])")
                }
            }
            guard let rest = fields[3].lowercased().wholeMatch(of: /([0-9]+)(?:\s*[-–—]\s*([0-9]+))?\s*(s|sec|secs|seconds?|m|min|mins|minutes?)/),
                  let low = Int(rest.1), let high = Int(rest.2 ?? rest.1),
                  (0...86_400).contains(high), low <= high else { throw issue("Use rest like 90s or 3 min.") }
            let scale = rest.3.hasPrefix("m") ? 60 : 1
            guard high * scale <= 86_400 else { throw issue("Rest cannot exceed one day.") }
            if rest.2 != nil { cues.append("Rest \(fields[3])") }
            if fields.count == 5 && !fields[4].isEmpty { cues.append(fields[4]) }
            let note = cues.joined(separator: " · ")
            guard note.count <= 600 else { throw issue("Keep the cue under 600 characters.") }
            if exercises.last?.name != fields[0] {
                exercises.append(ParsedExerciseDraft(name: fields[0]))
            }
            for _ in 0..<sets {
                exercises[exercises.count - 1].sets.append(ParsedSetDraft(
                    weight: weight, weightUnit: unit, reps: reps, restSeconds: low * scale,
                    notes: note.isEmpty ? nil : note))
            }
        }
        guard let first = exercises.first else { throw Issue(line: 1, problem: "Add at least one exercise to this plan.") }
        return ParsedWorkoutDraft(title: title.isEmpty ? first.name : title, exercises: exercises)
    }
}
