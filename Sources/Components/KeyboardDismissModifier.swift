import SwiftUI
import UIKit

extension UIApplication {
    static func dismissKeyboard() {
        shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

private struct KeyboardTapDismissOverlay: UIViewRepresentable {
    let onTapOutside: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onTapOutside: onTapOutside)
    }

    func makeUIView(context: Context) -> HostProbeView {
        let view = HostProbeView()
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false
        view.onMovedToWindow = { [weak coordinator = context.coordinator] window in
            coordinator?.attach(to: window)
        }
        return view
    }

    func updateUIView(_ uiView: HostProbeView, context: Context) {
        context.coordinator.onTapOutside = onTapOutside
        if let window = uiView.window {
            context.coordinator.attach(to: window)
        }
    }

    static func dismantleUIView(_ uiView: HostProbeView, coordinator: Coordinator) {
        coordinator.detach()
    }

    final class HostProbeView: UIView {
        var onMovedToWindow: ((UIWindow?) -> Void)?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            onMovedToWindow?(window)
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var onTapOutside: () -> Void
        private weak var attachedWindow: UIWindow?
        private var tapRecognizer: UITapGestureRecognizer?

        init(onTapOutside: @escaping () -> Void) {
            self.onTapOutside = onTapOutside
        }

        func attach(to window: UIWindow?) {
            guard let window else {
                detach()
                return
            }
            if attachedWindow === window, tapRecognizer != nil {
                return
            }
            detach()
            let recognizer = UITapGestureRecognizer(target: self, action: #selector(handleTap))
            recognizer.cancelsTouchesInView = false
            recognizer.delegate = self
            window.addGestureRecognizer(recognizer)
            attachedWindow = window
            tapRecognizer = recognizer
        }

        func detach() {
            if let recognizer = tapRecognizer, let window = attachedWindow {
                window.removeGestureRecognizer(recognizer)
            }
            tapRecognizer = nil
            attachedWindow = nil
        }

        @objc private func handleTap() {
            onTapOutside()
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            var current: UIView? = touch.view
            while let view = current {
                if view is UITextField || view is UITextView {
                    return false
                }
                let className = NSStringFromClass(type(of: view))
                if className.contains("Keyboard") || className.contains("TextInput") {
                    return false
                }
                current = view.superview
            }
            return true
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            true
        }
    }
}

struct DismissKeyboardOnTapModifier: ViewModifier {
    let onDismiss: () -> Void

    func body(content: Content) -> some View {
        content
            .scrollDismissesKeyboard(.interactively)
            .background(
                KeyboardTapDismissOverlay {
                    onDismiss()
                    UIApplication.dismissKeyboard()
                }
                .allowsHitTesting(false)
            )
    }
}

extension View {
    func dismissKeyboardOnTapOutside(onDismiss: @escaping () -> Void = {}) -> some View {
        modifier(DismissKeyboardOnTapModifier(onDismiss: onDismiss))
    }
}
