//
//  FlashcardItem.swift
//  DiscoverCanadaPrep
//
//  A unified, reviewable flashcard. It can originate from a shipped seed card,
//  a user-created card, or a question the user saved — all reviewed by the same
//  SRS engine via the stable `id` (which doubles as FlashcardState.cardID).
//

import Foundation

struct FlashcardItem: Identifiable, Hashable {
    enum Origin { case seed, user, question }

    let id: String
    let front: String
    let back: String
    let context: String?
    let category: Category
    let source: SourceReference?
    let origin: Origin

    init(seed: FlashcardSeed) {
        id = seed.id; front = seed.front; back = seed.back
        context = seed.context
        category = seed.category; source = seed.source; origin = .seed
    }

    init(user: UserFlashcard) {
        id = user.id; front = user.front; back = user.back
        context = nil
        category = user.category; source = nil; origin = .user
    }

    init(question: Question) {
        id = question.id
        front = question.prompt
        back = question.correctOption + "\n\n" + question.explanation
        context = question.context
        category = question.category
        source = question.source
        origin = .question
    }
}
