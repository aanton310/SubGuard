import EventKit
import Foundation

@MainActor
final class CalendarManager {
    static let shared = CalendarManager()

    private let store = EKEventStore()

    private init() {}

    func addRenewalEvent(for subscription: Subscription) async -> Result<Date, Error> {
        do {
            let granted = try await requestAccess()
            guard granted else {
                return .failure(CalendarError.permissionDenied)
            }

            guard let targetCalendar = store.defaultCalendarForNewEvents
                ?? store.calendars(for: .event).first(where: \.allowsContentModifications) else {
                return .failure(CalendarError.noWritableCalendar)
            }

            let event = EKEvent(eventStore: store)
            let renewalDate = subscription.effectiveRenewalDate()
            let cal = Calendar.current
            var startComponents = cal.dateComponents([.year, .month, .day], from: renewalDate)
            startComponents.hour = subscription.reminderHour
            startComponents.minute = subscription.reminderMinute
            startComponents.second = 0
            startComponents.timeZone = cal.timeZone

            let startDate = cal.date(from: startComponents) ?? renewalDate
            event.title = subscription.isFreeTrial
                ? "Fin de prueba gratuita: \(subscription.name) (\(subscription.formattedPrice))"
                : "Renovación \(subscription.name) (\(subscription.formattedPrice))"
            event.startDate = startDate
            event.endDate = cal.date(byAdding: .minute, value: 30, to: startDate) ?? startDate
            event.timeZone = cal.timeZone
            event.notes = subscription.smartReminderMessage()
            event.calendar = targetCalendar
            event.addAlarm(EKAlarm(relativeOffset: -3600))

            try store.save(event, span: .thisEvent, commit: true)
            return .success(startDate)
        } catch {
            return .failure(error)
        }
    }

    private func requestAccess() async throws -> Bool {
        if #available(iOS 17.0, *) {
            let status = EKEventStore.authorizationStatus(for: .event)
            switch status {
            case .writeOnly, .fullAccess:
                return true
            case .notDetermined:
                return try await store.requestWriteOnlyAccessToEvents()
            case .denied, .restricted:
                return false
            @unknown default:
                return false
            }
        } else {
            return try await store.requestAccess(to: .event)
        }
    }

    enum CalendarError: LocalizedError {
        case permissionDenied
        case noWritableCalendar

        var errorDescription: String? {
            switch self {
            case .permissionDenied:
                return "Permiso de Calendario denegado. Actívalo en Ajustes > SubGuard."
            case .noWritableCalendar:
                return "No hay ningún calendario disponible en este dispositivo para guardar el evento."
            }
        }
    }
}
