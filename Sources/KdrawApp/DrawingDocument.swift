import AppKit
import KdrawKit
import UniformTypeIdentifiers

@objc(DrawingDocument)
final class DrawingDocument: NSDocument {
    private(set) var editor = Editor()
    nonisolated(unsafe) private var folder: FileWrapper?

    nonisolated override class var autosavesInPlace: Bool { true }

    override func makeWindowControllers() {
        addWindowController(DrawingWindowController(document: self))
    }

    nonisolated override func fileWrapper(ofType typeName: String) throws -> FileWrapper {
        let files = MainActor.assumeIsolated { Format.files(for: editor.document) }
        let folder = self.folder ?? FileWrapper(directoryWithFileWrappers: [:])
        for (name, data) in files {
            if let old = folder.fileWrappers?[name] { folder.removeFileWrapper(old) }
            folder.addRegularFile(withContents: data, preferredFilename: name)
        }
        self.folder = folder
        return folder
    }

    nonisolated override func read(from fileWrapper: FileWrapper, ofType typeName: String) throws {
        var files: [String: Data] = [:]
        for (name, file) in fileWrapper.fileWrappers ?? [:] where file.isRegularFile {
            files[name] = file.regularFileContents
        }
        let history: History
        do {
            history = try History(saved: Format.document(from: files).history)
        } catch {
            throw NSError(domain: NSCocoaErrorDomain, code: NSFileReadCorruptFileError,
                          userInfo: [NSLocalizedFailureReasonErrorKey: String(describing: error)])
        }
        folder = fileWrapper
        MainActor.assumeIsolated {
            editor = Editor(history: history)
            refresh()
        }
    }

    func edit(_ body: (Editor) -> Void) {
        let before = editor.history
        body(editor)
        let after = editor.history
        if after != before {
            if after.changes == before.changes {
                updateChangeCount(after.position < before.position ? .changeUndone : .changeRedone)
            } else {
                updateChangeCount(.changeDone)
            }
        }
        refresh()
    }

    func refresh() {
        for case let controller as DrawingWindowController in windowControllers { controller.refresh() }
    }

    @objc func exportPNG(_ sender: Any?) {
        guard let window = windowControllers.first?.window else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = (displayName as NSString).deletingPathExtension + ".png"
        let data = ExportFormat.png.data(for: editor.drawing)
        panel.beginSheetModal(for: window) { response in
            guard response == .OK, let url = panel.url else { return }
            do {
                try data.write(to: url)
            } catch {
                self.presentError(error)
            }
        }
    }
}
