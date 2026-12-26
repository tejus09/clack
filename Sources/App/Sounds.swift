import AppKit

@MainActor
enum Sounds {
    enum Effect: String, CaseIterable {
        case open, clack, tick, pin, trash
    }

    private static var cache: [Effect: NSSound] = [:]

    static func play(_ effect: Effect) {
        guard Settings.sounds else { return }
        if cache[effect] == nil,
           let url = Bundle.main.url(forResource: effect.rawValue, withExtension: "wav") {
            cache[effect] = NSSound(contentsOf: url, byReference: false)
        }
        cache[effect]?.stop()
        cache[effect]?.play()
    }
}
