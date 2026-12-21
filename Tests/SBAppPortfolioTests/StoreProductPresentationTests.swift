#if os(iOS)
import SBAppPortfolio
import Testing

@MainActor
struct StoreProductPresentationTests {
    @Test
    func invalidStoreIDUsesTheFallback() {
        let presentation = SBAppStoreProductPresentation()
        var fallbackCount = 0

        presentation.open(appID: "not-an-app-id") { fallbackCount += 1 }

        #expect(fallbackCount == 1)
        #expect(!presentation.isLoading)
    }

    @Test
    func missingWindowUsesTheFallbackInsteadOfAWindowFromAnotherScene() {
        let presentation = SBAppStoreProductPresentation()
        var fallbackCount = 0

        presentation.open(appID: "1000808993") { fallbackCount += 1 }

        #expect(fallbackCount == 1)
        #expect(!presentation.isLoading)
    }
}
#endif
