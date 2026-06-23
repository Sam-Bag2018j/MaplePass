//
//  Persistence.swift
//  DiscoverCanadaPrep
//
//  Plain (macro-free) SwiftData fetch helpers. We deliberately avoid the
//  @Query and #Predicate macros, which trigger an Xcode 16 debugger bug
//  ("@__swiftmacro_… the replacement path doesn't exist" → SIGKILL). Views
//  load their data with these helpers and refresh on appear / after mutations.
//

import Foundation
import SwiftData

extension ModelContext {
    /// Fetch all rows of a model, optionally sorted. No predicate macro involved.
    func fetchAll<T: PersistentModel>(_ type: T.Type = T.self,
                                      sortBy: [SortDescriptor<T>] = []) -> [T] {
        var descriptor = FetchDescriptor<T>()
        if !sortBy.isEmpty { descriptor.sortBy = sortBy }
        return (try? fetch(descriptor)) ?? []
    }
}
