//
//  StudyContent.swift
//  DiscoverCanadaPrep
//
//  The in-app Study guide: an organized, skimmable version of the dry official
//  guide — chapters → sections of bite-size points, with "Did you know?"
//  highlights and a link into the bundled official PDF.
//

import Foundation

struct StudySection: Codable, Identifiable, Hashable {
    var id: String
    var title: String
    var points: [String]
    var didYouKnow: String?
    var pdfPage: Int?
}

struct StudyChapter: Codable, Identifiable, Hashable {
    /// Matches a `Category.rawValue` so chapters tie back to questions.
    var id: String
    var title: String
    var subtitle: String
    var systemImage: String
    var pdfPage: Int?
    var sections: [StudySection]

    var category: Category? { Category(rawValue: id) }
}

struct StudyContent: Codable {
    var chapters: [StudyChapter]
}
