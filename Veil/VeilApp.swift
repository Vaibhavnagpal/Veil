import SwiftUI

@main
struct VeilApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        // No SwiftUI WindowGroup — the UI lives in a custom NSPanel that
        // the AppDelegate owns, so it can be made capture-excluded.
        // Settings scene keeps a lightweight app presence.
        Settings { EmptyView() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var panel: OverlayPanel?
    private let state = AppState()

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Agent app: no Dock icon, no app-switcher entry.
        // (Also set LSUIElement in Info.plist.)
        NSApp.setActivationPolicy(.accessory)

        buildPanel()

        HotKeyManager.shared.register { [weak self] in
            // Carbon delivers the hotkey on the main thread; hop onto the
            // main actor so we can touch the panel safely.
            MainActor.assumeIsolated {
                self?.togglePanel()
            }
        }

        showPanel()
    }

    private func buildPanel() {
        let rect = NSRect(x: 0, y: 0, width: 420, height: 520)
        let panel = OverlayPanel(contentRect: rect)

        let root = ContentView().environmentObject(state)
        let hosting = NSHostingView(rootView: root)
        hosting.frame = rect
        panel.contentView = hosting

        // Position top-right of the screen with the mouse.
        if let screen = NSScreen.main {
            let v = screen.visibleFrame
            panel.setFrameOrigin(NSPoint(x: v.maxX - rect.width - 24,
                                         y: v.maxY - rect.height - 24))
        }
        self.panel = panel
    }

    private func togglePanel() {
        guard let panel else { return }
        if panel.isVisible { panel.orderOut(nil) }
        else { showPanel() }
    }

    private func showPanel() {
        panel?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
