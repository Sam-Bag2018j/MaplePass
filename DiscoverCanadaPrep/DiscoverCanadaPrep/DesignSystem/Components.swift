//
//  Components.swift
//  DiscoverCanadaPrep
//
//  Small reusable, preview-driven UI building blocks.
//

import SwiftUI

// MARK: - Maple leaf mark

struct MapleLeafBadge: View {
    var size: CGFloat = 28
    var color: Color = DCColor.brandRed
    var body: some View {
        Image(systemName: "leaf.fill")
            .font(.system(size: size * 0.6, weight: .bold))
            .foregroundStyle(color)
            .frame(width: size, height: size)
            .background(color.opacity(0.12), in: Circle())
            .accessibilityHidden(true)
    }
}

// MARK: - Buttons

struct PrimaryButton: View {
    let title: String
    var systemImage: String?
    var isEnabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: DCSpacing.sm) {
                if let systemImage { Image(systemName: systemImage) }
                Text(title).font(.dcHeadline)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
        }
        .buttonStyle(.borderedProminent)
        .tint(DCColor.brandRed)
        .controlSize(.large)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.5)
    }
}

struct GhostButton: View {
    let title: String
    var systemImage: String?
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: DCSpacing.sm) {
                if let systemImage { Image(systemName: systemImage) }
                Text(title).font(.dcHeadline)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
        }
        .buttonStyle(.bordered)
        .tint(DCColor.brandRed)
        .controlSize(.large)
    }
}

// MARK: - Progress ring

struct ProgressRing: View {
    /// 0…1
    var progress: Double
    var lineWidth: CGFloat = 10
    var tint: Color = DCColor.brandRed
    var label: String?
    var caption: String?

    var body: some View {
        ZStack {
            Circle()
                .stroke(tint.opacity(0.15), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.001, min(1, progress)))
                .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.6), value: progress)
            VStack(spacing: 2) {
                if let label { Text(label).font(.dcStat).foregroundStyle(DCColor.onSurface) }
                if let caption { Text(caption).font(.dcCaption).foregroundStyle(DCColor.onSurfaceSecondary) }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label.map { "\($0) \(caption ?? "")" } ?? "\(Int(progress * 100)) percent")
    }
}

// MARK: - Category chip

struct CategoryChip: View {
    let category: Category
    var body: some View {
        Label(category.shortName, systemImage: category.systemImage)
            .font(.dcCaption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(DCColor.redWash, in: Capsule())
            .foregroundStyle(DCColor.brandRedDark)
    }
}

// MARK: - Stat tile

struct StatTile: View {
    let value: String
    let caption: String
    var systemImage: String?
    var body: some View {
        VStack(alignment: .leading, spacing: DCSpacing.xs) {
            if let systemImage {
                Image(systemName: systemImage).foregroundStyle(DCColor.brandRed)
            }
            Text(value).font(.dcStat)
            Text(caption).font(.dcCaption).foregroundStyle(DCColor.onSurfaceSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dcCard()
    }
}

// MARK: - Empty state

struct EmptyStateView: View {
    var systemImage: String = "leaf"
    let title: String
    var message: String?
    var body: some View {
        VStack(spacing: DCSpacing.md) {
            Image(systemName: systemImage)
                .font(.system(size: 44))
                .foregroundStyle(DCColor.brandRed.opacity(0.6))
            Text(title).font(.dcHeadline)
            if let message {
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(DCColor.onSurfaceSecondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(DCSpacing.xl)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Section header with maple mark

struct DCSectionHeader: View {
    let title: String
    var subtitle: String?
    var body: some View {
        HStack(spacing: DCSpacing.sm) {
            MapleLeafBadge(size: 24)
            VStack(alignment: .leading, spacing: 0) {
                Text(title).font(.dcTitle)
                if let subtitle {
                    Text(subtitle).font(.subheadline).foregroundStyle(DCColor.onSurfaceSecondary)
                }
            }
            Spacer()
        }
    }
}
