//
//  StaticContent.swift
//  DiscoverCanadaPrep
//
//  Codable value types for the immutable content bank that ships in the app
//  bundle (questions.json). These are loaded into memory and never persisted
//  in SwiftData — user state references them by their stable string `id`.
//

import Foundation

/// A pointer from a question/flashcard back to where it is explained, both in
/// the in-app Study section and in the bundled official Discover Canada PDF.
struct SourceReference: Codable, Hashable {
    var chapter: String
    var section: String?
    /// Anchor into the in-app Study content (a `StudySection.id`).
    var inAppSectionID: String?
    /// 1-based page number in the bundled DiscoverCanada.pdf.
    var pdfPage: Int?
}

/// A single test question (multiple-choice or true/false).
struct Question: Codable, Identifiable, Hashable {
    var id: String
    var category: Category
    var type: QuestionType
    var prompt: String
    var options: [String]
    var correctIndex: Int
    /// One-line "why this is correct".
    var explanation: String
    /// Optional richer background pulled from the guide (dates, who someone is, etc.).
    var context: String?
    var source: SourceReference
    var difficulty: Difficulty
    /// `nil` = nationwide; set for province-specific / "current facts" items.
    var provinceTag: Province?
    /// Time-sensitive facts (monarch, PM, population…) that change over time.
    var isTimeSensitive: Bool
    var tags: [String]

    var correctOption: String {
        options.indices.contains(correctIndex) ? options[correctIndex] : ""
    }

    enum CodingKeys: String, CodingKey {
        case id, category, type, prompt, options, correctIndex, explanation
        case context, source, difficulty, provinceTag, isTimeSensitive, tags
    }

    init(id: String, category: Category, type: QuestionType, prompt: String,
         options: [String], correctIndex: Int, explanation: String,
         context: String? = nil,
         source: SourceReference, difficulty: Difficulty = .medium,
         provinceTag: Province? = nil, isTimeSensitive: Bool = false,
         tags: [String] = []) {
        self.id = id
        self.category = category
        self.type = type
        self.prompt = prompt
        self.options = options
        self.correctIndex = correctIndex
        self.explanation = explanation
        self.context = context
        self.source = source
        self.difficulty = difficulty
        self.provinceTag = provinceTag
        self.isTimeSensitive = isTimeSensitive
        self.tags = tags
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        category = try c.decode(Category.self, forKey: .category)
        type = try c.decodeIfPresent(QuestionType.self, forKey: .type) ?? .multipleChoice
        prompt = try c.decode(String.self, forKey: .prompt)
        options = try c.decode([String].self, forKey: .options)
        correctIndex = try c.decode(Int.self, forKey: .correctIndex)
        explanation = try c.decode(String.self, forKey: .explanation)
        context = try c.decodeIfPresent(String.self, forKey: .context)
        source = try c.decodeIfPresent(SourceReference.self, forKey: .source)
            ?? SourceReference(chapter: category.displayName)
        difficulty = try c.decodeIfPresent(Difficulty.self, forKey: .difficulty) ?? .medium
        provinceTag = try c.decodeIfPresent(Province.self, forKey: .provinceTag)
        isTimeSensitive = try c.decodeIfPresent(Bool.self, forKey: .isTimeSensitive) ?? false
        tags = try c.decodeIfPresent([String].self, forKey: .tags) ?? []
    }
}

/// A pre-authored flashcard shipped with the app.
struct FlashcardSeed: Codable, Identifiable, Hashable {
    var id: String
    var category: Category
    var front: String
    var back: String
    var context: String?
    var source: SourceReference?
}

/// A curated study deck (e.g. "Last 10 Minutes", "Capitals & Regions").
struct Deck: Codable, Identifiable, Hashable {
    enum Kind: String, Codable {
        case curated   // explicit card list
        case smart     // computed at runtime (see DeckBuilder)
    }

    var id: String
    var title: String
    var subtitle: String
    var systemImage: String
    var kind: Kind
    /// For curated decks: explicit flashcard / question ids included.
    var cardIDs: [String]?
    /// For smart decks: a token resolved by DeckBuilder (e.g. "mistakes", "due", "flagged").
    var filter: String?
}

/// Root object decoded from questions.json.
struct ContentBank: Codable {
    var version: Int
    var questions: [Question]
    var flashcards: [FlashcardSeed]
    var decks: [Deck]
}
