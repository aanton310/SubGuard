import Foundation
import SwiftData
import SwiftUI
import WidgetKit

struct CategorySpend: Identifiable {
    let category: ServiceCategory
    let monthlyTotal: Double
    let percentage: Double
    var id: String { category.rawValue }
}

struct MonthlyProjectionPoint: Identifiable {
    let monthLabel: String
    let date: Date
    let projectedSpend: Double
    var id: String { monthLabel }
}

enum DashboardScope: String, CaseIterable, Identifiable {
    case active = "Activas"
    case history = "Historial"
    var id: String { rawValue }
}

@MainActor
final class DashboardViewModel: ObservableObject {
    @Published var searchText = ""
    @Published var selectedCategory: ServiceCategory?
    @Published var scope: DashboardScope = .active

    func activeSubscriptions(from all: [Subscription]) -> [Subscription] {
        all
            .filter { $0.status == .active }
            .sorted { $0.effectiveRenewalDate() < $1.effectiveRenewalDate() }
    }

    func historySubscriptions(from all: [Subscription]) -> [Subscription] {
        all
            .filter { $0.status != .active }
            .sorted { $0.createdAt > $1.createdAt }
    }

    func filteredSubscriptions(from all: [Subscription]) -> [Subscription] {
        let base = scope == .active ? activeSubscriptions(from: all) : historySubscriptions(from: all)
        return base.filter { sub in
            let matchesCategory = selectedCategory == nil || sub.category == selectedCategory
            let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            let matchesQuery = query.isEmpty || sub.name.localizedCaseInsensitiveContains(query)
            return matchesCategory && matchesQuery
        }
    }

    func totalMonthlySpend(from all: [Subscription], currencyCode: String) -> Double {
        activeSubscriptions(from: all)
            .reduce(0.0) { $0 + $1.monthlyEquivalent(in: currencyCode) }
    }

    func totalYearlySpend(from all: [Subscription], currencyCode: String) -> Double {
        totalMonthlySpend(from: all, currencyCode: currencyCode) * 12.0
    }

    func upcomingCountWithin7Days(from all: [Subscription]) -> Int {
        activeSubscriptions(from: all)
            .filter { $0.daysUntilRenewal() <= 7 }
            .count
    }

    func freeTrialCount(from all: [Subscription]) -> Int {
        activeSubscriptions(from: all)
            .filter(\.isFreeTrial)
            .count
    }

    func categoryBreakdown(from all: [Subscription], currencyCode: String) -> [CategorySpend] {
        let active = activeSubscriptions(from: all)
        let total = max(totalMonthlySpend(from: all, currencyCode: currencyCode), 0.0001)

        return ServiceCategory.allCases.compactMap { category in
            let sum = active
                .filter { $0.category == category }
                .reduce(0.0) { $0 + $1.monthlyEquivalent(in: currencyCode) }
            guard sum > 0 else { return nil }
            return CategorySpend(
                category: category,
                monthlyTotal: sum,
                percentage: (sum / total) * 100.0
            )
        }
        .sorted { $0.monthlyTotal > $1.monthlyTotal }
    }

    func sixMonthProjection(from all: [Subscription], currencyCode: String) -> [MonthlyProjectionPoint] {
        let active = activeSubscriptions(from: all)
        let cal = Calendar.current
        let now = Date()
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_ES")
        formatter.dateFormat = "MMM"

        return (0..<6).compactMap { offset in
            guard let monthDate = cal.date(byAdding: .month, value: offset, to: now),
                  let monthInterval = cal.dateInterval(of: .month, for: monthDate) else {
                return nil
            }
            var monthTotal = 0.0
            for sub in active {
                var occurrence = sub.effectiveRenewalDate(reference: monthInterval.start)
                var safety = 0
                while occurrence < monthInterval.end && safety < 10 {
                    if occurrence >= monthInterval.start {
                        monthTotal += CurrencyConverter.convert(sub.price, from: sub.currencyCode, to: currencyCode)
                    }
                    occurrence = sub.billingCycle.nextDate(after: occurrence, customDays: sub.customIntervalDays, calendar: cal)
                    safety += 1
                }
            }
            let label = formatter.string(from: monthDate).capitalized
            return MonthlyProjectionPoint(
                monthLabel: label,
                date: monthDate,
                projectedSpend: monthTotal
            )
        }
    }

    func updateStatus(_ subscription: Subscription, to newStatus: SubscriptionStatus, context: ModelContext) {
        subscription.status = newStatus
        try? context.save()
        HapticManager.impact(.medium)
        WidgetCenter.shared.reloadAllTimelines()
        Task {
            if newStatus == .active {
                await NotificationManager.shared.scheduleNotifications(for: subscription)
            } else {
                NotificationManager.shared.cancelNotifications(for: subscription.id)
            }
        }
    }

    func delete(_ subscription: Subscription, context: ModelContext) {
        let id = subscription.id
        NotificationManager.shared.cancelNotifications(for: id)
        context.delete(subscription)
        try? context.save()
        HapticManager.notify(.warning)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
