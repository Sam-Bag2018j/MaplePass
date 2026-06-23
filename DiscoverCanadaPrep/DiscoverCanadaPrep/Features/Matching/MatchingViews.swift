//
//  MatchingViews.swift
//  DiscoverCanadaPrep
//
//  A fast, tactile memory game: tap a term, then its match. Great for the
//  memorization-heavy parts of the test (capitals, dates, firsts, symbols).
//

import SwiftUI

struct MatchingHubView: View {
    @Environment(ContentStore.self) private var content

    var body: some View {
        List {
            Section {
                Text("Tap a term on the left, then its match on the right. Clear the board in as few moves as you can.")
                    .font(.dcCaption)
                    .foregroundStyle(DCColor.onSurfaceSecondary)
            }
            ForEach(content.aids?.matchSets ?? []) { set in
                NavigationLink { MatchingGameView(set: set) } label: {
                    HStack(spacing: DCSpacing.md) {
                        Image(systemName: "square.grid.2x2.fill")
                            .foregroundStyle(DCColor.brandRed)
                            .frame(width: 28)
                        VStack(alignment: .leading) {
                            Text(set.title).foregroundStyle(DCColor.onSurface)
                            Text("\(set.pairs.count) pairs")
                                .font(.dcCaption).foregroundStyle(DCColor.onSurfaceSecondary)
                        }
                    }
                }
            }
        }
        .tint(DCColor.onSurface)
        .navigationTitle("Matching game")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private enum MatchSide { case left, right }

struct MatchingGameView: View {
    let set: MatchSet
    @Environment(\.dismiss) private var dismiss

    @State private var lefts: [String] = []
    @State private var rights: [String] = []
    @State private var selectedLeft: String?
    @State private var matchedLefts: Set<String> = []
    @State private var matchedRights: Set<String> = []
    @State private var wrongLeft: String?
    @State private var wrongRight: String?
    @State private var moves = 0
    @State private var matchCount = 0
    @State private var wrongCount = 0
    @State private var startedAt = Date()
    @State private var elapsed = 0
    @State private var done = false

    private var pairByLeft: [String: String] {
        Dictionary(uniqueKeysWithValues: set.pairs.map { ($0.left, $0.right) })
    }

    var body: some View {
        VStack(spacing: DCSpacing.sm) {
            header
            ScrollView {
                HStack(alignment: .top, spacing: DCSpacing.md) {
                    VStack(spacing: DCSpacing.sm) { ForEach(lefts, id: \.self) { tile($0, side: .left) } }
                    VStack(spacing: DCSpacing.sm) { ForEach(rights, id: \.self) { tile($0, side: .right) } }
                }
                .padding(DCSpacing.md)
            }
        }
        .background(DCColor.surfaceGrouped.ignoresSafeArea())
        .navigationTitle(set.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Restart", action: setup) } }
        .onAppear(perform: setup)
        .sensoryFeedback(.success, trigger: matchCount)
        .sensoryFeedback(.error, trigger: wrongCount)
        .overlay { if done { resultOverlay } }
    }

    private var header: some View {
        HStack {
            Label("\(matchedLefts.count)/\(set.pairs.count) matched", systemImage: "checkmark.circle")
            Spacer()
            Label("\(moves) moves", systemImage: "hand.tap")
        }
        .font(.dcCaption)
        .foregroundStyle(DCColor.onSurfaceSecondary)
        .padding(.horizontal, DCSpacing.md)
        .padding(.top, DCSpacing.sm)
    }

    private func tile(_ text: String, side: MatchSide) -> some View {
        let matched = side == .left ? matchedLefts.contains(text) : matchedRights.contains(text)
        let selected = side == .left && selectedLeft == text
        let wrong = (side == .left && wrongLeft == text) || (side == .right && wrongRight == text)
        return Button { tap(text, side: side) } label: {
            Text(text)
                .font(.subheadline.weight(.medium))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 56)
                .padding(.horizontal, 6)
                .foregroundStyle(matched ? DCColor.correct : (selected ? .white : DCColor.onSurface))
                .background(tileColor(matched: matched, selected: selected, wrong: wrong),
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(wrong ? DCColor.incorrect : Color.clear, lineWidth: 2)
                )
                .opacity(matched ? 0.55 : 1)
        }
        .buttonStyle(.plain)
        .disabled(matched || done)
        .animation(.easeInOut(duration: 0.15), value: selected)
        .accessibilityValue(matched ? "matched" : (selected ? "selected" : ""))
    }

    private func tileColor(matched: Bool, selected: Bool, wrong: Bool) -> Color {
        if matched { return DCColor.correct.opacity(0.18) }
        if selected { return DCColor.brandRed }
        if wrong { return DCColor.incorrect.opacity(0.18) }
        return Color(.secondarySystemBackground)
    }

    private func tap(_ text: String, side: MatchSide) {
        wrongLeft = nil; wrongRight = nil
        if side == .left {
            selectedLeft = (selectedLeft == text) ? nil : text
            return
        }
        guard let l = selectedLeft else { return }
        moves += 1
        if pairByLeft[l] == text {
            matchedLefts.insert(l); matchedRights.insert(text)
            selectedLeft = nil; matchCount += 1
            if matchedLefts.count == set.pairs.count { finish() }
        } else {
            wrongLeft = l; wrongRight = text
            selectedLeft = nil; wrongCount += 1
        }
    }

    private func setup() {
        lefts = set.pairs.map(\.left).shuffled()
        rights = set.pairs.map(\.right).shuffled()
        selectedLeft = nil
        matchedLefts = []; matchedRights = []
        wrongLeft = nil; wrongRight = nil
        moves = 0; done = false
        startedAt = Date(); elapsed = 0
    }

    private func finish() {
        elapsed = max(0, Int(Date().timeIntervalSince(startedAt)))
        done = true
    }

    private var resultOverlay: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
            VStack(spacing: DCSpacing.md) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.largeTitle).foregroundStyle(DCColor.correct)
                Text("All matched!").font(.title2.bold())
                Text("\(elapsed)s · \(moves) moves")
                    .foregroundStyle(DCColor.onSurfaceSecondary)
                if moves == set.pairs.count {
                    Text("Perfect — no mistakes! 🍁")
                        .font(.dcCaption.weight(.semibold))
                        .foregroundStyle(DCColor.brandRed)
                }
                PrimaryButton(title: "Play again", systemImage: "arrow.clockwise") { setup() }
                GhostButton(title: "Done", systemImage: "checkmark") { dismiss() }
            }
            .padding(DCSpacing.lg)
            .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .padding(36)
        }
        .transition(.opacity)
    }
}
