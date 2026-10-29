import Foundation

public struct Theme: Equatable, Sendable {
    public var cursor: Color
    public var background: Color
    public var gridlines: Color

    public static let standard = Theme(cursor: Color(hex: "#f24d1a")!, background: Color(hex: "#ececec")!,
                                       gridlines: Color(hex: "#d1d1d1")!)

    public init(cursor: Color, background: Color, gridlines: Color) {
        self.cursor = cursor
        self.background = background
        self.gridlines = gridlines
    }

    public init(defaults: UserDefaults) {
        self = .standard
        for setting in Setting.allCases {
            if let hex = defaults.string(forKey: setting.key), let color = Color(hex: hex) {
                self[keyPath: setting.color] = color
            }
        }
    }
}

public enum Setting: String, CaseIterable, Sendable {
    case cursor, background, gridlines

    public var title: String {
        switch self {
        case .cursor: "Cursor"
        case .background: "Behind the canvas"
        case .gridlines: "Gridlines"
        }
    }

    public var color: WritableKeyPath<Theme, Color> {
        switch self {
        case .cursor: \.cursor
        case .background: \.background
        case .gridlines: \.gridlines
        }
    }

    var key: String { "\(rawValue)Color" }
}

extension UserDefaults {
    public func set(_ color: Color, for setting: Setting) {
        set(color.hex, forKey: setting.key)
    }
}
