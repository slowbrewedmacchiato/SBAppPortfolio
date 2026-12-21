import Foundation

/// Keeps lookup data and the bundle IDs learned during this presentation separate.
/// A failed refresh can fall back to static copy without reintroducing a known exclusion.
struct SBAppPortfolioCatalog {
    private var appsByID: [String: SBAppStoreApp] = [:]
    private var knownBundleIdentifiers: [String: String] = [:]

    mutating func record(_ apps: [SBAppStoreApp]) {
        appsByID.removeAll(keepingCapacity: true)
        for app in apps {
            let id = String(app.trackId)
            appsByID[id] = app
            if let identifier = app.bundleId,
               !identifier.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                knownBundleIdentifiers[id] = identifier
            }
        }
    }

    func items(
        configuration: SBAppPortfolioConfiguration,
        presentation: SBAppPortfolioPresentation
    ) -> [SBAppPortfolioItem] {
        let references = configuration.references(includingCurrentApp: presentation.currentAppBehavior == .include)
        let items = references.compactMap { reference -> SBAppPortfolioItem? in
            guard !configuration.excludes(knownBundleIdentifiers[reference.appID]) else { return nil }
            return SBAppPortfolioItem(
                reference: reference,
                storeApp: appsByID[reference.appID],
                summaryPolicy: presentation.summaryPolicy
            )
        }

        switch presentation.ordering {
        case .catalog:
            return items
        case .alphabetical:
            return items.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        }
    }
}
