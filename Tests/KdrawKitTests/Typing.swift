import KdrawKit

extension Editor {
    @discardableResult
    func type(_ notation: String) -> Editor {
        guard let keys = Key.parse(notation) else { fatalError("bad key notation: \(notation)") }
        handle(keys)
        return self
    }

    var changesMade: ArraySlice<Change> { history.changes.dropFirst(History.start().count) }
}
