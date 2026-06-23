//
//  OnboardingView.swift
//  DiscoverCanadaPrep
//
//  First-launch flow: welcome → province → optional test date → finish.
//  Writes a single UserSettings row and flips hasCompletedOnboarding.
//

import SwiftUI
import SwiftData

struct OnboardingView: View {
    var onComplete: () -> Void = {}
    @Environment(\.modelContext) private var modelContext
    @State private var step = 0
    @State private var province: Province = .on
    @State private var hasTestDate = false
    @State private var testDate = Calendar.current.date(byAdding: .day, value: 21, to: Date()) ?? Date()

    var body: some View {
        VStack(spacing: DCSpacing.lg) {
            Spacer(minLength: 0)
            TabView(selection: $step) {
                welcome.tag(0)
                provincePicker.tag(1)
                testDatePicker.tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .animation(.easeInOut, value: step)

            controls
        }
        .padding(DCSpacing.lg)
        .background(DCColor.surfaceGrouped.ignoresSafeArea())
    }

    private var welcome: some View {
        VStack(spacing: DCSpacing.md) {
            MapleLeafBadge(size: 84)
            Text("Pass your Canadian\nCitizenship Test")
                .font(.system(.largeTitle, design: .rounded).weight(.bold))
                .multilineTextAlignment(.center)
            Text("Practice quizzes, realistic timed mock exams, and smart flashcards — built straight from the official Discover Canada guide.")
                .font(.body)
                .foregroundStyle(DCColor.onSurfaceSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal)
    }

    private var provincePicker: some View {
        VStack(spacing: DCSpacing.md) {
            DCSectionHeader(title: "Where do you live?", subtitle: "We tailor the local & current-facts questions to your province or territory.")
            Picker("Province or territory", selection: $province) {
                ForEach(Province.allCases) { p in
                    Text(p.displayName).tag(p)
                }
            }
            .pickerStyle(.wheel)
            Text("Capital: \(province.capital)")
                .font(.dcCaption)
                .foregroundStyle(DCColor.onSurfaceSecondary)
        }
        .padding(.horizontal)
    }

    private var testDatePicker: some View {
        VStack(spacing: DCSpacing.md) {
            DCSectionHeader(title: "When is your test?", subtitle: "Optional — we'll show a countdown and keep you on track.")
            Toggle("I have a test date", isOn: $hasTestDate)
                .tint(DCColor.brandRed)
            if hasTestDate {
                DatePicker("Test date", selection: $testDate, in: Date()..., displayedComponents: .date)
                    .datePickerStyle(.graphical)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal)
    }

    private var controls: some View {
        VStack(spacing: DCSpacing.sm) {
            PrimaryButton(title: step < 2 ? "Continue" : "Start studying",
                          systemImage: step < 2 ? "arrow.right" : "checkmark") {
                if step < 2 {
                    withAnimation { step += 1 }
                } else {
                    finish()
                }
            }
            if step > 0 {
                Button("Back") { withAnimation { step -= 1 } }
                    .font(.subheadline)
                    .foregroundStyle(DCColor.onSurfaceSecondary)
            }
        }
    }

    private func finish() {
        let settings = UserSettings(
            province: province,
            testDate: hasTestDate ? Calendar.current.startOfDay(for: testDate) : nil,
            hasCompletedOnboarding: true
        )
        modelContext.insert(settings)
        try? modelContext.save()
        onComplete()
    }
}

#Preview {
    OnboardingView()
        .modelContainer(PreviewData.container(seedSettings: false))
}
