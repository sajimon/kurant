import AppKit
import ImageIO

enum MenuTitle: String, CaseIterable {
    case sound = "menu.sound"
    case retro = "menu.retro"
    case test = "menu.test"
    case about = "menu.about"
    case quit = "menu.quit"

    func localized(in bundle: Bundle = .main) -> String {
        bundle.localizedString(forKey: rawValue, value: nil, table: nil)
    }
}

enum Mode: String, CaseIterable {
    case day = "DAY"
    case night = "NIGHT"
}

struct ClockState {
    private(set) var next: Date?
    private(set) var mode: Mode = .night
    private var lastSignal: Date?

    mutating func selectMode(at now: Date, calendar: Calendar = .current) {
        mode = (6..<18).contains(calendar.component(.hour, from: now)) ? .day : .night
    }

    mutating func update(at now: Date, calendar: Calendar = .current, scheduled: Bool = false) -> Bool {
        let hour = calendar.dateInterval(of: .hour, for: now)!
        let due = scheduled && next == hour.start && lastSignal != hour.start
            && now.timeIntervalSince(hour.start) < 1
        selectMode(at: now, calendar: calendar)
        next = hour.end
        if due { lastSignal = hour.start }
        return due
    }
}

struct SoundGate {
    let displayAwake: Bool
    let onConsole: Bool
    let locked: Bool

    static func current() -> SoundGate {
        let session = CGSessionCopyCurrentDictionary() as? [String: Any]
        let display = CGMainDisplayID()
        return SoundGate(
            displayAwake: CGDisplayIsActive(display) == 1 && CGDisplayIsAsleep(display) == 0,
            onConsole: session?[kCGSessionOnConsoleKey] as? Bool == true,
            // macOS usually omits this key when the session is unlocked.
            locked: session?["CGSSessionScreenIsLocked"] as? Bool ?? false
        )
    }

    func allowsSound(enabled: Bool) -> Bool {
        enabled && displayAwake && onConsole && !locked
    }
}

struct Playback {
    let start: TimeInterval
    let soundEnabled: Bool

    func frame(at time: TimeInterval, retro: Bool, reduced: Bool) -> (index: Int, deadline: TimeInterval)? {
        let elapsed = time - start
        guard elapsed >= 0, elapsed < 5 else { return nil }
        if reduced { return (0, start + 5) }
        let rate = retro ? 4 : 60
        let tick = Int(elapsed * Double(rate))
        return (retro ? tick : tick % rate, start + Double(tick + 1) / Double(rate))
    }
}

struct Preferences {
    let defaults: UserDefaults
    var retro: Bool {
        get { !defaults.bool(forKey: "modern") }
        nonmutating set { defaults.set(!newValue, forKey: "modern") }
    }
    var soundEnabled: Bool {
        get { !defaults.bool(forKey: "muted") }
        nonmutating set { defaults.set(!newValue, forKey: "muted") }
    }
}

struct Assets {
    let idle: CGImage
    let frames: [CGImage]
    let modern: [CGImage]
    private let originalSound: NSSound?
    private let modernSound: NSSound?

    func sound(retro: Bool) -> NSSound? {
        retro ? originalSound : modernSound
    }

    init(_ mode: Mode, bundle: Bundle) {
        func url(_ suffix: String) -> URL {
            bundle.resourceURL!.appendingPathComponent(mode.rawValue + suffix)
        }
        func source(_ suffix: String) -> CGImageSource {
            CGImageSourceCreateWithURL(url(suffix) as CFURL, nil)!
        }
        idle = CGImageSourceCreateImageAtIndex(source(".png"), 0, nil)!
        // The last second of the GIF is a pause for previews only.
        let gif = source("32.gif")
        frames = (0..<20).map { CGImageSourceCreateImageAtIndex(gif, $0, nil)! }
        let strip = CGImageSourceCreateImageAtIndex(source("-strip.png"), 0, nil)!
        modern = (0..<60).map { strip.cropping(to: CGRect(x: $0 * 32, y: 0, width: 32, height: 32))! }
        modernSound = NSSound(contentsOf: url("-modern.wav"), byReference: false)
        originalSound = NSSound(contentsOf: url(".WAV"), byReference: false)
    }
}
