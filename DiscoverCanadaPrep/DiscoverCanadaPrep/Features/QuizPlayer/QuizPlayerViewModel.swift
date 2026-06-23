//
//  QuizPlayerViewModel.swift
//  DiscoverCanadaPrep
//
//  Drives a quiz/exam session: selection, immediate feedback, timing, scoring,
//  and persistence of the attempt + per-question results.
//

import Foundation
import SwiftData
import Observation

@Observable
final class QuizPlayerViewModel {
    let config: QuizConfig
    private(set) var prepared: [PreparedQuestion]
    var index = 0
    var selections: [Int?]          // chosen *display* index per question
    var submitted: [Bool]           // feedback revealed (practice modes)
    private(set) var perQuestionSeconds: [Int]
    let startedAt = Date()
    private var questionStart = Date()
    var finished = false
    private(set) var savedAttempt: QuizAttempt?

    init(config: QuizConfig) {
        self.config = config
        var rng = SystemRandomNumberGenerator()
        let prepared = QuizEngine.prepare(config.questions, shuffleOptions: true, using: &rng)
        let count = prepared.count
        self.prepared = prepared
        self.selections = Array(repeating: nil, count: count)
        self.submitted = Array(repeating: false, count: count)
        self.perQuestionSeconds = Array(repeating: 0, count: count)
    }

    var current: PreparedQuestion { prepared[index] }
    var isEmpty: Bool { prepared.isEmpty }
    var isLast: Bool { index >= prepared.count - 1 }
    var hasSelectionForCurrent: Bool { selections.indices.contains(index) && selections[index] != nil }
    var showFeedbackForCurrent: Bool { config.showsImmediateFeedback && submitted[index] }

    var passThreshold: Int {
        config.passThreshold ?? Int((Double(prepared.count) * 0.75).rounded(.up))
    }

    func select(_ displayIndex: Int) {
        guard !submitted[index] else { return }
        selections[index] = displayIndex
    }

    func state(forOption displayIndex: Int) -> AnswerOptionState {
        let selected = selections[index]
        if showFeedbackForCurrent {
            if displayIndex == current.correctDisplayIndex { return .correct }
            if displayIndex == selected { return .incorrect }
            return .unselected
        }
        return displayIndex == selected ? .selected : .unselected
    }

    /// Practice modes: lock in the current answer and reveal feedback.
    func submitCurrent() {
        guard hasSelectionForCurrent else { return }
        recordTime()
        submitted[index] = true
    }

    func advance() {
        recordTime()
        guard !isLast else { return }
        index += 1
        questionStart = Date()
    }

    private func recordTime() {
        guard perQuestionSeconds.indices.contains(index) else { return }
        perQuestionSeconds[index] += max(0, Int(Date().timeIntervalSince(questionStart)))
        questionStart = Date()
    }

    var score: Int {
        zip(prepared, selections).reduce(0) { $0 + ($1.1 == $1.0.correctDisplayIndex ? 1 : 0) }
    }

    var currentIsCorrect: Bool {
        selections[index] == current.correctDisplayIndex
    }

    @MainActor
    @discardableResult
    func finish(context: ModelContext) -> QuizAttempt {
        recordTime()
        let attempt = QuizAttempt(mode: config.mode.rawValue, category: config.category, startedAt: startedAt)
        attempt.setID = config.setID
        attempt.total = prepared.count
        attempt.score = score
        attempt.durationSeconds = max(0, Int(Date().timeIntervalSince(startedAt)))
        attempt.finishedAt = Date()
        attempt.passed = score >= passThreshold
        context.insert(attempt)
        for (i, p) in prepared.enumerated() {
            let originalSelected = selections[i].map { p.originalIndexForDisplay[$0] }
            let result = QuestionResult(questionID: p.id, category: p.question.category,
                                        selectedIndex: originalSelected,
                                        correctIndex: p.question.correctIndex,
                                        timeSpentSeconds: perQuestionSeconds[i])
            result.attempt = attempt
            context.insert(result)
        }
        try? context.save()
        savedAttempt = attempt
        finished = true
        return attempt
    }
}
