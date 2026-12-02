import Cocoa
import ServiceManagement

// MARK: - Settings

enum Pref {
    static let keepDisplayAwake = "keepDisplayAwake"
    static let showBadge = "showBadge"
    static let showMenuBar = "showMenuBar"
    static let onAtLaunch = "onAtLaunch"
}
let defaults = UserDefaults.standard

// MARK: - App

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var caffeinate: Process?
    private var startDate: Date?
    private var endDate: Date?          // nil = indefinitely
    private var ticker: Timer?
    private var statusItem: NSStatusItem?
    private var isOn: Bool { caffeinate?.isRunning ?? false }

    func applicationDidFinishLaunching(_ n: Notification) {
        defaults.register(defaults: [Pref.keepDisplayAwake: true, Pref.showBadge: true,
                                     Pref.showMenuBar: true, Pref.onAtLaunch: true])
        buildMainMenu()
        updateStatusItemVisibility()
        if defaults.bool(forKey: Pref.onAtLaunch) { start(duration: nil) } else { refresh() }
    }

    // Clicking the Dock / Launchpad / Finder icon while running toggles it
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        toggle()
        return false
    }

    func applicationWillTerminate(_ n: Notification) { stop() }

    func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
        let m = NSMenu()
        populate(m, includeQuit: false)
        return m
    }

    // MARK: Caffeinate control

    @objc func toggle() { isOn ? stop() : start(duration: nil) }

    @objc func startTimed(_ sender: NSMenuItem) {
        start(duration: TimeInterval(sender.tag))
    }

    @objc func startIndefinitely() { start(duration: nil) }
    @objc func turnOff() { stop() }

    private func start(duration: TimeInterval?) {
        killProcess()
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/caffeinate")
        // -i: prevent idle sleep, -d: keep display awake (optional)
        // -w: exit automatically if this app dies (no orphaned caffeinate)
        var args = [defaults.bool(forKey: Pref.keepDisplayAwake) ? "-di" : "-i",
                    "-w", String(ProcessInfo.processInfo.processIdentifier)]
        if let d = duration { args += ["-t", String(Int(d))] }   // safety net: caffeinate ends itself too
        p.arguments = args
        p.terminationHandler = { [weak self] proc in
            DispatchQueue.main.async {
                guard let self, self.caffeinate === proc else { return }
                self.caffeinate = nil
                self.endDate = nil
                self.refresh()
            }
        }
        do { try p.run(); caffeinate = p } catch { NSSound.beep(); return }
        startDate = Date()
        endDate = duration.map { Date().addingTimeInterval($0) }
        refresh()
    }

    private func stop() {
        killProcess()
        endDate = nil
        refresh()
    }

    private func killProcess() {
        guard let p = caffeinate else { return }
        caffeinate = nil          // so the termination handler ignores it
        if p.isRunning { p.terminate(); p.waitUntilExit() }
    }

    /// Restart with new flags (e.g. display setting changed) keeping the same end time.
    private func restartKeepingTimer() {
        guard isOn else { return }
        let remaining = endDate.map { max(1, $0.timeIntervalSinceNow) }
        let s = startDate, e = endDate
        start(duration: remaining)
        startDate = s; endDate = e
        refresh()
    }

    // MARK: Visual state

    /// 1 = fully hot, fades to 0 as the timer runs out.
    private var heat: CGFloat {
        guard isOn else { return 0 }
        guard let end = endDate, let start = startDate else { return 1 }
        let total = end.timeIntervalSince(start)
        return total > 0 ? CGFloat(max(0, end.timeIntervalSinceNow) / total) : 0
    }

    private var remainingText: String? {
        guard isOn, let end = endDate else { return nil }
        let mins = Int(ceil(max(0, end.timeIntervalSinceNow) / 60))
        return mins >= 60 ? String(format: "%d:%02d", mins / 60, mins % 60) : "\(mins)m"
    }

    private func refresh() {
        let h = heat
        NSApp.applicationIconImage = cupImage(heat: h, on: isOn)
        NSApp.dockTile.badgeLabel = (isOn && defaults.bool(forKey: Pref.showBadge)) ? (remainingText ?? "ON") : nil
        if let button = statusItem?.button {
            button.image = menuBarImage(heat: h)
            button.title = remainingText.map { " " + $0 } ?? ""
            button.imagePosition = .imageLeading
            button.toolTip = statusLine
        }
        // Tick while a timer is running, to fade the lid and update the countdown
        ticker?.invalidate()
        ticker = nil
        if isOn && endDate != nil {
            ticker = Timer.scheduledTimer(withTimeInterval: 15, repeats: false) { [weak self] _ in
                guard let self else { return }
                if let end = self.endDate, end.timeIntervalSinceNow <= 0 { self.stop() } else { self.refresh() }
            }
        }
    }

    private var statusLine: String {
        if !isOn { return "OFF — Mac can sleep normally" }
        let what = defaults.bool(forKey: Pref.keepDisplayAwake) ? "Mac + display awake" : "Mac awake, display may sleep"
        if let r = remainingText { return "ON — \(what), \(r) left" }
        return "ON — \(what)"
    }

    // MARK: Menus

    private func populate(_ m: NSMenu, includeQuit: Bool) {
        m.removeAllItems()
        let status = NSMenuItem(title: statusLine, action: nil, keyEquivalent: "")
        status.isEnabled = false
        m.addItem(status)
        m.addItem(.separator())

        if isOn {
            m.addItem(item("Turn Off", #selector(turnOff)))
        } else {
            m.addItem(item("Turn On", #selector(startIndefinitely)))
        }

        let timedItem = NSMenuItem(title: "Stay Awake For", action: nil, keyEquivalent: "")
        let sub = NSMenu()
        for (title, secs) in [("15 minutes", 900), ("30 minutes", 1800), ("1 hour", 3600),
                              ("2 hours", 7200), ("4 hours", 14400), ("8 hours", 28800)] {
            let i = item(title, #selector(startTimed(_:)))
            i.tag = secs
            sub.addItem(i)
        }
        // "Until 6 PM" (only offered before 6 PM)
        let cal = Calendar.current
        if let six = cal.date(bySettingHour: 18, minute: 0, second: 0, of: Date()), six > Date() {
            let i = item("Until 6 PM", #selector(startTimed(_:)))
            i.tag = Int(six.timeIntervalSinceNow)
            sub.addItem(i)
        }
        sub.addItem(.separator())
        sub.addItem(item("Indefinitely", #selector(startIndefinitely)))
        timedItem.submenu = sub
        m.addItem(timedItem)

        m.addItem(.separator())
        m.addItem(check("Keep Display Awake", #selector(toggleDisplay), defaults.bool(forKey: Pref.keepDisplayAwake)))
        m.addItem(check("Show ON Badge in Dock", #selector(toggleBadge), defaults.bool(forKey: Pref.showBadge)))
        m.addItem(check("Show in Menu Bar", #selector(toggleMenuBar), defaults.bool(forKey: Pref.showMenuBar)))
        m.addItem(check("Turn On When App Opens", #selector(toggleOnAtLaunch), defaults.bool(forKey: Pref.onAtLaunch)))
        m.addItem(check("Open at Login", #selector(toggleLogin), SMAppService.mainApp.status == .enabled))

        if includeQuit {
            m.addItem(.separator())
            m.addItem(NSMenuItem(title: "Quit CoffeeCup", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        }
    }

    private func item(_ title: String, _ action: Selector) -> NSMenuItem {
        let i = NSMenuItem(title: title, action: action, keyEquivalent: "")
        i.target = self
        return i
    }

    private func check(_ title: String, _ action: Selector, _ on: Bool) -> NSMenuItem {
        let i = item(title, action)
        i.state = on ? .on : .off
        return i
    }

    @objc func toggleDisplay() {
        defaults.set(!defaults.bool(forKey: Pref.keepDisplayAwake), forKey: Pref.keepDisplayAwake)
        restartKeepingTimer()
    }
    @objc func toggleBadge() {
        defaults.set(!defaults.bool(forKey: Pref.showBadge), forKey: Pref.showBadge)
        refresh()
    }
    @objc func toggleMenuBar() {
        defaults.set(!defaults.bool(forKey: Pref.showMenuBar), forKey: Pref.showMenuBar)
        updateStatusItemVisibility()
    }
    @objc func toggleOnAtLaunch() {
        defaults.set(!defaults.bool(forKey: Pref.onAtLaunch), forKey: Pref.onAtLaunch)
    }
    @objc func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            let a = NSAlert()
            a.messageText = "Couldn't change Open at Login"
            a.informativeText = "\(error.localizedDescription)\n\nYou can add CoffeeCup manually in System Settings → General → Login Items."
            a.runModal()
        }
    }

    // Menu bar item: left-click toggles, right-click (or ⌃-click) opens the menu
    private func updateStatusItemVisibility() {
        if defaults.bool(forKey: Pref.showMenuBar) {
            if statusItem == nil {
                let s = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
                s.button?.target = self
                s.button?.action = #selector(statusItemClicked)
                s.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
                statusItem = s
            }
        } else if let s = statusItem {
            NSStatusBar.system.removeStatusItem(s)
            statusItem = nil
        }
        refresh()
    }

    @objc func statusItemClicked() {
        guard let s = statusItem, let e = NSApp.currentEvent else { return }
        if e.type == .rightMouseUp || e.modifierFlags.contains(.control) {
            let m = NSMenu()
            populate(m, includeQuit: true)
            s.menu = m
            s.button?.performClick(nil)
            s.menu = nil
        } else {
            toggle()
        }
    }

    private func buildMainMenu() {
        let main = NSMenu()
        let appItem = NSMenuItem()
        main.addItem(appItem)
        let appMenu = NSMenu(title: "CoffeeCup")
        appMenu.delegate = self   // rebuilt each time it opens
        appItem.submenu = appMenu
        NSApp.mainMenu = main
        populate(appMenu, includeQuit: true)
    }

    func menuNeedsUpdate(_ menu: NSMenu) { populate(menu, includeQuit: true) }
}

// MARK: - Entry point

let args = CommandLine.arguments
if args.count == 3 && args[1] == "--render-iconset" {
    let dir = args[2]
    try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
    for s in [16, 32, 128, 256, 512] {
        renderPNG(pixels: s, to: "\(dir)/icon_\(s)x\(s).png")
        renderPNG(pixels: s * 2, to: "\(dir)/icon_\(s)x\(s)@2x.png")
    }
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
