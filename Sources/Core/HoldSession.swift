/// Decides what a press of the shortcut means, and what letting go means.
struct HoldSession {
    enum Press { case open, step, close }
    enum Release { case paste, stayOpen }

    private(set) var isHolding = false
    private var presses = 0
    private var upReadings = 0

    mutating func press(panelOpen: Bool) -> Press {
        if isHolding {
            presses += 1
            upReadings = 0
            return .step
        }
        if panelOpen { return .close }
        isHolding = true
        presses = 1
        upReadings = 0
        return .open
    }

    /// Call often while holding. Needs two "up" readings in a row, because a press
    /// can still be waiting in the event queue when the keys are already up.
    mutating func tick(modifiersDown: Bool) -> Release? {
        guard isHolding else { return nil }
        if modifiersDown {
            upReadings = 0
            return nil
        }
        upReadings += 1
        guard upReadings >= 2 else { return nil }
        isHolding = false
        return presses >= 2 ? .paste : .stayOpen
    }

    mutating func cancel() { isHolding = false }
}
