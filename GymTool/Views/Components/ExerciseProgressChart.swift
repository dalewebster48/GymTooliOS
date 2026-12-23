import Charts
import SwiftUI

/// Weight over time for one exercise. Every set is its own dot with its reps
/// written inside; a day's sets run left to right in the order performed.
/// Scrolls sideways through older days, starting at the latest.
struct ExerciseProgressChart: View {
    let progress: ExerciseProgress

    // Scaled with the text so the reps always fit their dot.
    @ScaledMetric(relativeTo: .body) private var dotSize = 32.0
    @ScaledMetric(relativeTo: .body) private var weightLabelWidth = 48.0
    @ScaledMetric(relativeTo: .body) private var plotHeight = 260.0

    /// Clear space between neighbouring dots.
    private let dotSpacing = 3.0
    /// Measured in dots. Must stay under the narrowest day's slot.
    private let dateLabelWidth = 2.2

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Weight (kg) · reps in each dot")
                .font(.body)
                .foregroundStyle(Theme.primaryText)

            GeometryReader { geometry in
                chart(visibleWidth: visibleWidth(in: geometry.size.width))
            }
            .frame(height: plotHeight)
        }
        // Past this size too little of the graph fits on screen to read a trend.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    /// How many dots fit across the plot at once.
    private func visibleWidth(in width: Double) -> Double {
        max((width - weightLabelWidth) / (dotSize + dotSpacing), 1)
    }

    private func chart(visibleWidth: Double) -> some View {
        Chart {
            ForEach(progress.days) { day in
                ForEach(day.points) { point in
                    PointMark(
                        x: .value("Date", point.position),
                        y: .value("Weight", point.weight)
                    )
                    .symbol { dot(reps: point.reps) }
                    .accessibilityLabel(day.date.formatted(date: .long, time: .omitted))
                    .accessibilityValue("\(point.reps) reps at \(point.weight.formattedWeight) kilograms")
                }
            }
        }
        .chartXScale(domain: 0...max(progress.width, visibleWidth))
        .chartYScale(domain: progress.weightRange)
        .chartXAxis {
            // Labels start at their mark, so each mark sits half a label left
            // of its day to centre the date under the dots.
            AxisMarks(values: progress.days.map { $0.center - dateLabelWidth / 2 }) { value in
                AxisValueLabel(collisionResolution: .disabled, horizontalSpacing: 0) {
                    if let day = progress.days[safe: value.index] {
                        Text(dateText(for: day.date))
                            .font(.body.weight(.medium))
                            .foregroundStyle(Theme.primaryText)
                            .multilineTextAlignment(.center)
                            .fixedSize()
                            .frame(width: dateLabelWidth * (dotSize + dotSpacing))
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: progress.weightTicks) { value in
                AxisGridLine()
                AxisValueLabel {
                    if let weight = value.as(Double.self) {
                        Text(weight.formattedWeight)
                            .font(.body.weight(.medium))
                            .foregroundStyle(Theme.primaryText)
                    }
                }
            }
        }
        .chartScrollableAxes(.horizontal)
        .chartXVisibleDomain(length: visibleWidth)
        .chartScrollPosition(initialX: max(progress.width - visibleWidth, 0))
        // The initial position is only read once, so a newly logged session
        // needs a fresh chart to be scrolled into view.
        .id(progress)
    }

    private func dot(reps: Int) -> some View {
        Text("\(reps)")
            .font(.body.bold())
            .minimumScaleFactor(0.6)
            .lineLimit(1)
            .foregroundStyle(Theme.onPrimaryAccent)
            .padding(2)
            .frame(width: dotSize, height: dotSize)
            .background(Theme.primaryAccent, in: Circle())
    }

    /// Adds the year only where leaving it off would be ambiguous.
    private func dateText(for date: Date) -> String {
        let day = date.formatted(.dateTime.day().month(.abbreviated))
        guard !Calendar.current.isDate(date, equalTo: .now, toGranularity: .year) else { return day }
        return "\(day)\n\(date.formatted(.dateTime.year()))"
    }
}
