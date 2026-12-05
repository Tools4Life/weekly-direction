import XCTest
@testable import WeeklyDirection

/// The record is strict: these pin the ported rules and the exact fields each write sends, on the sample week
/// (sealed Sat Nov 7 2026 5:30 pm; "now" is Wed Nov 11, 10:00 am).
@MainActor
final class RulesTests: XCTestCase {
    var store: Store!
    var w: Week { store.activeWeek! }
    func habit(_ id: String) -> Commitment { w.commitments.first { $0.id == id }! }

    override func setUp() async throws {
        UserDefaults.standard.removeObject(forKey: "MockNow")
        store = Store(mock: true)
        Mock.load(into: store)
    }
    override func tearDown() async throws { Now.fixed = nil }

    func testHabitDaysRunSundayToReviewSaturday() {
        XCTAssertEqual(Rules.habitDays(w, store.settings).map(Rules.ymd),
                       ["2026-11-08", "2026-11-09", "2026-11-10", "2026-11-11", "2026-11-12", "2026-11-13", "2026-11-14"])
        XCTAssertEqual(Rules.ymd(Rules.weekEnd(w.sealedAt, store.settings)), "2026-11-14")
    }

    func testStatesAtTenOnWednesday() {
        let k = "2026-11-11"
        XCTAssertEqual(Rules.state(w, k, habit("md")), .done)
        XCTAssertEqual(Rules.state(w, k, habit("wr")), .miss)     // 7:30 + 2 h grace ended 9:30
        XCTAssertEqual(Rules.state(w, k, habit("ge")), .open)
        XCTAssertEqual(Rules.state(w, k, habit("ph")), .open)
        XCTAssertEqual(Rules.state(w, "2026-11-09", habit("ph")), .fail)
    }

    func testGraceWindow() {
        let k = "2026-11-11", c = habit("wr")
        XCTAssertEqual(Rules.state(w, k, c, now: Rules.localDate(k, "07:30")!), .open)
        XCTAssertEqual(Rules.state(w, k, c, now: Rules.localDate(k, "07:31")!), .grace)
        XCTAssertEqual(Rules.state(w, k, c, now: Rules.localDate(k, "09:30")!), .grace)
        XCTAssertEqual(Rules.state(w, k, c, now: Rules.localDate(k, "09:31")!), .miss)
    }

    func testWeekendStartBy() {
        XCTAssertEqual(Rules.baseBy("2026-11-08", habit("md")), "08:00")
        XCTAssertEqual(Rules.baseBy("2026-11-09", habit("md")), "06:30")
        XCTAssertFalse(Rules.onDay(habit("wr"), Logic.noon("2026-11-08")))
    }

    func testChosenDays() {
        // Sunday to Thursday: recorded Sun Nov 8 to Thu Nov 12, not Fri Nov 13 or Sat Nov 14
        let bed = Commitment(["id": "bt", "name": "10 PM Bedtime", "days": "01234", "by": "22:00"])!
        XCTAssertEqual(["2026-11-08", "2026-11-12", "2026-11-13", "2026-11-14"].map { Rules.onDay(bed, Logic.noon($0)) }, [true, true, false, false])
        XCTAssertEqual(Days.code([0, 1, 2, 3, 4]), "01234"); XCTAssertEqual(Days.label("01234"), "Sun–Thu")
        // the web's two values stay as they are, and all seven days (or none) is "every day"
        XCTAssertEqual(Days.code(Set(1...5)), "wd"); XCTAssertEqual(Days.code([0, 6]), "we")
        XCTAssertNil(Days.code(Days.all)); XCTAssertNil(Days.code([])); XCTAssertNil(Days.norm("0123456")); XCTAssertNil(Days.norm("x"))
        XCTAssertEqual(Days.label(nil), "Every day"); XCTAssertEqual(Days.label("wd"), "Weekdays"); XCTAssertEqual(Days.label("we"), "Weekends")
        XCTAssertEqual(Days.label("135"), "Mon, Wed, Fri"); XCTAssertEqual(Days.label("056"), "Fri–Sun"); XCTAssertEqual(Days.label("06"), "Weekends")
        // a weekend start-by is kept only when the habit runs on a Saturday or Sunday
        XCTAssertEqual(PlanView.timing(["days": "01234", "by": "22:00", "byWe": "23:00"])["byWe"] as? String, "23:00")
        XCTAssertNil(PlanView.timing(["days": "1234", "by": "22:00", "byWe": "23:00"])["byWe"])
        XCTAssertEqual(PlanView.timing(["days": "1234", "by": "22:00"])["days"] as? String, "1234")
    }

    func testWeekStatsAndCells() {
        let st = Logic.weekStats(w, store.settings)
        XCTAssertEqual(st.kept, 1); XCTAssertEqual(st.days.count, 7); XCTAssertEqual(st.pct, 14)
        let d = Logic.weekDetail(w, store.weeks, store.settings)
        XCTAssertEqual([d.done, d.due, d.grace, d.miss, d.fail, d.tOn, d.tDone], [10, 13, 1, 2, 1, 7, 7])
        XCTAssertEqual(d.daily, [100, 75, 75, 50, nil, nil, nil])
        XCTAssertEqual(Logic.cell(w, "2026-11-09", habit("md")), .grace)
        XCTAssertEqual(Logic.cell(w, "2026-11-10", habit("md")), .miss)
        XCTAssertEqual(Logic.cell(w, "2026-11-08", habit("wr")), .na)
    }

    func testStreak() {
        let s = Logic.streak(store.weeks, store.settings)
        XCTAssertEqual(s.cur, 0); XCTAssertEqual(s.best, 1)
    }

    func testCheckOnTimeWritesOnlyItsFieldsAndNoMark() {
        store.setItem(w, "2026-11-11", "ge", true)
        let day = w.done["2026-11-11"]!
        XCTAssertEqual(day["ge"] as? Bool, true)
        XCTAssertEqual(day["ge@late"] as? Bool, false)
        XCTAssertEqual(day["ge@grace"] as? Bool, false)
        XCTAssertEqual(day["md"] as? Bool, true)                  // earlier checks untouched
        XCTAssertNil(w.marks["2026-11-11"])                       // a habit is missed, so the day isn't kept
        XCTAssertEqual(w.marks["2026-11-08"], "on")
    }

    func testCheckInGraceIsFlagged() {
        Now.fixed = Rules.localDate("2026-11-11", "19:00")        // Present at Home: start by 6:00 pm
        store.setItem(w, "2026-11-11", "ph", true)
        XCTAssertEqual(w.done["2026-11-11"]?["ph@grace"] as? Bool, true)
        XCTAssertEqual(w.done["2026-11-11"]?["ph@late"] as? Bool, false)
    }

    func testLastCheckKeepsTheDay() {
        Now.fixed = Rules.localDate("2026-11-12", "06:00")
        for id in ["md", "wr", "ge"] { store.setItem(w, "2026-11-12", id, true); XCTAssertNil(w.marks["2026-11-12"]) }
        store.setItem(w, "2026-11-12", "ph", true)
        XCTAssertEqual(w.marks["2026-11-12"], "on")
    }

    func testFailIsFinalAndDrifts() {
        store.fail(w, "2026-11-11", habit("ph"))
        XCTAssertEqual(w.done["2026-11-11"]?["ph@fail"] as? Bool, true)
        XCTAssertEqual(w.done["2026-11-11"]?["ph"] as? Bool, false)
        XCTAssertEqual(w.marks["2026-11-11"], "drift")
        XCTAssertEqual(Rules.state(w, "2026-11-11", habit("ph")), .fail)
    }

    /// a past day's check can be corrected to failed with the same fields as a failure made on the day
    func testPastDoneDayCanBeChangedToFailed() {
        XCTAssertEqual(Rules.state(w, "2026-11-10", habit("ph")), .done)
        store.fail(w, "2026-11-10", habit("ph"))
        XCTAssertEqual(w.done["2026-11-10"]?["ph@fail"] as? Bool, true)
        XCTAssertEqual(w.done["2026-11-10"]?["ph"] as? Bool, false)
        XCTAssertEqual(w.done["2026-11-10"]?["wr"] as? Bool, true)
        XCTAssertEqual(w.marks["2026-11-10"], "drift")
        XCTAssertEqual(Rules.state(w, "2026-11-10", habit("ph")), .fail)
    }

    /// unchecking writes the same fields a check does, and takes the day's kept mark back
    func testUncheckSameDayClearsTheCheck() {
        store.setItem(w, "2026-11-11", "ge", true)
        XCTAssertEqual(w.done["2026-11-11"]?["ge"] as? Bool, true)
        store.setItem(w, "2026-11-11", "ge", false)
        XCTAssertEqual(w.done["2026-11-11"]?["ge"] as? Bool, false)
        XCTAssertEqual(Rules.state(w, "2026-11-11", habit("ge")), .open)
        XCTAssertNil(w.marks["2026-11-11"])
    }

    /// a check can be taken back until the habit is due, never after, and never a finished timer
    func testUncheckOnlyUntilDue() {
        let k = "2026-11-11"
        store.setItem(w, k, "ph", true)                       // start-by 6:00 pm, checked at 10:00 am
        XCTAssertTrue(Rules.canUncheck(w, k, habit("ph")))
        XCTAssertTrue(Rules.canUncheck(w, k, habit("ph"), now: Rules.localDate(k, "18:00")!))
        XCTAssertFalse(Rules.canUncheck(w, k, habit("ph"), now: Rules.localDate(k, "18:01")!))
        XCTAssertFalse(Rules.canUncheck(w, k, habit("ph"), now: Rules.localDate("2026-11-12", "00:01")!))
        XCTAssertFalse(Rules.canUncheck(w, k, habit("md")))   // timer habit, done
        XCTAssertFalse(Rules.canUncheck(w, k, habit("ge")))   // not checked
        store.setItem(w, k, "ge", true)
        XCTAssertTrue(Rules.canUncheck(w, k, habit("ge"), now: Rules.localDate(k, "23:59")!))
        store.setItem(w, k, "ph", false)
        XCTAssertEqual(Rules.state(w, k, habit("ph")), .open)
        XCTAssertEqual(w.done[k]?["ph@late"] as? Bool, false)
    }

    func testHabitPickerOrder() {
        // last week's habits first, in last week's order; then all of them by name
        let last = store.weeks.filter { !$0.isActive }.max { $0.sealedAtMs < $1.sealedAtMs }
        let o = Logic.libraryOrder(store.library, last: last)
        XCTAssertEqual(o.all.count, store.library.count)
        // matched by its library id even though the week's copy is spelled differently
        XCTAssertEqual(o.last.map(\.id), ["c0"])
        XCTAssertEqual(o.all.map(\.name), o.all.map(\.name).sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending })
        XCTAssertTrue(Logic.libraryOrder(store.library, last: nil).last.isEmpty)
    }

    func testWeekQuestionsAndAnswers() {
        // as written: one line each, no blanks, no repeats, no limit, nothing added
        XCTAssertEqual(Logic.cleanQs(["  What did I\navoid?  ", "", "What did I avoid?", "B", "C", "D"]), ["What did I avoid?", "B", "C", "D"])
        let w = store.activeWeek!
        let qs = Logic.qsOf(w)
        XCTAssertEqual(qs, Mock.questions)
        XCTAssertFalse(w.answer(qs[0]).isEmpty)
        XCTAssertEqual(Logic.openQs(w), [qs[1]])
        // answering writes only `qa`, and the other answer stays
        store.patchWeek(w, ["qa": Logic.qaSet(w, qs[1], "  Phone away at six.  ", at: 5)])
        var n = store.activeWeek!
        XCTAssertEqual(n.answer(qs[1]), "Phone away at six.")
        XCTAssertEqual(n.answer(qs[0]), w.answer(qs[0]))
        XCTAssertTrue(Logic.openQs(n).isEmpty)
        XCTAssertEqual(n.liveRefl, w.liveRefl)
        // an answer can be rewritten, and emptied again, until the week closes
        store.patchWeek(n, ["qa": Logic.qaSet(n, qs[1], "", at: 6)])
        n = store.activeWeek!
        XCTAssertEqual(Logic.openQs(n), [qs[1]])
        XCTAssertEqual(n.qa.count, 1)
        // the same question always gives the same key for its spoken words
        XCTAssertEqual(Spoken.answerKey("w", "a?"), Spoken.answerKey("w", "a?"))
        XCTAssertNotEqual(Spoken.answerKey("w", "a?"), Spoken.answerKey("w", "b?"))
    }

    /// rewording a question in Edit questions (Nov 30 2026): its answer goes with it; an answered one never disappears
    func testRewordQuestionKeepsAnswer() {
        let w = store.activeWeek!
        let qs = Logic.qsOf(w), answered = Set(qs.filter { !w.answer($0).isEmpty })
        XCTAssertEqual(answered, [qs[0]])
        // reword both: the answered one moves its answer, the open one is just new words
        var r = QuestionsEditSheet.result([("Where did I give in?", qs[0]), ("How was dinner?", qs[1])], newQ: "", answered: answered)
        XCTAssertEqual(r.qs, ["Where did I give in?", "How was dinner?"])
        XCTAssertEqual(r.renames.map(\.from), [qs[0]])
        store.patchWeek(w, ["qs": r.qs, "qa": Logic.qaRenamed(w, r.renames)])
        let n = store.activeWeek!
        XCTAssertEqual(n.answer("Where did I give in?"), w.answer(qs[0]))
        XCTAssertEqual(n.qa.count, w.qa.count)
        XCTAssertEqual(Logic.openQs(n), ["How was dinner?"])
        // an answered question emptied, or reworded into another question's words, keeps its old words
        r = QuestionsEditSheet.result([("  ", qs[0]), (qs[1], qs[1])], newQ: "", answered: answered)
        XCTAssertEqual(r.qs, qs); XCTAssertTrue(r.renames.isEmpty)
        r = QuestionsEditSheet.result([(qs[1], qs[1]), (qs[1], qs[0])], newQ: "", answered: answered)
        XCTAssertEqual(r.qs, [qs[1], qs[0]]); XCTAssertTrue(r.renames.isEmpty)
    }

    /// Edit questions on the Questions page (Nov 30 2026): any number, written as `qs` alone; answers stay
    func testEditQuestionsFromReflection() {
        XCTAssertEqual(QuestionsPage.subtitle(open: 3), "Reflections for the week. 3 open.")
        XCTAssertEqual(QuestionsPage.subtitle(open: 0), "Reflections for the week. All answered.")
        let w = store.activeWeek!
        let more = Logic.cleanQs(Logic.qsOf(w) + ["What fruit am I starting to see?", "Where did I see growth this week?", "What would I do differently?"])
        XCTAssertGreaterThan(more.count, 3)
        store.patchWeek(w, ["qs": more])
        let n = store.activeWeek!
        XCTAssertEqual(Logic.qsOf(n), more)
        XCTAssertEqual(n.qa.count, w.qa.count)
        XCTAssertEqual(n.answer(more[0]), w.answer(more[0]))
        XCTAssertEqual(Logic.openQs(n).count, more.count - w.qa.count)
    }

    func testJournalBlocksAndEdits() {
        let ents = Journal.entries(w.liveRefl)
        XCTAssertEqual(ents.map(\.d), ["Sunday", "Monday", "Tuesday", "Wednesday"])
        XCTAssertEqual(ents.last?.t, "6:52 am")
        let edited = Journal.replaced(w.liveRefl, index: 3, text: "New text\n\nwith a gap")!
        XCTAssertTrue(edited.hasSuffix("Wednesday, 6:52 am\nNew text\nwith a gap"))
        XCTAssertEqual(Journal.entries(Journal.removed(w.liveRefl, indexes: [0, 2])).map(\.d), ["Monday", "Wednesday"])
        let added = Journal.appended(w.liveRefl, at: Now.date, text: " Said aloud ")!
        XCTAssertTrue(added.hasSuffix("\n\nWednesday, 10:00 am\nSaid aloud"))
        XCTAssertEqual(Journal.blocks("Is it easier?\nYes.").first?.q, "Is it easier?")
    }

    func testRemindersMatchTheServerRules() {
        let items = Notifier.plan(week: w, settings: store.settings, now: Now.date)
        let today = items.filter { $0.id.contains("2026-11-11") }.map(\.id)
        // Work Review is already missed (no reminder); Present at Home gets start-by and grace; by 9 pm its grace
        // has ended too, so the evening reminder lists only what can still be done
        XCTAssertEqual(today, ["by:2026-11-11:ph", "grace:2026-11-11:ph", "eve:2026-11-11"])
        XCTAssertEqual(items.first { $0.id == "by:2026-11-11:ph" }?.body, "Start by 6:00 pm — 15 minutes left.")
        XCTAssertEqual(items.first { $0.id == "eve:2026-11-11" }?.body, "1 habit still open: Guard My Eyes.")
        XCTAssertEqual(items.first { $0.id == "rev:2026-11-14" }?.at, Rules.localDate("2026-11-14", "17:00"))
        XCTAssertEqual(items.count, 23)
    }

    /// a prayer recording is told from a thought by its file name, and the same recording sent twice is one log entry
    func testPrayerLog() async throws {
        XCTAssertTrue(Recorder.isPrayer(URL(fileURLWithPath: "/x/v1762860000000_42_p.m4a")))
        XCTAssertFalse(Recorder.isPrayer(URL(fileURLWithPath: "/x/v1762860000000_42.m4a")))
        let n = store.prayerLog.count
        try await store.addPrayerLog(at: 1_762_860_000_000, text: "Lord, keep me today.\nAnd tomorrow.")
        try await store.addPrayerLog(at: 1_762_860_000_000, text: "Lord, keep me today.\nAnd tomorrow.")
        XCTAssertEqual(store.prayerLog.count, n + 1)
        XCTAssertEqual(store.prayerLog.first { $0.id == "l1762860000000" }?.read, "Lord, keep me today.\n\nAnd tomorrow.")
        let liveRefl = store.activeWeek?.liveRefl
        store.delPrayerLog("l1762860000000")
        XCTAssertEqual(store.prayerLog.count, n)
        XCTAssertEqual(store.activeWeek?.liveRefl, liveRefl)      // the journal is never touched
    }

    /// prayers are grouped under the week sealed last before them; only a finished week is summarized
    func testPrayerWeeks() {
        let pages = PrayerWeeks.pages(store.prayerLog, store.weeks)
        XCTAssertEqual(pages.map(\.id), ["2026-11-07", "2026-10-31", "2026-10-24"])
        XCTAssertEqual(pages.map(\.entries.count), [3, 2, 1])
        XCTAssertFalse(PrayerWeeks.finished(pages[0], newest: true))       // the open week
        XCTAssertTrue(PrayerWeeks.finished(pages[1], newest: false))
        XCTAssertTrue(PrayerWeeks.text(pages[1]).hasPrefix("Monday, 9:10 pm\nThank You for Lyudmila"))
        // a prayer from before any week has its own page, last
        let old = PrayerEntry(id: "x", at: Rules.localDate("2026-09-01", "07:00")!.timeIntervalSince1970 * 1000, text: "Early prayer.")
        XCTAssertEqual(PrayerWeeks.pages(store.prayerLog + [old], store.weeks).last?.id, "earlier")
    }

    /// the clean-up is a light touch: a long dictation may not come back with fewer than half its words
    func testTidyMayNotSummarizeALongNote() {
        let long = (0..<300).map { "word\($0)" }.joined(separator: " ")
        let part = { (n: Int) in long.split(separator: " ").prefix(n).joined(separator: " ") }
        XCTAssertFalse(Tidy.keeps(part(120), of: long))
        XCTAssertTrue(Tidy.keeps(part(200), of: long))
        XCTAssertTrue(Tidy.keeps("I will pray daily", of: "um so like I will you know pray um daily I mean"))
    }

    /// taking his own words back swaps only the part that was added, and never touches text he has edited since
    func testSpokenSwap() {
        let page = "Typed first.\n\nClean words.\n\nTyped after."
        XCTAssertEqual(Spoken.swapped(page, from: "Clean words.", to: "um raw words"), "Typed first.\n\num raw words\n\nTyped after.")
        XCTAssertNil(Spoken.swapped("Clean words, edited.", from: "Clean words.", to: "raw"))
        XCTAssertEqual(Spoken.swapped("a b a", from: "a", to: "X"), "a b X")
        Spoken.shared.add("t", raw: "same", clean: "same", mock: true)
        XCTAssertTrue(Spoken.shared.list("t", mock: true).isEmpty)
        Spoken.shared.add("t", raw: "um raw", clean: "raw", mock: true)
        XCTAssertEqual(Spoken.shared.list("t", mock: true).map(\.raw), ["um raw"])
        Spoken.shared.clear("t", mock: true)
        XCTAssertTrue(Spoken.shared.list("t", mock: true).isEmpty)
    }

    /// the focus is one or two words, never more
    func testFocusIsOneOrTwoWords() {
        XCTAssertEqual(Rules.focusWords("Sobriety"), "Sobriety")
        XCTAssertEqual(Rules.focusWords("  Living   soberly  now "), "Living soberly")
        XCTAssertEqual(Rules.focusWords("Living ", typing: true), "Living ")
        XCTAssertEqual(Rules.focusWords("Living soberly ", typing: true), "Living soberly")
        XCTAssertEqual(Rules.focusWords(" ", typing: true), "")
    }

    /// A time window (Eddie, Nov 21 2026): done any time that day up to its end, missed at its end with no grace;
    /// a habit without one keeps start-by plus 2 hours.
    func testTimeWindow() {
        let k = "2026-11-11", sat = "2026-11-14"
        let c = Commitment(["id": "win", "name": "Morning Devotion", "from": "05:30", "by": "08:30", "fromWe": "07:00", "byWe": "10:00"])!
        XCTAssertEqual(Rules.state(w, k, c, now: Rules.localDate(k, "05:10")!), .open)      // before the window: still open
        XCTAssertEqual(Rules.state(w, k, c, now: Rules.localDate(k, "08:30")!), .open)
        XCTAssertEqual(Rules.state(w, k, c, now: Rules.localDate(k, "08:31")!), .miss)      // no grace
        XCTAssertEqual(Rules.grace(k, c), 0)
        XCTAssertEqual(Rules.grace(k, habit("wr")), 2 * 3600)                                // a start-by is unchanged
        XCTAssertEqual(Rules.fromOf(k, c), "05:30"); XCTAssertEqual(Rules.fromOf(sat, c), "07:00"); XCTAssertEqual(Rules.baseBy(sat, c), "10:00")
        XCTAssertEqual(Rules.span(w, k, c), "5:30 am – 8:30 am"); XCTAssertEqual(Rules.span(w, k, habit("wr")), "7:30 am")
        XCTAssertNil(Rules.fromOf(k, habit("wr")))
        // a start with no end is not a window
        XCTAssertNil(Commitment(["id": "x", "name": "X", "from": "05:30"])!.from)
        // only the fields that are set are saved; a weekend start equal to the weekday one is dropped
        let t = PlanView.timing(["by": "08:30", "from": "05:30", "fromWe": "05:30", "byWe": "10:00"])
        XCTAssertEqual(t["from"] as? String, "05:30"); XCTAssertNil(t["fromWe"]); XCTAssertEqual(t["byWe"] as? String, "10:00")
        XCTAssertNil(PlanView.timing(["from": "05:30"])["from"])
    }

    /// the day bar: a dragged position becomes a quarter-hour, and the window's length reads plainly
    func testDayBar() {
        XCTAssertEqual(DayClock.snap(0, width: 240), 0); XCTAssertEqual(DayClock.snap(55, width: 240), 330)      // 5:30
        XCTAssertEqual(DayClock.snap(57, width: 240), 345); XCTAssertEqual(DayClock.snap(999, width: 240), 1425) // never past 11:45 pm
        XCTAssertEqual(DayClock.snap(-5, width: 240), 0); XCTAssertEqual(DayClock.snap(10, width: 0), 0)
        XCTAssertEqual(DayClock.minutes(DayClock.date(330)), 330)
        XCTAssertEqual(DayClock.length(DayClock.date(330), DayClock.date(510)), "3 hours")
        XCTAssertEqual(DayClock.length(DayClock.date(330), DayClock.date(390)), "1 hour")
        XCTAssertEqual(DayClock.length(DayClock.date(330), DayClock.date(480)), "2 h 30 min")
        XCTAssertEqual(DayClock.length(DayClock.date(330), DayClock.date(375)), "45 min")
        XCTAssertEqual(DayClock.length(DayClock.date(510), DayClock.date(330)), "")
    }

    /// a start-by can have its own time on each day (Eddie, Nov 22 2026)
    func testStartByPerDay() {
        // Sun Nov 8 … Sat Nov 14 2026
        let c = Commitment(["id": "pd", "name": "Bedtime", "days": "01234", "by": "22:00", "byDays": ["0": "22:30", "4": "21:00", "9": "01:00", "2": "x"]])!
        XCTAssertEqual(c.byDays, [0: "22:30", 4: "21:00"])                                   // bad keys and times are dropped
        XCTAssertEqual(["2026-11-08", "2026-11-09", "2026-11-12"].map { Rules.baseBy($0, c) }, ["22:30", "22:00", "21:00"])
        XCTAssertEqual(Rules.state(w, "2026-11-12", c, now: Rules.localDate("2026-11-12", "21:01")!), .grace)   // Thursday's own time, with grace
        XCTAssertEqual(Rules.byLabel(c), "Start by 10:30 pm Sun, 10:00 pm Mon–Wed, 9:00 pm Thu")
        XCTAssertEqual(Rules.byLabel(habit("wr")), "Start by 7:30 am")
        // an older weekend time still reads, and is labelled by day
        XCTAssertEqual(Rules.byLabel(habit("md")), "Start by 8:00 am weekends, 6:30 am weekdays")
        // stored as the commonest time plus the days that differ
        let sp = Rules.splitByDays([0: "22:30", 1: "22:00", 2: "22:00", 3: "22:00", 4: "21:00"])!
        XCTAssertEqual(sp.by, "22:00"); XCTAssertEqual(sp.byDays, ["0": "22:30", "4": "21:00"])
        let tie = Rules.splitByDays([1: "06:00", 3: "07:00"])!
        XCTAssertEqual(tie.by, "06:00"); XCTAssertEqual(tie.byDays, ["3": "07:00"])
        XCTAssertNil(Rules.splitByDays([:]))
        // a window never has per-day times
        XCTAssertNil(Commitment(["id": "x", "name": "X", "by": "08:30", "from": "05:30", "byDays": ["1": "07:00"]])!.byDays)
        XCTAssertNil(PlanView.timing(["by": "08:30", "from": "05:30", "byDays": ["1": "07:00"]])["byDays"])
        XCTAssertEqual(PlanView.timing(["by": "22:00", "byDays": ["0": "22:30"]])["byDays"] as? [String: String], ["0": "22:30"])
    }

    /// a vision that comes back as one block is read in paragraphs; only white space changes
    func testLongBlockBecomesParagraphs() {
        let sentence = "I think every moment that I show up matters to God."      // 11 words
        let block = Array(repeating: sentence, count: 20).joined(separator: " ")  // 220 words, no breaks
        let ps = Journal.paragraphs(block)
        XCTAssertEqual(ps.map { $0.split(separator: " ").count }, [66, 66, 66, 22]) // six sentences each; the tail is long enough to stand
        // a tail under 20 words joins the piece before it
        let nineteen = Array(repeating: sentence, count: 19).joined(separator: " ")
        XCTAssertEqual(Journal.paragraphs(nineteen).map { $0.split(separator: " ").count }, [66, 66, 77])
        XCTAssertEqual(ps.joined(separator: " "), block)                           // not a word changed
        XCTAssertTrue(ps.allSatisfy { $0.hasSuffix(".") })
        // his own breaks are kept, and a short note is left alone
        XCTAssertEqual(Journal.paragraphs("One.\n\nTwo.  \n\n\n\nThree."), ["One.", "Two.", "Three."])
        XCTAssertEqual(Journal.paragraphs(sentence), [sentence])
        XCTAssertEqual(Journal.paragraphs("  "), [])
        // a long block with no sentence ends cannot be broken, so it stays whole
        let run = Array(repeating: "word", count: 120).joined(separator: " ")
        XCTAssertEqual(Journal.paragraphs(run), [run])
    }

    /// a vow: a break keeps the run it ended and restarts the clock; the record round-trips; ending appends to past vows
    func testVowBreaksAndEnd() {
        let day = 86_400_000.0, t0 = 1_000_000_000_000.0
        var v = Vow(text: "No wicked thing", verse: "Psalm 101:3", goal: 40, at: t0)
        XCTAssertEqual(Vows.days(v, t0 + 3.5 * day), 3)
        XCTAssertFalse(Vows.kept(v, t0 + 39.9 * day))
        XCTAssertTrue(Vows.kept(v, t0 + 40 * day))
        v = Vows.broken(v, at: t0 + 5 * day)
        XCTAssertEqual(v.breaks, [Vow.Break(at: t0 + 5 * day, ms: 5 * day)])
        XCTAssertEqual(v.from, t0 + 5 * day)
        XCTAssertEqual(v.made, t0)
        XCTAssertEqual(Vows.days(v, t0 + 7 * day), 2)
        XCTAssertEqual(Vows.longest(v, t0 + 7 * day), 5 * day)
        XCTAssertEqual(Vow(v.dict), v)
        XCTAssertEqual(Vows.clock(day + 3_723_000), "1d 01h 02m 03s")
        XCTAssertEqual(Vows.clock(59_000), "00h 00m 59s")
        // a goal set by start and end date and time: exact to the minute, and it moves with a break
        var g = Vow(text: "y", verse: nil, goal: 2, at: t0)
        g.goalMs = 36 * 3_600_000
        XCTAssertFalse(Vows.kept(g, t0 + 35.9 * 3_600_000))
        XCTAssertTrue(Vows.kept(g, t0 + 36 * 3_600_000))
        XCTAssertEqual(Vow(g.dict), g)
        XCTAssertEqual(Vows.endsAt(Vows.broken(g, at: t0 + day)), t0 + day + 36 * 3_600_000)

        let before = store.settings.pastVows.count
        Now.fixed = Date(timeIntervalSince1970: (t0 + 9 * day) / 1000)
        Vows.make(store, Vow(text: "x", verse: nil, goal: 7, at: t0))
        Vows.recordBreak(store)
        XCTAssertEqual(store.settings.vow?.breaks.count, 1)
        XCTAssertEqual(store.settings.vow?.from, t0 + 9 * day)
        Vows.end(store)
        XCTAssertNil(store.settings.vow)
        XCTAssertEqual(store.settings.pastVows.count, before + 1)
        XCTAssertEqual(store.settings.pastVows.last?.ended, t0 + 9 * day)
    }
}
