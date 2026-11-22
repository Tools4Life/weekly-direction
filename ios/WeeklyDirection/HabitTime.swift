import SwiftUI

/// The habit editor's clock times all sit on one fixed day; these turn them into minutes since midnight and back.
enum DayClock {
    static func date(_ m: Int) -> Date { Rules.localDate("2026-01-01", String(format: "%02d:%02d", m / 60, m % 60))! }
    static func minutes(_ d: Date) -> Int {
        let c = Rules.cal.dateComponents([.hour, .minute], from: d)
        return c.hour! * 60 + c.minute!
    }
    /// "3 hours", "1 hour", "2 h 30 min", "45 min"; "" when the window does not run forwards
    static func length(_ a: Date, _ b: Date) -> String {
        let m = minutes(b) - minutes(a)
        guard m > 0 else { return "" }
        if m % 60 == 0 { return m == 60 ? "1 hour" : "\(m / 60) hours" }
        return m < 60 ? "\(m) min" : "\(m / 60) h \(m % 60) min"
    }
    /// a dragged position on the bar, as minutes snapped to a quarter of an hour
    static func snap(_ x: CGFloat, width: CGFloat) -> Int {
        guard width > 0 else { return 0 }
        let m = Double(max(0, min(width, x)) / width) * 1440
        return min(1425, Int((m / 15).rounded()) * 15)
    }
}

/// A habit's time window drawn on the day (Eddie, Nov 22 2026, picked from three: "drag the window on a day bar").
/// Midnight to midnight, two handles, quarter-hour steps; the exact times are set with the pickers under it.
/// One gesture for the whole bar moves whichever handle is nearer, so two handles close together can both be reached.
struct DayRangeBar: View {
    @Binding var from: Date
    @Binding var to: Date
    /// the handle being dragged: 0 = start, 1 = end
    @State private var active: Int?

    var body: some View {
        VStack(spacing: 6) {
            GeometryReader { g in
                let w = g.size.width
                let a = w * CGFloat(DayClock.minutes(from)) / 1440, b = w * CGFloat(DayClock.minutes(to)) / 1440
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.card2).frame(height: 10)
                    Capsule().fill(Theme.ac).frame(width: max(0, b - a), height: 10).offset(x: a)
                    handle.offset(x: a - 14)
                    handle.offset(x: b - 14)
                }
                .frame(height: 44)
                .contentShape(Rectangle())
                .highPriorityGesture(DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        let x = v.location.x
                        if active == nil { active = abs(x - a) < abs(x - b) || (abs(x - a) == abs(x - b) && x < a) ? 0 : 1 }
                        let m = DayClock.snap(x, width: w), lo = DayClock.minutes(from), hi = DayClock.minutes(to)
                        if active == 0 {
                            let n = min(m, hi - 15)
                            if n != lo, n >= 0 { from = DayClock.date(n); UISelectionFeedbackGenerator().selectionChanged() }
                        } else {
                            let n = max(m, lo + 15)
                            if n != hi, n <= 1425 { to = DayClock.date(n); UISelectionFeedbackGenerator().selectionChanged() }
                        }
                    }
                    .onEnded { _ in active = nil })
            }
            .frame(height: 44)
            HStack {
                ForEach(Array(["12 am", "6 am", "noon", "6 pm", "12 am"].enumerated()), id: \.offset) { i, t in
                    if i > 0 { Spacer(minLength: 0) }
                    Text(t).font(Theme.ui(12)).foregroundStyle(Theme.mu2)
                }
            }
        }
        .padding(.horizontal, 14)      // room for a handle at midnight
        .accessibilityElement()
        .accessibilityLabel("Time window")
        .accessibilityValue("\(Fmt.clock(from)) to \(Fmt.clock(to))")
        .accessibilityIdentifier("dayRangeBar")
    }

    private var handle: some View {
        Circle().fill(Theme.card).overlay(Circle().stroke(Theme.ac, lineWidth: 2)).frame(width: 28, height: 28)
            .shadow(color: .black.opacity(0.12), radius: 2, y: 1)
    }
}
