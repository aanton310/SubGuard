import SwiftUI

struct BiometricLockView: View {
    let biometryLabel: String
    let biometryIconName: String
    let authError: String?
    let onUnlockTap: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.ultraThinMaterial)
                .ignoresSafeArea()

            VStack(spacing: 20) {
                BrandBadge(iconName: biometryIconName, color: SubGuardTheme.indigo, size: 78)

                VStack(spacing: 6) {
                    Text("SubGuard Protegido")
                        .font(.system(.title2, design: .rounded).weight(.bold))
                    Text("Desbloquea con \(biometryLabel) para ver tus suscripciones y gastos.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                if let authError {
                    Text(authError)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }

                Button {
                    onUnlockTap()
                } label: {
                    Label("Desbloquear con \(biometryLabel)", systemImage: biometryIconName)
                        .font(.headline.weight(.semibold))
                        .frame(maxWidth: 260)
                        .padding(.vertical, 14)
                        .background(SubGuardTheme.indigo, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .foregroundStyle(.white)
                }
            }
            .padding(28)
            .background(SubGuardTheme.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(SubGuardTheme.cardBorder(for: colorScheme), lineWidth: 1))
            .padding(24)
        }
    }
}
