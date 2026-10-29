# Agents

Read [INTENT.md](INTENT.md) first: it says what kdraw should do.

The [docs](docs/) folder has more detail, such as the shapes kdraw supports in
[docs/SHAPES.md](docs/SHAPES.md).

## Building and testing

```sh
swift test        # the kit: model, history, format, editor, rendering
bin/uitest        # the app, driven by XCUITests
bin/run           # build kdraw.app into build/ and open it
```

`Sources/KdrawKit` holds everything but the app shell and has no AppKit, so
it's all tested by `swift test`. `Sources/KdrawApp` is the Mac app: documents,
windows, menus and keys. `kdraw.xcodeproj` builds it, linking `KdrawKit` from
the package, and its UI tests in `Tests/KdrawUITests` drive it.

## Commits

A commit message's first line is at most 50 characters. A body may follow,
after a blank line.

## Comments

Don't write comments in the implementation or the tests. Names and structure
should make the code clear, and INTENT.md and docs/ say why it does what it
does. Jon allows only the most important comments, so ask him before adding
one.
