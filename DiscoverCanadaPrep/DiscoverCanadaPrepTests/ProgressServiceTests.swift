//
//  ProgressServiceTests.swift
//  DiscoverCanadaPrepTests
//
//  Pure-logic tests for analytics, gamification and set progress.
//

import XCTest
@testable import DiscoverCanadaPrep

final class ProgressServiceTests: XCTestCase {

    private func result(correct: Bool, category: Category = .history) -> QuestionResult {
        QuestionResult(questionID: UUID().uuidString, category: category,
                       selectedIndex: correct ? 0 : 1, correctIndex: 0)
    }

    func testXPAndLevel() {
        let results = (0..<5).map { _ in result(correct: true) } + [result(correct: false)]
        XCTAssertEqual(ProgressService.xp(results), 50)
        XCTAssertEqual(ProgressService.level(forXP: 50), 1)
        XCTAssertEqual(ProgressService.level(forXP: 200), 2)
        XCTAssertEqual(ProgressService.xpIntoLevel(250), 50)
    }

    func testAccuracy() {
        let r = [result(correct: true), result(correct: true),
                 result(correct: false), result(correct: false)]
        XCTAssertEqual(ProgressService.accuracy(r), 0.5, accuracy: 0.0001)
        XCTAssertEqual(ProgressService.accuracy([]), 0)
    }

    func testSetResultMastery() {
        let a = QuizAttempt(mode: "practice"); a.setID = "set-x"; a.score = 9; a.total = 10
        let b = QuizAttempt(mode: "practice"); b.setID = "set-x"; b.score = 7; b.total = 10
        let other = QuizAttempt(mode: "practice"); other.setID = "set-y"; other.score = 10; other.total = 10
        let res = ProgressService.setResult(setID: "set-x", total: 10, attempts: [a, b, other])
        XCTAssertEqual(res.bestScore, 9)
        XCTAssertEqual(res.attempts, 2)
        XCTAssertTrue(res.started)
        XCTAssertTrue(res.mastered)            // 9/10 == 0.9
    }

    func testSetResultNotStarted() {
        let res = ProgressService.setResult(setID: "none", total: 10, attempts: [])
        XCTAssertFalse(res.started)
        XCTAssertFalse(res.mastered)
        XCTAssertEqual(res.bestScore, 0)
    }

    func testStreak() {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        func attempt(daysAgo: Int) -> QuizAttempt {
            QuizAttempt(mode: "practice", startedAt: cal.date(byAdding: .day, value: -daysAgo, to: today)!)
        }
        XCTAssertEqual(ProgressService.streak([attempt(daysAgo: 0), attempt(daysAgo: 1), attempt(daysAgo: 2)]), 3)
        XCTAssertEqual(ProgressService.streak([attempt(daysAgo: 0), attempt(daysAgo: 2)]), 1)
        XCTAssertEqual(ProgressService.streak([]), 0)
    }

    func testReadinessInRange() {
        let results = (0..<10).map { result(correct: $0 % 2 == 0) }
        let r = ProgressService.readiness(attempts: [], results: results, totalQuestions: 100)
        XCTAssertGreaterThanOrEqual(r, 0)
        XCTAssertLessThanOrEqual(r, 1)
    }

    func testWeakestCategories() {
        var results: [QuestionResult] = []
        results += (0..<4).map { _ in result(correct: false, category: .history) }
        results += (0..<4).map { _ in result(correct: true, category: .symbols) }
        XCTAssertEqual(ProgressService.weakestCategories(results, limit: 1).first, .history)
    }
}
