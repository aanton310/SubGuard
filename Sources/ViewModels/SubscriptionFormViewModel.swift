import Foundation
import SwiftData
import SwiftUI
import WidgetKit

@MainActor
final class SubscriptionFormViewModel: ObservableObject {
    @Published var name: String = ""
    @Published var serviceKey: String?
    @Published var priceText: String = ""
    @Published var currencyCode: String
    @Published var billingCycle: BillingCycle = .monthly
    @Published var customIntervalDays: Int = 30
    @Published var nextBillingDate: Date = Calendar.current.date(byAdding: .month, value: 1, to: Date()) ?? Date()
    @Published var reminderTime: Date
    @Published var selectedLeadTimes: Set<ReminderLeadTime> = [.oneDay, .threeDays]
    @Published var customReminderMessage: String = ""
    @Published var isFreeTrial: Bool = false
    @Published var category: ServiceCategory = .streaming
    @Published var brandColor: Color = Color(hex: "#38BDF8")
    @Published var iconName: String = "creditcard.fill"
    @Published var notes: String = ""

    private let editingSubscription: Subscription?

    var isEditing: Bool { editingSubscription != nil }

    init(subscription: Subscription? = nil, defaultCurrencyCode: String = "USD") {
        self.editingSubscription = subscription
        let cal = Calendar.current
        let defaultTime = cal.date(bySettingHour: 9, minute: 0, second: 0, of: Date()) ?? Date()

        if let sub = subscription {
            self.name = sub.name
            self.serviceKey = sub.serviceKey
            self.priceText = String(format: "%.2f", sub.price)
            self.currencyCode = sub.currencyCode
            self.billingCycle = sub.billingCycle
            self.customIntervalDays = sub.customIntervalDays
            self.nextBillingDate = sub.nextBillingDate
            self.reminderTime = cal.date(bySettingHour: sub.reminderHour, minute: sub.reminderMinute, second: 0, of: Date()) ?? defaultTime
            self.selectedLeadTimes = Set(sub.reminderLeadTimes)
            self.customReminderMessage = sub.customReminderMessage
            self.isFreeTrial = sub.isFreeTrial
            self.category = sub.category
            self.brandColor = sub.brandColor
            self.iconName = sub.iconName
            self.notes = sub.notes
        } else {
            self.currencyCode = defaultCurrencyCode
            self.reminderTime = defaultTime
        }
    }

    func applyCatalogService(_ service: CatalogService) {
        serviceKey = service.key
        name = service.name
        category = service.category
        billingCycle = service.suggestedCycle
        brandColor = Color(hex: service.colorHex)
        iconName = service.iconName
        let convertedPrice = CurrencyConverter.convert(service.defaultPriceUSD, from: "USD", to: currencyCode)
        priceText = String(format: "%.2f", convertedPrice)
        HapticManager.selection()
    }

    var parsedPrice: Double {
        let normalized = priceText.replacingOccurrences(of: ",", with: ".")
        return max(Double(normalized) ?? 0.0, 0.0)
    }

    var estimatedYearlyInSelectedCurrency: Double {
        let monthly = parsedPrice * billingCycle.monthlyMultiplier(customDays: customIntervalDays)
        return CurrencyConverter.roundValue(monthly * 12.0, currencyCode: currencyCode)
    }

    var isValid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && parsedPrice >= 0
    }

    func toggleLeadTime(_ leadTime: ReminderLeadTime) {
        if selectedLeadTimes.contains(leadTime) {
            if selectedLeadTimes.count > 1 {
                selectedLeadTimes.remove(leadTime)
            }
        } else {
            selectedLeadTimes.insert(leadTime)
        }
        HapticManager.selection()
    }

    var smartPreviewMessage: String {
        let trimmed = customReminderMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        let displayName = name.isEmpty ? "esta suscripción" : name
        let formatted = CurrencyConverter.format(parsedPrice, currencyCode: currencyCode)
        if isFreeTrial {
            return "Tu prueba gratuita de \(displayName) (\(formatted)) está por terminar."
        }
        return "Tu suscripción a \(displayName) se renovará por \(formatted)."
    }

    func save(into context: ModelContext) async -> (Subscription, NotificationScheduleOutcome) {
        let cal = Calendar.current
        let hour = cal.component(.hour, from: reminderTime)
        let minute = cal.component(.minute, from: reminderTime)
        let leadTimes = selectedLeadTimes.sorted { $0.rawValue < $1.rawValue }
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let hex = brandColor.toHex()

        let target: Subscription
        if let existing = editingSubscription {
            existing.name = trimmedName
            existing.serviceKey = serviceKey
            existing.price = parsedPrice
            existing.currencyCode = currencyCode
            existing.billingCycle = billingCycle
            existing.customIntervalDays = max(customIntervalDays, 1)
            existing.nextBillingDate = nextBillingDate
            existing.reminderHour = hour
            existing.reminderMinute = minute
            existing.reminderLeadTimes = leadTimes
            existing.customReminderMessage = customReminderMessage
            existing.isFreeTrial = isFreeTrial
            existing.category = category
            existing.colorHex = hex
            existing.iconName = iconName
            existing.notes = notes
            existing.isSample = false
            target = existing
        } else {
            let newSub = Subscription(
                name: trimmedName,
                serviceKey: serviceKey,
                price: parsedPrice,
                currencyCode: currencyCode,
                billingCycle: billingCycle,
                customIntervalDays: max(customIntervalDays, 1),
                nextBillingDate: nextBillingDate,
                reminderHour: hour,
                reminderMinute: minute,
                reminderLeadTimes: leadTimes,
                customReminderMessage: customReminderMessage,
                isFreeTrial: isFreeTrial,
                status: .active,
                category: category,
                colorHex: hex,
                iconName: iconName,
                notes: notes,
                isSample: false
            )
            context.insert(newSub)
            target = newSub
            ReviewPromptService.recordSubscriptionCreated()
        }

        try? context.save()
        HapticManager.notify(.success)
        WidgetCenter.shared.reloadAllTimelines()

        let outcome = await NotificationManager.shared.scheduleNotifications(for: target)
        return (target, outcome)
    }
}
