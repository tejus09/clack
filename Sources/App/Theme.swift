import SwiftUI

enum Theme {
    static let chassis = rgb(0xE7DFCB)
    static let chassisEdge = rgb(0xBDB199)
    static let keyTop = rgb(0xF8F4E9)
    static let keyHot = rgb(0xFFFDF6)
    static let keySide = rgb(0xB9AC91)
    static let ink = rgb(0x2E2A23)
    static let faded = rgb(0x7D7463)
    static let accent = rgb(0xE4572E)
    static let screen = rgb(0xC9D3B5)
    static let screenInk = rgb(0x26301C)

    static func mono(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    private static func rgb(_ hex: Int) -> Color {
        Color(.sRGB,
              red: Double((hex >> 16) & 0xFF) / 255,
              green: Double((hex >> 8) & 0xFF) / 255,
              blue: Double(hex & 0xFF) / 255,
              opacity: 1)
    }
}

/// A raised keycap: a darker side below a light top face.
struct Keycap: View {
    var fill: Color
    var depth: CGFloat
    var radius: CGFloat = 10

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: radius).fill(Theme.keySide).offset(y: depth)
            RoundedRectangle(cornerRadius: radius).fill(fill)
            RoundedRectangle(cornerRadius: radius).strokeBorder(Theme.chassisEdge, lineWidth: 1)
        }
    }
}
