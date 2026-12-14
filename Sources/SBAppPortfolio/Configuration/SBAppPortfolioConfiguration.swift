//  SBAppPortfolioConfiguration.swift
//  SBAppPortfolio
//
//  Created by Slow Brewed Studio on 2026-08-18.

import Foundation

/// Host-supplied configuration for the "More From Us" sheet.
///
/// Construct manually for a custom studio catalog, or use
/// ``SBAppPortfolioConfiguration/slowBrewed(currentAppID:lookupCountry:urlSession:)``
/// to pull in the package's built-in Slow Brewed catalog.
public struct SBAppPortfolioConfiguration: Sendable {
    /// The full studio catalog. The package filters out
    /// ``currentAppID`` at runtime, so the host does not need to maintain
    /// per-app omission lists.
    public let studioApps: [SBAppReference]

    /// App Store ID of the host app. Excluded from the displayed list.
    public let currentAppID: String

    /// Bundle identifiers hidden by this host, normalized to lowercase and deduplicated.
    /// A reference without a bundle identifier can only be matched after App Store lookup.
    public let excludedBundleIdentifiers: Set<String>

    /// Developer page URL rendered as the "View All Our Apps" footer row.
    public let developerPageURL: URL

    /// ISO country code passed to the iTunes Lookup `country` query parameter.
    /// Defaults to `"us"`. Hosts with strong non-US traction (e.g. an app
    /// popular in CN/JP) should pass the device storefront code so users see
    /// localized metadata and prices.
    public let lookupCountry: String

    /// URLSession used by the lookup service. Inject a custom session in
    /// tests; defaults to `.shared` in production.
    public let urlSession: URLSession

    public init(
        studioApps: [SBAppReference],
        currentAppID: String,
        developerPageURL: URL,
        lookupCountry: String = "us",
        urlSession: URLSession = .shared
    ) {
        self.init(
            studioApps: studioApps,
            currentAppID: currentAppID,
            developerPageURL: developerPageURL,
            lookupCountry: lookupCountry,
            urlSession: urlSession,
            excludedBundleIdentifiers: []
        )
    }

    public init(
        studioApps: [SBAppReference],
        currentAppID: String,
        developerPageURL: URL,
        lookupCountry: String = "us",
        urlSession: URLSession = .shared,
        excludedBundleIdentifiers: [String]
    ) {
        self.studioApps = studioApps
        self.currentAppID = currentAppID
        self.developerPageURL = developerPageURL
        self.lookupCountry = lookupCountry
        self.urlSession = urlSession
        self.excludedBundleIdentifiers = Set(excludedBundleIdentifiers.compactMap(Self.normalizedBundleIdentifier))
    }

    /// Configuration backed by the package's built-in Slow Brewed catalog and
    /// developer page. Pass the host's own App Store ID as `currentAppID`
    /// so the host is excluded from the displayed rows.
    public static func slowBrewed(
        currentAppID: String,
        lookupCountry: String = "us",
        urlSession: URLSession = .shared
    ) -> SBAppPortfolioConfiguration {
        slowBrewed(currentAppID: currentAppID, lookupCountry: lookupCountry, urlSession: urlSession,
                   excludedBundleIdentifiers: [])
    }

    /// The built-in catalog with additional bundle identifier exclusions for this host.
    public static func slowBrewed(
        currentAppID: String,
        lookupCountry: String = "us",
        urlSession: URLSession = .shared,
        excludedBundleIdentifiers: [String]
    ) -> SBAppPortfolioConfiguration {
        SBAppPortfolioConfiguration(
            studioApps: SBStudioApps.slowBrewed,
            currentAppID: currentAppID,
            developerPageURL: SBStudioApps.developerPageURL,
            lookupCountry: lookupCountry,
            urlSession: urlSession,
            excludedBundleIdentifiers: excludedBundleIdentifiers
        )
    }

    /// Catalog entries eligible for lookup, excluding the host and known bundle ID matches.
    /// An entry with an unknown bundle ID remains eligible until metadata supplies one.
    public var visibleApps: [SBAppReference] {
        references(includingCurrentApp: false)
    }

    func references(includingCurrentApp: Bool) -> [SBAppReference] {
        studioApps.filter { reference in
            (includingCurrentApp || reference.appID != currentAppID) && !excludes(reference.bundleIdentifier)
        }
    }

    func excludes(_ bundleIdentifier: String?) -> Bool {
        guard !excludedBundleIdentifiers.isEmpty,
              let identifier = bundleIdentifier.flatMap(Self.normalizedBundleIdentifier) else { return false }
        return excludedBundleIdentifiers.contains(identifier)
    }

    private static func normalizedBundleIdentifier(_ bundleIdentifier: String) -> String? {
        let identifier = bundleIdentifier.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return identifier.isEmpty ? nil : identifier
    }
}
