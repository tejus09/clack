import AppKit
import ApplicationServices

/// Presses Command-V in the app you are using. macOS requires the Accessibility permission for this.
@MainActor
enum Paster {
    static var isAllowed: Bool { AXIsProcessTrusted() }

    /// Shows the macOS request, which also adds Clack to the Accessibility list.
    static func requestAccess() {
        Settings.askedToPaste = true
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        _ = AXIsProcessTrustedWithOptions(options as CFDictionary)
    }

    static func openSettings() {
        let page = "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        if let url = URL(string: page) { NSWorkspace.shared.open(url) }
    }

    static func sendPaste() {
        // A private source, so keys you still hold (such as Shift) do not change the shortcut.
        let source = CGEventSource(stateID: .privateState)
        let key = CGKeyCode(KeyLayout.keyCode(for: "v"))
        for down in [true, false] {
            let event = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: down)
            event?.flags = .maskCommand
            event?.post(tap: .cghidEventTap)
        }
    }
}
