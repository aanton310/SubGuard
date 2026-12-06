import SwiftData
import SwiftUI
import UIKit
import UserNotifications

final class SubGuardAppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        Task { @MainActor in
            NotificationManager.shared.configureDelegate()
        }
        return true
    }
}

@main
struct SubGuardApp: App {
    @UIApplicationDelegateAdaptor(SubGuardAppDelegate.self) private var appDelegate

    private let container: ModelContainer
    private let isUITesting: Bool
    private let forcedColorScheme: ColorScheme?

    init() {
        let args = CommandLine.arguments
        let cleanTesting = args.contains("--uitesting-clean")
        let uiTesting = cleanTesting || args.contains("--uitesting") || args.contains("-uitesting")
        self.isUITesting = uiTesting

        if args.contains("-darkMode") {
            self.forcedColorScheme = .dark
        } else if args.contains("-lightMode") {
            self.forcedColorScheme = .light
        } else {
            self.forcedColorScheme = nil
        }

        let modelContainer = SharedModelContainer.makeContainer(isUITesting: uiTesting)
        let defaults = SharedModelContainer.sharedDefaults()
        if cleanTesting {
            defaults.set(false, forKey: "hasCompletedOnboarding")
        } else if uiTesting {
            defaults.set(true, forKey: "hasCompletedOnboarding")
            PreviewData.seedIfEmpty(into: modelContainer.mainContext)
        }
        self.container = modelContainer
    }

    var body: some Scene {
        WindowGroup {
            RootContentView(
                isUITesting: isUITesting,
                forcedColorScheme: forcedColorScheme
            )
        }
        .modelContainer(container)
    }
}

struct RootContentView: View {
    let isUITesting: Bool
    let forcedColorScheme: ColorScheme?

    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase

    @AppStorage("hasCompletedOnboarding", store: SharedModelContainer.sharedDefaults())
    private var hasCompletedOnboarding = false

    @AppStorage(AppGroupConstants.primaryCurrencyKey, store: SharedModelContainer.sharedDefaults())
    private var primaryCurrencyCode = CurrencyCode.usd.rawValue

    @AppStorage(AppGroupConstants.faceIDLockKey, store: SharedModelContainer.sharedDefaults())
    private var faceIDLockEnabled = false

    @AppStorage(AppGroupConstants.iCloudSyncKey, store: SharedModelContainer.sharedDefaults())
    private var iCloudSyncEnabled = false

    @StateObject private var lockManager = BiometricAuthManager()
    @State private var selectedTab = 0
    @State private var deepLinkedSubscriptionID: UUID?
    @State private var deepLinkOpenAdd = false
    @State private var onboardingToastPayload: (Subscription, NotificationScheduleOutcome)?

    var body: some View {
        ZStack {
            if !hasCompletedOnboarding {
                OnboardingFlowView(
                    defaultCurrencyCode: primaryCurrencyCode,
                    onExploreWithSamples: {
                        PreviewData.seedIfEmpty(into: modelContext)
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.88)) {
                            hasCompletedOnboarding = true
                        }
                    },
                    onCompleted: { createdSub, outcome in
                        if let createdSub, let outcome {
                            onboardingToastPayload = (createdSub, outcome)
                        }
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.88)) {
                            hasCompletedOnboarding = true
                        }
                    }
                )
                .transition(.opacity)
            } else {
                TabView(selection: $selectedTab) {
                    DashboardView(
                        primaryCurrencyCode: $primaryCurrencyCode,
                        deepLinkedSubscriptionID: $deepLinkedSubscriptionID,
                        deepLinkOpenAdd: $deepLinkOpenAdd,
                        externalToastPayload: $onboardingToastPayload
                    )
                    .tabItem {
                        Label("Inicio", systemImage: "creditcard.fill")
                    }
                    .tag(0)

                    AnalyticsView(primaryCurrencyCode: primaryCurrencyCode)
                        .tabItem {
                            Label("Analíticas", systemImage: "chart.pie.fill")
                        }
                        .tag(1)

                    SettingsView(
                        primaryCurrencyCode: $primaryCurrencyCode,
                        faceIDLockEnabled: $faceIDLockEnabled,
                        iCloudSyncEnabled: $iCloudSyncEnabled,
                        hasCompletedOnboarding: $hasCompletedOnboarding,
                        lockManager: lockManager
                    )
                    .tabItem {
                        Label("Ajustes", systemImage: "gearshape.fill")
                    }
                    .tag(2)
                }
                .tint(SubGuardTheme.accent)
            }

            if faceIDLockEnabled && !lockManager.isUnlocked && !isUITesting {
                BiometricLockView(
                    biometryLabel: lockManager.biometryLabel,
                    biometryIconName: lockManager.biometryIconName,
                    authError: lockManager.authError
                ) {
                    lockManager.authenticate()
                }
                .transition(.opacity)
            }
        }
        .preferredColorScheme(forcedColorScheme)
        .onOpenURL { url in
            handleDeepLink(url)
        }
        .onReceive(NotificationCenter.default.publisher(for: NotificationManager.didTapNotificationSubscriptionNotification)) { note in
            if let idString = note.userInfo?["subscriptionID"] as? String,
               let uuid = UUID(uuidString: idString) {
                hasCompletedOnboarding = true
                selectedTab = 0
                deepLinkedSubscriptionID = uuid
            }
        }
        .onAppear {
            if faceIDLockEnabled && !lockManager.isUnlocked && !isUITesting {
                lockManager.authenticate()
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .background && faceIDLockEnabled && !isUITesting {
                lockManager.lock()
            } else if newPhase == .active && faceIDLockEnabled && !lockManager.isUnlocked && !isUITesting {
                lockManager.authenticate()
            }
        }
    }

    private func handleDeepLink(_ url: URL) {
        guard url.scheme == "subguard" else { return }
        hasCompletedOnboarding = true
        selectedTab = 0

        if url.host == "add" {
            deepLinkOpenAdd = true
        } else if url.host == "subscription",
                  let idString = url.pathComponents.last,
                  let uuid = UUID(uuidString: idString) {
            deepLinkedSubscriptionID = uuid
        }
    }
}
