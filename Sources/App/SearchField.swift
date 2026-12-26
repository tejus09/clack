import AppKit
import SwiftUI

/// An AppKit text field, so the panel can focus it reliably every time it opens.
struct SearchField: NSViewRepresentable {
    let model: PanelModel

    func makeCoordinator() -> Coordinator { Coordinator(model: model) }

    func makeNSView(context: Context) -> NSTextField {
        let field = NSTextField()
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = NSFont.monospacedSystemFont(ofSize: 15, weight: .medium)
        field.textColor = NSColor(srgbRed: 0.15, green: 0.19, blue: 0.11, alpha: 1)
        field.placeholderString = "type to search"
        field.delegate = context.coordinator
        model.searchField = field
        return field
    }

    func updateNSView(_ field: NSTextField, context: Context) {}

    @MainActor
    final class Coordinator: NSObject, NSTextFieldDelegate {
        let model: PanelModel
        init(model: PanelModel) { self.model = model }

        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? NSTextField else { return }
            model.query = field.stringValue
        }
    }
}
