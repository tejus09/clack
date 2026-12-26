import Foundation

enum Settings {
    private static let defaults = UserDefaults.standard

    static var sounds: Bool {
        get { defaults.object(forKey: "sounds") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "sounds") }
    }
    static var effects: Bool {
        get { defaults.object(forKey: "effects") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "effects") }
    }
    static var hasLaunched: Bool {
        get { defaults.bool(forKey: "hasLaunched") }
        set { defaults.set(newValue, forKey: "hasLaunched") }
    }
    static var askedToPaste: Bool {
        get { defaults.bool(forKey: "askedToPaste") }
        set { defaults.set(newValue, forKey: "askedToPaste") }
    }
    static var shortcut: Int {
        get { defaults.integer(forKey: "shortcut") }
        set { defaults.set(newValue, forKey: "shortcut") }
    }
}
