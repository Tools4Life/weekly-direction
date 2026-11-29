import SwiftUI

/// The week's questions (Eddie, Nov 29 2026: "more involved questions that I create and just want answers to by the end
/// of the week"). He writes them when planning; each is answered in his own words, spoken or typed, any day until the
/// week closes, and a question left unanswered at the close stays unanswered. This replaced the Saturday questions as
/// prompts and the Growth ratings (better / same / worse), which are no longer asked for or shown.
struct WeekQuestions: View {
    let week: Week
    /// the whole answer under each question (the journal, the review, a past week). Without it only whether it is
    /// answered: This Week is where the questions are kept in sight, the answers are read in the journal (Eddie, Nov 29 2026)
    var full = false
    /// nil: only to read
    var onTap: ((String) -> Void)?

    var body: some View {
        let qs = Logic.qsOf(week), open = Logic.openQs(week).count
        if !qs.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                Eyebrow(text: !week.isActive || open == 0 ? "Questions" : "Questions · \(open) to answer", color: week.isActive && open > 0 ? Theme.ac : Theme.mu, size: 12)
                VStack(spacing: 6) {
                    ForEach(qs, id: \.self) { q in
                        if let onTap { Button { Haptic.tick(); onTap(q) } label: { row(q) }.buttonStyle(.plain) } else { row(q) }
                    }
                }
                .padding(.top, 12)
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
                        DictateCard(title: "Speak your answer", onText: spoken).padding(.top, 26)
                        SpokenCompare(key: key, text: $text)
                        Rectangle().fill(Theme.rule).frame(height: 1).padding(.top, 22)
                        TextField("Your answer", text: $text, axis: .vertical)
                            .font(Theme.serif(18)).lineSpacing(6).foregroundStyle(Theme.tx).fullWidth()
                            .focused($writing).padding(.top, 18)
                            .accessibilityIdentifier("answerText")
                    } else {
                        Rectangle().fill(Theme.rule).frame(height: 1).padding(.top, 22)
                        if text.isEmpty { Text("Not answered.").font(Theme.serifItalic(17)).foregroundStyle(Theme.mu2).padding(.top, 18) }
                        else { Text(text).font(Theme.serif(18)).lineSpacing(6).foregroundStyle(Theme.tx).padding(.top, 18) }
                    }
                    // the line being written stays above the keyboard
                    Color.clear.frame(height: 22).id("answerEnd")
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
