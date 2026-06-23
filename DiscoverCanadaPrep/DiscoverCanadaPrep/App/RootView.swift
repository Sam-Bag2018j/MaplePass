//
//  RootView.swift
//  DiscoverCanadaPrep
//
//  Decides between onboarding and the main tab interface based on stored settings.
//

import SwiftUI
import SwiftData

struct RootView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var settings: UserSettings?

    var body: some View {
        Group {
            if let settings, settings.hasCompletedOnboarding {
                MainTabView(settings: settings)
            } else {
                OnboardingView(onComplete: reload)
            }
        }
        .onAppear(perform: reload)
    }

    private func reload() {
        settings = modelContext.fetchAll(UserSettings.self).first
    }
}

struct MainTabView: View {
    let settings: UserSettings

    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") {
                HomeView(settings: settings)
            }
            Tab("Practice", systemImage: "rectangle.stack") {
                PracticeView(settings: settings)
            }
            Tab("Mock Exam", systemImage: "checklist") {
                MockExamHomeView(settings: settings)
            }
            Tab("Cards", systemImage: "menucard") {
                FlashcardsHomeView()
            }
            Tab("Study", systemImage: "book") {
                StudyHomeView(settings: settings)
            }
        }
        .preferredColorScheme(dcColorScheme(settings.themePreferenceRaw))
    }
}

#Preview {
    RootView()
        .environment(ContentStore(bank: .preview))
        .environment(SubscriptionManager())
        .environment(CurrentFactsService())
        .modelContainer(PreviewData.container())
}
