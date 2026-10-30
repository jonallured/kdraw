public enum Command: String, CaseIterable, Sendable {
    case help, canvas, grid, rulers, layers, name

    public var usage: (String, String) {
        switch self {
        case .help: (":help", "this list")
        case .canvas: (":canvas WxH", "the canvas size")
        case .grid: (":grid", "gridlines on or off")
        case .rulers: (":rulers", "rulers on or off")
        case .layers: (":layers", "the layers drawer on or off")
        case .name: (":name NAME", "rename the current layer")
        }
    }
}
