public enum Key: Hashable, Sendable {
    case char(Character)
    case control(Character)
    case enter, escape, backspace, tab
    case arrow(Direction, shifted: Bool)

    public enum Direction: Hashable, Sendable { case left, right, up, down }

    public static func parse(_ notation: String) -> [Key]? {
        var keys: [Key] = []
        var rest = Substring(notation)
        while let first = rest.first {
            if first == "<", let close = rest.firstIndex(of: ">") {
                guard let key = named(String(rest[rest.index(after: rest.startIndex)..<close])) else { return nil }
                keys.append(key)
                rest = rest[rest.index(after: close)...]
            } else {
                keys.append(.char(first))
                rest = rest.dropFirst()
            }
        }
        return keys
    }

    static func named(_ name: String) -> Key? {
        let lower = name.lowercased()
        switch lower {
        case "cr": return .enter
        case "esc": return .escape
        case "bs": return .backspace
        case "tab": return .tab
        case "space": return .char(" ")
        case "lt": return .char("<")
        default: break
        }
        if lower.hasPrefix("c-"), lower.count == 3, let c = lower.last { return .control(c) }
        let shifted = lower.hasPrefix("s-")
        switch shifted ? String(lower.dropFirst(2)) : lower {
        case "left": return .arrow(.left, shifted: shifted)
        case "right": return .arrow(.right, shifted: shifted)
        case "up": return .arrow(.up, shifted: shifted)
        case "down": return .arrow(.down, shifted: shifted)
        default: return nil
        }
    }

    public var notation: String {
        switch self {
        case .char(" "): "<space>"
        case .char("<"): "<lt>"
        case .char(let c): String(c)
        case .control(let c): "<C-\(c)>"
        case .enter: "<cr>"
        case .escape: "<esc>"
        case .backspace: "<bs>"
        case .tab: "<tab>"
        case .arrow(let direction, let shifted): "<\(shifted ? "S-" : "")\(direction)>"
        }
    }
}
