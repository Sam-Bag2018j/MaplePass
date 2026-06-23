//
//  SRSSchedulerTests.swift
//  DiscoverCanadaPrepTests
//
//  SM-2 spaced-repetition scheduling.
//

import XCTest
@testable import DiscoverCanadaPrep

final class SRSSchedulerTests: XCTestCase {

    func testGoodProgression() {
        let s = FlashcardState(cardID: "c")
        SRSScheduler.apply(.good, to: s)
        XCTAssertEqual(s.intervalDays, 1)
        XCTAssertEqual(s.repetitions, 1)
        SRSScheduler.apply(.good, to: s)
        XCTAssertEqual(s.intervalDays, 6)
        XCTAssertEqual(s.repetitions, 2)
        SRSScheduler.apply(.good, to: s)
        XCTAssertGreaterThan(s.intervalDays, 6)        // 6 * easeFactor
    }

    func testAgainResets() {
        let s = FlashcardState(cardID: "c")
        SRSScheduler.apply(.good, to: s)
        SRSScheduler.apply(.good, to: s)
        SRSScheduler.apply(.again, to: s)
        XCTAssertEqual(s.repetitions, 0)
        XCTAssertEqual(s.intervalDays, 0)
        XCTAssertTrue(SRSScheduler.isDue(s))           // resurfaces today
    }

    func testEaseFloor() {
        let s = FlashcardState(cardID: "c")
        for _ in 0..<10 { SRSScheduler.apply(.again, to: s) }
        XCTAssertGreaterThanOrEqual(s.easeFactor, 1.3)
    }

    func testIsDue() {
        let s = FlashcardState(cardID: "c")
        s.dueDate = Date().addingTimeInterval(-100)
        XCTAssertTrue(SRSScheduler.isDue(s))
        s.dueDate = Date().addingTimeInterval(10_000)
        XCTAssertFalse(SRSScheduler.isDue(s))
    }
}
