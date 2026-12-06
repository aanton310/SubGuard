import StoreKit
import UIKit

@MainActor
enum ReviewPromptService {
    private static let creationCountKey = "subguard.successfulCreationCount"
    private static let hasRequestedReviewKey = "subguard.hasRequestedThirdCreationReview"

    static func recordSubscriptionCreated() {
        let args = CommandLine.arguments
        if args.contains("--uitesting") || args.contains("-uitesting") || args.contains("--uitesting-clean") {
            return
        }

        let defaults = SharedModelContainer.sharedDefaults()
        let nextCount = defaults.integer(forKey: creationCountKey) + 1
        defaults.set(nextCount, forKey: creationCountKey)

        guard nextCount == 3, !defaults.bool(forKey: hasRequestedReviewKey) else {
            return
        }

        defaults.set(true, forKey: hasRequestedReviewKey)
        if let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }) {
            if #available(iOS 18.0, *) {
                AppStore.requestReview(in: scene)
            } else {
                SKStoreReviewController.requestReview(in: scene)
            }
        }
    }
}
