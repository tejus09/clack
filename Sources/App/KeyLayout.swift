import Carbon.HIToolbox

/// Finds the key that types a letter. On Dvorak, V is not where it is on QWERTY.
@MainActor
enum KeyLayout {
    /// `layout` is for tests. Leave it out to use the current keyboard layout.
    static func keyCode(for letter: Character, layout: String? = nil) -> UInt32 {
        var sources: [TISInputSource] = []
        if let layout = layout {
            let filter = [kTISPropertyInputSourceID as String: layout] as CFDictionary
            sources = TISCreateInputSourceList(filter, true)?.takeRetainedValue() as? [TISInputSource] ?? []
        } else {
            // The second one covers layouts without Latin letters, such as Hindi or Russian.
            sources = [TISCopyCurrentKeyboardLayoutInputSource(), TISCopyCurrentASCIICapableKeyboardLayoutInputSource()]
                .compactMap { $0?.takeRetainedValue() }
        }
        for source in sources {
            if let code = keyCode(for: letter, in: source) { return code }
        }
        return UInt32(kVK_ANSI_V)
    }

    private static func keyCode(for letter: Character, in source: TISInputSource) -> UInt32? {
        guard let pointer = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return nil }
        let data = Unmanaged<CFData>.fromOpaque(pointer).takeUnretainedValue() as Data
        return data.withUnsafeBytes { bytes -> UInt32? in
            guard let layout = bytes.bindMemory(to: UCKeyboardLayout.self).baseAddress else { return nil }
            for code in UInt16(0)..<50 {
                var deadKeys: UInt32 = 0
                var length = 0
                var characters = [UniChar](repeating: 0, count: 4)
                // Ask with Command held: some layouts switch to QWERTY for shortcuts.
                let status = UCKeyTranslate(layout, code, UInt16(kUCKeyActionDown), UInt32(cmdKey >> 8) & 0xFF,
                                            UInt32(LMGetKbdType()), OptionBits(kUCKeyTranslateNoDeadKeysMask),
                                            &deadKeys, characters.count, &length, &characters)
                if status == noErr, String(utf16CodeUnits: characters, count: length).lowercased() == String(letter) {
                    return UInt32(code)
                }
            }
            return nil
        }
    }
}
