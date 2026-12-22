// The decision of keep.swift, off the screen:  swiftc -o /tmp/keep keep.swift tests/keep/main.swift && /tmp/keep
import Foundation

var failed = 0
func check(_ ok: Bool, _ what: String) { print(ok ? "PASS" : "FAIL", what); if !ok { failed += 1 } }
func r(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect { CGRect(x: x, y: y, width: w, height: h) }
func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

let mac = ScreenFrame(frame: r(0, 0, 1728, 1117), visible: r(0, 32, 1728, 1085))
let side = ScreenFrame(frame: r(1728, -200, 2560, 1440), visible: r(1728, -168, 2560, 1408))
let both = [mac, side], full = mac.visible
func kept(_ before: CGRect, _ after: CGRect, _ a: CGPoint, _ b: CGPoint) -> CGRect? { keptFrame(before: before, after: after, press: a, release: b, screens: both) }

check(kept(full, r(500, 132, 657, 423), p(900, 45), p(800, 145)) == r(-100, 132, 1728, 1085), "a tile that shrank on the drag is filled size again, where the drag took it")
check(kept(r(8, 40, 1712, 1069), r(500, 140, 657, 423), p(900, 55), p(800, 155)) == r(-92, 140, 1712, 1069), "a tile with margins keeps its own size")
check(kept(full, r(-100, 132, 1728, 1085), p(900, 45), p(800, 145)) == nil, "a plain window that kept its size is left alone")
check(kept(full, r(0, 32, 657, 423), p(300, 45), p(301, 46)) == nil, "a click without a drag")
check(kept(full, r(0, 32, 1400, 900), p(1727, 1116), p(1399, 931)) == nil, "resized by the bottom right corner")
check(kept(full, r(328, 32, 1400, 1085), p(1, 500), p(329, 500)) == nil, "resized by the left edge")
check(kept(full, r(0, 132, 1728, 985), p(700, 33), p(700, 133)) == nil, "resized by the top edge")
check(kept(full, r(300, 232, 1428, 885), p(1, 33), p(301, 233)) == nil, "resized by the top left corner")
check(kept(r(100, 100, 900, 700), r(300, 200, 600, 500), p(500, 110), p(600, 210)) == nil, "a window that did not fill the screen")
check(kept(r(0, 32, 864, 1085), r(200, 132, 657, 423), p(300, 45), p(400, 145)) == nil, "a half-screen tile")
check(kept(full, r(0, 500, 657, 423), p(900, 45), p(3, 513)) == nil, "let go at the left edge: macOS tiles it")
check(kept(full, r(500, 32, 657, 423), p(900, 45), p(800, 36)) == nil, "let go at the top: macOS fills it")
check(kept(full, r(2000, 87, 657, 423), p(900, 45), p(2300, 100)) == r(1400, 87, 1728, 1085), "dragged to another screen: the same size there")
check(kept(full, r(500, 400, 657, 423), p(900, 45), p(800, 145)) == nil, "the window does not hang from the pointer")
check(mayGrabFilled(p(900, 45), both) && mayGrabFilled(p(3000, -150), both), "a press on a filled window's title bar, either screen")
check(!mayGrabFilled(p(900, 400), both) && !mayGrabFilled(p(900, 10), both), "a press in the content or in the menu bar")
print(failed == 0 ? "Done" : "\(failed) failed"); exit(failed == 0 ? 0 : 1)
