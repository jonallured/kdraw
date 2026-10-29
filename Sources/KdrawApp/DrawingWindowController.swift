import AppKit
import KdrawKit

final class DrawingWindowController: NSWindowController {
    let canvas: CanvasView
    let status = NSTextField(labelWithString: "")
    let commandLine = NSTextField(labelWithString: "")

    init(document: DrawingDocument) {
        canvas = CanvasView(document: document)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 760, height: 720),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        window.minSize = NSSize(width: 480, height: 400)
        super.init(window: window)
        shouldCascadeWindows = true

        status.setAccessibilityIdentifier("status line")
        commandLine.setAccessibilityIdentifier("command line")
        status.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        status.lineBreakMode = .byTruncatingTail
        status.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        commandLine.font = NSFont(name: "Courier", size: 13) ?? .monospacedSystemFont(ofSize: 13, weight: .regular)
        commandLine.textColor = .white

        let statusBar = bar(holding: status, height: 24)
        let commandBar = bar(holding: commandLine, height: 24)
        commandBar.wantsLayer = true
        commandBar.layer?.backgroundColor = NSColor.black.cgColor

        let stack = NSStackView(views: [canvas, statusBar, commandBar])
        stack.orientation = .vertical
        stack.spacing = 0
        for view in [statusBar, commandBar, canvas] {
            view.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        }
        window.contentView = stack
        window.makeFirstResponder(canvas)
        refresh()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not used") }

    func bar(holding label: NSTextField, height: Double) -> NSView {
        let bar = NSView()
        bar.translatesAutoresizingMaskIntoConstraints = false
        label.translatesAutoresizingMaskIntoConstraints = false
        bar.addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: bar.leadingAnchor, constant: 10),
            label.trailingAnchor.constraint(lessThanOrEqualTo: bar.trailingAnchor, constant: -10),
            label.centerYAnchor.constraint(equalTo: bar.centerYAnchor),
            bar.heightAnchor.constraint(equalToConstant: height),
        ])
        return bar
    }

    func refresh() {
        status.stringValue = canvas.editor.status
        commandLine.stringValue = canvas.editor.commandLine
        canvas.refresh()
    }
}
