import Foundation

/// Everything logged against one exercise, laid out for its progress graph:
/// one group per calendar day, oldest first, with a day's sets side by side.
///
/// Days get a slot each rather than sitting on a true time scale. Sets are
/// often repeated at the same weight, and on a time scale those dots would
/// land on top of each other.
struct ExerciseProgress: Hashable {
    struct Day: Identifiable, Hashable {
        var id: Date { date }

        let date: Date
        /// Horizontal middle of the day's slot, measured in dots.
        let center: Double
        let points: [Point]
    }

    struct Point: Identifiable, Hashable {
        let id: String
        let reps: Int
        let weight: Double
        /// Horizontal middle of the dot, measured in dots.
        let position: Double
    }

    /// Room for a date label, even under a day with a single set.
    private static let minimumDayWidth = 2.5
    /// Empty space separating a day's dots from the next day's.
    private static let dayGap = 1.0

    let days: [Day]
    /// Full horizontal extent of the graph, measured in dots.
    let width: Double
    let weightTicks: [Double]
    let weightRange: ClosedRange<Double>

    /// Nil when there is nothing to draw.
    init?(recordings: [ExerciseRecording], calendar: Calendar = .current) {
        let recordingsByDay = Dictionary(
            grouping: recordings.filter { !$0.sets.isEmpty },
            by: { calendar.startOfDay(for: $0.performedAt) }
        )
        guard !recordingsByDay.isEmpty else { return nil }

        var days: [Day] = []
        var start = 0.0
        for (date, dayRecordings) in recordingsByDay.sorted(by: { $0.key < $1.key }) {
            let sets = dayRecordings
                .sorted { $0.performedAt < $1.performedAt }
                .flatMap(\.sets)
            let dayWidth = max(Double(sets.count) + Self.dayGap, Self.minimumDayWidth)
            let center = start + dayWidth / 2
            let firstPosition = center - Double(sets.count - 1) / 2
            days.append(
                Day(
                    date: date,
                    center: center,
                    points: sets.enumerated().map { index, set in
                        Point(
                            id: set.id,
                            reps: set.reps,
                            weight: set.weight,
                            position: firstPosition + Double(index)
                        )
                    }
                )
            )
            start += dayWidth
        }
        self.days = days
        width = start

        let weights = days.flatMap(\.points).map(\.weight)
        let lowest = weights.min() ?? 0
        let highest = weights.max() ?? 0
        let step = Self.tickStep(span: highest - lowest)
        let firstTick = max(0, (lowest / step).rounded(.down) * step)
        // Always at least two ticks, so a flat history still has a scale.
        let lastTick = max((highest / step).rounded(.up) * step, firstTick + step)
        weightTicks = Array(stride(from: firstTick, through: lastTick + step / 2, by: step))
        // Padded so dots on the outermost ticks aren't cut in half.
        let padding = (lastTick - firstTick) * 0.12
        weightRange = (firstTick - padding)...(lastTick + padding)
    }

    /// The smallest round step that keeps the scale to a handful of labels.
    private static func tickStep(span: Double) -> Double {
        let steps: [Double] = [2.5, 5, 10, 20, 25, 50, 100, 200, 250, 500]
        return steps.first { span / $0 <= 4 } ?? (span / 4).rounded(.up)
    }
}
