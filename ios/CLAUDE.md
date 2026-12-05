# Weekly Direction iOS — handoff for local Claude Code sessions

SwiftUI rewrite of the web app (`../index.html`), personal use only (no App Store). Same Firebase project
(ops-hub-9bebc), same account, same Firestore data: `users/{uid}/weeklyDirection/{settings, draft}` and
`users/{uid}/weeklyDirection/data/{weeks, prayers, library, caffeine}`. The web app is the source of truth for
behavior; read it before porting anything.

## Start here
Read `SPEC.md` (the full build spec) and look at `spec/screens/*.png` (every web screen to replicate).
SPEC section 1 bugs are fixed and every section 3 screen is built (see State).

## State (Nov 9 2026, end of run DAY-2026-11-09)
- Every screen in SPEC §3 is built and compiles for device. Checked on the simulator with sample data only; **no write has
  been tested on a real account or on the phone**. `docs/PROGRESS.md` (top line = current item) has the device checklist.
- After any context compaction, reread this file and `docs/PROGRESS.md` before continuing.
- Files: `Store.swift` (auth, listeners, the web store's field-level writes), `Actions.swift` (setItem / fail / saveAbout),
  `Rules.swift` + `Logic.swift` (ports of the web rules and derived values), `Router.swift` (what is on screen),
  one file per screen, `Recorder.swift`, `Notifier.swift`, `Intents.swift`, `Mock.swift` (sample data).
- `project.yml` is an XcodeGen spec; the `.xcodeproj` is generated and git-ignored. Re-run `xcodegen` after adding/removing files.
  Keep `scheme`, `DEVELOPMENT_TEAM` and the `info:` block (UIAppFonts) or Run / signing / fonts break after regenerating.
- `GoogleService-Info.plist` lives in `WeeklyDirection/` locally and is not committed.

## Layout since Nov 9 2026 (differs from the web on purpose, Eddie's call)
Tab bar: This Week, Journal (`JournalList.swift`), mic (records from any screen), Prayer, Progress. This Week shows the latest
thought under the habits. Names, rows and buttons use condensed caps (`.caps()`); page titles and journal text stay serif.
Rejected design findings stay behind launch arguments in sample-data mode only: `-MockPalette focus`, `-MockStyle 1/2`.

## Build, test and screenshots
```
cd ios && xcodegen
xcodebuild -project WeeklyDirection.xcodeproj -scheme WeeklyDirection \
  -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build 2>&1 | grep -E "error:|warning:|BUILD"
scripts/test.sh                      # XCTest (rules, write fields, journal, reminders) on the dedicated simulator
scripts/shot.sh week stats close     # screenshots with sample data → docs/screenshots/latest/
scripts/device.sh                    # build, install and open on the connected iPhone (devicectl; no Xcode Run, no debugger)
scripts/testflight.sh                # Release archive + local .ipa in build/; `scripts/testflight.sh upload` sends it to TestFlight (ask Eddie first)
```
Simulator rule (Eddie, 2026-11-09): one simulator only ("Weekly Direction Tests", iPhone 14 Pro), booted only for tests and
screenshots, launched with simctl (never Xcode Run, never the debugger); both scripts shut every simulator down when done.
The Mac has 16 GB and lldb alone took 6 GB. Run on the device from Xcode (iPhone 14 Pro, iOS 18). Signing: automatic.

Launch arguments: `-UITestSeed 1` (sample data, no Firebase, writes stay in memory), `-OpenScreen <name>` (see
`Router.open`), `-MockNow 2026-11-14T17:30`, `-MockTheme light`. Each new screen gets an `-OpenScreen` name.

## Working method (from ~/Desktop/APP-BUILD-PLAYBOOK.md)
Small steps, commit after each, keep `docs/PROGRESS.md` current, run file in `docs/runs/`. Visual contract: `spec/screens/*.png`.
Every report shows the simulator shot next to the reference, says what was not verified, and ends with
"NEXT ACTION FOR EDDIE: …". Never claim something works on the device until Eddie has tested it.

## Voice in plan and review (Nov 10 2026)
`DictateCard` + `Tidy` (Dictate.swift) and `Recorder.startDictation / finishDictation`. Cloud Function `tidy` takes
`{mode: "vision" | "reflection", text}` → `{text}`; `{mode: "rate", text, questions}` → `{ratings: [{v, quote}]}` (a proposal).
It must clean, never summarize.

## The week's questions (Nov 29 2026, iOS only; replaced the Saturday prompts and Growth)
He writes the week's questions when planning (`qs`, any number; the library in Settings is only a list to pull from, no forced
anchor). Each is answered any day until the week closes: `qa: [{q, a, at}]` on the week, always written whole and alone
(`Logic.qaSet`, `AnswerSheet` in `Questions.swift`). A week can close with questions unanswered. They are not on This Week
(that page is today's habits): the journal has one row (`QuestionsRow`) that opens their own page (`QuestionsPage`, subtitle
"Reflections for the week. N open." since Nov 30, with Edit questions → `QuestionsEditSheet`; answered questions can't be removed there; rewording one moves its answer, `Logic.qaRenamed`); the review
and the week log show them in line. `growth` (ratings, Nov 10–28)
stays on old weeks but nothing reads or writes it; do not bring ratings back without Eddie asking.

## A vow (Dec 5 2026, iOS only)
One vow at a time on the settings doc: `vow` = {text, verse?, goal (days), made, from (start of the current run), breaks
[{at, ms}]}; ending one appends it with `ended` to `pastVows`. A break is recorded and the clock restarts (no undo, no editing
the record). `Vow.swift`: `Vows` (the rules and the three writes), `VowCard` on This Week, `VowPage` (made from Settings → Vow).

## Widgets, Live Activity, Dictate (Nov 10 2026)
Target `WeeklyDirectionWidgets` (see project.yml). `Shared/` is compiled into both targets: `WidgetSnapshot` (what the widgets
show, written by `WidgetBridge` into the App Group), `TimerAttributes`, `DictateIntent`, `WeekWidgetBody` (the layouts; the app
draws the same views for `-OpenScreen widgets`). The extension never touches Firebase and never writes habit data.

## Prayer log (Nov 11 2026, iOS only)
On the Prayer tab the tab-bar mic (same mic icon on every tab; settled, no prayer icon) records a prayer (`Router.recordingPrayer`, `Recorder.start(prayer:)`, queued file name ends
`_p`) into `data/prayerLog/{l<ms>}` = `{at, text}` (`Store.addPrayerLog`), shown under the prayer list. Everywhere else the mic
records a thought. A prayer never touches a week.
`PrayerWeeks.swift` groups the log by week (the week sealed last before the prayer) and asks `summarize` with
`{mode: "prayers"}` once per finished week; the summary is stored in the same collection as `s-<weekId>` = `{week, summary}`.

## Habit days (Nov 13 2026, iOS only)
A habit's `days` is nil (every day), "wd", "we", or the chosen weekdays as digits, 0 = Sunday ("01234" = Sunday to Thursday).
`Days` in `Rules.swift` reads, writes and labels it; `Rules.onDay` is the only test of whether a habit counts on a day. The
weekend start-by (`byWe`) applies on Saturday and Sunday and is kept only if the habit runs on one of them.

## Time windows and a two-word focus (Nov 21 2026, iOS only)
A habit with `from` ("HH:mm", optional `fromWe`) has a time window whose end is `by` (`byWe`): done any time that day up to the
end counts (before the start too), and it is missed at the end with no grace; a timed habit only has to be started by then.
Without `from`, `by` is a start-by with 2 h grace as before. `Rules.grace(k, c)` is the only place that decides which applies.
A start-by can differ by day: `byDays` ({weekday digit: "HH:mm"}) holds the days that are not `by` (`Rules.splitByDays`, `Rules.byLabel`);
the editor no longer writes `byWe`, but the rules still read it. A window cannot cross midnight. The focus is one or two words (`Rules.focusWords`). The editor sets the time with three kind
buttons (Any time / Start by / Window) and, for a window, a draggable day bar (`DayRangeBar` in `HabitTime.swift`; Eddie's pick, Nov 22).

## App icon (Nov 14 2026)
Three appearances in `AppIcon.appiconset`: `AppIcon-Light.png` (default), `AppIcon.png` (dark, the original), `AppIcon-Tinted.png`.
`swift scripts/icon.swift WeeklyDirection/Assets.xcassets/AppIcon.appiconset` redraws the light and tinted ones.

## Known pitfalls
- Paragraph text uses `ParagraphField` (a self-measuring UITextView; a TextEditor sized by hidden text scrolled inside itself), never `TextField(axis: .vertical)`: the vertical field ends editing on a
  hardware Return (iPhone Mirroring), so no new line (Nov 30 2026). Don't scroll the page on every key while typing: it drops keys.
- Never delete this app's DerivedData folder while Xcode is open: Xcode keeps its index files, the folder is left half-removed
  and the next archive fails with "Could not resolve package dependencies" (Nov 22 2026). Quit Xcode first, or leave it.
- A failing XCTest assertion hangs (XCTest stalls collecting the failure's call stack) instead of printing. `scripts/test.sh`
  caps each test at 60 s; a test that "exceeded execution time allowance" is a failed assertion: print the actual values.
- Opening Plan must not write a draft: field `onChange` handlers fire while the form loads (`ready` flag in PlanView).
- A merge write deletes with `Store.del`, never `NSNull` (NSNull is a real null, which the web app also writes when sealing).
- `git push` has no credentials in the Claude shell; Eddie pushes.
- SPEC §2 is wrong about two functions; follow the web app: `transcribe` takes the raw audio body (Content-Type, X-Duration),
  `summarize` takes `{text, focus}` and the client writes `summary` + `summaryAt`.

## Web app retired (Eddie, Nov 11 2026)
He no longer uses the web app; iOS is the only client. "Must match `index.html`" below is where the rules came from, not a
reason to block a change he asks for. First departure: the caffeine wean is information only (no dose rows, not part of a
kept day; `Logic.dayItems` is the habits only, `Logic.cafLine` is the line on This Week).

## Rules that must not drift (the owner keeps a strict record)
- `Rules.swift` must match `index.html` exactly: `onDay`, `baseBy`, `byOf`, `deadline`, `hState`, `weekEnd`, `habitDays`.
  Grace: from 2026-11-08, starting within 2 h of the start-by counts on time; after that it's missed and final. No late, no reschedule.
- Writes (phase 2+) must be field-level like the web app's `store.patchWeek` / `store.setDay`; never overwrite a whole week doc
  except when creating a brand-new week. Past days lock at midnight; closed weeks are read-only; no undo for failures.
  A check can be taken back on its own day until the habit is due (`Rules.canUncheck`: until the start-by time, or until midnight
  with no time; never a finished timer). After it's due the record is strict (Eddie, Nov 12 2026).
  One exception (Eddie, Nov 10 2026, iOS only): in the open week a past day can be changed to failed from the habit sheet
  (same fields as a failure made on the day); never back to done.
- Don't change past records unless the app itself got it wrong.
- Journal text (`liveRefl`): blocks separated by a blank line, first line a stamp like `Sunday, 10:22 pm`. Never put blank
  lines inside an entry.

## Phases (all built in run DAY-2026-11-09; next is Eddie's device test, then a FIXES run from his findings)
1. Read-only shell: sign in, today's habits with live states, this week's journal.
2. Habits: check off, fail, timed habits, day strip, plan and close the week.
3. Reflect: native recording (AVAudioRecorder, m4a) → existing Cloud Function `transcribe`
   (https://us-central1-ops-hub-9bebc.cloudfunctions.net/transcribe, Bearer Firebase ID token, multipart `file`);
   live words via `liveToken` + OpenAI realtime WebRTC; App Intent "Reflect" for Back Tap / Control Center / Siri
   (iPhone 14 Pro has no Action button).
4. Progress, prayer, settings, native notifications (local notifications for start-by and grace ending).

## Owner preferences
Blunt, no praise, lead with the strongest counterargument, explicit confidence levels. Act directly on obvious fixes.
Always add a Bible verse to habit About notes. Commit with clear messages; push to `main`.
