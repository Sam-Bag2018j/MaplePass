//
//  UserModels.swift
//  DiscoverCanadaPrep
//
//  SwiftData models for USER STATE ONLY. Static content (questions, decks) is
//  never stored here — these records reference questions/cards by string id.
//

import Foundation
import SwiftData

/// Per-user preferences and onboarding state. A single row is created on first launch.
@Model
final class UserSettings {
    var provinceRaw: String
    var examDurationMinutes: Int
    var passThreshold: Int
    var totalExamQuestions: Int
    var testDate: Date?
    var themePreferenceRaw: String     // "system" | "light" | "dark"
    var remindersEnabled: Bool
    var reminderHour: Int
    var readAloudEnabled: Bool
    var preferSimpleLanguage: Bool
    var hasCompletedOnboarding: Bool
    var dailyGoal: Int
    var createdAt: Date
    /// Set once we've asked for an App Store rating (after the first passed mock).
    var hasRequestedReview: Bool = false

    init(province: Province = .on,
         examDurationMinutes: Int = 45,
         passThreshold: Int = 15,
         totalExamQuestions: Int = 20,
         testDate: Date? = nil,
         themePreference: String = "system",
         remindersEnabled: Bool = false,
         reminderHour: Int = 19,
         readAloudEnabled: Bool = false,
         preferSimpleLanguage: Bool = false,
         hasCompletedOnboarding: Bool = false,
         dailyGoal: Int = 10) {
        self.provinceRaw = province.rawValue
        self.examDurationMinutes = examDurationMinutes
        self.passThreshold = passThreshold
        self.totalExamQuestions = totalExamQuestions
        self.testDate = testDate
        self.themePreferenceRaw = themePreference
        self.remindersEnabled = remindersEnabled
        self.reminderHour = reminderHour
        self.readAloudEnabled = readAloudEnabled
        self.preferSimpleLanguage = preferSimpleLanguage
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.dailyGoal = dailyGoal
        self.createdAt = Date()
    }

    var province: Province {
        get { Province(rawValue: provinceRaw) ?? .on }
        set { provinceRaw = newValue.rawValue }
    }
}

/// One completed (or in-progress) quiz / mock-exam session.
@Model
final class QuizAttempt {
    var id: UUID
    var mode: String                   // "practice" | "category" | "mock" | "drill"
    var categoryRaw: String?
    var setID: String?                 // non-nil for a Practice Set / Part attempt
    var startedAt: Date
    var finishedAt: Date?
    var durationSeconds: Int
    var score: Int
    var total: Int
    var passed: Bool

    @Relationship(deleteRule: .cascade, inverse: \QuestionResult.attempt)
    var results: [QuestionResult] = []

    init(mode: String, category: Category? = nil, startedAt: Date = Date()) {
        self.id = UUID()
        self.mode = mode
        self.categoryRaw = category?.rawValue
        self.startedAt = startedAt
        self.durationSeconds = 0
        self.score = 0
        self.total = 0
        self.passed = false
    }

    var category: Category? {
        get { categoryRaw.flatMap(Category.init(rawValue:)) }
        set { categoryRaw = newValue?.rawValue }
    }

    var percentage: Double {
        total > 0 ? Double(score) / Double(total) : 0
    }
}

/// The user's answer to a single question within an attempt.
@Model
final class QuestionResult {
    var questionID: String
    var categoryRaw: String
    var selectedIndex: Int?
    var correctIndex: Int
    var wasCorrect: Bool
    var timeSpentSeconds: Int
    var attempt: QuizAttempt?

    init(questionID: String, category: Category, selectedIndex: Int?,
         correctIndex: Int, timeSpentSeconds: Int = 0) {
        self.questionID = questionID
        self.categoryRaw = category.rawValue
        self.selectedIndex = selectedIndex
        self.correctIndex = correctIndex
        self.wasCorrect = selectedIndex == correctIndex
        self.timeSpentSeconds = timeSpentSeconds
    }

    var category: Category { Category(rawValue: categoryRaw) ?? .history }
}

/// Spaced-repetition (SM-2) scheduling state for one flashcard.
/// `cardID` may reference a FlashcardSeed.id, a UserFlashcard.id, or a Question.id.
@Model
final class FlashcardState {
    @Attribute(.unique) var cardID: String
    var easeFactor: Double
    var intervalDays: Int
    var repetitions: Int
    var dueDate: Date
    var lastReviewed: Date?
    var isFlagged: Bool

    init(cardID: String, dueDate: Date = Date()) {
        self.cardID = cardID
        self.easeFactor = 2.5
        self.intervalDays = 0
        self.repetitions = 0
        self.dueDate = dueDate
        self.lastReviewed = nil
        self.isFlagged = false
    }
}

/// A flashcard the user created — usually saved from a missed question.
@Model
final class UserFlashcard {
    @Attribute(.unique) var id: String
    var front: String
    var back: String
    var categoryRaw: String
    var sourceQuestionID: String?
    var createdAt: Date

    init(id: String = UUID().uuidString, front: String, back: String,
         category: Category, sourceQuestionID: String? = nil) {
        self.id = id
        self.front = front
        self.back = back
        self.categoryRaw = category.rawValue
        self.sourceQuestionID = sourceQuestionID
        self.createdAt = Date()
    }

    var category: Category { Category(rawValue: categoryRaw) ?? .history }
}

/// A persisted checkbox (used by the Study Tracker and Exam-Day Checklist).
@Model
final class Checkmark {
    @Attribute(.unique) var key: String
    var done: Bool

    init(key: String, done: Bool = false) {
        self.key = key
        self.done = done
    }
}

/// A bookmarked question for later review.
@Model
final class Bookmark {
    @Attribute(.unique) var questionID: String
    var createdAt: Date
    var note: String?

    init(questionID: String, note: String? = nil) {
        self.questionID = questionID
        self.createdAt = Date()
        self.note = note
    }
}
