// The app's whole interface: one small window of a fixed size, the same as in the other background apps (HoldQ's
// window.swift): icon, name, version, Check for Updates…, the app's own row (what macOS itself does on a title-bar
// double-click), Open at Login, links, Quit. Opening the app shows it, closing it leaves the app working in the
// background, with nothing in the Dock or the menu bar.

import AppKit
import ServiceManagement

// Open at Login is a launchd agent (Contents/Library/LaunchAgents in the bundle) that passes --login:
// an app started as a login item can't otherwise tell that from being opened by hand, and only the
// second should show the window. The agent's copy only starts the app through `open` and exits,
// because launchd kills what it started when the agent is unregistered, and that would take the
// running app down with the switch.
func startInBackgroundIfAtLogin() {
    guard Array(CommandLine.arguments.dropFirst()) == ["--login"] else { return }   // exactly what the LaunchAgent passes: `fully-cli fill --login` must not start the app instead
    let me = ProcessInfo.processInfo.processIdentifier
    // At login macOS may still be too busy to open anything: asked again, since nobody would see that the app is missing.
    for i in 0..<5 {
        if i > 0 { sleep(2) }
        // Opened meanwhile by somebody else: another `open` would only bring up its window.
        if NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "").contains(where: { $0.processIdentifier != me }) { exit(0) }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        p.arguments = ["-g", Bundle.main.bundlePath, "--args", "--background"]
        if (try? p.run()) != nil { p.waitUntilExit(); if p.terminationStatus == 0 { exit(0) } }
    }
    exit(1)
}

// The interface is in English only: L() returns its English key.
// Wording of macOS's own terms (Open at Login, Quit, the double-click values) is copied from its .loctable files.
func L(_ s: String) -> String { NSLocalizedString(s, comment: "") }

func report(_ title: String, _ details: String) {
    NSApp.activate(ignoringOtherApps: true)
    let a = NSAlert()
    a.messageText = title
    let field = NSTextView(frame: NSRect(x: 0, y: 0, width: 420, height: 120))
    field.string = details; field.isEditable = false; field.isSelectable = true
    field.font = .monospacedSystemFont(ofSize: 11, weight: .regular)
    let scroll = NSScrollView(frame: field.frame); scroll.documentView = field; scroll.hasVerticalScroller = true
    a.accessoryView = scroll
    a.addButton(withTitle: "OK")
    a.addButton(withTitle: L("Copy"))
    if a.runModal() == .alertSecondButtonReturn {
        NSPasteboard.general.clearContents(); NSPasteboard.general.setString("\(title)\n\(details)", forType: .string)
    }
}

// The app's own icon, as Finder shows it now: on macOS 26+ the icon follows the theme (Assets.car), so it is fetched
// again whenever the window's appearance changes; NSApp.applicationIconImage keeps the one from launch.
final class AppIconView: NSImageView {
    override func viewDidMoveToWindow() { super.viewDidMoveToWindow(); refresh() }
    override func viewDidChangeEffectiveAppearance() { super.viewDidChangeEffectiveAppearance(); refresh() }
    // NSWorkspace gives the icon at 32 pt and an image view never enlarges it by itself (seen at a third of the frame).
    private func refresh() {
        let icon = NSWorkspace.shared.icon(forFile: Bundle.main.bundlePath)
        icon.size = bounds.size
        imageScaling = .scaleProportionallyUpOrDown
        image = icon
    }
}

@MainActor final class AppWindow: NSObject, NSWindowDelegate {
    let name: String
    let github: String
    let extra: DoubleClickRow   // the app's own row, between the version and Open at Login
    let panel: NSPanel
    let loginSwitch = NSSwitch()
    var onShow: (() -> Void)?
    // The token addLocalMonitorForEvents returns is the monitor itself: dropped, it lives on unowned and `leaks` reports
    // it (_NSLocalEventObserver, stress matrix 2026-11-27). Kept for the life of the window, which is the app's.
    private var keyMonitor: Any?

    init(name: String, github: String, extra: DoubleClickRow) {
        self.name = name
        self.github = github
        self.extra = extra
        panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 340, height: 260 + extra.frame.height),
                        styleMask: [.titled, .closable, .nonactivatingPanel], backing: .buffered, defer: false)
        super.init()
        build()
        _ = Updates.shared   // starts the daily check
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
            guard let self, e.window === self.panel else { return e }
            let f = e.modifierFlags.intersection([.command, .option, .control, .shift])
            if e.keyCode == 53 && f.isEmpty || isW(e) && f == .command { self.panel.performClose(nil); return nil }
            return e
        }
        // W by its letter, and by its key where the layout types no Latin letters (Cyrillic: «ц»).
        func isW(_ e: NSEvent) -> Bool {
            let c = e.charactersIgnoringModifiers ?? ""
            return c == "w" || e.keyCode == 13 && !(c.first?.isASCII ?? false)
        }
        // Open at Login stays off until a person turns it on: an app adds nothing to their login items by itself.
        // The switch is in this window, which the first launch shows.
        let d = UserDefaults.standard
        let first = !d.bool(forKey: "launched")
        if first { d.set(true, forKey: "launched") }
        if first || !CommandLine.arguments.contains("--background") { show() }
    }

    func build() {
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        panel.delegate = self
        panel.titlebarAppearsTransparent = true
        panel.standardWindowButton(.miniaturizeButton)?.isHidden = true
        panel.standardWindowButton(.zoomButton)?.isHidden = true
        let v = panel.contentView!
        let W: CGFloat = 340, M: CGFloat = 20
        let up = extra.frame.height
        // Rows go 34 pt apart, #HEX's own pitch between its two shortcut rows; the app's row sits one pitch above Open at
        // Login (label 59 -> 93), and everything above moves up by the row, so the version keeps its 19 pt to the top row.
        extra.frame.origin = NSPoint(x: 0, y: 84); v.addSubview(extra)

        func text(_ s: String, _ font: NSFont, _ color: NSColor, _ frame: NSRect, _ align: NSTextAlignment) {
            let l = NSTextField(labelWithString: s)
            l.font = font; l.textColor = color; l.alignment = align; l.frame = frame
            v.addSubview(l)
        }
        // Icon, name, version and Check for Updates… keep #HEX's spacing: the button 32 pt under the version.
        let icon = AppIconView(frame: NSRect(x: (W - 64) / 2, y: 170 + up, width: 64, height: 64))
        v.addSubview(icon)
        text(name, .boldSystemFont(ofSize: 15), .labelColor, NSRect(x: M, y: 144 + up, width: W - 2 * M, height: 20), .center)
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        text(version, .systemFont(ofSize: 11), .secondaryLabelColor, NSRect(x: M, y: 128 + up, width: W - 2 * M, height: 14), .center)
        let updates = NSButton(title: L("Check for Updates…"), target: Updates.shared, action: #selector(Updates.check))
        updates.bezelStyle = .rounded
        updates.controlSize = .small
        updates.font = .systemFont(ofSize: 11)
        updates.refusesFirstResponder = true
        updates.sizeToFit()
        updates.frame.origin = NSPoint(x: (W - updates.frame.width) / 2, y: 96 + up)
        v.addSubview(updates)

        text(L("Open at Login"), .systemFont(ofSize: 13), .labelColor, NSRect(x: M, y: 59, width: 236, height: 18), .left)
        loginSwitch.controlSize = .small
        loginSwitch.sizeToFit()
        loginSwitch.frame.origin = NSPoint(x: W - M - loginSwitch.frame.width + 5, y: 58)   // the switch draws 5 pt inside its frame
        loginSwitch.target = self; loginSwitch.action = #selector(loginChanged)
        loginSwitch.refusesFirstResponder = true
        loginSwitch.setAccessibilityLabel(L("Open at Login"))
        loginSwitch.isEnabled = false   // until macOS has said how it stands (refreshLogin)
        v.addSubview(loginSwitch)

        var x = M
        for (label, url) in [(L("Herman Harazha"), "https://geragaraza.com"), (L("GitHub"), github)] {
            let b = NSButton(title: label, target: self, action: #selector(openLink(_:)))
            b.isBordered = false
            b.attributedTitle = NSAttributedString(string: label, attributes: [.font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.linkColor])
            b.toolTip = url
            b.refusesFirstResponder = true
            b.sizeToFit()
            b.frame.origin = NSPoint(x: x, y: 20)
            v.addSubview(b)
            x += b.frame.width + 12
        }
        // A background app with no menu has no other way to be stopped.
        let quit = NSButton(title: L("Quit"), target: NSApp, action: #selector(NSApplication.terminate(_:)))
        quit.bezelStyle = .rounded
        quit.controlSize = .small
        quit.font = .systemFont(ofSize: 11)
        quit.refusesFirstResponder = true
        quit.sizeToFit()
        quit.frame.origin = NSPoint(x: W - M - quit.frame.width, y: 16)
        v.addSubview(quit)
    }

    func show() {
        refresh()
        onShow?()
        if !panel.isVisible { panel.center() }
        panel.orderFrontRegardless()
        panel.makeKey()
        NSApp.activate(ignoringOtherApps: true)
        Updates.shared.appOpened()
    }

    // The double-click value is read again each time: it is changed in System Settings while this app runs.
    func refresh() {
        refreshLogin()
        extra.refresh()
    }

    /// `status` asks a system service and waits: on the main thread it held the window up to 7.7 s (#HEX's card). Asked off
    /// it, the switch set after; an answer older than the person's click is dropped.
    private var loginAsked = 0
    func refreshLogin() {
        if loginChanging { return }
        loginAsked += 1
        let mine = loginAsked, plist = "\(Bundle.main.bundleIdentifier ?? "").login.plist"
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let on = SMAppService.agent(plistName: plist).status == .enabled
            DispatchQueue.main.async { if let self, mine == self.loginAsked, !self.loginChanging { self.loginSwitch.state = on ? .on : .off; self.loginSwitch.isEnabled = true } }
        }
    }

    func windowDidBecomeKey(_ n: Notification) { refresh() }

    @objc func openLink(_ b: NSButton) {
        if let s = b.toolTip, let u = URL(string: s) { NSWorkspace.shared.open(u) }
    }

    @objc func loginChanged() {
        // Off the main thread, as refreshLogin asks: each of these calls waits for smd, seconds on a busy Mac.
        loginChanging = true
        loginAsked += 1   // a question asked before the click may be answered after it is carried out
        loginSwitch.isEnabled = false
        let on = loginSwitch.state == .on, plist = "\(Bundle.main.bundleIdentifier ?? "").login.plist"
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let login = SMAppService.agent(plistName: plist)
            var failed: String?
            do {
                if on {
                    if login.status != .requiresApproval { try login.register() }
                } else {
                    try login.unregister()
                }
            } catch { failed = "\(error)" }
            let now = login.status, problem = failed
            DispatchQueue.main.async {
                guard let self else { return }
                self.loginChanging = false
                self.loginSwitch.state = now == .enabled ? .on : .off
                self.loginSwitch.isEnabled = true
                if let problem { report("\(self.name): \(L("Open at Login"))", problem) }
                // Switched off by the person in System Settings before: only there it goes on again.
                if now == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
            }
        }
    }
    private var loginChanging = false   // a click is being carried out: it says how the switch stands when it is done
}
