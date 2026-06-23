//
//  DiscoverCanadaPrepApp.swift
//  DiscoverCanadaPrep
//

import SwiftUI
import SwiftData

@main
struct DiscoverCanadaPrepApp: App {
    @State private var contentStore = ContentStore()
    @State private var subscriptions = SubscriptionManager()
    @State private var currentFacts = CurrentFactsService()
    private let modelContainer = AppEnvironment.makeModelContainer()
    #if DEBUG
    private let screenshotContainer = AppEnvironment.makeModelContainer(inMemory: true)
    #endif

    var body: some Scene {
        WindowGroup {
            content
                .environment(contentStore)
                .environment(currentFacts)
                .tint(DCColor.brandRed)
                .task { currentFacts.apply(to: contentStore) }
        }
        .modelContainer(activeContainer)
    }

    private var activeContainer: ModelContainer {
        #if DEBUG
        if ScreenshotHarness.isActive { return screenshotContainer }
        #endif
        return modelContainer
    }

    @ViewBuilder private var content: some View {
        #if DEBUG
        if ScreenshotHarness.isActive {
            ScreenshotHost()
                .environment(SubscriptionManager(previewSubscribed: true))
        } else {
            RootView().environment(subscriptions)
        }
        #else
        RootView().environment(subscriptions)
        #endif
    }
}
