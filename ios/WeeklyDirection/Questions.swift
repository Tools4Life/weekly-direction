import SwiftUI

/// The week's questions (Eddie, Nov 29 2026: "more involved questions that I create and just want answers to by the end
/// of the week"). He writes them when planning; each is answered in his own words, spoken or typed, any day until the
/// week closes, and a question left unanswered at the close stays unanswered. This replaced the Saturday questions as
/// prompts and the Growth ratings (better / same / worse), which are no longer asked for or shown.
struct WeekQuestions: View {
    let week: Week
    /// the whole answer under each question (the questions page, the review, a past week's log). Without it only whether
    /// it is answered
    var full = false
    /// false on the questions page, which has its own title
    var heading = true
    /// nil: only to read
    var onTap: ((String) -> Void)?

    var body: some View {
        let qs = Logic.qsOf(week), open = Logic.openQs(week).count
        if !qs.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                if heading { Eyebrow(text: !week.isActive || open == 0 ? "Questions" : "Questions · \(open) to answer", color: week.isActive && open > 0 ? Theme.ac : Theme.mu, size: 12) }
                VStack(spacing: 6) {
                    ForEach(qs, id: \.self) { q in
                        if let onTap { Button { Haptic.tick(); onTap(q) } label: { row(q) }.buttonStyle(.plain) } else { row(q) }
                    }
                }
                .padding(.top, heading ? 12 : 0)
            }
        }
    }

    private func row(_ q: String) -> some View {
        let a = week.answer(q)
        return VStack(alignment: .leading, spacing: 8) {
            Text(q).font(Theme.serif(17)).lineSpacing(4).foregroundStyle(Theme.tx).multilineTextAlignment(.leading)
            if a.isEmpty {
                Eyebrow(text: week.isActive ? "Not answered yet" : "Not answered", color: week.isActive ? Theme.ac : Theme.mu2, size: 11)
            } else if full {
                // set apart from the question (Eddie, Nov 30 2026: they ran together): a rule, then the answer softer and italic
                Rectangle().fill(Theme.rule).frame(height: 1).padding(.vertical, 4)
                Text(a).font(Theme.serifItalic(17)).lineSpacing(6).foregroundStyle(Theme.mu).multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark").font(.system(size: 10, weight: .semibold)).foregroundStyle(Theme.mu2)
                    Eyebrow(text: "Answered", color: Theme.mu2, size: 11)
                }
            }
        }
        .fullWidth().padding(.horizontal, 16).padding(.vertical, 14).card(16)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

/// The journal's one line for the week's questions: how many are answered, and a tap opens their page. The questions
/// are not on This Week (that page is today's habits) and not spread down the journal (Eddie, Nov 29 2026: "a click-in
/// menu or page... a focus page of questions for the week").
struct QuestionsRow: View {
    let week: Week
    let open: () -> Void

    var body: some View {
        let qs = Logic.qsOf(week), left = Logic.openQs(week).count
        if !qs.isEmpty {
            Button { Haptic.tick(); open() } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Questions").caps(16).foregroundStyle(Theme.tx)
                        Eyebrow(text: "\(qs.count - left) of \(qs.count) answered", color: week.isActive && left > 0 ? Theme.ac : Theme.mu2, size: 11)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").font(.system(size: 13, weight: .medium)).foregroundStyle(Theme.mu2)
                }
                .fullWidth().padding(.horizontal, 16).padding(.vertical, 14).card(16)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain).accessibilityIdentifier("questionsRow")
        }
    }
}

/// The week's questions on their own page: each question with its whole answer. In the open week a tap opens the
/// question to speak or write the answer, or to add to it; a closed week is only read.
struct QuestionsPage: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var recorder: Recorder
    @Environment(\.dismiss) private var dismiss
    let weekId: String
    /// where the back button returns to
    var back = "Journal"
    @State private var answering: QPick?
    @State private var editing = false

    /// the line under the title in the open week
    static func subtitle(open: Int) -> String {
        open == 0 ? "Reflections for the week. All answered." : "Reflections for the week. \(open) open."
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { dismiss() } label: {
                    HStack(spacing: 10) { Image(systemName: "chevron.left").font(.system(size: 15, weight: .medium)); Text(back) }
                        .foregroundStyle(Theme.mu)
                }
                Spacer()
            }
            .caps(16).buttonStyle(.plain)
            .padding(.horizontal, 24).frame(height: 52)
            ScrollView {
                if let w = store.week(weekId) {
                    let left = Logic.openQs(w).count
                    VStack(alignment: .leading, spacing: 0) {
                        Eyebrow(text: "\(w.focus) · \(Fmt.weekRange(w, store.settings))", color: Theme.ac)
                        // wording (Eddie, Nov 30 2026): the questions are for weekly reflection and learning
                        Text("Questions").font(Theme.jserif(34)).foregroundStyle(Theme.tx).padding(.top, 6)
                        if w.isActive {
                            Text(Self.subtitle(open: left))
                                .font(Theme.jitalic(16)).foregroundStyle(Theme.mu).padding(.top, 8)
                                .accessibilityIdentifier("questionsSubtitle")
                        }
                        if w.isActive { WeekQuestions(week: w, full: true, heading: false) { answering = QPick(q: $0) }.padding(.top, 22) }
                        else { WeekQuestions(week: w, full: true, heading: false).padding(.top, 22) }
                        // any number of questions; changed here or in Edit the week (Eddie, Nov 30 2026)
                        if w.isActive {
                            Button { Haptic.tick(); editing = true } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "pencil").font(.system(size: 13, weight: .medium))
                                    Text("Edit questions").caps(14)
                                }
                                .foregroundStyle(Theme.ac).frame(height: 44).contentShape(Rectangle())
                            }
                            .buttonStyle(.plain).padding(.top, 10).accessibilityIdentifier("editQuestions")
                        }
                    }
                    .fullWidth().padding(.horizontal, 24).padding(.top, 12).padding(.bottom, 50)
                }
            }
            .scrollIndicators(.hidden)
        }
        .background(Theme.bg.ignoresSafeArea())
        // `-MockEditQs 1`: open with the edit sheet up (screenshots)
        .onAppear { if UserDefaults.standard.bool(forKey: "MockEditQs") { DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { editing = true } } }
        .sheet(isPresented: $editing) {
            QuestionsEditSheet(weekId: weekId).environmentObject(store)
                .presentationDragIndicator(.visible).presentationCornerRadius(28).presentationBackground(Theme.bg)
        }
        .sheet(item: $answering) { p in
            AnswerSheet(weekId: weekId, q: p.q).environmentObject(store).environmentObject(recorder)
                .presentationDragIndicator(.visible).presentationCornerRadius(28).presentationBackground(Theme.bg)
        }
    }
}

/// One question and its answer: speak it or write it. It is saved when the sheet closes and after every dictation, so
/// nothing spoken is lost by swiping the sheet away. A closed week's answer is only read.
struct AnswerSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let weekId: String
    let q: String
    @State private var text = ""
    @State private var loaded = false
    @State private var writing = false
    /// the writing field is shown before there is any text (he tapped Write it)
    @State private var typing = false

    /// the words as spoken are kept per question, on this phone only (see `Spoken`)
    private var key: String { Spoken.answerKey(weekId, q) }
    private var active: Bool { store.week(weekId)?.isActive ?? false }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Eyebrow(text: "Question", color: Theme.ac, size: 12)
                    Text(q).font(Theme.serif(24)).lineSpacing(5).foregroundStyle(Theme.tx).padding(.top, 8)
                    if active {
                        // the answer sits right under its question, with no placeholder words (Eddie, Nov 29 2026); speaking
                        // or writing more comes after it, since an answer is added to over the week
                        if !text.isEmpty || typing {
                            ParagraphField(text: $text, size: 18, lineSpacing: 6, focused: $writing)
                                .foregroundStyle(Theme.tx).fullWidth().padding(.top, 20)
                                .accessibilityIdentifier("answerText")
                            // the line being written stays above the keyboard
                            Color.clear.frame(height: 1).id("answerEnd")
                        }
                        DictateCard(title: text.isEmpty ? "Speak your answer" : "Add to it by voice", onText: spoken).padding(.top, 26)
                        SpokenCompare(key: key, text: $text)
                        if text.isEmpty, !typing {
                            Button { Haptic.tick(); typing = true; DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { writing = true } } label: {
                                HStack(spacing: 14) {
                                    Image(systemName: "pencil").font(.system(size: 18, weight: .medium)).foregroundStyle(Theme.tx)
                                        .frame(width: 46, height: 46).background(Theme.card2, in: Circle())
                                    Text("Write it").caps(16).foregroundStyle(Theme.tx)
                                    Spacer(minLength: 0)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain).accessibilityIdentifier("answerWrite").padding(.top, 14)
                        }
                    } else {
                        Rectangle().fill(Theme.rule).frame(height: 1).padding(.top, 22)
                        if text.isEmpty { Text("Not answered.").font(Theme.serifItalic(17)).foregroundStyle(Theme.mu2).padding(.top, 18) }
                        else { Text(text).font(Theme.serif(18)).lineSpacing(6).foregroundStyle(Theme.tx).padding(.top, 18) }
                    }
                }
                .fullWidth().padding(.horizontal, 20).padding(.top, 10).padding(.bottom, 30)
            }
            .onChange(of: text) { _, _ in if writing { proxy.scrollTo("answerEnd", anchor: .bottom) } }
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .top, spacing: 0) { Theme.bg.frame(height: 26) }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button { save(); dismiss() } label: {
                Text(active ? "Save" : "Close").caps(16).foregroundStyle(Theme.onAc)
                    .frame(maxWidth: .infinity).frame(height: 52)
                    .background(Theme.ac, in: RoundedRectangle(cornerRadius: Theme.r(14), style: .continuous))
            }
            .buttonStyle(.plain).accessibilityIdentifier("answerSave")
            .padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 10)
            .background(Theme.bg.ignoresSafeArea(edges: .bottom))
            .overlay(alignment: .top) { Rectangle().fill(Theme.rule).frame(height: 1) }
        }
        .background(Theme.bg)
        .onAppear {
            guard !loaded else { return }
            loaded = true
            text = store.week(weekId)?.answer(q) ?? ""
        }
        .onDisappear(perform: save)
    }

    /// field-level: only `qa` is written, and only when the answer changed
    private func save() {
        guard loaded, let w = store.week(weekId), w.isActive else { return }
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard t != w.answer(q) else { return }
        store.patchWeek(w, ["qa": Logic.qaSet(w, q, t, at: Now.ms)])
    }

    /// a spoken answer: lightly cleaned, added to what is already written, and saved at once
    private func spoken(_ raw: String) async -> String? {
        let tidy = await Tidy.clean(store, raw, mode: "reflection")
        let said = tidy ?? raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if let tidy { Spoken.shared.add(key, raw: raw, clean: tidy, mock: store.isMock) }
        let cur = text.trimmingCharacters(in: .whitespacesAndNewlines)
        text = cur.isEmpty ? said : cur + "\n\n" + said
        save()
        return tidy == nil ? Tidy.asSpoken : nil
    }
}

/// a question picked to answer from a page that is itself a sheet (the review)
struct QPick: Identifiable {
    let q: String
    var id: String { q }
}

/// The open week's questions, changed from the Questions page: reword one in place, write one, pull from the library, take
/// one out. A question that already has an answer cannot be taken out (its answer would be hidden), and rewording it moves
/// its answer to the new words (Eddie, Nov 30 2026: "can i edit my question in the journal"). Saved when the sheet closes,
/// however it closes: `qs`, and `qa` only when an answered question was reworded.
struct QuestionsEditSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let weekId: String
    /// a question as it is being edited; `original` is its words when the sheet opened (nil: added here)
    struct Row: Identifiable { let id = UUID(); var text: String; let original: String? }
    @State private var rows: [Row] = []
    @State private var newQ = ""
    @State private var loaded = false
    @State private var pickQs = false
    @FocusState private var editing: UUID?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("This week's questions").font(Theme.serif(20)).foregroundStyle(Theme.tx)
                    Spacer()
                    Button("Done") { dismiss() }.caps(16).foregroundStyle(Theme.ac).accessibilityIdentifier("editQuestionsDone")
                }
                HStack {
                    Eyebrow(text: rows.count == 1 ? "1 question" : "\(rows.count) questions", color: Theme.mu, size: 12)
                    Spacer()
                    Button("From library") { pickQs = true }.caps(14).foregroundStyle(Theme.ac)
                }
                .padding(.top, 26)
                Text("Tap a question to change its words.").font(Theme.serifItalic(15)).foregroundStyle(Theme.mu).padding(.top, 6)
                list.padding(.top, 10)
            }
            .fullWidth().padding(.horizontal, 20).padding(.top, 34).padding(.bottom, 30)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.bg)
        .onAppear {
            guard !loaded, let w = store.week(weekId) else { return }
            rows = Logic.qsOf(w).map { Row(text: $0, original: $0) }; loaded = true
        }
        .onDisappear(perform: save)
        .sheet(isPresented: $pickQs) {
            QuestionPicker(qs: libraryBinding, onChange: {}).environmentObject(store)
                .presentationDragIndicator(.visible).presentationCornerRadius(28).presentationBackground(Theme.bg)
        }
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach($rows) { $r in
                HStack(alignment: .top, spacing: 8) {
                    TextField("Question", text: $r.text, axis: .vertical)
                        .font(Theme.serif(17)).lineSpacing(5).foregroundStyle(Theme.tx).fullWidth()
                        .focused($editing, equals: r.id)
                        // a question is one line: Return finishes it
                        .onChange(of: r.text) { _, t in if t.contains("\n") { r.text = t.replacingOccurrences(of: "\n", with: ""); editing = nil } }
                        .accessibilityIdentifier("questionText")
                    if isAnswered(r) {
                        Eyebrow(text: "Answered", color: Theme.mu2, size: 11).frame(height: 30)
                    } else {
                        Button { Haptic.tick(); rows.removeAll { $0.id == r.id } } label: {
                            Image(systemName: "xmark").font(.system(size: 12, weight: .medium)).foregroundStyle(Theme.mu2).frame(width: 30, height: 30)
                        }
                        .buttonStyle(.plain).accessibilityLabel("Remove question")
                    }
                }
                .padding(.leading, 15).padding(.trailing, 8).padding(.vertical, 12)
                Rectangle().fill(Theme.rule).frame(height: 1).padding(.leading, 15)
            }
            HStack(alignment: .top, spacing: 8) {
                TextField("Write a question", text: $newQ, axis: .vertical)
                    .font(Theme.serif(17)).lineSpacing(5).foregroundStyle(Theme.tx)
                    .accessibilityIdentifier("newQuestion")
                    .onChange(of: newQ) { _, t in if t.contains("\n") { addNew() } }
                if !newQ.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Button("Add") { addNew() }.caps(14).foregroundStyle(Theme.ac).buttonStyle(.plain).frame(height: 30)
                }
            }
            .padding(.leading, 15).padding(.trailing, 12).padding(.vertical, 12)
        }
        .card(16)
    }

    /// the library picker works on words: what it adds becomes a new row, what it takes out goes (never an answered one)
    private var libraryBinding: Binding<[String]> {
        Binding(get: { rows.map(\.text) }, set: { new in
            var out = rows.filter { new.contains($0.text) || isAnswered($0) }
            for q in new where !out.contains(where: { $0.text == q }) { out.append(Row(text: q, original: nil)) }
            rows = out
        })
    }

    private var answeredQs: Set<String> {
        guard let w = store.week(weekId) else { return [] }
        return Set(Logic.qsOf(w).filter { !w.answer($0).isEmpty })
    }
    private func isAnswered(_ r: Row) -> Bool { r.original.map { answeredQs.contains($0) } ?? false }

    private func addNew() {
        let t = Logic.cleanQs([newQ]).first
        newQ = ""
        if let t, !rows.contains(where: { $0.text == t }) { Haptic.tick(); rows.append(Row(text: t, original: nil)) }
    }

    private func save() {
        guard loaded, let w = store.week(weekId), w.isActive else { return }
        let r = Self.result(rows.map { ($0.text, $0.original) }, newQ: newQ, answered: answeredQs)
        var fields: [String: Any] = [:]
        if r.qs != Logic.qsOf(w) { fields["qs"] = r.qs }
        if !r.renames.isEmpty { fields["qa"] = Logic.qaRenamed(w, r.renames) }
        if !fields.isEmpty { store.patchWeek(w, fields) }
    }

    /// what the sheet saves: the questions as written (an answered one left empty, or reworded into another question's
    /// words, keeps its old words), and which answered questions were reworded
    static func result(_ rows: [(text: String, original: String?)], newQ: String, answered: Set<String>)
        -> (qs: [String], renames: [(from: String, to: String)]) {
        var texts: [String] = [], renames: [(from: String, to: String)] = []
        for r in rows {
            var t = Logic.cleanQs([r.text]).first ?? ""
            if let o = r.original, answered.contains(o), t.isEmpty || texts.contains(t) { t = o }
            texts.append(t)
            if let o = r.original, answered.contains(o), t != o { renames.append((o, t)) }
        }
        return (Logic.cleanQs(texts + [newQ]), renames)
    }
}

/// The week's question list as an editable card: each question with an x, then a field to write a new one (return or
/// Add). Questions in `locked` have an answer and show "Answered" in place of the x. Used by Plan and the Questions page.
struct QuestionListEditor: View {
    @Binding var qs: [String]
    @Binding var newQ: String
    var locked: Set<String> = []
    let onChange: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(qs, id: \.self) { q in
                HStack(alignment: .top, spacing: 8) {
                    Text(q).font(Theme.serif(17)).lineSpacing(5).foregroundStyle(Theme.tx).fullWidth()
                    if locked.contains(q) {
                        Eyebrow(text: "Answered", color: Theme.mu2, size: 11).frame(height: 30)
                    } else {
                        Button { Haptic.tick(); qs.removeAll { $0 == q }; onChange() } label: {
                            Image(systemName: "xmark").font(.system(size: 12, weight: .medium)).foregroundStyle(Theme.mu2).frame(width: 30, height: 30)
                        }
                        .buttonStyle(.plain).accessibilityLabel("Remove question")
                    }
                }
                .padding(.leading, 15).padding(.trailing, 8).padding(.vertical, 12)
                Rectangle().fill(Theme.rule).frame(height: 1).padding(.leading, 15)
            }
            HStack(alignment: .top, spacing: 8) {
                TextField("Write a question", text: $newQ, axis: .vertical)
                    .font(Theme.serif(17)).lineSpacing(5).foregroundStyle(Theme.tx)
                    .accessibilityIdentifier("newQuestion")
                    // return adds it: a question is one line
                    .onChange(of: newQ) { _, t in if t.contains("\n") { add() } }
                if !newQ.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Button("Add") { add() }.caps(14).foregroundStyle(Theme.ac).buttonStyle(.plain).frame(height: 30)
                }
            }
            .padding(.leading, 15).padding(.trailing, 12).padding(.vertical, 12)
        }
        .card(16)
    }

    private func add() {
        let n = Logic.cleanQs(qs + [newQ])
        newQ = ""
        if n != qs { qs = n; Haptic.tick(); onChange() }
    }
}
