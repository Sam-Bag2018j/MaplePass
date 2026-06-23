//
//  StudyAidViews.swift
//  DiscoverCanadaPrep
//
//  Quick-prep tools: mnemonics, "don't confuse" pairs, personalized current
//  facts, cram lists, an interactive study tracker, and an exam-day checklist.
//

import SwiftUI
import SwiftData

// MARK: - Memory hooks & mnemonics

struct MnemonicsView: View {
    @Environment(ContentStore.self) private var content
    var body: some View {
        List {
            ForEach(content.aids?.mnemonics ?? []) { group in
                Section(group.title) {
                    ForEach(group.items, id: \.hook) { item in
                        VStack(alignment: .leading, spacing: 2) {
                            Text("“\(item.hook)”")
                                .font(.subheadline.weight(.semibold))
                            Text(item.note)
                                .font(.dcCaption)
                                .foregroundStyle(DCColor.onSurfaceSecondary)
                        }
                        .padding(.vertical, 2)
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
        .navigationTitle("Memory Hooks")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Don't confuse these

struct ConfusionsView: View {
    @Environment(ContentStore.self) private var content
    var body: some View {
        ScrollView {
            VStack(spacing: DCSpacing.md) {
                ForEach(content.aids?.confusions ?? []) { pair in
                    VStack(spacing: DCSpacing.sm) {
                        Text(pair.left)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .font(.subheadline)
                        HStack {
                            Text("vs")
                                .font(.dcCaption.weight(.bold))
                                .padding(.horizontal, 8).padding(.vertical, 2)
                                .background(DCColor.redWash, in: Capsule())
                                .foregroundStyle(DCColor.brandRedDark)
                            Spacer()
                        }
                        Text(pair.right)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .font(.subheadline)
                    }
                    .dcCard()
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(DCSpacing.md)
        }
        .background(DCColor.surfaceGrouped.ignoresSafeArea())
        .navigationTitle("Don't Confuse These")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Current facts (personalized, filled in)

struct CurrentFactsView: View {
    let settings: UserSettings
    @Environment(ContentStore.self) private var content

    private var facts: [Question] { content.currentFacts(forProvince: settings.province) }

    var body: some View {
        List {
            Section {
                ForEach(facts) { q in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(q.prompt)
                            .font(.dcCaption)
                            .foregroundStyle(DCColor.onSurfaceSecondary)
                        Text(q.correctOption)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(DCColor.onSurface)
                    }
                    .padding(.vertical, 2)
                    .accessibilityElement(children: .combine)
                }
            } header: {
                Text("\(settings.province.displayName) — as of today")
            } footer: {
                Text("These are built in and work offline. They update by date and with each app update — confirm office-holders close to your test date.")
            }
        }
        .navigationTitle("Your Current Facts")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Cram / Last 10 minutes

struct CramListView: View {
    let title: String
    let subtitle: String
    let systemImage: String
    let items: [String]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DCSpacing.md) {
                DCSectionHeader(title: title, subtitle: subtitle)
                VStack(alignment: .leading, spacing: DCSpacing.sm) {
                    ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                        HStack(alignment: .top, spacing: DCSpacing.sm) {
                            Image(systemName: systemImage)
                                .font(.caption)
                                .foregroundStyle(DCColor.brandRed)
                                .padding(.top, 3)
                            Text(item)
                                .font(.subheadline)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .dcCard()
            }
            .padding(DCSpacing.md)
        }
        .background(DCColor.surfaceGrouped.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Interactive checklist (study tracker + exam-day)

struct ChecklistView: View {
    let title: String
    let keyPrefix: String
    let items: [String]
    var tips: [String] = []

    @Environment(\.modelContext) private var modelContext
    @State private var done: Set<String> = []

    private func key(_ index: Int) -> String { "\(keyPrefix).\(index)" }
    private var completedCount: Int { items.indices.filter { done.contains(key($0)) }.count }

    private func load() {
        done = Set(modelContext.fetchAll(Checkmark.self).filter { $0.done }.map(\.key))
    }

    private func toggle(_ k: String) {
        let all = modelContext.fetchAll(Checkmark.self)
        if let existing = all.first(where: { $0.key == k }) {
            existing.done.toggle()
        } else {
            modelContext.insert(Checkmark(key: k, done: true))
        }
        try? modelContext.save()
        load()
    }

    var body: some View {
        List {
            Section {
                ForEach(items.indices, id: \.self) { i in
                    let k = key(i)
                    let isDone = done.contains(k)
                    Button { toggle(k) } label: {
                        HStack(spacing: DCSpacing.md) {
                            Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(isDone ? DCColor.correct : DCColor.onSurfaceSecondary)
                            Text(items[i])
                                .strikethrough(isDone, color: DCColor.onSurfaceSecondary)
                                .foregroundStyle(isDone ? DCColor.onSurfaceSecondary : DCColor.onSurface)
                            Spacer()
                        }
                    }
                    .accessibilityValue(isDone ? "checked" : "not checked")
                }
            } header: {
                Text("\(completedCount) of \(items.count) done")
            }

            if !tips.isEmpty {
                Section("Final tips") {
                    ForEach(tips, id: \.self) { tip in
                        Label(tip, systemImage: "lightbulb")
                            .font(.subheadline)
                    }
                }
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: load)
    }
}
