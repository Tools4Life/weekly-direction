import SwiftUI

/// Plan the week / Re-plan (web: openPlan … plSeal). The draft autosaves to the `draft` doc. Sealing a new week is the
/// one full week write (`putWeek`); re-planning patches the active week and keeps its checks and marks.
struct PlanView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    @Environment(\.dismiss) private var dismiss
    /// the active week to re-plan, or nil to plan a new week
    let replanId: String?

    @State private var focus = ""
    @State private var verse = ""
    @State private var verseRef = ""
    @State private var thoughts = ""
    @State private var tray: [[String: Any]] = []
    @State private var qs: [String] = []
    /// the question being written
    @State private var newQ = ""
    @State private var start: Date?
    @State private var first = false
    @State private var replan: String?
    @State private var marks: [String: Any]?
    @State private var saved = ""
    @State private var loaded = false
    /// false while the fields are being filled on open, so opening the plan never writes a draft
    @State private var ready = false
    @State private var sealed = false
    @State private var saveToken = 0
    @State private var chipSheet: ChipEdit?
    @State private var pickQs = false
    @State private var pickHabits = false
    @State private var blocked = false
    @State private var typing = false
    /// editing the open week: what the form held when it opened, to tell a change from a look
    @State private var opened = ""
    @State private var confirmDiscard = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { leave() } label: {
                    HStack(spacing: 10) { Image(systemName: "chevron.left").font(.system(size: 15, weight: .medium)); Text(replan != nil ? "Cancel" : "Later") }
                        .caps(16).foregroundStyle(Theme.mu)
                }
                .buttonStyle(.plain)
                Spacer()
                Text(saved).font(Theme.label(12)).tracking(1.5).foregroundStyle(Theme.mu2)
            }
            .padding(.horizontal, 24).frame(height: 52)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) { form }
                    .fullWidth().padding(.horizontal, 24).padding(.top, 14).padding(.bottom, 50)
            }
            // `-OpenScreen plan-questions`: the page opened at the bottom, where the questions are (screenshots)
            .defaultScrollAnchor(router.planAtEnd ? .bottom : .top)
            .scrollIndicators(.hidden)
            // scrolling the page puts the keyboard away at once, which brings Seal back
            .scrollDismissesKeyboard(.immediately)
            // out of the way while typing, so the field being written in keeps the room
            if !typing { footer }
        }
        .background(Theme.bg.ignoresSafeArea())
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in typing = true }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in typing = false }
        .onAppear(perform: load)
        .sheet(item: $chipSheet) { e in
            ChipSheet(edit: e, onTray: applyTray, onAdd: addHabit)
                .environmentObject(store)
                .presentationDragIndicator(.visible).presentationCornerRadius(28).presentationBackground(Theme.bg)
        }
        .sheet(isPresented: $pickHabits) {
            HabitPicker(tray: $tray, lastWeek: store.weeks.filter { $0.id != replan }.max { $0.sealedAtMs < $1.sealedAtMs },
                        onChange: saveDraft, onTray: applyTray, onAdd: addHabit)
                .environmentObject(store)
                .presentationDragIndicator(.visible).presentationCornerRadius(28).presentationBackground(Theme.bg)
        }
        .sheet(isPresented: $pickQs) {
            QuestionPicker(qs: $qs, onChange: saveDraft).environmentObject(store)
                .presentationDragIndicator(.visible).presentationCornerRadius(28).presentationBackground(Theme.bg)
        }
        .alert("A week is already in progress. Close it before sealing a new one.", isPresented: $blocked) { Button("OK", role: .cancel) {} }
        .confirmationDialog("Discard your changes to this week?", isPresented: $confirmDiscard, titleVisibility: .visible) {
            Button("Discard", role: .destructive) { dismiss() }
            Button("Keep editing", role: .cancel) {}
        }
    }

    /// Order (Nov 10 2026): what the week is about first (word, verse, vision), then what you will do (habits), then the
    /// rarely-touched parts (questions, start). Sealing stays in a footer so it is always in reach.
    @ViewBuilder private var form: some View {
        Eyebrow(text: replan != nil ? "This week" : first ? "Your first week" : "Next week", color: Theme.ac)
        Text(replan != nil ? "Edit the week" : "Plan the week").title(30).foregroundStyle(Theme.tx).padding(.top, 4)
        Eyebrow(text: "Focus", color: Theme.mu, size: 12).padding(.top, 26)
        TextField("One or two words", text: $focus)
            .font(Theme.serif(40)).foregroundStyle(Theme.tx).autocorrectionDisabled()
            .onChange(of: focus) { _, v in
                let t = Rules.focusWords(v, typing: true)
                if t != v { focus = t } else { saveDraft() }
            }
            .accessibilityIdentifier("planFocus")
        Rectangle().fill(Theme.line).frame(height: 1).padding(.top, 4)
        // the verse the way the week page shows it: the words, then the reference under them
        Eyebrow(text: "Verse · optional", color: Theme.mu, size: 12).padding(.top, 26)
        field {
            VStack(alignment: .leading, spacing: 10) {
                TextField("The verse", text: $verse, axis: .vertical).font(Theme.serifItalic(18)).lineSpacing(5).onChange(of: verse) { _, _ in saveDraft() }
                Rectangle().fill(Theme.rule).frame(height: 1)
                TextField("Reference, e.g. Daniel 1:8", text: $verseRef).font(Theme.label(14)).tracking(1.6).foregroundStyle(Theme.mu)
                    .onChange(of: verseRef) { _, _ in saveDraft() }
            }
        }
        .padding(.top, 10)
        DictateCard(title: replan != nil ? "Talk through this week" : "Plan next week", onText: spoken)
            .padding(.top, 26)
        // taking his own words back changes the vision, which saves the draft like any other edit to it
        SpokenCompare(key: Spoken.planKey(replan), text: $thoughts)
        Eyebrow(text: "Vision", color: Theme.mu, size: 12).padding(.top, 26)
        field {
            TextField("What do you want this week to be?", text: $thoughts, axis: .vertical)
                // a long vision stays a box of a dozen lines that scrolls inside itself (Eddie, Nov 11 2026): the page under
                // it stays short, so the habits and Seal are a flick away and not a page of text away
                .font(Theme.serif(17)).lineSpacing(6).lineLimit(4...12)
                .onChange(of: thoughts) { _, _ in saveDraft() }
        }
        .padding(.top, 10)
        HStack {
            let cd = store.settings.closeDay
            Eyebrow(text: "Daily habits · \(Fmt.dowl[(cd + 1) % 7].prefix(3)) – \(Fmt.dowl[cd].prefix(3))", color: Theme.mu, size: 12)
            Spacer()
            Text("\(tray.count)").font(Theme.label(13)).foregroundStyle(Theme.mu)
        }
        .padding(.top, 34)
        trayCard.padding(.top, 10)
        chips.padding(.top, 14)
        // his own questions for the week (Eddie, Nov 29 2026): written here, answered any day until the week closes
        HStack {
            Eyebrow(text: "Questions to answer this week", color: Theme.mu, size: 12)
            Spacer()
            Button("From library") { pickQs = true }.caps(14).foregroundStyle(Theme.ac)
        }
        .padding(.top, 34)
        VStack(alignment: .leading, spacing: 0) {
            ForEach(qs, id: \.self) { q in
                HStack(alignment: .top, spacing: 8) {
                    Text(q).font(Theme.serif(17)).lineSpacing(5).foregroundStyle(Theme.tx).fullWidth()
                    Button { Haptic.tick(); qs.removeAll { $0 == q }; saveDraft() } label: {
                        Image(systemName: "xmark").font(.system(size: 12, weight: .medium)).foregroundStyle(Theme.mu2).frame(width: 30, height: 30)
                    }
                    .buttonStyle(.plain).accessibilityLabel("Remove question")
                }
                .padding(.leading, 15).padding(.trailing, 8).padding(.vertical, 12)
                Rectangle().fill(Theme.rule).frame(height: 1).padding(.leading, 15)
            }
            HStack(alignment: .top, spacing: 8) {
                TextField("Write a question", text: $newQ, axis: .vertical)
                    .font(Theme.serif(17)).lineSpacing(5).foregroundStyle(Theme.tx)
                    .accessibilityIdentifier("newQuestion")
                    // return adds it: a question is one line
                    .onChange(of: newQ) { _, t in if t.contains("\n") { addQ() } }
                if !newQ.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Button("Add") { addQ() }.caps(14).foregroundStyle(Theme.ac).buttonStyle(.plain).frame(height: 30)
                }
            }
            .padding(.leading, 15).padding(.trailing, 12).padding(.vertical, 12)
        }
        .card(16).padding(.top, 10)
        if first || replan != nil {
            DatePicker(selection: Binding(get: { start ?? Now.date }, set: { start = $0; saveDraft() }), displayedComponents: [.date, .hourAndMinute]) {
                Text("Week started").caps(16).foregroundStyle(Theme.tx)
            }
            .tint(Theme.ac).padding(.horizontal, 15).frame(minHeight: 56).card(16).padding(.top, 34)
        }
    }

    /// always in reach: says what is missing, or seals
    private var footer: some View {
        let ok = !focus.isEmpty && !tray.isEmpty
        return VStack(spacing: 8) {
            if !ok {
                Text(focus.isEmpty && tray.isEmpty ? "Choose a focus and at least one habit." : focus.isEmpty ? "Choose a focus." : "Add at least one habit.")
                    .font(Theme.ui(14)).foregroundStyle(Theme.mu)
            }
            Button { seal() } label: {
                Text(replan != nil ? "Seal the changes" : "Seal the week").caps(17).foregroundStyle(ok ? Theme.onAc : Theme.mu2)
                    .frame(maxWidth: .infinity).frame(height: 52)
                    .background(ok ? Theme.ac : Theme.card2, in: RoundedRectangle(cornerRadius: Theme.r(14), style: .continuous))
            }
            .buttonStyle(.plain).disabled(!ok)
            .accessibilityIdentifier("sealWeek")
        }
        .padding(.horizontal, 24).padding(.top, 12).padding(.bottom, 10)
        .background(Theme.bg.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) { Rectangle().fill(Theme.rule).frame(height: 1) }
    }

    /// spoken plan: tidied, then added under what the vision already says
    private func spoken(_ raw: String) async -> String? {
        // the vision is read in paragraphs: a clean-up (or his words as spoken) that comes back as one block is broken up
        let tidy = (await Tidy.clean(store, raw, mode: "vision")).map { Journal.paragraphs($0).joined(separator: "\n\n") }
        let text = tidy ?? Journal.paragraphs(raw).joined(separator: "\n\n")
        if let tidy { Spoken.shared.add(Spoken.planKey(replan), raw: Journal.paragraphs(raw).joined(separator: "\n\n"), clean: tidy, mock: store.isMock) }
        let cur = thoughts.trimmingCharacters(in: .whitespacesAndNewlines)
        thoughts = cur.isEmpty ? text : cur + "\n\n" + text
        saveDraft()
        return tidy == nil ? Tidy.asSpoken : "Added to your vision."
    }

    private func field<V: View>(stroke: Color = Theme.line, @ViewBuilder _ content: () -> V) -> some View {
        content()
            .foregroundStyle(Theme.tx)
            .fullWidth().padding(.horizontal, 15).padding(.vertical, 14)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.r(14), style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.r(14), style: .continuous).stroke(stroke, lineWidth: 1))
    }

    private var trayCard: some View {
        VStack(spacing: 0) {
            if tray.isEmpty { Text("No habits yet. Add them below.").font(Theme.serifItalic(16)).foregroundStyle(Theme.mu2).fullWidth().padding(.vertical, 16) }
            ForEach(Array(tray.enumerated()), id: \.offset) { i, raw in
                if let c = Commitment(raw) {
                    HStack(spacing: 12) {
                        Ico(name: c.icon, size: 17).foregroundStyle(Theme.mu)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(c.name).caps(16).foregroundStyle(Theme.tx).lineLimit(1)
                            if !c.timeLabel().isEmpty { Text(c.timeLabel()).font(Theme.label(13)).tracking(0.8).foregroundStyle(Theme.mu2).lineLimit(1) }
                        }
                        Spacer(minLength: 6)
                        Button { tray.remove(at: i); saveDraft() } label: {
                            Image(systemName: "xmark").font(.system(size: 13)).foregroundStyle(Theme.mu).frame(width: 34, height: 40)
                        }
                        .buttonStyle(.plain).accessibilityLabel("Remove \(c.name)")
                    }
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                    .onTapGesture { chipSheet = ChipEdit(mode: .tray, source: raw) }
                    if i < tray.count - 1 { Rectangle().fill(Theme.rule).frame(height: 1) }
                }
            }
        }
        .padding(.horizontal, 15).padding(.vertical, 6)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.r(16), style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Theme.r(16), style: .continuous).stroke(Theme.line, lineWidth: 1))
    }

    /// one button opens the library as a list (Eddie, Nov 29 2026: "a better way to choose habits instead of a messy
    /// list"; picked: a sheet with a tidy list, last week's first, a visible edit button)
    private var chips: some View {
        Button { Haptic.tick(); pickHabits = true } label: {
            chip(icon: "plus", text: "Add habits", serif: false, dashed: true).frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain).accessibilityIdentifier("addHabits")
    }
    private func chip(icon: String, text: String, serif: Bool, dashed: Bool = false) -> some View {
        HStack(spacing: 9) {
            Image(systemName: icon).font(.system(size: 14, weight: .light)).foregroundStyle(Theme.mu)
            Text(text).caps(14).foregroundStyle(dashed ? Theme.mu : Theme.tx)
        }
        .padding(.horizontal, 13).frame(height: 40)
        .background(dashed ? Color.clear : Theme.card, in: RoundedRectangle(cornerRadius: Theme.r(12), style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Theme.r(12), style: .continuous).stroke(Theme.line, style: StrokeStyle(lineWidth: 1, dash: dashed ? [4, 3] : [])))
        .contentShape(Rectangle())
    }

    // MARK: state (web: openPlan)

    private func load() {
        guard !loaded else { return }
        loaded = true
        let s = store.settings, rw = replanId.flatMap { store.week($0) }.flatMap { $0.isActive ? $0 : nil }
        var d: [String: Any]? = (store.draft?["step"] as? String) == "plan" ? store.draft : nil
        // a draft of edits to an open week is never resumed: it would put back day marks and habits as they were when
        // it was saved, over whatever was recorded since. Editing the open week always starts from the week itself.
        if rw == nil, strOf(d?["replan"]) != nil { d = nil }
        var fresh = false
        if let rw {
            d = ["focus": rw.focus, "verse": rw.verse ?? "", "verseRef": rw.verseRef ?? "", "tray": rw.commitments.map(\.raw),
                 "thoughts": rw.planThoughts, "start": rw.sealedAtMs, "replan": rw.id, "marks": rw.raw["marks"] as? [String: Any] ?? [:]]
            fresh = true
        }
        if d == nil, rw == nil, let carry = store.weeks.filter({ $0.status == "closed" }).max(by: { $0.sealedAtMs < $1.sealedAtMs }) {
            d = ["focus": "", "tray": carry.commitments.map { c -> [String: Any] in var r = c.raw; r["id"] = newUid(); return r }, "thoughts": ""]
            fresh = true
        }
        replan = strOf(d?["replan"])
        first = replan == nil && store.weeks.isEmpty
        focus = d?["focus"] as? String ?? ""
        verse = d?["verse"] as? String ?? ""
        verseRef = d?["verseRef"] as? String ?? ""
        thoughts = d?["thoughts"] as? String ?? ""
        tray = (d?["tray"] as? [[String: Any]] ?? []).map { Self.habit($0, id: strOf($0["id"]) ?? newUid(), chipId: strOf($0["chipId"])) }
        start = msOf(d?["start"]).map { Date(timeIntervalSince1970: $0 / 1000) } ?? (first ? Logic.lastClose(s) : nil)
        marks = d?["marks"] as? [String: Any]
        // a new week starts with no questions: they are written for the week, not carried over from the last one
        qs = Logic.cleanQs((d?["qs"] as? [Any])?.compactMap { $0 as? String } ?? rw?.qs ?? [])
        saved = d != nil && !fresh ? "DRAFT RESUMED" : ""
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { ready = true; opened = sig() }
        if router.habitsOnOpen, store.isMock {    // screenshots: the habit list
            router.habitsOnOpen = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { pickHabits = true }
        }
        if router.chipOnOpen, store.isMock {      // screenshots: a habit kept Sunday to Thursday, in its editor
            router.chipOnOpen = false
            var src: [String: Any] = ["id": "bt", "name": "10 PM Bedtime", "icon": "bed", "days": "01234", "by": "22:00"]
            // `-MockWindow 1`: the same habit with a time window, 9 to 10 pm
            if UserDefaults.standard.bool(forKey: "MockWindow") { src["from"] = "21:00" }
            // `-MockPerDay 1`: the same habit with a later start-by on Sunday
            if UserDefaults.standard.bool(forKey: "MockPerDay") { src["byDays"] = ["0": "22:30"] }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { chipSheet = ChipEdit(mode: .tray, source: src) }
        }
    }
    private func addQ() {
        let n = Logic.cleanQs(qs + [newQ])
        newQ = ""
        if n != qs { qs = n; Haptic.tick(); saveDraft() }
    }
    private func sig() -> String {
        let o: [String: Any] = ["f": focus, "v": verse, "r": verseRef, "t": thoughts, "h": tray, "q": qs, "s": start?.timeIntervalSince1970 ?? 0]
        return (try? JSONSerialization.data(withJSONObject: o, options: .sortedKeys)).flatMap { String(data: $0, encoding: .utf8) } ?? ""
    }

    /// tmg: only the timing fields that are set (weekend time only if different and not weekdays-only)
    static func timing(_ c: [String: Any]) -> [String: Any] {
        var o: [String: Any] = [:]
        let days = Days.norm(c["days"] as? String), by = strOf(c["by"]), byWe = strOf(c["byWe"])
        if let days { o["days"] = days }
        if let by { o["by"] = by }
        if let by, let byWe, byWe != by, Days.hasWeekend(days) { o["byWe"] = byWe }
        // a time window: `from` is its start and `by` its end (weekend start only if different and the habit has a weekend day)
        // a start-by per day: only the days that differ from `by` (a window has none)
        if by != nil, strOf(c["from"]) == nil, let per = c["byDays"] as? [String: String], !per.isEmpty { o["byDays"] = per }
        if by != nil, let from = strOf(c["from"]) {
            o["from"] = from
            if let fromWe = strOf(c["fromWe"]), fromWe != from, Days.hasWeekend(days) { o["fromWe"] = fromWe }
        }
        if let m = intOf(c["min"]), m > 0 { o["min"] = m }
        if let a = strOf(c["about"]) { o["about"] = a }
        return o
    }
    /// a week habit: {id, chipId, name, icon, …timing}
    static func habit(_ c: [String: Any], id: String, chipId: String?) -> [String: Any] {
        var o: [String: Any] = ["id": id, "chipId": chipId ?? NSNull() as Any, "name": c["name"] as? String ?? "", "icon": strOf(c["icon"]) ?? "check"]
        o.merge(timing(c)) { $1 }
        return o
    }

    private func draftOf() -> [String: Any] {
        ["step": "plan", "focus": focus, "verse": verse, "verseRef": verseRef, "tray": tray, "thoughts": thoughts, "qs": qs,
         "start": start.map { $0.timeIntervalSince1970 * 1000 as Any } ?? NSNull(), "replan": replan ?? NSNull() as Any,
         "marks": marks ?? NSNull() as Any, "updatedAt": Now.ms]
    }
    private func saveDraft() {
        // only a new week's plan is drafted; edits to the open week are sealed or dropped
        guard ready, !sealed, replan == nil else { return }
        saveToken += 1
        let token = saveToken
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            guard token == saveToken, !sealed else { return }
            store.putDraft(draftOf())
            saved = "DRAFT SAVED"
        }
    }
    private func leave() {
        saveToken += 1
        if replan != nil {
            // an older build (or the web app) may have left a draft of edits to this week: it must not come back
            if strOf(store.draft?["replan"]) == replan { store.delDraft() }
            if ready, sig() != opened { confirmDiscard = true } else { dismiss() }
            return
        }
        if !sealed, !focus.isEmpty || !tray.isEmpty || !thoughts.isEmpty { store.putDraft(draftOf()) }
        dismiss()
    }

    private func add(chip ch: Chip) {
        guard !tray.contains(where: { strOf($0["chipId"]) == ch.id }) else { return }
        Haptic.tick()
        tray.append(Self.habit(ch.raw, id: newUid(), chipId: ch.id))
        saveDraft()
    }
    private func applyTray(_ id: String, _ fields: [String: Any]) {
        guard let i = tray.firstIndex(where: { $0["id"] as? String == id }) else { return }
        var rest = tray[i]
        for k in ["by", "byWe", "byDays", "from", "fromWe", "min", "about", "days"] { rest[k] = nil }
        rest["name"] = fields["name"]; rest["icon"] = fields["icon"]
        rest.merge(Self.timing(fields)) { $1 }
        tray[i] = rest
        saveDraft()
    }
    private func addHabit(_ h: [String: Any]) { tray.append(h); saveDraft() }

    // MARK: seal (web: plSeal)

    private func seal() {
        guard !focus.isEmpty, !tray.isEmpty, !sealed else { return }
        let old = replan.flatMap { store.week($0) }
        if replan != nil && old?.isActive != true { blocked = true; return }      // the week it re-plans is gone or closed
        if replan == nil && store.activeWeek != nil { blocked = true; return }    // never a second active week
        let now = Now.ms
        let sealedAt = (first || replan != nil) ? (start.map { $0.timeIntervalSince1970 * 1000 } ?? now) : now
        var id = replan ?? Rules.ymd(Date(timeIntervalSince1970: sealedAt / 1000))
        if replan == nil, store.weeks.contains(where: { $0.id == id }) { id += "-" + String(newUid().suffix(4)) }
        let week: [String: Any] = [
            "status": "active", "focus": Rules.focusWords(focus),
            "verse": verse.trimmingCharacters(in: .whitespacesAndNewlines), "verseRef": verseRef.trimmingCharacters(in: .whitespacesAndNewlines),
            "sealedAt": sealedAt, "closedAt": NSNull(),
            "commitments": tray.map { Self.habit($0, id: $0["id"] as? String ?? newUid(), chipId: strOf($0["chipId"])) },
            "percentage": NSNull(), "reflection": "",
            "planThoughts": thoughts.trimmingCharacters(in: .whitespacesAndNewlines), "qs": Logic.cleanQs(qs + [newQ]),
            "editedAt": NSNull(), "createdAt": old.flatMap { msOf($0.raw["createdAt"]) } ?? now,
            "marks": marks ?? [:], "replannedAt": old != nil ? now as Any : NSNull()
        ]
        sealed = true
        saveToken += 1
        // the plan is accepted: the words as spoken are no longer kept
        Spoken.shared.clear(Spoken.planKey(replan), mock: store.isMock)
        if let old { store.patchWeek(old, week) } else { store.putWeek(id: id, week) }
        // sealing edits to the open week leaves a plan for the next week alone
        if replan == nil || strOf(store.draft?["replan"]) == replan { store.delDraft() }
        Haptic.success()
        router.selK = nil
        router.tab = "week"
        router.cover = nil
        dismiss()
    }
}

/// which habit the sheet edits: a new one, a library habit, or one of this plan's habits
struct ChipEdit: Identifiable {
    enum Mode { case new, edit, tray }
    let mode: Mode
    let source: [String: Any]
    let id = UUID()
}

/// habit sheet: write your own / edit (web: openChipSheet)
struct ChipSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let edit: ChipEdit
    let onTray: (String, [String: Any]) -> Void
    let onAdd: ([String: Any]) -> Void
    @State private var name = ""
    @State private var icon = "sun"
    /// the weekdays the habit is recorded on, 0 = Sunday ... 6 = Saturday
    @State private var days = Days.all
    @State private var by: Date?
    @State private var byWe: Date?
    /// the start of a time window; with it, `by` is the window's end
    @State private var from: Date?
    @State private var fromWe: Date?
    /// a window whose start is not before its end
    @State private var badWindow = false
    /// a start-by with its own time on each day (Eddie, Nov 22 2026); `dayTimes` holds the days he has set, the rest use `by`
    @State private var perDay = false
    @State private var dayTimes: [Int: Date] = [:]
    /// the times the habit had before its kind was changed, so changing back brings them back
    @State private var keptBy: Date?
    @State private var keptFrom: Date?
    @State private var minutes = ""
    @State private var about = ""
    @State private var needName = false
    @State private var confirmRemove = false
    @FocusState private var nameFocus: Bool

    static let icons = ["sun", "hands", "book", "bookmark", "scroll", "pen", "brain", "cross", "church", "flame", "moon", "sunfull", "heart", "handheart",
                        "music", "leaf", "drop", "eye", "phone", "cup", "walk", "clock", "home", "bed", "users", "briefcase", "hardhat", "hammer", "wrench",
                        "laptop", "clipboard", "calendar", "list", "mail", "target", "chart", "money", "bulb", "handshake", "car", "timer", "check"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(edit.mode == .edit ? "Edit habit" : edit.mode == .tray ? "This week’s habit" : "New habit").font(Theme.serif(24)).foregroundStyle(Theme.tx)
                TextField("Habit name", text: $name).font(Theme.ui(17)).foregroundStyle(Theme.tx).focused($nameFocus)
                    .padding(14).background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.r(14), style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: Theme.r(14), style: .continuous).stroke(needName ? Theme.ac : Theme.line, lineWidth: 1))
                    .onChange(of: name) { _, _ in needName = false }
                    .padding(.top, 16)
                Eyebrow(text: "Days", color: Theme.mu, size: 12).padding(.top, 22)
                // one button per day, Sunday first; the last day left can't be turned off. A chosen day is orange, like the
                // chosen icon below (Eddie, Nov 16 2026); the fixed cream it had was invisible on the light theme.
                HStack(spacing: 6) {
                    ForEach(0..<7, id: \.self) { d in
                        let on = days.contains(d)
                        Button { if !on { days.insert(d) } else if days.count > 1 { days.remove(d) } } label: {
                            Text(String(Self.dayNames[d].prefix(1))).font(Theme.ui(15)).foregroundStyle(on ? Theme.onAc : Theme.mu)
                                .frame(maxWidth: .infinity).frame(height: 40)
                                .background(on ? Theme.ac : Color.clear, in: RoundedRectangle(cornerRadius: Theme.r(12), style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: Theme.r(12), style: .continuous).stroke(on ? Color.clear : Theme.line, lineWidth: 1))
                        }
                        .accessibilityLabel(Self.dayNames[d]).accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .buttonStyle(.plain).padding(.top, 8)
                // What kind of time the habit has (Eddie, Nov 22 2026, picked from three designs): none, a start-by (2 hours of
                // grace after it), or a window drawn on the day (done any time up to its end, missed at its end).
                let kind = by == nil ? 0 : from == nil ? 1 : 2
                Eyebrow(text: "Time", color: Theme.mu, size: 12).padding(.top, 22)
                HStack(spacing: 6) {
                    ForEach(Array(["Any time", "Start by", "Window"].enumerated()), id: \.offset) { i, t in
                        Button { Haptic.tick(); setKind(i) } label: {
                            Text(t).font(Theme.ui(15)).foregroundStyle(kind == i ? Theme.onAc : Theme.mu)
                                .frame(maxWidth: .infinity).frame(height: 40)
                                .background(kind == i ? Theme.ac : Color.clear, in: RoundedRectangle(cornerRadius: Theme.r(12), style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: Theme.r(12), style: .continuous).stroke(kind == i ? Color.clear : Theme.line, lineWidth: 1))
                        }
                        .accessibilityIdentifier("timeKind\(i)").accessibilityAddTraits(kind == i ? .isSelected : [])
                    }
                }
                .buttonStyle(.plain).padding(.top, 8)
                if let b = by {
                    // A window is one time for every day the habit runs (Eddie, Nov 22 2026: "lock in one time for all days").
                    // A start-by can have its own time on each day it runs. The switch sits above the times so it never moves.
                    if kind == 1, days.count > 1 {
                        Toggle(isOn: Binding(get: { perDay }, set: { on in perDay = on; if !on { dayTimes = [:] } })) {
                            Text("A different time each day").font(Theme.ui(16)).foregroundStyle(Theme.tx)
                        }
                        .tint(Theme.ac).padding(.top, 14).accessibilityIdentifier("perDay")
                    }
                    if kind == 1, perDay, days.count > 1 {
                        VStack(spacing: 8) {
                            ForEach(days.sorted(), id: \.self) { d in
                                HStack(spacing: 10) {
                                    Text(Self.dayNames[d]).font(Theme.ui(16)).foregroundStyle(Theme.tx)
                                    Spacer(minLength: 0)
                                    DatePicker("", selection: Binding(get: { dayTimes[d] ?? b }, set: { dayTimes[d] = $0 }), displayedComponents: .hourAndMinute)
                                        .labelsHidden().tint(Theme.ac)
                                }
                            }
                        }
                        .padding(.top, 12)
                    } else {
                        timeBlock(start: from.map { f in Binding(get: { f }, set: { from = $0 }) }, end: Binding(get: { b }, set: { by = $0 })).padding(.top, 14)
                    }
                    if badWindow || windowBad {
                        Text("The window has to start before it ends.").font(Theme.ui(14)).foregroundStyle(Theme.danger).fullWidth().padding(.top, 10)
                    }
                }
                HStack {
                    Text("Minutes (timed habit)").caps(16).foregroundStyle(Theme.tx)
                    Spacer()
                    TextField("0", text: $minutes).keyboardType(.numberPad).multilineTextAlignment(.trailing).font(Theme.ui(16)).foregroundStyle(Theme.tx).frame(width: 70)
                }
                .padding(.top, 14)
                Eyebrow(text: "About", color: Theme.mu, size: 12).padding(.top, 22)
                TextField("Why it matters, and the verse behind it", text: $about, axis: .vertical)
                    .font(Theme.serif(17)).lineSpacing(5).foregroundStyle(Theme.tx).frame(minHeight: 70, alignment: .topLeading)
                    .padding(14).background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.r(14), style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: Theme.r(14), style: .continuous).stroke(Theme.line, lineWidth: 1)).padding(.top, 8)
                Eyebrow(text: "Icon", color: Theme.mu, size: 12).padding(.top, 22)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 7), spacing: 8) {
                    ForEach(Self.icons, id: \.self) { n in
                        Button { icon = n } label: {
                            Ico(name: n, size: 18).foregroundStyle(icon == n ? Theme.onAc : Theme.mu).frame(maxWidth: .infinity).frame(height: 42)
                                .background(icon == n ? Theme.ac : Theme.card, in: RoundedRectangle(cornerRadius: Theme.r(10), style: .continuous))
                        }
                        .buttonStyle(.plain).accessibilityLabel(n)
                    }
                }
                .padding(.top, 8)
                actions.padding(.top, 26)
            }
            .fullWidth().padding(.horizontal, 20).padding(.top, 34).padding(.bottom, 30)
        }
        .background(Theme.bg)
        .onAppear {
            let s = edit.source
            name = s["name"] as? String ?? ""; icon = strOf(s["icon"]) ?? "sun"; days = Days.set(s["days"] as? String) ?? Days.all
            by = strOf(s["by"]).flatMap(Self.time); byWe = strOf(s["byWe"]).flatMap(Self.time)
            from = by == nil ? nil : strOf(s["from"]).flatMap(Self.time); fromWe = nil
            if from != nil { byWe = nil }      // a window is the same on every day
            // a start-by per day; an older habit's weekend time becomes Saturday's and Sunday's
            if from == nil, by != nil {
                for (k, v) in s["byDays"] as? [String: Any] ?? [:] { if let d = Int(k), (0...6).contains(d), let t = strOf(v).flatMap(Self.time) { dayTimes[d] = t } }
                if let we = byWe { for d in [0, 6] where dayTimes[d] == nil { dayTimes[d] = we } }
                // a habit on one day only has one time: that day's
                if days.count == 1, let d = days.first, let t = dayTimes[d] { by = t; dayTimes = [:] }
                dayTimes = dayTimes.filter { $0.value != by && days.contains($0.key) }
                perDay = !dayTimes.isEmpty
            }
            byWe = nil
            minutes = intOf(s["min"]).map(String.init) ?? ""; about = s["about"] as? String ?? ""
            if name.isEmpty { nameFocus = true }
        }
        .confirmationDialog("Remove “\(name)” from your library? Past weeks keep their own copy.", isPresented: $confirmRemove, titleVisibility: .visible) {
            Button("Remove", role: .destructive) { if let id = edit.source["id"] as? String { store.delChip(id) }; dismiss() }
            Button("Cancel", role: .cancel) {}
        }
    }

    private static let dayNames = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    private static func time(_ hm: String) -> Date? { Rules.localDate("2026-01-01", hm) }
    private static func hm(_ d: Date) -> String {
        let c = Rules.cal.dateComponents([.hour, .minute], from: d)
        return String(format: "%02d:%02d", c.hour!, c.minute!)
    }

    /// a window's start is not before its end, on weekdays or on the weekend
    private var windowBad: Bool {
        guard let b = by, let f = from else { return false }
        return f >= b
    }

    /// Any time (0), start by (1) or window (2). Going back to a kind brings back the times it had.
    private func setKind(_ k: Int) {
        badWindow = false
        if let b = by { keptBy = b }
        if let f = from { keptFrom = f }
        switch k {
        case 0: by = nil; from = nil; byWe = nil; fromWe = nil; perDay = false; dayTimes = [:]
        case 1: by = by ?? keptBy ?? Self.time("07:00"); from = nil; fromWe = nil
        default:
            var end = by ?? keptBy ?? Self.time("08:30")!
            if DayClock.minutes(end) < 15 { end = Self.time("08:30")! }
            by = end
            let kept = keptFrom.flatMap { $0 < end ? $0 : nil }
            from = from ?? kept ?? DayClock.date(max(0, DayClock.minutes(end) - 180))
            byWe = nil; fromWe = nil; perDay = false; dayTimes = [:]      // one window for all days
        }
    }

    /// one time ("Start by 10:00 PM"), or a window: the day bar with its two times and its length
    @ViewBuilder private func timeBlock(start: Binding<Date>?, end: Binding<Date>) -> some View {
        if let start {
            VStack(alignment: .leading, spacing: 12) {
                DayRangeBar(from: start, to: end)
                HStack(spacing: 10) {
                    DatePicker("", selection: start, displayedComponents: .hourAndMinute).labelsHidden().tint(Theme.ac)
                    Text("to").font(Theme.ui(16)).foregroundStyle(Theme.tx)
                    DatePicker("", selection: end, displayedComponents: .hourAndMinute).labelsHidden().tint(Theme.ac)
                    Spacer(minLength: 0)
                    Text(DayClock.length(start.wrappedValue, end.wrappedValue)).font(Theme.ui(14)).foregroundStyle(Theme.mu)
                }
            }
        } else {
            HStack(spacing: 10) {
                Text("Start by").font(Theme.ui(16)).foregroundStyle(Theme.tx)
                DatePicker("", selection: end, displayedComponents: .hourAndMinute).labelsHidden().tint(Theme.ac)
                Spacer(minLength: 0)
            }
        }
    }

    @ViewBuilder private var actions: some View {
        VStack(spacing: 12) {
            switch edit.mode {
            case .tray: primary("Save for this week") { save("tray") }
            case .edit:
                primary("Save") { save("save") }
                Button("Remove from library") { confirmRemove = true }.font(Theme.ui(15)).foregroundStyle(Theme.danger)
            case .new:
                primary("Save to library and add") { save("lib") }
                Button("This week only") { save("week") }.caps(16).foregroundStyle(Theme.tx).frame(maxWidth: .infinity).frame(height: 48)
                    .overlay(RoundedRectangle(cornerRadius: Theme.r(14), style: .continuous).stroke(Theme.line, lineWidth: 1))
            }
        }
        .buttonStyle(.plain)
    }
    private func primary(_ t: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            // orange, like "Seal the week" (Eddie, Nov 16 2026); the fixed cream it had showed no button on the light theme
            Text(t).caps(16).foregroundStyle(Theme.onAc).frame(maxWidth: .infinity).frame(height: 50)
                .background(Theme.ac, in: RoundedRectangle(cornerRadius: Theme.r(14), style: .continuous))
        }
    }

    private func save(_ a: String) {
        let nm = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !nm.isEmpty else { needName = true; nameFocus = true; return }
        let d = Days.code(days)
        let ab = about.trimmingCharacters(in: .whitespacesAndNewlines)
        var byS = by.map(Self.hm)
        // a window: its start. It is the same on every day, so it has no weekend times; its start has to come before its end
        let fromS: String? = byS == nil ? nil : from.map(Self.hm)
        let we: String? = nil, fromWeS: String? = nil
        // a start-by per day: `by` is the time most days share, `byDays` the days that differ (only days the habit runs)
        var perS: [String: String]?
        if fromS == nil, let b = by, perDay, days.count > 1,
           let sp = Rules.splitByDays(Dictionary(uniqueKeysWithValues: days.map { ($0, Self.hm(dayTimes[$0] ?? b)) })) {
            byS = sp.by; perS = sp.byDays.isEmpty ? nil : sp.byDays
        }
        if let fromS, let byS, fromS >= byS { badWindow = true; return }
        badWindow = false
        let mn = max(0, min(240, Int(minutes) ?? 0))
        // every field, null when unset (what the web writes when it saves a library habit)
        let full: [String: Any] = ["name": nm, "icon": icon, "by": byS ?? NSNull() as Any, "byWe": we ?? NSNull() as Any,
                                   "from": fromS ?? NSNull() as Any, "fromWe": fromWeS ?? NSNull() as Any, "byDays": perS ?? NSNull() as Any,
                                   "min": mn > 0 ? mn as Any : NSNull(), "about": ab.isEmpty ? NSNull() as Any : ab, "days": d ?? NSNull() as Any]
        switch a {
        case "tray":
            if let id = edit.source["id"] as? String { onTray(id, full) }
        case "save":
            guard let id = edit.source["id"] as? String else { break }
            var doc = store.library.first { $0.id == id }?.raw ?? [:]
            doc["id"] = nil
            doc.merge(full) { $1 }
            store.putChip(id: id, doc)
        default:
            let chipId = newUid()
            if a == "lib" {
                var doc: [String: Any] = ["name": nm, "icon": icon, "order": (store.library.map(\.order).max() ?? -1) + 1]
                doc.merge(PlanView.timing(full)) { $1 }
                store.putChip(id: chipId, doc)
            }
            onAdd(PlanView.habit(full, id: newUid(), chipId: a == "lib" ? chipId : nil))
        }
        dismiss()
    }
}

/// The habit library as a list (Eddie, Nov 29 2026; it was a cloud of chips of uneven widths). One row per habit: icon,
/// name, its days and time. Tapping a row adds it to the week, or takes it out again; the pencil edits the library habit.
/// Last week's habits come first, then the rest by name; the search box narrows the list.
struct HabitPicker: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @Binding var tray: [[String: Any]]
    let lastWeek: Week?
    let onChange: () -> Void
    let onTray: (String, [String: Any]) -> Void
    let onAdd: ([String: Any]) -> Void
    @State private var search = ""
    @State private var chipSheet: ChipEdit?

    /// where the habit sits in this week's list, by library id or by name
    private func at(_ ch: Chip) -> Int? {
        tray.firstIndex { strOf($0["chipId"]) == ch.id || $0["name"] as? String == ch.name }
    }

    var body: some View {
        let lists = Logic.libraryOrder(store.library, last: lastWeek)
        let q = search.trimmingCharacters(in: .whitespaces)
        func match(_ c: Chip) -> Bool { q.isEmpty || c.name.localizedCaseInsensitiveContains(q) }
        let last = lists.last.filter(match), rest = lists.rest.filter(match)
        return ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("Add habits").font(Theme.serif(20)).foregroundStyle(Theme.tx)
                    Spacer()
                    Button("Done") { dismiss() }.caps(16).foregroundStyle(Theme.ac).accessibilityIdentifier("habitsDone")
                }
                if store.library.count > 7 {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass").font(.system(size: 14)).foregroundStyle(Theme.mu2)
                        TextField("Search", text: $search).font(Theme.ui(16)).foregroundStyle(Theme.tx).autocorrectionDisabled()
                    }
                    .padding(.horizontal, 13).frame(height: 42)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.r(12), style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: Theme.r(12), style: .continuous).stroke(Theme.line, lineWidth: 1))
                    .padding(.top, 16)
                }
                Button { chipSheet = ChipEdit(mode: .new, source: [:]) } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "plus").font(.system(size: 15)).foregroundStyle(Theme.ac).frame(width: 24)
                        Text("Write your own").caps(16).foregroundStyle(Theme.ac)
                        Spacer()
                    }
                    .padding(.vertical, 14).contentShape(Rectangle())
                }
                .buttonStyle(.plain).padding(.top, 10)
                if !last.isEmpty {
                    Eyebrow(text: "Last week", color: Theme.mu, size: 12).padding(.top, 14).padding(.bottom, 4)
                    group(last)
                }
                if !rest.isEmpty {
                    Eyebrow(text: last.isEmpty && lists.last.isEmpty ? "Your habits" : "Other habits", color: Theme.mu, size: 12).padding(.top, 22).padding(.bottom, 4)
                    group(rest)
                }
                if last.isEmpty, rest.isEmpty, !q.isEmpty {
                    Text("Nothing called “\(q)”.").font(Theme.serifItalic(16)).foregroundStyle(Theme.mu2).padding(.top, 20)
                }
            }
            .fullWidth().padding(.horizontal, 20).padding(.top, 34).padding(.bottom, 30)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.bg)
        .sheet(item: $chipSheet) { e in
            ChipSheet(edit: e, onTray: onTray, onAdd: onAdd).environmentObject(store)
                .presentationDragIndicator(.visible).presentationCornerRadius(28).presentationBackground(Theme.bg)
        }
    }

    private func group(_ chips: [Chip]) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(chips.enumerated()), id: \.element.id) { n, ch in
                row(ch)
                if n < chips.count - 1 { Rectangle().fill(Theme.rule).frame(height: 1).padding(.leading, 51) }
            }
        }
        .card(16)
    }

    private func row(_ ch: Chip) -> some View {
        let i = at(ch)
        var src = ch.raw; src["id"] = ch.id
        let meta = Commitment(src)?.timeLabel() ?? ""
        return HStack(spacing: 0) {
            Button {
                Haptic.tick()
                if let i { tray.remove(at: i) } else { tray.append(PlanView.habit(ch.raw, id: newUid(), chipId: ch.id)) }
                onChange()
            } label: {
                HStack(spacing: 12) {
                    Ico(name: ch.icon, size: 17).foregroundStyle(i != nil ? Theme.ac : Theme.mu).frame(width: 24)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(ch.name).caps(16).foregroundStyle(Theme.tx).lineLimit(1)
                        if !meta.isEmpty { Text(meta).font(Theme.label(13)).tracking(0.8).foregroundStyle(Theme.mu2).lineLimit(1) }
                    }
                    Spacer(minLength: 6)
                    Image(systemName: i != nil ? "checkmark.circle.fill" : "plus.circle").font(.system(size: 21, weight: .light))
                        .foregroundStyle(i != nil ? Theme.ac : Theme.mu2)
                }
                .padding(.leading, 15).padding(.vertical, 12).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(ch.name).accessibilityValue(i != nil ? "In this week" : "Not added")
            Button { Haptic.tick(); chipSheet = ChipEdit(mode: .edit, source: src) } label: {
                Image(systemName: "pencil").font(.system(size: 14)).foregroundStyle(Theme.mu2).frame(width: 44, height: 44)
            }
            .buttonStyle(.plain).accessibilityLabel("Edit \(ch.name)")
        }
    }
}

/// add questions from the library to this week's (the library is edited in Settings); as many as he wants
struct QuestionPicker: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @Binding var qs: [String]
    let onChange: () -> Void

    var body: some View {
        let a = store.settings.anchorQ
        let groups = [(title: "Anchor", qs: [a])] + Logic.libGroups(store.settings).map { (title: $0.title, qs: $0.qs.filter { $0 != a }) }
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("From the library").font(Theme.serif(20)).foregroundStyle(Theme.tx)
                    Spacer()
                    Button("Done") { dismiss() }.caps(16).foregroundStyle(Theme.ac)
                }
                ForEach(groups, id: \.title) { g in
                    Eyebrow(text: g.title, color: Theme.mu, size: 12).padding(.top, 24).padding(.bottom, 4)
                    ForEach(g.qs.filter { !$0.isEmpty }, id: \.self) { q in
                        let on = qs.contains(q)
                        Button {
                            if on { qs.removeAll { $0 == q } } else { qs.append(q) }
                            Haptic.tick(); onChange()
                        } label: {
                            Text(q).font(Theme.serif(17)).lineSpacing(4).foregroundStyle(Theme.tx).multilineTextAlignment(.leading)
                                .fullWidth().padding(13)
                                .background(on ? Theme.acSoft : Theme.card, in: RoundedRectangle(cornerRadius: Theme.r(12), style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: Theme.r(12), style: .continuous).stroke(on ? Theme.ac : Theme.line, lineWidth: 1))
                        }
                        .buttonStyle(.plain).padding(.top, 8)
                    }
                }
            }
            .fullWidth().padding(.horizontal, 20).padding(.top, 34).padding(.bottom, 30)
        }
        .background(Theme.bg)
    }
}

/// wrapping row layout for the habit chips
struct Flow: Layout {
    var spacing: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let w = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0
        for s in subviews {
            let z = s.sizeThatFits(.unspecified)
            if x > 0, x + z.width > w { x = 0; y += row + spacing; row = 0 }
            x += z.width + spacing; row = max(row, z.height)
        }
        return CGSize(width: w == .infinity ? x : w, height: y + row)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, row: CGFloat = 0
        for s in subviews {
            let z = s.sizeThatFits(.unspecified)
            if x > bounds.minX, x + z.width > bounds.maxX { x = bounds.minX; y += row + spacing; row = 0 }
            s.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(z))
            x += z.width + spacing; row = max(row, z.height)
        }
    }
}
