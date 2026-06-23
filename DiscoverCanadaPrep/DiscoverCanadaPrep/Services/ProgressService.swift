//
//  ProgressService.swift
//  DiscoverCanadaPrep
//
//  Pure analytics + gamification computed from the user's attempts/results.
//  No storage of its own — callers pass in fetched records.
//

import Foundation

struct Achievement: Identifiable, Hashable {
    let id: String
    let title: String
    let systemImage: String
    let earned: Bool
}

/// Best result the user has recorded for one Practice Set / Part.
struct SetResult {
    let bestScore: Int
    let total: Int
    let attempts: Int
    var started: Bool { attempts > 0 }
    var ratio: Double { total > 0 ? Double(bestScore) / Double(total) : 0 }
    var mastered: Bool { started && ratio >= 0.9 }
}

enum ProgressService {

    // MARK: - Accuracy & mastery

    static func accuracy(_ results: [QuestionResult]) -> Double {
        guard !results.isEmpty else { return 0 }
        let correct = results.filter(\.wasCorrect).count
        return Double(correct) / Double(results.count)
    }

    /// Accuracy per category (only categories the user has actually answered).
    static func masteryByCategory(_ results: [QuestionResult]) -> [Category: Double] {
        let byCat = Dictionary(grouping: results, by: \.category)
        return byCat.mapValues { accuracy($0) }
    }

    /// Weakest categories first. Unattempted categories count as weak (0).
    static func weakestCategories(_ results: [QuestionResult], limit: Int = 3) -> [Category] {
        let mastery = masteryByCategory(results)
        return Category.allCases
            .sorted { (mastery[$0] ?? 0) < (mastery[$1] ?? 0) }
            .prefix(limit)
            .map { $0 }
    }

    // MARK: - Streak

    /// Consecutive days (ending today or yesterday) with at least one attempt.
    static func streak(_ attempts: [QuizAttempt], now: Date = Date(), calendar: Calendar = .current) -> Int {
        let days = Set(attempts.map { calendar.startOfDay(for: $0.startedAt) })
        guard !days.isEmpty else { return 0 }
        let today = calendar.startOfDay(for: now)
        var cursor = today
        if !days.contains(today) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: today), days.contains(yesterday) else {
                return 0
            }
            cursor = yesterday
        }
        var count = 0
        while days.contains(cursor) {
            count += 1
            guard let prev = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = prev
        }
        return count
    }

    // MARK: - XP & level

    static func xp(_ results: [QuestionResult]) -> Int {
        results.filter(\.wasCorrect).count * 10
    }

    static func level(forXP xp: Int) -> Int { 1 + xp / 200 }
    static func xpIntoLevel(_ xp: Int) -> Int { xp % 200 }
    static let xpPerLevel = 200

    // MARK: - Exam readiness (0…1)

    static func readiness(attempts: [QuizAttempt], results: [QuestionResult], totalQuestions: Int) -> Double {
        guard !results.isEmpty else { return 0 }
        let recent = Array(results.suffix(60))
        let recentAccuracy = accuracy(recent)
        let distinctCorrect = Set(results.filter(\.wasCorrect).map(\.questionID)).count
        let coverage = totalQuestions > 0 ? min(1, Double(distinctCorrect) / Double(totalQuestions)) : 0
        return min(1, 0.65 * recentAccuracy + 0.35 * coverage)
    }

    // MARK: - Practice sets

    static func setResult(setID: String, total: Int, attempts: [QuizAttempt]) -> SetResult {
        let mine = attempts.filter { $0.setID == setID }
        let best = mine.map(\.score).max() ?? 0
        return SetResult(bestScore: best, total: total, attempts: mine.count)
    }

    // MARK: - Achievements

    static func achievements(attempts: [QuizAttempt], results: [QuestionResult], streakDays: Int) -> [Achievement] {
        let answered = results.count
        let passedMock = attempts.contains { $0.mode == "mock" && $0.passed }
        let mastery = masteryByCategory(results)
        let allCategoriesStrong = Category.allCases.allSatisfy { (mastery[$0] ?? 0) >= 0.8 }
        return [
            Achievement(id: "first", title: "First steps", systemImage: "figure.walk",
                        earned: answered >= 1),
            Achievement(id: "fifty", title: "50 answered", systemImage: "50.circle",
                        earned: answered >= 50),
            Achievement(id: "streak3", title: "3-day streak", systemImage: "flame",
                        earned: streakDays >= 3),
            Achievement(id: "streak7", title: "7-day streak", systemImage: "flame.fill",
                        earned: streakDays >= 7),
            Achievement(id: "mock", title: "Passed a mock", systemImage: "checkmark.seal.fill",
                        earned: passedMock),
            Achievement(id: "allstrong", title: "All topics strong", systemImage: "star.fill",
                        earned: allCategoriesStrong),
        ]
    }
}
