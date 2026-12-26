/// Moves through the newest clips, one tap at a time.
enum TapCycle {
    static let limit = 10

    static func next(after index: Int, count: Int) -> Int? {
        let length = min(count, limit)
        guard length > 0 else { return nil }
        return index + 1 < length ? index + 1 : 0
    }
}
