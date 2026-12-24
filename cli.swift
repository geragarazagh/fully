// Command line interface for Fully: inspect Accessibility / macOS double-click state, or fill a window to visibleFrame without tiling.
// Run as fully-cli (symlink to Fully.app/Contents/MacOS/Fully) or as Fully with subcommands:
//
//   fully-cli status [--json]      prints version, running state, this terminal's Accessibility grant and macOS double-click setting
//   fully-cli fill [APP_NAME]      fills the frontmost (or named) app's focused window to the screen's visible frame
//   fully-cli why                  says what a title-bar double-click where the pointer is would do, and for what reason
//   fully-cli --version | --help

import AppKit

/// The app writes its pid here when its click tap has started; `status` compares it with the copy that runs. (Here, not in
/// main.swift: a global there has its value only once the lines above it have run, and the command line runs before.)
let watchingKey = "watching"   // nosemgrep (the name of a settings key, not a secret)
import ApplicationServices

private let fullyCliName = "fully-cli"

private let fuAppBundle: Bundle = {
    // executableURL, not argv[0]: run by name from PATH (the Homebrew symlink) argv[0] is the bare name, and the bundle
    // three levels above it is the current folder's, not the app's (measured 2026-11-23: version 0, settings unread).
    let real = (Bundle.main.executableURL ?? URL(fileURLWithPath: CommandLine.arguments[0])).resolvingSymlinksInPath()
    let appURL = real.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    return Bundle(url: appURL) ?? .main
}()

private func fullyAnswersForItself() -> Bool {
    typealias Lookup = @convention(c) (pid_t) -> pid_t
    let me = getpid()
    if let f = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "responsibility_get_pid_responsible_for_pid") {
        let r = unsafeBitCast(f, to: Lookup.self)(me)
        if r > 0 { return r == me }
    }
    return getppid() == 1
}

private func fuFail(_ s: String) -> Never {
    FileHandle.standardError.write(Data((s + "\n").utf8))
    exit(1)
}

/// What Fully lacks, said the same by every command.
private let needsAccess = "Fully needs Accessibility: System Settings > Privacy & Security > Accessibility, on macOS 27 «Device Control and Data Access»"
private let needsNone = "Fully needs it off: System Settings > Desktop & Dock, title bar double-click, No Action; on macOS 13-15 Do Nothing"

/// A fill, or a look into an Electron page, has another app's accessibility switches changed for a moment: ^C then would
/// leave them so. The command ends by itself within seconds.
private func holdSignals() { for s in [SIGINT, SIGTERM, SIGHUP] { signal(s, SIG_IGN) } }

private func fuJSON(_ obj: Any) -> Never {
    guard let data = try? JSONSerialization.data(withJSONObject: obj, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]),
          let text = String(data: data, encoding: .utf8) else { fuFail("Could not encode JSON.") }
    print(text)
    exit(0)
}

private func fuRunning() -> Bool {
    guard let id = fuAppBundle.bundleIdentifier else { return false }
    return NSRunningApplication.runningApplications(withBundleIdentifier: id).contains { $0.processIdentifier != getpid() }
}

private func fmtRect(_ r: CGRect?) -> String {
    guard let r else { return "none" }
    return "\(Int(r.origin.x)),\(Int(r.origin.y)) \(Int(r.width))x\(Int(r.height))"
}

@MainActor func runFullyCLI(_ rawArgs: [String]) -> Bool {
    let exe = fuAppBundle.object(forInfoDictionaryKey: "CFBundleExecutable") as? String ?? "Fully"
    let named = URL(fileURLWithPath: rawArgs[0]).lastPathComponent != exe
    let rest = Array(rawArgs.dropFirst())
    let usage = """
    Usage: \(fullyCliName) status [--json]      prints version, running state, this terminal's Accessibility and macOS double-click setting
           \(fullyCliName) fill [APP_NAME]      fills the frontmost or named app's focused window to visibleFrame
           \(fullyCliName) why                  says what a double-click where the pointer is would do, and why
           \(fullyCliName) --version | --help
    """
    let guiFlags: Set<String> = ["--login", "--background", "--relaunched", "--has-access", "--probe", "--fill", "--scan"]
    // Typed in a terminal the bare binary, or a word it does not know (`Fully stauts`), started a second Fully beside the
    // running one, credited to the terminal.
    guard let cmd = rest.first else {
        if named || !fullyAnswersForItself() { print(usage); exit(0) }
        return false
    }
    switch cmd {
    case "--help", "-h":
        print(usage); exit(0)
    case "--version", "-V":
        let v = fuAppBundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        let n = fuAppBundle.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "Fully"
        print("\(n) \(v)"); exit(0)
    case "status", "fill", "why":
        break
    default:
        if named || !guiFlags.contains(cmd) && (cmd.hasPrefix("--") || !fullyAnswersForItself()) { fuFail(usage) }
        return false
    }
    if fullyAnswersForItself() {
        fuFail("\(fullyCliName) runs from a terminal or script, not launched as an app or launchd job.")
    }

    let tail = Array(rest.dropFirst())
    switch cmd {
    case "status":
        let json = tail == ["--json"]
        guard tail.isEmpty || json else { fuFail(usage) }
        let version = fuAppBundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        let running = fuRunning()
        // The grant of the terminal running this command (the one `fill` uses), not Fully's: macOS credits a child of a
        // terminal to the terminal (its responsible process), and the running app has no control channel to ask. Said so in
        // the name and the text, so an agent never reads "yes" as "the double-click works" (2026-11-24: the key was called accessibility).
        let access = AXIsProcessTrusted()
        // Fully's own: the copy that runs now wrote its pid when its click tap started, which takes the grant.
        CFPreferencesAppSynchronize((fuAppBundle.bundleIdentifier ?? "com.geragaraza.fully") as CFString)
        let tap = CFPreferencesCopyAppValue(watchingKey as CFString, (fuAppBundle.bundleIdentifier ?? "com.geragaraza.fully") as CFString) as? Int
        let watching = tap != nil && NSRunningApplication.runningApplications(withBundleIdentifier: (fuAppBundle.bundleIdentifier ?? "com.geragaraza.fully")).contains { Int($0.processIdentifier) == tap }
        CFPreferencesAppSynchronize(kCFPreferencesAnyApplication)
        let raw = CFPreferencesCopyAppValue("AppleActionOnDoubleClick" as CFString, kCFPreferencesAnyApplication) as? String ?? "Maximize"
        let ok = raw == "None"
        if json {
            fuJSON([
                "version": version,
                "running": running,
                "watching": watching,
                "terminalAccessibility": access,
                "macOSDoubleClick": raw,
                "macOSDoubleClickReady": ok,
            ])
        }
        print("version: \(version)")
        print("running: \(running ? "yes" : "no")")
        print("watching: \(watching ? "yes" : "no")\(running && !watching ? " (\(needsAccess))" : "")")
        print("terminalAccessibility: \(access ? "yes" : "no") (this terminal's grant, for fill and why; Fully's own shows in watching)")
        print("macOSDoubleClick: \(raw)\(ok ? " (ok)" : " (\(needsNone))")")
        exit(0)

    case "fill":
        guard tail.count <= 1 else { fuFail(usage) }
        guard AXIsProcessTrusted() else {
            fuFail("No Accessibility permission for the terminal running \(fullyCliName).")
        }
        let targetApp: NSRunningApplication?
        if let name = tail.first {
            targetApp = NSWorkspace.shared.runningApplications.first {
                ($0.localizedName?.localizedCaseInsensitiveCompare(name) == .orderedSame) ||
                ($0.bundleIdentifier?.localizedCaseInsensitiveCompare(name) == .orderedSame)
            }
            if targetApp == nil { fuFail("No running app matching «\(name)».") }
        } else {
            targetApp = NSWorkspace.shared.frontmostApplication
        }
        guard let app = targetApp else { fuFail("No target app found.") }
        let axApp = AXUIElementCreateApplication(app.processIdentifier)
        let win = element(axApp, kAXFocusedWindowAttribute) ?? element(axApp, kAXMainWindowAttribute)
        guard let win, let frame = axFrame(win) else {
            fuFail("No accessible window for \(app.localizedName ?? "app").")
        }
        if (attr(win, "AXFullScreen") as? Bool) == true { fuFail("\(app.localizedName ?? "The window") is in full screen.") }
        if (attr(win, kAXMinimizedAttribute) as? Bool) == true { fuFail("The window is minimized.") }
        if ((attr(win, kAXChildrenAttribute) as? [AXUIElement]) ?? []).contains(where: { role($0) == "AXSheet" }) { fuFail("A sheet is open in the window.") }
        AXUIElementSetMessagingTimeout(AXUIElementCreateSystemWide(), 0.5)
        guard let movable = settable(win, kAXPositionAttribute) else { fuFail("\(app.localizedName ?? "The app") does not answer.") }
        guard movable else { fuFail("The window can’t be moved.") }
        let center = CGPoint(x: frame.midX, y: frame.midY)
        holdSignals()
        let r = fill(win, at: center)
        guard let goal = r.goal, let after = r.after else { fuFail("\(app.localizedName ?? "The app") does not answer.") }
        // Left as it was, and not because it stood where a fill puts it.
        if after == r.before, after != goal, hypot(after.minX - centred(after.size, in: goal).minX, after.minY - centred(after.size, in: goal).minY) > 1.5, abs(after.height - goal.height) > 1 || abs(after.width - goal.width) > 1 {
            fuFail("\(app.localizedName ?? "The app") did not take the new size.")
        }
        print("\(app.localizedName ?? "Window"): \(fmtRect(r.before)) -> \(fmtRect(r.after))")
        exit(0)

    // The app's own check of a double-click, without the click: for a window that doesn't fill, or one that fills where it
    // should not. What it prints holds roles and sizes, never a title or a text, so it can go into a report as it is.
    case "why":
        guard tail.isEmpty else { fuFail(usage) }
        guard AXIsProcessTrusted() else {
            fuFail("No Accessibility permission for the terminal running \(fullyCliName).")
        }
        FileHandle.standardError.write(Data("Put the pointer where you double-click. Looking in 3 seconds…\n".utf8))
        sleep(3)
        guard let p = CGEvent(source: nil)?.location else { fuFail("Could not read the pointer's place.") }
        var v = judge(p)
        if v.needsWebTree { holdSignals(); v = judgeWithPage(p, v) }
        var pid: pid_t = 0
        if let w = v.window { AXUIElementGetPid(w, &pid) }
        let app = NSRunningApplication(processIdentifier: pid)
        print("app: \(app?.localizedName ?? "none")\(app?.bundleIdentifier.map { " (\($0))" } ?? "")")
        print("point: \(Int(p.x)),\(Int(p.y)), window \(fmtRect(v.window.flatMap(axFrame)))")
        print("double-click: \(v.fill ? "fills" : "does nothing")")
        print("reason: \(v.why)")
        // The verdict is this command's own: whether a double-click is watched at all is another matter.
        let id = (fuAppBundle.bundleIdentifier ?? "com.geragaraza.fully") as CFString
        CFPreferencesAppSynchronize(id); CFPreferencesAppSynchronize(kCFPreferencesAnyApplication)
        let tap = CFPreferencesCopyAppValue(watchingKey as CFString, id) as? Int
        if !fuRunning() { print("running: no (Fully is not open)") }
        else if !NSRunningApplication.runningApplications(withBundleIdentifier: id as String).contains(where: { Int($0.processIdentifier) == tap }) { print("watching: no (\(needsAccess))") }
        let raw = CFPreferencesCopyAppValue("AppleActionOnDoubleClick" as CFString, kCFPreferencesAnyApplication) as? String ?? "Maximize"
        if raw != "None" { print("macOSDoubleClick: \(raw) (\(needsNone))") }
        print("under the pointer: \(v.chain.joined(separator: " < "))")
        exit(0)

    default:
        fuFail(usage)
    }
}
