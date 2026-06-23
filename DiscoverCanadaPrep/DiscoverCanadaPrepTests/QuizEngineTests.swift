//
//  QuizEngineTests.swift
//  DiscoverCanadaPrepTests
//
//  Quiz building: option preparation, practice-set chunking, mock balance.
//

import XCTest
@testable import DiscoverCanadaPrep

final class QuizEngineTests: XCTestCase {

    private func makeContent() -> ContentStore { ContentStore(bank: .preview) }

    func testPrepareKeepsCorrectAnswer() {
        let content = makeContent()
        guard let q = content.questions.first else { return XCTFail("preview bank is empty") }
        var rng = SystemRandomNumberGenerator()
        let prepared = QuizEngine.prepare([q], shuffleOptions: true, using: &rng)[0]
        XCTAssertEqual(prepared.displayOptions.count, q.options.count)
        XCTAssertEqual(prepared.displayOptions[prepared.correctDisplayIndex], q.options[q.correctIndex])
    }

    func testPracticeSetsInvariants() {
        let content = makeContent()
        let sets = QuizEngine.practiceSets(from: content, province: .on, size: 10)
        XCTAssertEqual(Set(sets.map(\.id)).count, sets.count)            // unique ids
        XCTAssertEqual(sets.map(\.order), Array(0..<sets.count))         // contiguous order
        for s in sets {
            XCTAssertFalse(s.questions.isEmpty)
            XCTAssertLessThanOrEqual(s.questions.count, 10)
        }
        let total = sets.reduce(0) { $0 + $1.questions.count }
        XCTAssertEqual(total, content.questions(forProvince: .on).count) // full coverage
    }

    func testMockCountAndNoDupes() {
        let content = makeContent()
        var rng = SystemRandomNumberGenerator()
        let n = min(10, content.questions.count)
        let qs = QuizEngine.mock(count: n, from: content, province: .on, using: &rng)
        XCTAssertEqual(qs.count, n)
        XCTAssertEqual(Set(qs.map(\.id)).count, qs.count)                // no duplicates
    }
}
