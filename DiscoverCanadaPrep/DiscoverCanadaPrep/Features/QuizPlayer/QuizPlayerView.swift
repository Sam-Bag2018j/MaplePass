//
//  QuizPlayerView.swift
//  DiscoverCanadaPrep
//
//  Shared player for practice / category / review / drill / mock sessions.
//  (Timer for mock mode is added in M3.)
//

import SwiftUI
import SwiftData

struct QuizPlayerView: View {
    let config: QuizConfig
    @State private var vm: QuizPlayerViewModel
    @State private var examTimer = ExamTimerController()
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var bookmarks: [Bookmark] = []
    @State private var userCards: [UserFlashcard] = []

    private func reload() {
        bookmarks = modelContext.fetchAll(Bookmark.self)
        userCards = modelContext.fetchAll(UserFlashcard.self)
    }

    init(config: QuizConfig) {
        self.config = config
        _vm = State(initialValue: QuizPlayerViewModel(config: config))
    }

    #if DEBUG
    /// Screenshot harness: start already showing feedback on the first question.
    init(config: QuizConfig, debugShowFeedback: Bool) {
        self.config = config
        let model = QuizPlayerViewModel(config: config)
        if debugShowFeedback, !model.prepared.isEmpty {
            model.selections[0] = model.prepared[0].correctDisplayIndex
            model.submitCurrent()
        }
        _vm = State(initialValue: model)
    }
    #endif

    var body: some View {
        NavigationStack {
            Group {
                if vm.finished, let attempt = vm.savedAttempt {
                    ResultsView(attempt: attempt, vm: vm) { dismiss() }
                } else if vm.isEmpty {
                    EmptyStateView(systemImage: "tray", title: "No questions yet",
                                   message: "There aren't enough questions here yet. Try another topic.")
                } else {
                    playerBody
                }
            }
            .navigationTitle(vm.finished ? "Results" : config.title)
            .navigationBarTitleDisplayMode(.inline)
            .onAppear(perform: reload)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(vm.finished ? "Done" : "Close") { dismiss() }
                }
            }
        }
    }

    private var isBookmarked: Bool {
        bookmarks.contains { $0.questionID == vm.current.id }
    }

    private var playerBody: some View {
        VStack(spacing: 0) {
            VStack(spacing: DCSpacing.sm) {
                QuizProgressBar(current: vm.index + 1, total: vm.prepared.count)
                HStack {
                    Text("Question \(vm.index + 1) of \(vm.prepared.count)")
                        .font(.dcCaption).foregroundStyle(DCColor.onSurfaceSecondary)
                    Spacer()
                    if config.isTimed {
                        TimerBadge(remaining: examTimer.remaining)
                    } else if config.showsImmediateFeedback {
                        Text("Score \(vm.score)")
                            .font(.dcCaption.monospacedDigit()).foregroundStyle(DCColor.onSurfaceSecondary)
                    }
                }
            }
            .padding(.horizontal, DCSpacing.md)
            .padding(.top, DCSpacing.sm)

            ScrollView {
                VStack(alignment: .leading, spacing: DCSpacing.lg) {
                    QuestionCard(question: vm.current.question,
                                 isBookmarked: isBookmarked,
                                 onBookmark: toggleBookmark)
                    optionList
                    if vm.showFeedbackForCurrent { feedbackCard }
                }
                .padding(DCSpacing.md)
            }

            bottomBar
        }
        .background(DCColor.surfaceGrouped.ignoresSafeArea())
        .onAppear {
            if config.isTimed, examTimer.totalSeconds == 0 {
                examTimer.start(seconds: config.durationSeconds ?? 0)
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { examTimer.refresh() }
        }
        .onChange(of: examTimer.isExpired) { _, expired in
            if expired && !vm.finished {
                vm.finish(context: modelContext)
            }
        }
    }

    private var optionList: some View {
        VStack(spacing: DCSpacing.sm) {
            ForEach(Array(vm.current.displayOptions.enumerated()), id: \.offset) { idx, option in
                AnswerOptionRow(text: option,
                                letter: letter(idx),
                                state: vm.state(forOption: idx)) {
                    withAnimation(.easeInOut(duration: 0.15)) { vm.select(idx) }
                }
                .disabled(vm.showFeedbackForCurrent)
            }
        }
    }

    private var feedbackCard: some View {
        VStack(alignment: .leading, spacing: DCSpacing.sm) {
            Label(vm.currentIsCorrect ? "Correct!" : "Not quite",
                  systemImage: vm.currentIsCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(.dcHeadline)
                .foregroundStyle(vm.currentIsCorrect ? DCColor.correct : DCColor.incorrect)
            Text(vm.current.question.explanation)
                .font(.subheadline)
                .foregroundStyle(DCColor.onSurface)
                .fixedSize(horizontal: false, vertical: true)
            if let context = vm.current.question.context, !context.isEmpty {
                ContextNote(text: context)
            }
            SourceLinksView(source: vm.current.question.source)
            saveCardButton(for: vm.current.question)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dcCard()
        .transition(.opacity)
    }

    @ViewBuilder
    private func saveCardButton(for question: Question) -> some View {
        let saved = FlashcardActions.isSaved(question.id, in: userCards)
        Button {
            FlashcardActions.saveQuestion(question, context: modelContext, existing: userCards)
            reload()
        } label: {
            Label(saved ? "Saved to flashcards" : "Save as flashcard",
                  systemImage: saved ? "checkmark.circle.fill" : "plus.circle")
                .font(.dcCaption.weight(.semibold))
        }
        .tint(saved ? DCColor.correct : DCColor.brandRed)
        .disabled(saved)
    }

    @ViewBuilder private var bottomBar: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: DCSpacing.md) {
                if config.showsImmediateFeedback && !vm.submitted[vm.index] {
                    PrimaryButton(title: "Check answer", systemImage: "checkmark",
                                  isEnabled: vm.hasSelectionForCurrent) {
                        withAnimation { vm.submitCurrent() }
                    }
                } else {
                    PrimaryButton(title: vm.isLast ? "Finish" : "Next",
                                  systemImage: vm.isLast ? "flag.checkered" : "arrow.right",
                                  isEnabled: vm.hasSelectionForCurrent) {
                        if vm.isLast {
                            examTimer.stop()
                            vm.finish(context: modelContext)
                        } else {
                            withAnimation { vm.advance() }
                        }
                    }
                }
            }
            .padding(DCSpacing.md)
        }
        .background(.bar)
    }

    private func toggleBookmark() {
        if let existing = bookmarks.first(where: { $0.questionID == vm.current.id }) {
            modelContext.delete(existing)
        } else {
            modelContext.insert(Bookmark(questionID: vm.current.id))
        }
        try? modelContext.save()
        reload()
    }

    private func letter(_ i: Int) -> String {
        String(UnicodeScalar(65 + i) ?? "A")
    }
}
