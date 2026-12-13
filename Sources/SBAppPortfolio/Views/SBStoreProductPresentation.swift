#if os(iOS)
import StoreKit
import SwiftUI
import UIKit

/// Presents Apple's in-app App Store product sheet from a SwiftUI view's
/// own window, including when the view is already in a sheet.
///
/// Store this as a `@StateObject` and attach it to the originating view
/// with `sbAppStoreProductPresentation(_:)` before calling
/// `open(appID:fallback:)`. Use a separate instance per view that owns
/// the action.
@MainActor
public final class SBAppStoreProductPresentation: NSObject, ObservableObject, SKStoreProductViewControllerDelegate {
    /// Whether the requested product is still loading.
    @Published public private(set) var isLoading = false
    fileprivate weak var anchor: UIView?
    private var loadTask: Task<Void, Never>?

    public override init() {
        super.init()
    }

    /// Open the numeric App Store product identifier. If the originating
    /// view is still visible and StoreKit cannot present the product, uses
    /// the supplied fallback. Concurrent requests on this instance are ignored.
    public func open(appID: String, fallback: @escaping @MainActor () -> Void) {
        guard loadTask == nil else { return }
        guard let identifier = Int64(appID), identifier > 0,
              let window = anchor?.window,
              let presenter = Self.frontmostPresenter(in: window) else {
            fallback()
            return
        }

        let product = SKStoreProductViewController()
        product.delegate = self
        isLoading = true

        loadTask = Task { [weak self, weak window, weak presenter] in
            let loaded = (try? await product.loadProduct(withParameters: [
                SKStoreProductParameterITunesItemIdentifier: NSNumber(value: identifier)
            ])) ?? false
            guard !Task.isCancelled, let self else { return }
            self.loadTask = nil
            self.isLoading = false

            // A late response must not open another app or cover a new
            // screen after the portfolio, row, or originating sheet closed.
            guard let window, let presenter,
                  self.anchor?.window === window,
                  Self.frontmostPresenter(in: window) === presenter else { return }

            if loaded {
                presenter.present(product, animated: true)
            } else {
                fallback()
            }
        }
    }

    fileprivate func cancelLoad() {
        loadTask?.cancel()
        loadTask = nil
        isLoading = false
    }

    public nonisolated func productViewControllerDidFinish(
        _ viewController: SKStoreProductViewController
    ) {
        Task { @MainActor in
            viewController.dismiss(animated: true)
        }
    }

    private static func frontmostPresenter(in window: UIWindow) -> UIViewController? {
        guard var controller = window.rootViewController else { return nil }
        while let presented = controller.presentedViewController {
            controller = presented
        }
        guard !controller.isBeingDismissed,
              controller.viewIfLoaded?.window === window else { return nil }
        return controller
    }
}

@MainActor
private struct SBStoreProductAnchor: UIViewRepresentable {
    let presentation: SBAppStoreProductPresentation

    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {
        presentation.anchor = view
    }
}

public extension View {
    /// Anchors an in-app App Store product presentation to this view's
    /// window without changing the layout or accepting input.
    @MainActor
    func sbAppStoreProductPresentation(
        _ presentation: SBAppStoreProductPresentation
    ) -> some View {
        background(SBStoreProductAnchor(presentation: presentation))
            .onDisappear { presentation.cancelLoad() }
    }
}
#endif
