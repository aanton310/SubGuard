import Foundation
import SwiftData

enum PreviewData {
    static func sampleSubscriptions(reference: Date = Date()) -> [Subscription] {
        let cal = Calendar.current
        func daysFromNow(_ days: Int) -> Date {
            cal.date(byAdding: .day, value: days, to: reference) ?? reference
        }

        return [
            Subscription(
                name: "ChatGPT Plus",
                serviceKey: "chatgpt_plus",
                price: 20.00,
                currencyCode: "USD",
                billingCycle: .monthly,
                nextBillingDate: daysFromNow(1),
                reminderHour: 18,
                reminderMinute: 0,
                reminderLeadTimes: [.sameDay, .oneDay],
                customReminderMessage: "Revisar si cancelar antes de las 6 PM",
                isFreeTrial: true,
                status: .active,
                category: .productivity,
                colorHex: "#10A37F",
                iconName: "brain.head.profile"
            ),
            Subscription(
                name: "Netflix",
                serviceKey: "netflix",
                price: 15.49,
                currencyCode: "USD",
                billingCycle: .monthly,
                nextBillingDate: daysFromNow(3),
                reminderHour: 9,
                reminderMinute: 30,
                reminderLeadTimes: [.oneDay, .threeDays],
                customReminderMessage: "Usar tarjeta principal para el cobro",
                isFreeTrial: false,
                status: .active,
                category: .streaming,
                colorHex: "#E50914",
                iconName: "play.rectangle.fill"
            ),
            Subscription(
                name: "Spotify",
                serviceKey: "spotify",
                price: 11.99,
                currencyCode: "USD",
                billingCycle: .monthly,
                nextBillingDate: daysFromNow(7),
                reminderHour: 10,
                reminderMinute: 0,
                reminderLeadTimes: [.oneDay],
                isFreeTrial: false,
                status: .active,
                category: .music,
                colorHex: "#1DB954",
                iconName: "waveform"
            ),
            Subscription(
                name: "PlayStation Plus",
                serviceKey: "ps_plus",
                price: 79.99,
                currencyCode: "USD",
                billingCycle: .yearly,
                nextBillingDate: daysFromNow(14),
                reminderHour: 11,
                reminderMinute: 0,
                reminderLeadTimes: [.threeDays, .oneWeek],
                isFreeTrial: false,
                status: .active,
                category: .gaming,
                colorHex: "#003791",
                iconName: "playstation.logo"
            ),
            Subscription(
                name: "iCloud+",
                serviceKey: "icloud_plus",
                price: 2.99,
                currencyCode: "USD",
                billingCycle: .monthly,
                nextBillingDate: daysFromNow(21),
                reminderHour: 9,
                reminderMinute: 0,
                reminderLeadTimes: [.oneDay],
                isFreeTrial: false,
                status: .active,
                category: .productivity,
                colorHex: "#3693F3",
                iconName: "icloud.fill"
            ),
            Subscription(
                name: "Duolingo Super",
                serviceKey: "duolingo_super",
                price: 6.99,
                currencyCode: "USD",
                billingCycle: .monthly,
                nextBillingDate: daysFromNow(5),
                reminderHour: 8,
                reminderMinute: 30,
                reminderLeadTimes: [.oneDay],
                isFreeTrial: false,
                status: .paused,
                category: .fitness,
                colorHex: "#58CC02",
                iconName: "graduationcap.fill"
            ),
            Subscription(
                name: "Max (HBO)",
                serviceKey: "max",
                price: 16.99,
                currencyCode: "USD",
                billingCycle: .monthly,
                nextBillingDate: daysFromNow(10),
                reminderHour: 9,
                reminderMinute: 0,
                reminderLeadTimes: [.oneDay],
                isFreeTrial: false,
                status: .cancelled,
                category: .streaming,
                colorHex: "#002BE7",
                iconName: "sparkles.tv.fill"
            )
        ]
    }

    @MainActor
    static func seedIfEmpty(into context: ModelContext) {
        let descriptor = FetchDescriptor<Subscription>()
        let existingCount = (try? context.fetchCount(descriptor)) ?? 0
        guard existingCount == 0 else { return }
        for item in sampleSubscriptions() {
            context.insert(item)
        }
        try? context.save()
    }
}
