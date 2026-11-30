import SwiftUI

/// Close the week (web: openClose / renderClose): the result as recorded, the week's questions with his answers (any
/// still open can be answered here), one free reflection (spoken or typed), and this week's journal, then Close.
/// Closing writes status, closedAt, percentage and reflection, nothing else; a question without an answer stays so.
struct CloseSheet: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    @EnvironmentObject var recorder: Recorder
    let weekId: String
    /// the reflection spoken or typed on this page
    @State private var review = ""
    @FocusState private var writing: Bool
    @State private var loaded = false
    /// the question being answered from this page
    @State private var answering: QPick?

    /// always in reach, like sealing on the plan page
    private var footer: some View {
        Button { close() } label: {
            Text("Close the week").caps(16).foregroundStyle(Theme.onAc)
                .frame(maxWidth: .infinity).frame(height: 52)
                .background(Theme.ac, in: RoundedRectangle(cornerRadius: Theme.r(14), style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("closeWeek")
        .padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 10)
        .background(Theme.bg.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) { Rectangle().fill(Theme.rule).frame(height: 1) }
    }

    /// spoken reflection: tidied, then added to what is already written
    private func spoken(_ raw: String) async -> String? {
        let tidy = await Tidy.clean(store, raw, mode: "reflection")
        let text = tidy ?? raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if let tidy { Spoken.shared.add(Spoken.reviewKey(weekId), raw: raw, clean: tidy, mock: store.isMock) }
        let cur = review.trimmingCharacters(in: .whitespacesAndNewlines)
        review = cur.isEmpty ? text : cur + "\n\n" + text
        return tidy == nil ? Tidy.asSpoken : nil
    }

    var body: some View {
        ScrollViewReader { proxy in
        ScrollView {
            if let w = store.week(weekId) {
                let st = Logic.weekStats(w, store.settings)
                VStack(alignment: .leading, spacing: 0) {
                    Eyebrow(text: Fmt.weekRange(w, store.settings), color: Theme.mu2, size: 12)
                    Text(w.focus).font(Theme.serif(34)).foregroundStyle(Theme.tx).padding(.top, 6)
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        HStack(alignment: .firstTextBaseline, spacing: 1) {
                            Text("\(st.pct)").font(Theme.num(32)).foregroundStyle(Theme.tx)
                            Text("%").font(Theme.num(16)).foregroundStyle(Theme.tx)
                        }
                        Text("\(st.kept) of \(st.days.count) days kept").font(Theme.ui(15)).foregroundStyle(Theme.mu)
                    }
                    .padding(.top, 18)
                    HStack(spacing: 8) {
                        ForEach(st.days, id: \.self) { d in
                            VStack(spacing: 5) {
                                DaySquare(mark: w.marks[Rules.ymd(d)]).frame(height: 30)
                                Text(Fmt.dow[Rules.weekday(d)]).font(Theme.label(12)).tracking(1.2).foregroundStyle(Theme.mu2)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.top, 14)
                    if store.settings.cafOn {
                        let lim = Logic.cafLimit(store.settings, Now.date.addingTimeInterval(86400)), sp = Logic.cafSplit(store.settings, lim)
                        Eyebrow(text: "Caffeine next week", color: Theme.mu, size: 12).padding(.top, 22)
                        Text(lim > 0 ? "Starts at \(lim) mg · AM \(sp.am) · PM \(sp.pm)" : "Caffeine-free").font(Theme.ui(15)).foregroundStyle(Theme.tx).padding(.top, 6)
                    }
                    // the week's questions with what he answered; one still open can be answered before closing
                    if w.qs != nil { WeekQuestions(week: w, full: true) { writing = false; answering = QPick(q: $0) }.padding(.top, 28) }
                    DictateCard(title: "Reflect on this week", autoStart: router.dictateOnOpen, onText: spoken).padding(.top, 28)
                    SpokenCompare(key: Spoken.reviewKey(weekId), text: $review)
                    Rectangle().fill(Theme.rule).frame(height: 1).padding(.top, 22)
                    line(text: $review, placeholder: "Your reflection").focused($writing).padding(.top, 18)
                    // the line being written stays above the keyboard
                    Color.clear.frame(height: 22).id("reviewEnd")
                    Rectangle().fill(Theme.rule).frame(height: 1)
                    Eyebrow(text: "This week’s journal", color: Theme.mu, size: 12).padding(.top, 18)
                    // to read while reflecting; entries are edited in the journal, not here
                    let blocks = Journal.blocks(w.liveRefl)
                    if blocks.isEmpty {
                        Text("Nothing written this week.").font(Theme.serifItalic(16)).foregroundStyle(Theme.mu2).padding(.top, 10)
                    }
                    ForEach(blocks) { b in
                        VStack(alignment: .leading, spacing: 5) {
                            if let d = b.d { Text(b.t.map { "\(d), \($0)" } ?? d).font(Theme.serifItalic(13)).foregroundStyle(Theme.mu2) }
                            Text(b.read).font(Theme.serif(17)).lineSpacing(6).foregroundStyle(Theme.tx)
                        }
                        .fullWidth().padding(.top, 16)
                    }
                }
                .fullWidth().padding(.horizontal, 20).padding(.top, 10).padding(.bottom, 30).id("top")
                .onAppear {
                    guard !loaded else { return }
                    loaded = true
                    router.dictateOnOpen = false
                    review = ReviewDraft.get(store, weekId)
                }
            }
        }
        .onChange(of: review) { _, t in
            ReviewDraft.set(store, weekId, t)
            if writing { proxy.scrollTo("reviewEnd", anchor: .bottom) }
        }
        .onChange(of: writing) { _, on in
            if on { DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { withAnimation(.easeOut(duration: 0.2)) { proxy.scrollTo("reviewEnd", anchor: .bottom) } } }
        }
        }
        .scrollDismissesKeyboard(.interactively)
        // nothing scrolls under the sheet's grabber
        .safeAreaInset(edge: .top, spacing: 0) { Theme.bg.frame(height: 26) }
        .safeAreaInset(edge: .bottom, spacing: 0) { if store.week(weekId) != nil { footer } }
        .background(Theme.bg)
        .sheet(item: $answering) { p in
            AnswerSheet(weekId: weekId, q: p.q).environmentObject(store).environmentObject(recorder)
                .presentationDragIndicator(.visible).presentationCornerRadius(28).presentationBackground(Theme.bg)
        }
    }

    /// writing straight on the page: no box around it
    private func line(text: Binding<String>, placeholder: String) -> some View {
        ParagraphField(text: text, placeholder: placeholder, font: Theme.serif(18), lineSpacing: 6)
            .foregroundStyle(Theme.tx).fullWidth()
    }

    /// what is saved as the week's reflection: the journal as it stands, then this reflection as one more stamped entry
    /// (the same shape as a journal entry, so it has no blank lines inside)
    private func joined() -> String {
        let r = (store.week(weekId)?.liveRefl ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return Journal.appended(r, at: Now.date, text: review) ?? r
    }

    private func close() {
        guard let cur = store.week(weekId), cur.isActive else { router.sheet = nil; return }
        let st = Logic.weekStats(cur, store.settings), text = joined()
        let fields: [String: Any] = ["status": "closed", "closedAt": Now.ms, "percentage": st.pct, "reflection": text]
        store.patchWeek(cur, fields)
        ReviewDraft.set(store, weekId, "")
        Spoken.shared.clear(Spoken.reviewKey(weekId), mock: store.isMock)
        for q in Logic.qsOf(cur) { Spoken.shared.clear(Spoken.answerKey(weekId, q), mock: store.isMock) }
        // the summary reads his answers too, each under its question
        let asked = Logic.qsOf(cur).filter { !cur.answer($0).isEmpty }.map { "Question: \($0)\nAnswer: \(cur.answer($0))" }.joined(separator: "\n\n")
        let whole = [text, asked].filter { !$0.isEmpty }.joined(separator: "\n\n")
        Haptic.success()
        Sound.play(.day, store.settings)
        router.sheet = nil
        router.selK = nil
        let store = store, id = weekId, focus = cur.focus
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { router.cover = .closed(id) }
        Task { try? await Task.sleep(nanoseconds: 800_000_000); await Summary.write(store: store, weekId: id, focus: focus, text: whole) }
    }
}

/// The reflection being written at the review, kept on this phone only (never in Firestore) until the week is closed:
/// swiping the sheet away, a recording from the widget or leaving the app must not lose it.
@MainActor enum ReviewDraft {
    /// sample data and practice mode keep it in memory only
    private static var mem: [String: String] = [:]
    static func get(_ store: Store, _ id: String) -> String {
        store.isMock ? mem[id] ?? "" : UserDefaults.standard.string(forKey: "reviewDraft." + id) ?? ""
    }
    static func set(_ store: Store, _ id: String, _ text: String) {
        let empty = text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        if store.isMock { mem[id] = empty ? nil : text }
        else if empty { UserDefaults.standard.removeObject(forKey: "reviewDraft." + id) }
        else { UserDefaults.standard.set(text, forKey: "reviewDraft." + id) }
    }
}

/// AI week summary (web: sumWeek): asked once after closing, stored beside the reflection, never replacing it
enum Summary {
    static let url = URL(string: "https://us-central1-ops-hub-9bebc.cloudfunctions.net/summarize")!

    @MainActor static func write(store: Store, weekId: String, focus: String, text: String) async {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard store.online, t.count >= 20, store.week(weekId)?.summary == nil else { return }
        do {
            var req = URLRequest(url: url)
            req.httpMethod = "POST"
            req.setValue("Bearer " + (try await store.token()), forHTTPHeaderField: "Authorization")
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONSerialization.data(withJSONObject: ["text": t, "focus": focus])
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard (resp as? HTTPURLResponse)?.statusCode == 200,
                  let s = ((try? JSONSerialization.jsonObject(with: data)) as? [String: Any])?["summary"] as? String,
                  let cur = store.week(weekId), cur.summary == nil else { return }
            store.patchWeek(cur, ["summary": s.trimmingCharacters(in: .whitespacesAndNewlines), "summaryAt": Date().timeIntervalSince1970 * 1000])
        } catch {}
    }
}

/// The week's close (web: closeMoment): the % counts up and the days fill in. Planning the next week is a button here;
/// it never opens by itself.
struct ClosedMoment: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    let weekId: String
    @State private var shown = 0
    @State private var lit = 0

    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            if let w = store.week(weekId) {
                let st = Logic.weekStats(w, store.settings)
                Eyebrow(text: "Week closed", color: Theme.mu2, size: 12)
                Text(w.focus).font(Theme.serif(34)).foregroundStyle(Theme.tx).padding(.top, 10)
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text("\(shown)").font(Theme.num(72)).foregroundStyle(Theme.tx).contentTransition(.numericText())
                    Text("%").font(Theme.ui(24)).foregroundStyle(Theme.mu)
                }
                .padding(.top, 18)
                Text("\(st.kept) of \(st.days.count) days kept").font(Theme.ui(15)).foregroundStyle(Theme.mu)
                HStack(spacing: 8) {
                    ForEach(Array(st.days.enumerated()), id: \.offset) { i, d in
                        VStack(spacing: 5) {
                            DaySquare(mark: i < lit ? w.marks[Rules.ymd(d)] : nil).frame(width: 34, height: 30)
                            Text(Fmt.dow[Rules.weekday(d)]).font(Theme.label(12)).foregroundStyle(Theme.mu2)
                        }
                    }
                }
                .padding(.top, 26)
                .onAppear { run(st) }
            }
            Spacer()
            Button { router.cover = .plan(replan: nil) } label: {
                Text("Plan the next week").caps(16).foregroundStyle(Theme.onAc)
                    .frame(maxWidth: .infinity).frame(height: 54)
                    .background(Theme.ac, in: RoundedRectangle(cornerRadius: Theme.r(16), style: .continuous))
            }
            .buttonStyle(.plain)
            Button("Later") { router.cover = nil }.caps(16).foregroundStyle(Theme.mu).padding(.top, 18).padding(.bottom, 24)
        }
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.bg.ignoresSafeArea())
    }

    private func run(_ st: Logic.WeekStats) {
        for i in 0...20 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3 + Double(i) * 0.045) {
                let k = Double(i) / 20, e = 1 - pow(1 - k, 3)
                withAnimation(.linear(duration: 0.04)) { shown = Int((Double(st.pct) * e).rounded()) }
            }
        }
        for i in 0..<st.days.count {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45 + Double(i) * 0.11) { withAnimation(.spring(response: 0.3)) { lit = i + 1 } }
        }
    }
}
