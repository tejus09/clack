import AppKit

/// macOS sends no "clipboard changed" event, so check the change counter.
@MainActor
final class ClipboardWatcher: NSObject {
    var paused = false
    var onCopy: ((String, String?) -> Void)?
    /// Text that was recorded, then marked private by its app.
    var onPrivate: ((String) -> Void)?
    private let board: NSPasteboard
    private var lastChange: Int
    private var emptyReads = 0
    private var recorded: String?
    private var timer: Timer?

    init(board: NSPasteboard = .general) {
        self.board = board
        lastChange = board.changeCount
    }

    func start() {
        let timer = Timer(timeInterval: 0.4, target: self, selector: #selector(check),
                          userInfo: nil, repeats: true)
        timer.tolerance = 0.1  // Lets macOS group wake-ups, which saves battery.
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    /// Put text on the clipboard without recording it a second time.
    func write(_ text: String) {
        check()  // Record a copy made since the last check before replacing it.
        board.clearContents()
        board.setString(text, forType: .string)
        finish(board.changeCount)
    }

    @objc func check() {
        let change = board.changeCount
        guard change != lastChange else {
            // Some apps mark text as private a moment after writing it, so look once more.
            if let text = recorded, isPrivate { onPrivate?(text) }
            recorded = nil
            return
        }
        recorded = nil
        if paused || isPrivate { finish(change); return }
        guard let text = board.string(forType: .string) else {
            // Some apps empty the clipboard first and write the text a moment later. Look a few more times.
            emptyReads += 1
            if emptyReads >= 5 { finish(change) }
            return
        }
        // The clipboard can change while it is being read. If it did, start over on the next check.
        guard board.changeCount == change, !isPrivate else { return }
        finish(change)
        recorded = text
        onCopy?(text, NSWorkspace.shared.frontmostApplication?.localizedName)
    }

    private var isPrivate: Bool {
        HistoryStore.shouldSkip(types: (board.types ?? []).map { $0.rawValue })
    }

    private func finish(_ change: Int) {
        lastChange = change
        emptyReads = 0
    }
}
