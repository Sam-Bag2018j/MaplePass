//
//  QuestionComponents.swift
//  DiscoverCanadaPrep
//
//  Components used by the quiz player and review screens.
//

import SwiftUI

// MARK: - Progress bar

struct QuizProgressBar: View {
    let current: Int   // 1-based
    let total: Int
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(DCColor.brandRed.opacity(0.15))
                Capsule().fill(DCColor.brandRed)
                    .frame(width: geo.size.width * progress)
                    .animation(.easeInOut(duration: 0.25), value: current)
            }
        }
        .frame(height: 6)
        .accessibilityLabel("Question \(current) of \(total)")
    }
    private var progress: CGFloat {
        total > 0 ? CGFloat(current) / CGFloat(total) : 0
    }
}

// MARK: - Context note ("more from the guide")

struct ContextNote: View {
    let text: String

    /// Label, icon and colour adapt to the content so the note always fits.
    private var style: (label: String, icon: String, color: Color) {
        let t = text.lowercased()
        if t.contains("don't confuse") || t.contains("don’t confuse")
            || t.contains("do not confuse") || t.contains("not to be confused")
            || t.contains("mix-up") || t.contains("mix up") {
            return ("Don't confuse", "exclamationmark.triangle.fill", DCColor.incorrect)
        }
        if t.contains("keep in mind") || t.contains("remember that") || t.contains("watch out") {
            return ("Keep in mind", "pin.fill", DCColor.brandRed)
        }
        return ("Good to know", "lightbulb.fill", DCColor.warning)
    }

    var body: some View {
        let s = style
        HStack(alignment: .top, spacing: DCSpacing.sm) {
            Image(systemName: s.icon)
                .foregroundStyle(s.color)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(s.label).font(.dcCaption.weight(.bold)).foregroundStyle(s.color)
                Text(text).font(.dcCaption).foregroundStyle(DCColor.onSurface)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(DCSpacing.sm)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(s.color.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(s.label). \(text)")
    }
}

// MARK: - Timer badge

struct TimerBadge: View {
    let remaining: Int
    private var warning: Bool { remaining <= 60 }
    private var timeString: String { String(format: "%d:%02d", remaining / 60, remaining % 60) }
    var body: some View {
        Label(timeString, systemImage: "timer")
            .font(.dcCaption.weight(.bold).monospacedDigit())
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(warning ? DCColor.incorrect.opacity(0.15) : DCColor.surfaceElevated, in: Capsule())
            .foregroundStyle(warning ? DCColor.incorrect : DCColor.onSurface)
            .accessibilityLabel("\(remaining / 60) minutes \(remaining % 60) seconds remaining")
    }
}

// MARK: - Answer option

enum AnswerOptionState {
    case unselected
    case selected
    case correct
    case incorrect
}

struct AnswerOptionRow: View {
    let text: String
    let letter: String
    let state: AnswerOptionState
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: DCSpacing.md) {
                ZStack {
                    Circle().fill(badgeColor.opacity(0.15)).frame(width: 30, height: 30)
                    Group {
                        switch state {
                        case .correct: Image(systemName: "checkmark")
                        case .incorrect: Image(systemName: "xmark")
                        default: Text(letter).font(.dcCaption.weight(.bold))
                        }
                    }
                    .foregroundStyle(badgeColor)
                }
                Text(text)
                    .font(.dcOption)
                    .foregroundStyle(DCColor.onSurface)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .multilineTextAlignment(.leading)
            }
            .padding(DCSpacing.md)
            .background(background, in: RoundedRectangle(cornerRadius: DCSpacing.optionRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: DCSpacing.optionRadius, style: .continuous)
                    .stroke(borderColor, lineWidth: state == .unselected ? 1 : 2)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(letter). \(text)")
        .accessibilityValue(accessibilityValue)
    }

    private var badgeColor: Color {
        switch state {
        case .unselected: return DCColor.onSurfaceSecondary
        case .selected: return DCColor.brandRed
        case .correct: return DCColor.correct
        case .incorrect: return DCColor.incorrect
        }
    }
    private var background: Color {
        switch state {
        case .unselected: return DCColor.surfaceElevated
        case .selected: return DCColor.redWash
        case .correct: return DCColor.correct.opacity(0.12)
        case .incorrect: return DCColor.incorrect.opacity(0.12)
        }
    }
    private var borderColor: Color {
        switch state {
        case .unselected: return DCColor.separator
        case .selected: return DCColor.brandRed
        case .correct: return DCColor.correct
        case .incorrect: return DCColor.incorrect
        }
    }
    private var accessibilityValue: String {
        switch state {
        case .unselected: return ""
        case .selected: return "selected"
        case .correct: return "correct answer"
        case .incorrect: return "your answer, incorrect"
        }
    }
}

// MARK: - Question prompt card

struct QuestionCard: View {
    let question: Question
    var isBookmarked: Bool
    var onBookmark: (() -> Void)?
    var onReadAloud: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: DCSpacing.md) {
            HStack {
                CategoryChip(category: question.category)
                if question.isTimeSensitive {
                    Label("Current fact", systemImage: "clock.badge.exclamationmark")
                        .font(.dcCaption)
                        .foregroundStyle(DCColor.warning)
                }
                Spacer()
                if let onReadAloud {
                    Button(action: onReadAloud) {
                        Image(systemName: "speaker.wave.2")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(DCColor.onSurfaceSecondary)
                    .accessibilityLabel("Read question aloud")
                }
                if let onBookmark {
                    Button(action: onBookmark) {
                        Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(DCColor.brandRed)
                    .accessibilityLabel(isBookmarked ? "Remove bookmark" : "Bookmark question")
                }
            }
            Text(question.prompt)
                .font(.dcPrompt)
                .foregroundStyle(DCColor.onSurface)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
