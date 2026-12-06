import SwiftData
import SwiftUI

@main
struct SubGuardApp: App {
    private let container: ModelContainer
    private let isUITesting: Bool
    private let forcedColorScheme: ColorScheme?

    init() {
        let args = CommandLine.arguments
        let uiTesting = args.contains("--uitesting") || args.contains("-uitesting")
        self.isUITesting = uiTesting

        if args.contains("-darkMode") {
            self.forcedColorScheme = .dark
        } else if args.contains("-lightMode") {
            self.forcedColorScheme = .light
        } else {
            self.forcedColorScheme = nil
        }

        let modelContainer = SharedModelContainer.makeContainer(isUITesting: uiTesting)
        if uiTesting {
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

    @AppStorage(AppGroupConstants.primaryCurrencyKey, store: SharedModelContainer.sharedDefaults())
    private var primaryCurrencyCode = CurrencyCode.usd.rawValue

    @AppStorage(AppGroupConstants.faceIDLockKey, store: SharedModelContainer.sharedDefaults())
    private var faceIDLockEnabled = false

    @AppStorage(AppGroupConstants.iCloudSyncKey, store: SharedModelContainer.sharedDefaults())
    private var iCloudSyncEnabled = false

    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var lockManager = BiometricAuthManager()
    @State private var selectedTab = 0

    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                DashboardView(primaryCurrencyCode: $primaryCurrencyCode)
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
                    lockManager: lockManager
                )
                .tabItem {
                    Label("Ajustes", systemImage: "gearshape.fill")
                }
                .tag(2)
            }
            .tint(SubGuardTheme.accent)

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
}
