//
//  StudyAids.swift
//  DiscoverCanadaPrep
//
//  Quick-prep study tools: mnemonics, "don't confuse" pairs, cram lists,
//  checklists and final tips. Loaded from study_aids.json.
//

import Foundation

struct Mnemonic: Codable, Hashable {
    var hook: String
    var note: String
}

struct MnemonicGroup: Codable, Identifiable, Hashable {
    var title: String
    var items: [Mnemonic]
    var id: String { title }
}

struct ConfusionPair: Codable, Identifiable, Hashable {
    var left: String
    var right: String
    var id: String { left }
}

struct StudyAids: Codable {
    var mnemonics: [MnemonicGroup]
    var confusions: [ConfusionPair]
    var cram1Hour: [String]
    var last10Minutes: [String]
    var examDayChecklist: [String]
    var finalTips: [String]
    var studyTrackerTopics: [String]
    var matchSets: [MatchSet]?
}

struct MatchPair: Codable, Hashable {
    var left: String
    var right: String
}

struct MatchSet: Codable, Identifiable, Hashable {
    var title: String
    var pairs: [MatchPair]
    var id: String { title }
}
