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

struct SaveToastState: Equatable {
    let message: String
    let isWarning: Bool
    let showSettingsButton: Bool
}

@MainActor
final class DashboardViewModel: ObservableObject {
    @Published var searchText = ""
    @Published var selectedCategory: ServiceCategory?
    @Published var scope: DashboardScope = .active
    @Published var saveToast: SaveToastState?

    private var toastDismissWorkItem: DispatchWorkItem?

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

    func hasSampleSubscriptions(in all: [Subscription]) -> Bool {
        all.contains(where: \.isSample)
    }

    func filteredSubscriptions(from all: [Subscription]) -> [Subscription] {
        let base = scope == .active ? activeSubscriptions(from: all) : historySubscriptions(from: all)
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return base.filter { sub in
            let matchesCategory = selectedCategory == nil || sub.category == selectedCategory
            let matchesQuery = query.isEmpty || sub.name.localizedCaseInsensitiveContains(query)
            return matchesCategory && matchesQuery
        }
    }

    func totalMonthlySpend(from all: [Subscription], currencyCode: String) -> Double {
        let raw = activeSubscriptions(from: all)
            .reduce(0.0) { $0 + $1.monthlyEquivalent(in: currencyCode) }
        return CurrencyConverter.roundValue(raw, currencyCode: currencyCode)
    }

    func totalYearlySpend(from all: [Subscription], currencyCode: String) -> Double {
        let raw = activeSubscriptions(from: all)
            .reduce(0.0) { $0 + $1.yearlyEquivalent(in: currencyCode) }
        return CurrencyConverter.roundValue(raw, currencyCode: currencyCode)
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
            let roundedSum = CurrencyConverter.roundValue(sum, currencyCode: currencyCode)
            return CategorySpend(
                category: category,
                monthlyTotal: roundedSum,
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
                projectedSpend: CurrencyConverter.roundValue(monthTotal, currencyCode: currencyCode)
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
                _ = await NotificationManager.shared.scheduleNotifications(for: subscription)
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

    func clearSamples(from all: [Subscription], context: ModelContext) {
        for sub in all where sub.isSample {
            NotificationManager.shared.cancelNotifications(for: sub.id)
            context.delete(sub)
        }
        try? context.save()
        HapticManager.notify(.success)
        WidgetCenter.shared.reloadAllTimelines()
    }

    func showConfirmationToast(for subscription: Subscription, outcome: NotificationScheduleOutcome) {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_ES")
        formatter.dateFormat = "d MMM"

        let targetDate = subscription.effectiveRenewalDate()
        let dateStr = formatter.string(from: targetDate)
        let timeStr = subscription.reminderTimeFormatted

        let toast: SaveToastState
        switch outcome {
        case .permissionDenied:
            toast = SaveToastState(
                message: "Guardada. Activa notificaciones en Ajustes para recibir tu alerta de las \(timeStr).",
                isWarning: true,
                showSettingsButton: true
            )
        default:
            toast = SaveToastState(
                message: "Listo, te avisaremos el \(dateStr) a las \(timeStr)",
                isWarning: false,
                showSettingsButton: false
            )
        }

        toastDismissWorkItem?.cancel()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            saveToast = toast
        }
        let work = DispatchWorkItem { [weak self] in
            withAnimation(.easeOut(duration: 0.25)) {
                self?.saveToast = nil
            }
        }
        toastDismissWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 5.0, execute: work)
    }

    func dismissToast() {
        toastDismissWorkItem?.cancel()
        withAnimation(.easeOut(duration: 0.2)) {
            saveToast = nil
        }
    }
}
