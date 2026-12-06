import Foundation
import SwiftData

enum AppGroupConstants {
    static let identifier = "group.com.subguard.app"
    static let primaryCurrencyKey = "primaryCurrencyCode"
    static let faceIDLockKey = "faceIDLockEnabled"
    static let iCloudSyncKey = "iCloudSyncEnabled"
}

enum SharedModelContainer {
    static func sharedDefaults() -> UserDefaults {
        UserDefaults(suiteName: AppGroupConstants.identifier) ?? .standard
    }

    static func makeContainer(isUITesting: Bool = false) -> ModelContainer {
        let schema = Schema([Subscription.self])

        if isUITesting {
            let memConfig = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            do {
                return try ModelContainer(for: schema, configurations: [memConfig])
            } catch {
                fatalError("Failed to create in-memory ModelContainer: \(error)")
            }
        }

        let storeURL = resolvedStoreURL()
        let defaults = sharedDefaults()
        let wantsCloudKit = defaults.bool(forKey: AppGroupConstants.iCloudSyncKey)
            && FileManager.default.ubiquityIdentityToken != nil

        if wantsCloudKit {
            let cloudConfig = ModelConfiguration(
                schema: schema,
                url: storeURL,
                cloudKitDatabase: .automatic
            )
            if let container = try? ModelContainer(for: schema, configurations: [cloudConfig]) {
                return container
            }
        }

        let localConfig = ModelConfiguration(
            schema: schema,
            url: storeURL,
            cloudKitDatabase: .none
        )
        do {
            return try ModelContainer(for: schema, configurations: [localConfig])
        } catch {
            let fallbackConfig = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            return (try? ModelContainer(for: schema, configurations: [fallbackConfig]))
                ?? { fatalError("Unable to initialize SwiftData ModelContainer: \(error)") }()
        }
    }

    private static func resolvedStoreURL() -> URL {
        let fm = FileManager.default
        if let groupURL = fm.containerURL(forSecurityApplicationGroupIdentifier: AppGroupConstants.identifier) {
            return groupURL.appendingPathComponent("SubGuard.sqlite")
        }
        let appSupport = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fm.temporaryDirectory
        try? fm.createDirectory(at: appSupport, withIntermediateDirectories: true)
        return appSupport.appendingPathComponent("SubGuard.sqlite")
    }
}
