#if os(iOS) || os(macOS)
import SwiftUI
import Testing

@testable import SBAppPortfolio

@MainActor
struct ActionPillLoadingLayoutTests {
    @Test(arguments: ["GET", "LADEN", "US$123.45"], [DynamicTypeSize.large, .accessibility3])
    func loadingAndResetKeepTheIdlePillFootprint(
        title: String, typeSize: DynamicTypeSize
    ) throws {
        guard #available(macOS 13, *) else { return }

        @available(macOS 13, *)
        func dimensions(_ loading: Bool) throws -> CGSize {
            let renderer = ImageRenderer(
                content: SBAppPortfolioActionPill(title: title, isLoading: loading)
                    .environment(\.dynamicTypeSize, typeSize)
            )
            renderer.scale = 2
            let image = try #require(renderer.cgImage)
            return CGSize(width: image.width, height: image.height)
        }

        let idle = try dimensions(false)
        let loading = try dimensions(true)
        let reset = try dimensions(false)
        #expect(idle.width > 0 && idle.height > 0)
        #expect(loading == idle)
        #expect(reset == idle)
    }
}
#endif
