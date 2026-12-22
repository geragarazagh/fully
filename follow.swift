// A filled window stays filled when the screen itself changes: a monitor plugged in or out, another resolution, the
// Dock moved, hidden or shown. The window keeps no mark that it was filled; it is known by its frame, which was exactly
// the visible frame of its screen before the change. Everything else on the screen is left where macOS put it.

import Foundation

/// A display in Accessibility's space (top left of the main one at 0,0): all of it, and without menu bar and Dock.
struct Display: Equatable {
    var id: UInt32
    var frame: CGRect
    var visible: CGRect
}

/// The display whose visible frame `w` should fill now, or nil when the window is to be left alone.
/// `old` is the displays before the change, `new` after it; `w` is the window's frame after it.
func displayToFill(_ w: CGRect, old: [Display], new: [Display]) -> Display? {
    func near(_ a: CGFloat, _ b: CGFloat) -> Bool { abs(a - b) <= 1 }   // 1: Fully stops a point above a shown Dock
    func area(_ d: Display) -> CGFloat { let i = d.frame.intersection(w); return i.isNull ? 0 : i.width * i.height }
    guard let now = new.max(by: { area($0) < area($1) }), area(now) > 0 else { return nil }
    let v = now.visible
    if near(w.minX, v.minX) && near(w.minY, v.minY) && near(w.width, v.width) && near(w.height, v.height) { return nil }
    // macOS cuts a window that no longer fits to the screen's size, or leaves it larger.
    func had(_ size: CGSize) -> Bool {
        near(w.width, size.width) && near(w.height, size.height)
            || near(w.width, min(size.width, v.width)) && near(w.height, min(size.height, v.height))
    }
    if let before = old.first(where: { $0.id == now.id }) {
        // The same display with another visible frame: the window still stands in its corner, measured from the
        // display's own corner (all coordinates shift when another display becomes the main one).
        if before.visible.size != v.size || before.visible.minX - before.frame.minX != v.minX - now.frame.minX
            || before.visible.minY - before.frame.minY != v.minY - now.frame.minY {
            let x = w.minX - now.frame.minX, y = w.minY - now.frame.minY
            func at(_ d: Display) -> Bool { near(x, d.visible.minX - d.frame.minX) && near(y, d.visible.minY - d.frame.minY) }
            if had(before.visible.size), at(before) || at(now) { return now }
        }
        // Moved here from a display that is gone; macOS chooses the place, so the size alone tells. A window of this
        // display's own filled size stands where the person dragged it.
        if near(w.width, v.width) && near(w.height, v.height) { return nil }
        return old.contains { o in !new.contains { $0.id == o.id } && had(o.visible.size) } ? now : nil
    }
    // A display that has just come: macOS has put a window back on it, with the size it had elsewhere.
    return old.contains { had($0.visible.size) } ? now : nil
}
