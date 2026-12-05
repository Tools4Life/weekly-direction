import SwiftUI

// A vow (Eddie, Dec 5 2026: "make a vow like David, then a live timer for a goal since that vow started"). His picks:
// the timer at the top of This Week, a vow has his words + an optional verse + a goal in days, a break is recorded and
// the clock starts again from zero (strict, no undo), one vow at a time. Stored on the settings doc: `vow` (the one
// running) and `pastVows` (ended ones, appended, never rewritten).

struct Vow: Equatable {
    struct Break: Equatable { var at: Double; var ms: Double }   // when it was broken, and how long that run had lasted
    var text: String
    var verse: String?
    var goal: Int                // days
    var made: Double             // ms: when the vow was made
    var from: Double             // ms: the start of the current run (the vow, or the last break)
    var breaks: [Break] = []
    var ended: Double?

    init(text: String, verse: String?, goal: Int, at: Double) {
        self.text = text; self.verse = verse; self.goal = goal; made = at; from = at
    }

    init?(_ v: Any?) {
        guard let d = v as? [String: Any], let t = strOf(d["text"]), let m = msOf(d["made"]) else { return nil }
        text = t
        verse = strOf(d["verse"])
        goal = max(1, intOf(d["goal"]) ?? 40)
        made = m
        from = msOf(d["from"]) ?? m
        breaks = (d["breaks"] as? [Any] ?? []).compactMap { b in
            guard let b = b as? [String: Any], let at = msOf(b["at"]), let ms = msOf(b["ms"]) else { return nil }
            return Break(at: at, ms: ms)
        }
        ended = msOf(d["ended"])
    }

    var dict: [String: Any] {
        var d: [String: Any] = ["text": text, "goal": goal, "made": made, "from": from,
                                "breaks": breaks.map { ["at": $0.at, "ms": $0.ms] }]
        if let verse { d["verse"] = verse }
        if let ended { d["ended"] = ended }
        return d
    }
}

enum Vows {
    static let dayMs = 86_400_000.0
    static let goals = [7, 21, 40, 90]

    /// how long the current run has lasted (an ended vow stops at its end)
    static func run(_ v: Vow, _ now: Double) -> Double { max(0, (v.ended ?? now) - v.from) }
    static func days(_ v: Vow, _ now: Double) -> Int { Int(run(v, now) / dayMs) }
    static func kept(_ v: Vow, _ now: Double) -> Bool { days(v, now) >= v.goal }
    static func fraction(_ v: Vow, _ now: Double) -> Double { min(1, run(v, now) / (Double(v.goal) * dayMs)) }
    static func longest(_ v: Vow, _ now: Double) -> Double { ([run(v, now)] + v.breaks.map(\.ms)).max() ?? 0 }

    /// a break: kept on the record with the run it ended, and the clock starts again from that moment
    static func broken(_ v: Vow, at now: Double) -> Vow {
        var n = v
        n.breaks.append(.init(at: now, ms: max(0, now - v.from)))
        n.from = now
        return n
    }

    static func ended(_ v: Vow, at now: Double) -> Vow { var n = v; n.ended = now; return n }

    /// "12d 04h 31m 08s", or "04h 31m 08s" inside the first day
    static func clock(_ ms: Double) -> String {
        let s = Int(ms / 1000), d = s / 86400, h = s % 86400 / 3600, m = s % 3600 / 60, sec = s % 60
        let t = String(format: "%02dh %02dm %02ds", h, m, sec)
        return d > 0 ? "\(d)d " + t : t
    }

    static func daysLabel(_ n: Int) -> String { "\(n) \(n == 1 ? "day" : "days")" }
    static func runLabel(_ ms: Double) -> String {
        let d = Int(ms / dayMs)
        if d > 0 { return daysLabel(d) }
        let h = Int(ms / 3_600_000)
        return h > 0 ? "\(h) \(h == 1 ? "hour" : "hours")" : "under an hour"
    }

    // the writes: field-level on the settings doc
    @MainActor static func make(_ store: Store, _ v: Vow) { store.setSettings(["vow": v.dict]) }
    @MainActor static func recordBreak(_ store: Store) {
        guard let v = store.settings.vow else { return }
        store.setSettings(["vow": broken(v, at: Now.ms).dict])
    }
    @MainActor static func end(_ store: Store) {
        guard let v = store.settings.vow else { return }
        store.setSettings(["vow": Store.del, "pastVows": store.settings.pastVows.map(\.dict) + [ended(v, at: Now.ms).dict]])
    }
}

/// The vow on This Week: its words and the clock since it started (or since the last break), ticking every second
struct VowCard: View {
    @EnvironmentObject var router: Router
    let vow: Vow

    var body: some View {
        Button { Haptic.tick(); router.cover = .vow } label: {
            TimelineView(.periodic(from: .now, by: 1)) { _ in
                let now = Now.ms, kept = Vows.kept(vow, now)
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Eyebrow(text: vow.verse.map { "Vow · \($0)" } ?? "Vow", color: Theme.ac, size: 11)
                        Spacer()
                        Image(systemName: "chevron.right").font(.system(size: 12, weight: .medium)).foregroundStyle(Theme.mu2)
                    }
                    Text(vow.text).font(Theme.serif(17)).lineSpacing(3).foregroundStyle(Theme.tx).lineLimit(2)
                        .multilineTextAlignment(.leading).padding(.top, 8)
                    Text(Vows.clock(Vows.run(vow, now))).font(Theme.num(30)).monospacedDigit().foregroundStyle(Theme.tx)
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .contentTransition(.numericText()).padding(.top, 10)
                    VowBar(fraction: Vows.fraction(vow, now)).padding(.top, 12)
                    Eyebrow(text: kept ? "Kept · \(Vows.daysLabel(vow.goal))" : "\(Vows.days(vow, now)) of \(Vows.daysLabel(vow.goal))",
                            color: kept ? Theme.ac : Theme.mu2, size: 11).padding(.top, 8)
                }
                .fullWidth().padding(16).card(16)
                .contentShape(Rectangle())
            }
        }
        .buttonStyle(.plain).accessibilityIdentifier("vowCard")
    }
}

struct VowBar: View {
    let fraction: Double
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.card2)
                Capsule().fill(Theme.ac).frame(width: max(fraction > 0 ? 6 : 0, g.size.width * fraction))
            }
        }
        .frame(height: 6)
    }
}

/// The vow's own page: the words, the verse, the clock, the record of breaks; the two actions (I broke it, End the
/// vow). With no vow running it is where a vow is made.
struct VowPage: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var confirmBreak = false
    @State private var confirmEnd = false
    @State private var confirmMake = false
    @State private var text = ""
    @State private var verse = ""
    @State private var goal = "40"
    @FocusState private var focus: String?

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { dismiss() } label: {
                    HStack(spacing: 10) { Image(systemName: "chevron.left").font(.system(size: 15, weight: .medium)); Text("Back") }
                        .foregroundStyle(Theme.mu)
                }
                Spacer()
                if focus != nil { Button("Done") { focus = nil }.foregroundStyle(Theme.ac) }
            }
            .caps(16).buttonStyle(.plain)
            .padding(.horizontal, 24).frame(height: 52)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if let v = store.settings.vow { running(v) } else { make }
                    past
                }
                .fullWidth().padding(.horizontal, 24).padding(.top, 12).padding(.bottom, 50)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Theme.bg.ignoresSafeArea())
        .alert("Record a break? The clock starts again from zero. This can’t be undone.", isPresented: $confirmBreak) {
            Button("Record the break", role: .destructive) { Haptic.tick(); Vows.recordBreak(store) }
            Button("Cancel", role: .cancel) {}
        }
        .alert("End this vow? It moves to past vows and the clock stops.", isPresented: $confirmEnd) {
            Button("End the vow", role: .destructive) { Haptic.tick(); Vows.end(store) }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Make this vow? The clock starts now.", isPresented: $confirmMake) {
            Button("Make the vow") { makeIt() }
            Button("Cancel", role: .cancel) {}
        }
    }

    // MARK: the vow running

    @ViewBuilder private func running(_ v: Vow) -> some View {
        Eyebrow(text: "Vow · made \(Fmt.date(Date(timeIntervalSince1970: v.made / 1000)))", color: Theme.ac)
        Text(v.text).font(Theme.jserif(30)).lineSpacing(4).foregroundStyle(Theme.tx).padding(.top, 8)
        if let verse = v.verse { Text(verse).font(Theme.jitalic(17)).foregroundStyle(Theme.mu).padding(.top, 8) }
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            let now = Now.ms, kept = Vows.kept(v, now)
            VStack(alignment: .leading, spacing: 0) {
                Eyebrow(text: v.breaks.isEmpty ? "Since the vow" : "Since the last break", color: Theme.mu2, size: 11)
                Text(Vows.clock(Vows.run(v, now))).font(Theme.num(40)).monospacedDigit().foregroundStyle(Theme.tx)
                    .lineLimit(1).minimumScaleFactor(0.6)
                    .contentTransition(.numericText()).padding(.top, 6)
                VowBar(fraction: Vows.fraction(v, now)).padding(.top, 14)
                HStack {
                    Eyebrow(text: kept ? "Kept · \(Vows.daysLabel(v.goal))" : "\(Vows.days(v, now)) of \(Vows.daysLabel(v.goal))",
                            color: kept ? Theme.ac : Theme.mu2, size: 11)
                    Spacer()
                    if !v.breaks.isEmpty { Eyebrow(text: "Longest \(Vows.runLabel(Vows.longest(v, now)))", color: Theme.mu2, size: 11) }
                }
                .padding(.top, 8)
            }
            .fullWidth().padding(18).card(16)
        }
        .padding(.top, 26)
        Button { confirmBreak = true } label: {
            Text("I broke it").caps(16).foregroundStyle(Theme.danger)
                .frame(maxWidth: .infinity).frame(height: 50)
                .background(Theme.card2, in: RoundedRectangle(cornerRadius: Theme.r(13), style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: Theme.r(13), style: .continuous).stroke(Theme.danger.opacity(0.55), lineWidth: 1))
        }
        .buttonStyle(.plain).accessibilityIdentifier("vowBreak").padding(.top, 22)
        Button { confirmEnd = true } label: {
            Text("End the vow").caps(15).foregroundStyle(Theme.mu).frame(maxWidth: .infinity).frame(height: 44)
        }
        .buttonStyle(.plain).padding(.top, 6)
        if !v.breaks.isEmpty {
            Eyebrow(text: "Breaks", color: Theme.mu).padding(.top, 30)
            ForEach(Array(v.breaks.reversed().enumerated()), id: \.offset) { _, b in
                HStack {
                    Text(Fmt.date(Date(timeIntervalSince1970: b.at / 1000))).font(Theme.jserif(17)).foregroundStyle(Theme.tx)
                    Spacer()
                    Text("after \(Vows.runLabel(b.ms))").font(Theme.jitalic(16)).foregroundStyle(Theme.mu)
                }
                .padding(.vertical, 12)
                Rectangle().fill(Theme.rule).frame(height: 1)
            }
        }
    }

    // MARK: making one

    @ViewBuilder private var make: some View {
        Text("Make a vow").font(Theme.jserif(34)).foregroundStyle(Theme.tx)
        Text("“I will set no wicked thing before mine eyes.” Psalm 101:3")
            .font(Theme.jitalic(16)).foregroundStyle(Theme.mu).padding(.top, 8)
        Eyebrow(text: "Your vow", color: Theme.mu).padding(.top, 28)
        // a paragraph box, never a vertical TextField (a hardware Return ends editing there)
        ParagraphField(text: $text, size: 20, lineSpacing: 4, minLines: 2)
            .padding(16).fullWidth().card(16).padding(.top, 10)
            .accessibilityIdentifier("vowText")
        Eyebrow(text: "The verse it stands on", color: Theme.mu).padding(.top, 22)
        TextField("", text: $verse)
            .font(Theme.serif(18)).foregroundStyle(Theme.tx).focused($focus, equals: "verse")
            .padding(16).fullWidth().card(16).padding(.top, 10)
        Eyebrow(text: "Goal", color: Theme.mu).padding(.top, 22)
        Seg(options: Vows.goals.map { ("\($0)", "\($0) days") }, value: $goal).padding(.top, 10)
        let ok = !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        Button { focus = nil; confirmMake = true } label: {
            Text("Make the vow").caps(16).foregroundStyle(ok ? Theme.onAc : Theme.mu2)
                .frame(maxWidth: .infinity).frame(height: 52)
                .background(ok ? Theme.ac : Theme.card2, in: RoundedRectangle(cornerRadius: Theme.r(14), style: .continuous))
        }
        .buttonStyle(.plain).disabled(!ok).accessibilityIdentifier("vowMake").padding(.top, 30)
    }

    private func makeIt() {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, store.settings.vow == nil else { return }
        let vs = verse.trimmingCharacters(in: .whitespacesAndNewlines)
        Haptic.success()
        Vows.make(store, Vow(text: t, verse: vs.isEmpty ? nil : vs, goal: Int(goal) ?? 40, at: Now.ms))
        text = ""; verse = ""
    }

    // MARK: past vows

    @ViewBuilder private var past: some View {
        let list = store.settings.pastVows.reversed()
        if !list.isEmpty {
            Eyebrow(text: "Past vows", color: Theme.mu).padding(.top, 40)
            ForEach(Array(list.enumerated()), id: \.offset) { _, v in
                let end = v.ended ?? v.from
                VStack(alignment: .leading, spacing: 5) {
                    Text(v.text).font(Theme.jserif(18)).foregroundStyle(Theme.tx)
                    Text("\(Fmt.date(Date(timeIntervalSince1970: v.made / 1000))) – \(Fmt.date(Date(timeIntervalSince1970: end / 1000))) · longest \(Vows.runLabel(Vows.longest(v, end)))\(v.breaks.isEmpty ? " · never broken" : " · broken \(v.breaks.count)×")")
                        .font(Theme.jitalic(15)).foregroundStyle(Theme.mu)
                }
                .fullWidth().padding(.vertical, 12)
                Rectangle().fill(Theme.rule).frame(height: 1)
            }
        }
    }
}
