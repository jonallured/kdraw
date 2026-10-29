import AppKit
import KdrawKit

final class DrawerView: NSView {
    static let width = 220.0
    let list = NSStackView()
    let scroll = NSScrollView()

    init() {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        setAccessibilityIdentifier("layers drawer")
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        wantsLayer = true
        layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor

        list.orientation = .vertical
        list.alignment = .leading
        list.spacing = 0
        list.translatesAutoresizingMaskIntoConstraints = false
        let content = FlippedView()
        content.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(list)
        scroll.documentView = content
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = false
        scroll.translatesAutoresizingMaskIntoConstraints = false
        addSubview(scroll)

        let edge = NSView()
        edge.wantsLayer = true
        edge.layer?.backgroundColor = NSColor.separatorColor.cgColor
        edge.translatesAutoresizingMaskIntoConstraints = false
        addSubview(edge)

        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: Self.width),
            scroll.leadingAnchor.constraint(equalTo: leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: edge.leadingAnchor),
            scroll.topAnchor.constraint(equalTo: topAnchor),
            scroll.bottomAnchor.constraint(equalTo: bottomAnchor),
            edge.trailingAnchor.constraint(equalTo: trailingAnchor),
            edge.topAnchor.constraint(equalTo: topAnchor),
            edge.bottomAnchor.constraint(equalTo: bottomAnchor),
            edge.widthAnchor.constraint(equalToConstant: 1),
            content.leadingAnchor.constraint(equalTo: scroll.contentView.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: scroll.contentView.trailingAnchor),
            content.topAnchor.constraint(equalTo: scroll.contentView.topAnchor),
            list.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            list.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            list.topAnchor.constraint(equalTo: content.topAnchor),
            list.bottomAnchor.constraint(equalTo: content.bottomAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not used") }

    func refresh(_ editor: Editor) {
        isHidden = !editor.showsLayers
        guard editor.showsLayers else { return }
        for view in list.arrangedSubviews { view.removeFromSuperview() }
        let drawing = editor.screenDrawing
        let selection = editor.selection
        var selectedRow: NSView?
        for row in editor.rows {
            let label = NSTextField(labelWithString: editor.title(of: row))
            label.lineBreakMode = .byTruncatingTail
            label.setAccessibilityIdentifier("layers row")
            let indent: Double
            switch row {
            case .layer(let index):
                label.font = .boldSystemFont(ofSize: 12)
                label.textColor = drawing.layers[index].hidden ? .tertiaryLabelColor : .labelColor
                indent = 10
            case .shape(let place):
                label.font = .monospacedSystemFont(ofSize: 11, weight: .regular)
                label.textColor = drawing.layers[place.layer].hidden ? .tertiaryLabelColor : .secondaryLabelColor
                indent = 24
            }
            let view = Self.row(holding: label, indent: indent)
            if row == selection {
                view.layer?.backgroundColor = (editor.mode == .layers ? NSColor.selectedContentBackgroundColor
                    : NSColor.unemphasizedSelectedContentBackgroundColor).cgColor
                if editor.mode == .layers { label.textColor = .alternateSelectedControlTextColor }
                label.setAccessibilityValueDescription("selected")
                selectedRow = view
            }
            list.addArrangedSubview(view)
            view.widthAnchor.constraint(equalTo: list.widthAnchor).isActive = true
        }
        if let selectedRow {
            layoutSubtreeIfNeeded()
            selectedRow.scrollToVisible(selectedRow.bounds)
        }
    }

    static func row(holding label: NSTextField, indent: Double) -> NSView {
        let row = NSView()
        row.wantsLayer = true
        row.translatesAutoresizingMaskIntoConstraints = false
        label.translatesAutoresizingMaskIntoConstraints = false
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        row.addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: row.leadingAnchor, constant: indent),
            label.trailingAnchor.constraint(lessThanOrEqualTo: row.trailingAnchor, constant: -8),
            label.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            row.heightAnchor.constraint(equalToConstant: 22),
        ])
        return row
    }
}

final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}
