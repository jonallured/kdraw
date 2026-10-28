# Keys

What each key does, by mode. `:help` shows the same rows.

## Normal

- h j k l: move the cursor 10 (H J K L: 1)
- r o -: add a rectangle, oval or line
- i: change the shape under the cursor
- u  ⌃R: undo, redo
- :: command mode

## Insert

- m s t: h j k l move, resize or turn
- c C: fill or outline color, then a letter
- [ ]: outline thinner, thicker
- x: delete the shape
- esc: done: back to normal

The arrows work like `h j k l`, and with ⇧ like `H J K L`. Turning goes 15° a
step, or 1° with ⇧. A new rectangle is 100 × 60, an oval 80 × 80, and a line
100 long, centered on the cursor.
