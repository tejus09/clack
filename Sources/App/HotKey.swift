import AppKit
import Carbon.HIToolbox

/// A system-wide shortcut. Carbon hot keys need no Accessibility permission.
@MainActor
enum HotKey {
    struct Choice {
        let label: String
        let modifiers: Int

        var flags: NSEvent.ModifierFlags {
            var flags: NSEvent.ModifierFlags = []
            if modifiers & shiftKey != 0 { flags.insert(.shift) }
            if modifiers & cmdKey != 0 { flags.insert(.command) }
            if modifiers & controlKey != 0 { flags.insert(.control) }
            if modifiers & optionKey != 0 { flags.insert(.option) }
            return flags
        }
    }

    static let choices = [
        Choice(label: "Shift-Command-V", modifiers: shiftKey | cmdKey),
        Choice(label: "Control-Command-V", modifiers: controlKey | cmdKey),
        Choice(label: "Control-Option-V", modifiers: controlKey | optionKey),
    ]

    static var action: (() -> Void)?
    private static var current = choices[0]

    /// True while any modifier key of the shortcut is down.
    static var isHeld: Bool { !NSEvent.modifierFlags.isDisjoint(with: current.flags) }

    private static var reference: EventHotKeyRef?
    private static var handlerInstalled = false

    /// Returns false when macOS refuses the shortcut.
    @discardableResult
    static func register(choice index: Int) -> Bool {
        installHandler()
        if let old = reference {
            UnregisterEventHotKey(old)
            reference = nil
        }
        let choice = choices.indices.contains(index) ? choices[index] : choices[0]
        let id = EventHotKeyID(signature: OSType(0x434C_434B), id: 1)
        let status = RegisterEventHotKey(KeyLayout.keyCode(for: "v"), UInt32(choice.modifiers), id,
                                         GetApplicationEventTarget(), 0, &reference)
        if status == noErr { current = choice }
        return status == noErr
    }

    private static func installHandler() {
        guard !handlerInstalled else { return }
        handlerInstalled = true
        var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                 eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
            DispatchQueue.main.async {
                MainActor.assumeIsolated { HotKey.action?() }
            }
            return noErr
        }, 1, &type, nil, nil)
    }
}
