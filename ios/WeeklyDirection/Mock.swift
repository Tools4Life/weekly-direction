import Foundation

/// Sample data for simulator screenshots and UI checks (`-UITestSeed 1`): the same week the reference screenshots in
/// spec/screens were rendered from. Nothing here touches Firebase; writes stay in memory.
enum Mock {
    /// also on under XCTest, so tests never start Firebase
    static var enabled: Bool {
        UserDefaults.standard.bool(forKey: "UITestSeed") || ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    /// sample questions of the kind he writes for a week
    static let questions = ["Where did I compromise this week, and what did I tell myself to allow it?",
                            "What would it look like to be fully present with my family on a job-heavy day?"]
    private static func ms(_ day: String, _ hm: String) -> Double { Rules.localDate(day, hm)!.timeIntervalSince1970 * 1000 }

    @MainActor static func load(into store: Store) {
        // "today" is Wed Nov 11 2026, 10:00 am unless -MockNow yyyy-MM-ddTHH:mm says otherwise
        let now = UserDefaults.standard.string(forKey: "MockNow") ?? "2026-11-11T10:00"
        let p = now.components(separatedBy: "T")
        Now.fixed = Rules.localDate(p[0], p.count > 1 ? p[1] : "10:00")

        let habits: [[String: Any]] = [
            ["id": "md", "chipId": "c0", "name": "Morning Devotion", "icon": "sun", "by": "06:30", "byWe": "08:00", "min": 15],
            ["id": "wr", "name": "Work Review", "icon": "briefcase", "days": "wd", "by": "07:30"],
            ["id": "ge", "name": "Guard My Eyes", "icon": "eye"],
            ["id": "ph", "name": "Present at Home", "icon": "heart", "by": "18:00",
             "about": "Phone down at the door. \"Love is patient, love is kind\" (1 Corinthians 13:4)."]
        ]
        let live = """
        Sunday, 11:45 am
        We enjoyed it. Praise God, the girls made it through the situation last night and through the baby shower.

        Monday, 6:40 am
        Up before the alarm. Devotion in Daniel 1, the part about purposing in his heart before the test came.

        Tuesday, 9:15 pm
        Slipped on devotion this morning. Overslept after a late night on the laptop.
        Present at home went well though.

        Wednesday, 6:52 am
        Back on track. I think the evening is the real battle, not the morning.
        """
        let active: [String: Any] = [
            "id": "2026-11-07", "status": "active", "focus": "Purpose",
            "verse": "But Daniel purposed in his heart that he would not defile himself.", "verseRef": "Daniel 1:8",
            "sealedAt": ms("2026-11-07", "17:30"), "commitments": habits,
            "planThoughts": "Commit seriously after two slack days.\n\nMornings first.",
            "qs": Mock.questions,
            "qa": [["q": Mock.questions[0], "a": "Thursday night. I was tired, alone in the office and I had already decided the day was lost. The compromise started at lunch when I skipped the walk.", "at": ms("2026-11-10", "21:05")]],
            "done": [
                "2026-11-08": ["md": true, "ge": true, "ph": true],
                "2026-11-09": ["md": true, "md@grace": true, "wr": true, "ge": true, "ph": false, "ph@fail": true],
                "2026-11-10": ["wr": true, "ge": true, "ph": true],
                "2026-11-11": ["md": true]
            ],
            "marks": ["2026-11-08": "on"],
            "liveRefl": live
        ]
        func closed(_ id: String, _ focus: String, _ pct: Int, _ refl: String = "", _ summary: String? = nil) -> [String: Any] {
            var w: [String: Any] = ["id": id, "status": "closed", "focus": focus, "sealedAt": ms(id, "17:30"),
                                    "closedAt": ms(id, "17:30") + 7 * 864e5, "percentage": pct, "commitments": habits, "reflection": refl]
            if let summary {
                w["summary"] = summary
                w["qs"] = questions
                w["qa"] = [["q": questions[1], "a": "Phone in the truck until the kids are in bed. I did it twice and both evenings were different.", "at": ms(id, "17:00") + 6 * 864e5]]
            }
            return w
        }
        let weeks = [
            active,
            closed("2026-10-31", "Law", 71, "Thursday, 8:10 pm\nTwo very different days this week.",
                   "I saw two very different days this week: one where I followed my commitments and one where I did not, and the difference was night and day. Morning devotion set the tone."),
            closed("2026-10-24", "Word", 80),
            closed("2026-10-17", "Rest", 64)
        ]
        let prayers: [[String: Any]] = [
            ["id": "p1", "text": "Provision", "icon": "money", "body": "Lord, provide for the house and the church.\n\nAmen.", "created": ms("2026-12-31", "09:00")],
            ["id": "p2", "text": "Lyudmila", "icon": "heart", "body": "", "created": ms("2026-12-30", "09:00")],
            ["id": "p3", "text": "Redeemed Church", "icon": "church", "body": "", "created": ms("2026-12-29", "09:00")]
        ]
        let seed = [("Morning devotion", "sun"), ("Prayer", "hands"), ("Scripture reading", "book"), ("Scripture memory", "pen"),
                    ("Evening prayer", "moon"), ("Worship", "music"), ("Fast", "moon"), ("No YouTube on phone", "phone")]
        let library = seed.enumerated().map { ["id": "c\($0.offset)", "name": $0.element.0, "icon": $0.element.1, "order": $0.offset] as [String: Any] }
        var settings: [String: Any] = ["closeDay": 6, "closeHour": 17, "cafOn": false, "theme": "dark"]
        if let t = UserDefaults.standard.string(forKey: "MockTheme") { settings["theme"] = t }
        // a vow made 16 days ago, broken once after 3 days and 21 hours: 12 days into the current run
        let nowMs = Now.ms, day = 86_400_000.0
        var vow = Vow(text: "I will set no wicked thing before mine eyes.", verse: "Psalm 101:3", goal: 40, at: nowMs - 16 * day - 3_600_000 * 2)
        vow = Vows.broken(vow, at: nowMs - 12 * day - 3_600_000 * 4.5)
        settings["vow"] = vow.dict
        settings["pastVows"] = [Vows.ended(Vow(text: "No phone in bed.", verse: nil, goal: 21, at: nowMs - 60 * day), at: nowMs - 38 * day).dict]
        // `-MockCaf 1`: the caffeine wean on, six days in (screenshots of the line on This Week)
        if UserDefaults.standard.bool(forKey: "MockCaf") {
            settings["cafOn"] = true
            settings["cafFrom"] = Logic.midnight(Now.date.addingTimeInterval(-6 * 86400)).timeIntervalSince1970 * 1000
        }
        let log = [("2026-11-11", "06:10", "Lord, thank You for this morning. Give me a sober mind today, at work and at home.\nKeep my eyes and my thoughts. Let me be present with the girls tonight."),
                   ("2026-11-10", "21:40", "Father, I slipped today and I know it. Forgive me, and help me start tomorrow before the day starts me."),
                   ("2026-11-09", "06:05", "Thank You for the church and for the men You have put around me. Provide for the house this month."),
                   ("2026-11-05", "06:20", "Lord, the job is heavy this week. Give me patience with the crew and honesty in the numbers."),
                   ("2026-11-02", "21:10", "Thank You for Lyudmila and the girls. Heal the baby's cough. Let our home be a place of peace."),
                   ("2026-10-28", "06:00", "Father, teach me Your Word this week. I want to hear You before I hear the phone.")]
        store.loadMock(settings: settings, weeks: weeks, prayers: prayers, library: library,
                       prayerLog: log.map { PrayerEntry(id: "l" + $0.0 + $0.1, at: ms($0.0, $0.1), text: $0.2) },
                       prayerSummaries: ["2026-10-31": "This week I prayed about the weight of the job, asking for patience with the crew and honesty in the numbers. I thanked God for Lyudmila and the girls, asked Him to heal the baby's cough, and prayed for peace in our home.",
                                         "2026-10-24": "This week I asked the Father to teach me His Word, and to let me hear Him before I hear the phone."])
    }
}
