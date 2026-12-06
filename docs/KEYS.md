# Keys

What each key does, by mode. `:help` shows the same rows.

## Normal

- h j k l: move the cursor 10 (H J K L: 1)
- r o -: add a rectangle, oval or line
- i: change the shape under the cursor
- d: duplicate the shape under the cursor
- u  ⌃R: undo, redo
- tab: layers mode
- :: command mode

## Insert

- m s t: h j k l move, resize or turn
- r: corner radius: h l round a rectangle's corners
- p: points: h j k l move a point of the curve
- n N: next, previous point
- v: corner or smooth point
- a X: add a point after, remove the point
- M: curve method: Hobby or Catmull-Rom
- f F: flip left-right, top-bottom
- c C: fill or outline color, then a letter
- [ ]: outline thinner, thicker
- x: delete the shape
- esc: done: back to normal

## Layers

- j k: down, up the layers and their shapes
- J K: move the layer or shape down, up
- a: add a layer above
- x: delete the layer or shape
- z: hide or show the layer
- R: rename the layer
- i: change the shape
- d: duplicate the shape
- u  ⌃R: undo, redo
- esc tab: back to normal

The arrows work like `h j k l`, and with ⇧ like `H J K L`. Turning goes 15° a
step, or 1° with ⇧. A new rectangle is 100 × 60, an oval 80 × 80, and a line
100 long, centered on the cursor.

New shapes go on top of the current layer, and `i` in normal mode changes the
top shape under the cursor on a layer that isn't hidden. Layers mode opens the
layers drawer on the left of the document, which `:layers` also shows or hides.
The drawer lists the layers top first, each with its shapes under it, top
first. The selected row's layer is the current layer. Moving a shape past the
top or bottom of its layer moves it onto the next layer. A new layer is added
above the current one, and `R` starts `:name` on the command line to rename
it. Deleting a layer deletes its shapes, and a drawing always keeps one layer.
Shapes can't be added to or changed on a hidden layer, and it isn't drawn or
exported.

`r` picks the corner radius tool on a rectangle: `l` rounds its corners 10
more and `h` 10 less, or 1 with ⇧. The corners are quarter circles, and a
radius can't be more than half the rectangle's shorter side, so the most it
can be makes a stadium, or a circle from a square. Resizing keeps the radius,
except where the rectangle gets too small for it.

`p` turns the shape into a curve through points and picks the points tool. A
rectangle becomes its four corners, an oval four smooth points on its sides,
and a line an open curve through its ends; a curve stays as it is. A rectangle
with rounded corners becomes twelve points: a corner where each arc meets a
side and a smooth point halfway round each arc, and the curve through them
stays within a thousandth of the arcs. kdraw draws the curve through the
points, bending smoothly at a smooth point and changing direction freely at a
corner. The selected point is filled in, a
corner is a square and a smooth point a circle, and the cursor follows the
selected point. `a` adds a point halfway along the curve to the next point, or
beyond the end of an open curve, and `X` removes one, though a closed curve
keeps three and an open one two. `M` switches between Hobby's method, which
looks best but can bend the curve a few points away from an edit, and
Catmull-Rom, which keeps an edit's effect next to it. `n N v a X M` work only
with the points tool. Move, resize and turn work on a curve's points, about
their average.

`d` duplicates the shape `i` would change, or in layers mode the selected
shape. The copy goes on top of the shape's layer, 10 right and 10 down, and
insert mode starts on it as it does for a new shape.

`f` flips the shape left-right and `F` top-bottom, about its center. A
rectangle, oval or line flips by turning the other way, and a curve's points
are mirrored. `d` and then `f` makes a mirrored copy, such as a second eye.
