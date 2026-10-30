import AppKit
import KdrawKit

final class CanvasView: NSView, NSMenuItemValidation {
    unowned let document: DrawingDocument
    let help = NSTextField(labelWithString: Help.text)

    init(document: DrawingDocument) {
        self.document = document
        super.init(frame: .zero)
        help.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        help.textColor = .white
        help.drawsBackground = true
        help.backgroundColor = NSColor(white: 0.12, alpha: 0.94)
        help.translatesAutoresizingMaskIntoConstraints = false
        help.isHidden = true
        addSubview(help)
        NSLayoutConstraint.activate([
            help.centerXAnchor.constraint(equalTo: centerXAnchor),
            help.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not used") }

    var editor: Editor { document.editor }

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }

    func refresh() {
        help.isHidden = !editor.showsHelp
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        let theme = Theme(defaults: .standard)
        context.setFillColor(theme.background.cgColor)
        context.fill(bounds)
        let drawing = editor.screenDrawing
        let frame = Rulers.frame(of: drawing, in: bounds, rulers: editor.showsRulers), scale = frame.width / drawing.width
        context.saveGState()
        context.translateBy(x: frame.minX, y: frame.minY)
        context.scaleBy(x: scale, y: scale)
        Overlay.draw(editor, theme: theme, in: context, unit: 1 / scale)
        context.restoreGState()
        if editor.showsRulers { Rulers.draw(cursor: editor.cursor, of: drawing, at: frame, in: bounds, theme: theme, in: context) }
    }

    override func keyDown(with event: NSEvent) {
        let flags = event.modifierFlags
        guard let key = KeyEvent.key(characters: event.characters, keyCode: event.keyCode, shift: flags.contains(.shift),
                                     control: flags.contains(.control), command: flags.contains(.command))
        else { return super.keyDown(with: event) }
        document.edit { $0.handle(key) }
    }

    override func mouseDown(with event: NSEvent) {}

    @objc func undo(_ sender: Any?) { document.edit { $0.undo() } }
    @objc func redo(_ sender: Any?) { document.edit { $0.redo() } }

    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        switch item.action {
        case #selector(undo(_:)): editor.canUndo
        case #selector(redo(_:)): editor.canRedo
        default: true
        }
    }
}
