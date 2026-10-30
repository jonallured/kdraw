# Rulers

Rulers run along the top and left of the canvas, in the drawing's points. Each
has a tick every 10 points and a labeled one every 50, and when the drawing is
small on screen the labels spread out to every 100, 250 or more so they don't
crowd each other.

The cursor's position is marked on both rulers in the cursor color, with its x
on the top ruler and its y on the left, and the markers move as the cursor
does. That's where the cursor's position is shown, so the status line doesn't
repeat it.

`:rulers` hides or shows them, and the drawing grows to fill the space they
leave.
