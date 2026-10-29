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

`d` duplicates the shape `i` would change, or in layers mode the selected
shape. The copy goes on top of the shape's layer, 10 right and 10 down, and
insert mode starts on it as it does for a new shape.
