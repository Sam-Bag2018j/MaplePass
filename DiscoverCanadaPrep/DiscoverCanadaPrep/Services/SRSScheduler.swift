//
//  SRSScheduler.swift
//  DiscoverCanadaPrep
//
//  Spaced-repetition scheduling (SM-2 variant). Pure logic over FlashcardState.
//

import Foundation

enum SRSGrade: String, CaseIterable {
    case again, hard, good, easy

    var quality: Int {            // SM-2 quality 0–5
        switch self {
        case .again: return 1
        case .hard:  return 3
        case .good:  return 4
        case .easy:  return 5
        }
    }

    var title: String { rawValue.capitalized }
    var tint: String { self == .again ? "incorrect" : (self == .easy ? "correct" : "neutral") }
}

enum SRSScheduler {
    /// Apply a review grade to a card's scheduling state.
    static func apply(_ grade: SRSGrade, to s: FlashcardState, now: Date = Date()) {
        let q = grade.quality
        if q < 3 {
            s.repetitions = 0
            s.intervalDays = 0                 // resurface in the same session / today
        } else {
            switch s.repetitions {
            case 0: s.intervalDays = 1
            case 1: s.intervalDays = 6
            default: s.intervalDays = Int((Double(s.intervalDays) * s.easeFactor).rounded())
            }
            s.repetitions += 1
        }
        let delta = 0.1 - Double(5 - q) * (0.08 + Double(5 - q) * 0.02)
        s.easeFactor = max(1.3, s.easeFactor + delta)
        s.lastReviewed = now
        let day = Calendar.current.startOfDay(for: now)
        s.dueDate = Calendar.current.date(byAdding: .day, value: max(0, s.intervalDays), to: day) ?? now
    }

    static func isDue(_ s: FlashcardState, now: Date = Date()) -> Bool {
        s.dueDate <= now
    }
}
