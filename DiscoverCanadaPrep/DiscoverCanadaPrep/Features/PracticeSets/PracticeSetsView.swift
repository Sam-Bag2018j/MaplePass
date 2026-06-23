//
//  PracticeSetsView.swift
//  DiscoverCanadaPrep
//
//  A "study path": the question bank split into small, ordered parts the user
//  can work through one at a time, with per-part progress and a mastery badge.
//

import SwiftUI
import SwiftData

struct PracticeSetsView: View {
    let settings: UserSettings
    @Environment(ContentStore.self) private var content
    @Environment(SubscriptionManager.self) private var sub
    @Environment(\.modelContext) private var modelContext
    @State private var attempts: [QuizAttempt] = []
    @State private var activeConfig: QuizConfig?
    @State private var showPaywall = false

    private var sets: [PracticeSet] {
        QuizEngine.practiceSets(from: content, province: settings.province)
    }
    private func result(for set: PracticeSet) -> SetResult {
        ProgressService.setResult(setID: set.id, total: set.questions.count, attempts: attempts)
    }
    private var masteredCount: Int { sets.filter { result(for: $0).mastered }.count }

    private func reload() { attempts = modelContext.fetchAll(QuizAttempt.self) }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: DCSpacing.xs) {
                    Text("\(masteredCount) of \(sets.count) parts mastered")
                        .font(.dcHeadline)
                    ProgressView(value: Double(masteredCount), total: Double(max(sets.count, 1)))
                        .tint(DCColor.brandRed)
                    Text("Score 90%+ on a part to master it. Parts are small, so progress is easy to see.")
                        .font(.dcCaption)
                        .foregroundStyle(DCColor.onSurfaceSecondary)
                }
                .padding(.vertical, 2)
            }
            ForEach(QuizEngine.categoryOrder, id: \.self) { category in
                let catSets = sets.filter { $0.category == category }
                if !catSets.isEmpty {
                    Section(category.displayName) {
                        ForEach(catSets) { set in row(set) }
                    }
                }
            }
        }
        .tint(DCColor.onSurface)
        .navigationTitle("Practice by parts")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: reload)
        .fullScreenCover(item: $activeConfig, onDismiss: reload) { QuizPlayerView(config: $0) }
        .sheet(isPresented: $showPaywall) { PaywallView() }
    }

    private func isFree(_ set: PracticeSet) -> Bool { set.order == 0 }

    @ViewBuilder private func row(_ set: PracticeSet) -> some View {
        let r = result(for: set)
        let unlocked = sub.isSubscribed || isFree(set)
        Button {
            if unlocked { start(set) } else { showPaywall = true }
        } label: {
            HStack(spacing: DCSpacing.md) {
                Image(systemName: r.mastered ? "checkmark.circle.fill"
                                  : (r.started ? "circle.lefthalf.filled" : "circle"))
                    .foregroundStyle(r.mastered ? DCColor.correct : DCColor.onSurfaceSecondary)
                VStack(alignment: .leading) {
                    Text(set.title).foregroundStyle(DCColor.onSurface)
                    Text(progressText(r)).font(.dcCaption).foregroundStyle(DCColor.onSurfaceSecondary)
                }
                Spacer()
                if unlocked {
                    Image(systemName: "chevron.right").font(.caption)
                        .foregroundStyle(DCColor.onSurfaceSecondary)
                } else {
                    Image(systemName: "lock.fill").font(.caption2).foregroundStyle(DCColor.brandRed)
                }
            }
        }
    }

    private func progressText(_ r: SetResult) -> String {
        if !r.started { return "Not started" }
        if r.mastered { return "Mastered · best \(r.bestScore)/\(r.total)" }
        return "Best \(r.bestScore)/\(r.total) · keep going"
    }

    private func start(_ set: PracticeSet) {
        activeConfig = QuizConfig(mode: .practice, title: set.title, questions: set.questions,
                                  showsImmediateFeedback: true, isTimed: false,
                                  durationSeconds: nil, passThreshold: nil, setID: set.id)
    }
}
