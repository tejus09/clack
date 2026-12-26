// Drives the real panel. It flashes on screen for a few seconds and does not touch your clipboard.
import AppKit
import Carbon.HIToolbox
var failures = 0
func check(_ ok: Bool, _ name: String) { print(ok ? "  ok:   \(name)" : "  FAIL: \(name)"); if !ok { failures += 1 } }
func spin(_ s: Double) {
    let end = Date().addingTimeInterval(s)
    while Date() < end {
        if let e = NSApp.nextEvent(matching: .any, until: Date().addingTimeInterval(0.01), inMode: .default, dequeue: true) { NSApp.sendEvent(e) }
    }
}
/// Waits up to two seconds, so a busy Mac does not fail the test.
@MainActor func eventually(_ condition: () -> Bool) -> Bool {
    for _ in 0..<40 { if condition() { return true }; spin(0.05) }
    return condition()
}
MainActor.assumeIsolated {
    let started = Date()
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    app.finishLaunching()
    Settings.sounds = false; Settings.effects = true
    let store = HistoryStore(file: FileManager.default.temporaryDirectory.appendingPathComponent("clack-h-\(UUID()).json"))
    for n in 1...14 { store.add(n == 10 ? "221B Baker Street, London" : "sample clip number \(n)", source: "Safari") }
    store.togglePin(store.clips[12].id)
    let model = PanelModel(store: store)
    var mouse = NSPoint(x: 1, y: 1)  // A pretend mouse, so the real one does not change the selection.
    model.mouseLocation = { mouse }
    let pc = PanelController(model: model)
    var copied: [String] = []
    model.onCopy = { copied.append($0.text); model.stamp = "PASTED"; pc.finish(); store.add($0.text) }
    func panel() -> NSWindow? { app.windows.first { $0 is FloatingPanel } }
    check(!HotKey.isHeld, "no modifier keys held (test precondition)")

    pc.shortcutPressed(); spin(0.5)
    check(pc.isOpen, "one press leaves the panel open")
    check(panel()?.isKeyWindow == true, "panel has the keyboard")
    check(model.searchField?.currentEditor() != nil, "search has focus on the very first open")
    check(model.selected == 0, "item 1 selected on open")
    pc.shortcutPressed(); spin(0.1)
    check(!pc.isOpen, "pressing again closes")

    let third = store.clips[2].text
    pc.shortcutPressed(); pc.shortcutPressed()
    store.add("arrived during the hold"); pc.historyChanged()
    pc.shortcutPressed()
    check(model.selected == 2, "three presses select item 3")
    spin(0.12)
    check(copied == [third], "letting go picks item 3, even if a copy arrived mid-hold: \(copied)")
    check(!pc.isOpen && panel()?.isKeyWindow == false, "keyboard given back at once")
    check(panel()?.isVisible == true, "stamp still showing")
    spin(0.6)
    check(panel()?.isVisible == false, "panel gone after the stamp")
    check(copied.count == 1, "picked exactly once")

    pc.shortcutPressed(); pc.shortcutPressed(); spin(0.15)
    check(copied.count == 2, "second pick works")
    pc.shortcutPressed(); spin(0.7)
    check(pc.isOpen && panel()?.isVisible == true && panel()?.alphaValue == 1 && panel()?.isKeyWindow == true, "reopening during the stamp works")
    pc.close()

    pc.shortcutPressed(); pc.shortcutPressed(); pc.close(); spin(0.2)
    check(copied.count == 2, "closing mid-hold (Esc) pastes nothing")

    Settings.effects = false
    pc.shortcutPressed(); pc.shortcutPressed(); spin(0.12)
    check(copied.count == 3 && panel()?.isVisible == false, "effects off: panel closes immediately")

    // Fresh copies, a resting mouse, pinning, and effects off
    let board = NSPasteboard(name: NSPasteboard.Name("clack-harness-\(UUID())"))
    let watcher = ClipboardWatcher(board: board)
    var recorded: [String] = []
    watcher.onCopy = { text, _ in recorded.append(text); store.add(text); pc.historyChanged() }
    pc.willOpen = { watcher.check() }
    board.clearContents(); board.setString("copied just now", forType: .string)
    pc.shortcutPressed()
    check(model.clips.first?.text == "copied just now", "a copy made just before opening is item 1")
    pc.close(); spin(0.05)
    board.clearContents(); board.setString("copied right before the pick", forType: .string)
    watcher.write("picked")
    check(recorded.contains("copied right before the pick"), "a copy made just before a pick is still recorded")
    watcher.check()
    check(!recorded.contains("picked"), "Clack does not record its own copy")
    board.releaseGlobally()

    pc.open(); mouse.x = 50
    model.hover(4); check(model.selected == 4, "a moved mouse selects")
    model.query = "sample"; model.hover(3)
    check(model.selected == 0, "a still mouse does not take the selection while you search")
    model.query = ""
    let far = store.visible(matching: "")[13]
    model.selected = 13; model.togglePin(far.id)
    check(model.clips[model.selected].id == far.id, "pinning keeps the same clip selected")
    pc.close(); spin(0.05)

    model.onCopy = { _ in model.stamp = "COPIED"; pc.finish() }
    pc.shortcutPressed(); pc.shortcutPressed(); spin(0.15)
    check(panel()?.isVisible == true && !pc.isOpen && panel()?.isKeyWindow == false, "effects off, not pasted: COPIED stamp still shows, without the keyboard")
    spin(0.6); check(panel()?.isVisible == false, "and then goes away")

    // Small mouse nudges and number keys
    pc.open()
    mouse.x += 2; model.hover(4)
    check(model.selected == 0, "a slight nudge does not change the selection")
    mouse.x += 10; model.hover(4)
    check(model.selected == 4, "a real mouse movement does")
    pc.close(); spin(0.05)

    func press(_ characters: String, _ code: UInt16, _ flags: NSEvent.ModifierFlags, held: Bool = false) {
        guard let w = panel(), let e = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: flags,
            timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: w.windowNumber, context: nil,
            characters: characters, charactersIgnoringModifiers: characters, isARepeat: held, keyCode: code) else { return }
        NSApp.postEvent(e, atStart: false); spin(0.1)
    }
    var picked: [String] = []
    model.onCopy = { picked.append($0.text); pc.close() }
    for (name, characters, code, flags, index) in [
        ("Command-2", "2", UInt16(19), NSEvent.ModifierFlags.command, 1),
        ("Shift-Command-2", "@", 19, [.command, .shift], 1),
        ("Shift-Command-9", "(", 25, [.command, .shift], 8),
        ("Command-keypad 6", "6", 88, .command, 5)] {
        pc.open(); spin(0.05)
        let want = model.clips[index].text
        picked = []; press(characters, code, flags)
        check(eventually { picked == [want] }, "\(name) picks item \(index + 1)")
        pc.close(); spin(0.05)
    }

    // Holding a key down must not repeat a destructive action
    Settings.effects = true
    pc.open(); spin(0.05)
    let before = store.clips.count
    press("\u{7F}", 51, .command, held: true)
    check(store.clips.count == before, "holding Command-Delete does not keep deleting")
    press("\u{7F}", 51, .command)
    check(eventually { store.clips.count == before - 1 }, "one press of Command-Delete deletes one clip")
    let pins = store.clips.filter { $0.pinned }.count
    press("p", 35, .command, held: true)
    check(store.clips.filter { $0.pinned }.count == pins, "holding Command-P does not flip the pin")

    // Clicks
    func click(_ x: CGFloat, _ y: CGFloat, count: Int = 1) {
        guard let w = panel() else { return }
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            if let e = NSEvent.mouseEvent(with: type, location: NSPoint(x: x, y: y), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: w.windowNumber, context: nil, eventNumber: 0, clickCount: count, pressure: 1) { w.sendEvent(e) }
        }
        spin(0.1)
    }
    picked = []; model.selected = 0; spin(0.4)
    click(403, 296)
    check(picked.isEmpty, "clicking a hidden pin icon does not paste the card")
    check(eventually { model.selected == 2 }, "it selects the card instead (got \(model.selected))")
    click(200, 281)
    check(eventually { picked.count == 1 }, "clicking a card picks it")
    pc.close(); spin(0.05)
    model.onCopy = { _ in picked.append("x"); model.stamp = "PASTED"; pc.finish() }
    picked = []; pc.open(); spin(0.3); click(200, 281)
    check(panel()?.isVisible == true && panel()?.ignoresMouseEvents == false, "a double click does not reach the app below")
    click(200, 281, count: 2)
    check(picked.count == 1, "a double click picks once")
    spin(0.6)

    // An app that empties the clipboard first and writes the text later
    let slow = NSPasteboard(name: NSPasteboard.Name("clack-slow-\(UUID())"))
    let slowWatcher = ClipboardWatcher(board: slow)
    var late: [String] = []
    slowWatcher.onCopy = { text, _ in late.append(text) }
    slow.clearContents(); slowWatcher.check()
    slow.setString("written late", forType: .string); slowWatcher.check(); slowWatcher.check()
    check(late == ["written late"], "text written after the clipboard was emptied is recorded once: \(late)")
    slow.releaseGlobally()

    // A password manager that marks the text as private a moment after writing it
    let secret = NSPasteboard(name: NSPasteboard.Name("clack-secret-\(UUID())"))
    let secretWatcher = ClipboardWatcher(board: secret)
    var kept: [String] = []
    secretWatcher.onCopy = { text, _ in kept.append(text) }
    secretWatcher.onPrivate = { text in kept.removeAll { $0 == text } }
    secret.clearContents(); secret.setString("hunter2", forType: .string); secretWatcher.check()
    let concealed = NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType")
    secret.addTypes([concealed], owner: nil); secret.setString("", forType: concealed)
    secretWatcher.check(); secretWatcher.check()
    check(kept.isEmpty, "text marked private a moment later is removed again: \(kept)")
    secret.clearContents(); secret.setString("normal", forType: .string)
    secretWatcher.check(); secretWatcher.check()
    check(kept == ["normal"], "normal text stays")
    secret.releaseGlobally()

    // Keyboard layouts
    check(KeyLayout.keyCode(for: "v", layout: "com.apple.keylayout.US") == 9, "V on a US layout")
    check(KeyLayout.keyCode(for: "v", layout: "com.apple.keylayout.Dvorak") == 47, "V on a Dvorak layout")
    check(KeyLayout.keyCode(for: "v", layout: "com.apple.keylayout.DVORAK-QWERTYCMD") == 9, "V on Dvorak with QWERTY shortcuts")

    // Alerts give the app you were using its place back
    let other = NSWorkspace.shared.frontmostApplication
    Focus.borrow { spin(0.4); check(NSApp.isActive, "Clack is active during an alert") }
    spin(0.5)
    check(eventually { !NSApp.isActive && NSWorkspace.shared.frontmostApplication == other }, "the app you were using is active again")

    let quiet = CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: CGEventType(rawValue: ~0)!)
    let used = quiet < Date().timeIntervalSince(started)
    print(used ? "note: the mouse or keyboard was used during this run, which can cause failures" : "note: nobody touched the Mac during this run")
}
print(failures == 0 ? "panel checks passed" : "\(failures) failed"); exit(failures == 0 ? 0 : 1)
