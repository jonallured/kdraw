# Format

A kdraw document is a folder with the extension `.kdraw`, which macOS shows as a
single file. It holds two JSON files: `drawing.json`, the drawing, and
`changes.json`, the change history that made it. Other files in the folder are
ignored.

A history begins with two changes that can't be undone: a canvas change, which
sets a new document to 400 × 400, and an `addLayer` change, which gives it its
first layer, named `Layer 1`. Replaying the history on an empty 0 × 0 drawing
with no layers gives exactly the drawing, and a document where it doesn't is
refused.

`drawing.json`:

```json
{
  "version": 2,
  "canvas": [400, 400],
  "layers": [
    {"name": "Layer 1", "hidden": false, "shapes": [
      {"type": "rectangle", "center": [210, 200], "size": [100, 60], "rotation": 0,
       "fill": "#4a90d9", "stroke": "#000000", "strokeWidth": 1}
    ]},
    {"name": "Layer 2", "hidden": true, "shapes": []}
  ]
}
```

`changes.json`:

```json
{
  "version": 2,
  "history": [
    {"canvas": [400, 400]},
    {"addLayer": {"index": 0, "name": "Layer 1"}},
    {"add": {"layer": 0, "shape": {"type": "rectangle", "center": [200, 200], "size": [100, 60], "rotation": 0,
                                   "fill": "#4a90d9", "stroke": "#000000", "strokeWidth": 1}}},
    {"update": {"at": [0, 0], "shape": {"type": "rectangle", "center": [210, 200], "size": [100, 60],
                                        "rotation": 0, "fill": "#4a90d9", "stroke": "#000000", "strokeWidth": 1}}},
    {"addLayer": {"index": 1, "name": "Layer 2"}},
    {"hideLayer": {"index": 1, "hidden": true}}
  ]
}
```

## drawing.json

| key | value |
|---|---|
| `version` | the format version, `2` |
| `canvas` | `[width, height]`, each more than 0 |
| `layers` | the layers, bottom first, at least one |

## Layers

| key | value |
|---|---|
| `name` | the layer's name, not empty |
| `hidden` | `true` if the layer isn't drawn or exported |
| `shapes` | the layer's shapes, bottom first |

## changes.json

| key | value |
|---|---|
| `version` | the format version, `2` |
| `history` | the changes, oldest first |

## Shapes

Every key is required, except `radius`, and no others are allowed.

| key | for | value |
|---|---|---|
| `type` | all | `line`, `rectangle`, `oval` or `curve` |
| `center` | line, rectangle, oval | `[x, y]`: the middle, or halfway along a line |
| `size` | rectangle, oval | `[width, height]` before turning, each 0 or more |
| `length` | line | 0 or more |
| `rotation` | line, rectangle, oval | degrees clockwise about the center |
| `radius` | rectangle | the corner radius, 0 or more; left out when the corners are square |
| `points` | curve | the points the curve goes through, in order |
| `closed` | curve | `true` if the last point joins back to the first |
| `method` | curve | `hobby` or `catmullRom`: how the curve is drawn through its points |
| `fill` | rectangle, oval, closed curve | a color |
| `stroke` | all | a color |
| `strokeWidth` | all | 0 or more |

A curve's point is `{"at": [x, y], "corner": false}`. At a corner the curve can
change direction; elsewhere it passes through smoothly. A closed curve has at
least three points and an open one at least two.

A color is `#rrggbb`, `#rrggbbaa` or `none`. The origin is the top-left corner,
and y grows downwards.

## Changes

Each change is an object with one key. Layers are counted from 0 at the bottom,
and a shape's place is `[layer, index]`, its index counted from 0 at the bottom
of its layer.

| change | value | does |
|---|---|---|
| `add` | `{"layer": N, "shape": shape}` | adds it on top of layer N |
| `update` | `{"at": place, "shape": shape}` | replaces the shape at place |
| `delete` | place | removes the shape at place |
| `moveShape` | `{"from": place, "to": place}` | takes the shape out, then puts it at `to` |
| `addLayer` | `{"index": N, "name": name}` | adds an empty layer at N |
| `deleteLayer` | N | removes layer N and its shapes, but never the last layer |
| `moveLayer` | `{"from": N, "to": M}` | takes layer N out, then puts it at M |
| `renameLayer` | `{"index": N, "name": name}` | renames layer N |
| `hideLayer` | `{"index": N, "hidden": true or false}` | hides or shows layer N |
| `canvas` | `[width, height]` | sets the canvas size |

## Writing and reading

kdraw writes each file with sorted keys and two-space indents. It reads any
valid JSON, but both files must have version `2`, and every key the tables name
is required, with no others allowed. Documents from earlier versions aren't
read. A problem is reported with the file and where in it:
`changes.json: history[2].add.shape.size: expected two numbers`.
