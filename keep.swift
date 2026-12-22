// A window that filled its screen keeps that size however it was filled: by Fully, by the green button's menu, by
// 🌐⌃F, by a drag to the top of the screen. macOS makes a tile of the last three and gives a tile its old size back as
// soon as it is dragged; when the drag ends, such a window gets the filled size again, at the place the drag took it
// to, as if a plain window had been dragged there all along.
// Only the frames decide (what filled the window can't be asked), and the decision is here, apart from the screen.

import Foundation

/// A screen in Accessibility's space (top left of the main screen at 0,0): all of it, and without menu bar and Dock.
struct ScreenFrame {
    var frame: CGRect
    var visible: CGRect
}

/// macOS leaves a few points around a tile when «Tiled windows have margins» is on, Fill's tile too.
let tileMargin: CGFloat = 12
/// A window let go this near the screen's edge is being tiled by macOS, and that is what the person asked for.
let tileEdge: CGFloat = 8
/// Title bars reach this far down at most (52 pt with a unified toolbar): a press lower can't start such a drag.
let titleReach: CGFloat = 60

func fills(_ w: CGRect, _ s: ScreenFrame) -> Bool {
    let v = s.visible
    return [w.minX - v.minX, w.minY - v.minY, v.maxX - w.maxX, v.maxY - w.maxY].allSatisfy { (-1...tileMargin).contains($0) }
}

/// Could a press here be on the title bar of a window that fills its screen? Cheap, asked at every press.
func mayGrabFilled(_ p: CGPoint, _ screens: [ScreenFrame]) -> Bool {
    screens.contains { $0.visible.contains(p) && p.y < $0.visible.minY + tileMargin + titleReach }
}

/// The frame a window should get after a drag from `press` to `release`, or nil when it is to be left as it is.
func keptFrame(before: CGRect, after: CGRect, press: CGPoint, release: CGPoint, screens: [ScreenFrame]) -> CGRect? {
    guard screens.contains(where: { fills(before, $0) }) else { return nil }
    let dx = release.x - press.x, dy = release.y - press.y
    guard hypot(dx, dy) >= 4 else { return nil }
    // Shrunk, and grown in neither direction.
    guard after.width <= before.width + 1, after.height <= before.height + 1,
          after.width < before.width - 1 || after.height < before.height - 1 else { return nil }
    // Made smaller by its edge or corner, it stands still on the other side: that size was chosen by hand.
    func near(_ a: CGFloat, _ b: CGFloat) -> Bool { abs(a - b) <= 1 }
    if near(after.minX, before.minX) || near(after.maxX, before.maxX),
       near(after.minY, before.minY) || near(after.maxY, before.maxY) { return nil }
    // Moved by the title bar, the window still hangs from the pointer at the same height.
    guard abs((release.y - after.minY) - (press.y - before.minY)) <= 4,
          release.x >= after.minX, release.x <= after.maxX else { return nil }
    guard let s = screens.first(where: { $0.frame.contains(release) }),
          release.x >= s.frame.minX + tileEdge, release.x < s.frame.maxX - tileEdge,
          release.y >= s.visible.minY + tileEdge, release.y < s.frame.maxY - tileEdge else { return nil }
    return before.offsetBy(dx: dx, dy: dy).integral
}
