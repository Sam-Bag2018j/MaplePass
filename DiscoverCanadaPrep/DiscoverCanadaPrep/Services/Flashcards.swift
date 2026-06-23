//
//  Flashcards.swift
//  DiscoverCanadaPrep
//
//  Resolves decks/cards from the unified flashcard sources and provides the
//  mutations (save-from-question, flag, fetch-or-create SRS state).
//

import Foundation
import SwiftData

enum FlashcardLibrary {

    /// Resolve a card id to a unified item. Preference: user card → seed → question.
    static func resolve(id: String, content: ContentStore, userCards: [UserFlashcard]) -> FlashcardItem? {
        if let u = userCards.first(where: { $0.id == id }) { return FlashcardItem(user: u) }
        if let s = content.flashcardSeed(id: id) { return FlashcardItem(seed: s) }
        if let q = content.question(id: id) { return FlashcardItem(question: q) }
        return nil
    }

    /// Everything searchable: seed cards + user cards + all questions (as cards).
    static func searchable(content: ContentStore, userCards: [UserFlashcard]) -> [FlashcardItem] {
        let userIDs = Set(userCards.map(\.id))
        let seeds = content.flashcards.map(FlashcardItem.init(seed:))
        let users = userCards.map(FlashcardItem.init(user:))
        // Avoid double-listing a question that has been saved as a user card.
        let questions = content.questions
            .filter { !userIDs.contains($0.id) }
            .map(FlashcardItem.init(question:))
        return users + seeds + questions
    }

    /// Cards for a deck (curated by id, or smart by filter token).
    static func cards(for deck: Deck,
                      content: ContentStore,
                      userCards: [UserFlashcard],
                      states: [FlashcardState],
                      bookmarks: [Bookmark],
                      incorrectIDs: [String],
                      now: Date = Date()) -> [FlashcardItem] {
        switch deck.kind {
        case .curated:
            return (deck.cardIDs ?? []).compactMap { resolve(id: $0, content: content, userCards: userCards) }
        case .smart:
            switch deck.filter {
            case "mistakes":
                return incorrectIDs.compactMap { content.question(id: $0).map(FlashcardItem.init(question:)) }
            case "due":
                let dueIDs = states.filter { $0.dueDate <= now }.map(\.cardID)
                return dueIDs.compactMap { resolve(id: $0, content: content, userCards: userCards) }
            case "flagged":
                return states.filter { $0.isFlagged }.map(\.cardID)
                    .compactMap { resolve(id: $0, content: content, userCards: userCards) }
            case "bookmarked":
                return bookmarks.map(\.questionID)
                    .compactMap { content.question(id: $0).map(FlashcardItem.init(question:)) }
            default:
                return []
            }
        }
    }

    static func dueCount(states: [FlashcardState], now: Date = Date()) -> Int {
        states.filter { $0.dueDate <= now }.count
    }
}

enum FlashcardActions {
    /// Fetch the SRS state for a card, creating it (due today) if needed.
    @discardableResult
    static func state(for cardID: String, context: ModelContext) -> FlashcardState {
        let all = (try? context.fetch(FetchDescriptor<FlashcardState>())) ?? []
        if let existing = all.first(where: { $0.cardID == cardID }) { return existing }
        let created = FlashcardState(cardID: cardID)
        context.insert(created)
        return created
    }

    /// Save a question as a user flashcard (idempotent — uses the question id as the card id).
    static func saveQuestion(_ q: Question, context: ModelContext, existing: [UserFlashcard]) {
        guard !existing.contains(where: { $0.id == q.id }) else { return }
        let card = UserFlashcard(id: q.id,
                                 front: q.prompt,
                                 back: q.correctOption + "\n\n" + q.explanation,
                                 category: q.category,
                                 sourceQuestionID: q.id)
        context.insert(card)
        _ = state(for: q.id, context: context)
        try? context.save()
    }

    static func isSaved(_ questionID: String, in cards: [UserFlashcard]) -> Bool {
        cards.contains { $0.id == questionID }
    }

    static func toggleFlag(cardID: String, context: ModelContext) {
        let s = state(for: cardID, context: context)
        s.isFlagged.toggle()
        try? context.save()
    }

    static func grade(_ grade: SRSGrade, cardID: String, context: ModelContext) {
        let s = state(for: cardID, context: context)
        SRSScheduler.apply(grade, to: s)
        try? context.save()
    }

    /// Quietly record that a card was seen (no grading UI) so spaced repetition
    /// still schedules it forward and "Due Today" stays meaningful.
    static func markReviewed(cardID: String, context: ModelContext) {
        let s = state(for: cardID, context: context)
        SRSScheduler.apply(.good, to: s)
        try? context.save()
    }
}
