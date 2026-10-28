# Format

A kdraw document is a folder with the extension `.kdraw`, which macOS shows as a
single file. It holds two JSON files: `drawing.json`, the drawing, and
`changes.json`, the change history that made it. Other files in the folder are
ignored.

A history begins with a canvas change, which sets a new document to 400 × 400
and can't be undone. Replaying the history on an empty 0 × 0 drawing gives
exactly the drawing, and a document where it doesn't is refused.

`drawing.json`:

```json
{
  "version": 1,
  "canvas": [400, 400],
  "shapes": [
    {"type": "rectangle", "center": [210, 200], "size": [100, 60], "rotation": 0,
     "fill": "#4a90d9", "stroke": "#000000", "strokeWidth": 1}
  ]
}
```

`changes.json`:

```json
{
  "version": 1,
  "history": [
    {"canvas": [400, 400]},
    {"add": {"type": "rectangle", "center": [200, 200], "size": [100, 60], "rotation": 0,
             "fill": "#4a90d9", "stroke": "#000000", "strokeWidth": 1}},
    {"update": {"index": 0, "shape": {"type": "rectangle", "center": [210, 200], "size": [100, 60],
                                      "rotation": 0, "fill": "#4a90d9", "stroke": "#000000", "strokeWidth": 1}}}
  ]
}
```

## drawing.json

| key | value |
|---|---|
| `version` | the format version, `1` |
| `canvas` | `[width, height]`, each more than 0 |
| `shapes` | the shapes, bottom first |

## changes.json

| key | value |
|---|---|
| `version` | the format version, `1` |
| `history` | the changes, oldest first |

## Shapes

Every key is required, and no others are allowed.

| key | for | value |
|---|---|---|
| `type` | all | `line`, `rectangle` or `oval` |
| `center` | all | `[x, y]`: the middle, or halfway along a line |
| `size` | rectangle, oval | `[width, height]` before turning, each 0 or more |
| `length` | line | 0 or more |
| `rotation` | all | degrees clockwise about the center |
| `fill` | rectangle, oval | a color |
| `stroke` | all | a color |
| `strokeWidth` | all | 0 or more |

A color is `#rrggbb`, `#rrggbbaa` or `none`. The origin is the top-left corner,
and y grows downwards.

## Changes

Each change is an object with one key:

| change | value | does |
|---|---|---|
| `add` | a shape | adds it on top |
| `update` | `{"index": N, "shape": shape}` | replaces shape N, counted from 0 |
| `delete` | N | removes shape N |
| `canvas` | `[width, height]` | sets the canvas size |

## Writing and reading

kdraw writes each file with sorted keys and two-space indents. It reads any
valid JSON, but both files must have version `1`, and every key the tables name
is required, with no others allowed. A problem is reported with the file and
where in it: `changes.json: history[2].add.size: expected two numbers`.
