import AppKit
import KdrawKit

final class SettingsWindowController: NSWindowController {
    static let shared = SettingsWindowController()

    var wells: [Setting: NSColorWell] = [:]

    init() {
        let window = NSWindow(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
        window.title = "Settings"
        super.init(window: window)
        let theme = Theme(defaults: .standard)
        let rows = Setting.allCases.map { setting in
            let well = NSColorWell(style: .default)
            well.color = NSColor(cgColor: theme[keyPath: setting.color].cgColor)!
            well.target = self
            well.action = #selector(chooseColor(_:))
            wells[setting] = well
            return [NSTextField(labelWithString: setting.title + ":"), well]
        }
        let grid = NSGridView(views: rows)
        grid.column(at: 0).xPlacement = .trailing
        grid.rowAlignment = .firstBaseline
        grid.rowSpacing = 12
        grid.columnSpacing = 10
        grid.translatesAutoresizingMaskIntoConstraints = false
        let content = NSView()
        content.addSubview(grid)
        NSLayoutConstraint.activate([
            grid.topAnchor.constraint(equalTo: content.topAnchor, constant: 20),
            grid.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -20),
            grid.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            grid.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),
        ])
        window.contentView = content
        window.center()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not used") }

    @objc func chooseColor(_ sender: NSColorWell) {
        guard let setting = wells.first(where: { $0.value === sender })?.key,
              let rgb = sender.color.usingColorSpace(.sRGB)
        else { return }
        func byte(_ component: CGFloat) -> UInt8 { UInt8((component * 255).rounded()) }
        UserDefaults.standard.set(Color(red: byte(rgb.redComponent), green: byte(rgb.greenComponent),
                                        blue: byte(rgb.blueComponent), alpha: byte(rgb.alphaComponent)), for: setting)
        for case let document as DrawingDocument in NSDocumentController.shared.documents { document.refresh() }
    }
}
