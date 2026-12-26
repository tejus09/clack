import Foundation

var failures = 0
func check(_ condition: Bool, _ name: String) {
    if !condition { failures += 1; print("  FAIL: \(name)") }
}

let dir = FileManager.default.temporaryDirectory.appendingPathComponent("clack-tests-\(UUID().uuidString)")
let file = dir.appendingPathComponent("history.json")

let store = HistoryStore(file: file, maxUnpinned: 3, maxLength: 10)
check(store.add("one") == .added, "adds text")
check(store.add("   \n ") == .ignored, "ignores blank text")
check(store.add("12345678901") == .ignored, "ignores oversized text")
store.add("two")
check(store.add("one") == .movedToTop, "re-copy moves to top")
check(store.clips.map { $0.text } == ["one", "two"], "no duplicates, newest first")

store.togglePin(store.clips[1].id)            // pin "two"
store.add("three"); store.add("four"); store.add("five")
check(store.clips.contains { $0.text == "two" }, "pinned survives the limit")
check(store.clips.filter { !$0.pinned }.count == 3, "unpinned limit holds")
check(store.visible(matching: "").map { $0.text } == ["five", "four", "three", "two"], "short list is newest first, pinned keeps its place")
check(store.visible(matching: "FIV").map { $0.text } == ["five"], "search ignores case")

let long = HistoryStore(file: dir.appendingPathComponent("long.json"))
for number in 1...12 { long.add("clip \(number)") }
long.togglePin(long.clips[11].id)             // pin "clip 1", the oldest
check(long.visible(matching: "").map { $0.text }
      == (3...12).reversed().map { "clip \($0)" } + ["clip 1", "clip 2"], "10 newest, then pinned, then older")
check(long.visible(matching: "clip").map { $0.text }
      == (1...12).reversed().map { "clip \($0)" }, "search results are newest first")

check(TapCycle.next(after: 0, count: 20) == 1, "tap moves down one")
check(TapCycle.next(after: 9, count: 20) == 0, "tap wraps after item 10")
check(TapCycle.next(after: 2, count: 3) == 0, "tap wraps at the end of a short list")
check(TapCycle.next(after: 15, count: 20) == 0, "tap from below item 10 returns to item 1")
check(TapCycle.next(after: 0, count: 0) == nil, "tap with no clips selects nothing")

var hold = HoldSession()
check(hold.press(panelOpen: false) == .open, "first press opens")
check(hold.tick(modifiersDown: true) == nil, "holding does nothing yet")
check(hold.press(panelOpen: true) == .step, "press while holding steps")
check(hold.tick(modifiersDown: false) == nil, "waits for a second reading, so a late press still counts")
check(hold.tick(modifiersDown: false) == .paste, "let go after two presses pastes")
check(hold.tick(modifiersDown: false) == nil, "pastes only once")
check(hold.press(panelOpen: true) == .close, "press with the panel open closes")

var single = HoldSession()
_ = single.press(panelOpen: false)
_ = single.tick(modifiersDown: false)
check(single.tick(modifiersDown: false) == .stayOpen, "one press leaves the panel open")

var late = HoldSession()
_ = late.press(panelOpen: false)
_ = late.tick(modifiersDown: false)
check(late.press(panelOpen: true) == .step, "a press queued behind a fast release still steps")
_ = late.tick(modifiersDown: false)
check(late.tick(modifiersDown: false) == .paste, "a fast tap and release still pastes")

var cancelled = HoldSession()
_ = cancelled.press(panelOpen: false)
_ = cancelled.press(panelOpen: true)
cancelled.cancel()
_ = cancelled.tick(modifiersDown: false)
check(cancelled.tick(modifiersDown: false) == nil, "a cancelled hold pastes nothing")

let reloaded = HistoryStore(file: file, maxUnpinned: 3, maxLength: 10)
check(reloaded.clips == store.clips, "history survives a restart")
let mode = (try? FileManager.default.attributesOfItem(atPath: file.path))?[.posixPermissions] as? NSNumber
check(mode?.intValue == 0o600, "history file is private to you")

reloaded.clearUnpinned()
check(reloaded.clips.map { $0.text } == ["two"], "clear keeps pinned")
reloaded.delete(reloaded.clips[0].id)
check(reloaded.clips.isEmpty, "delete removes a clip")

try! Data("not json".utf8).write(to: file)
let recovered = HistoryStore(file: file)
check(recovered.clips.isEmpty, "bad file starts fresh")
let names = (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []
check(names.contains { $0.hasPrefix("history-unreadable-") }, "bad file is kept as a backup")

recovered.clearUnpinned()
let left = (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []
check(!left.contains { $0.hasPrefix("history-unreadable-") }, "clearing history also removes unreadable backups")

let unpin = HistoryStore(file: dir.appendingPathComponent("unpin.json"), maxUnpinned: 2)
unpin.add("old address"); unpin.togglePin(unpin.clips[0].id)
unpin.add("a"); unpin.add("b")
unpin.togglePin(unpin.clips[2].id)
check(unpin.clips.contains { $0.text == "old address" }, "unpinning an old clip does not delete it on the spot")

let retract = HistoryStore(file: dir.appendingPathComponent("retract.json"))
retract.add("secret"); retract.add("kept"); retract.togglePin(retract.clips[0].id)
retract.removeUnpinned(text: "secret"); retract.removeUnpinned(text: "kept")
check(retract.clips.map { $0.text } == ["kept"], "private text is removed, pinned text stays")

let locked = dir.appendingPathComponent("locked")
try! FileManager.default.createDirectory(at: locked, withIntermediateDirectories: true)
let lockedFile = locked.appendingPathComponent("history.json")
try! Data("precious but unreadable".utf8).write(to: lockedFile)
try! FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: locked.path)
let blocked = HistoryStore(file: lockedFile)
try! FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: locked.path)
blocked.add("new clip")
check((try? String(contentsOf: lockedFile, encoding: .utf8)) == "precious but unreadable", "a history that cannot be backed up is never overwritten")

check(HistoryStore.shouldSkip(types: ["public.utf8-plain-text", "org.nspasteboard.ConcealedType"]), "skips passwords")
check(!HistoryStore.shouldSkip(types: ["public.utf8-plain-text"]), "records normal text")

try? FileManager.default.removeItem(at: dir)
if failures > 0 { print("\(failures) test(s) failed"); exit(1) }
print("All history tests passed")
