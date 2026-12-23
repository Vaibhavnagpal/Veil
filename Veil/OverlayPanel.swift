import AppKit

/// A floating panel that is excluded from screen capture.
///
/// The single most important line here is `self.sharingType = .none`.
/// macOS composites this window to the physical display, but the
/// WindowServer refuses to hand its pixels to any screen-capture
/// pipeline — screenshots (`CGWindowListCreateImage`), screen
/// recordings, QuickTime, and remote-desktop / screen-sharing
/// sessions (Zoom, Teams, Google Meet, Screen Sharing, most RDP-style
/// tools) all get a blank/absent window where this panel is.
///
/// This is the same mechanism password managers use to keep vaults out
/// of recordings. See the README for the intended use cases and limits.
final class OverlayPanel: NSPanel {

    init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            // .nonactivatingPanel lets the panel show without stealing
            // focus from the app you're actually working in.
            styleMask: [.titled, .closable, .resizable, .fullSizeContentView, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        // ---- The privacy switch ---------------------------------------
        self.sharingType = .none
        // ---------------------------------------------------------------

        // Float above normal windows (but below the menu bar).
        self.level = .floating

        // Follow you across every Space and sit over full-screen apps,
        // so the overlay is always reachable without hiding your work.
        self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]

        self.isFloatingPanel = true
        self.hidesOnDeactivate = false
        self.isMovableByWindowBackground = true

        // Chromeless, translucent look.
        self.titlebarAppearsTransparent = true
        self.titleVisibility = .hidden
        self.standardWindowButton(.zoomButton)?.isHidden = true
        self.standardWindowButton(.miniaturizeButton)?.isHidden = true
        self.backgroundColor = .clear
        self.isOpaque = false
        self.hasShadow = true
    }

    // Panels created with .nonactivatingPanel don't become key by
    // default; we override so the text field inside can take input.
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}
