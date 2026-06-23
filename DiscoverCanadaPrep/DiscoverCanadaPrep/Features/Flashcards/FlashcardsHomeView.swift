//
//  FlashcardsHomeView.swift
//  DiscoverCanadaPrep
//
//  Decks (curated + smart) + My Cards + global search over all cards/questions.
//

import SwiftUI
import SwiftData

struct FlashcardsHomeView: View {
    @Environment(ContentStore.self) private var content
    @Environment(SubscriptionManager.self) private var sub
    @Environment(\.modelContext) private var modelContext
    @State private var userCards: [UserFlashcard] = []
    @State private var states: [FlashcardState] = []
    @State private var bookmarks: [Bookmark] = []
    @State private var incorrectResults: [QuestionResult] = []

    @State private var searchText = ""
    @State private var reviewItems: [FlashcardItem]?
    @State private var reviewTitle = ""
    @State private var showPaywall = false

    private let freeDeckID = "deck-last-10-minutes"

    private var incorrectIDs: [String] { Array(Set(incorrectResults.map(\.questionID))) }

    private func reload() {
        userCards = modelContext.fetchAll(UserFlashcard.self)
        states = modelContext.fetchAll(FlashcardState.self)
        bookmarks = modelContext.fetchAll(Bookmark.self)
        incorrectResults = modelContext.fetchAll(QuestionResult.self).filter { !$0.wasCorrect }
    }
    private var dueCount: Int { FlashcardLibrary.dueCount(states: states) }

    private var searchResults: [FlashcardItem] {
        let q = searchText.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return [] }
        return FlashcardLibrary.searchable(content: content, userCards: userCards)
            .filter {
                $0.front.lowercased().contains(q)
                || $0.back.lowercased().contains(q)
                || ($0.context?.lowercased().contains(q) ?? false)
                || $0.category.displayName.lowercased().contains(q)
            }
    }

    var body: some View {
        NavigationStack {
            Group {
                if searchText.isEmpty {
                    deckList
                } else {
                    searchList
                }
            }
            .navigationTitle("Flashcards")
            .searchable(text: $searchText, prompt: "Search cards & questions")
            .onAppear(perform: reload)
            .fullScreenCover(item: Binding(
                get: { reviewItems.map { ReviewPayload(title: reviewTitle, items: $0) } },
                set: { if $0 == nil { reviewItems = nil } }
            ), onDismiss: reload) { payload in
                FlashcardReviewView(title: payload.title, items: payload.items)
            }
            .sheet(isPresented: $showPaywall) { PaywallView() }
        }
    }

    private var deckList: some View {
        List {
            Section {
                statRow
            }
            Section("Decks") {
                ForEach(content.decks) { deck in
                    Button { openDeck(deck) } label: { deckRow(deck) }
                }
            }
            if !userCards.isEmpty {
                Section("My Cards (\(userCards.count))") {
                    Button {
                        guard sub.isSubscribed else { showPaywall = true; return }
                        let items = userCards.map(FlashcardItem.init(user:))
                        startReview(title: "My Cards", items: items)
                    } label: {
                        HStack {
                            Label("Review my saved cards", systemImage: "tray.full")
                            if !sub.isSubscribed { Spacer(); Image(systemName: "lock.fill").font(.caption2).foregroundStyle(DCColor.brandRed) }
                        }
                    }
                }
            }
        }
        .tint(DCColor.onSurface)
    }

    private var statRow: some View {
        HStack {
            stat("\(dueCount)", "Due today")
            Divider()
            stat("\(userCards.count)", "My cards")
            Divider()
            stat("\(content.flashcards.count)", "Curated")
        }
        .frame(maxWidth: .infinity)
    }

    private func stat(_ v: String, _ c: String) -> some View {
        VStack { Text(v).font(.dcStat); Text(c).font(.dcCaption).foregroundStyle(DCColor.onSurfaceSecondary) }
            .frame(maxWidth: .infinity)
    }

    private func deckRow(_ deck: Deck) -> some View {
        HStack(spacing: DCSpacing.md) {
            Image(systemName: deck.systemImage)
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(DCColor.brandRed, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading) {
                Text(deck.title).foregroundStyle(DCColor.onSurface)
                Text(deck.subtitle).font(.dcCaption).foregroundStyle(DCColor.onSurfaceSecondary)
            }
            Spacer()
            if !sub.isSubscribed && deck.id != freeDeckID {
                Image(systemName: "lock.fill").font(.caption2).foregroundStyle(DCColor.brandRed)
            } else {
                Text("\(deckCount(deck))").font(.dcCaption.monospacedDigit()).foregroundStyle(DCColor.onSurfaceSecondary)
            }
        }
    }

    private var searchList: some View {
        List {
            if searchResults.isEmpty {
                Text("No matches.").foregroundStyle(DCColor.onSurfaceSecondary)
            } else {
                ForEach(searchResults) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.front).font(.subheadline.weight(.semibold))
                        Text(item.back).font(.dcCaption).foregroundStyle(DCColor.onSurfaceSecondary).lineLimit(3)
                    }
                }
            }
        }
    }

    private func deckCount(_ deck: Deck) -> Int {
        FlashcardLibrary.cards(for: deck, content: content, userCards: userCards,
                               states: states, bookmarks: bookmarks, incorrectIDs: incorrectIDs).count
    }

    private func openDeck(_ deck: Deck) {
        guard sub.isSubscribed || deck.id == freeDeckID else { showPaywall = true; return }
        let items = FlashcardLibrary.cards(for: deck, content: content, userCards: userCards,
                                           states: states, bookmarks: bookmarks, incorrectIDs: incorrectIDs)
        startReview(title: deck.title, items: items)
    }

    private func startReview(title: String, items: [FlashcardItem]) {
        guard !items.isEmpty else { return }
        reviewTitle = title
        reviewItems = items
    }
}

/// Identifiable payload for the review cover.
private struct ReviewPayload: Identifiable {
    let id = UUID()
    let title: String
    let items: [FlashcardItem]
}
