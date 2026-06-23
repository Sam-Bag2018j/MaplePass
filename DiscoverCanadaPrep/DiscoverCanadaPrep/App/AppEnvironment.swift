//
//  AppEnvironment.swift
//  DiscoverCanadaPrep
//
//  SwiftData schema + model container factory shared by the app, previews,
//  and tests.
//

import Foundation
import SwiftData

enum AppEnvironment {
    /// The SwiftData schema for all USER-state models.
    static var schema: Schema {
        Schema([
            UserSettings.self,
            QuizAttempt.self,
            QuestionResult.self,
            FlashcardState.self,
            UserFlashcard.self,
            Bookmark.self,
            Checkmark.self,
        ])
    }

    static func makeModelContainer(inMemory: Bool = false) -> ModelContainer {
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }
}
