//
//  PreviewData.swift
//  DiscoverCanadaPrep
//
//  Sample content + in-memory containers for SwiftUI previews and tests.
//  DEBUG-only so it is stripped from release builds.
//

#if DEBUG
import Foundation
import SwiftData

enum PreviewData {
    @MainActor
    static func container(seedSettings: Bool = true, seedAttempts: Bool = false) -> ModelContainer {
        let container = AppEnvironment.makeModelContainer(inMemory: true)
        let context = container.mainContext
        if seedSettings {
            let settings = UserSettings(province: .on,
                                        testDate: Calendar.current.date(byAdding: .day, value: 12, to: Date()),
                                        hasCompletedOnboarding: true)
            context.insert(settings)
        }
        if seedAttempts {
            let a = QuizAttempt(mode: "mock")
            a.score = 17; a.total = 20; a.passed = true; a.durationSeconds = 540; a.finishedAt = Date()
            context.insert(a)
        }
        try? context.save()
        return container
    }
}

extension ContentBank {
    static var preview: ContentBank {
        ContentBank(
            version: 0,
            questions: [
                Question(id: "prev-gov-1", category: .government, type: .multipleChoice,
                         prompt: "What are the three parts of Parliament?",
                         options: ["The Sovereign, the Senate, and the House of Commons",
                                   "The PM, the Cabinet, and the Senate",
                                   "The Governor General, the Supreme Court, and the House of Commons",
                                   "The provinces, territories, and the federal government"],
                         correctIndex: 0,
                         explanation: "Parliament = the Sovereign (King), the Senate, and the House of Commons.",
                         source: SourceReference(chapter: "How Canadians Govern Themselves", section: "Parliament", pdfPage: 28),
                         difficulty: .easy, tags: ["parliament"]),
                Question(id: "prev-sym-1", category: .symbols, type: .trueFalse,
                         prompt: "The English and French versions of \"O Canada\" use the same words.",
                         options: ["True", "False"], correctIndex: 1,
                         explanation: "False — the French and English versions have different words; one is not a translation of the other.",
                         source: SourceReference(chapter: "Canadian Symbols", pdfPage: 38),
                         difficulty: .medium, isTimeSensitive: false, tags: ["anthem"]),
            ],
            flashcards: [
                FlashcardSeed(id: "prev-fc-1", category: .economyRegions,
                              front: "Capital of Ontario?", back: "Toronto",
                              source: SourceReference(chapter: "Economy & Regions")),
            ],
            decks: [
                Deck(id: "prev-deck-1", title: "Last 10 Minutes", subtitle: "Quick cram",
                     systemImage: "timer", kind: .curated, cardIDs: ["prev-fc-1"], filter: nil),
            ]
        )
    }
}
#endif
