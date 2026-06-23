//
//  ScreenshotSupport.swift
//  DiscoverCanadaPrep
//
//  DEBUG-only harness for generating App Store screenshots. When the app is
//  launched with the env var SCREENSHOT_ROUTE set (e.g. via
//  SIMCTL_CHILD_SCREENSHOT_ROUTE=home), it boots straight to one seeded screen
//  with everything unlocked, so each screen can be captured with simctl.
//

#if DEBUG
import SwiftUI
import SwiftData

enum ScreenshotHarness {
    static var route: String? { ProcessInfo.processInfo.environment["SCREENSHOT_ROUTE"] }
    static var isActive: Bool { route != nil }
}

enum ScreenshotSeeder {
    static func seed(content: ContentStore, context: ModelContext) {
        guard context.fetchAll(UserSettings.self).isEmpty else { return }
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())

        let settings = UserSettings(province: .on,
                                    testDate: cal.date(byAdding: .day, value: 12, to: today),
                                    hasCompletedOnboarding: true,
                                    dailyGoal: 10)
        context.insert(settings)

        // Streak: an attempt today, yesterday, two days ago.
        for d in [0, 1, 2] {
            let a = QuizAttempt(mode: "practice",
                                startedAt: cal.date(byAdding: .day, value: -d, to: today)!.addingTimeInterval(3600))
            a.total = 10; a.score = 9; a.passed = true
            a.durationSeconds = 280; a.finishedAt = a.startedAt.addingTimeInterval(280)
            context.insert(a)
        }

        // A passed mock (drives the "passed a mock" achievement + recent activity).
        let mock = QuizAttempt(mode: "mock", startedAt: today.addingTimeInterval(7200))
        mock.total = 20; mock.score = 18; mock.passed = true
        mock.durationSeconds = 1180; mock.finishedAt = mock.startedAt.addingTimeInterval(1180)
        context.insert(mock)

        // One mastered set + one in-progress set.
        let s1 = QuizAttempt(mode: "practice", startedAt: today.addingTimeInterval(1000))
        s1.setID = "set-rightsResponsibilities-0"; s1.total = 10; s1.score = 10; s1.passed = true
        context.insert(s1)
        let s2 = QuizAttempt(mode: "practice", startedAt: today.addingTimeInterval(2000))
        s2.setID = "set-history-0"; s2.total = 10; s2.score = 7; s2.passed = false
        context.insert(s2)

        // Many distinct correct answers → healthy readiness + XP; a weak spot in Government.
        let qs = content.questions(forProvince: .on)
        for (i, q) in qs.prefix(130).enumerated() {
            let wrong = (q.category == .government && i % 2 == 0)
            let selected = wrong ? (q.correctIndex == 0 ? 1 : 0) : q.correctIndex
            let r = QuestionResult(questionID: q.id, category: q.category,
                                   selectedIndex: selected, correctIndex: q.correctIndex)
            if i % 13 == 0 { r.attempt = mock }
            context.insert(r)
        }

        // A few due flashcards + a couple of saved cards.
        for (n, q) in qs.prefix(6).enumerated() {
            context.insert(FlashcardState(cardID: q.id,
                                          dueDate: today.addingTimeInterval(Double(-n) * 1000 - 100)))
        }
        for q in qs.prefix(3) {
            context.insert(UserFlashcard(front: q.prompt, back: q.correctOption,
                                         category: q.category, sourceQuestionID: q.id))
        }

        try? context.save()
    }
}

struct ScreenshotHost: View {
    @Environment(ContentStore.self) private var content
    @Environment(\.modelContext) private var modelContext
    @State private var settings: UserSettings?
    @State private var ready = false

    var body: some View {
        Group {
            if ready, let settings {
                routed(settings)
            } else {
                Color(.systemBackground)
            }
        }
        .onAppear {
            ScreenshotSeeder.seed(content: content, context: modelContext)
            settings = modelContext.fetchAll(UserSettings.self).first
            ready = true
        }
    }

    @ViewBuilder
    private func routed(_ settings: UserSettings) -> some View {
        switch ScreenshotHarness.route {
        case "home":
            HomeView(settings: settings)
        case "parts":
            NavigationStack { PracticeSetsView(settings: settings) }
        case "cards":
            FlashcardsHomeView()
        case "match":
            if let set = content.aids?.matchSets?.first {
                NavigationStack { MatchingGameView(set: set) }
            }
        case "facts":
            NavigationStack { CurrentFactsView(settings: settings) }
        case "study":
            if let chapter = content.studyChapters.first {
                NavigationStack { StudyChapterView(chapter: chapter, settings: settings) }
            }
        case "mock":
            QuizPlayerView(config: mockConfig)
        case "explained":
            QuizPlayerView(config: explainedConfig, debugShowFeedback: true)
        default:
            HomeView(settings: settings)
        }
    }

    private var mockConfig: QuizConfig {
        var rng = SystemRandomNumberGenerator()
        let qs = QuizEngine.mock(count: 20, from: content, province: .on, using: &rng)
        return QuizConfig(mode: .mock, title: "Mock Exam", questions: qs,
                          showsImmediateFeedback: false, isTimed: true,
                          durationSeconds: 45 * 60, passThreshold: 15)
    }

    private var explainedConfig: QuizConfig {
        // Prefer a question with a "Don't confuse"/context note for a richer shot.
        let pool = content.questions(forProvince: .on)
        let pick = pool.first { ($0.context?.count ?? 0) > 40 } ?? pool.first
        let qs = pick.map { [$0] } ?? []
        return QuizConfig(mode: .practice, title: "Practice", questions: qs,
                          showsImmediateFeedback: true, isTimed: false,
                          durationSeconds: nil, passThreshold: nil)
    }
}
#endif
