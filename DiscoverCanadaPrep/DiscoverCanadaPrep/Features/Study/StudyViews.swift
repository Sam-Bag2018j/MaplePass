//
//  StudyViews.swift
//  DiscoverCanadaPrep
//
//  The Study tab: an organized, skimmable version of the official guide.
//  Chapters → bite-size sections with "Did you know?" notes, a link into the
//  bundled PDF, and "Practice this chapter".
//

import SwiftUI

// MARK: - Study home (chapter list + search)

struct StudyHomeView: View {
    let settings: UserSettings
    @Environment(ContentStore.self) private var content
    @Environment(SubscriptionManager.self) private var sub
    @State private var search = ""
    @State private var showPaywall = false

    private let freeChapterID = "rightsResponsibilities"

    private func canOpen(_ chapter: StudyChapter) -> Bool {
        sub.isSubscribed || chapter.id == freeChapterID
    }

    private var matches: [(StudyChapter, StudySection)] {
        let q = search.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return [] }
        return content.studyChapters.flatMap { ch in
            ch.sections
                .filter { s in
                    s.title.lowercased().contains(q)
                    || s.points.contains { $0.lowercased().contains(q) }
                    || (s.didYouKnow?.lowercased().contains(q) ?? false)
                }
                .map { (ch, $0) }
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if search.isEmpty {
                    Section("Quick prep") {
                        NavigationLink { MnemonicsView() } label: {
                            prepRow("Memory hooks & mnemonics", "Tricks to lock in capitals, lists & dates", "brain.head.profile")
                        }
                        NavigationLink { ConfusionsView() } label: {
                            prepRow("Don't confuse these", "Look-alike pairs people mix up", "arrow.triangle.2.circlepath")
                        }
                        NavigationLink { CurrentFactsView(settings: settings) } label: {
                            prepRow("Your current facts", "PM, Premier, mayor… for \(settings.province.displayName)", "person.text.rectangle")
                        }
                        NavigationLink {
                            CramListView(title: "1-Hour Cram", subtitle: "The must-knows",
                                         systemImage: "bolt.fill", items: content.aids?.cram1Hour ?? [])
                        } label: { prepRow("1-hour cram", "Everything essential, fast", "bolt.fill") }
                        NavigationLink {
                            CramListView(title: "Last 10 Minutes", subtitle: "One final glance before you go in",
                                         systemImage: "timer", items: content.aids?.last10Minutes ?? [])
                        } label: { prepRow("Last 10 minutes", "Ten things to skim right before", "timer") }
                        NavigationLink {
                            ChecklistView(title: "Study Tracker", keyPrefix: "tracker",
                                          items: content.aids?.studyTrackerTopics ?? [])
                        } label: { prepRow("Study tracker", "Check off topics as you master them", "checklist") }
                        NavigationLink {
                            ChecklistView(title: "Exam-Day Checklist", keyPrefix: "examday",
                                          items: content.aids?.examDayChecklist ?? [],
                                          tips: content.aids?.finalTips ?? [])
                        } label: { prepRow("Exam-day checklist & tips", "What to bring + final tips", "calendar.badge.checkmark") }
                    }
                    Section {
                        ForEach(content.studyChapters) { chapter in
                            chapterRow(chapter)
                        }
                    } header: {
                        Text("Study guide")
                    } footer: {
                        Text("Tap a chapter for a quick, skimmable summary, then dive into the official guide or practice questions.")
                    }
                } else {
                    ForEach(matches, id: \.1.id) { ch, section in
                        if canOpen(ch) {
                            NavigationLink(value: ch) {
                                searchRow(section: section, chapter: ch)
                            }
                        } else {
                            Button { showPaywall = true } label: { searchRow(section: section, chapter: ch, locked: true) }
                        }
                    }
                }
            }
            .navigationTitle("Study")
            .searchable(text: $search, prompt: "Search the study guide")
            .navigationDestination(for: StudyChapter.self) { chapter in
                StudyChapterView(chapter: chapter, settings: settings)
            }
            .sheet(isPresented: $showPaywall) { PaywallView() }
        }
    }

    private func prepRow(_ title: String, _ subtitle: String, _ icon: String) -> some View {
        HStack(spacing: DCSpacing.md) {
            Image(systemName: icon)
                .font(.headline)
                .foregroundStyle(DCColor.brandRed)
                .frame(width: 30)
            VStack(alignment: .leading) {
                Text(title).foregroundStyle(DCColor.onSurface)
                Text(subtitle).font(.dcCaption).foregroundStyle(DCColor.onSurfaceSecondary)
            }
        }
    }

    @ViewBuilder
    private func chapterRow(_ chapter: StudyChapter) -> some View {
        if canOpen(chapter) {
            NavigationLink(value: chapter) { chapterLabel(chapter) }
        } else {
            Button { showPaywall = true } label: { chapterLabel(chapter, locked: true) }
        }
    }

    private func chapterLabel(_ chapter: StudyChapter, locked: Bool = false) -> some View {
        HStack(spacing: DCSpacing.md) {
            Image(systemName: chapter.systemImage)
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(DCColor.brandRed, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading) {
                Text(chapter.title).foregroundStyle(DCColor.onSurface)
                Text(chapter.subtitle).font(.dcCaption).foregroundStyle(DCColor.onSurfaceSecondary)
            }
            Spacer()
            if locked { Image(systemName: "lock.fill").font(.caption2).foregroundStyle(DCColor.brandRed) }
        }
    }

    private func searchRow(section: StudySection, chapter: StudyChapter, locked: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(section.title).font(.subheadline.weight(.semibold)).foregroundStyle(DCColor.onSurface)
            Text(chapter.title).font(.dcCaption).foregroundStyle(DCColor.onSurfaceSecondary)
        }
    }
}

// MARK: - Chapter detail

struct StudyChapterView: View {
    let chapter: StudyChapter
    let settings: UserSettings
    @Environment(ContentStore.self) private var content
    @Environment(SubscriptionManager.self) private var sub
    @State private var activeConfig: QuizConfig?
    @State private var showPaywall = false
    @State private var showPDF = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DCSpacing.md) {
                ForEach(chapter.sections) { section in
                    StudySectionCard(section: section)
                }
                if let category = chapter.category {
                    PrimaryButton(title: "Practice this chapter", systemImage: "rectangle.stack") {
                        practice(category)
                    }
                    .padding(.top, DCSpacing.sm)
                }
                GhostButton(title: "Open this chapter in the official guide", systemImage: "doc.richtext") {
                    showPDF = true
                }
            }
            .padding(DCSpacing.md)
        }
        .background(DCColor.surfaceGrouped.ignoresSafeArea())
        .navigationTitle(chapter.title)
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(item: $activeConfig) { QuizPlayerView(config: $0) }
        .sheet(isPresented: $showPaywall) { PaywallView() }
        .sheet(isPresented: $showPDF) { DiscoverCanadaPDFView(page: chapter.pdfPage) }
    }

    private func practice(_ category: Category) {
        guard sub.isSubscribed else { showPaywall = true; return }
        var rng = SystemRandomNumberGenerator()
        let qs = QuizEngine.category(category, count: 10, from: content,
                                     province: settings.province, using: &rng)
        activeConfig = QuizConfig(mode: .category, title: category.shortName,
                                  questions: qs, showsImmediateFeedback: true,
                                  isTimed: false, durationSeconds: nil, passThreshold: nil)
    }
}

// MARK: - Section card

struct StudySectionCard: View {
    let section: StudySection
    @State private var showPDF = false

    var body: some View {
        VStack(alignment: .leading, spacing: DCSpacing.sm) {
            Text(section.title).font(.dcHeadline)
            ForEach(section.points, id: \.self) { point in
                HStack(alignment: .top, spacing: DCSpacing.sm) {
                    Image(systemName: "circle.fill")
                        .font(.system(size: 5))
                        .foregroundStyle(DCColor.brandRed)
                        .padding(.top, 7)
                    Text(point)
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if let didYouKnow = section.didYouKnow, !didYouKnow.isEmpty {
                ContextNote(text: didYouKnow)
            }
            if let page = section.pdfPage {
                Button {
                    showPDF = true
                } label: {
                    Label("Read in the official guide (p.\(page))", systemImage: "doc.richtext")
                        .font(.dcCaption.weight(.semibold))
                }
                .tint(DCColor.brandRed)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dcCard()
        .sheet(isPresented: $showPDF) { DiscoverCanadaPDFView(page: section.pdfPage) }
    }
}

// MARK: - Topic sheet (opened from an answer's "Study this topic" link)

struct StudyTopicSheet: View {
    let chapter: StudyChapter
    var focusSectionID: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: DCSpacing.md) {
                        ForEach(chapter.sections) { section in
                            StudySectionCard(section: section).id(section.id)
                        }
                    }
                    .padding(DCSpacing.md)
                }
                .onAppear {
                    if let focus = focusSectionID {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                            withAnimation { proxy.scrollTo(focus, anchor: .top) }
                        }
                    }
                }
            }
            .background(DCColor.surfaceGrouped.ignoresSafeArea())
            .navigationTitle(chapter.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Done") { dismiss() } } }
        }
    }
}
