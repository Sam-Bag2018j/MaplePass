//
//  FlashcardReviewView.swift
//  DiscoverCanadaPrep
//
//  Deliberately simple & reliable: NO tap, NO swipe, NO 3D flip — only buttons.
//  "Show answer" reveals the back (crossfade); "Next"/"Back" navigate. Big fonts,
//  with an informative "Good to know / Keep in mind / Don't confuse" note on the
//  back. Seen cards are quietly scheduled forward (SRS).
//

import SwiftUI
import SwiftData

struct FlashcardReviewView: View {
    let title: String
    let items: [FlashcardItem]

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var index = 0
    @State private var revealed = false
    @State private var flaggedIDs: Set<String> = []

    private var onSummary: Bool { index >= items.count }
    private var currentItem: FlashcardItem? { index < items.count ? items[index] : nil }
    private func isFlagged(_ id: String) -> Bool { flaggedIDs.contains(id) }

    private func loadFlags() {
        let descriptor = FetchDescriptor<FlashcardState>()
        if let all = try? modelContext.fetch(descriptor) {
            flaggedIDs = Set(all.filter { $0.isFlagged }.map(\.cardID))
        }
    }

    private func toggleFlag(_ id: String) {
        FlashcardActions.toggleFlag(cardID: id, context: modelContext)
        if flaggedIDs.contains(id) { flaggedIDs.remove(id) } else { flaggedIDs.insert(id) }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: DCSpacing.md) {
                QuizProgressBar(current: min(index + 1, items.count), total: items.count)
                    .padding(.horizontal, DCSpacing.md)
                    .padding(.top, DCSpacing.sm)

                if let item = currentItem {
                    card(for: item)
                        .padding(.horizontal, DCSpacing.md)
                    controls(for: item)
                        .padding(.horizontal, DCSpacing.md)
                        .padding(.bottom, DCSpacing.md)
                } else {
                    Spacer(); summaryPage; Spacer()
                }
            }
            .background(DCColor.surfaceGrouped.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Close") { dismiss() } }
                ToolbarItem(placement: .principal) {
                    Text(onSummary ? title : "\(title)  ·  \(index + 1)/\(items.count)")
                        .font(.dcHeadline)
                }
                if let item = currentItem {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            toggleFlag(item.id)
                        } label: {
                            Image(systemName: isFlagged(item.id) ? "flag.fill" : "flag")
                        }
                        .tint(DCColor.brandRed)
                        .accessibilityLabel(isFlagged(item.id) ? "Unflag card" : "Flag card")
                    }
                }
            }
            .task { loadFlags() }
        }
    }

    // MARK: - Card (crossfade between question and answer; no gestures)

    private func card(for item: FlashcardItem) -> some View {
        VStack(alignment: .leading, spacing: DCSpacing.md) {
            CategoryChip(category: item.category)

            if revealed {
                ScrollView {
                    VStack(alignment: .leading, spacing: DCSpacing.md) {
                        Text(item.back)
                            .font(.system(.title2, design: .rounded).weight(.semibold))
                            .fixedSize(horizontal: false, vertical: true)
                        if let context = item.context, !context.isEmpty {
                            ContextNote(text: context)
                        }
                        if let source = item.source {
                            SourceLinksView(source: source)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .transition(.opacity)
            } else {
                Spacer(minLength: 0)
                Text(item.front)
                    .font(.system(.largeTitle, design: .rounded).weight(.bold))
                    .minimumScaleFactor(0.6)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Spacer(minLength: 0)
                Label("Press “Show answer” to flip", systemImage: "eye")
                    .font(.dcCaption)
                    .foregroundStyle(DCColor.onSurfaceSecondary)
                    .transition(.opacity)
            }
        }
        .padding(DCSpacing.lg)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(DCColor.surfaceElevated, in: RoundedRectangle(cornerRadius: DCSpacing.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: DCSpacing.cardRadius, style: .continuous)
                .strokeBorder(DCColor.separator.opacity(0.5), lineWidth: 0.5)
        )
        .shadow(color: .black.opacity(0.06), radius: 8, y: 3)
        .animation(.easeInOut(duration: 0.2), value: revealed)
    }

    // MARK: - Controls (the only way to flip or navigate)

    @ViewBuilder
    private func controls(for item: FlashcardItem) -> some View {
        if revealed {
            HStack(spacing: DCSpacing.sm) {
                if index > 0 {
                    GhostButton(title: "Back", systemImage: "arrow.left") { goPrevious() }
                }
                PrimaryButton(title: index == items.count - 1 ? "Finish" : "Next",
                              systemImage: index == items.count - 1 ? "checkmark" : "arrow.right") {
                    goNext()
                }
            }
        } else {
            PrimaryButton(title: "Show answer", systemImage: "eye") {
                revealed = true
                FlashcardActions.markReviewed(cardID: item.id, context: modelContext)
            }
        }
    }

    private var summaryPage: some View {
        VStack(spacing: DCSpacing.md) {
            MapleLeafBadge(size: 72)
            Text("Deck complete!").font(.dcTitle)
            Text("You went through \(items.count) card\(items.count == 1 ? "" : "s").")
                .foregroundStyle(DCColor.onSurfaceSecondary)
            PrimaryButton(title: "Done", systemImage: "checkmark") { dismiss() }
                .padding(.horizontal, DCSpacing.xl)
            Button("Start over") { index = 0; revealed = false }
                .font(.subheadline).foregroundStyle(DCColor.brandRed)
        }
        .padding()
    }

    private func goNext() {
        revealed = false
        index += 1   // index == items.count shows the summary
    }

    private func goPrevious() {
        guard index > 0 else { return }
        revealed = false
        index -= 1
    }
}
