import Carbon
import AppKit

/// A tiny global hotkey registrar built on Carbon's RegisterEventHotKey.
///
/// Carbon hotkeys work system-wide without the Accessibility permission
/// (unlike NSEvent global monitors), which keeps the app low-friction.
final class HotKeyManager {

    static let shared = HotKeyManager()

    private var hotKeyRef: EventHotKeyRef?
    private var handler: (() -> Void)?

    /// Register a global hotkey. Defaults to ⌘⇧Space.
    /// - Parameters:
    ///   - keyCode: a virtual key code (see Carbon `kVK_*`). 49 = Space.
    ///   - modifiers: Carbon modifier mask (cmdKey, shiftKey, …).
    func register(
        keyCode: UInt32 = UInt32(kVK_Space),
        modifiers: UInt32 = UInt32(cmdKey | shiftKey),
        action: @escaping () -> Void
    ) {
        handler = action

        let hotKeyID = EventHotKeyID(signature: fourCharCode("VEIL"), id: 1)
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, _, userData in
                let mgr = Unmanaged<HotKeyManager>.fromOpaque(userData!).takeUnretainedValue()
                mgr.handler?()
                return noErr
            },
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            nil
        )

        RegisterEventHotKey(
            keyCode, modifiers, hotKeyID,
            GetApplicationEventTarget(), 0, &hotKeyRef
        )
    }

    func unregister() {
        if let ref = hotKeyRef { UnregisterEventHotKey(ref) }
        hotKeyRef = nil
    }

    private func fourCharCode(_ s: String) -> OSType {
        var result: OSType = 0
        for ch in s.utf8.prefix(4) { result = (result << 8) + OSType(ch) }
        return result
    }
}
