import AppKit
import Carbon.HIToolbox
import ServiceManagement

@MainActor
final class AppController: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private var panel: PanelController!
    private let watcher = ClipboardWatcher()

    func applicationDidFinishLaunching(_ notification: Notification) {
        if isAlreadyRunning() {
            alert("Clack is already running", "Look for the keyboard icon in the menu bar.")
            NSApp.terminate(nil)
            return
        }
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let store = HistoryStore(file: support.appendingPathComponent("Clack/history.json"))
        let model = PanelModel(store: store)
        panel = PanelController(model: model)
        panel.willOpen = { [weak self] in self?.watcher.check() }

        model.onCopy = { [weak self] clip in self?.copy(clip) }
        watcher.onCopy = { [weak self] text, source in
            guard let self = self else { return }
            if store.add(text, source: source) == .ignored { return }
            Sounds.play(.tick)
            self.panel.historyChanged()
        }
        watcher.onPrivate = { [weak self] text in
            store.removeUnpinned(text: text)
            self?.panel.historyChanged()
        }
        watcher.start()

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: "Clack")
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        installEditMenu()
        HotKey.action = { [weak self] in self?.panel.shortcutPressed() }
        if !HotKey.register(choice: Settings.shortcut) {
            alert("Shortcut unavailable", "Pick another one from the Clack icon in the menu bar.")
        }
        // The V key can move when you switch keyboard layouts.
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(keyboardLayoutChanged),
            name: Notification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String), object: nil)
        if !store.canSave {
            alert("Clack cannot read its history", "New copies work until you quit, but Clack will not save them. "
                  + "The unreadable file is untouched: \(support.path)/Clack/history.json")
        }
        if !Settings.hasLaunched {
            Settings.hasLaunched = true
            panel.open()
        }
    }

    /// Opening the app again shows the panel, so a click on its icon always does something.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        panel?.open()
        return false
    }

    /// Two copies would overwrite each other's history. Waits a moment for an old copy that is quitting.
    private func isAlreadyRunning() -> Bool {
        guard let id = Bundle.main.bundleIdentifier else { return false }
        for _ in 0..<20 {
            let others = NSRunningApplication.runningApplications(withBundleIdentifier: id)
                .filter { $0 != NSRunningApplication.current && !$0.isTerminated }
            if others.isEmpty { return false }
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
        return true
    }

    @objc private func keyboardLayoutChanged() { HotKey.register(choice: safeShortcut) }

    private func copy(_ clip: Clip) {
        watcher.write(clip.text)
        Sounds.play(.clack)
        // If Clack itself is the active app, the paste would have nowhere to go.
        let pastes = Paster.isAllowed && !NSApp.isActive
        panel.model.stamp = pastes ? "PASTED" : "COPIED"
        panel.finish()
        panel.model.store.add(clip.text, source: clip.source)
        if pastes {
            // The other app needs a moment to get the keyboard back.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) { [weak self] in
                // If you reopened Clack already, the paste would land in its search box.
                if self?.panel.isOpen == false { Paster.sendPaste() }
            }
        } else if !Paster.isAllowed && !Settings.askedToPaste {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { Paster.requestAccess() }
        }
    }

    /// Without this, Command-C, V, X and A do nothing inside the search box.
    private func installEditMenu() {
        let main = NSMenu()
        let item = NSMenuItem()
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        item.submenu = edit
        main.addItem(item)
        NSApp.mainMenu = main
    }

    // Rebuilt each time it opens, so the ticks are always current.
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        add(menu, "Open Clack  (\(HotKey.choices[safeShortcut].label))", #selector(openPanel))
        if !Paster.isAllowed { add(menu, "Allow pasting…", #selector(allowPasting)) }
        menu.addItem(.separator())
        add(menu, "Pause recording", #selector(togglePause), on: watcher.paused)
        add(menu, "Sounds", #selector(toggleSounds), on: Settings.sounds)
        add(menu, "Effects", #selector(toggleEffects), on: Settings.effects)

        let shortcuts = NSMenu()
        for (index, choice) in HotKey.choices.enumerated() {
            add(shortcuts, choice.label, #selector(pickShortcut(_:)), on: index == safeShortcut).tag = index
        }
        let shortcutItem = NSMenuItem(title: "Shortcut", action: nil, keyEquivalent: "")
        shortcutItem.submenu = shortcuts
        menu.addItem(shortcutItem)

        add(menu, "Start at login", #selector(toggleLogin), on: SMAppService.mainApp.status == .enabled)
        menu.addItem(.separator())
        add(menu, "Clear history (keeps pinned)…", #selector(clearHistory))
        add(menu, "Quit Clack", #selector(quit))
    }

    private var safeShortcut: Int {
        HotKey.choices.indices.contains(Settings.shortcut) ? Settings.shortcut : 0
    }

    @discardableResult
    private func add(_ menu: NSMenu, _ title: String, _ action: Selector, on: Bool = false) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        item.state = on ? .on : .off
        menu.addItem(item)
        return item
    }

    @objc private func openPanel() { panel.open() }
    @objc private func allowPasting() {
        if Settings.askedToPaste { Paster.openSettings() } else { Paster.requestAccess() }
    }
    @objc private func toggleSounds() { Settings.sounds.toggle() }
    @objc private func toggleEffects() { Settings.effects.toggle() }
    @objc private func quit() { NSApp.terminate(nil) }

    @objc private func togglePause() {
        watcher.paused.toggle()
        panel.model.paused = watcher.paused
        statusItem.button?.appearsDisabled = watcher.paused
    }

    @objc private func pickShortcut(_ sender: NSMenuItem) {
        if HotKey.register(choice: sender.tag) {
            Settings.shortcut = sender.tag
        } else {
            HotKey.register(choice: Settings.shortcut)
            alert("Shortcut unavailable", "macOS refused that one, so the old shortcut stays.")
        }
    }

    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            alert("Could not change Start at login", error.localizedDescription)
        }
    }

    @objc private func clearHistory() {
        let box = NSAlert()
        box.messageText = "Clear clipboard history?"
        box.informativeText = "Pinned items stay. This cannot be undone."
        if !panel.model.store.backups.isEmpty {
            box.informativeText += " Backups of history files that Clack could not read are deleted too."
        }
        box.addButton(withTitle: "Clear")
        box.addButton(withTitle: "Cancel")
        if Focus.borrow({ box.runModal() }) == .alertFirstButtonReturn {
            panel.model.store.clearUnpinned()
            panel.model.refresh()
        }
    }

    private func alert(_ title: String, _ detail: String) {
        let box = NSAlert()
        box.messageText = title
        box.informativeText = detail
        _ = Focus.borrow { box.runModal() }
    }
}
