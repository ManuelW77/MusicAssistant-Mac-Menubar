import AppKit
import SwiftUI
import MAMenubarLib

/// Verwaltet das kleine Feedback-Fenster (ein Fenster, wiederverwendet solange
/// es offen ist). Wird vom Rechtsklick-Kontextmenü (AppDelegate) und vom
/// Einstellungen-Tab „Allgemein“ aufgerufen. Das Fenster ist ein eigenes
/// NSWindow statt einer SwiftUI-Scene, damit es sich ohne SettingsLink/
/// openWindow aus beiden Kontexten öffnen lässt.
@MainActor
final class FeedbackWindowController: NSObject, NSWindowDelegate {
    static let shared = FeedbackWindowController()

    private var appState: AppState?
    /// Liefert ein Bild der Popover-Ansicht (ohne Bildschirmaufnahme-Berechtigung).
    private var captureView: (() async -> NSImage?)?
    private var window: NSWindow?

    func configure(appState: AppState, captureView: @escaping () async -> NSImage?) {
        self.appState = appState
        self.captureView = captureView
    }

    func show() {
        if let window {
            NSApp.activate(ignoringOtherApps: true)
            window.makeKeyAndOrderFront(nil)
            return
        }
        guard let appState, let captureView else { return }

        let root = FeedbackView(captureView: captureView, onClose: { [weak self] in self?.close() })
            .environment(appState)
        let controller = NSHostingController(rootView: root)
        let window = NSWindow(contentViewController: controller)
        window.title = appState.t(.feedbackWindowTitle)
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        self.window = window

        // Als LSUIElement-App sonst kein zuverlässiger Fokus (siehe WindowActivation).
        WindowActivation.windowDidAppear()
        window.makeKeyAndOrderFront(nil)
    }

    func close() {
        window?.close()
    }

    func windowWillClose(_ notification: Notification) {
        guard window != nil else { return }
        window = nil
        WindowActivation.windowDidDisappear()
    }
}
