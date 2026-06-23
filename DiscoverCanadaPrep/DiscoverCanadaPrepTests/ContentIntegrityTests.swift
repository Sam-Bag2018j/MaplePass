//
//  ContentIntegrityTests.swift
//  DiscoverCanadaPrepTests
//
//  Validates the shipped question bank: unique ids, valid options/answers,
//  non-empty explanations, and the standing rule that every question has a
//  "Good to know" context note.
//

import XCTest
@testable import DiscoverCanadaPrep

final class ContentIntegrityTests: XCTestCase {

    func testBundledBankIsValid() {
        let store = ContentStore(autoload: false)
        store.load(bundle: Bundle(for: ContentStore.self))

        XCTAssertNil(store.loadError)
        XCTAssertGreaterThan(store.questions.count, 100)

        var ids = Set<String>()
        for q in store.questions {
            XCTAssertFalse(q.id.isEmpty)
            XCTAssertTrue(ids.insert(q.id).inserted, "duplicate id: \(q.id)")
            XCTAssertEqual(q.options.count, q.type == .trueFalse ? 2 : 4, "bad option count: \(q.id)")
            XCTAssertTrue(q.options.indices.contains(q.correctIndex), "correctIndex out of range: \(q.id)")
            XCTAssertEqual(Set(q.options).count, q.options.count, "duplicate option text: \(q.id)")
            XCTAssertFalse(q.explanation.isEmpty, "empty explanation: \(q.id)")
            XCTAssertNotNil(q.context, "every question must have a context note: \(q.id)")
        }
    }

    func testStudyAidsLoad() {
        let store = ContentStore(autoload: false)
        store.loadAids(bundle: Bundle(for: ContentStore.self))
        XCTAssertNotNil(store.aids)
        XCTAssertFalse(store.aids?.matchSets?.isEmpty ?? true)
    }
}
