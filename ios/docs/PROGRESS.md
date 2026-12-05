# Weekly Direction iOS — progress log

**Current: the vow on This Week is one thin line (Dec 5; uploaded as 0.2 (35) Dec 5). Eddie: "it doesn't belong on the main page, it takes up too much… a bit more clean and discreet"; picked: one thin line. `VowCard` is now "VOW · 12d 04h 30m 00s ›" under the day strip (clock turns accent once kept); the words, verse, bar and the rest are on the vow's page. Verified: shot `week`. Not verified: on the phone.**

Before that: a vow's start and end are set to the minute (Dec 5; uploaded as 0.2 (34) Dec 5). Eddie: "set start and end dates and time", and "why is there a verse below Make a vow and then your vow and the verse it stands on?" The fixed Psalm 101:3 example under the title is gone. Making a vow now has Starts and Ends date-and-time pickers under the 7 / 21 / 40 / 90 buttons (a button sets the end from the start; moving the start moves the end with it). Stored as `made`/`from` = the start and `goalMs` = the exact length (old vows without it are `goal` whole days). The vow page shows "Started … · ends …"; a break moves the end with the clock. Verified: 30 tests (goal to the minute, round-trip, end moves with a break), shots `vow-new`, `vow`. Not verified: the pickers by touch, a start in the future or past on the phone.

Before that: a vow with a live clock (Dec 5; uploaded as 0.2 (33) Dec 5, first try). Eddie: "make a vow like David, then it adds a live timer for a goal since that vow started". His picks: the clock at the top of This Week; a vow is his words + an optional verse + a goal (7 / 21 / 40 / 90 days); "I broke it" records the break and restarts the clock from zero (no undo); one vow at a time. Stored on the settings doc: `vow` {text, verse, goal, made, from, breaks [{at, ms}]} and `pastVows` (appended when a vow is ended). `Vow.swift`: `VowCard` (This Week, under the day strip, ticks every second), `VowPage` (`Router.Cover.vow`; the clock, progress, longest run, breaks, past vows; with no vow it is the form to make one). Made from Settings → Vow. Verified: 30 tests (new `testVowBreaksAndEnd`: break keeps the run, restarts the clock, round-trips; end appends to past vows), shots `week`, `vow`, `vow-new`. Not verified: making, breaking and ending a vow by tapping, the Settings row, anything on the phone or on his real account.

Before that: a question can be reworded in Edit questions, and its answer goes with it (Nov 30; uploaded as 0.2 (32) Nov 30, first try). Eddie: "can i edit my question in the journal". `QuestionsEditSheet` now edits rows in place (each row remembers its words when the sheet opened; "Tap a question to change its words."); Return finishes a row. On close it writes `qs`, and `qa` (whole, as always) only when an answered question was reworded: `Logic.qaRenamed` moves the answer to the new words. An answered question left empty, or reworded into another question's words, keeps its old words; answered ones still cannot be removed. Plan's list (Edit the week) still only adds and removes. Known: the "as spoken" copy of a dictated answer is kept under the old words, so Spoken compare is not offered after a reword. Verified: 29 tests (`testRewordQuestionKeepsAnswer`); on the simulator, the answered question reworded and Done: the Questions page shows the new words with the same answer (shot `questions-reword`). Not verified: on the phone, the real write.

Before that: the paragraph box measures its own text, so a long vision scrolls to its end (Nov 30; uploaded as 0.2 (31) Nov 30, first try). Eddie, from build 30, on the phone and in Mirroring: Return "forced a scroll up in the text box" and he "cant scroll to bottom of text to continue after closing it out". Cause: build 30's `ParagraphField` was a TextEditor sized by a hidden copy of the text; the two wrapped differently, so the box was a little shorter than its text, scrolled inside itself on Return and fought the page for scrolling. Now `ParagraphField` is a UITextView (`TextBox`, no insets) that measures itself in `sizeThatFits`: exactly as tall as its text from `minLines` up to `maxLines`, and only scrolls inside past `maxLines` (the vision's 12). Focus is a plain Bool binding (`focused:`), set by the text view. Verified on the simulator with the hardware keyboard: seven paragraphs in the vision with blank lines, the box capped at 12 lines and scrolling inside with the cursor in view; keyboard put away, then scrolled inside the box to the top and back to the last line; an answer written after Write it with a blank line. 28 tests. Not verified: on the phone, in Mirroring, the review and About boxes by hand.

Before that: Return always starts a new line in the paragraph boxes (Nov 30; uploaded as 0.2 (30) Nov 30, first try). Eddie, writing his vision through iPhone Mirroring: "why can i double return to do a space between paragraphs... trying to return does nothing". Cause: a `TextField(axis: .vertical)` ends editing on a hardware Return (Mirroring, an iPad keyboard); the phone's own keyboard was fine. `ParagraphField` (ParagraphField.swift) is a `TextEditor` that grows from `minLines` to `maxLines` like the field it replaces (sized by a hidden copy of the text); it is now the vision (4 to 12 lines), the answer sheet, the review when closing the week and a habit's About. Writing the vision also scrolls the page once so the box starts at the top and its 12 lines fit above the keyboard (before, new lines went under it); scrolling on every key was tried and dropped keys, so it is only on focus. Verified: 29 tests (`testParagraphFieldSizing`); on the simulator with the hardware keyboard, four paragraphs with blank lines typed into the vision and one into an answer, all visible above the keyboard. Not verified: the review and About boxes by hand, iPhone Mirroring itself, anything on the phone.

Before that: on the Questions page each answer is set apart from its question (Nov 30; uploaded as 0.2 (29) Nov 30, first try). Eddie, from the shot of build 28: "wait why are the answers directly under the question like that"; picked "set apart" (over a two-line preview or hiding the answer). In `WeekQuestions` with `full` (Questions page, review, week log): a thin rule under the question, then the answer in Fraunces italic in the muted colour. Verified: 28 tests, shots `questions` light and dark. Not verified: on the phone.

Before that: the questions page has a reflection subtitle and can change the week's questions (Nov 30; uploaded as 0.2 (28) Nov 30, first try). Eddie, from build 27: "i would like to reword this. also am i restricted to 3 question. The point of these questions are for weekly reflection and learning." Answer: no limit; a week has any number of questions (the three were what he picked when planning). Wording: first "Reflection" as the title, then Eddie (same day): "just use Questions as Heading / Reflections for the week"; picked "Reflections for the week". The title stays Questions; the open week's subtitle is "Reflections for the week. N open." (all answered: "Reflections for the week. All answered."). The cards' "Not answered yet" and the journal row are unchanged. Under the cards in the open week, Edit questions opens `QuestionsEditSheet` (Questions.swift): write one, From library, take one out; a question with an answer shows Answered instead of an x so no answer is hidden; saved as `qs` alone when the sheet closes. Plan and the sheet share `QuestionListEditor`. Verified: 28 tests (`testEditQuestionsFromReflection`), shots `questions-light`, `questions-edit`, `plan-questions`. Not verified: typing and adding a question in the sheet, From library from the sheet, the write on his real account, anything on the phone.

Before that: the Journal tab is two pages, and the answer sheet has no placeholder (Nov 29; uploaded as 0.2 (27) Nov 29, first try, no account failure this time). Eddie, from build 26 on his phone: "make this week and prior weeks feel like distinct focus pages" (picked: two tabs at the top) and, of the answer sheet, "let's improve this page, also don't want the 'Your answer' subtext". Journal: a switch under the title, This week | Earlier weeks (`Router.journalView`, `-OpenScreen reflect-earlier`); This week is the dates, the focus word (larger), the Questions row and the entries; Earlier weeks is only the past weeks. Answer sheet: the answer sits right under the question with no rule and no placeholder; under it "Speak your answer" (or "Add to it by voice" once there is an answer) and, while it is empty, "Write it", which opens the field with the keyboard. Verified: 27 tests (run before the sheet change, which is layout only), shots `reflect`, `reflect-earlier`, `answer`, `answer-open`. Not verified: tapping Write it and typing, dictating into the new layout, anything on the phone.

Before that: the week's questions have their own page in the journal (Nov 29; uploaded as 0.2 (26) Nov 29, again only after Eddie removed and re-added the Apple account in Xcode: third upload in a row with "Failed to Use Accounts"). Eddie: "You read me wrong… all those weekly questions belong in the journal. That today page is about today's habits… I want the journal's questions as a click-in menu or page. So I go to a focus page of questions for the week." This Week no longer shows the questions at all. The journal has one row under the week's focus word, "Questions · 1 of 2 answered", that opens `QuestionsPage` (`Router.Cover.questions`, `-OpenScreen questions`): each question with its whole answer; in the open week a tap opens the answer sheet. A week's journal page has the same row in place of the answers in line. The review and the week log are unchanged. Verified: 27 tests, shots `week`, `reflect`, `questions`. Not verified: the row on a week's journal page (below the fold in the shot), opening the answer sheet from the new page, anything on the phone.

Before that: This Week shows the questions without the answers (Nov 29; uploaded as 0.2 (25) Nov 29. "Failed to Use Accounts" again 80 minutes after the last sign-in, with the Mac unlocked and the keychain open; it cleared only when Eddie removed the Apple account in Xcode and added it back. If it returns, move uploads to an App Store Connect API key). Eddie: "I understand why you have the questions on the main page. We don't need to see your answer… that belongs more on the journal side." A question card on This Week now shows only "Answered" or "Not answered yet"; the answers are read on the week's journal page (under the entries), where the open week's questions can also be tapped to answer or add to. The review and closed weeks are unchanged. The answer sheets opened from the review and the journal page are now handed the recorder explicitly. Verified: 27 tests, shot `week`. Not verified: the questions at the bottom of the open week's journal page (below the fold in the shot; same view as the closed week's), on the phone.

Before that: habits are chosen from a list, not a cloud of chips (Nov 29; uploaded as 0.2 (24) Nov 29 after Eddie signed in to Xcode again: "Failed to Use Accounts" on the first try, kept archive sent with `xcodebuild -exportArchive`). Eddie: "a better way to choose habits instead of a messy list"; picked: a sheet with a tidy list, last week's first, a visible edit button. Plan now has one "Add habits" button under the week's habits; it opens `HabitPicker` (PlanView.swift): "Write your own", then "Last week" (in last week's order) and "All habits" (every habit by name, last week's included; Eddie rejected "The rest" and said "All"), one row per habit with icon, name, days and time; tapping a row adds it or takes it out again (orange check), the pencil edits the library habit (was press-and-hold); a search box shows with more than 7 habits. `Logic.libraryOrder`. Verified: 27 tests (`testHabitPickerOrder`), shot `plan-habits`. Not verified: on the phone; adding, removing and the pencil by hand; search.**

Before that: the week's questions are his own, answered in writing; Growth is removed (Nov 29; uploaded as 0.2 (24) Nov 29). Eddie: "more involved questions that I create and just want answers to by the end of the week… maybe I'll get rid of the growth system"; his four choices: answer any day, write them when planning (library stays to pull from), remove Growth, a week can close with a question unanswered. Plan: "Questions to answer this week" has a "Write a question" field (return or Add), an x on each, and "From library" (any number; no forced anchor, no limit of three); a new week starts with none. This Week: a Questions list under the habits ("N to answer"); tapping one opens `AnswerSheet` (speak or type; saved on Save, on swipe-away and after each dictation; `SpokenCompare` works there). Review: the questions with full answers, open ones can be answered there; the rating step and `Tidy.rate` are gone; the footer is just Close the week; the AI summary is also sent the answers. A closed week shows its questions and answers on its journal page and on Week summary. Data: `qa: [{q, a, at}]` on the week (iOS only, written whole, only that field); `growth` on Nov 10–28 weeks is left in the data, unread. Progress has Weeks and Habits only; `Growth.swift` deleted. Settings page renamed "Question library". Verified: 26 tests (`testWeekQuestionsAndAnswers`), shots `week`, `answer-open`, `close`, `plan-questions`, `week-page-past`, `progress`. Not verified: on the phone, a real write of `qa`, typing a question with the keyboard, dictating an answer. Known: an answer to a question later removed with Edit the week stays in the data but is not shown; the `rate` mode still exists in the `tidy` function, unused; the open week keeps the three old questions until he edits them.**

Before that: three fixes from Eddie's phone (Nov 27; uploaded as 0.2 (23) Nov 27, commit 89e2df7; `tidy` redeployed Nov 27). (1) A dictated vision showed as one block ("word salad, no paragraphs"): the saved text had no blank lines, most likely since the light-touch clean-up of Nov 16. `Journal.paragraphs` keeps his blank lines and breaks any paragraph over 90 words at sentence ends into pieces of about 60 words (white space only, by length not by meaning); `VisionView` reads the vision through it, so the week already saved shows in paragraphs, and `PlanView.spoken` stores a new dictation (cleaned and as spoken) that way. The `tidy` vision prompt now insists on short paragraphs. (2) Dynamic Island: a timer of 10 minutes or more was cut to "19:…" in the small pill (`minimal`): wider pill (36), smaller type, may shrink instead of being cut; the compact trailing time gets more room from 60 minutes. (3) Caffeine wean settings: the three numbers were only saved on leaving the field and the number pad has no key that leaves it; they are now saved as typed (`SettingsView.typedCaf`), and the keyboard has a Done button on every settings field. Checked: 26 XCTests pass (`testLongBlockBecomesParagraphs` new); `settings-caffeine-light.png` shows the page drawing. NOT checked: the Dynamic Island (a Live Activity only runs on the phone), typing in the caffeine fields, his real vision text.**

Before that: a start-by can have its own time on each day (Nov 22; uploaded as 0.2 (22) Nov 22, commit c29bc6b, together with the day-bar editor and one window for all days). Eddie: "Time per day". Data: `byDays` = {weekday digit: "HH:mm"} holds only the days whose start-by differs from `by` (`by` is the time most days share; `Rules.splitByDays`); `Rules.baseBy` reads a day's own time first, then the old `byWe`, then `by`; a window never has `byDays`. Editor: under Start by, the switch "A different time each day" (shown when the habit runs on more than one day) replaces the single time with one row per chosen day; "Different on weekends" is gone, and an older habit's `byWe` opens as Saturday's and Sunday's rows and is saved as `byDays` (`byWe` is then cleared). Habit sheet: `Rules.byLabel` ("Start by 10:30 pm Sun, 10:00 pm Mon–Wed, 9:00 pm Thu"). Reminders and the widget follow through `Rules.byOf`. NOT changed: `functions/reminders.js` (web push only) knows neither `byDays` nor windows. Checked: 25 XCTests pass (`testStartByPerDay` new); simulator shot `plan-habit-perday-light.png` (`-MockPerDay 1`). Not checked: turning the switch on and off, saving, and a per-day habit through a real week on the phone.

Before that: the habit editor's time is set with kind buttons and a day bar (Nov 22, NOT uploaded). Eddie did not like build 21's Between / And rows and picked design B from three (`docs/screenshots/latest/habit-time-options.png`). The editor now has a Time section: three buttons Any time / Start by / Window (styled like the day buttons); Start by shows one time; Window shows `DayRangeBar` (`HabitTime.swift`: midnight to midnight, two handles, quarter-hour steps, one gesture moves the nearer handle) with the two time pickers and the window's length under it; a window is one time for every day the habit runs (Eddie, Nov 22: "lock in one time for all days"), so "Different on weekends" is a switch on Start by only and the editor saves no `fromWe` / `byWe` for a window (the rules still read them if an older habit has them). Changing kind and back brings the times back. The rule and the stored fields (`from`, `by`, `fromWe`, `byWe`) are unchanged. Open: Eddie may want a different start-by per day of the week (asked which he meant). Checked: 24 XCTests pass (`testDayBar` new: snapping and length text); simulator shots `plan-habit-window-light.png`, `plan-habit-light.png`, `plan-habit-window-dark.png`. NOT checked: dragging the handles (no gesture was performed, on a simulator or the phone), the weekend switch, saving from the new controls. Known weakness: a short window is small on a 24-hour bar; at 1 hour the two handles overlap.

Before that: a two-word focus and time windows (Nov 21; uploaded as 0.2 (21) Nov 22, commit e8b5706; the first try failed with "Failed to Use Accounts" until Eddie signed in again under Xcode > Settings > Accounts, then the kept archive was uploaded with `xcodebuild -exportArchive`). (1) Focus: one or two words (`Rules.focusWords`; the plan field says "One or two words", label "Focus"). (2) Time window (Eddie: "instead of get it done by 8:30, between 5:30 and 8:30"; his four answers: missed at the end with no grace, doing it before the start counts, existing start-by habits are left alone, a timed habit only has to be started by the end). Data: a habit with `from` (and optional `fromWe`) is a window whose END is `by` / `byWe`; without `from` it is a start-by with 2 h grace as before. `Rules.grace(k, c)` is 0 for a window, `Rules.state` goes straight from open to miss at the end, `Rules.fromOf` / `Rules.span` give the start and the "5:30 am – 8:30 am" text. Editor (`PlanView` habit sheet): "Or a window · Set a start" under Start by turns the rows into Between / And (+ Weekends between / and); a start that is not before its end is refused, so a window cannot cross midnight. Habit sheet and row texts, local reminders (one when the window opens, one 15 min before it closes, no grace reminder) and the widget's miss time follow it. NOT changed: `functions/reminders.js` (web push only; it would still treat `by` as a start-by with grace) and `index.html`. Checked: 23 XCTests pass (`testTimeWindow`, `testFocusIsOneOrTwoWords` new); simulator shots `plan-habit-light.png` (start-by with the new line) and `plan-habit-window-light.png` (`-MockWindow 1`). Not checked: a window habit through a real day on the phone, its reminders, the widget, a two-word focus on the widgets and week page.

Before that: the clean-up is a light touch and the raw words are kept (Nov 16; uploaded as 0.2 (20) Nov 17, commit 70db031, with the orange habit-editor buttons; `tidy` and `summarize` deployed Nov 21: `npx firebase-tools deploy --only functions:weekly-direction:tidy,functions:weekly-direction:summarize`, after `npm ci` in `functions/` because iCloud had emptied `node_modules` and the first try timed out loading the code; both answer 401 unsigned, the new behaviour itself is only testable from the app). Eddie: "just a slight cleanup of my words, no rewrite". (1) `functions/tidy.js` RULES rewritten as a light copy edit: filler, stutters, plainly wrong words, tangled sentences untangled; it no longer merges things said twice or drops fragments; the guard (`faithful` on the server, `Tidy.keeps` in the app) refuses a note of 120+ words that comes back under half its words and he gets his words as spoken. (2) `Spoken.swift`: each plan / review dictation keeps the transcript next to the cleaned text on this phone only (UserDefaults `spoken.plan.<id>` / `spoken.review.<weekId>`, last 8, cleared on seal / close); `SpokenCompare` under the dictation card opens both with word counts, Use as spoken / Use cleaned up (swaps only that text, never text he edited) and Copy as spoken. The audio is not kept. A redo-summary action was built and removed the same day at his word. Checked: app and tests compile; guard and swap cases pass run on their own; all 21 XCTests pass (Nov 17, including `testTidyMayNotSummarizeALongNote` and `testSpokenSwap`); `docs/screenshots/latest/plan-habit-light.png` is a real simulator shot of the orange chosen days on the light theme; the compare sheet has not been seen on a simulator or the phone. (3) Journal thoughts and prayers get the same light clean-up (Eddie, Nov 16): `Recorder.send` passes the transcript through `Tidy.clean(mode: "thought" | "prayer", lightOnly: true)` before it is written; the app takes the cleaned text only when the reply says `light: true` (the new `tidy`), so until the functions are deployed they go in as transcribed, as before; the raw transcript of a thought or prayer is NOT kept. Open: a review spoken on the Sunday after a week shows under the week's first Sunday.

Before that: a long dictation can no longer be silently shortened (Nov 16, NOT uploaded, functions NOT deployed). Eddie spoke for 7 minutes planning a week and got two paragraphs back; the recording and raw transcript are deleted by design, so it is not recoverable and the cause is not confirmed (no server log access from this Mac). Three places could shorten it, all tightened: (1) `tidy` could summarize, the guard only stopped it growing: `Tidy.keeps` in the app and `faithful` in `functions/tidy.js` now reject a note of 120+ words that comes back under 20% of its words (a floor against a gross summary only: Eddie put his two paragraphs down to repetition, which the clean-up is meant to remove), and he gets his words as spoken; the tidy prompt says repeats go but every distinct point stays. (2) `Recorder.finishDictation` waited the default 60 s for `transcribe` then silently used the phone's live words: now two tries of 130 s, and the card says so when the phone's words are used (`dictationFromPhone`). (3) the transcription model may cut long audio: not checked. Checked: app and tests compile; the guard's cases pass run on their own (app function and server function); XCTest `testTidyMayNotSummarizeALongNote` added but NOT run (another project's tests held the simulators). Not tried on the phone. Open: keep the recording and raw transcript until he accepts the text; the week summary joined unrelated things ("on my anniversary and in my coaching call with Matt, I kept thinking about redeeming the time": two events and a separate week-long thought): `functions/summarize.js` now forbids connecting what he did not connect and says to leave things out rather than merge (NOT deployed, not tested on his week; the Nov 8-14 summary stays, there is no redo); a review spoken on the Sunday after a week shows under the week's first Sunday (stamp has weekday only).

Before that: the habit editor's chosen days and save button show on the light theme (Nov 15, NOT uploaded). A chosen day and the primary button (`PlanView` habit editor) were filled with a fixed cream, invisible on the light theme's cream page (Eddie's screenshot, planning a week). A chosen day is now orange (`Theme.ac`, like the chosen icon; Eddie, Nov 16: "why can't it just be orange?"); the primary button is orange too, like Seal the week (Eddie, Nov 16). Checked: device build compiles; `docs/screenshots/latest/habit-days-light.png` is a drawing in the app's colours, not a screenshot (another project's tests held the simulators). Not seen in the app. Same fixed cream still in `ThisWeekView.mark` (done dot) and `ProgressView` (drift square): not changed, not checked on light.

Before that: medium widget spacing and the widget gallery preview (Nov 14; uploaded as 0.2 (19), commit e5c59d8). With fewer than four habits the medium widget's rows keep the four-habit gap and sit together in the middle of the column instead of spreading over the full height (`WeekWidgetBody.medium`); four habits look as before. The gallery preview and placeholder use `WidgetSnapshot.preview`: the sample week in the app's saved theme, so the preview is cream when the widget will be. Checked: simulator build compiles; `docs/screenshots/latest/widget-medium-spacing.png` is drawn on the Mac from the same layout code (4, 3, 2, 1 habits, light and dark), not on a simulator, because another project's tests were running. XCTest not run for the same reason (no rules changed). The gallery itself can only be seen on the phone. Eddie confirmed the darker icon orange on his dock (build 18). `-MockWidgetHabits 3` shows a short day on `-OpenScreen widgets`.

Before that: the app icon has a light version (Nov 14). `AppIcon-Light.png` (cream background, bar in a darker orange D15F27 that Eddie picked from three on Nov 14, dark lower squares) is the default; the original dark `AppIcon.png` is the dark appearance; `AppIcon-Tinted.png` (greys on black) is the tinted one. `scripts/icon.swift` draws the light and tinted files. The built app's asset catalog maps all three correctly (assetutil); the home screen was NOT seen on the simulator (it would not boot while another project's tests ran) or on the phone. Uploaded as 0.2 (17) Nov 14 (commit 57ebe65); the darker orange as 0.2 (18) Nov 14 (commit 260f7a9).

Before that: a habit can be recorded on any chosen days of the week (Nov 13). The habit editor has seven day buttons (Sunday first) in place of Every day / Weekdays / Weekends; `days` stores nil, "wd", "we" or the chosen weekdays as digits ("01234" = Sunday to Thursday), see `Days` in `Rules.swift`. Built for Eddie's 10 pm bedtime (Sunday to Thursday). 19 tests pass; editor shot at `docs/screenshots/latest/plan-habit.png` (`-OpenScreen plan-habit`). Uploaded as 0.2 (16) Nov 13 (commit 6e8322e); not tried on the phone. Open: nothing on the phone is verified yet; a check tapped after midnight still lands on the new day (undecided); the prayer log's save to `data/prayerLog` is unverified against the Firestore rules; the Prayer-tab log position (five options given Nov 12, no pick yet).** The repo moved to `~/Desktop/App Development/weekly-direction` (the build cache's package paths were repointed by hand).

Earlier: a check can be taken back until the habit is due (`Rules.canUncheck`), uploaded as 0.2 (14) Nov 12 (commit 06990c7).

Earlier: 0.2 (13) uploaded Nov 11 (through b174028: mic back on the Prayer tab, prayers by week with AI summaries, caffeine as information with its own page); `summarize` (prayer mode) and `tidy` deployed.

## Dynamic Island small circle (Nov 12, in 0.2 (15), uploaded Nov 12, commit ef0fbd5)
- When another app holds the island (Eddie's case: Maps navigation), this app gets only the small detached circle. It showed
  a bare orange ring; it now shows the time left on an orange pill (`minimal:` in `WeeklyDirectionWidgets/TimerLiveActivity.swift`).
  Eddie picked it from three options shot on the simulator (`docs/screenshots/latest/island-options.png`; the "other app"
  there was a renamed copy of this app, since two activities from one app never show the small circle). Not seen on the phone.

## Caffeine wean is information, not a habit (Nov 11, in 0.2 (13))
- Eddie: "that's not really a habit... not something that should get checked off". The AM / PM dose rows are gone from This
  Week and doses no longer count toward a kept day or the streak (`Logic.dayItems` is the habits only). Days recorded
  before stay as marked.
- This Week shows today's allowance on the right of the "Daily habits" line ("CAFFEINE 150 AM · 100 PM", or "CAFFEINE-FREE");
  tapping it opens the wean's own page (`CaffeineView`, `-OpenScreen caffeine`): today's allowance, morning / afternoon, the
  plan as a staircase to zero with today marked, the next step; "Edit plan" goes to Settings. `-MockCaf 1` turns the wean on
  in sample mode.
- The web app is retired (Eddie, Nov 11): this rule no longer has to match `index.html`.

## Prayer weeks and summaries (Nov 11, in 0.2 (13); Eddie: "this will be the final thing")
- `PrayerWeeks.swift`: the log grouped under the week sealed last before each prayer ("earlier" for prayers before the first
  week). Prayer tab shows the newest week and "All weeks ›"; that opens one page per week (focus word, AI summary, the
  prayers), swiped sideways like the journal.
- Summary: asked once per finished week (week closed) when the weeks view opens, stored at `data/prayerLog/s-<weekId>` =
  `{week, summary, at}`. Uses `summarize` with `{mode: "prayers"}`; the app keeps it only if the reply says `mode: "prayers"`.
  Deployed Nov 11 (`npx firebase-tools deploy --only functions:weekly-direction:summarize`).
- Not verified: the live function's prayer mode, anything on the phone, the Firestore rules for `data/prayerLog`.

## After 0.2 (12) (Nov 11): in 0.2 (13)
- The mic stays the mic on every tab, the Prayer tab included (Eddie, after a cross and two rounds of praying hands: none sat
  well beside Apple's mic symbol). It still records a prayer there; the recording screen says PRAYER. Settled: don't reopen.

## After 0.2 (11) (Nov 11): in 0.2 (12)
- The mic on the Prayer tab shows praying hands (`TabIcon` prayer "praying"), not the cross: the tab keeps the cross, so the two marks differ (Eddie's call; no pulse, no label).

## Prayer log (Nov 11, in 0.2 (11), not tested on the phone)
Eddie: "add a running log of prayers spoken out loud to the prayer tab, below the 'things to pray for'", one mic only.
- On the Prayer tab the tab-bar mic shows the prayer mark and records a prayer; on every other tab, and from widgets and
  shortcuts, it records a thought for the journal as before. The recording screen says PRAYER.
- Same pipeline as thoughts (m4a → `transcribe`), kept on the phone until written; the file name ends `_p` so a prayer sent
  later still goes to the log. It needs no week in progress.
- Stored in a NEW collection, iOS only: `users/{uid}/weeklyDirection/data/prayerLog/{l<ms>}` = `{at, text}`. Never inside a week.
  **Unverified: the Firestore rules must allow this path.** If they don't, the app says "Couldn't save the prayer · kept on
  the phone" and the recording stays queued (nothing is lost).
- Prayer tab: "Prayer log" under the list, newest first by day; press and hold to delete. Included in Export.

## After 0.2 (10) (Nov 11, from Eddie's phone): in 0.2 (11)
- Edit / Plan the week: a long vision stays a box of at most 12 lines that scrolls inside itself; scrolling the page puts the keyboard away at once (Seal comes back). From his screen recording: a page-long vision buried the habits and Seal, and the keyboard stayed up over the whole page.
- Reading entries (journal week page, journal list, review, vision log): an empty line between an entry's paragraphs (`Journal.Block.read`). Display only; stored entries keep single line breaks.

## After 0.2 (9) (Nov 10): in 0.2 (10)
- Settings: the Practice mode row is removed (Eddie). The practice code stays in `Store`, unreachable (only `-MockPractice` in sample mode).
- `tidy` function: spoken text is edited, never answered (transcript tags + a guard that returns his own words); deployed Nov 10.

## After 0.2 (8), from Eddie's phone (Nov 10): in 0.2 (9)
- Progress card says "1 of 7 days kept" on one line; "% on time" removed there and from the Habits rows (always 100 since the Nov 8 rule: on time or missed). Still shown on the week's own stats pages.

## Label batch before the freeze (Nov 10, Eddie agreed to the list)
- This Week: "Day N of M" removed; "Review due" is the caps label; the streak card's "N to M" removed.
- Past week's journal page: "Open week" is now "Week summary". Vision page: "swipe for other weeks" removed.
- Settings: intro lines removed from Saturday questions and Caffeine wean; Reminders shows a line only when notifications are blocked.
- Prayer: "Remove from list" in caps. Widget habit names and the Progress habits detail line shrink instead of cutting off.
- Checked: the widget preview's ticked Work Review is the preview's own sample; `WidgetBridge` sends missed as missed.
- Left on purpose: two past-week pages, two pill styles, prayer column width, the "Reflect" naming, X versus chevron.

## The four picks before the freeze (Nov 10, after the debugging run)
- Review: Next / Close the week is a fixed footer; the week's journal is read-only there (edited in the journal); the line being typed stays above the keyboard; nothing scrolls under the grabber.
- Review reflection is kept on the phone (`ReviewDraft`, UserDefaults, never Firestore) until the week closes: survives swipe-down, a widget recording, leaving the app.
- Edit the week: back is Cancel, asks before discarding a change, never writes or resumes a draft (a resumed draft put back old day marks and habits). New-week planning still drafts ("Later").
- Journal week page and entry editor use the app's caps top bar.
- Checked on the simulator with sample data: all four. Not checked: the phone, the real account, the UserDefaults path of the review draft (sample mode keeps it in memory).

## Debugging run on iOS 27, iPhone 14 Pro simulator (Nov 10, after 0.2 (7))
- Every `-OpenScreen` screen shot in dark, eight in light; then by hand in sample data: check / uncheck / fail a habit, About note, day strip, vision, edit the week, habit editor, journal add / menu / delete, earlier weeks and swiping, recording screen (preview words only), prayer add / open / edit, the Saturday review, rating, closing, planning and sealing the next week. Plus a read-only code audit.
- Fixed: a recording whose week closed before it was sent is kept instead of deleted; Stop / Cancel while the mic is still opening no longer leaves a hidden recording or a stuck mic; the phone stays awake while recording; a thought that arrives after the review opens is included when the week closes; rating proposals are asked again if the first request failed; the habit editor only raises the keyboard for a new habit; text no longer runs under Edit / Close on the vision page; the entry menu no longer shows the mic through its gap; a not-kept day is dark in the light theme (was invisible); VoiceOver says "Journal" and plain habit states.
- Verified: 15 tests, device build, shots of the vision page, entry menu and the light week. Not verified: every recorder fix (the simulator's sample mode never opens the microphone), anything on the phone.

## Prayers without a full page (Nov 10)
- A prayer that is only its name opens as a half sheet with "Add to this prayer"; Edit or that line lifts it to the full page. A prayer with text, the life prayer and New still open full height. The list stays plain rows (a text preview line was tried and removed the same day: Eddie wants the list simple).
- Layout only: no change to what is saved. Verified: simulator shots `prayer`, `prayer-short`. Not verified: on the phone; the lift to full height when Edit is tapped.

## Sphere page (Nov 10, after 0.2 (3))
- Tap a row in Progress → Growth to open the sphere: "Better in N of the last M weeks", weeks without slipping, a running line (better steps up, worse steps down), and "In your words": the sentence each rating rested on, newest first.
- Each rating now also saves `t`, the sentence, but only when he kept the proposed rating (a rating he changed has no sentence that fits). Ratings made by hand, and every week closed before this, have none.
- Journal: "Write" is "+ NEW" on the section line, same as Prayer.
- Verified: 15 tests, shot `sphere`. Not verified: on the phone; real sentences (they need the undeployed `tidy` function).

## After 0.2 (2) (Nov 10)
- Sounds (`Sound.swift`, the web's tones as short sine notes): a rising note when a timer starts, a two-note chime when a habit is finished, four rising notes when the day is kept or a week is closed. Follows the Sounds setting and the silent switch; never plays while the mic is open.
- Practice mode (Settings → Practice mode): the app switches to the sample week on a Saturday evening so the review, rating, planning and sealing can be tried. The account's listeners are detached, every write stays in memory (`Store.isMock`), widgets and reminders are left alone, and leaving reloads the real data. Voice and AI functions still work in it. Recordings made in practice never reach the real journal, and real ones waiting on the phone are not sent during practice. His own settings (theme, questions) stay.
- Widgets: true black background. Habit sheet: icon, name and Done on one centre line.
- Verified: 15 tests, shots `week-practice` (banner via `-MockPractice 1`), `habit`. Not verified: the sounds (not heard), entering / leaving practice with a real account, on the phone.

## After 0.2 (1): Eddie's first device pass "looks good" (Nov 10)
- Small fixes: tab-bar mic 60 → 72; a finished habit's icon is white; habit sheet shows when / start-by / timer as one quiet line each; a plain habit (no start-by, no timer) can be unchecked the same day, timed ones stay final.
- Offline dictation: a recording made offline stays on the phone with the words the phone itself heard (sidecar `.txt`), shows in Journal and on This Week as a "waiting to send" placeholder, and becomes a normal entry when the server has it. On-device live words already work offline where the phone supports them.
- Widget extension `WeeklyDirectionWidgets` (new target, App Group `group.com.redeemedtools.WeeklyDirection`, URL scheme `weeklydirection://`):
  - Live Activity / Dynamic Island for the running habit timer (`TimerLiveActivity`), kept in step by `WidgetBridge.sync` whenever the weeks change or the app comes forward / goes back.
  - This Week widget in small, medium, large and Lock Screen rectangular; large shows range, focus word, verse, today's habits and a Dictate button. Read-only: habits cannot be checked from a widget.
  - Dictate: round Lock Screen widget, an iOS 18 control (Lock Screen buttons, Control Center, Action button), and a Shortcuts / Siri action (`DictateIntent`).
- Verified: 15 tests, the Home Screen widget layouts via `-OpenScreen widgets` (same views, drawn in the app), simulator build of both targets. **Not verified: anything in the extension running for real** (widgets on a Home Screen, the Dynamic Island, the control, the App Group hand-off), offline recording on a device.

## Dictation screen and growth by sphere (Nov 10, late)
- Recording screen: live words in Georgia 17 from the top of the page down (auto-scrolls once full), wave, elapsed time as the one number, smaller orb. "Tap to finish" and the header timer are gone. The dictation card in plan / review shows up to 10 lines.
- Growth is by sphere, not by exact question (questions change week to week): each rating is saved with `s`, the question's group in the library ("Anchor" for the anchor question, "Other" if it is in no group). A sphere's week is the balance of its questions. The rating step shows the sphere above each question.
- Verified: 14 tests, shots `recording`, `progress-growth`, `close-rate`. Not verified: live words scrolling on a real recording, on the phone.

## Growth from reflections (Nov 10)
- Eddie picked option A (one colour; green / red rejected because red and orange both read as alerts) and past weeks stay empty.
- Review is two steps: reflect, then "How did it go?" with Worse / Same / Better per question. The `tidy` function (mode `rate`) proposes each rating with the sentence it rests on; he confirms or changes it; tap again clears it. Without the function the buttons start empty and work by hand.
- Closing saves `growth: [{q, v}]` on the week (v 1 / 0 / -1, only rated questions). **A field the web app does not write or read**, approved by Eddie for this feature.
- Progress has a third view, Growth (`Growth.swift`): a row per question, a square per closed week (last 8, newest right), and improving / steady / slipping once a question has four rated weeks (last three against the three before).
- The mockup view is gone (`GrowthMock.swift` removed); its screenshots stay in docs/design/findings/2026-11-10-growth.
- Verified: 14 tests (rows, empty cell, trend), shots `progress-growth`, `close-rate`. Not verified: the AI's proposals, closing a rated week, on the phone. `tidy` still not deployed.

## Questions are prompts (Nov 10)
- Review page: the Saturday questions are shown as prompts only; there is one free reflection (spoken or typed) and this week's journal. Closing saves the journal plus the reflection as one more stamped entry ("Saturday, 5:32 pm" + text, no blank lines inside). iOS no longer writes "question + answer" blocks; weeks closed on the web still have them and still display.
- `tidy` is now `{mode: "vision" | "reflection", text}` → `{text}` only (the per-question split is gone). Still not deployed.
- Verified: shot `close`, 13 tests. Not verified: closing a week with a spoken reflection, on the phone.

## Review on the main page (Nov 10)
- This Week on review day / when due: a block under the day strip with "Reflect on this week" (the mic opens the review and starts listening; the row opens it to read or type) and "Plan next week" (muted until the week is closed; opens the review). Replaces the old "Weekly review" card.
- Timing (Eddie, later Nov 10): the block shows from the close hour on, or earlier on review day once every habit of the day is done, failed or missed; before that the page is just the week. Whenever the block shows, the habit list is tucked under one row ("Daily habits · done for today" or "· N still open", tap to open).
- Review page: no boxes, no standing subtext.
- Verified: shots `week-review`, `week-due` (habits still open, so not tucked), 13 tests. Not verified: the tucked state, the mic auto-start, on the phone.

## Talk first: review and plan by voice (Nov 10)
- `DictateCard` (Dictate.swift): "Reflect on this week" on the close sheet, "Plan next week" / "Talk through this week" above the Vision field. Records with the same recorder, transcribes with `transcribe`, hands the text to the screen; nothing joins the journal and nothing is saved until the screen's own Close / Seal.
- New Cloud Function `tidy` (`functions/tidy.js`, exported in `functions/index.js`): cleans spoken text (fillers, repeats, false starts) without summarizing; review mode places what was said under the Saturday questions (`answers`, `other`). **Not deployed**: Eddie runs `npx firebase-tools deploy --only functions:weekly-direction:tidy`. Until then the app falls back to the words as spoken and says so.
- Review: answers are added to what is already typed; `other` goes under Reflection. Plan: tidied text is appended to the vision and the draft saves as usual.
- Not built: AI suggesting habits or a focus word (Eddie was unsure he needs it).
- Verified: simulator shots `close`, `plan` (idle card only), 13 tests, `node --check` on the function. Not verified: recording, transcription, the tidy function's output, anything on the phone.

## Edit / plan the week restyle (Nov 10)
- Layout only; the draft, seal and field-level writes are untouched. Serif page title ("Edit the week" / "Plan the week") under an accent eyebrow. Order is now word, verse, vision, habits, Saturday questions, week started (vision used to be last).
- Verse is one card: the words in italic, the reference under them. Habit rows show the time under the name (it was cut off). Library chips use the caps font. Questions are one card. Week started is one row.
- Seal is an accent button in a fixed footer ("Seal the changes" when editing), with the missing-piece hint above it; the footer hides while the keyboard is up.
- Verified: simulator shot `plan` (top of the page only), 13 tests. Not verified: the lower half of the page, typing with the keyboard, sealing, on the phone.

## Timer restyle (Nov 10)
- The kitchen-timer face (own colours, overlapping numbers, plain-text Stop) is replaced: accent eyebrow "Timer · N min", the habit name as a serif page title, one accent ring that empties on a quiet track with the time and "ends h:mm" inside, and Stop timer as the app's outlined row. Uses the theme colours, so it follows light mode. The ring draws in on open. Timer rules and writes are unchanged.
- Verified: simulator shots `focus`, `focus-light`. Not verified: on the phone; the finish moment; habits longer than 60 min (the ring is now always the habit's own length, the old face was out of 60).

## Week swiping and motion (Nov 10)
- Week page (Journal → a week): swipe sideways for the week before / after, or tap the older / newer focus words at the bottom. Slides in from the side swiped. Off while selecting entries.
- Motion ported from the web (`rise`, `wordland`, `sqpop` / `ckpop`), in `Theme.swift`: This Week (focus word settles out of a blur; day strip, habits, latest thought, streak rise in a stagger; check and day square pop when they change), Journal entries, Prayer rows, Progress hero. Entrances and tap responses only, nothing loops; skipped with Reduce Motion.
- Not verified: how any of it feels (screenshots only show the settled pages); the swipe gesture next to vertical scrolling; on the phone.

## Settings rework (Nov 10)
- First page is short rows: Appearance, Sounds, Reminders, Saturday questions (count), Caffeine wean (state), Export, Sign out; the account is one quiet line at the bottom.
- Saturday questions has its own page: anchor, then each group as a list of editable questions with add / remove and New group. Still saved as the web's one text (`qLib`, `# Group` lines); nothing is written unless something was edited.
- Caffeine wean has its own page with what the web has and iOS lacked: starting limit, drop, days, start date (`cafStart`, `cafStep`, `cafDays`, `cafFrom`), today's dose and the steps. A finished plan says so and offers "Start a new wean today". Turning it on sets `cafFrom` when it was empty (the web does this at launch).
- Editing the open week moved from Settings to the page the focus word opens ("Edit this week", VisionView).
- Not verified: on the phone; editing questions and caffeine numbers with the keyboard (screenshots only); real data.

## Mic feedback (Nov 10)
- Starting a recording: heavy knock + system begin-record tone (1113) on the tap, before the microphone opens. Stopping: rigid knock + end-record tone (1114). Cancel keeps the light tick. Haptics are now allowed while the recording session is active (iOS mutes them by default, which is likely why it felt soft).
- Not verified: any of it. The simulator has no haptics and the tones were not heard; needs the phone.

## Past-day correction (Nov 10)
- Habit sheet on a past day of the open week: "Change <day> to failed" plus a confirm that names the day and what is recorded. Works for a done or a missed habit; a failure stays final; a past day still cannot be checked off. Writes what a same-day failure writes (`id: false`, `id@fail: true`, mark `drift`). Closed weeks stay read-only.
- iOS only: the web app still closes the sheet on past days, but shows the failure.
- Verified: unit test (13 pass), simulator shot `habit-past`. Not verified: on the phone, on real data.

## Polish pass (Nov 9, evening)
- Habit names now match the web: Barlow Regular 16.5, no extra tracking (was Medium 18 + tracking); meta Barlow Condensed 13.
- Type scale down everywhere: screen titles 34 (focus word on This Week 40), rows 16, descriptions 14, labels 12, stats numbers a step smaller. Journal entry text stays 18.
- Journal: card shows the latest three entries (latest in full, older shortened); week page has quiet italic times and roomier lines; new-entry screen has a placeholder, this week's questions as read-only prompts, and keeps an unfinished entry on the phone (UserDefaults `entryDraft.<weekId>`, never Firestore).
- Not verified: anything on the phone; the kept-draft path (sample-data mode skips it); older entries on the card clamp to one line in the simulator although two are allowed.
- Flat style: Eddie tried the idea and said "keep original" (Nov 9). The Settings switch is removed; the preview stays behind `-MockStyle 1/2` in sample-data mode only.
- Caps font (Eddie, Nov 9): habit names, row titles, buttons and controls use Barlow Condensed SemiBold caps (`.caps()` in Theme.swift). Page titles and journal text keep the serif; sentences, descriptions, typed text and the account email keep Barlow.
- Mic-first layout (Eddie, Nov 9): tab bar is This Week, Journal, mic (raised, records from any screen), Prayer, Progress. This Week shows the latest thought under the habits. Reflect is `JournalList.swift`: this week's entries newest first, then earlier weeks, Write at the top. The old journal card, the Journal | Prayer switch and the mic dock are removed; `-OpenScreen reflect-past` is gone. Layout only: entries are read and written as before. Starting a recording no longer switches tabs.
- Not verified: recording from the centre mic on a device; the "Transcribing… / N waiting · Retry" line in its new places (This Week above the latest thought, top of Journal).
- Dictation (Nov 9, late): the recording space is an overlay (0.16 s fade, orb grows from the tab mic), not a full-screen cover. Finishing closes it at once; transcription runs behind (`Recorder.sending`), the latest-thought strip shows the on-device words as "Just now · transcribing" until the real text lands, and a new recording can start meanwhile. Audio session and recorder set-up run off the main thread; live words start 0.35 s after the screen opens. Not verified on a device: any of it (sample data records nothing).
- Journal page (Eddie, Nov 9: "paper for light mode, not dark"): the journal list, week page and editor use their own page: warm brown-black in dark mode, the web's cream paper in light mode, Georgia throughout, plain-word buttons, italic stamps (`Theme.j*`). Georgia in light mode too is Claude's call (the paper mockup he saw was Fraunces); one line to switch back.
- Stats (Eddie approved the mockup, Nov 9): one headline, week grid, one quiet line for what slipped, habits as bars. A week in progress is never compared with a finished one; the all-time trend shows finished weeks only. Old six-box grid, daily trend and habit cards removed.
- Journal colours (Eddie, Nov 9): warm / paper tones on the write and edit screen ONLY. The Journal list and week page use the app's default colours (they keep Georgia and plain-word buttons). A ruled "Earlier weeks" divider separates this week from prior weeks.
- Habit tap opens a half sheet (medium detent, pull up for full).
- TestFlight: `scripts/testflight.sh` (archive + local .ipa) and `scripts/testflight.sh upload`. Build number = build time. `ITSAppUsesNonExemptEncryption` = false. Upload needs an App Store Connect app record for com.redeemedtools.WeeklyDirection and is Eddie's call each time.
- Previous state: run DAY-2026-11-09 DONE.

## Run DAY-2026-11-09 (see docs/runs/DAY-2026-11-09.md)

| Item | Result | Proof |
|---|---|---|
| §1.1 journal parser | Ported from the web's rfBlocks; script-checked against sample text. Cause of the phone's "Nothing yet this week" NOT confirmed (old parser was logically equivalent). | commit 6233d45 |
| §1.2 Reflect pillarbox | Content takes full width | shots reflect*.png |
| §1.3 fonts | Fraunces, Barlow, Barlow Condensed bundled + UIAppFonts | every shot |
| 3.1 This Week | Built | docs/screenshots/latest/week.png, week-day.png vs spec 01, 02 |
| 3.2 Habit sheet | Built | habit.png vs spec 03 |
| 3.3 Timer focus | Built | focus.png (no reference image) |
| 3.4 Vision | Built | vision.png vs spec 05 |
| 3.5 Journal | Built | reflect, week-page, week-page-select, entry-menu, edit, write vs spec 10–16 |
| 3.6 Recording | Built; audio, live words, upload, queue, intent NOT exercised (simulator shows sample words only) | recording.png vs spec 17 |
| 3.7 Prayer | Built | prayer, prayer-open vs spec 18, 19 |
| 3.8 Progress | Built | progress, progress-habits vs spec 20, 21 |
| 3.9 Stats | Built; sample week's numbers equal the reference (10/13, 100% · 7/7, 1/2/1) | stats, stats-all vs spec 22–24; testWeekStatsAndCells |
| 3.10 Close | Built | week-review, close-review, closed-review vs spec 25–27 |
| 3.11 Plan / Re-plan | Built | plan.png vs spec 08, 09 |
| 3.12 Settings | Built | settings.png vs spec 06, 07 |
| 3.13 Notifications | Built as local notifications with the server's reminder rules and wording | testRemindersMatchTheServerRules |
| Tests | 12 XCTest cases pass on the simulator | scripts/test.sh → "12 passed, 0 failed" |

## Approaches tried and why they failed
- `git push` from the Claude shell: no GitHub credentials there ("could not read Username"). Commits are local until Eddie pushes.
- Mac Catalyst snapshot mode: dropped on Eddie's instruction; one iPhone 14 Pro simulator via simctl is allowed instead.

- XCTest failure output: a failed assertion hangs for 60 s instead of printing the values; print them in the test to see them.

## Decisions
- 2026-11-09: sample data mode (`-UITestSeed 1`, `-OpenScreen <name>`, `-MockNow`) never touches Firebase; `-OpenScreen` is ignored on a real account.
- 2026-11-09: transcribe and summarize follow the web app, not SPEC §2 where they differ (raw audio body with Content-Type and X-Duration; summarize takes {text, focus} and the client writes summary + summaryAt).
- 2026-11-09: reschedule UI not ported: under the grace rule (from 2026-11-08) the web app never offers it.

- 2026-11-09: reminders copy functions/reminders.js (15 min before start-by and before grace ends), not SPEC 3.13's "30 min left".
- 2026-11-09: not built: Control Center control (needs a widget extension target), synthesized sounds (the Sounds switch only saves
  the setting), caffeine wean schedule settings and dose log, review day/hour and home timer settings, life-prayer import link,
  reschedule (dead under the grace rule), light-theme polish pass.

## Open questions for Eddie
- If web push is still on for the PWA and local notifications are turned on in the native app, reminders arrive twice. Turn one off?
- Firebase iOS app is registered with bundle id `om.redeemedtools.WeeklyDirection` (missing "c"). Fix in the Firebase console and re-download the plist.

## Device checklist (only a real iPhone can prove these; use a throwaway week, not the real record)
1. Launch: sign in; fonts are Fraunces/Barlow; Reflect shows this week's entries (§1 bug 1: cause unconfirmed until seen).
2. Check a plain habit → appears in the web app within seconds; the day square fills; last habit keeps the day.
3. Timed habit: tap → timer runs, close and reopen, finishes and completes the habit; Stop timer clears it.
4. Mark failed → final, day marked not kept; shows the same in the web app.
5. Reflect: Write, Edit (stamp kept), Delete one, Select → delete several; compare liveRefl in the web app.
6. Record 10 s: mic and speech permissions, live words appear, "Added to this week"; then airplane mode → "1 waiting · Retry".
7. Shortcuts app → "Reflect" action; Back Tap; long-press the app icon → Reflect.
8. Prayer: new, edit, remove.
9. Settings: theme, Export (share sheet with a JSON file), notifications on → a start-by reminder arrives.
10. Re-plan the throwaway week (marks kept), Close it (percentage, reflection, summary arrives), plan the next one (new week doc).
