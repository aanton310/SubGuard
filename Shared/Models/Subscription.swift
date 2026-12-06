import Foundation
import SwiftData
import SwiftUI

@Model
final class Subscription {
    var id: UUID = UUID()
    var name: String = ""
    var serviceKey: String?
    var price: Double = 0.0
    var currencyCode: String = "USD"
    var billingCycleRaw: String = BillingCycle.monthly.rawValue
    var customIntervalDays: Int = 30
    var nextBillingDate: Date = Date()
    var reminderHour: Int = 9
    var reminderMinute: Int = 0
    var reminderOffsetsCSV: String = "1,3"
    var customReminderMessage: String = ""
    var isFreeTrial: Bool = false
    var statusRaw: String = SubscriptionStatus.active.rawValue
    var categoryRaw: String = ServiceCategory.other.rawValue
    var colorHex: String = "#38BDF8"
    var iconName: String = "creditcard.fill"
    var notes: String = ""
    var createdAt: Date = Date()
    var calendarEventIdentifier: String?
    var isSample: Bool = false

    init(
        id: UUID = UUID(),
        name: String,
        serviceKey: String? = nil,
        price: Double,
        currencyCode: String = "USD",
        billingCycle: BillingCycle = .monthly,
        customIntervalDays: Int = 30,
        nextBillingDate: Date,
        reminderHour: Int = 9,
        reminderMinute: Int = 0,
        reminderLeadTimes: [ReminderLeadTime] = [.oneDay, .threeDays],
        customReminderMessage: String = "",
        isFreeTrial: Bool = false,
        status: SubscriptionStatus = .active,
        category: ServiceCategory = .other,
        colorHex: String = "#38BDF8",
        iconName: String = "creditcard.fill",
        notes: String = "",
        createdAt: Date = Date(),
        calendarEventIdentifier: String? = nil,
        isSample: Bool = false
    ) {
        self.id = id
        self.name = name
        self.serviceKey = serviceKey
        self.price = price
        self.currencyCode = currencyCode
        self.billingCycleRaw = billingCycle.rawValue
        self.customIntervalDays = max(customIntervalDays, 1)
        self.nextBillingDate = nextBillingDate
        self.reminderHour = reminderHour
        self.reminderMinute = reminderMinute
        self.reminderOffsetsCSV = reminderLeadTimes
            .map { String($0.rawValue) }
            .joined(separator: ",")
        self.customReminderMessage = customReminderMessage
        self.isFreeTrial = isFreeTrial
        self.statusRaw = status.rawValue
        self.categoryRaw = category.rawValue
        self.colorHex = colorHex
        self.iconName = iconName
        self.notes = notes
        self.createdAt = createdAt
        self.calendarEventIdentifier = calendarEventIdentifier
        self.isSample = isSample
    }

    var billingCycle: BillingCycle {
        get { BillingCycle(rawValue: billingCycleRaw) ?? .monthly }
        set { billingCycleRaw = newValue.rawValue }
    }

    var status: SubscriptionStatus {
        get { SubscriptionStatus(rawValue: statusRaw) ?? .active }
        set { statusRaw = newValue.rawValue }
    }

    var category: ServiceCategory {
        get { ServiceCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }

    var brandColor: Color {
        Color(hex: colorHex)
    }

    var reminderLeadTimes: [ReminderLeadTime] {
        get {
            let parsed = reminderOffsetsCSV
                .split(separator: ",")
                .compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
                .compactMap { ReminderLeadTime(rawValue: $0) }
            return parsed.isEmpty ? [.oneDay] : parsed
        }
        set {
            let unique = Array(Set(newValue)).sorted { $0.rawValue < $1.rawValue }
            reminderOffsetsCSV = unique.map { String($0.rawValue) }.joined(separator: ",")
        }
    }

    var formattedPrice: String {
        CurrencyConverter.format(price, currencyCode: currencyCode)
    }

    func monthlyEquivalent(in targetCurrencyCode: String) -> Double {
        let converted = CurrencyConverter.convert(price, from: currencyCode, to: targetCurrencyCode)
        return converted * billingCycle.monthlyMultiplier(customDays: customIntervalDays)
    }

    func yearlyEquivalent(in targetCurrencyCode: String) -> Double {
        monthlyEquivalent(in: targetCurrencyCode) * 12.0
    }

    func effectiveRenewalDate(reference: Date = Date()) -> Date {
        let cal = Calendar.current
        let startOfRef = cal.startOfDay(for: reference)
        var candidate = nextBillingDate
        guard status == .active else { return candidate }
        var guardIterations = 0
        while cal.startOfDay(for: candidate) < startOfRef && guardIterations < 120 {
            candidate = billingCycle.nextDate(after: candidate, customDays: customIntervalDays, calendar: cal)
            guardIterations += 1
        }
        return candidate
    }

    func daysUntilRenewal(from reference: Date = Date()) -> Int {
        let cal = Calendar.current
        let start = cal.startOfDay(for: reference)
        let target = cal.startOfDay(for: effectiveRenewalDate(reference: reference))
        return cal.dateComponents([.day], from: start, to: target).day ?? 0
    }

    func countdownLabel(from reference: Date = Date()) -> String {
        if status != .active {
            return status.displayName
        }
        let days = daysUntilRenewal(from: reference)
        switch days {
        case ...0:
            return "Vence hoy"
        case 1:
            return "Mañana"
        case 2...6:
            return "En \(days) días"
        case 7...13:
            return "En 1 semana"
        case 14...20:
            return "En 2 semanas"
        case 21...29:
            return "En \(days) días"
        default:
            let months = max(1, days / 30)
            return months == 1 ? "En 1 mes" : "En \(months) meses"
        }
    }

    func cycleProgress(from reference: Date = Date()) -> Double {
        let totalDays = Double(max(billingCycle.cycleDays(customDays: customIntervalDays), 1))
        let remaining = Double(max(daysUntilRenewal(from: reference), 0))
        let elapsed = max(0, totalDays - remaining)
        return min(max(elapsed / totalDays, 0.06), 1.0)
    }

    func smartReminderMessage() -> String {
        let trimmed = customReminderMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            return trimmed
        }
        if isFreeTrial {
            return "Tu prueba gratuita de \(name) (\(formattedPrice)) está por terminar. Cancela antes del cobro si no deseas continuar."
        }
        return "Tu suscripción a \(name) se renovará por \(formattedPrice) (\(billingCycle.displayName.lowercased()))."
    }

    var reminderTimeFormatted: String {
        String(format: "%02d:%02d", reminderHour, reminderMinute)
    }
}
