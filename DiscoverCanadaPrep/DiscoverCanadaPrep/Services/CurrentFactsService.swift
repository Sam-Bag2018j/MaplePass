//
//  CurrentFactsService.swift
//  DiscoverCanadaPrep
//
//  Keeps time-sensitive "current facts" (PM, Governor General, premier, mayor,
//  party in power, …) correct WITHOUT any network access.
//
//  How it stays up to date, fully offline:
//   1. Facts are bundled in `current_facts.json`, each tagged with the date it
//      took effect. You can also pre-load a KNOWN FUTURE change.
//   2. At launch the app picks, for each fact, the entry whose effectiveDate is
//      the latest one that is <= today's device date — so scheduled changes flip
//      themselves with no internet and no app update.
//   3. The file is refreshed at build time (see tools/update_current_facts.py),
//      so new facts ride along with the normal App Store update.
//

import Foundation
import Observation

struct DatedFact: Codable {
    var effectiveDate: Date
    var question: Question
}

struct CurrentFactsFile: Codable {
    var updatedAt: Date
    var facts: [DatedFact]
}

@Observable
final class CurrentFactsService {
    private(set) var asOf: Date?
    private(set) var appliedCount = 0
    private(set) var status: String = "Built-in"

    private static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .iso8601)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd"
        decoder.dateDecodingStrategy = .formatted(formatter)
        return decoder
    }

    /// Resolve the date-appropriate value for each fact and override the bank.
    func apply(to store: ContentStore, now: Date = Date(), bundle: Bundle = .main) {
        guard let url = bundle.url(forResource: "current_facts", withExtension: "json"),
              let data = try? Data(contentsOf: url) else {
            status = "No current-facts file"
            return
        }
        guard let file = try? Self.makeDecoder().decode(CurrentFactsFile.self, from: data) else {
            status = "Could not read current facts"
            return
        }

        let grouped = Dictionary(grouping: file.facts, by: { $0.question.id })
        var chosen: [Question] = []
        for (_, entries) in grouped {
            let applicable = entries.filter { $0.effectiveDate <= now }
            let pick = applicable.max(by: { $0.effectiveDate < $1.effectiveDate })
                ?? entries.min(by: { $0.effectiveDate < $1.effectiveDate })
            if let pick { chosen.append(pick.question) }
        }
        store.applyOverrides(chosen)
        asOf = file.updatedAt
        appliedCount = chosen.count
        status = "Up to date"
    }
}
