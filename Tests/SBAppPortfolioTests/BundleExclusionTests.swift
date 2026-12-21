import Foundation
import Testing
@testable import SBAppPortfolio

@Suite("Host bundle exclusions")
struct BundleExclusionTests {
    private let apps = [
        SBAppReference(appID: "100", fallbackName: "Host", fallbackDescription: "Host fallback", bundleIdentifier: "com.example.host"),
        SBAppReference(appID: "101", fallbackName: "Offline", fallbackDescription: "Known match", bundleIdentifier: " Com.Example.Offline "),
        SBAppReference(appID: "102", fallbackName: "Lookup", fallbackDescription: "Unknown offline"),
        SBAppReference(appID: "103", fallbackName: "Zulu", fallbackDescription: "Unrelated"),
        SBAppReference(appID: "104", fallbackName: "Bravo", fallbackDescription: "No bundle in metadata"),
    ]

    @Test
    func normalizesAndPreFiltersOnlyKnownMatches() {
        let config = configuration(["  Com.Example.Offline\n", "com.example.offline", "com.example.lookup", "  "])
        #expect(config.excludedBundleIdentifiers == ["com.example.offline", "com.example.lookup"])
        #expect(config.studioApps.map(\.appID) == ["100", "101", "102", "103", "104"])
        #expect(config.visibleApps.map(\.appID) == ["102", "103", "104"])
        let catalog = SBAppPortfolioCatalog()
        let rows = catalog.items(configuration: config, presentation: .init(ordering: .catalog))
        #expect(rows.map(\.id) == ["102", "103", "104"])
        #expect(rows[0].name == "Lookup")
        #expect(rows[0].appStoreURL?.absoluteString == "https://apps.apple.com/app/id102")
    }

    @Test
    func discoveredMatchesDisappearBeforeRenderingAndStayExcludedDuringRefreshFailure() {
        let config = configuration(["com.example.offline", "com.example.lookup"])
        var catalog = SBAppPortfolioCatalog()
        catalog.record([
            SBAppStoreApp(trackId: 104, trackName: "Bravo", bundleId: nil),
            SBAppStoreApp(trackId: 103, trackName: "Alpha", trackViewUrl: "https://apps.apple.com/app/id103?pt=1",
                          bundleId: "com.example.lookup.related", price: 0),
            SBAppStoreApp(trackId: 102, trackName: "Lookup", bundleId: "COM.EXAMPLE.LOOKUP\n")
        ])
        let rows = catalog.items(configuration: config, presentation: .init(ordering: .catalog))
        #expect(rows.map(\.id) == ["103", "104"])
        #expect(rows[0].hasLiveMetadata)
        #expect(rows[0].isFree)
        #expect(rows[0].appStoreURL?.absoluteString == "https://apps.apple.com/app/id103?pt=1")
        #expect(rows[1].hasLiveMetadata)
        catalog.record([])
        let fallback = catalog.items(configuration: config, presentation: .init(ordering: .catalog))
        #expect(fallback.map(\.id) == ["103", "104"])
        #expect(fallback.allSatisfy { !$0.hasLiveMetadata })
        #expect(fallback[0].appStoreURL?.absoluteString == "https://apps.apple.com/app/id103")
    }

    @Test
    func exclusionsAreHostSpecificAndDoNotOverrideOrderingOrCurrentAppPolicy() {
        var catalog = SBAppPortfolioCatalog()
        catalog.record([SBAppStoreApp(trackId: 102, trackName: "Aardvark", bundleId: "com.example.lookup")])
        let first = configuration(["com.example.offline", "com.example.lookup"])
        let otherHost = configuration([])
        #expect(catalog.items(configuration: first, presentation: .init(currentAppBehavior: .include, ordering: .catalog))
            .map(\.id) == ["100", "103", "104"])
        #expect(catalog.items(configuration: first, presentation: .standard).map(\.id) == ["104", "103"])
        #expect(catalog.items(configuration: otherHost, presentation: .standard).map(\.id) == ["102", "104", "101", "103"])
        let explicitHostExclusion = configuration(["com.example.host"])
        #expect(!catalog.items(configuration: explicitHostExclusion, presentation: .init(currentAppBehavior: .include))
            .contains { $0.id == "100" })
    }

    @Test
    func olderInitializerSignaturesRemainAvailableAsFunctionValues() {
        let makeReference: (String, String, String) -> SBAppReference = SBAppReference.init(appID:fallbackName:fallbackDescription:)
        let makeConfiguration: ([SBAppReference], String, URL, String, URLSession) -> SBAppPortfolioConfiguration =
            SBAppPortfolioConfiguration.init(studioApps:currentAppID:developerPageURL:lookupCountry:urlSession:)
        let reference = makeReference("100", "Host", "Fallback")
        #expect(reference.bundleIdentifier == nil)
        #expect(makeConfiguration([reference], "100", URL(string: "https://example.com")!, "us", .shared)
            .excludedBundleIdentifiers.isEmpty)
    }

    private func configuration(_ exclusions: [String]) -> SBAppPortfolioConfiguration {
        SBAppPortfolioConfiguration(
            studioApps: apps,
            currentAppID: "100",
            developerPageURL: URL(string: "https://example.com")!,
            excludedBundleIdentifiers: exclusions
        )
    }
}
