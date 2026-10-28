public enum Command: String, CaseIterable, Sendable {
    case help, canvas, grid

    public var usage: (String, String) {
        switch self {
        case .help: (":help", "this list")
        case .canvas: (":canvas WxH", "the canvas size")
        case .grid: (":grid", "gridlines on or off")
        }
    }
}
