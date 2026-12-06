import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Query private var subscriptions: [Subscription]

    @Binding var primaryCurrencyCode: String
    @Binding var faceIDLockEnabled: Bool
    @Binding var iCloudSyncEnabled: Bool

    @ObservedObject var lockManager: BiometricAuthManager
    @ObservedObject private var notificationManager = NotificationManager.shared

    @State private var feedbackMessage: String?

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
                            .foregroundStyle(.secondary)
                    }

                    Button {
                        Task {
                            let ok = await notificationManager.scheduleTestNotification()
                            HapticManager.notify(ok ? .success : .warning)
                            feedbackMessage = ok
                                ? "Alerta de prueba programada (llegará en 3 segundos)."
                                : "Activa los permisos de notificaciones en Ajustes del iPhone."
                        }
                    } label: {
                        Label("Enviar alerta de prueba", systemImage: "bell.badge.fill")
                    }
                    .accessibilityIdentifier("settingsTestNotificationButton")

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

                Section("Datos de Demostración") {
                    Button {
                        PreviewData.seedIfEmpty(into: modelContext)
                        HapticManager.notify(.success)
                        feedbackMessage = "Datos de ejemplo verificados."
                    } label: {
                        Label("Cargar suscripciones de ejemplo", systemImage: "sparkles")
                    }
                    .accessibilityIdentifier("settingsSeedDataButton")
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
