//
//  PracticeView.swift
//  DiscoverCanadaPrep
//
//  Browse categories and launch practice sessions (immediate feedback).
//

import SwiftUI
import SwiftData

struct PracticeView: View {
    let settings: UserSettings
    @Environment(ContentStore.self) private var content
    @Environment(SubscriptionManager.self) private var sub
    @Environment(\.modelContext) private var modelContext
    @State private var incorrectResults: [QuestionResult] = []
    @State private var activeConfig: QuizConfig?
    @State private var showPaywall = false

    private var incorrectIDs: [String] {
        Array(Set(incorrectResults.map(\.questionID)))
    }

    private func reload() {
        incorrectResults = modelContext.fetchAll(QuestionResult.self).filter { !$0.wasCorrect }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button { startMixed() } label: {
                        rowLabel("Mixed practice", "Free sample — a balanced set across all topics", "shuffle")
                    }
                    Button { gated { startReview() } } label: {
                        HStack {
                            rowLabel("Review your mistakes",
                                     incorrectIDs.isEmpty ? "No mistakes yet — keep going!" : "\(incorrectIDs.count) to revisit",
                                     "arrow.uturn.backward")
                            lockBadge
                        }
                    }
                    .disabled(incorrectIDs.isEmpty)
                }
                Section("Study path") {
                    NavigationLink { PracticeSetsView(settings: settings) } label: {
                        rowLabel("Practice by parts",
                                 "Work through the bank in small sets & track mastery", "list.number")
                    }
                    NavigationLink { MatchingHubView() } label: {
                        rowLabel("Matching game",
                                 "Pair capitals, dates & firsts — a fast memory workout", "square.grid.2x2")
                    }
                }
                Section("By topic") {
                    ForEach(Category.allCases) { category in
                        Button { gated { startCategory(category) } } label: {
                            HStack {
                                Label(category.displayName, systemImage: category.systemImage)
                                Spacer()
                                lockBadge
                                Text("\(content.count(in: category))")
                                    .font(.dcCaption.monospacedDigit())
                                    .foregroundStyle(DCColor.onSurfaceSecondary)
                            }
                        }
                        .disabled(content.count(in: category) == 0)
                    }
                }
            }
            .tint(DCColor.onSurface)
            .navigationTitle("Practice")
            .onAppear(perform: reload)
            .fullScreenCover(item: $activeConfig, onDismiss: reload) { config in
                QuizPlayerView(config: config)
            }
            .sheet(isPresented: $showPaywall) { PaywallView() }
        }
    }

    @ViewBuilder private var lockBadge: some View {
        if !sub.isSubscribed {
            Image(systemName: "lock.fill")
                .font(.caption2)
                .foregroundStyle(DCColor.brandRed)
        }
    }

    private func gated(_ action: () -> Void) {
        if sub.isSubscribed { action() } else { showPaywall = true }
    }

    private func rowLabel(_ title: String, _ subtitle: String, _ icon: String) -> some View {
        HStack(spacing: DCSpacing.md) {
            Image(systemName: icon)
                .foregroundStyle(DCColor.brandRed)
                .frame(width: 28)
            VStack(alignment: .leading) {
                Text(title).foregroundStyle(DCColor.onSurface)
                Text(subtitle).font(.dcCaption).foregroundStyle(DCColor.onSurfaceSecondary)
            }
        }
    }

    // MARK: - Launchers

    private func startMixed() {
        var rng = SystemRandomNumberGenerator()
        let qs = QuizEngine.mixed(count: settings.dailyGoal, from: content,
                                  province: settings.province, using: &rng)
        activeConfig = QuizConfig(mode: .practice, title: "Mixed practice",
                                  questions: qs, showsImmediateFeedback: true,
                                  isTimed: false, durationSeconds: nil, passThreshold: nil)
    }

    private func startCategory(_ category: Category) {
        var rng = SystemRandomNumberGenerator()
        let qs = QuizEngine.category(category, count: 10, from: content,
                                     province: settings.province, using: &rng)
        activeConfig = QuizConfig(mode: .category, title: category.shortName,
                                  questions: qs, showsImmediateFeedback: true,
                                  isTimed: false, durationSeconds: nil, passThreshold: nil)
    }

    private func startReview() {
        let qs = QuizEngine.review(questionIDs: incorrectIDs, from: content).shuffled()
        activeConfig = QuizConfig(mode: .review, title: "Review mistakes",
                                  questions: Array(qs.prefix(20)), showsImmediateFeedback: true,
                                  isTimed: false, durationSeconds: nil, passThreshold: nil)
    }
}
