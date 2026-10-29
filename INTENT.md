# Intent

The mouse should never be involved in drawing.

Normal mode means moving a cursor around the drawing area.

Command mode should be focused on drawing not on kdraw documents.

Use macOS document management functionality rather than building it ourselves.

A kdraw document should be JSON data representing the drawing coupled with the change history that generated it.

Command mode is discoverable via the `:help` command not by using the macOS menus.

Only simple shapes are supported, and any of them can be turned into a curve through points.

A curve goes through its points, each smooth or a corner, and kdraw works out how it bends between them, so there are no handles to drag.

The current mode is always shown in the status line which sits above the command line.

The macOS menus cannot be used to draw.

Replaying a document's change history results in exactly its drawing.

What is on screen is what is saved except while in insert mode.

Undo walks back through the change history.

The change history is a timeline. Redo moves forward along it, after undo has moved back. A new change made after an undo starts a new timeline from that point, and what was undone can no longer be redone.

A saved document's history ends at the current point on the timeline. Saving doesn't change the timeline in the open window, so redo still works until a new change is made or the document is closed.

The change history holds only changes to the drawing. Moving the cursor and switching modes aren't changes, so each change carries everything it needs, such as where a shape goes.

Esc always returns to normal mode, except while insert mode waits for a color letter, where it cancels the color choice and stays in insert mode.

Insert mode is where a shape is added or changed, with the same tools either way. Leaving insert mode makes everything done in it one change.

Exporting drawings to standard formats is done via macOS menus.

Insert mode works on one shape at a time.

A drawing's shapes are on layers. Layers mode shows the layers and the shapes on each in a drawer on the left of the document.

All settings belong in a Settings window like typical macOS apps.
