import EventKit
import Foundation

@MainActor
final class CalendarManager {
    static let shared = CalendarManager()

    private let store = EKEventStore()

    private init() {}

    func addRenewalEvent(for subscription: Subscription) async -> Result<String, Error> {
        do {
            let granted = try await requestAccess()
            guard granted else {
                return .failure(CalendarError.permissionDenied)
            }

            let event = EKEvent(eventStore: store)
            let renewalDate = subscription.effectiveRenewalDate()
            let cal = Calendar.current
            var startComponents = cal.dateComponents([.year, .month, .day], from: renewalDate)
            startComponents.hour = subscription.reminderHour
            startComponents.minute = subscription.reminderMinute

            let startDate = cal.date(from: startComponents) ?? renewalDate
            event.title = subscription.isFreeTrial
                ? "Fin de prueba gratuita: \(subscription.name) (\(subscription.formattedPrice))"
                : "Renovación \(subscription.name) (\(subscription.formattedPrice))"
            event.startDate = startDate
            event.endDate = cal.date(byAdding: .minute, value: 30, to: startDate) ?? startDate
            event.notes = subscription.smartReminderMessage()
            event.calendar = store.defaultCalendarForNewEvents
            event.addAlarm(EKAlarm(relativeOffset: -3600))

            try store.save(event, span: .thisEvent)
            return .success(event.eventIdentifier)
        } catch {
            return .failure(error)
        }
    }

    private func requestAccess() async throws -> Bool {
        if #available(iOS 17.0, *) {
            return try await store.requestFullAccessToEvents()
        } else {
            return try await store.requestAccess(to: .event)
        }
    }

    enum CalendarError: LocalizedError {
        case permissionDenied

        var errorDescription: String? {
            switch self {
            case .permissionDenied:
                return "Permiso de Calendario denegado. Actívalo en Ajustes > SubGuard."
            }
        }
    }
}
