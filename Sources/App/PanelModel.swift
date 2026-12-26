import AppKit
import Combine

@MainActor
final class PanelModel: ObservableObject {
    @Published var query = "" { didSet { refresh(); selected = 0; scrollRequest += 1 } }
    @Published var clips: [Clip] = []
    @Published var selected = 0
    @Published var scrollRequest = 0
    @Published var copiedID: UUID?
    @Published var stamp = "COPIED"
    @Published var effects = true
    @Published var total = 0
    @Published var paused = false

    let store: HistoryStore
    weak var searchField: NSTextField?
    var onCopy: ((Clip) -> Void)?
    /// Where the mouse was when the keyboard last chose a clip or the list last changed.
    private var restingMouse = NSPoint.zero
    var mouseLocation: () -> NSPoint = { NSEvent.mouseLocation }

    init(store: HistoryStore) {
        self.store = store
        refresh()
    }

    func refresh() {
        restingMouse = mouseLocation()
        clips = store.visible(matching: query)
        total = store.clips.count
        selected = min(selected, max(clips.count - 1, 0))
    }

    /// For clips that arrive while the panel is open: the same clip stays selected.
    func refreshKeepingSelection() {
        let id = clips.indices.contains(selected) ? clips[selected].id : nil
        refresh()
        if let index = clips.firstIndex(where: { $0.id == id }) { selected = index }
    }

    func reset() {
        copiedID = nil
        effects = Settings.effects && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        query = ""
        searchField?.stringValue = ""
    }

    func move(_ step: Int) {
        guard !clips.isEmpty else { return }
        select(min(max(selected + step, 0), clips.count - 1))
    }

    func tap() {
        guard let index = TapCycle.next(after: selected, count: clips.count) else { return }
        select(index)
        Sounds.play(.clack)
    }

    private func select(_ index: Int) {
        restingMouse = mouseLocation()
        selected = index
        scrollRequest += 1
    }

    /// A card can move under a still mouse, and a hand can nudge the mouse while tapping.
    /// Only a mouse that moved more than a few points may change the selection.
    func hover(_ index: Int) {
        let mouse = mouseLocation()
        let moved = hypot(mouse.x - restingMouse.x, mouse.y - restingMouse.y) > 4
        if moved && selected != index { selected = index }
    }

    func copy(at index: Int) {
        guard copiedID == nil, clips.indices.contains(index) else { return }
        selected = index
        copiedID = clips[index].id
        onCopy?(clips[index])
    }

    func togglePin(_ id: UUID) {
        guard copiedID == nil else { return }
        store.togglePin(id)
        Sounds.play(.pin)
        refreshKeepingSelection()
    }

    func delete(_ id: UUID) {
        guard copiedID == nil else { return }
        store.delete(id)
        Sounds.play(.trash)
        refresh()
    }
}
