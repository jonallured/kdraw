public enum KeyEvent {
    public static func key(characters: String?, keyCode: UInt16, shift: Bool = false,
                           control: Bool = false, command: Bool = false) -> Key? {
        guard !command else { return nil }
        switch keyCode {
        case 36, 76: return .enter
        case 53: return .escape
        case 51, 117: return .backspace
        case 48: return .tab
        case 123: return .arrow(.left, shifted: shift)
        case 124: return .arrow(.right, shifted: shift)
        case 125: return .arrow(.down, shifted: shift)
        case 126: return .arrow(.up, shifted: shift)
        default: break
        }
        guard let characters, characters.count == 1, let character = characters.first,
              let scalar = character.unicodeScalars.first
        else { return nil }
        if control {
            if (1...26).contains(scalar.value) { return .control(Character(UnicodeScalar(scalar.value + 96)!)) }
            return .control(Character(character.lowercased()))
        }
        guard scalar.value >= 32, !(0xF700...0xF8FF).contains(scalar.value) else { return nil }
        return .char(character)
    }
}
