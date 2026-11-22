import Foundation

// A line-for-line port of the web app's habit rules (index.html: onDay, baseBy, byOf, deadline, hState, weekEnd, habitDays).
// The record is strict, so these must match the web app exactly; change both together.

enum HabitState: String {
    case done, fail, run, fin, open, grace, miss, late
}

/// The current time. Fixed only by the snapshot mode (sample data rendered at the spec's "today"); otherwise the real clock.
enum Now {
    static var fixed: Date?
    /// practice mode: the clock is moved, not stopped, so timers still run
    static var offset: TimeInterval?
    static var date: Date { fixed ?? offset.map { Date().addingTimeInterval($0) } ?? Date() }
    static var ms: Double { date.timeIntervalSince1970 * 1000 }
}

enum Rules {
    static let graceFrom = "2026-11-08"
    static let graceSeconds: TimeInterval = 2 * 3600
    /// weeks sealed from Nov 2 2026 on also do habits on the review day
    static let sealRule2 = localDate("2026-11-02", "00:00")!

    static var cal: Calendar { Calendar.current }

    /// "yyyy-MM-dd" in local time, the web app's day key
    static func ymd(_ d: Date) -> String {
        let c = cal.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }

    static func localDate(_ day: String, _ hm: String) -> Date? {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        f.dateFormat = "yyyy-MM-dd'T'HH:mm"
        return f.date(from: "\(day)T\(hm)")
    }

    static func graceDay(_ k: String) -> Bool { k >= graceFrom }

    /// The week's focus: one word, or two (Eddie, Nov 21 2026: "living soberly"). Never more, single spaces only.
    /// `typing` keeps the one space after the first word so the second can be typed.
    static func focusWords(_ v: String, typing: Bool = false) -> String {
        let w = v.split(whereSeparator: { $0.isWhitespace })
        let t = w.prefix(2).joined(separator: " ")
        return typing && w.count == 1 && v.last?.isWhitespace == true ? t + " " : t
    }

    /// 0 = Sunday ... 6 = Saturday, like JavaScript's getDay()
    static func weekday(_ d: Date) -> Int { cal.component(.weekday, from: d) - 1 }

    static func onDay(_ c: Commitment, _ day: Date) -> Bool {
        guard let set = Days.set(c.days) else { return true }
        return set.contains(weekday(day))
    }

    static func baseBy(_ k: String, _ c: Commitment) -> String? {
        guard let by = c.by else { return nil }
        let d = weekday(localDate(k, "12:00")!)
        if let t = c.byDays?[d] { return t }      // that day's own start-by
        if (d == 0 || d == 6), let we = c.byWe { return we }
        return by
    }

    /// A start-by set per day, as it is stored: `by` is the time most of the days share (the earliest day's on a tie) and
    /// `byDays` holds only the days that differ. nil with no days.
    static func splitByDays(_ times: [Int: String]) -> (by: String, byDays: [String: String])? {
        guard !times.isEmpty else { return nil }
        var count: [String: Int] = [:], first: [String: Int] = [:]
        for d in times.keys.sorted() { let t = times[d]!; count[t, default: 0] += 1; if first[t] == nil { first[t] = d } }
        let base = count.keys.max { (count[$0]!, -first[$0]!) < (count[$1]!, -first[$1]!) }!
        return (base, times.reduce(into: [String: String]()) { o, kv in if kv.value != base { o[String(kv.key)] = kv.value } })
    }

    /// "Start by 10:00 pm", or by day: "Start by 6:30 am weekdays, 8:00 am Sat" (only the days the habit runs)
    static func byLabel(_ c: Commitment) -> String {
        guard let by = c.by else { return "" }
        var groups: [(t: String, days: Set<Int>)] = []
        for d in (Days.set(c.days) ?? Days.all).sorted() {
            let t = c.byDays?[d] ?? ((d == 0 || d == 6) ? c.byWe : nil) ?? by
            if let i = groups.firstIndex(where: { $0.t == t }) { groups[i].days.insert(d) } else { groups.append((t, [d])) }
        }
        guard groups.count > 1 else { return "Start by \(Fmt.clock(groups.first?.t ?? by))" }
        return "Start by " + groups.map { g in
            let l = Days.label(Days.code(g.days))
            return "\(Fmt.clock(g.t)) \(l == "Weekdays" || l == "Weekends" ? l.lowercased() : l)"
        }.joined(separator: ", ")
    }

    /// the start of the habit's time window on that day, nil when it has a plain start-by (or no time)
    static func fromOf(_ k: String, _ c: Commitment) -> String? {
        guard c.by != nil, let f = c.from else { return nil }
        let d = weekday(localDate(k, "12:00")!)
        if (d == 0 || d == 6), let we = c.fromWe { return we }
        return f
    }

    /// How long after its time a habit still counts. A start-by has 2 hours of grace (from Nov 8 2026). A window has
    /// none: it is missed at its end (Eddie, Nov 21 2026).
    static func grace(_ k: String, _ c: Commitment) -> TimeInterval {
        c.from != nil ? 0 : graceDay(k) ? graceSeconds : 0
    }

    /// "5:30 am – 8:30 am" for a window, "8:30 am" for a start-by, "" with no time
    static func span(_ w: Week, _ k: String, _ c: Commitment) -> String {
        guard let by = byOf(w, k, c) else { return "" }
        return fromOf(k, c).map { "\(Fmt.clock($0)) – \(Fmt.clock(by))" } ?? Fmt.clock(by)
    }

    static func byOf(_ w: Week, _ k: String, _ c: Commitment) -> String? {
        guard c.by != nil else { return nil }
        if let rs = w.value(k, c.id + "@rs") as? String, !rs.isEmpty { return rs }
        return baseBy(k, c)
    }

    /// on the sealing day, a start-by (plus grace) that had already passed before sealing doesn't apply
    static func deadline(_ k: String, _ c: Commitment, _ w: Week) -> Date? {
        guard let b = byOf(w, k, c), let t = localDate(k, b) else { return nil }
        if k == ymd(w.sealedAt), t.addingTimeInterval(grace(k, c)) < w.sealedAt { return nil }
        return t
    }

    static func state(_ w: Week, _ k: String, _ c: Commitment, now: Date = Now.date) -> HabitState {
        if w.flag(k, c.id + "@fail") { return .fail }
        if w.flag(k, c.id) { return .done }
        if let r = w.run(k, c.id), let m = c.min {
            let start = Date(timeIntervalSince1970: r / 1000)
            return now >= start.addingTimeInterval(TimeInterval(m * 60)) ? .fin : .run
        }
        guard let dl = deadline(k, c, w), now > dl else { return .open }
        if c.from != nil { return .miss }      // a window ends at its end
        if !graceDay(k) { return .late }
        return now > dl.addingTimeInterval(graceSeconds) ? .miss : .grace
    }

    /// A check can be taken back only on its own day and only until the habit is due: a habit with a start-by time until that
    /// time, one with no time until midnight (Eddie, Nov 12 2026). After it's due the record is strict. A finished timer stays.
    static func canUncheck(_ w: Week, _ k: String, _ c: Commitment, now: Date = Now.date) -> Bool {
        guard k == ymd(now), state(w, k, c, now: now) == .done, c.min == nil else { return false }
        guard let dl = deadline(k, c, w) else { return true }
        return now <= dl
    }

    static func weekEnd(_ start: Date, _ s: Settings) -> Date {
        var d = start.addingTimeInterval(3600)
        d = cal.date(bySettingHour: s.closeHour, minute: 0, second: 0, of: d)!
        let add = (s.closeDay - weekday(d) + 7) % 7
        d = cal.date(byAdding: .day, value: add, to: d)!
        if d <= start.addingTimeInterval(3600) { d = cal.date(byAdding: .day, value: 7, to: d)! }
        return d
    }

    static func habitDays(_ w: Week, _ s: Settings) -> [Date] {
        let start = w.sealedAt, end = weekEnd(start, s)
        var d = start
        let skipFirst = start >= sealRule2 ? weekday(start) == s.closeDay : cal.component(.hour, from: start) >= 12
        if skipFirst { d = cal.date(byAdding: .day, value: 1, to: d)! }
        d = cal.date(bySettingHour: 12, minute: 0, second: 0, of: d)!
        let last = cal.date(bySettingHour: 12, minute: 0, second: 0, of: end)!
        let incl = start >= sealRule2
        var out: [Date] = []
        while (incl ? d <= last : d < last) && out.count < 14 {
            out.append(d)
            d = cal.date(byAdding: .day, value: 1, to: d)!
        }
        return out
    }

    static func items(_ w: Week, on day: Date) -> [Commitment] {
        w.commitments.filter { onDay($0, day) }
    }
}

/// Which days of the week a habit is recorded on (the habit's `days` field). nil = every day, "wd" = Monday to Friday,
/// "we" = Saturday and Sunday (both from the web app), anything else the chosen weekdays as digits, 0 = Sunday ... 6 = Saturday,
/// in order: "01234" is Sunday to Thursday (Eddie, Nov 13 2026: no 10 pm bedtime on Friday and Saturday).
enum Days {
    static let all = Set(0...6)
    private static let names = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]

    /// the weekdays a stored value means; nil = every day
    static func set(_ s: String?) -> Set<Int>? {
        guard let s, !s.isEmpty else { return nil }
        if s == "wd" { return Set(1...5) }
        if s == "we" { return [0, 6] }
        let out = Set(s.compactMap { $0.wholeNumberValue }.filter { $0 < 7 })
        return out.isEmpty || out.count == 7 ? nil : out
    }
    /// the value to store for a choice of weekdays (none or all seven = every day = nil)
    static func code(_ set: Set<Int>) -> String? {
        let v = set.intersection(all)
        if v.isEmpty || v.count == 7 { return nil }
        if v == Set(1...5) { return "wd" }
        if v == [0, 6] { return "we" }
        return v.sorted().map(String.init).joined()
    }
    static func norm(_ s: String?) -> String? { set(s).flatMap(code) }
    static func hasWeekend(_ s: String?) -> Bool { set(s).map { $0.contains(0) || $0.contains(6) } ?? true }

    /// "Every day", "Weekdays", "Weekends", "Sun–Thu" (three or more days in a row, also across Saturday), "Mon, Wed, Fri"
    static func label(_ s: String?) -> String {
        guard let v = set(s) else { return "Every day" }
        if v == Set(1...5) { return "Weekdays" }
        if v == [0, 6] { return "Weekends" }
        let starts = v.filter { !v.contains(($0 + 6) % 7) }
        if v.count >= 3, starts.count == 1, let a = starts.first { return "\(names[a])–\(names[(a + v.count - 1) % 7])" }
        return v.sorted().map { names[$0] }.joined(separator: ", ")
    }
}
