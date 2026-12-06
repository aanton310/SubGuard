import SwiftUI

struct SubscriptionDetailView: View {
    let subscription: Subscription
    let primaryCurrencyCode: String
    var namespace: Namespace.ID
    let onUpdateStatus: (SubscriptionStatus) -> Void
    let onEdited: (Subscription, NotificationScheduleOutcome) -> Void
    let onDelete: () -> Void
    let onClose: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var showEditSheet = false
    @State private var calendarStatusMessage: String?
    @State private var isExportingCalendar = false

    private var dateFormatted: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_ES")
        formatter.dateStyle = .long
        return formatter.string(from: subscription.effectiveRenewalDate())
    }

    var body: some View {
        ZStack {
            SubGuardTheme.pageBackground(for: colorScheme)
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 18) {
                    topBar
                    heroHeaderCard
                    if subscription.isFreeTrial {
                        freeTrialWarningBanner
                    }
                    billingDetailsCard
                    reminderDetailsCard
                    calendarActionCard
                    statusActionsSection
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 96)
            }
        }
        .sheet(isPresented: $showEditSheet) {
            NavigationStack {
                AddEditSubscriptionView(
                    subscription: subscription,
                    defaultCurrencyCode: primaryCurrencyCode
                ) { editedSub, outcome in
                    showEditSheet = false
                    onEdited(editedSub, outcome)
                }
            }
        }
    }

    private var topBar: some View {
        HStack {
            Button {
                HapticManager.impact(.light)
                onClose()
            } label: {
                Label("Volver", systemImage: "chevron.left")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(SubGuardTheme.cardBackground(for: colorScheme), in: Capsule())
                    .overlay(Capsule().strokeBorder(SubGuardTheme.cardBorder(for: colorScheme), lineWidth: 1))
            }
            .accessibilityIdentifier("closeDetailButton")

            Spacer()

            Button {
                showEditSheet = true
            } label: {
                Label("Editar", systemImage: "pencil")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(SubGuardTheme.cardBackground(for: colorScheme), in: Capsule())
                    .overlay(Capsule().strokeBorder(SubGuardTheme.cardBorder(for: colorScheme), lineWidth: 1))
            }
            .accessibilityIdentifier("detailEditButton")
        }
    }

    private var heroHeaderCard: some View {
        VStack(spacing: 14) {
            BrandBadge(iconName: subscription.iconName, color: subscription.brandColor, size: 72)
                .matchedGeometryEffect(id: "badge-\(subscription.id.uuidString)", in: namespace)

            VStack(spacing: 4) {
                Text(subscription.name)
                    .font(.system(.title2, design: .rounded).weight(.bold))
                HStack(spacing: 6) {
                    Text(subscription.category.displayName)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text("·")
                        .foregroundStyle(.tertiary)
                    Text(subscription.status.displayName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(subscription.status.tintColor)
                }
            }

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(subscription.formattedPrice)
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                    .monospacedDigit()
                Text(subscription.billingCycle.shortLabel)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            Text(subscription.countdownLabel())
                .font(.subheadline.weight(.bold))
                .foregroundStyle(subscription.brandColor)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(subscription.brandColor.opacity(0.14), in: Capsule())
        }
        .frame(maxWidth: .infinity)
        .padding(22)
        .background(SubGuardTheme.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(SubGuardTheme.cardBorder(for: colorScheme), lineWidth: 1))
    }

    private var freeTrialWarningBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.title3)
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 2) {
                Text("Prueba Gratuita Activa")
                    .font(.subheadline.weight(.bold))
                Text("Recibirás alertas antes de que se realice el primer cobro automático.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(14)
        .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.orange.opacity(0.35), lineWidth: 1)
        )
    }

    private var billingDetailsCard: some View {
        VStack(spacing: 12) {
            detailRow(title: "Próxima renovación", value: dateFormatted)
            Divider()
            detailRow(title: "Ciclo", value: subscription.billingCycle.displayName)
            Divider()
            detailRow(
                title: "Equivalente mensual",
                value: CurrencyConverter.format(
                    subscription.monthlyEquivalent(in: primaryCurrencyCode),
                    currencyCode: primaryCurrencyCode
                )
            )
            Divider()
            detailRow(
                title: "Equivalente anual",
                value: CurrencyConverter.format(
                    subscription.yearlyEquivalent(in: primaryCurrencyCode),
                    currencyCode: primaryCurrencyCode
                )
            )
        }
        .padding(16)
        .background(SubGuardTheme.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(SubGuardTheme.cardBorder(for: colorScheme), lineWidth: 1))
    }

    private var reminderDetailsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Recordatorios", systemImage: "bell.badge.fill")
                    .font(.headline.weight(.semibold))
                Spacer()
                Text(subscription.reminderTimeFormatted)
                    .font(.subheadline.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(SubGuardTheme.accent)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(subscription.reminderLeadTimes) { lead in
                        Text(lead.displayName)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(SubGuardTheme.secondarySurface(for: colorScheme), in: Capsule())
                    }
                }
            }

            Text(subscription.smartReminderMessage())
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.top, 2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(SubGuardTheme.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(SubGuardTheme.cardBorder(for: colorScheme), lineWidth: 1))
    }

    private var calendarActionCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                isExportingCalendar = true
                Task {
                    let result = await CalendarManager.shared.addRenewalEvent(for: subscription)
                    isExportingCalendar = false
                    switch result {
                    case .success(let eventDate):
                        HapticManager.notify(.success)
                        let formatter = DateFormatter()
                        formatter.locale = Locale(identifier: "es_ES")
                        formatter.dateFormat = "d MMM, HH:mm"
                        calendarStatusMessage = "Evento guardado para el \(formatter.string(from: eventDate)) con alarma 1h antes."
                    case .failure(let error):
                        HapticManager.notify(.error)
                        calendarStatusMessage = error.localizedDescription
                    }
                }
            } label: {
                HStack {
                    Label("Exportar al Calendario de Apple", systemImage: "calendar.badge.plus")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    if isExportingCalendar {
                        ProgressView()
                    } else {
                        Image(systemName: "arrow.up.right")
                            .font(.caption.weight(.bold))
                    }
                }
                .foregroundStyle(SubGuardTheme.accent)
            }
            .accessibilityIdentifier("detailAddToCalendarButton")

            if let calendarStatusMessage {
                HStack(spacing: 6) {
                    Image(systemName: calendarStatusMessage.contains("guardado") ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(calendarStatusMessage.contains("guardado") ? .green : .orange)
                    Text(calendarStatusMessage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .accessibilityIdentifier("detailCalendarStatusMessage")
            }
        }
        .padding(16)
        .background(SubGuardTheme.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(SubGuardTheme.cardBorder(for: colorScheme), lineWidth: 1))
    }

    private var statusActionsSection: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Button {
                    let target: SubscriptionStatus = subscription.status == .active ? .paused : .active
                    onUpdateStatus(target)
                } label: {
                    Label(
                        subscription.status == .active ? "Pausar" : "Reactivar",
                        systemImage: subscription.status == .active ? "pause.circle.fill" : "play.circle.fill"
                    )
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.orange.opacity(0.16), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .foregroundStyle(.orange)
                }
                .accessibilityIdentifier("detailPauseButton")

                Button {
                    onUpdateStatus(.cancelled)
                } label: {
                    Label("Cancelar", systemImage: "xmark.octagon.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.red.opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .foregroundStyle(.red)
                }
                .accessibilityIdentifier("detailCancelButton")
            }

            HStack(spacing: 10) {
                Button {
                    onUpdateStatus(.archived)
                } label: {
                    Label("Archivar", systemImage: "archivebox.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(SubGuardTheme.secondarySurface(for: colorScheme), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .foregroundStyle(.secondary)
                }

                Button(role: .destructive) {
                    onDelete()
                } label: {
                    Label("Eliminar", systemImage: "trash.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.red.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
            }
        }
    }

    private func detailRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
        }
    }
}
