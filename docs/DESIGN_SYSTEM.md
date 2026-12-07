# Still design system

Open **Window → Design System**. **Components** puts foundations, button
feedback, sidebar rows, the native composer, message variants, Markdown and
reasoning together. **Chat states** and **Settings** render complete surfaces
so you can also inspect the layout around a component.

- **Chat states:** opening and empty, draft and UTF-8 limit, missing server,
  local startup and server connection, reasoning and streaming, paused in a
  different chat, stop and failure, output limit and regenerate, search matches
  and empty results, chat storage errors, long transcript.
- **Settings:** default, configured server, connection in progress, success,
  unknown model and failure, loaded model, save in progress and validation
  failure, read-only.
- **Interactive checks:** model popover, disabled/send/stop, tab focus, reasoning
  expansion and sheet, search navigation, rename/delete, scrolling and jump to
  latest. Copy intentionally uses the system clipboard. Finder shortcuts are
  disabled in examples.

## Fast visual pass on a Mac

1. Run `swift test`, then `Scripts/build.sh --install`. Reopen Still and
   select **Window → Design System**.
2. At the default window size, capture **Components** at the top and at the
   composer. Capture **Chat states → Reasoning**, **Chats not saving**, and
   **Settings → Settings validation error** in Light and Dark. Use the same
   window bounds for before/after comparisons. For layout changes, also check
   the smallest window width.
3. Use Shift-Command-4 then Space to capture just the gallery window. Keep
   experimental captures outside the repository. Check truncation, contrast,
   focus indication, AppKit editor alignment, and that a sheet anchors to the
   gallery, not the main window.
4. In the sample chat, send, stop, retry and rename; test and save example
   Settings. Switch to the main chat and confirm its selection, draft and
   Settings haven’t changed. Confirm the gallery does not start a model.
   Close the gallery and check that Command-N still targets the main window.

Add a fixture for each new user-visible state; render the product control
rather than copying its markup or styling. For states that need real runtime
signals, hold fixtures at the transition you need to inspect.
