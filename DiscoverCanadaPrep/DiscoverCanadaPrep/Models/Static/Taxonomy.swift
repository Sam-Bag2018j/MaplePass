//
//  Taxonomy.swift
//  DiscoverCanadaPrep
//
//  Static enumerations that classify questions, flashcards and study content.
//  These mirror the structure of the official "Discover Canada" guide.
//

import Foundation

/// The nine topic areas of the citizenship test (the chapters of Discover Canada).
enum Category: String, Codable, CaseIterable, Identifiable, Hashable {
    case rightsResponsibilities
    case whoWeAre
    case history
    case modernCanada
    case government
    case elections
    case justice
    case symbols
    case economyRegions

    var id: String { rawValue }

    /// Full chapter title as it appears in the guide.
    var displayName: String {
        switch self {
        case .rightsResponsibilities: return "Rights & Responsibilities"
        case .whoWeAre:               return "Who We Are"
        case .history:                return "Canada's History"
        case .modernCanada:           return "Modern Canada"
        case .government:             return "How Canadians Govern Themselves"
        case .elections:              return "Federal Elections"
        case .justice:                return "The Justice System"
        case .symbols:                return "Canadian Symbols"
        case .economyRegions:         return "Economy & Regions"
        }
    }

    /// Short label for chips and compact UI.
    var shortName: String {
        switch self {
        case .rightsResponsibilities: return "Rights"
        case .whoWeAre:               return "Who We Are"
        case .history:                return "History"
        case .modernCanada:           return "Modern"
        case .government:             return "Government"
        case .elections:              return "Elections"
        case .justice:                return "Justice"
        case .symbols:                return "Symbols"
        case .economyRegions:         return "Geography"
        }
    }

    /// SF Symbol used to represent the category.
    var systemImage: String {
        switch self {
        case .rightsResponsibilities: return "checkmark.shield"
        case .whoWeAre:               return "person.3"
        case .history:                return "building.columns"
        case .modernCanada:           return "sparkles"
        case .government:             return "crown"
        case .elections:              return "checkmark.circle"
        case .justice:                return "scalemass"
        case .symbols:                return "leaf"
        case .economyRegions:         return "map"
        }
    }
}

/// Question presentation style.
enum QuestionType: String, Codable, Hashable {
    case multipleChoice
    case trueFalse
}

/// Relative difficulty used for adaptive selection and filtering.
enum Difficulty: String, Codable, CaseIterable, Hashable {
    case easy
    case medium
    case hard

    var displayName: String { rawValue.capitalized }
    var weight: Int {
        switch self {
        case .easy: return 1
        case .medium: return 2
        case .hard: return 3
        }
    }
}

/// Provinces and territories, used for onboarding and province-specific "current facts".
enum Province: String, Codable, CaseIterable, Identifiable, Hashable {
    case on, qc, bc, ab, mb, sk, ns, nb, nl, pei, yt, nt, nu

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .on:  return "Ontario"
        case .qc:  return "Quebec"
        case .bc:  return "British Columbia"
        case .ab:  return "Alberta"
        case .mb:  return "Manitoba"
        case .sk:  return "Saskatchewan"
        case .ns:  return "Nova Scotia"
        case .nb:  return "New Brunswick"
        case .nl:  return "Newfoundland and Labrador"
        case .pei: return "Prince Edward Island"
        case .yt:  return "Yukon"
        case .nt:  return "Northwest Territories"
        case .nu:  return "Nunavut"
        }
    }

    var capital: String {
        switch self {
        case .on:  return "Toronto"
        case .qc:  return "Québec City"
        case .bc:  return "Victoria"
        case .ab:  return "Edmonton"
        case .mb:  return "Winnipeg"
        case .sk:  return "Regina"
        case .ns:  return "Halifax"
        case .nb:  return "Fredericton"
        case .nl:  return "St. John's"
        case .pei: return "Charlottetown"
        case .yt:  return "Whitehorse"
        case .nt:  return "Yellowknife"
        case .nu:  return "Iqaluit"
        }
    }

    var isTerritory: Bool { self == .yt || self == .nt || self == .nu }

    /// Title of the Sovereign's representative in this jurisdiction.
    var crownRepresentativeTitle: String {
        isTerritory ? "Commissioner" : "Lieutenant Governor"
    }
}
