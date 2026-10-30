# Commands

The commands command mode has:

- help
- canvas
- grid
- rulers
- layers
- name

A coordinate on its own, such as `:120,80`, moves the cursor to that x and y in
the drawing's points, the way vim's `:42` goes to a line. The numbers can have
decimals and a space after the comma, and a coordinate off the drawing puts the
cursor on its nearest edge. It works from normal and layers mode, and moving
the cursor isn't a change.
