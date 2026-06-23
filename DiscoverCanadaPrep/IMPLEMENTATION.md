# MaplePass — Complete Implementation Guide

> An in-depth, file-by-file walkthrough of how **MaplePass** (the Canadian
> citizenship-test prep app) is built: architecture, data model, storage,
> services, UI, content generation, the offline "current facts" engine, the
> screenshot/marketing automation, tooling, and the conventions that hold it all
> together. Target reader: a developer (or future-you) who needs to understand or
> extend any part of the project.

---

## Table of contents

1. [What the app is](#1-what-the-app-is)
2. [Tech stack & project configuration](#2-tech-stack--project-configuration)
3. [Repository map](#3-repository-map)
4. [Architecture & layering](#4-architecture--layering)
5. [The data model](#5-the-data-model)
6. [Storage & persistence (SwiftData, macro-free)](#6-storage--persistence-swiftdata-macro-free)
7. [App entry & composition root](#7-app-entry--composition-root)
8. [The content pipeline (how questions are generated)](#8-the-content-pipeline-how-questions-are-generated)
9. [The offline "current facts" engine](#9-the-offline-current-facts-engine)
10. [ContentStore — the in-memory bank](#10-contentstore--the-in-memory-bank)
11. [Services (quiz, timer, SRS, flashcards, progress, subscriptions, reminders)](#11-services)
12. [The design system](#12-the-design-system)
13. [Feature screens](#13-feature-screens)
14. [Monetization & gating](#14-monetization--gating)
15. [Accessibility & theming](#15-accessibility--theming)
16. [The app icon generator](#16-the-app-icon-generator)
17. [Screenshot harness & marketing automation](#17-screenshot-harness--marketing-automation)
18. [Privacy & compliance](#18-privacy--compliance)
19. [Testing](#19-testing)
20. [Tooling reference](#20-tooling-reference)
21. [Identifiers & build settings reference](#21-identifiers--build-settings-reference)
22. [Best practices used in this project](#22-best-practices-used-in-this-project)
23. [How to extend the app](#23-how-to-extend-the-app)

---

## 1. What the app is

MaplePass helps candidates pass the Canadian citizenship test. It bundles a
185-question bank (each with a plain-English explanation), timed mock exams in the
real exam format (20 questions, 15 to pass), spaced-repetition flashcards, a
"practice by parts" study path with mastery tracking, a maple-leaf **matching
game**, a structured study guide with the official PDF deep-linked, and an
**offline** system that keeps time-sensitive answers (Prime Minister, premier,
mayor…) correct for the current date. It is monetized with a StoreKit 2
subscription (weekly / monthly / annual + a 1-day free trial) and a small free
sample.

Everything works **offline**. No account, no servers, no analytics, no tracking.

---

## 2. Tech stack & project configuration

| Setting | Value |
|---|---|
| UI | SwiftUI |
| Persistence | SwiftData (`@Model`) for user state; in-memory Codable structs for static content |
| State | `@Observable` services injected via `.environment(...)` |
| Payments | StoreKit 2 |
| PDF | PDFKit (`UIViewRepresentable`) |
| Notifications | UserNotifications (local only) |
| Min deployment | iOS **18.2** |
| Swift | 5 language mode (`SWIFT_VERSION = 5.0`), modern concurrency + macros toolchain |
| Bundle ID | `com.hackerbank.DiscoverCanadaPrep` |
| Module / target name | `DiscoverCanadaPrep` |
| Home-screen name | `MaplePass` (`INFOPLIST_KEY_CFBundleDisplayName`) |
| Team | `PY5CLUSTQ7` |
| Project format | Xcode `objectVersion = 77`, **file-system-synchronized groups** |

**File-system-synchronized groups** (`PBXFileSystemSynchronizedRootGroup`) is the
single most important project fact: the target's root group points at the
`DiscoverCanadaPrep/` source folder, and **any file added to disk under it is
automatically compiled / bundled** — no `project.pbxproj` editing to add source
files or resources. Consequences:
- New `.swift` files, `.json` resources, the PDF, and `Assets.xcassets` are picked
  up automatically.
- The unit-test files live in a *sibling* folder (`DiscoverCanadaPrepTests/`) on
  purpose, so they are **not** swept into the app target until you create a test
  target.
- `Info.plist` is generated (`GENERATE_INFOPLIST_FILE = YES`); plist values are set
  via `INFOPLIST_KEY_*` build settings rather than a checked-in plist.

Key generated/asset configuration:
- `ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon`, `…GLOBAL_ACCENT_COLOR_NAME = AccentColor`.
- `PrivacyInfo.xcprivacy` ships in the bundle (declared: no tracking, no data collected).
- StoreKit testing config is referenced by the shared scheme (see §14).

---

## 3. Repository map

```
canada-citizinship-test/
├─ Discover-Canada-Study-Guide-and-Cheat-Sheet.md   # the source study guide (Phase 1)
├─ Makefile                                          # md → PDF/EPUB export (pandoc)
├─ tools/
│  ├─ build_questions.py        # generates + validates Resources/questions.json
│  ├─ update_current_facts.py   # validates + date-stamps current_facts.json (build/CI)
│  └─ make_icon.py              # renders the app icon (Pillow)
└─ DiscoverCanadaPrep/                               # the Xcode project root
   ├─ DiscoverCanadaPrep.xcodeproj
   ├─ PUBLISHING.md             # App Store submission steps
   ├─ IMPLEMENTATION.md         # (this file)
   ├─ DiscoverCanadaPrepTests/  # ready-to-enable unit tests (separate folder)
   ├─ marketing/                # screenshots, frames, support/privacy pages, playbook
   └─ DiscoverCanadaPrep/       # ← the synchronized app source root
      ├─ App/                   # entry, composition root, SwiftData schema
      │  ├─ DiscoverCanadaPrepApp.swift
      │  ├─ RootView.swift
      │  └─ AppEnvironment.swift
      ├─ Models/
      │  ├─ Static/             # Codable content types (in-memory only)
      │  │  ├─ StaticContent.swift   # Question, SourceReference, FlashcardSeed, Deck, ContentBank
      │  │  ├─ Taxonomy.swift        # Category, QuestionType, Difficulty, Province
      │  │  ├─ StudyContent.swift    # StudyChapter / StudySection
      │  │  └─ StudyAids.swift       # mnemonics, confusions, cram, checklists, match sets
      │  ├─ User/UserModels.swift    # SwiftData @Model classes (user state)
      │  └─ FlashcardItem.swift      # unified flashcard view-type
      ├─ Services/              # @Observable logic (no UI imports)
      │  ├─ ContentStore.swift  ContentStore + overrides + lookups
      │  ├─ Persistence.swift   macro-free fetchAll helper
      │  ├─ QuizEngine.swift    builders, option shuffling, practice sets
      │  ├─ ExamTimerController.swift
      │  ├─ SRSScheduler.swift  SM-2 spaced repetition
      │  ├─ Flashcards.swift    deck resolution + mutations
      │  ├─ ProgressService.swift  analytics + gamification
      │  ├─ SubscriptionManager.swift  StoreKit 2
      │  ├─ CurrentFactsService.swift  offline dated facts
      │  └─ ReminderService.swift  local notifications
      ├─ DesignSystem/
      │  ├─ Theme.swift         color/type/spacing tokens + dcCard
      │  ├─ Components.swift     buttons, chips, rings, badges, empty states
      │  └─ Components/
      │     ├─ QuestionComponents.swift  ContextNote, AnswerOptionRow, QuestionCard, TimerBadge…
      │     ├─ SourceLinksView.swift     "review the source" → Study + PDF
      │     └─ ConfettiView.swift        pass celebration
      ├─ Features/              # one folder per screen
      │  ├─ Onboarding/  Home/  Practice/  PracticeSets/  QuizPlayer/  Results/
      │  ├─ Flashcards/  Study/  StudyAids/  Matching/  PDFViewer/  Settings/  Paywall/
      │  └─ Placeholders.swift  (MockExamHomeView lives here)
      ├─ PreviewSupport/
      │  ├─ PreviewData.swift          (#if DEBUG) in-memory container + ContentBank.preview
      │  └─ ScreenshotSupport.swift    (#if DEBUG) the App Store screenshot harness
      ├─ Resources/
      │  ├─ questions.json      generated bank (185 Q)
      │  ├─ current_facts.json  effective-dated time-sensitive answers
      │  ├─ study.json          9 chapters → sections
      │  ├─ study_aids.json     mnemonics / confusions / cram / checklists / match sets
      │  └─ DiscoverCanada.pdf  the official guide (deep-linked)
      ├─ Configuration/Products.storekit
      ├─ Assets.xcassets/ (AppIcon, AccentColor)
      └─ PrivacyInfo.xcprivacy
```

App source is ~5,000 lines of Swift across ~40 files.

---

## 4. Architecture & layering

Four layers, dependency direction **Views → Services → Models** (no service imports
a View; no model imports a service):

```
            ┌──────────── App / composition root ────────────┐
            │  DiscoverCanadaPrepApp  →  injects services via  │
            │  .environment(...)  +  .modelContainer(...)      │
            └───────────────┬──────────────────────────────────┘
                            │
   Views (Features/) ───────┼───────►  Services (@Observable)  ───►  Models
   read @Environment        │          ContentStore, QuizEngine,     Static (Codable)
   services + @Environment  │          ProgressService, SRS, …        User (@Model)
   (\.modelContext)         │
                            ▼
                    DesignSystem (tokens + components)
```

The **composition root** (`DiscoverCanadaPrepApp`) is the only place that
constructs services and wires the SwiftData container. Services are plain
`@Observable` classes injected once and read anywhere with
`@Environment(ServiceType.self)`. This keeps everything testable and avoids
singletons.

**The decoupling rule that makes content updates painless:** user records never
hold a SwiftData relationship to a question. They reference content by a stable
`String` id (`questionID`, `cardID`). The question bank can grow or change between
releases with **zero migrations** and the on-device store stays tiny.

---

## 5. The data model

### 5.1 Static content (Codable, in-memory only)

`Models/Static/StaticContent.swift` defines the immutable bank decoded from
`questions.json`. The headline type is `Question`:

```swift
struct Question: Codable, Identifiable, Hashable {
    var id: String
    var category: Category
    var type: QuestionType          // .multipleChoice | .trueFalse
    var prompt: String
    var options: [String]
    var correctIndex: Int
    var explanation: String         // one-line "why"
    var context: String?            // the richer "Good to know" note (always present in shipped data)
    var source: SourceReference     // back-link to Study chapter + PDF page
    var difficulty: Difficulty
    var provinceTag: Province?      // nil = nationwide; set = only shown for that province
    var isTimeSensitive: Bool       // monarch/PM/premier… (driven by current_facts.json)
    var tags: [String]

    var correctOption: String {
        options.indices.contains(correctIndex) ? options[correctIndex] : ""
    }
}
```

It has a **custom `init(from:)`** so the JSON is forgiving and forward-compatible —
missing fields get sensible defaults instead of failing the whole decode:

```swift
init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    id = try c.decode(String.self, forKey: .id)
    category = try c.decode(Category.self, forKey: .category)
    type = try c.decodeIfPresent(QuestionType.self, forKey: .type) ?? .multipleChoice
    …
    source = try c.decodeIfPresent(SourceReference.self, forKey: .source)
        ?? SourceReference(chapter: category.displayName)
    difficulty = try c.decodeIfPresent(Difficulty.self, forKey: .difficulty) ?? .medium
    isTimeSensitive = try c.decodeIfPresent(Bool.self, forKey: .isTimeSensitive) ?? false
    tags = try c.decodeIfPresent([String].self, forKey: .tags) ?? []
}
```

Supporting types in the same file:
- `SourceReference { chapter, section?, inAppSectionID?, pdfPage? }` — the dual
  source pointer (in-app Study anchor **and** 1-based PDF page).
- `FlashcardSeed` — pre-authored flashcards shipped in the bank.
- `Deck { id, title, subtitle, systemImage, kind(.curated/.smart), cardIDs?, filter? }`
  — curated decks list explicit ids; smart decks carry a `filter` token
  (`"mistakes"`, `"due"`, `"flagged"`, `"bookmarked"`) resolved at runtime.
- `ContentBank { version, questions, flashcards, decks }` — the root decoded object.

### 5.2 Taxonomy (`Models/Static/Taxonomy.swift`)

Four enums classify everything and provide display metadata:
- `Category` — the 9 chapters of *Discover Canada* (`rightsResponsibilities`,
  `whoWeAre`, `history`, `modernCanada`, `government`, `elections`, `justice`,
  `symbols`, `economyRegions`). Each carries `displayName`, `shortName`, and a
  `systemImage` (SF Symbol).
- `QuestionType` (`multipleChoice` / `trueFalse`).
- `Difficulty` (`easy`/`medium`/`hard` + a `weight`).
- `Province` — 13 cases (`on, qc, bc, ab, mb, sk, ns, nb, nl, pei, yt, nt, nu`) with
  `displayName`, `capital`, `isTerritory`, and `crownRepresentativeTitle`
  (Lieutenant Governor vs Commissioner).

### 5.3 Study content & study aids

- `StudyContent.swift` → `StudyChapter { id, title, subtitle, systemImage, pdfPage?, sections:[StudySection] }`,
  `StudySection { id, title, points:[String], didYouKnow?, pdfPage? }`. Decoded from `study.json`.
- `StudyAids.swift` → `MnemonicGroup`, `ConfusionPair`, plus `MatchSet { title, pairs:[MatchPair] }`
  and the umbrella `StudyAids { mnemonics, confusions, cram1Hour, last10Minutes,
  examDayChecklist, finalTips, studyTrackerTopics, matchSets? }`. Decoded from `study_aids.json`.

### 5.4 The unified flashcard (`Models/FlashcardItem.swift`)

A flashcard can come from three sources (a shipped seed, a user-created card, or a
question the user saved). `FlashcardItem` unifies them so one SRS engine reviews all
three, keyed by the same `id` (which is also `FlashcardState.cardID`):

```swift
struct FlashcardItem: Identifiable, Hashable {
    enum Origin { case seed, user, question }
    let id: String
    let front, back: String
    let context: String?
    let category: Category
    let source: SourceReference?
    let origin: Origin

    init(question: Question) {
        id = question.id
        front = question.prompt
        back = question.correctOption + "\n\n" + question.explanation
        context = question.context
        category = question.category
        source = question.source
        origin = .question
    }
    // + init(seed:) and init(user:)
}
```

### 5.5 User state (SwiftData `@Model`, `Models/User/UserModels.swift`)

These are the **only** persisted types. They reference content by string id.

| Model | Purpose | Notable fields |
|---|---|---|
| `UserSettings` | one row; preferences + onboarding | `provinceRaw`, `examDurationMinutes`, `passThreshold`, `testDate?`, `themePreferenceRaw`, `remindersEnabled`, `reminderHour`, `dailyGoal`, `hasCompletedOnboarding`, `hasRequestedReview` |
| `QuizAttempt` | one quiz/mock/set session | `mode`, `categoryRaw?`, `setID?`, `score`, `total`, `passed`, `startedAt`, `durationSeconds`, `results` (cascade) |
| `QuestionResult` | one answered question | `questionID`, `categoryRaw`, `selectedIndex?`, `correctIndex`, `wasCorrect`, `timeSpentSeconds`, `attempt?` |
| `FlashcardState` | SM-2 schedule per card | `@Attribute(.unique) cardID`, `easeFactor`, `intervalDays`, `repetitions`, `dueDate`, `lastReviewed?`, `isFlagged` |
| `UserFlashcard` | a card the user made/saved | `@Attribute(.unique) id`, `front`, `back`, `categoryRaw`, `sourceQuestionID?` |
| `Bookmark` | a saved question | `@Attribute(.unique) questionID`, `note?` |
| `Checkmark` | a persisted checkbox | `@Attribute(.unique) key`, `done` (study tracker + exam-day checklist) |

Enum-backed fields are stored as their raw `String` (e.g. `provinceRaw`) with a
computed accessor, because SwiftData stores primitives most reliably:

```swift
var province: Province {
    get { Province(rawValue: provinceRaw) ?? .on }
    set { provinceRaw = newValue.rawValue }
}
```

**Additive migration trick:** new properties get a *declaration default*
(`var hasRequestedReview: Bool = false`, `var setID: String?`). SwiftData
lightweight-migrates additive optional/defaulted properties automatically, so
shipping a new field never wipes a user's data.

---

## 6. Storage & persistence (SwiftData, macro-free)

### 6.1 Schema & container (`App/AppEnvironment.swift`)

```swift
enum AppEnvironment {
    static var schema: Schema {
        Schema([
            UserSettings.self, QuizAttempt.self, QuestionResult.self,
            FlashcardState.self, UserFlashcard.self, Bookmark.self, Checkmark.self,
        ])
    }
    static func makeModelContainer(inMemory: Bool = false) -> ModelContainer {
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        return try! ModelContainer(for: schema, configurations: [configuration])
    }
}
```

`inMemory: true` is used by previews and the screenshot harness.

### 6.2 The macro-free fetch helper — a hard-won best practice

Xcode 16's SwiftData `@Query`/`#Predicate` macros crash the **debugger** at launch
(`@__swiftmacro_… the replacement path doesn't exist` → SIGKILL) on this project's
toolchain. The fix that unblocked the whole app: **never use `@Query` or
`#Predicate`.** Instead, a tiny extension does plain fetches:

```swift
// Services/Persistence.swift
extension ModelContext {
    func fetchAll<T: PersistentModel>(_ type: T.Type = T.self,
                                      sortBy: [SortDescriptor<T>] = []) -> [T] {
        var descriptor = FetchDescriptor<T>()
        if !sortBy.isEmpty { descriptor.sortBy = sortBy }
        return (try? fetch(descriptor)) ?? []
    }
}
```

Every view follows the **load-on-appear + reload-after-mutation** pattern:

```swift
@Environment(\.modelContext) private var modelContext
@State private var attempts: [QuizAttempt] = []

private func reload() {
    attempts = modelContext.fetchAll(QuizAttempt.self,
                                     sortBy: [SortDescriptor(\.startedAt, order: .reverse)])
}
// .onAppear(perform: reload) and call reload() in a cover's onDismiss
```

Filtering happens in Swift after the fetch (e.g. `allResults.filter { !$0.wasCorrect }`),
which is plenty fast at this data scale and completely sidesteps the macro bug.

---

## 7. App entry & composition root

`App/DiscoverCanadaPrepApp.swift` builds services once and chooses between the real
app and the (DEBUG) screenshot harness:

```swift
@main
struct DiscoverCanadaPrepApp: App {
    @State private var contentStore = ContentStore()
    @State private var subscriptions = SubscriptionManager()
    @State private var currentFacts = CurrentFactsService()
    private let modelContainer = AppEnvironment.makeModelContainer()
    #if DEBUG
    private let screenshotContainer = AppEnvironment.makeModelContainer(inMemory: true)
    #endif

    var body: some Scene {
        WindowGroup {
            content
                .environment(contentStore)
                .environment(currentFacts)
                .tint(DCColor.brandRed)
                .task { currentFacts.apply(to: contentStore) }   // ← apply dated facts at launch
        }
        .modelContainer(activeContainer)
    }
    // `content` returns RootView().environment(subscriptions) normally,
    // or ScreenshotHost().environment(SubscriptionManager(previewSubscribed: true)) under the harness.
}
```

`App/RootView.swift` gates onboarding vs the tab bar by reading the single
`UserSettings` row (macro-free):

```swift
struct RootView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var settings: UserSettings?
    var body: some View {
        Group {
            if let settings, settings.hasCompletedOnboarding {
                MainTabView(settings: settings)
            } else {
                OnboardingView(onComplete: reload)
            }
        }
        .onAppear(perform: reload)
    }
    private func reload() { settings = modelContext.fetchAll(UserSettings.self).first }
}
```

`MainTabView` has **5 tabs** (Home · Practice · Mock Exam · Cards · Study). Settings
is intentionally **not** a tab (iPhone collapses a 6th tab into a "More" menu);
it's a gear button in the Home toolbar that presents `SettingsView` as a sheet.

---

## 8. The content pipeline (how questions are generated)

The bank is **authored by hand, validated by script** — never blind-generated,
because a wrong "correct" answer is a 1-star/refund risk.

### 8.1 `tools/build_questions.py`

This deterministic generator produces `Resources/questions.json`. It is composed of
named data tables + builder functions:

- **`CAPITALS`** → 13 provinces/territories. Generates *forward* ("What is the
  capital of Ontario?") and *reverse* ("Which province has Toronto as its
  capital?") questions (26 total), with plausible distractors drawn from the other
  capitals.
- **`DATES`** → key years (Confederation 1867, Charter 1982, War of 1812…).
- **`BOOKLET`** → the canonical ~95 study questions converted from the official
  "Citizenship Study Questions & Answers" short-answer set into 4-option MC, each
  with a context note.
- **`PROVINCE_FACTS`** → 26 **province-tagged** stable questions (industries +
  region per province) so each user gets extra, locally relevant practice.
- **`CURATED_EXTRA`** + the hand-authored seed already in `questions.json`.
- **`CAP_CONTEXT` / `CURATED_CONTEXT`** → context notes keyed by id, used to enrich
  any item missing a note.

The `mk(...)` factory builds one question dict with the canonical shape, and
`build_generated()` concatenates the tables:

```python
def mk(qid, prompt, correct, distractors, category, page, tags, difficulty="medium",
       context=None, explanation=None, time_sensitive=False, province=None):
    q = {
        "id": qid, "category": category, "type": "multipleChoice",
        "prompt": prompt, "options": [correct] + distractors, "correctIndex": 0,
        "explanation": explanation or f"The correct answer is {correct}.",
        "source": {"chapter": CHAPTER_NAMES.get(category, category), "pdfPage": page},
        "difficulty": difficulty, "isTimeSensitive": time_sensitive, "tags": tags,
    }
    if context: q["context"] = context
    if province: q["provinceTag"] = province
    return q
```

Note `correctIndex` is always `0` at generation time (correct answer first); the
**app shuffles options at display time** (see `PreparedQuestion`, §11.1), so answer
position is never memorizable.

**Idempotency:** `main()` reads the existing `questions.json`, keeps only the truly
hand-authored items (ids that don't start with the regenerated prefixes
`gen-`, `bk-`, `prov-`), then re-appends freshly generated items. So you can edit
the Python tables and re-run safely — generated content always reflects the script,
while hand-authored items in the JSON are preserved.

**Validation gate** (`validate()`), which exits non-zero on any failure:
- duplicate id, wrong option count (4 for MC, 2 for true/false),
- `correctIndex` out of range, duplicate option text, empty explanation,
- prints per-category balance and the count still missing a context note.

The standing product rule — *every question has a "Good to know / Keep in mind /
Don't confuse" note* — is enforced here (the run reports `0 still without context`).

Run it: `python3 tools/build_questions.py` →
`OK — 185 questions (29 curated + 156 generated), 9 time-sensitive. version=N`.

### 8.2 `questions.json` shape

```json
{
  "version": 10,
  "questions": [
    {
      "id": "rights-fundamental-freedoms-001",
      "category": "rightsResponsibilities",
      "type": "multipleChoice",
      "prompt": "Which of the following is one of the four fundamental freedoms…?",
      "options": ["Freedom of conscience and religion", "Freedom to own property", …],
      "correctIndex": 0,
      "explanation": "The four fundamental freedoms are: …",
      "source": { "chapter": "Rights & Responsibilities", "section": "Fundamental freedoms",
                  "inAppSectionID": "rights-freedoms", "pdfPage": 8 },
      "difficulty": "easy",
      "tags": ["charter", "freedoms"],
      "context": "The four fundamental freedoms: (1) conscience & religion; …"
    }
  ],
  "flashcards": [ … FlashcardSeed … ],
  "decks": [ { "id": "deck-last-10-minutes", "kind": "curated", "cardIDs": [...] } ]
}
```

`study.json` (9 chapters → sections) and `study_aids.json` (mnemonics, confusions,
cram lists, checklists, match sets) are authored directly as JSON and validated by
decode at load time.

---

## 9. The offline "current facts" engine

The hardest product constraint: **the user may have no internet**, yet
time-sensitive answers (monarch, PM, Governor General, premier, mayor, party in
power) must be correct. The solution is **effective-dated facts bundled in the app**
plus a build-time refresh — no runtime network.

### 9.1 `current_facts.json`

Each entry is a full `Question` plus the date it took effect:

```json
{
  "updatedAt": "2026-06-21",
  "facts": [
    {
      "effectiveDate": "2022-09-08",
      "question": {
        "id": "current-monarch-001",
        "isTimeSensitive": true,
        "prompt": "Who is Canada's Head of State?",
        "options": ["King Charles III", "The Prime Minister", …],
        "correctIndex": 0, "explanation": "…", "context": "…"
      }
    }
  ]
}
```

You can pre-load a **known future change** by adding another entry for the same
`question.id` with a future `effectiveDate`. The app flips to it on that date,
offline, with no update.

### 9.2 `CurrentFactsService` — the date-selection algorithm

At launch (`.task { currentFacts.apply(to: contentStore) }`), the service groups
facts by question id and, for each, picks the latest entry whose `effectiveDate` is
`<= today`:

```swift
let grouped = Dictionary(grouping: file.facts, by: { $0.question.id })
var chosen: [Question] = []
for (_, entries) in grouped {
    let applicable = entries.filter { $0.effectiveDate <= now }
    let pick = applicable.max(by: { $0.effectiveDate < $1.effectiveDate })
            ?? entries.min(by: { $0.effectiveDate < $1.effectiveDate })   // fallback: earliest
    if let pick { chosen.append(pick.question) }
}
store.applyOverrides(chosen)
```

Dates are parsed with a fixed `en_US_POSIX` / UTC `yyyy-MM-dd` formatter so parsing
is locale-independent. The service exposes `asOf`, `appliedCount`, and `status` for
the Settings "Up-to-date answers" section.

### 9.3 Applying overrides (`ContentStore.applyOverrides`)

Overrides are merged into the in-memory bank by id (insert or replace), preserving
order. Because question-origin flashcards read live from `question(id:)`, they pick
up the new value automatically:

```swift
func applyOverrides(_ overrides: [Question]) {
    var map = questionsByID, order = questions.map(\.id)
    for q in overrides {
        if map[q.id] == nil { order.append(q.id) }
        map[q.id] = q
    }
    questionsByID = map
    questions = order.compactMap { map[$0] }
}
```

### 9.4 `tools/update_current_facts.py`

Runs on the **build machine / CI**, never on device. It validates the file (4
options, correctIndex in range, no dupes, non-empty explanation, `isTimeSensitive`,
and a `REQUIRED_IDS` set is present), stamps `updatedAt`, and warns about facts that
have been in effect 4+ years (likely to have changed):

```
python3 tools/update_current_facts.py            # validate + stamp today
python3 tools/update_current_facts.py --date 2026-07-01
python3 tools/update_current_facts.py --check    # CI gate (non-zero on error)
```

The intended automation is a scheduled CI job that opens a PR refreshing values, so
new facts ride along with the normal App Store update while the runtime stays 100%
offline.

---

## 10. ContentStore — the in-memory bank

`Services/ContentStore.swift` is an `@Observable` that loads the JSON once, builds
id→object dictionaries for O(1) lookups, and exposes filters. It is the single
source of truth for static content.

```swift
@Observable
final class ContentStore {
    private(set) var questions: [Question] = []
    private(set) var flashcards: [FlashcardSeed] = []
    private(set) var decks: [Deck] = []
    private(set) var studyChapters: [StudyChapter] = []
    private(set) var aids: StudyAids?
    private(set) var version = 0

    init(autoload: Bool = true) { if autoload { load(); loadStudy(); loadAids() } }
    init(bank: ContentBank) { apply(bank) }   // previews/tests

    func questions(forProvince p: Province) -> [Question] {
        questions.filter { $0.provinceTag == nil || $0.provinceTag == p }
    }
    func currentFacts(forProvince p: Province) -> [Question] {
        questions.filter { $0.isTimeSensitive && ($0.provinceTag == nil || $0.provinceTag == p) }
    }
    func question(id: String) -> Question? { questionsByID[id] }
    // + studyChapter(forCategory:)/(titled:), questions(in:), count(in:), loadAids, applyOverrides
}
```

The **province filter** is the mechanism behind personalization: nationwide
questions (`provinceTag == nil`) plus the user's province's items. An Ontario user
never sees Alberta-only province facts.

---

## 11. Services

### 11.1 QuizEngine (`Services/QuizEngine.swift`)

`QuizConfig` describes a session (mode, questions, timing, threshold, and an
optional `setID` for practice-set tracking). `PreparedQuestion` shuffles options for
display and remaps the correct index so the model can record the user's pick against
the *original* option:

```swift
init(_ q: Question, shuffle: Bool, using generator: inout some RandomNumberGenerator) {
    if shuffle && q.type == .multipleChoice {
        let order = Array(q.options.indices).shuffled(using: &generator)
        self.originalIndexForDisplay = order
        self.displayOptions = order.map { q.options[$0] }
        self.correctDisplayIndex = order.firstIndex(of: q.correctIndex) ?? 0
    } else { … natural order … }
}
```

Builders: `mixed`, `category`, `mock` (topic-balanced round-robin across
categories), `review` (by ids), `drill` (weighted to weak categories), and
`practiceSets` — which chunks the province-filtered bank into ordered, topic-grouped
"parts" the user works through:

```swift
static func practiceSets(from content: ContentStore, province: Province,
                         size: Int = 10) -> [PracticeSet] {
    var sets: [PracticeSet] = []; var order = 0
    let all = content.questions(forProvince: province)
    for cat in categoryOrder {
        let qs = all.filter { $0.category == cat }.sorted { $0.id < $1.id }
        let chunks = stride(from: 0, to: qs.count, by: size).map { Array(qs[$0 ..< min($0+size, qs.count)]) }
        for (k, chunk) in chunks.enumerated() {
            sets.append(PracticeSet(id: "set-\(cat.rawValue)-\(k)",
                title: chunks.count == 1 ? cat.shortName : "\(cat.shortName) · Part \(k+1)",
                subtitle: "\(chunk.count) questions", category: cat, order: order, questions: chunk))
            order += 1
        }
    }
    return sets
}
```

All builders take `inout some RandomNumberGenerator`, so tests can pass a seeded
generator for deterministic output.

### 11.2 QuizPlayerViewModel (`Features/QuizPlayer/`)

`@Observable` session driver: holds `prepared`, `selections`, `submitted`,
per-question timing; computes `score` and `passThreshold` (defaults to 75%). On
finish it persists a `QuizAttempt` + one `QuestionResult` per question, recording
the user's pick mapped back to the original option index:

```swift
func finish(context: ModelContext) -> QuizAttempt {
    let attempt = QuizAttempt(mode: config.mode.rawValue, category: config.category, startedAt: startedAt)
    attempt.setID = config.setID
    attempt.total = prepared.count
    attempt.score = score
    attempt.passed = score >= passThreshold
    context.insert(attempt)
    for (i, p) in prepared.enumerated() {
        let originalSelected = selections[i].map { p.originalIndexForDisplay[$0] }
        let r = QuestionResult(questionID: p.id, category: p.question.category,
                               selectedIndex: originalSelected, correctIndex: p.question.correctIndex,
                               timeSpentSeconds: perQuestionSeconds[i])
        r.attempt = attempt
        context.insert(r)
    }
    try? context.save()
    return attempt
}
```

### 11.3 ExamTimerController (`Services/ExamTimerController.swift`)

A **date-based** countdown: it stores an absolute `endDate` and computes
`remaining = ceil(endDate.timeIntervalSinceNow)`. Because it derives from a fixed
end time rather than counting ticks, it stays accurate across redraws and
backgrounding — the player calls `refresh()` on `scenePhase` becoming active, and
auto-submits when `isExpired`.

### 11.4 SRSScheduler (`Services/SRSScheduler.swift`)

A compact SM-2 variant over `FlashcardState`. Grades map to SM-2 quality
(`again=1, hard=3, good=4, easy=5`). Quality `< 3` resets the card to "today";
otherwise intervals step `1 → 6 → round(interval × easeFactor)`, and the ease factor
adjusts with a **floor of 1.3**:

```swift
if q < 3 { s.repetitions = 0; s.intervalDays = 0 }
else {
    switch s.repetitions {
    case 0: s.intervalDays = 1
    case 1: s.intervalDays = 6
    default: s.intervalDays = Int((Double(s.intervalDays) * s.easeFactor).rounded())
    }
    s.repetitions += 1
}
let delta = 0.1 - Double(5 - q) * (0.08 + Double(5 - q) * 0.02)
s.easeFactor = max(1.3, s.easeFactor + delta)
s.dueDate = Calendar.current.date(byAdding: .day, value: max(0, s.intervalDays),
                                  to: Calendar.current.startOfDay(for: now)) ?? now
```

### 11.5 Flashcards (`Services/Flashcards.swift`)

`FlashcardLibrary` resolves a card id (preference user → seed → question), builds
the global searchable list, and materializes decks (curated by id, smart by filter
token). `FlashcardActions` are the mutations: `state(for:)` fetch-or-create,
`saveQuestion` (idempotent — uses the question id as the card id so a question is
never double-saved), `toggleFlag`, `grade`, `markReviewed`.

### 11.6 ProgressService (`Services/ProgressService.swift`)

Pure analytics over fetched records (no storage of its own). Highlights:
- `accuracy`, `masteryByCategory`, `weakestCategories(limit:)`.
- `streak` — consecutive days (ending today or yesterday) with ≥1 attempt.
- `xp = correctAnswers × 10`; `level = 1 + xp/200`.
- `readiness` blends recent accuracy with bank coverage:
  ```swift
  return min(1, 0.65 * recentAccuracy + 0.35 * coverage)   // coverage = distinctCorrect / totalQuestions
  ```
- `setResult(setID:total:attempts:)` → best score for a part; `mastered` at ≥ 90%.
- `achievements(...)` → the badge row (first steps, 50 answered, 3/7-day streak,
  passed a mock, all topics strong).

### 11.7 SubscriptionManager (`Services/SubscriptionManager.swift`)

StoreKit 2. Product ids are an enum; `isSubscribed` is computed from verified
`Transaction.currentEntitlements` and kept live by a `Transaction.updates` listener:

```swift
func updateEntitlements() async {
    var active = false
    for await result in Transaction.currentEntitlements {
        guard case .verified(let t) = result else { continue }
        if t.productType == .autoRenewable,
           (t.expirationDate ?? .distantFuture) > Date(), t.revocationDate == nil { active = true }
    }
    isSubscribed = active
}
```

`purchase` finishes the verified transaction then refreshes entitlements; `restore`
calls `AppStore.sync()`. A `#if DEBUG init(previewSubscribed:)` skips StoreKit
entirely for previews and the screenshot harness. `Product` extensions add
`hasFreeTrial`, `trialDescription`, and `periodLabel` for the paywall.

### 11.8 ReminderService (`Services/ReminderService.swift`)

Local notifications only. `enable(hour:)` requests authorization then schedules a
repeating `UNCalendarNotificationTrigger` at the chosen hour; `cancel()` removes it.
No network, no server.

---

## 12. The design system

`DesignSystem/Theme.swift` centralizes every visual token so a restyle is a
token edit. The brand red is an **adaptive `UIColor`** (brighter in dark mode for
contrast):

```swift
static let brandRed = Color(uiColor: UIColor { trait in
    trait.userInterfaceStyle == .dark
        ? UIColor(red: 0.95, green: 0.30, blue: 0.27, alpha: 1)
        : UIColor(red: 0.835, green: 0.169, blue: 0.118, alpha: 1)   // #D52B1E
})
```

Also: semantic colors (`correct`, `incorrect`, `warning`, surface/label tokens),
rounded `Font` styles (`dcTitle`, `dcHeadline`, `dcPrompt`, `dcScoreBig`…), a
`DCSpacing` scale, the `dcCard()` modifier (elevated surface + hairline border +
soft shadow), and `dcColorScheme(_:)` mapping the stored theme preference to a
`ColorScheme?`.

Reusable components:
- `Components.swift` — `PrimaryButton`, `GhostButton`, `ProgressRing`,
  `CategoryChip`, `StatTile`, `EmptyStateView`, `MapleLeafBadge`, `DCSectionHeader`.
- `Components/QuestionComponents.swift` — `QuizProgressBar`, `TimerBadge`,
  `AnswerOptionRow` (state-driven colors for unselected/selected/correct/incorrect),
  `QuestionCard`, and the **adaptive `ContextNote`**, which changes its label/icon/
  color based on the note text:
  ```swift
  if t.contains("don't confuse") … { return ("Don't confuse", "exclamationmark.triangle.fill", .incorrect) }
  if t.contains("keep in mind") …  { return ("Keep in mind", "pin.fill", .brandRed) }
  return ("Good to know", "lightbulb.fill", .warning)
  ```
- `Components/SourceLinksView.swift` — the "review the source" row that opens the
  in-app Study chapter (`StudyTopicSheet`) and/or the bundled PDF at `source.pdfPage`
  (`DiscoverCanadaPDFView`), managing its own sheets so it works from any screen.
- `Components/ConfettiView.swift` — the one-shot pass celebration.

---

## 13. Feature screens

Each feature is a folder under `Features/`. Notable ones:

- **Onboarding** — welcome → province picker → optional test date → optional
  reminders; writes `UserSettings` and calls `onComplete` to flip `RootView`.
- **Home** (`Features/Home/HomeView.swift`) — the dashboard: readiness ring,
  streak + XP/level (`StatTile`), test countdown, due-cards shortcut, quick actions
  (Daily, Mock, Practice-by-parts, Matching), weak-area **drill** (gated),
  achievements grid, recent attempts; Settings gear in the toolbar.
- **Practice** — mixed practice (free), review mistakes + by-topic (gated), and a
  "Study path" section linking to Practice-by-parts and the Matching game.
- **PracticeSets** (`Features/PracticeSets/PracticeSetsView.swift`) — the study
  path: per-part progress (Not started / best X/Y / Mastered), an overall
  "N of M parts mastered" bar; first part free, rest gated.
- **QuizPlayer / Results** — the shared player (immediate feedback with explanation
  + `ContextNote` + `SourceLinksView` + "save as flashcard"); Results shows the
  scorecard, confetti + haptics on a pass, a **Share** button, per-question review,
  "add all mistakes to flashcards", and a one-time **rating prompt** after the first
  passed mock:
  ```swift
  private func maybeRequestReview() {
      guard attempt.mode == "mock", attempt.passed else { return }
      let settings = modelContext.fetchAll(UserSettings.self).first
      guard let settings, !settings.hasRequestedReview else { return }
      settings.hasRequestedReview = true; try? modelContext.save()
      Task { @MainActor in try? await Task.sleep(for: .seconds(1.5)); requestReview() }
  }
  ```
- **Flashcards** — decks grid (curated + smart) + My Cards + global search; the
  review view reveals the answer via a button (no tap-to-flip, by design), with
  Next/Back navigation and flag.
- **Study + PDF** — chapter list → chapter summary (skimmable bullets, "Did you
  know?", "Practice this chapter", "Open in guide") + the **Quick prep** toolkit
  (`Features/StudyAids/`): Memory Hooks, Don't Confuse These, Current Facts
  (personalized), 1-Hour Cram, Last 10 Minutes, an interactive Study Tracker, and an
  Exam-Day Checklist (the last two persist via `Checkmark`).
- **Matching** (`Features/Matching/MatchingViews.swift`) — the tap-a-term-then-its-
  match game with move/elapsed tracking, success/error haptics
  (`.sensoryFeedback`), and a result overlay.
- **Settings** — province/exam/test-date/theme/reminders, subscription status +
  restore + manage, current-facts "as of", and the About/disclaimer + version.
- **Paywall** — tiers from StoreKit with trial copy, Terms + Privacy links, restore.

---

## 14. Monetization & gating

The gate is simply `subscriptions.isSubscribed` read from the environment; there is
no separate entitlement object to get out of sync. A typical gated action:

```swift
private func gated(_ action: () -> Void) {
    if sub.isSubscribed { action() } else { showPaywall = true }
}
```

**Free vs paid:**

| Free (no purchase) | Subscriber-only |
|---|---|
| Onboarding, Home, Settings, restore | All categories + mixed beyond the sample |
| Mixed practice | Review-your-mistakes |
| **First** practice part | All other parts |
| Matching game | All mock exams |
| Quick-prep tools (mnemonics, current facts, checklists…) | Full flashcard decks + SRS |
| One Study chapter | Full Study + PDF deep-links |
|  | Weak-area drills |

**Products** (`Configuration/Products.storekit`, for local testing) define
`com.hackerbank.DiscoverCanadaPrep.weekly|monthly|annual` with a 1-day intro offer
on monthly/annual. The shared scheme references this file so purchases work in the
simulator. For release you recreate these as real auto-renewable products with the
**same ids** in App Store Connect (see `PUBLISHING.md`).

---

## 15. Accessibility & theming

- **Dynamic Type** everywhere via semantic `Font` styles; multi-line text uses
  `.fixedSize(horizontal: false, vertical: true)` to avoid truncation at XXL.
- **VoiceOver**: `AnswerOptionRow` exposes "correct answer"/"your answer, incorrect"
  as `accessibilityValue`; `ContextNote`, `QuestionCard`, `TimerBadge`,
  `QuizProgressBar`, the matching tiles, and the checklist rows all carry labels/
  values; question prompts get `.isHeader`.
- **Light/dark**: adaptive tokens + `preferredColorScheme(dcColorScheme(...))`
  honoring the stored preference.
- **Icon**: light, dark, and tinted variants (see §16).

---

## 16. The app icon generator

`tools/make_icon.py` (Pillow) renders the icon programmatically — a white maple
leaf with a **checkmark cut out of it** on a Canada-red gradient ("a pass"). The
leaf is the *real flag geometry*: the official maple-leaf SVG path was parsed into
37 normalized polygon vertices (`FULL_LEAF`, `LEAF_ASPECT = 0.923`). The render
pipeline:
1. Build a vertical red gradient; add a soft radial highlight.
2. Draw a blurred drop-shadow of the leaf polygon, then the leaf.
3. Cut the checkmark by `paste`-ing the clean gradient back through a rounded
   checkmark mask, so the bright background shows through the white leaf.
4. Supersample at 4× then downscale with LANCZOS for crisp edges.

It outputs three 1024px files into `Assets.xcassets/AppIcon.appiconset/`:
`AppIcon-1024.png` (light: white leaf / red), `…-dark.png` (red leaf / near-black),
`…-tinted.png` (grey leaf / black). `Contents.json` maps each to the universal /
dark / tinted slots. Regenerate: `python3 tools/make_icon.py`.

The same parsed leaf path + the `make_screenshots.py` framing share the brand red.

---

## 17. Screenshot harness & marketing automation

To generate real App Store screenshots without manual tapping, the app has a
**DEBUG-only harness** (`PreviewSupport/ScreenshotSupport.swift`). When launched
with the env var `SCREENSHOT_ROUTE`, the App entry swaps `RootView` for
`ScreenshotHost`, backed by an **in-memory** container and a forced-subscribed
`SubscriptionManager(previewSubscribed: true)`. The host seeds realistic demo data
(streak, XP, a passed mock, a mastered set, due cards) and routes straight to one
screen:

```swift
switch ScreenshotHarness.route {
case "home":      HomeView(settings: settings)
case "mock":      QuizPlayerView(config: mockConfig)
case "explained": QuizPlayerView(config: explainedConfig, debugShowFeedback: true)  // pre-submitted Q
case "parts":     NavigationStack { PracticeSetsView(settings: settings) }
case "match":     NavigationStack { MatchingGameView(set: firstSet) }
…
}
```

`marketing/capture.sh` boots the iPhone 16 Pro Max simulator and, for each of 8
routes, launches with `SIMCTL_CHILD_SCREENSHOT_ROUTE=<route>` and grabs
`xcrun simctl io … screenshot`. Then `marketing/make_screenshots.py` (Pillow)
composites each raw 1320×2868 capture into a captioned, on-brand App Store frame
(`out-01.png … out-08.png`). An alternative browser-based framer
(`frames.html` + `export-frames.js`, Puppeteer) is included too.

The harness is wrapped in `#if DEBUG`, so it is **never** in the shipped app.

Other marketing assets in `marketing/`: `support.html` + `privacy.html` (hostable,
branded, with the real support email), `SCREENSHOTS.md`, `REVIEW_NOTES.md`,
`APP_PREVIEW_SCRIPT.md`, and `README.md` (the ASO/pricing/launch playbook).

---

## 18. Privacy & compliance

- `PrivacyInfo.xcprivacy` declares `NSPrivacyTracking = false`, no collected data
  types, and the one required-reason API (`UserDefaults`, reason `CA92.1`).
- No networking code ships in the app at all; all data is on-device (SwiftData).
- The Settings About section and the hosted pages state clearly that MaplePass is an
  **independent study aid, not affiliated with IRCC / the Government of Canada** —
  important to avoid impersonation rejections for a government-adjacent topic.

---

## 19. Testing

Two layers:
1. **Content validation** at generation time — `build_questions.py` and
   `update_current_facts.py` both fail the build on malformed content.
2. **Swift unit tests** in `DiscoverCanadaPrepTests/` (kept in a separate folder so
   they don't compile into the app until you add a target):
   - `ProgressServiceTests` — XP/levels, accuracy, streaks, set mastery, readiness,
     weak-area ranking.
   - `SRSSchedulerTests` — interval progression, "again" reset, ease floor, due dates.
   - `QuizEngineTests` — shuffling preserves the correct answer, practice-set
     chunking invariants, mock count/no-dupes.
   - `ContentIntegrityTests` — loads the bundled `questions.json` and asserts unique
     ids, valid options/answers, non-empty explanations, **a context note on every
     question**, and that study aids + match sets load.

Enable them in ~30 seconds: **File ▸ New ▸ Target ▸ Unit Testing Bundle**
(`DiscoverCanadaPrepTests`, host = `DiscoverCanadaPrep`), delete the sample file,
drag in the four files, ⌘U. (Details in `DiscoverCanadaPrepTests/README.md`.)

---

## 20. Tooling reference

| Tool | What it does | Run |
|---|---|---|
| `tools/build_questions.py` | Generate + validate `questions.json` | `python3 tools/build_questions.py` |
| `tools/update_current_facts.py` | Validate + date-stamp `current_facts.json` | `python3 tools/update_current_facts.py [--check] [--date YYYY-MM-DD]` |
| `tools/make_icon.py` | Render the app icon (3 variants) | `python3 tools/make_icon.py` |
| `marketing/capture.sh` | Capture all 8 App Store screenshots | `bash marketing/capture.sh` |
| `marketing/make_screenshots.py` | Composite captioned frames | `python3 marketing/make_screenshots.py` |
| `Makefile` (repo root) | Export the study-guide markdown → PDF/EPUB | `make pdf` / `make epub` (pandoc) |

Dependencies: Python 3 + **Pillow** (icons/screenshots), **pandoc**/**poppler** (study-guide export), Xcode 16 + iOS 18.2 simulators.

Build & run the app:
```
xcodebuild -scheme DiscoverCanadaPrep \
  -destination 'platform=iOS Simulator,name=iPhone 16' -configuration Debug build
```
…or just open the project and Run (StoreKit testing is pre-wired in the scheme).

---

## 21. Identifiers & build settings reference

| Thing | Value |
|---|---|
| Bundle identifier | `com.hackerbank.DiscoverCanadaPrep` |
| Subscription product ids | `…DiscoverCanadaPrep.weekly` / `.monthly` / `.annual` |
| Subscription group (suggested) | "MaplePass Pro" |
| Display name (home screen) | `MaplePass` |
| App Store name (suggested) | `MaplePass: Citizenship Test` |
| Team | `PY5CLUSTQ7` |
| Marketing version / build | `1.0` / `1` |
| Deployment target | iOS 18.2 |
| Notification id | `daily-study-reminder` |
| Free deck id | `deck-last-10-minutes` |
| Reminder/route env | `SCREENSHOT_ROUTE` (DEBUG harness) |

> Note: the bundle id keeps the original `DiscoverCanadaPrep` slug even though the
> brand is MaplePass — it's invisible to users and the product ids are built on that
> prefix, so changing it would only create busywork.

---

## 22. Best practices used in this project

- **No `@Query`/`#Predicate`.** Plain `fetchAll` + reload-on-appear sidesteps the
  Xcode 16 debugger macro crash and keeps fetch behavior explicit.
- **String-id decoupling.** User state references content by id, never by relation —
  the bank can change every release with no migration.
- **Static content stays out of SwiftData.** Immutable JSON is loaded into memory
  once; the store holds only user state (tiny, fast, private).
- **Generate + validate content; never hand-edit blind.** A wrong answer is a
  business risk, so generation is deterministic and gated by validators.
- **Offline-first.** Even "live" facts are date-driven bundled data; the app never
  needs the network.
- **Design tokens over hardcoded styles.** One file restyles the app.
- **Adaptive, accessible UI.** Dynamic Type, VoiceOver labels, light/dark, tinted icon.
- **DEBUG-only harnesses.** Previews and the screenshot generator are compiled out of
  release via `#if DEBUG`.
- **Seeded randomness in the engine.** `inout some RandomNumberGenerator` makes quiz
  building unit-testable.
- **Additive, default-valued model fields.** Safe SwiftData lightweight migration.
- **Privacy by construction.** No SDKs, no network, a truthful privacy manifest.

---

## 23. How to extend the app

- **Add questions** → edit the tables in `tools/build_questions.py` (or add
  hand-authored items directly to `questions.json` with a non-`gen-`/`bk-`/`prov-`
  id), run the generator, rebuild. Every question must have a `context` note (the
  validator enforces it).
- **Schedule a future fact change** → add another entry for the same `question.id`
  in `current_facts.json` with a future `effectiveDate`; run
  `update_current_facts.py`. It flips on that date, offline.
- **Add a study chapter / section** → edit `study.json`; link questions to it via
  `source.inAppSectionID` and `source.chapter`.
- **Add a curated deck** → add a `Deck` (kind `curated`, `cardIDs`) to the `decks`
  array; smart decks just need a recognized `filter` token.
- **Add a matching deck** → add a `MatchSet` to `study_aids.json` `matchSets`.
- **Add a screen** → drop a SwiftUI file under `Features/` (auto-included), read the
  services you need via `@Environment`, load data with `fetchAll`, and route to it
  from a tab or a `NavigationLink`.
- **Restyle** → edit `DesignSystem/Theme.swift` (and re-run `make_icon.py` if the
  brand color changes).
- **Localize (e.g. French)** → the architecture is ready: ship `questions.fr.json`
  keyed by the same ids, pick by locale in `ContentStore`, and move UI strings into
  a String Catalog. (Not built yet — intentionally deferred.)
```
