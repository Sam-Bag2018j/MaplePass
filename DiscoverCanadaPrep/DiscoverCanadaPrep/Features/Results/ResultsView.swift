//
//  ResultsView.swift
//  DiscoverCanadaPrep
//
//  Scorecard + per-question review after a quiz/exam.
//

import SwiftUI
import SwiftData
import StoreKit

struct ResultsView: View {
    let attempt: QuizAttempt
    let vm: QuizPlayerViewModel
    var onDone: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(\.requestReview) private var requestReview
    @State private var userCards: [UserFlashcard] = []
    @State private var showOnlyIncorrect = false
    @State private var celebrate = false

    private func reload() { userCards = modelContext.fetchAll(UserFlashcard.self) }

    private struct ReviewItem: Identifiable {
        let id: String
        let prepared: PreparedQuestion
        let selectedDisplay: Int?
        var isCorrect: Bool { selectedDisplay == prepared.correctDisplayIndex }
    }

    private var items: [ReviewItem] {
        vm.prepared.enumerated().map { i, p in
            ReviewItem(id: p.id, prepared: p, selectedDisplay: vm.selections[i])
        }
    }
    private var visibleItems: [ReviewItem] {
        showOnlyIncorrect ? items.filter { !$0.isCorrect } : items
    }

    var body: some View {
        ScrollView {
            VStack(spacing: DCSpacing.lg) {
                scorecard
                if items.contains(where: { !$0.isCorrect }) {
                    GhostButton(title: "Add all my mistakes to flashcards", systemImage: "plus.rectangle.on.rectangle") {
                        addAllIncorrect()
                    }
                    Toggle("Show only my mistakes", isOn: $showOnlyIncorrect)
                        .tint(DCColor.brandRed)
                        .padding(.horizontal, DCSpacing.xs)
                }
                ForEach(visibleItems) { reviewRow($0) }
                PrimaryButton(title: "Done", systemImage: "checkmark") { onDone() }
                    .padding(.top, DCSpacing.sm)
            }
            .padding(DCSpacing.md)
        }
        .background(DCColor.surfaceGrouped.ignoresSafeArea())
        .overlay { if celebrate { ConfettiView().ignoresSafeArea().allowsHitTesting(false) } }
        .sensoryFeedback(.success, trigger: celebrate)
        .onAppear {
            reload()
            if attempt.passed { celebrate = true }
            maybeRequestReview()
        }
    }

    /// Ask for an App Store rating once, right after the first passed mock exam —
    /// the user's peak-happiness moment. The system rate-limits this to ~3/year.
    private func maybeRequestReview() {
        guard attempt.mode == "mock", attempt.passed else { return }
        let settings = modelContext.fetchAll(UserSettings.self).first
        guard let settings, !settings.hasRequestedReview else { return }
        settings.hasRequestedReview = true
        try? modelContext.save()
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.5))   // let the confetti land first
            requestReview()
        }
    }

    private var scorecard: some View {
        VStack(spacing: DCSpacing.md) {
            Image(systemName: attempt.passed ? "checkmark.seal.fill" : "arrow.clockwise.circle.fill")
                .font(.system(size: 56))
                .foregroundStyle(attempt.passed ? DCColor.correct : DCColor.warning)
            Text(attempt.passed ? "You passed!" : "Keep practising")
                .font(.dcTitle)
            Text("\(attempt.score) / \(attempt.total)")
                .font(.dcScoreBig)
                .foregroundStyle(DCColor.brandRed)
            Text("\(Int(attempt.percentage * 100))% · pass mark is \(vm.passThreshold)/\(attempt.total)")
                .font(.subheadline)
                .foregroundStyle(DCColor.onSurfaceSecondary)
            Label(timeString(attempt.durationSeconds), systemImage: "clock")
                .font(.dcCaption)
                .foregroundStyle(DCColor.onSurfaceSecondary)
            if attempt.passed {
                ShareLink(item: shareMessage) {
                    Label("Share your result", systemImage: "square.and.arrow.up")
                        .font(.dcCaption.weight(.semibold))
                }
                .tint(DCColor.brandRed)
                .padding(.top, DCSpacing.xs)
            }
        }
        .frame(maxWidth: .infinity)
        .dcCard(padding: DCSpacing.lg)
    }

    private var shareMessage: String {
        "I scored \(attempt.score)/\(attempt.total) (\(Int(attempt.percentage * 100))%) on a Canadian citizenship practice test with MaplePass! 🍁"
    }

    private func reviewRow(_ item: ReviewItem) -> some View {
        VStack(alignment: .leading, spacing: DCSpacing.sm) {
            HStack(alignment: .top, spacing: DCSpacing.sm) {
                Image(systemName: item.isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .foregroundStyle(item.isCorrect ? DCColor.correct : DCColor.incorrect)
                Text(item.prepared.question.prompt)
                    .font(.subheadline.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let sel = item.selectedDisplay, !item.isCorrect {
                answerLine("Your answer", item.prepared.displayOptions[sel], DCColor.incorrect)
            } else if item.selectedDisplay == nil {
                answerLine("Your answer", "Skipped", DCColor.onSurfaceSecondary)
            }
            answerLine("Correct", item.prepared.displayOptions[item.prepared.correctDisplayIndex], DCColor.correct)
            Text(item.prepared.question.explanation)
                .font(.dcCaption)
                .foregroundStyle(DCColor.onSurfaceSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if let context = item.prepared.question.context, !context.isEmpty {
                ContextNote(text: context)
            }
            SourceLinksView(source: item.prepared.question.source)
            let saved = FlashcardActions.isSaved(item.id, in: userCards)
            Button {
                FlashcardActions.saveQuestion(item.prepared.question, context: modelContext, existing: userCards)
                reload()
            } label: {
                Label(saved ? "Saved" : "Save as flashcard",
                      systemImage: saved ? "checkmark.circle.fill" : "plus.circle")
                    .font(.dcCaption.weight(.semibold))
            }
            .tint(saved ? DCColor.correct : DCColor.brandRed)
            .disabled(saved)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dcCard()
    }

    private func addAllIncorrect() {
        for item in items where !item.isCorrect {
            FlashcardActions.saveQuestion(item.prepared.question, context: modelContext, existing: userCards)
        }
        reload()
    }

    private func answerLine(_ label: String, _ value: String, _ color: Color) -> some View {
        HStack(alignment: .top, spacing: DCSpacing.xs) {
            Text(label + ":").font(.dcCaption.weight(.semibold)).foregroundStyle(color)
            Text(value).font(.dcCaption).foregroundStyle(DCColor.onSurface)
        }
    }

    private func timeString(_ seconds: Int) -> String {
        String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }
}
