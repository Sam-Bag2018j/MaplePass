//
//  PaywallView.swift
//  DiscoverCanadaPrep
//
//  Subscription paywall (weekly / monthly / annual) with a 1-day free trial.
//

import SwiftUI
import StoreKit

struct PaywallView: View {
    @Environment(SubscriptionManager.self) private var sub
    @Environment(\.dismiss) private var dismiss
    @State private var selected: Product?
    @State private var purchasing = false

    private let benefits: [(String, String)] = [
        ("checklist", "Unlimited practice in every topic"),
        ("timer", "Full timed mock exams (official format)"),
        ("menucard", "Smart flashcards & spaced repetition"),
        ("book", "Full study guide + official PDF references"),
        ("chart.line.uptrend.xyaxis", "Progress tracking & weak-area drills"),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: DCSpacing.lg) {
                    header
                    benefitList
                    planList
                    purchaseButton
                    footer
                }
                .padding(DCSpacing.md)
            }
            .background(DCColor.surfaceGrouped.ignoresSafeArea())
            .navigationTitle("Go Premium")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Close") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Restore") { Task { await sub.restore(); if sub.isSubscribed { dismiss() } } }
                }
            }
            .task {
                if !sub.hasProducts { await sub.loadProducts() }
                selected = sub.products.first { $0.id == SubscriptionManager.Plan.annual.rawValue } ?? sub.products.first
            }
            .onChange(of: sub.isSubscribed) { _, subscribed in if subscribed { dismiss() } }
        }
    }

    private var header: some View {
        VStack(spacing: DCSpacing.sm) {
            MapleLeafBadge(size: 72)
            Text("Pass on your first try").font(.dcTitle)
            Text("Start with a 1-day free trial. Cancel anytime.")
                .font(.subheadline).foregroundStyle(DCColor.onSurfaceSecondary)
        }
    }

    private var benefitList: some View {
        VStack(alignment: .leading, spacing: DCSpacing.sm) {
            ForEach(benefits, id: \.1) { icon, text in
                HStack(spacing: DCSpacing.md) {
                    Image(systemName: icon).foregroundStyle(DCColor.brandRed).frame(width: 26)
                    Text(text).font(.subheadline)
                    Spacer()
                }
            }
        }
        .dcCard()
    }

    @ViewBuilder private var planList: some View {
        if sub.products.isEmpty {
            VStack(spacing: DCSpacing.sm) {
                ProgressView()
                Text("Subscription options will appear here.\n(In the simulator, enable the StoreKit configuration in your scheme.)")
                    .font(.dcCaption).foregroundStyle(DCColor.onSurfaceSecondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .dcCard()
        } else {
            VStack(spacing: DCSpacing.sm) {
                ForEach(sub.products, id: \.id) { product in
                    planRow(product)
                }
            }
        }
    }

    private func planRow(_ product: Product) -> some View {
        let isSelected = selected?.id == product.id
        return Button { selected = product } label: {
            HStack(spacing: DCSpacing.md) {
                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(DCColor.brandRed)
                VStack(alignment: .leading, spacing: 2) {
                    Text(product.displayName).font(.dcHeadline).foregroundStyle(DCColor.onSurface)
                    if let trial = product.trialDescription {
                        Text("\(trial), then \(product.displayPrice)/\(product.periodLabel)")
                            .font(.dcCaption).foregroundStyle(DCColor.onSurfaceSecondary)
                    } else {
                        Text("\(product.displayPrice) / \(product.periodLabel)")
                            .font(.dcCaption).foregroundStyle(DCColor.onSurfaceSecondary)
                    }
                }
                Spacer()
                Text(product.displayPrice).font(.dcHeadline.monospacedDigit())
            }
            .padding(DCSpacing.md)
            .background(isSelected ? DCColor.redWash : DCColor.surfaceElevated,
                        in: RoundedRectangle(cornerRadius: DCSpacing.optionRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: DCSpacing.optionRadius, style: .continuous)
                    .stroke(isSelected ? DCColor.brandRed : DCColor.separator, lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private var purchaseButton: some View {
        if let product = selected {
            PrimaryButton(title: product.hasFreeTrial ? "Start free trial" : "Subscribe",
                          systemImage: "lock.open", isEnabled: !purchasing) {
                Task {
                    purchasing = true
                    await sub.purchase(product)
                    purchasing = false
                }
            }
        }
    }

    private var footer: some View {
        VStack(spacing: DCSpacing.xs) {
            Text("Subscriptions renew automatically unless cancelled at least 24 hours before the end of the period. Manage or cancel in Settings.")
                .font(.system(size: 11)).foregroundStyle(DCColor.onSurfaceSecondary)
                .multilineTextAlignment(.center)
            HStack(spacing: DCSpacing.md) {
                Link("Terms", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                Link("Privacy", destination: URL(string: "https://www.canada.ca")!)
            }
            .font(.dcCaption)
        }
    }
}
