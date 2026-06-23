//
//  ContentStore.swift
//  DiscoverCanadaPrep
//
//  Loads the immutable content bank (questions.json) from the app bundle into
//  memory once, and exposes fast lookups/filters. Never writes to SwiftData.
//

import Foundation
import Observation

@Observable
final class ContentStore {
    private(set) var questions: [Question] = []
    private(set) var flashcards: [FlashcardSeed] = []
    private(set) var decks: [Deck] = []
    private(set) var studyChapters: [StudyChapter] = []
    private(set) var aids: StudyAids?
    private(set) var version: Int = 0
    private(set) var loadError: String?

    private var questionsByID: [String: Question] = [:]
    private var flashcardsByID: [String: FlashcardSeed] = [:]

    init(autoload: Bool = true) {
        if autoload { load(); loadStudy(); loadAids() }
    }

    /// Inject content directly (used by previews/tests).
    init(bank: ContentBank) {
        apply(bank)
    }

    func load(resource: String = "questions", bundle: Bundle = .main) {
        guard let url = bundle.url(forResource: resource, withExtension: "json") else {
            loadError = "Missing \(resource).json in bundle."
            return
        }
        do {
            let data = try Data(contentsOf: url)
            let bank = try JSONDecoder().decode(ContentBank.self, from: data)
            apply(bank)
            loadError = nil
        } catch {
            loadError = "Failed to decode content: \(error.localizedDescription)"
        }
    }

    private func apply(_ bank: ContentBank) {
        version = bank.version
        questions = bank.questions
        flashcards = bank.flashcards
        decks = bank.decks
        questionsByID = Dictionary(questions.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        flashcardsByID = Dictionary(flashcards.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
    }

    func loadStudy(resource: String = "study", bundle: Bundle = .main) {
        guard let url = bundle.url(forResource: resource, withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let content = try? JSONDecoder().decode(StudyContent.self, from: data) else {
            return
        }
        studyChapters = content.chapters
    }

    func studyChapter(forCategory category: Category) -> StudyChapter? {
        studyChapters.first { $0.id == category.rawValue }
    }

    func studyChapter(titled title: String) -> StudyChapter? {
        studyChapters.first { $0.title.caseInsensitiveCompare(title) == .orderedSame }
    }

    func loadAids(resource: String = "study_aids", bundle: Bundle = .main) {
        guard let url = bundle.url(forResource: resource, withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let loaded = try? JSONDecoder().decode(StudyAids.self, from: data) else {
            return
        }
        aids = loaded
    }

    /// Time-sensitive "current facts" valid for a province (the personalized answer key).
    func currentFacts(forProvince province: Province) -> [Question] {
        questions
            .filter { $0.isTimeSensitive && ($0.provinceTag == nil || $0.provinceTag == province) }
    }

    // MARK: - Remote overrides

    /// Replace/insert questions by id (used by RemoteContentService for
    /// time-sensitive "current facts"). Question-origin flashcards update too,
    /// since they read live from `question(id:)`.
    func applyOverrides(_ overrides: [Question]) {
        guard !overrides.isEmpty else { return }
        var map = questionsByID
        var order = questions.map(\.id)
        for q in overrides {
            if map[q.id] == nil { order.append(q.id) }
            map[q.id] = q
        }
        questionsByID = map
        questions = order.compactMap { map[$0] }
    }

    // MARK: - Lookups

    func question(id: String) -> Question? { questionsByID[id] }
    func flashcardSeed(id: String) -> FlashcardSeed? { flashcardsByID[id] }

    func questions(in category: Category) -> [Question] {
        questions.filter { $0.category == category }
    }

    /// Questions valid for a given province: nationwide plus that province's local items.
    func questions(forProvince province: Province) -> [Question] {
        questions.filter { $0.provinceTag == nil || $0.provinceTag == province }
    }

    func count(in category: Category) -> Int {
        questions.lazy.filter { $0.category == category }.count
    }

    var isLoaded: Bool { !questions.isEmpty }
}
