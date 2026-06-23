//
//  HomeView.swift
//  DiscoverCanadaPrep
//
//  Dashboard: readiness, countdown, quick actions. (Analytics wired in M7.)
//

import SwiftUI
import SwiftData

private struct DueReviewPayload: Identifiable {
    let id = UUID()
    let items: [FlashcardItem]
}

struct HomeView: View {
    let settings: UserSettings
    @Environment(ContentStore.self) private var content
    @Environment(SubscriptionManager.self) private var sub
    @Environment(\.modelContext) private var modelContext
    @State private var attempts: [QuizAttempt] = []
    @State private var states: [FlashcardState] = []
    @State private var userCards: [UserFlashcard] = []
    @State private var bookmarks: [Bookmark] = []
    @State private var incorrectResults: [QuestionResult] = []
    @State private var allResults: [QuestionResult] = []
    @State private var dueReview: [FlashcardItem]?
    @State private var drillConfig: QuizConfig?
    @State private var showPaywall = false
    @State private var showSettings = false

    private var dueCount: Int { FlashcardLibrary.dueCount(states: states) }

    private func reload() {
        attempts = modelContext.fetchAll(QuizAttempt.self, sortBy: [SortDescriptor(\.startedAt, order: .reverse)])
        states = modelContext.fetchAll(FlashcardState.self)
        userCards = modelContext.fetchAll(UserFlashcard.self)
        bookmarks = modelContext.fetchAll(Bookmark.self)
        allResults = modelContext.fetchAll(QuestionResult.self)
        incorrectResults = allResults.filter { !$0.wasCorrect }
    }

    private var lastAttempts: [QuizAttempt] { Array(attempts.prefix(5)) }
    private var readiness: Double {
        ProgressService.readiness(attempts: attempts, results: allResults, totalQuestions: content.questions.count)
    }
    private var streak: Int { ProgressService.streak(attempts) }
    private var xp: Int { ProgressService.xp(allResults) }
    private var weakest: [Category] { ProgressService.weakestCategories(allResults, limit: 3) }
    private var achievements: [Achievement] {
        ProgressService.achievements(attempts: attempts, results: allResults, streakDays: streak)
    }

    private var daysToTest: Int? {
        guard let date = settings.testDate else { return nil }
        let days = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()), to: date).day
        return days.map { max(0, $0) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: DCSpacing.lg) {
                    readinessCard
                    statsStrip
                    if let days = daysToTest { countdownCard(days) }
                    if dueCount > 0 { dueCardsCard }
                    quickActions
                    prepToolsCard
                    if !allResults.isEmpty { weakAreasCard }
                    achievementsCard
                    recentActivity
                }
                .padding(DCSpacing.md)
            }
            .background(DCColor.surfaceGrouped.ignoresSafeArea())
            .navigationTitle("Home")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Settings")
                }
            }
            .sheet(isPresented: $showSettings) { SettingsView(settings: settings) }
            .onAppear(perform: reload)
            .fullScreenCover(item: Binding(
                get: { dueReview.map { DueReviewPayload(items: $0) } },
                set: { if $0 == nil { dueReview = nil } }
            )) { payload in
                FlashcardReviewView(title: "Due Today", items: payload.items)
            }
            .fullScreenCover(item: $drillConfig, onDismiss: reload) { config in
                QuizPlayerView(config: config)
            }
            .sheet(isPresented: $showPaywall) { PaywallView() }
        }
    }

    private var prepToolsCard: some View {
        VStack(alignment: .leading, spacing: DCSpacing.sm) {
            Text("Quick prep").font(.dcHeadline)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: DCSpacing.sm) {
                prepTile("Memory hooks", "brain.head.profile") { MnemonicsView() }
                prepTile("Current facts", "person.text.rectangle") { CurrentFactsView(settings: settings) }
                prepTile("Last 10 minutes", "timer") {
                    CramListView(title: "Last 10 Minutes", subtitle: "One final glance before you go in",
                                 systemImage: "timer", items: content.aids?.last10Minutes ?? [])
                }
                prepTile("Exam-day", "calendar.badge.checkmark") {
                    ChecklistView(title: "Exam-Day Checklist", keyPrefix: "examday",
                                  items: content.aids?.examDayChecklist ?? [],
                                  tips: content.aids?.finalTips ?? [])
                }
            }
            Text("More tools live in the Study tab").font(.dcCaption)
                .foregroundStyle(DCColor.onSurfaceSecondary)
        }
        .dcCard()
    }

    private func prepTile<Destination: View>(_ title: String, _ icon: String,
                                             @ViewBuilder destination: @escaping () -> Destination) -> some View {
        NavigationLink { destination() } label: {
            HStack(spacing: DCSpacing.sm) {
                Image(systemName: icon)
                    .font(.subheadline)
                    .foregroundStyle(DCColor.brandRed)
                    .frame(width: 22)
                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(DCColor.onSurface)
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.vertical, DCSpacing.sm)
            .padding(.horizontal, DCSpacing.sm)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(DCColor.redWash, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var statsStrip: some View {
        HStack(spacing: DCSpacing.md) {
            StatTile(value: "\(streak)", caption: "day streak", systemImage: "flame.fill")
            StatTile(value: "Lv \(ProgressService.level(forXP: xp))",
                     caption: "\(ProgressService.xpIntoLevel(xp))/\(ProgressService.xpPerLevel) XP",
                     systemImage: "star.fill")
        }
    }

    private var weakAreasCard: some View {
        VStack(alignment: .leading, spacing: DCSpacing.sm) {
            Text("Focus on your weak areas").font(.dcHeadline)
            ForEach(weakest) { category in
                HStack {
                    Label(category.shortName, systemImage: category.systemImage)
                        .font(.subheadline)
                    Spacer()
                    Text(masteryText(category)).font(.dcCaption.monospacedDigit())
                        .foregroundStyle(DCColor.onSurfaceSecondary)
                }
            }
            PrimaryButton(title: sub.isSubscribed ? "Drill weak areas" : "Unlock weak-area drills",
                          systemImage: sub.isSubscribed ? "target" : "lock.fill") {
                startDrill()
            }
            .padding(.top, DCSpacing.xs)
        }
        .dcCard()
    }

    private func masteryText(_ category: Category) -> String {
        if let m = ProgressService.masteryByCategory(allResults)[category] {
            return "\(Int(m * 100))%"
        }
        return "new"
    }

    private func startDrill() {
        guard sub.isSubscribed else { showPaywall = true; return }
        var rng = SystemRandomNumberGenerator()
        let qs = QuizEngine.drill(weakCategories: weakest, count: 10, from: content,
                                  province: settings.province, using: &rng)
        drillConfig = QuizConfig(mode: .drill, title: "Weak-area drill",
                                 questions: qs, showsImmediateFeedback: true,
                                 isTimed: false, durationSeconds: nil, passThreshold: nil)
    }

    private var achievementsCard: some View {
        VStack(alignment: .leading, spacing: DCSpacing.sm) {
            Text("Achievements").font(.dcHeadline)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 88))], spacing: DCSpacing.md) {
                ForEach(achievements) { badge in
                    VStack(spacing: 4) {
                        Image(systemName: badge.systemImage)
                            .font(.title2)
                            .foregroundStyle(badge.earned ? DCColor.brandRed : DCColor.onSurfaceSecondary.opacity(0.4))
                        Text(badge.title)
                            .font(.system(size: 10))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(badge.earned ? DCColor.onSurface : DCColor.onSurfaceSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .opacity(badge.earned ? 1 : 0.55)
                }
            }
        }
        .dcCard()
    }

    private var dueCardsCard: some View {
        Button {
            let deck = Deck(id: "home-due", title: "Due Today", subtitle: "", systemImage: "calendar.badge.clock",
                            kind: .smart, cardIDs: nil, filter: "due")
            let items = FlashcardLibrary.cards(for: deck, content: content, userCards: userCards,
                                               states: states, bookmarks: bookmarks,
                                               incorrectIDs: Array(Set(incorrectResults.map(\.questionID))))
            if !items.isEmpty { dueReview = items }
        } label: {
            HStack(spacing: DCSpacing.md) {
                Image(systemName: "calendar.badge.clock")
                    .font(.title3).foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(DCColor.brandRed, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading) {
                    Text("\(dueCount) flashcard\(dueCount == 1 ? "" : "s") due")
                        .font(.dcHeadline).foregroundStyle(DCColor.onSurface)
                    Text("Review now to keep them fresh").font(.dcCaption).foregroundStyle(DCColor.onSurfaceSecondary)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(DCColor.onSurfaceSecondary)
            }
            .dcCard()
        }
        .buttonStyle(.plain)
    }

    private var readinessCard: some View {
        HStack(spacing: DCSpacing.lg) {
            ProgressRing(progress: readiness,
                         label: "\(Int(readiness * 100))%",
                         caption: "ready")
                .frame(width: 110, height: 110)
            VStack(alignment: .leading, spacing: DCSpacing.xs) {
                Text("Exam readiness").font(.dcHeadline)
                Text(readiness >= 0.75
                     ? "You're on track to pass. Keep it sharp!"
                     : "Keep practising to reach 75% — the pass mark.")
                    .font(.subheadline)
                    .foregroundStyle(DCColor.onSurfaceSecondary)
            }
            Spacer(minLength: 0)
        }
        .dcCard()
    }

    private func countdownCard(_ days: Int) -> some View {
        HStack {
            Image(systemName: "calendar")
                .foregroundStyle(DCColor.brandRed)
            Text(days == 0 ? "Your test is today — good luck!" :
                    "\(days) day\(days == 1 ? "" : "s") until your test")
                .font(.dcHeadline)
            Spacer()
        }
        .dcCard()
    }

    private var quickActions: some View {
        VStack(spacing: DCSpacing.sm) {
            NavigationLink {
                PracticeView(settings: settings)
            } label: {
                actionRow(title: "Daily \(settings.dailyGoal)", subtitle: "A quick mixed practice set", icon: "bolt.fill")
            }
            NavigationLink {
                MockExamHomeView(settings: settings)
            } label: {
                actionRow(title: "Take a mock exam", subtitle: "20 questions · \(settings.examDurationMinutes) min", icon: "checklist")
            }
            NavigationLink {
                PracticeSetsView(settings: settings)
            } label: {
                actionRow(title: "Practice by parts", subtitle: "Work through sets & track mastery", icon: "list.number")
            }
            NavigationLink {
                MatchingHubView()
            } label: {
                actionRow(title: "Matching game", subtitle: "A fast memory workout", icon: "square.grid.2x2")
            }
        }
        .buttonStyle(.plain)
    }

    private func actionRow(title: String, subtitle: String, icon: String) -> some View {
        HStack(spacing: DCSpacing.md) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(DCColor.brandRed, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading) {
                Text(title).font(.dcHeadline).foregroundStyle(DCColor.onSurface)
                Text(subtitle).font(.dcCaption).foregroundStyle(DCColor.onSurfaceSecondary)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(DCColor.onSurfaceSecondary)
        }
        .dcCard()
    }

    @ViewBuilder private var recentActivity: some View {
        VStack(alignment: .leading, spacing: DCSpacing.sm) {
            Text("Recent attempts").font(.dcHeadline)
            if lastAttempts.isEmpty {
                EmptyStateView(systemImage: "chart.bar", title: "No attempts yet",
                               message: "Take a practice set or mock exam to see your progress here.")
                    .dcCard()
            } else {
                ForEach(lastAttempts) { attempt in
                    HStack {
                        Image(systemName: attempt.passed ? "checkmark.seal.fill" : "xmark.seal")
                            .foregroundStyle(attempt.passed ? DCColor.correct : DCColor.incorrect)
                        Text(attempt.mode.capitalized)
                        Spacer()
                        Text("\(attempt.score)/\(attempt.total)")
                            .font(.dcHeadline.monospacedDigit())
                    }
                    .dcCard()
                }
            }
        }
    }
}
