import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let preferences = Preferences(defaults: .standard)
    private let day = Assets(.day, bundle: .main)
    private let night = Assets(.night, bundle: .main)
    private var clock = ClockState()
    private var assets: Assets { clock.mode == .day ? day : night }
    private var alarm: Timer?
    private var animation: Timer?
    private var playback: Playback?
    private var activeSound: NSSound?
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let menu = NSMenu()
    private let soundItem = NSMenuItem(title: MenuTitle.sound.localized(), action: #selector(toggleSound), keyEquivalent: "")
    private let retroItem = NSMenuItem(title: MenuTitle.retro.localized(), action: #selector(toggleRetro), keyEquivalent: "")
    private var retro = true
    private var reduced = false
    private var idle: CGImage { retro ? assets.idle : assets.modern[0] }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let button = item.button!
        retro = preferences.retro
        reduced = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        button.setAccessibilityLabel("Kurant")
        button.toolTip = "Kurant"
        menu.delegate = self
        item.menu = menu
        soundItem.target = self
        menu.addItem(soundItem)
        retroItem.target = self
        menu.addItem(retroItem)
        menu.addItem(withTitle: MenuTitle.test.localized(), action: #selector(testChime), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: MenuTitle.about.localized(), action: #selector(showAbout), keyEquivalent: "").target = self
        menu.addItem(withTitle: MenuTitle.quit.localized(), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q").target = NSApp

        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(self, selector: #selector(motionChanged(_:)),
                              name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
        for name in [NSWorkspace.screensDidSleepNotification, NSWorkspace.sessionDidResignActiveNotification] {
            workspace.addObserver(self, selector: #selector(silence(_:)), name: name, object: nil)
        }
        DistributedNotificationCenter.default().addObserver(self, selector: #selector(silence(_:)),
            name: Notification.Name("com.apple.screenIsLocked"), object: nil, suspensionBehavior: .deliverImmediately)
        workspace.addObserver(self, selector: #selector(stop), name: NSWorkspace.willSleepNotification, object: nil)
        workspace.addObserver(self, selector: #selector(refresh), name: NSWorkspace.didWakeNotification, object: nil)
        for name in [NSNotification.Name.NSSystemTimeZoneDidChange, .NSSystemClockDidChange] {
            NotificationCenter.default.addObserver(self, selector: #selector(refresh), name: name, object: nil)
        }
        refresh()
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        soundItem.state = preferences.soundEnabled ? .on : .off
        retroItem.state = retro ? .on : .off
    }

    @objc private func toggleRetro() {
        retro.toggle()
        preferences.retro = retro
        redraw()
    }

    @objc private func motionChanged(_ notification: Notification) {
        reduced = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        redraw()
    }

    private func redraw() {
        animation?.invalidate()
        if playback != nil { advance() } else { display(idle) }
    }

    @objc private func toggleSound() {
        preferences.soundEnabled.toggle()
        if !preferences.soundEnabled { silence(nil) }
    }

    @objc private func showAbout() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(options: [
            .applicationIcon: icon(day.idle, size: 128),
            .version: ""
        ])
    }

    private func icon(_ image: CGImage, size: CGFloat, marker: Bool = false, smooth: Bool = false) -> NSImage {
        let icon = NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.interpolationQuality = smooth ? .high : .none
            context.draw(image, in: rect)
            if marker {
                let dot = CGRect(x: rect.maxX - 7, y: rect.minY + 0.5, width: 6.5, height: 6.5)
                context.setFillColor(CGColor(srgbRed: 1, green: 0.8, blue: 0, alpha: 1))
                context.fillEllipse(in: dot)
                context.setStrokeColor(CGColor(gray: 0.1, alpha: 1))
                context.setLineWidth(1)
                context.strokeEllipse(in: dot)
            }
            return true
        }
        icon.isTemplate = false
        return icon
    }

    private func display(_ image: CGImage) {
        item.button?.image = icon(image, size: 16, marker: reduced && playback != nil, smooth: !retro)
    }

    @objc private func stop() {
        alarm?.invalidate()
        stopPlayback()
    }

    private func stopPlayback() {
        animation?.invalidate()
        playback = nil
        silence(nil)
    }

    @objc private func silence(_ notification: Notification?) {
        activeSound?.stop()
        activeSound = nil
    }

    @objc private func refresh() {
        stop()
        schedule(scheduled: false)
    }

    @objc private func ring() {
        schedule(scheduled: true)
    }

    private func schedule(scheduled: Bool) {
        let due = clock.update(at: Date(), scheduled: scheduled)
        let timer = Timer(fireAt: clock.next!, interval: 0, target: self, selector: #selector(ring), userInfo: nil, repeats: false)
        alarm = timer
        RunLoop.main.add(timer, forMode: .common)
        guard due else {
            display(idle)
            return
        }
        playChime()
    }

    @objc private func testChime() {
        clock.selectMode(at: Date())
        playChime()
    }

    private func playChime() {
        stopPlayback()
        let audible = SoundGate.current().allowsSound(enabled: preferences.soundEnabled)
        let signal = Playback(start: ProcessInfo.processInfo.systemUptime, soundEnabled: audible)
        playback = signal
        advance()
        if signal.soundEnabled {
            activeSound = assets.sound(retro: retro)
            activeSound?.play()
        }
    }

    @objc private func advance() {
        guard let playback else { return }
        let now = ProcessInfo.processInfo.systemUptime
        guard let frame = playback.frame(at: now, retro: retro, reduced: reduced) else {
            self.playback = nil
            display(idle)
            return
        }
        display(reduced ? idle : (retro ? assets.frames[frame.index] : assets.modern[frame.index]))
        let delay = max(0.0001, frame.deadline - ProcessInfo.processInfo.systemUptime)
        let timer = Timer(timeInterval: delay, target: self, selector: #selector(advance), userInfo: nil, repeats: false)
        animation = timer
        RunLoop.main.add(timer, forMode: .common)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
