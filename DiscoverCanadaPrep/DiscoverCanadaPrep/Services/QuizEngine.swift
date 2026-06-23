//
//  QuizEngine.swift
//  DiscoverCanadaPrep
//
//  Builds quiz/exam question sets and prepares them for presentation
//  (option shuffling, correct-index remapping). Pure logic — no UI, no SwiftData.
//

import Foundation

/// Configuration for a single quiz/exam session.
struct QuizConfig: Identifiable {
    let id = UUID()
    enum Mode: String {
        case practice   // immediate feedback, untimed
        case category   // immediate feedback, untimed, single topic
        case mock       // no feedback, timed
        case review     // immediate feedback over previously-missed questions
        case drill      // immediate feedback over weakest topics
        case deck       // (flashcards handled separately)
    }

    var mode: Mode
    var title: String
    var questions: [Question]
    var showsImmediateFeedback: Bool
    var isTimed: Bool
    var durationSeconds: Int?
    var passThreshold: Int?
    var setID: String? = nil

    var category: Category? {
        let cats = Set(questions.map(\.category))
        return cats.count == 1 ? cats.first : nil
    }
}

/// An ordered, manageable chunk of the question bank ("Part N") for study-path practice.
struct PracticeSet: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let category: Category
    let order: Int          // global ordinal across all sets (0-based)
    let questions: [Question]
}

/// A question prepared for display: options shuffled, correct index remapped.
struct PreparedQuestion: Identifiable {
    let id: String
    let question: Question
    let displayOptions: [String]
    let correctDisplayIndex: Int
    /// displayIndex -> original option index (for recording the user's pick)
    let originalIndexForDisplay: [Int]

    init(_ q: Question, shuffle: Bool, using generator: inout some RandomNumberGenerator) {
        self.id = q.id
        self.question = q
        // True/False keeps its natural order; MC shuffles to avoid position memorization.
        if shuffle && q.type == .multipleChoice {
            let order = Array(q.options.indices).shuffled(using: &generator)
            self.originalIndexForDisplay = order
            self.displayOptions = order.map { q.options[$0] }
            self.correctDisplayIndex = order.firstIndex(of: q.correctIndex) ?? 0
        } else {
            self.originalIndexForDisplay = Array(q.options.indices)
            self.displayOptions = q.options
            self.correctDisplayIndex = q.correctIndex
        }
    }
}

enum QuizEngine {
    static let defaultPracticeCount = 10

    // MARK: - Builders

    static func mixed(count: Int = defaultPracticeCount,
                      from content: ContentStore,
                      province: Province,
                      using generator: inout some RandomNumberGenerator) -> [Question] {
        let pool = content.questions(forProvince: province)
        return Array(pool.shuffled(using: &generator).prefix(count))
    }

    static func category(_ category: Category,
                         count: Int = defaultPracticeCount,
                         from content: ContentStore,
                         province: Province,
                         using generator: inout some RandomNumberGenerator) -> [Question] {
        let pool = content.questions(forProvince: province).filter { $0.category == category }
        return Array(pool.shuffled(using: &generator).prefix(count))
    }

    /// Topic-balanced selection for a realistic mock exam.
    static func mock(count: Int,
                     from content: ContentStore,
                     province: Province,
                     using generator: inout some RandomNumberGenerator) -> [Question] {
        let pool = content.questions(forProvince: province)
        let byCategory = Dictionary(grouping: pool, by: \.category)
        var buckets = byCategory.values.map { $0.shuffled(using: &generator) }
        var result: [Question] = []
        // Round-robin across categories until we hit `count`.
        var madeProgress = true
        while result.count < count && madeProgress {
            madeProgress = false
            for i in buckets.indices where result.count < count {
                if !buckets[i].isEmpty {
                    result.append(buckets[i].removeFirst())
                    madeProgress = true
                }
            }
        }
        return Array(result.shuffled(using: &generator).prefix(count))
    }

    static func review(questionIDs: [String], from content: ContentStore) -> [Question] {
        questionIDs.compactMap { content.question(id: $0) }
    }

    /// Split the bank into ordered, topic-grouped parts the user can work through
    /// one at a time and track progress on. Deterministic (sorted by id).
    static let categoryOrder: [Category] = [
        .rightsResponsibilities, .whoWeAre, .history, .modernCanada,
        .government, .elections, .justice, .symbols, .economyRegions,
    ]

    static func practiceSets(from content: ContentStore,
                             province: Province,
                             size: Int = 10) -> [PracticeSet] {
        var sets: [PracticeSet] = []
        var order = 0
        let all = content.questions(forProvince: province)
        for cat in categoryOrder {
            let qs = all.filter { $0.category == cat }.sorted { $0.id < $1.id }
            guard !qs.isEmpty else { continue }
            let chunks = stride(from: 0, to: qs.count, by: size).map {
                Array(qs[$0 ..< min($0 + size, qs.count)])
            }
            for (k, chunk) in chunks.enumerated() {
                let title = chunks.count == 1 ? cat.shortName : "\(cat.shortName) · Part \(k + 1)"
                sets.append(PracticeSet(id: "set-\(cat.rawValue)-\(k)",
                                        title: title,
                                        subtitle: "\(chunk.count) questions",
                                        category: cat,
                                        order: order,
                                        questions: chunk))
                order += 1
            }
        }
        return sets
    }

    /// Weakest-topic drill: weight selection toward the supplied weak categories.
    static func drill(weakCategories: [Category],
                      count: Int = defaultPracticeCount,
                      from content: ContentStore,
                      province: Province,
                      using generator: inout some RandomNumberGenerator) -> [Question] {
        guard !weakCategories.isEmpty else {
            return mixed(count: count, from: content, province: province, using: &generator)
        }
        let pool = content.questions(forProvince: province).filter { weakCategories.contains($0.category) }
        return Array(pool.shuffled(using: &generator).prefix(count))
    }

    // MARK: - Preparation

    static func prepare(_ questions: [Question],
                        shuffleOptions: Bool = true,
                        using generator: inout some RandomNumberGenerator) -> [PreparedQuestion] {
        questions.map { PreparedQuestion($0, shuffle: shuffleOptions, using: &generator) }
    }
}
