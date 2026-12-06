import Foundation
import SwiftData

struct SubGuardWidgetItem: Identifiable, Equatable {
    let id: UUID
    let name: String
    let formattedPrice: String
    let countdown: String
    let renewalDateShort: String
    let colorHex: String
    let iconName: String
    let isFreeTrial: Bool
    let daysRemaining: Int
    let cycleProgress: Double

    var deepLinkURL: URL {
        URL(string: "subguard://subscription/\(id.uuidString)")!
    }
}

struct SubGuardWidgetSnapshot: Equatable {
    let date: Date
    let monthlyTotalFormatted: String
    let yearlyTotalFormatted: String
    let activeCount: Int
    let upcomingItems: [SubGuardWidgetItem]
    let averageCycleProgress: Double
}

enum SubGuardWidgetSnapshotBuilder {
    static func loadFromSharedStore(isUITesting: Bool = false) -> SubGuardWidgetSnapshot {
        let container = SharedModelContainer.makeContainer(isUITesting: isUITesting)
        let context = ModelContext(container)
        let descriptor = FetchDescriptor<Subscription>()
        let all = (try? context.fetch(descriptor)) ?? []
        let currencyCode = SharedModelContainer.sharedDefaults()
            .string(forKey: AppGroupConstants.primaryCurrencyKey) ?? CurrencyCode.usd.rawValue
        return buildSnapshot(from: all, currencyCode: currencyCode)
    }

    static func buildSnapshot(
        from all: [Subscription],
        currencyCode: String,
        referenceDate: Date = Date()
    ) -> SubGuardWidgetSnapshot {
        let active = all
            .filter { $0.status == .active }
            .sorted { $0.effectiveRenewalDate(reference: referenceDate) < $1.effectiveRenewalDate(reference: referenceDate) }

        if active.isEmpty {
            return SubGuardWidgetSnapshot(
                date: referenceDate,
                monthlyTotalFormatted: CurrencyConverter.format(0, currencyCode: currencyCode),
                yearlyTotalFormatted: CurrencyConverter.format(0, currencyCode: currencyCode),
                activeCount: 0,
                upcomingItems: [],
                averageCycleProgress: 0.0
            )
        }

        let monthlyRaw = active.reduce(0.0) { $0 + $1.monthlyEquivalent(in: currencyCode) }
        let yearlyRaw = active.reduce(0.0) { $0 + $1.yearlyEquivalent(in: currencyCode) }
        let monthly = CurrencyConverter.roundValue(monthlyRaw, currencyCode: currencyCode)
        let yearly = CurrencyConverter.roundValue(yearlyRaw, currencyCode: currencyCode)
        let avgProgress = active.reduce(0.0) { $0 + $1.cycleProgress(from: referenceDate) } / Double(active.count)

        let dateFormatter = DateFormatter()
        dateFormatter.locale = Locale(identifier: "es_ES")
        dateFormatter.dateFormat = "d MMM"

        let items = active.prefix(5).map { sub in
            let days = sub.daysUntilRenewal(from: referenceDate)
            let label: String
            if days <= 0 {
                label = "HOY"
            } else if days == 1 {
                label = "Vence mañana"
            } else {
                label = sub.countdownLabel(from: referenceDate)
            }

            return SubGuardWidgetItem(
                id: sub.id,
                name: sub.name,
                formattedPrice: sub.formattedPrice,
                countdown: label,
                renewalDateShort: dateFormatter.string(from: sub.effectiveRenewalDate(reference: referenceDate)),
                colorHex: sub.colorHex,
                iconName: sub.iconName,
                isFreeTrial: sub.isFreeTrial,
                daysRemaining: days,
                cycleProgress: sub.cycleProgress(from: referenceDate)
            )
        }

        return SubGuardWidgetSnapshot(
            date: referenceDate,
            monthlyTotalFormatted: CurrencyConverter.format(monthly, currencyCode: currencyCode),
            yearlyTotalFormatted: CurrencyConverter.format(yearly, currencyCode: currencyCode),
            activeCount: active.count,
            upcomingItems: items,
            averageCycleProgress: avgProgress
        )
    }
}
