import AppKit

/// The capture modes shown in the All-in-One bar (inside the selection overlay).
struct PickerOption: Identifiable {
    let action: ShortcutAction
    let label: String
    let symbol: String
    var id: String { action.rawValue }

    static let all: [PickerOption] = [
        PickerOption(action: .area, label: "Area", symbol: "rectangle.dashed"),
        PickerOption(action: .detect, label: "Detect", symbol: "viewfinder"),
        PickerOption(action: .window, label: "Window", symbol: "macwindow"),
        PickerOption(action: .fullscreen, label: "Screen", symbol: "menubar.dock.rectangle"),
        PickerOption(action: .scrolling, label: "Scrolling", symbol: "arrow.up.and.down.text.horizontal"),
        PickerOption(action: .timer, label: "Timer", symbol: "timer"),
        PickerOption(action: .ocr, label: "Text", symbol: "text.viewfinder"),
        PickerOption(action: .record, label: "Record", symbol: "record.circle"),
        PickerOption(action: .recordGIF, label: "GIF", symbol: "photo.stack"),
    ]
}

