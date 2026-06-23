//
//  SettingsView.swift
//  DiscoverCanadaPrep
//

import SwiftUI
import SwiftData

struct SettingsView: View {
    @Bindable var settings: UserSettings
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(SubscriptionManager.self) private var sub
    @Environment(CurrentFactsService.self) private var currentFacts
    @State private var showPaywall = false

    private var appVersion: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(v) (\(b))"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Your test") {
                    Picker("Province / territory", selection: Binding(
                        get: { settings.province },
                        set: { settings.province = $0 }
                    )) {
                        ForEach(Province.allCases) { Text($0.displayName).tag($0) }
                    }
                    Picker("Exam length", selection: $settings.examDurationMinutes) {
                        Text("45 min (online)").tag(45)
                        Text("30 min (in person)").tag(30)
                    }
                    Toggle("I have a test date", isOn: Binding(
                        get: { settings.testDate != nil },
                        set: { settings.testDate = $0 ? (settings.testDate ?? Date()) : nil }
                    ))
                    if settings.testDate != nil {
                        DatePicker("Test date",
                                   selection: Binding(get: { settings.testDate ?? Date() },
                                                      set: { settings.testDate = $0 }),
                                   in: Date()..., displayedComponents: .date)
                    }
                }

                Section("Studying") {
                    Stepper("Daily goal: \(settings.dailyGoal) questions",
                            value: $settings.dailyGoal, in: 5...50, step: 5)
                    Toggle("Read questions aloud", isOn: $settings.readAloudEnabled)
                    Toggle("Simple-language explanations", isOn: $settings.preferSimpleLanguage)
                }

                Section("Reminders") {
                    Toggle("Daily study reminder", isOn: $settings.remindersEnabled)
                    if settings.remindersEnabled {
                        Stepper("At \(settings.reminderHour):00", value: $settings.reminderHour, in: 6...22)
                    }
                }

                Section("Appearance") {
                    Picker("Theme", selection: $settings.themePreferenceRaw) {
                        Text("System").tag("system")
                        Text("Light").tag("light")
                        Text("Dark").tag("dark")
                    }
                }

                Section("Subscription") {
                    HStack {
                        Text("Status")
                        Spacer()
                        Text(sub.isSubscribed ? "Premium" : "Free")
                            .foregroundStyle(sub.isSubscribed ? DCColor.correct : DCColor.onSurfaceSecondary)
                    }
                    if !sub.isSubscribed {
                        Button("Go Premium") { showPaywall = true }
                            .tint(DCColor.brandRed)
                    }
                    Button("Restore purchases") { Task { await sub.restore() } }
                    if sub.isSubscribed {
                        Link("Manage subscription",
                             destination: URL(string: "https://apps.apple.com/account/subscriptions")!)
                    }
                }

                Section {
                    if let asOf = currentFacts.asOf {
                        HStack {
                            Text("Current facts as of")
                            Spacer()
                            Text(asOf, style: .date).foregroundStyle(DCColor.onSurfaceSecondary)
                        }
                    }
                    HStack {
                        Text("Today the app is using")
                        Spacer()
                        Text("\(currentFacts.appliedCount) live answers").foregroundStyle(DCColor.onSurfaceSecondary)
                    }
                } header: {
                    Text("Up-to-date answers")
                } footer: {
                    Text("Time-sensitive answers (Prime Minister, Governor General, premier, mayor, party in power…) are built into the app and work fully offline — no internet needed. Each is tagged with the date it took effect, so the app shows the right answer for today's date automatically, and they refresh with each app update.")
                }

                Section {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text(appVersion).foregroundStyle(DCColor.onSurfaceSecondary)
                    }
                } header: {
                    Text("About")
                } footer: {
                    Text("MaplePass is an independent study aid. It is not affiliated with, endorsed by, or connected to the Government of Canada or Immigration, Refugees and Citizenship Canada (IRCC). Study content is distilled from the public guide Discover Canada: The Rights and Responsibilities of Citizenship. Always confirm current rules and office-holders at canada.ca.")
                        .font(.dcCaption)
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .onChange(of: settings.remindersEnabled) { _, isOn in
                if isOn {
                    Task {
                        let granted = await ReminderService.enable(hour: settings.reminderHour)
                        if !granted { settings.remindersEnabled = false }
                    }
                } else {
                    ReminderService.cancel()
                }
            }
            .onChange(of: settings.reminderHour) { _, hour in
                if settings.remindersEnabled { ReminderService.schedule(hour: hour) }
            }
        }
    }
}
