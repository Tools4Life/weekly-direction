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
                Text(a).font(Theme.serif(17)).lineSpacing(6).foregroundStyle(Theme.tx).multilineTextAlignment(.leading)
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
                        Text("Questions").font(Theme.jserif(34)).foregroundStyle(Theme.tx).padding(.top, 6)
                        if w.isActive {
                            Text(left == 0 ? "All answered. Tap one to add to it." : "\(left) to answer before the week closes. Tap one to answer it.")
                                .font(Theme.jitalic(16)).foregroundStyle(Theme.mu).padding(.top, 8)
                        }
                        if w.isActive { WeekQuestions(week: w, full: true, heading: false) { answering = QPick(q: $0) }.padding(.top, 22) }
                        else { WeekQuestions(week: w, full: true, heading: false).padding(.top, 22) }
                    }
                    .fullWidth().padding(.horizontal, 24).padding(.top, 12).padding(.bottom, 50)
                }
            }
            .scrollIndicators(.hidden)
        }
        .background(Theme.bg.ignoresSafeArea())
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
    @FocusState private var writing: Bool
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
                            TextField("", text: $text, axis: .vertical)
                                .font(Theme.serif(18)).lineSpacing(6).foregroundStyle(Theme.tx).fullWidth()
                                .focused($writing).padding(.top, 20)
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
