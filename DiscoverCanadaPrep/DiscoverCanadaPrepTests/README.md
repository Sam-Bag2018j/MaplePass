# DiscoverCanadaPrepTests

Unit tests for the pure logic and shipped content. They cover:

- **ProgressServiceTests** — XP/levels, accuracy, streaks, set mastery, readiness, weak-area ranking.
- **SRSSchedulerTests** — SM-2 intervals, "again" reset, ease-factor floor (1.3), due dates.
- **QuizEngineTests** — option shuffling keeps the correct answer, practice-set chunking invariants, mock balance/no-dupes.
- **ContentIntegrityTests** — the bundled `questions.json` has unique ids, valid options/answers, non-empty explanations, and a context note on **every** question; study aids + match sets load.

## Enabling the test target (one time, ~30 seconds in Xcode)

These files are intentionally **not** wired into a target yet, so the app keeps
building cleanly on its own. To turn them on:

1. **File ▸ New ▸ Target… ▸ Unit Testing Bundle.** Name it `DiscoverCanadaPrepTests`,
   Target to Test = `DiscoverCanadaPrep`.
2. Delete the sample `.swift` file Xcode creates in the new group.
3. Drag the four `*.swift` files in this folder into the new test target
   (check "Add to target: DiscoverCanadaPrepTests").
4. Run with **⌘U**.

(They're kept out of the project file deliberately — adding a test target is a safe,
one-click action in Xcode, whereas hand-editing `project.pbxproj` risks the project
that's about to ship.)
