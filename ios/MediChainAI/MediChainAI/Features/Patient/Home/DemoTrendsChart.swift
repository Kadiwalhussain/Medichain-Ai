import SwiftUI

struct DemoTrendsChart: View {
    var readings: [HealthReading] = DemoHealth.trends
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        MCCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Demo trends")
                        .font(MCTypography.headline)
                    Spacer()
                    MCBadge(title: "Demo", tone: .warning)
                }
                Text("Bundled mock home readings — blood pressure & fasting glucose. Not clinical device data.")
                    .font(MCTypography.footnote)
                    .foregroundStyle(.secondary)
                chart
                legend
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Demo trends. Systolic, diastolic, and glucose over twelve weeks. Not clinical device data.")
    }

    private var chart: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height = geo.size.height
            let maxY = 140.0
            let minY = 60.0
            ZStack {
                grid(height: height)
                line(values: readings.map(\.systolic), color: MCPalette.primaryLight, width: width, height: height, minY: minY, maxY: maxY, dashed: false)
                line(values: readings.map(\.diastolic), color: MCPalette.primaryLight.opacity(0.55), width: width, height: height, minY: minY, maxY: maxY, dashed: true)
                line(values: readings.map(\.glucose), color: MCPalette.accentLight, width: width, height: height, minY: minY, maxY: maxY, dashed: false)
            }
        }
        .frame(height: 140)
    }

    private func grid(height: CGFloat) -> some View {
        VStack(spacing: 0) {
            ForEach(0..<4, id: \.self) { _ in
                Rectangle()
                    .fill(Color.primary.opacity(0.06))
                    .frame(height: 1)
                Spacer(minLength: 0)
            }
            Rectangle()
                .fill(Color.primary.opacity(0.06))
                .frame(height: 1)
        }
        .frame(height: height)
    }

    private func line(
        values: [Int],
        color: Color,
        width: CGFloat,
        height: CGFloat,
        minY: Double,
        maxY: Double,
        dashed: Bool
    ) -> some View {
        let points = values.enumerated().map { index, value in
            CGPoint(
                x: width * CGFloat(index) / CGFloat(max(values.count - 1, 1)),
                y: height * (1 - CGFloat((Double(value) - minY) / (maxY - minY)))
            )
        }
        return Path { path in
            guard let first = points.first else { return }
            path.move(to: first)
            for point in points.dropFirst() {
                path.addLine(to: point)
            }
        }
        .stroke(color, style: StrokeStyle(lineWidth: dashed ? 1.5 : 2, lineJoin: .round, dash: dashed ? [4, 4] : []))
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.4), value: values)
    }

    private var legend: some View {
        HStack(spacing: 14) {
            legendItem("Systolic", color: MCPalette.primaryLight)
            legendItem("Diastolic", color: MCPalette.primaryLight.opacity(0.55))
            legendItem("Glucose", color: MCPalette.accentLight)
        }
        .font(MCTypography.caption)
        .foregroundStyle(.secondary)
    }

    private func legendItem(_ title: String, color: Color) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(title)
        }
    }
}
