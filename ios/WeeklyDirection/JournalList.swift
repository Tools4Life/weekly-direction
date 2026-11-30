import SwiftUI

// Mic-first layout (Eddie, Nov 9 2026): the mic lives in the tab bar, This Week shows the latest thought, and Reflect
// is a plain list of the journal. Layout only: entries are read and written exactly as before.

/// what the recorder is doing, and anything still waiting to upload (was the line above the old mic)
struct RecorderStatus: View {
    @EnvironmentObject var recorder: Recorder
    var body: some View {
        if recorder.sending || recorder.message != nil || recorder.pending > 0 {
            HStack(spacing: 10) {
                if recorder.sending { Text("Transcribing…") }
                else if let m = recorder.message { Text(m) }
                if recorder.pending > 0, !recorder.sending {
                    Text("\(recorder.pending) waiting ·")
                    Button("Retry") { Task { await recorder.flush() } }.foregroundStyle(Theme.ac)
                }
            }
            .font(Theme.ui(14)).foregroundStyle(Theme.mu)
        }
    }
}

/// This Week: the most recent thought of the week, one tap from the whole journal
struct LatestThought: View {
    @EnvironmentObject var router: Router
    @EnvironmentObject var recorder: Recorder
    let week: Week

    var body: some View {
        let e = Journal.entries(week.liveRefl).last
        VStack(alignment: .leading, spacing: 8) {
        RecorderStatus()
        Button { router.cover = .weekPage(week.id) } label: {
            HStack(alignment: .top, spacing: 12) {
                Rectangle().fill(Theme.ac).frame(width: 2)
                VStack(alignment: .leading, spacing: 5) {
                    if recorder.sending, let heard = recorder.draftText {
                        Eyebrow(text: "Just now · transcribing", color: Theme.ac)
                        Text(heard).font(Theme.serif(16)).lineSpacing(4).foregroundStyle(Theme.mu).lineLimit(2).multilineTextAlignment(.leading)
                    } else if !recorder.sending, let p = recorder.waiting.last {
                        Eyebrow(text: "\(Fmt.clock(p.at)) · waiting to send", color: Theme.ac)
                        Text(p.text ?? "Voice note, \(Fmt.mmss(Double(p.seconds)))").font(Theme.serif(16)).lineSpacing(4).foregroundStyle(Theme.mu)
                            .lineLimit(2).multilineTextAlignment(.leading)
                    } else if let e, let d = e.d, let t = e.t {
                        Eyebrow(text: "Latest thought · \(d == Fmt.dowl[Rules.weekday(Now.date)] ? "Today" : d) \(t)", color: Theme.mu2)
                        Text(e.x).font(Theme.serif(16)).lineSpacing(4).foregroundStyle(Theme.tx).lineLimit(2).multilineTextAlignment(.leading)
                    } else {
                        Eyebrow(text: "Thoughts", color: Theme.mu2)
                        Text("Tap the mic to leave the first one this week.").font(Theme.serifItalic(16)).foregroundStyle(Theme.mu)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.system(size: 12, weight: .medium)).foregroundStyle(Theme.mu2).padding(.top, 3)
            }
            .padding(.vertical, 4)
            .fixedSize(horizontal: false, vertical: true)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        }
    }
}

/// A week's AI summary: an accent rule down the side, its own label and italic text, so it never reads as an entry
struct SummaryBlock: View {
    let text: String
    var size: CGFloat = 18
    var lines: Int? = nil
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Rectangle().fill(Theme.ac).frame(width: 2)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles").font(.system(size: 10)).foregroundStyle(Theme.ac)
                    Eyebrow(text: "AI summary", color: Theme.ac)
                }
                Text(text).font(Theme.jitalic(size)).lineSpacing(size * 0.34).foregroundStyle(Theme.tx)
                    .lineLimit(lines).multilineTextAlignment(.leading)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Reflect as a plain reading list: this week's entries, newest first, then earlier weeks
struct JournalList: View {
    @EnvironmentObject var recorder: Recorder
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router

    var body: some View {
        let past = store.weeks.filter { w in
            w.status == "closed" && (!(w.reflection.isEmpty ? w.liveRefl : w.reflection).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || w.summary != nil)
        }.sorted { $0.sealedAtMs > $1.sealedAtMs }
        let earlier = router.journalView == "earlier"
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("Journal").font(Theme.jserif(34)).foregroundStyle(Theme.tx)
                    Spacer()
                }
                // two pages, not one scroll (Eddie, Nov 29 2026: "make this week and prior weeks feel like distinct focus pages")
                Seg(options: [("week", "This week"), ("earlier", "Earlier weeks")], value: $router.journalView).padding(.top, 14)
                RecorderStatus().padding(.top, 10)
                if !earlier, store.activeWeek == nil {
                    Text("No week is open.").font(Theme.jitalic(17)).foregroundStyle(Theme.mu2).padding(.top, 24)
                }
                if !earlier, let w = store.activeWeek {
                    // this week's focus word leads the page, as large as the earlier weeks' names are small
                    // adding an entry looks and sits the same as adding a prayer: "+ NEW" at the right of the section line
                    HStack {
                        Eyebrow(text: Fmt.weekRange(w, store.settings), color: Theme.ac)
                        Spacer()
                        Button { router.cover = .write } label: {
                            HStack(spacing: 8) { Image(systemName: "plus").font(.system(size: 15)); Text("New").caps(16) }.foregroundStyle(Theme.ac)
                        }
                        .buttonStyle(.plain).accessibilityIdentifier("newEntry")
                    }
                    .padding(.top, 20)
                    Text(w.focus).font(Theme.jserif(30)).foregroundStyle(Theme.tx).padding(.top, 4).padding(.bottom, 4)
                    QuestionsRow(week: w) { router.cover = .questions(w.id) }.padding(.top, 10).padding(.bottom, 6)
                    let ents = Array(Journal.entries(w.liveRefl).reversed())
                    // recordings still on the phone hold their place here until they are written down
                    ForEach(recorder.waiting.reversed()) { p in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 7) {
                                Image(systemName: "arrow.up.circle").font(.system(size: 12)).foregroundStyle(Theme.ac)
                                Text("\(Fmt.dowl[Rules.weekday(p.at)] == Fmt.dowl[Rules.weekday(Now.date)] ? "Today" : Fmt.dowl[Rules.weekday(p.at)]), \(Fmt.clock(p.at)) · waiting to send")
                                    .font(Theme.jitalic(13)).foregroundStyle(Theme.ac)
                            }
                            Text(p.text ?? "Voice note, \(Fmt.mmss(Double(p.seconds)))").font(Theme.jserif(17)).lineSpacing(7).foregroundStyle(Theme.mu)
                        }
                        .fullWidth().padding(.vertical, 16)
                        Rectangle().fill(Theme.rule).frame(height: 1)
                    }
                    if ents.isEmpty, recorder.waiting.isEmpty {
                        Text("Nothing yet this week.").font(Theme.jitalic(17)).foregroundStyle(Theme.mu2).padding(.top, 14)
                    }
                    ForEach(Array(ents.enumerated()), id: \.element.i) { n, e in
                        VStack(alignment: .leading, spacing: 6) {
                            if let d = e.d, let t = e.t {
                                Text("\(d == Fmt.dowl[Rules.weekday(Now.date)] ? "Today" : d), \(t)").font(Theme.jitalic(13)).foregroundStyle(Theme.mu2)
                            }
                            Text(e.read).font(Theme.jserif(17)).lineSpacing(7).foregroundStyle(Theme.tx)
                        }
                        .fullWidth().padding(.vertical, 16)
                        .contentShape(Rectangle())
                        .onTapGesture { router.cover = .weekPage(w.id) }
                        .onLongPressGesture(minimumDuration: 0.5) { Haptic.tick(); router.entryMenu = e.i }
                        .rise(n)
                        Rectangle().fill(Theme.rule).frame(height: 1)
                    }
                }
                if earlier, past.isEmpty {
                    Text("No earlier weeks yet.").font(Theme.jitalic(17)).foregroundStyle(Theme.mu2).padding(.top, 24)
                }
                if earlier { Color.clear.frame(height: 8) }
                ForEach(earlier ? past : []) { w in
                    Button { router.cover = .weekPage(w.id) } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(alignment: .firstTextBaseline) {
                                Text(w.focus).font(Theme.jserif(19)).foregroundStyle(Theme.tx)
                                Spacer()
                                Eyebrow(text: Fmt.weekRange(w, store.settings), color: Theme.mu2)
                            }
                            if let s = w.summary {
                                // the AI summary is what a past week is read by: set apart from ordinary entries
                                SummaryBlock(text: s, size: 16, lines: 5).padding(.top, 6)
                            } else if let first = Journal.blocks(w.reflection.isEmpty ? w.liveRefl : w.reflection).first?.x {
                                Text(first).font(Theme.jserif(15)).lineSpacing(4).foregroundStyle(Theme.mu).lineLimit(2).multilineTextAlignment(.leading)
                            }
                        }
                        .fullWidth().padding(.vertical, 14).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Rectangle().fill(Theme.rule).frame(height: 1)
                }
            }
            .padding(.horizontal, 24).padding(.top, 20).padding(.bottom, 56)
        }
        .scrollIndicators(.hidden)
        // each page starts at its own top
        .id(router.journalView)
        .background(Theme.bg)
    }
}
