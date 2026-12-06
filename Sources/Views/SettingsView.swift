import SwiftData
import SwiftUI
import UIKit

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL
    @Query private var subscriptions: [Subscription]

    @Binding var primaryCurrencyCode: String
    @Binding var faceIDLockEnabled: Bool
    @Binding var iCloudSyncEnabled: Bool
    @Binding var hasCompletedOnboarding: Bool

    @ObservedObject var lockManager: BiometricAuthManager
    @ObservedObject private var notificationManager = NotificationManager.shared

    @State private var feedbackMessage: String?
    @State private var testNotificationConfirmation: String?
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

                    Button {
                        Task {
                            let outcome = await notificationManager.scheduleTestNotification()
                            switch outcome {
                            case .scheduled:
                                HapticManager.notify(.success)
                                withAnimation(.snappy) {
                                    testNotificationConfirmation = "Te llegará un aviso en 3 segundos..."
                                    feedbackMessage = nil
                                }
                            case .permissionDenied:
                                HapticManager.notify(.warning)
                                testNotificationConfirmation = nil
                                showNotificationDeniedAlert = true
                            case .failed(let message):
                                HapticManager.notify(.error)
                                testNotificationConfirmation = nil
                                feedbackMessage = "Error al programar la prueba: \(message)"
                            }
                        }
                    } label: {
                        Label("Probar Notificación", systemImage: "bell.badge.fill")
                    }
                    .accessibilityIdentifier("settingsTestNotificationButton")

                    if let testNotificationConfirmation {
                        HStack(spacing: 10) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                            Text(testNotificationConfirmation)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.primary)
                        }
                        .padding(.vertical, 4)
                        .accessibilityIdentifier("settingsTestNotificationBanner")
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
            .navigationTitle("Ajustes")
            .task {
                await notificationManager.refreshAuthorizationStatus()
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
                Text("SubGuard necesita permiso de notificaciones para avisarte 3 segundos después y antes de cada renovación.")
            }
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
