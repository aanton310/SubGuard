import SwiftUI
import UIKit

struct ToastBannerView: View {
    let toast: SaveToastState
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: toast.isWarning ? "bell.slash.fill" : "checkmark.circle.fill")
                .font(.body.weight(.bold))
                .foregroundStyle(toast.isWarning ? .orange : .green)

            Text(toast.message)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(2)
                .multilineTextAlignment(.leading)

            Spacer(minLength: 4)

            if toast.showSettingsButton, let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                Button("Ajustes") {
                    UIApplication.shared.open(settingsURL)
                }
                .font(.caption.weight(.bold))
                .foregroundStyle(SubGuardTheme.accent)
                .accessibilityIdentifier("toastOpenSettingsButton")
            }

            Button {
                onDismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.white.opacity(0.75))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .environment(\.colorScheme, .dark)
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(.white.opacity(0.16), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.28), radius: 10, y: 4)
        .accessibilityIdentifier("saveConfirmationToast")
    }
}
