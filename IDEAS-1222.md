# Ideas for Fully, 22 December 2026

New functions and better old ones, best first, from reading the app and the decisions about it; no complaints were
gathered for this one. Three are drafted, each on its own branch from main `37dcaa9`.

Fully does one thing: a double-click fills the window, and the size stays. So the question asked of every idea was
where that promise ends today without a person expecting it to, and not which other window sizes could be offered.

## Drafted

1. **A window filled by macOS keeps its size too** (`draft/keep-size`). Fill in the green button's menu, 🌐⌃F, a drag to
   the top of the screen: such a window also gets its size back after a drag.
   - Helps: everyone who fills in more than one way, several times a day; and whoever hasn't switched macOS's own
     double-click off yet.
   - Costs: one new file and about 60 lines; no control.
   - Could go wrong: the window is small while it is carried and grows when let go; with another window manager that
     restores sizes on a drag, the two would disagree.
2. **Filled windows follow the screen** (`draft/follow-screen`). A monitor plugged in or out, another resolution, the Dock
   shown or moved: windows that filled the old space fill the new one.
   - Helps: everyone with a MacBook and a monitor, twice a day, every open window at once.
   - Costs: one new file and about 65 lines; no control.
   - Could go wrong: it is the first time Fully moves a window without a click. Only a window that stood exactly at the
     old visible frame is touched. Windows on other Spaces are out of reach.
3. **`fully-cli why`** (`draft/why`). Says what a double-click under the pointer would do and for what reason.
   - Helps: whoever meets a window that doesn't fill, rarely, but then it is the only way to learn anything.
   - Costs: about 25 lines in the command line; nothing in the window.
   - Could go wrong: little. It clicks nothing and prints no titles.

## Next

4. **Room for Stage Manager.** With Stage Manager on and its strip shown, leave the strip free, as macOS's Fill does.
   - Helps: those who use Stage Manager, at every fill.
   - Costs: reading one system setting and the strip's side; no control. First to be measured: what macOS's Fill leaves.
   - Could go wrong: the setting is not documented, so a new macOS can move it; then Fully fills as today.
5. **Every window of an app at once: `fully-cli fill --all [APP]`.** After a restart, one command instead of ten double-clicks.
   - Helps: people who script their desk, now and then.
   - Costs: about 15 lines in the command line.
   - Could go wrong: nothing much; it does what `fill` does, in turn.
6. **The window shows whether Accessibility is granted**, in the row that already speaks of macOS's double-click: red with
   Change… while it is missing.
   - Helps: everyone once, at the first start, and after a grant is lost.
   - Costs: the row learns a second state; no new row.
   - Could go wrong: a running process may keep the old answer on macOS 27, so the row must ask as the app itself does.
7. **Live, during the drag.** The next step of draft 1: the size comes back as soon as macOS takes it, not at the end.
   - Helps: the same people; it would look as if nothing had happened.
   - Costs: following the drag's events, only while a filled window is carried.
   - Could go wrong: two hands on one window at a time; it has to be tried on a Mac before it is promised.
8. **Windows on other Spaces follow the screen when their Space comes to the front.** The rest of draft 2.
   - Helps: people with several Spaces and a monitor, daily.
   - Costs: remembering the last change of screen until each Space has been seen; about 20 lines.
   - Could go wrong: a window seen moving a moment after the Space appears.
9. **A fixed-size window stays centred when the screen changes** (Calculator, System Settings), also as part of draft 2.
   - Helps: little and rarely.
   - Costs: a rule that recognises «centred by Fill», which a person can also do by hand.
   - Could go wrong: moving a window somebody put there.
10. **A Shortcuts action «Fill Window».** For a key, a mouse button or a voice command of the person's own.
    - Helps: those who don't reach for the title bar; `fully-cli fill` already serves the ones at home in a terminal.
    - Costs: App Intents need metadata that a plain swiftc build doesn't make, so the build grows.
    - Could go wrong: a second way in, to be kept in step with macOS.

## Left out

- **The old size back on a second double-click, or an undo.** Turned down twice: it is what the tile does. No new argument.
- **Halves, thirds, layouts, a shortcut for each.** Turned down («never»), and macOS has them.
- **Filling on a tab**, where the tabs take the whole bar. macOS doesn't, and a double-click there belongs to the app.
- **A list of apps to leave alone.** A setting; a window Fully should leave alone is better recognised by what it is.
- **Changing macOS's double-click setting for the person.** It would alter the system behind their back; Change… leads there.
