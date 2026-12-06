import SwiftData
import SwiftUI
import UIKit

struct SettingsView: View {
    private enum TestNotificationPhase: Equatable {
        case idle
        case countingDown(secondsRemaining: Int, progress: Double)
        case sent
    }

    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL
    @Query private var subscriptions: [Subscription]

    @Binding var primaryCurrencyCode: String
    @Binding var faceIDLockEnabled: Bool
    @Binding var iCloudSyncEnabled: Bool
    @Binding var hasCompletedOnboarding: Bool

    @ObservedObject var lockManager: BiometricAuthManager
    @ObservedObject private var notificationManager = NotificationManager.shared

    @FocusState private var isTestMessageFocused: Bool
    @State private var feedbackMessage: String?
    @State private var customTestMessage: String = ""
    @State private var testPhase: TestNotificationPhase = .idle
    @State private var testCountdownTask: Task<Void, Never>?
    @State private var showNotificationDeniedAlert = false
    @State private var showSupportSheet = false

    private var hasSampleItems: Bool {
        subscriptions.contains(where: \.isSample)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Preferencias") {
                    Picker("Moneda principal", selection: $primaryCurrencyCode) {
                        ForEach(CurrencyCode.allCases) { currency in
                            Text(currency.displayName).tag(currency.rawValue)
                        }
                    }
                    .accessibilityIdentifier("settingsCurrencyPicker")
                }

                Section {
                    Toggle(isOn: $faceIDLockEnabled) {
                        Label("Bloqueo con \(lockManager.biometryLabel)", systemImage: lockManager.biometryIconName)
                    }
                    .accessibilityIdentifier("settingsFaceIDToggle")

                    Toggle(isOn: $iCloudSyncEnabled) {
                        Label("Sincronización iCloud (CloudKit)", systemImage: "icloud.fill")
                    }
                    .accessibilityIdentifier("settingsICloudToggle")
                } header: {
                    Text("Privacidad y Sincronización")
                } footer: {
                    Text("Tus datos se guardan localmente en SwiftData y se comparten con los widgets mediante App Groups. iCloud requiere una firma activa con capacidad CloudKit.")
                }

                Section("Notificaciones") {
                    HStack {
                        Text("Estado de permisos")
                        Spacer()
                        Text(notificationStatusLabel)
                            .foregroundStyle(notificationManager.authorizationStatus == .denied ? .red : .secondary)
                    }

                    if notificationManager.authorizationStatus == .denied,
                       let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                        Button {
                            openURL(settingsURL)
                        } label: {
                            Label("Abrir Ajustes del iPhone", systemImage: "gear")
                                .foregroundStyle(.orange)
                        }
                        .accessibilityIdentifier("settingsOpenIOSNotificationSettingsButton")
                    }

                    TextField("Mensaje personalizado de prueba (opcional)", text: $customTestMessage)
                        .focused($isTestMessageFocused)
                        .submitLabel(.done)
                        .accessibilityIdentifier("settingsTestMessageField")

                    switch testPhase {
                    case .idle:
                        Button {
                            triggerTestNotification()
                        } label: {
                            Label("Probar Notificación", systemImage: "bell.badge.fill")
                                .fontWeight(.semibold)
                        }
                        .accessibilityIdentifier("settingsTestNotificationButton")

                    case .countingDown(let remaining, let progress):
                        HStack(spacing: 14) {
                            ZStack {
                                Circle()
                                    .stroke(SubGuardTheme.accent.opacity(0.2), lineWidth: 5)
                                Circle()
                                    .trim(from: 0, to: progress)
                                    .stroke(
                                        SubGuardTheme.accent,
                                        style: StrokeStyle(lineWidth: 5, lineCap: .round)
                                    )
                                    .rotationEffect(.degrees(-90))
                                    .animation(.linear(duration: 0.12), value: progress)
                                Text("\(remaining)")
                                    .font(.system(.headline, design: .rounded).weight(.bold))
                                    .monospacedDigit()
                            }
                            .frame(width: 46, height: 46)
                            .accessibilityIdentifier("settingsTestCountdownRing")

                            VStack(alignment: .leading, spacing: 3) {
                                Text("Bloquea tu iPhone o quédate aquí para ver la alerta en \(remaining) s")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.primary)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .accessibilityIdentifier("settingsTestCountdownText")
                                Text("Sonido y banner nativo programados a 5 s")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer(minLength: 4)

                            Button("Cancelar", role: .cancel) {
                                cancelTestCountdown()
                            }
                            .font(.caption.weight(.bold))
                            .buttonStyle(.bordered)
                            .tint(.red)
                            .accessibilityIdentifier("settingsCancelTestButton")
                        }
                        .padding(.vertical, 6)

                    case .sent:
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 10) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.title3)
                                    .foregroundStyle(.green)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("¡Enviada!")
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(.green)
                                        .accessibilityIdentifier("settingsTestCountdownDone")
                                    Text("Alerta entregada al sistema de notificaciones de iOS.")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Button {
                                triggerTestNotification()
                            } label: {
                                Label("Probar Notificación de nuevo", systemImage: "arrow.clockwise")
                                    .font(.caption.weight(.semibold))
                            }
                            .accessibilityIdentifier("settingsTestNotificationButton")
                        }
                        .padding(.vertical, 4)
                    }

                    Button {
                        Task {
                            await notificationManager.rescheduleAll(subscriptions: subscriptions)
                            HapticManager.notify(.success)
                            feedbackMessage = "Se reprogramaron todas las alertas activas."
                        }
                    } label: {
                        Label("Reprogramar recordatorios", systemImage: "arrow.triangle.2.circlepath")
                    }
                }

                Section("Siri y Atajos") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Prueba decirle a Siri:")
                            .font(.subheadline.weight(.semibold))
                        Text("• \"Cuál es mi próxima suscripción en SubGuard\"")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("• \"Cuánto gasto en suscripciones este mes en SubGuard\"")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }

                Section("Guía y Datos") {
                    Button {
                        hasCompletedOnboarding = false
                    } label: {
                        Label("Repetir tutorial guiado", systemImage: "graduationcap.fill")
                    }
                    .accessibilityIdentifier("settingsReplayOnboardingButton")

                    Button {
                        PreviewData.seedIfEmpty(into: modelContext)
                        HapticManager.notify(.success)
                        feedbackMessage = "Datos de ejemplo cargados."
                    } label: {
                        Label("Cargar suscripciones de ejemplo", systemImage: "sparkles")
                    }
                    .accessibilityIdentifier("settingsSeedDataButton")

                    if hasSampleItems {
                        Button(role: .destructive) {
                            PreviewData.clearSampleSubscriptions(in: modelContext)
                            HapticManager.notify(.success)
                            feedbackMessage = "Ejemplos eliminados."
                        } label: {
                            Label("Borrar datos de ejemplo", systemImage: "trash")
                        }
                        .accessibilityIdentifier("settingsClearSamplesButton")
                    }
                }

                Section("Soporte") {
                    Button {
                        showSupportSheet = true
                    } label: {
                        Label("¿Necesitas ayuda o tienes una sugerencia?", systemImage: "envelope.badge.fill")
                    }
                    .accessibilityIdentifier("settingsSupportButton")
                }

                Section {
                    HStack(spacing: 12) {
                        BrandBadge(iconName: "checkmark.shield.fill", color: SubGuardTheme.indigo, size: 42)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("SubGuard · Licencia Completa")
                                .font(.subheadline.weight(.bold))
                            Text("Pago único de $1.99 · Sin anuncios ni suscripciones internas · 100% privado.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                if let feedbackMessage {
                    Section {
                        Text(feedbackMessage)
                            .font(.caption)
                            .foregroundStyle(SubGuardTheme.accent)
                    }
                }
            }
            .dismissKeyboardOnTapOutside {
                isTestMessageFocused = false
            }
            .navigationTitle("Ajustes")
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Listo") {
                        isTestMessageFocused = false
                        UIApplication.dismissKeyboard()
                    }
                    .fontWeight(.bold)
                    .foregroundStyle(SubGuardTheme.accent)
                    .accessibilityIdentifier("keyboardDoneButton")
                }
            }
            .task {
                await notificationManager.refreshAuthorizationStatus()
            }
            .onDisappear {
                testCountdownTask?.cancel()
                testCountdownTask = nil
            }
            .sheet(isPresented: $showSupportSheet) {
                SupportSheetView()
            }
            .alert("Notificaciones desactivadas", isPresented: $showNotificationDeniedAlert) {
                if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                    Button("Abrir Ajustes del iPhone") {
                        openURL(settingsURL)
                    }
                }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("SubGuard necesita permiso de notificaciones para avisarte en 5 segundos y antes de cada renovación.")
            }
        }
    }

    private func triggerTestNotification() {
        isTestMessageFocused = false
        UIApplication.dismissKeyboard()

        let resolvedMessage: String? = {
            let manual = customTestMessage.trimmingCharacters(in: .whitespacesAndNewlines)
            if !manual.isEmpty { return manual }
            return subscriptions
                .first(where: { $0.status == .active && !$0.customReminderMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty })?
                .customReminderMessage
        }()

        Task {
            let outcome = await notificationManager.scheduleTestNotification(customMessage: resolvedMessage)
            switch outcome {
            case .scheduled:
                feedbackMessage = nil
                startVisualCountdown()
            case .permissionDenied:
                HapticManager.notify(.warning)
                testPhase = .idle
                showNotificationDeniedAlert = true
            case .failed(let message):
                HapticManager.notify(.error)
                testPhase = .idle
                feedbackMessage = "Error al programar la prueba: \(message)"
            }
        }
    }

    private func startVisualCountdown() {
        testCountdownTask?.cancel()
        withAnimation(.snappy) {
            testPhase = .countingDown(secondsRemaining: 5, progress: 1.0)
        }
        HapticManager.impact(.soft)

        testCountdownTask = Task { @MainActor in
            let totalSteps = 50
            var lastSecond = 5
            for step in 1...totalSteps {
                try? await Task.sleep(nanoseconds: 100_000_000)
                if Task.isCancelled { return }

                let remainingFraction = max(0.0, Double(totalSteps - step) / Double(totalSteps))
                let secondsRemaining = max(1, Int(ceil(remainingFraction * 5.0)))
                if secondsRemaining != lastSecond && step < totalSteps {
                    lastSecond = secondsRemaining
                    HapticManager.impact(.soft)
                }
                if step < totalSteps {
                    testPhase = .countingDown(secondsRemaining: secondsRemaining, progress: remainingFraction)
                }
            }

            if !Task.isCancelled {
                HapticManager.notify(.success)
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                    testPhase = .sent
                }
            }
        }
    }

    private func cancelTestCountdown() {
        testCountdownTask?.cancel()
        testCountdownTask = nil
        notificationManager.cancelTestNotifications()
        HapticManager.selection()
        withAnimation(.snappy) {
            testPhase = .idle
        }
    }

    private var notificationStatusLabel: String {
        switch notificationManager.authorizationStatus {
        case .authorized: return "Autorizadas"
        case .provisional: return "Provisionales"
        case .denied: return "Denegadas"
        case .ephemeral: return "Temporales"
        case .notDetermined: return "Sin solicitar"
        @unknown default: return "Desconocido"
        }
    }
}

private struct SupportSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Estamos aquí para ayudarte")
                            .font(.headline.weight(.bold))
                        Text("Gracias por apoyar SubGuard con tu compra única. Si falta una plataforma o tienes algún problema, escríbenos directamente antes de pedir un reembolso.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }

                Section("Contacto Directo") {
                    Button {
                        if let mailURL = URL(string: "mailto:soporte@subguard.app?subject=Soporte%20SubGuard%20iOS") {
                            openURL(mailURL)
                        }
                    } label: {
                        Label("Enviar correo a soporte@subguard.app", systemImage: "paperplane.fill")
                    }
                }

                Section("Preguntas Rápidas") {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("¿Cómo añado el Widget?")
                            .font(.subheadline.weight(.semibold))
                        Text("Mantén pulsada la pantalla de inicio, toca '+' y busca SubGuard. Puedes elegir Pequeño, Mediano, Grande o Pantalla de Bloqueo.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("¿No llegan las alertas?")
                            .font(.subheadline.weight(.semibold))
                        Text("Revisa en Ajustes del iPhone > Notificaciones > SubGuard que estén activas y sin modo No Molestar.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Soporte SubGuard")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Listo") {
                        dismiss()
                    }
                }
            }
        }
    }
}
