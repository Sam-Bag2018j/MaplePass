//
//  SourceLinksView.swift
//  DiscoverCanadaPrep
//
//  "Review the source" affordance under an answer/flashcard. Opens the in-app
//  Study chapter and/or the bundled official PDF at the right page. Manages its
//  own sheets so it works from any context (quiz, results, flashcards).
//

import SwiftUI

struct SourceLinksView: View {
    let source: SourceReference
    @Environment(ContentStore.self) private var content
    @State private var showPDF = false
    @State private var showStudy = false

    private var studyChapter: StudyChapter? { content.studyChapter(titled: source.chapter) }
    private var label: String { source.section.map { "\(source.chapter) · \($0)" } ?? source.chapter }

    var body: some View {
        VStack(alignment: .leading, spacing: DCSpacing.xs) {
            Label(label, systemImage: "book.closed")
                .font(.dcCaption)
                .foregroundStyle(DCColor.onSurfaceSecondary)

            HStack(spacing: DCSpacing.md) {
                if studyChapter != nil {
                    Button { showStudy = true } label: {
                        Label("Study this topic", systemImage: "text.book.closed")
                    }
                }
                if let page = source.pdfPage {
                    Button { showPDF = true } label: {
                        Label("Official guide p.\(page)", systemImage: "doc.richtext")
                    }
                }
            }
            .font(.dcCaption.weight(.semibold))
            .tint(DCColor.brandRed)
        }
        .padding(.top, DCSpacing.xs)
        .sheet(isPresented: $showPDF) { DiscoverCanadaPDFView(page: source.pdfPage) }
        .sheet(isPresented: $showStudy) {
            if let chapter = studyChapter {
                StudyTopicSheet(chapter: chapter, focusSectionID: source.inAppSectionID)
            }
        }
    }
}
