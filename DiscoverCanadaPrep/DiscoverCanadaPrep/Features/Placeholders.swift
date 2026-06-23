//
//  Placeholders.swift
//  DiscoverCanadaPrep
//
//  Lightweight tab screens stood up in M1; deepened in later milestones
//  (Mock M3, Flashcards M4, Study M6).
//

import SwiftUI

struct MockExamHomeView: View {
    let settings: UserSettings
    @Environment(ContentStore.self) private var content
    @Environment(SubscriptionManager.self) private var sub
    @State private var activeConfig: QuizConfig?
    @State private var showPaywall = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: DCSpacing.lg) {
                    DCSectionHeader(title: "Mock Exam",
                                    subtitle: "A realistic, timed run-through in the official format.")
                    VStack(alignment: .leading, spacing: DCSpacing.sm) {
                        ruleRow("checklist", "\(settings.totalExamQuestions) questions")
                        ruleRow("checkmark.seal", "\(settings.passThreshold)/\(settings.totalExamQuestions) to pass (75%)")
                        ruleRow("timer", "\(settings.examDurationMinutes)-minute timer")
                        ruleRow("dice", "Randomized & topic-balanced")
                        ruleRow("eye.slash", "No feedback until the end — just like the real test")
                    }
                    .dcCard()
                    PrimaryButton(title: sub.isSubscribed ? "Start mock exam" : "Unlock mock exams",
                                  systemImage: sub.isSubscribed ? "play.fill" : "lock.fill") {
                        if sub.isSubscribed { startMock() } else { showPaywall = true }
                    }
                    Text("The timer keeps running even if you leave the app — just like the real exam.")
                        .font(.dcCaption).foregroundStyle(DCColor.onSurfaceSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(DCSpacing.md)
            }
            .background(DCColor.surfaceGrouped.ignoresSafeArea())
            .navigationTitle("Mock Exam")
            .fullScreenCover(item: $activeConfig) { config in
                QuizPlayerView(config: config)
            }
            .sheet(isPresented: $showPaywall) { PaywallView() }
        }
    }

    private func startMock() {
        var rng = SystemRandomNumberGenerator()
        let qs = QuizEngine.mock(count: settings.totalExamQuestions, from: content,
                                 province: settings.province, using: &rng)
        activeConfig = QuizConfig(mode: .mock, title: "Mock Exam",
                                  questions: qs, showsImmediateFeedback: false,
                                  isTimed: true, durationSeconds: settings.examDurationMinutes * 60,
                                  passThreshold: settings.passThreshold)
    }

    private func ruleRow(_ icon: String, _ text: String) -> some View {
        HStack(spacing: DCSpacing.md) {
            Image(systemName: icon).foregroundStyle(DCColor.brandRed).frame(width: 24)
            Text(text)
            Spacer()
        }
    }
}

