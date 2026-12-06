import Foundation
import LocalAuthentication

@MainActor
final class BiometricAuthManager: ObservableObject {
    @Published var isUnlocked = false
    @Published var authError: String?

    var biometryLabel: String {
        let context = LAContext()
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        switch context.biometryType {
        case .faceID: return "Face ID"
        case .touchID: return "Touch ID"
        case .opticID: return "Optic ID"
        default: return "Código del iPhone"
        }
    }

    var biometryIconName: String {
        let context = LAContext()
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        switch context.biometryType {
        case .faceID: return "faceid"
        case .touchID: return "touchid"
        default: return "lock.shield.fill"
        }
    }

    func authenticate(reason: String = "Desbloquear SubGuard") {
        let context = LAContext()
        context.localizedFallbackTitle = "Usar código"
        var error: NSError?

        if context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) {
            context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { [weak self] success, evalError in
                Task { @MainActor in
                    if success {
                        self?.authError = nil
                        self?.isUnlocked = true
                    } else {
                        self?.authError = evalError?.localizedDescription ?? "Autenticación cancelada"
                    }
                }
            }
        } else {
            authError = error?.localizedDescription ?? "Autenticación biométrica no disponible"
        }
    }

    func lock() {
        isUnlocked = false
    }
}
