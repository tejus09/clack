import AppKit
import SwiftUI

/// A borderless panel that can take typing without pulling you out of your current app.
final class FloatingPanel: NSPanel {
    var takesKeyboard = true
    override var canBecomeKey: Bool { takesKeyboard }
}

@MainActor
final class PanelController: NSObject, NSWindowDelegate {
    let model: PanelModel
    /// Runs before the list is read, so a copy made a moment ago is in it.
    var willOpen: (() -> Void)?
    private let panel: FloatingPanel
    private var keyMonitor: Any?
    private var hold = HoldSession()
    private var holdTimer: Timer?
    private var refreshAfterHold = false
    private var isFading = false
    private var fadeCount = 0

    init(model: PanelModel) {
        self.model = model
        panel = FloatingPanel(contentRect: NSRect(x: 0, y: 0, width: 440, height: 560),
                              styleMask: [.borderless, .nonactivatingPanel],
                              backing: .buffered, defer: false)
        super.init()
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        // finish() hides and shows the panel in one step. The macOS closing animation would make it blink.
        panel.animationBehavior = .none
        panel.appearance = NSAppearance(named: .aqua)
        panel.delegate = self
        panel.contentView = NSHostingView(rootView: PanelView(model: model))
    }

    var isOpen: Bool { panel.isVisible && !isFading }

    func shortcutPressed() {
        switch hold.press(panelOpen: isOpen) {
        case .open:
            open()
            startHoldTimer()
        case .step: model.tap()
        case .close: close()
        }
    }

    /// Call when a clip was recorded.
    func historyChanged() {
        guard isOpen else { return }
        // The list must not shift while you count taps.
        if hold.isHolding { refreshAfterHold = true } else { model.refreshKeepingSelection() }
    }

    private func startHoldTimer() {
        holdTimer?.invalidate()
        let timer = Timer(timeInterval: 1.0 / 60, target: self, selector: #selector(checkHold),
                          userInfo: nil, repeats: true)
        RunLoop.main.add(timer, forMode: .common)
        holdTimer = timer
    }

    @objc private func checkHold() {
        guard let release = hold.tick(modifiersDown: HotKey.isHeld) else { return }
        let changed = refreshAfterHold
        endHold()
        switch release {
        case .paste: model.copy(at: model.selected)
        case .stayOpen: if changed { model.refreshKeepingSelection() }
        }
    }

    private func endHold() {
        hold.cancel()
        holdTimer?.invalidate()
        holdTimer = nil
        refreshAfterHold = false
    }

    func open() {
        isFading = false
        fadeCount += 1
        panel.takesKeyboard = true
        willOpen?()
        model.reset()
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.main
        guard let area = screen?.visibleFrame else { return }
        let size = panel.frame.size
        let target = NSPoint(x: area.midX - size.width / 2, y: area.midY - size.height / 2 + 40)

        let slide = model.effects
        panel.setFrameOrigin(NSPoint(x: target.x, y: target.y - (slide ? 24 : 0)))
        panel.alphaValue = slide ? 0 : 1
        panel.makeKeyAndOrderFront(nil)
        focusSearch()
        // On the very first open the field may not exist until the next turn of the run loop.
        DispatchQueue.main.async { [weak self] in self?.focusSearch() }
        if slide {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.16
                panel.animator().alphaValue = 1
                panel.animator().setFrame(NSRect(origin: target, size: size), display: true)
            }
        }
        startKeys()
        Sounds.play(.open)
    }

    private func focusSearch() {
        panel.contentView?.layoutSubtreeIfNeeded()
        if let field = model.searchField, field.currentEditor() == nil {
            panel.makeFirstResponder(field)
        }
    }

    func close() {
        guard !isFading else { return }
        stopInput()
        panel.orderOut(nil)
    }

    /// Gives the keyboard back at once. The stamp finishes on a panel that takes no input.
    /// With effects off, only the "COPIED" stamp shows, because you still have to press Command-V.
    func finish() {
        stopInput()
        guard model.effects || model.stamp == "COPIED" else { panel.orderOut(nil); return }
        isFading = true
        fadeCount += 1
        let fade = fadeCount
        panel.takesKeyboard = false
        panel.orderOut(nil)
        panel.orderFrontRegardless()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            guard let self = self, self.fadeCount == fade, self.model.effects else { return }
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.15
                self.panel.animator().alphaValue = 0
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.47) { [weak self] in
            guard let self = self, self.fadeCount == fade else { return }
            self.isFading = false
            self.panel.orderOut(nil)
        }
    }

    private func stopInput() {
        endHold()
        if let monitor = keyMonitor {
            NSEvent.removeMonitor(monitor)
            keyMonitor = nil
        }
    }

    func windowDidResignKey(_ notification: Notification) {
        close()
    }

    private func startKeys() {
        guard keyMonitor == nil else { return }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self else { return event }
            return self.handle(event) ? nil : event
        }
    }

    /// Key codes of 1 to 9 above the letters.
    private static let numberRow: [UInt16] = [18, 19, 20, 21, 23, 22, 26, 28, 25]

    /// Returns true when the key was used up here.
    private func handle(_ event: NSEvent) -> Bool {
        // Leave keys alone while an input method is composing text.
        if let editor = panel.firstResponder as? NSTextView, editor.hasMarkedText() { return false }
        let command = event.modifierFlags.contains(.command)

        switch event.keyCode {
        case 53: close(); return true                          // escape
        case 125: model.move(1); return true                   // down
        case 126: model.move(-1); return true                  // up
        case 36, 76: model.copy(at: model.selected); return true   // return, keypad enter
        case 51 where command && event.isARepeat: return true  // holding it must not delete more
        case 51 where command && model.query.isEmpty:          // cmd-delete
            if model.clips.indices.contains(model.selected) { model.delete(model.clips[model.selected].id) }
            return true
        default: break
        }

        guard command, let key = event.charactersIgnoringModifiers?.lowercased() else { return false }
        // With Shift held, the 1 key types "!", so check which key it is first.
        let row = Self.numberRow.firstIndex(of: event.keyCode).map { $0 + 1 }
        if let number = row ?? Int(key), (1...9).contains(number) {
            model.copy(at: number - 1)
            return true
        }
        if key == "p" {
            if event.isARepeat { return true }
            if model.clips.indices.contains(model.selected) { model.togglePin(model.clips[model.selected].id) }
            return true
        }
        return false
    }
}
