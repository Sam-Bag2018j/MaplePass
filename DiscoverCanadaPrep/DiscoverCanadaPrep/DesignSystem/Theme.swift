//
//  Theme.swift
//  DiscoverCanadaPrep
//
//  Centralized design tokens (colors, typography, spacing). Everything visual
//  routes through these so the app can be restyled by editing tokens only.
//

import SwiftUI

// MARK: - Colors

enum DCColor {
    /// Canada flag red — slightly brightened in dark mode for contrast.
    static let brandRed = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.95, green: 0.30, blue: 0.27, alpha: 1)   // brighter on dark
            : UIColor(red: 0.835, green: 0.169, blue: 0.118, alpha: 1) // #D52B1E
    })
    static let brandRedDark = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.98, green: 0.45, blue: 0.42, alpha: 1)
            : UIColor(red: 0.66, green: 0.10, blue: 0.07, alpha: 1)
    })

    static let correct = Color(red: 0.18, green: 0.62, blue: 0.34)
    static let incorrect = brandRed
    static let warning = Color(red: 0.93, green: 0.62, blue: 0.10)

    static let surface = Color(.systemBackground)
    static let surfaceElevated = Color(.secondarySystemBackground)
    static let surfaceGrouped = Color(.systemGroupedBackground)
    static let onSurface = Color(.label)
    static let onSurfaceSecondary = Color(.secondaryLabel)
    static let separator = Color(.separator)

    /// Subtle red-tinted background for highlights.
    static let redWash = brandRed.opacity(0.10)
}

// MARK: - Typography

extension Font {
    static let dcScoreBig = Font.system(size: 48, weight: .bold, design: .rounded)
    static let dcTitle = Font.system(.title2, design: .rounded).weight(.bold)
    static let dcHeadline = Font.system(.headline, design: .rounded)
    static let dcPrompt = Font.system(.title3, design: .default).weight(.semibold)
    static let dcOption = Font.system(.body)
    static let dcCaption = Font.system(.caption)
    static let dcStat = Font.system(.title, design: .rounded).weight(.bold)
}

// MARK: - Spacing

enum DCSpacing {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 16
    static let lg: CGFloat = 24
    static let xl: CGFloat = 32
    static let cardRadius: CGFloat = 16
    static let optionRadius: CGFloat = 12
}

// MARK: - Card surface modifier

struct DCCardStyle: ViewModifier {
    var padding: CGFloat = DCSpacing.md
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(DCColor.surfaceElevated, in: RoundedRectangle(cornerRadius: DCSpacing.cardRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: DCSpacing.cardRadius, style: .continuous)
                    .strokeBorder(DCColor.separator.opacity(0.5), lineWidth: 0.5)
            )
            .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 2)
    }
}

extension View {
    func dcCard(padding: CGFloat = DCSpacing.md) -> some View {
        modifier(DCCardStyle(padding: padding))
    }
}

/// Maps the stored theme preference to a SwiftUI color scheme (nil = follow system).
func dcColorScheme(_ raw: String) -> ColorScheme? {
    switch raw {
    case "light": return .light
    case "dark":  return .dark
    default:      return nil
    }
}
