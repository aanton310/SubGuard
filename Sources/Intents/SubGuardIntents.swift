import AppIntents
import Foundation
import SwiftData

struct NextSubscriptionIntent: AppIntent {
    static var title: LocalizedStringResource = "Próxima suscripción"
    static var description = IntentDescription("Consulta cuál es la próxima suscripción por vencer en SubGuard.")
    static var openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let container = SharedModelContainer.makeContainer()
        let context = container.mainContext
        let descriptor = FetchDescriptor<Subscription>()
        let all = (try? context.fetch(descriptor)) ?? []
        let active = all
            .filter { $0.status == .active }
            .sorted { $0.effectiveRenewalDate() < $1.effectiveRenewalDate() }

        guard let next = active.first else {
            return .result(dialog: "No tienes suscripciones activas registradas en SubGuard.")
        }

        let countdown = next.countdownLabel().lowercased()
        let trialNote = next.isFreeTrial ? " Es una prueba gratuita." : ""
        return .result(
            dialog: "Tu próxima renovación es \(next.name) por \(next.formattedPrice), \(countdown).\(trialNote)"
        )
    }
}

struct MonthlySpendingIntent: AppIntent {
    static var title: LocalizedStringResource = "Gasto mensual en suscripciones"
    static var description = IntentDescription("Consulta tu gasto mensual y anual estimado en SubGuard.")
    static var openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let container = SharedModelContainer.makeContainer()
        let context = container.mainContext
        let descriptor = FetchDescriptor<Subscription>()
        let all = (try? context.fetch(descriptor)) ?? []
        let active = all.filter { $0.status == .active }

        let currencyCode = SharedModelContainer.sharedDefaults()
            .string(forKey: AppGroupConstants.primaryCurrencyKey) ?? CurrencyCode.usd.rawValue

        let monthly = active.reduce(0.0) { $0 + $1.monthlyEquivalent(in: currencyCode) }
        let yearly = monthly * 12.0

        let formattedMonthly = CurrencyConverter.format(monthly, currencyCode: currencyCode)
        let formattedYearly = CurrencyConverter.format(yearly, currencyCode: currencyCode)

        return .result(
            dialog: "Tienes \(active.count) suscripciones activas. Tu gasto mensual estimado es \(formattedMonthly) y \(formattedYearly) al año."
        )
    }
}

struct SubGuardShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: NextSubscriptionIntent(),
            phrases: [
                "Cuál es mi próxima suscripción en \(.applicationName)",
                "Próxima renovación en \(.applicationName)"
            ],
            shortTitle: "Próxima suscripción",
            systemImageName: "bell.badge.fill"
        )
        AppShortcut(
            intent: MonthlySpendingIntent(),
            phrases: [
                "Cuánto gasto en suscripciones este mes en \(.applicationName)",
                "Gasto mensual en \(.applicationName)"
            ],
            shortTitle: "Gasto mensual",
            systemImageName: "chart.pie.fill"
        )
    }
}
