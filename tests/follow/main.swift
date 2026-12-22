// The decision of follow.swift, off the screen:  swiftc -o /tmp/follow follow.swift tests/follow/main.swift && /tmp/follow
import Foundation

var failed = 0
func check(_ ok: Bool, _ what: String) { print(ok ? "PASS" : "FAIL", what); if !ok { failed += 1 } }
func r(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect { CGRect(x: x, y: y, width: w, height: h) }

let mac = Display(id: 1, frame: r(0, 0, 1728, 1117), visible: r(0, 32, 1728, 1085))
let macDock = Display(id: 1, frame: r(0, 0, 1728, 1117), visible: r(0, 32, 1728, 1010))
let macSmall = Display(id: 1, frame: r(0, 0, 1512, 982), visible: r(0, 32, 1512, 950))
let big = Display(id: 2, frame: r(1728, -323, 2560, 1440), visible: r(1728, -298, 2560, 1415))
// The monitor as the main display: every coordinate has shifted.
let bigMain = Display(id: 2, frame: r(0, 0, 2560, 1440), visible: r(0, 25, 2560, 1415))
let macBeside = Display(id: 1, frame: r(-1728, 323, 1728, 1117), visible: r(-1728, 355, 1728, 1085))
func to(_ w: CGRect, _ old: [Display], _ new: [Display]) -> UInt32? { displayToFill(w, old: old, new: new)?.id }

check(to(r(0, 32, 1728, 1085), [mac], [macDock]) == 1, "the Dock shown: the filled window makes room")
check(to(r(0, 32, 1728, 1009), [macDock], [mac]) == 1, "the Dock hidden: the filled window, a point short of it, takes the space")
check(to(r(200, 132, 1728, 1010), [macDock], [mac]) == nil, "a filled window dragged aside stays there")
check(to(r(0, 32, 864, 1010), [macDock], [mac]) == nil, "half a screen stays half a screen")
check(to(r(100, 100, 900, 700), [mac], [macDock]) == nil, "an ordinary window is left alone")
check(to(r(0, 32, 1512, 950), [macSmall], [mac]) == 1, "a higher resolution")
check(to(r(0, 32, 1728, 1085), [mac], [macSmall]) == 1, "a lower one, the window left too large")
check(to(r(0, 32, 1512, 950), [mac], [macSmall]) == nil, "a lower one, macOS cut it to the screen: nothing to do")
check(to(r(0, 32, 2560, 1415), [mac, big], [mac]) == 1, "monitor gone, its filled window left larger than this screen")
check(to(r(0, 32, 1728, 1085), [mac, big], [mac]) == nil, "monitor gone, its window cut to this screen: right already")
check(to(r(120, 90, 1728, 1085), [mac, big], [mac]) == nil, "monitor gone, this screen's own window stays where it was dragged")
check(to(r(300, 90, 1200, 800), [mac, big], [mac]) == nil, "monitor gone, its ordinary window left alone")
check(to(r(1900, 0, 1728, 1085), [mac], [mac, big]) == 2, "monitor back, macOS put a filled window on it: fills it")
check(to(r(0, 32, 1728, 1085), [mac], [mac, big]) == nil, "monitor back, the window on this screen still fills it")
check(to(r(1900, 0, 900, 700), [mac], [mac, big]) == nil, "monitor back, an ordinary window on it")
check(to(r(-1728, 355, 1728, 1085), [mac], [macBeside, bigMain]) == nil, "the monitor became the main display: this screen's window fills it still")
check(to(r(5000, 5000, 100, 100), [mac], [macDock]) == nil, "a window on no display")
print(failed == 0 ? "Done" : "\(failed) failed"); exit(failed == 0 ? 0 : 1)
