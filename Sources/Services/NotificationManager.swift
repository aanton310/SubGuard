import Foundation
import UserNotifications

enum NotificationScheduleOutcome: Equatable {
    case scheduled(nextFireDate: Date?)
    case permissionDenied
    case skippedForTesting
    case inactive
}

@MainActor
final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()

    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined

    private let center = UNUserNotificationCenter.current()

    private var isUITesting: Bool {
        let args = CommandLine.arguments
        return args.contains("--uitesting")
            || args.contains("-uitesting")
            || args.contains("--uitesting-clean")
    }

    private init() {}

    func refreshAuthorizationStatus() async {
        let settings = await center.notificationSettings()
        authorizationStatus = settings.authorizationStatus
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        if isUITesting {
            return true
        }
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            await refreshAuthorizationStatus()
            return granted
        } catch {
            return false
        }
    }

    func cancelNotifications(for subscriptionID: UUID) {
        let prefix = "subguard.\(subscriptionID.uuidString)."
        center.getPendingNotificationRequests { [center] requests in
            let ids = requests
                .map(\.identifier)
                .filter { $0.hasPrefix(prefix) }
            if !ids.isEmpty {
                center.removePendingNotificationRequests(withIdentifiers: ids)
            }
        }
    }

    @discardableResult
    func scheduleNotifications(for subscription: Subscription) async -> NotificationScheduleOutcome {
        cancelNotifications(for: subscription.id)
        guard subscription.status == .active else { return .inactive }

        if isUITesting {
            return .skippedForTesting
        }

        let settings = await center.notificationSettings()
        authorizationStatus = settings.authorizationStatus
        if settings.authorizationStatus == .notDetermined {
            let granted = await requestAuthorization()
            guard granted else { return .permissionDenied }
        } else if settings.authorizationStatus == .denied {
            return .permissionDenied
        }

        let cal = Calendar.current
        let renewalDate = subscription.effectiveRenewalDate()
        let now = Date()
        var earliestFireDate: Date?

        for leadTime in subscription.reminderLeadTimes {
            guard let targetDay = cal.date(byAdding: .day, value: -leadTime.rawValue, to: renewalDate) else {
                continue
            }

            var components = cal.dateComponents([.year, .month, .day], from: targetDay)
            components.hour = subscription.reminderHour
            components.minute = subscription.reminderMinute
            components.second = 0

            guard let fireDate = cal.date(from: components), fireDate > now else {
                continue
            }

            if earliestFireDate == nil || fireDate < earliestFireDate! {
                earliestFireDate = fireDate
            }

            let content = UNMutableNotificationContent()
            if subscription.isFreeTrial {
                content.title = "Prueba gratuita por vencer: \(subscription.name)"
            } else {
                content.title = "Renovación próxima: \(subscription.name)"
            }
            content.subtitle = "\(leadTime.displayName) · \(subscription.formattedPrice)"
            content.body = subscription.smartReminderMessage()
            content.sound = .default
            content.userInfo = ["subscriptionID": subscription.id.uuidString]

            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let identifier = "subguard.\(subscription.id.uuidString).\(leadTime.rawValue)"
            let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

            try? await center.add(request)
        }

        return .scheduled(nextFireDate: earliestFireDate)
    }

    func rescheduleAll(subscriptions: [Subscription]) async {
        for sub in subscriptions {
            _ = await scheduleNotifications(for: sub)
        }
    }

    func scheduleTestNotification() async -> Bool {
        if isUITesting { return true }
        let settings = await center.notificationSettings()
        if settings.authorizationStatus == .notDetermined {
            _ = await requestAuthorization()
        }
        let updated = await center.notificationSettings()
        authorizationStatus = updated.authorizationStatus
        guard updated.authorizationStatus == .authorized || updated.authorizationStatus == .provisional else {
            return false
        }

        let content = UNMutableNotificationContent()
        content.title = "SubGuard · Alerta de prueba"
        content.body = "Tus recordatorios locales de renovación están activos y funcionando."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
        let request = UNNotificationRequest(identifier: "subguard.test.\(UUID().uuidString)", content: content, trigger: trigger)
        do {
            try await center.add(request)
            return true
        } catch {
            return false
        }
    }
}
