import AppKit

@MainActor
enum Focus {
    /// Makes Clack the active app for an alert, then hands back to the app you were using.
    static func borrow<T>(_ body: () -> T) -> T {
        let previous = NSWorkspace.shared.frontmostApplication
        NSApp.activate(ignoringOtherApps: true)
        let result = body()
        if let previous = previous, previous != NSRunningApplication.current {
            NSApp.yieldActivation(to: previous)
            previous.activate(from: NSRunningApplication.current)
        }
        return result
    }
}
