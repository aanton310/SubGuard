import Foundation
import UserNotifications

enum NotificationScheduleOutcome: Equatable {
    case scheduled(nextFireDate: Date?)
    case permissionDenied
    case skippedForTesting
    case inactive
}

enum TestNotificationOutcome: Equatable {
    case scheduled(fireDate: Date)
    case permissionDenied
    case failed(String)
}

@MainActor
final class NotificationManager: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationManager()
    static let didTapNotificationSubscriptionNotification = Notification.Name("SubGuardDidTapSubscriptionNotification")

    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined

    private let center = UNUserNotificationCenter.current()

    private var isUITesting: Bool {
        let args = CommandLine.arguments
        return args.contains("--uitesting")
            || args.contains("-uitesting")
            || args.contains("--uitesting-clean")
    }

    private override init() {
        super.init()
        center.delegate = self
    }

    func configureDelegate() {
        center.delegate = self
    }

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
        Task { @MainActor in
            await cancelNotificationsAsync(for: subscriptionID)
        }
    }

    func cancelNotificationsAsync(for subscriptionID: UUID) async {
        let prefix = "subguard.\(subscriptionID.uuidString)."
        let requests = await center.pendingNotificationRequests()
        let ids = requests.map(\.identifier).filter { $0.hasPrefix(prefix) }
        if !ids.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: ids)
        }
        let delivered = await center.deliveredNotifications()
        let deliveredIDs = delivered.map(\.request.identifier).filter { $0.hasPrefix(prefix) }
        if !deliveredIDs.isEmpty {
            center.removeDeliveredNotifications(withIdentifiers: deliveredIDs)
        }
    }

    @discardableResult
    func scheduleNotifications(for subscription: Subscription) async -> NotificationScheduleOutcome {
        await cancelNotificationsAsync(for: subscription.id)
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
            components.timeZone = cal.timeZone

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

    func cancelTestNotifications() {
        Task { @MainActor in
            let prefix = "subguard.test."
            let requests = await center.pendingNotificationRequests()
            let ids = requests.map(\.identifier).filter { $0.hasPrefix(prefix) }
            if !ids.isEmpty {
                center.removePendingNotificationRequests(withIdentifiers: ids)
            }
            let delivered = await center.deliveredNotifications()
            let deliveredIDs = delivered.map(\.request.identifier).filter { $0.hasPrefix(prefix) }
            if !deliveredIDs.isEmpty {
                center.removeDeliveredNotifications(withIdentifiers: deliveredIDs)
            }
        }
    }

    func scheduleTestNotification(customMessage: String? = nil) async -> TestNotificationOutcome {
        configureDelegate()

        let delaySeconds: TimeInterval = 5
        if isUITesting {
            return .scheduled(fireDate: Date().addingTimeInterval(delaySeconds))
        }

        let initialSettings = await center.notificationSettings()
        authorizationStatus = initialSettings.authorizationStatus

        if initialSettings.authorizationStatus == .notDetermined {
            _ = await requestAuthorization()
        }

        let updatedSettings = await center.notificationSettings()
        authorizationStatus = updatedSettings.authorizationStatus

        switch updatedSettings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            break
        case .denied, .notDetermined:
            return .permissionDenied
        @unknown default:
            return .permissionDenied
        }

        let trimmed = customMessage?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let content = UNMutableNotificationContent()
        content.title = "SubGuard — Prueba de Alerta"
        content.body = trimmed.isEmpty
            ? "Tus recordatorios de renovación funcionan correctamente, incluso con la app abierta."
            : trimmed
        content.sound = .default

        let fireDate = Date().addingTimeInterval(delaySeconds)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: delaySeconds, repeats: false)
        let request = UNNotificationRequest(
            identifier: "subguard.test.\(UUID().uuidString)",
            content: content,
            trigger: trigger
        )
        do {
            try await center.add(request)
            return .scheduled(fireDate: fireDate)
        } catch {
            return .failed(error.localizedDescription)
        }
    }

    // MARK: - UNUserNotificationCenterDelegate

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list, .sound, .badge])
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo
        if let idString = userInfo["subscriptionID"] as? String {
            Task { @MainActor in
                NotificationCenter.default.post(
                    name: NotificationManager.didTapNotificationSubscriptionNotification,
                    object: nil,
                    userInfo: ["subscriptionID": idString]
                )
            }
        }
        completionHandler()
    }
}
