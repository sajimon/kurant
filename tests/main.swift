import AppKit

var calendar = Calendar(identifier: .gregorian)
calendar.timeZone = TimeZone(identifier: "Europe/Warsaw")!
let formatter = ISO8601DateFormatter()
@MainActor func date(_ value: String) -> Date { formatter.date(from: value)! }

var clock = ClockState()
for (hour, expected): (Int, Mode) in [(5, .night), (6, .day), (17, .day), (18, .night), (0, .night)] {
    let boundary = calendar.date(from: DateComponents(year: 2026, month: 12, day: 18, hour: hour))!
    precondition(!clock.update(at: boundary - 120, calendar: calendar))
    precondition(clock.next == boundary)
    clock.selectMode(at: boundary + 0.01, calendar: calendar)
    precondition(clock.mode == expected)
    precondition(clock.next == boundary)
    precondition(clock.update(at: boundary + 0.02, calendar: calendar, scheduled: true))
    precondition(clock.mode == expected)
    precondition(!clock.update(at: boundary + 0.03, calendar: calendar, scheduled: true))
}

let wake = date("2026-12-18T18:21:00+01:00")
precondition(!clock.update(at: wake - 1800, calendar: calendar))
precondition(clock.mode == .day)
precondition(!clock.update(at: wake, calendar: calendar, scheduled: true))
precondition(clock.mode == .night)
precondition(!clock.update(at: wake, calendar: calendar))
precondition(clock.update(at: wake + 39 * 60, calendar: calendar, scheduled: true))

for timestamp in ["2026-03-29T01:59:59+01:00", "2026-10-25T02:59:59+02:00"] {
    let before = date(timestamp)
    precondition(!clock.update(at: before, calendar: calendar))
    precondition(clock.next == before + 1)
    precondition(clock.update(at: before + 1, calendar: calendar, scheduled: true))
    precondition(clock.next == before + 3601)
}
print("OK hourly schedule, wake and daylight saving time")

for (awake, locked, audible) in [(false, true, false), (true, true, false),
                                 (false, false, false), (true, false, true)] {
    let gate = SoundGate(displayAwake: awake, onConsole: true, locked: locked)
    precondition(gate.allowsSound(enabled: true) == audible)
    precondition(!gate.allowsSound(enabled: false))
}
precondition(!SoundGate(displayAwake: true, onConsole: false, locked: false).allowsSound(enabled: true))
print("OK session lock, display sleep and mute")

let suite = UUID().uuidString
let defaults = UserDefaults(suiteName: suite)!
defer { defaults.removePersistentDomain(forName: suite) }
let preferences = Preferences(defaults: defaults)
precondition(preferences.soundEnabled)
precondition(preferences.retro)
for enabled in [false, true] {
    preferences.soundEnabled = enabled
    preferences.retro = !enabled
    let restored = Preferences(defaults: UserDefaults(suiteName: suite)!)
    precondition(restored.retro == !enabled)
    let signal = Playback(start: 10, soundEnabled: restored.soundEnabled)
    precondition(signal.soundEnabled == enabled)
    for tick in 0..<20 {
        let start = 10 + Double(tick) / 4
        precondition(signal.frame(at: start, retro: true, reduced: false)?.index == tick)
        precondition(signal.frame(at: start + 0.249, retro: true, reduced: false)?.index == tick)
    }
    for tick in 0..<300 {
        let time = 10 + (Double(tick) + 0.5) / 60
        let frame = signal.frame(at: time, retro: false, reduced: false)!
        precondition(frame.index == tick % 60 && frame.deadline > time)
    }
    for retro in [false, true] {
        precondition(signal.frame(at: 12.3, retro: retro, reduced: true)?.deadline == 15)
        precondition(signal.frame(at: 15, retro: retro, reduced: false) == nil)
        precondition(signal.frame(at: 15, retro: retro, reduced: true) == nil)
    }
}
print("OK saved preferences and animation timing")

let bundle = Bundle(path: CommandLine.arguments[1])!
for language in ["pl", "en"] {
    let url = bundle.url(forResource: language, withExtension: "lproj")!
    let localization = Bundle(url: url)!
    let titles = MenuTitle.allCases.map { $0.localized(in: localization) }
    for (item, title) in zip(MenuTitle.allCases, titles) {
        precondition(!title.isEmpty && title != item.rawValue, "Missing \(language) translation for \(item.rawValue)")
    }
    print("OK", language, titles.joined(separator: " · "))
}
precondition(bundle.object(forInfoDictionaryKey: "LSUIElement") as? Bool == true)
precondition(FileManager.default.isExecutableFile(atPath: bundle.executablePath!))
func pixels(_ image: CGImage) -> Data {
    precondition(image.width == 32 && image.height == 32)
    let context = CGContext(data: nil, width: 32, height: 32, bitsPerComponent: 8, bytesPerRow: 128,
                            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.draw(image, in: CGRect(x: 0, y: 0, width: 32, height: 32))
    return Data(bytes: context.data!, count: 4096)
}
for mode in Mode.allCases {
    let assets = Assets(mode, bundle: bundle)
    let modern = assets.modern.map(pixels)
    precondition(Set(modern).count == 60)
    let reference = Lighthouse.render(night: mode == .night, pixels: 32)
    precondition(modern[0] == pixels(reference))
    print("OK", mode.rawValue, "60 distinct Retina frames and a matching idle icon")
    let frames = assets.frames.map(pixels)
    precondition(Set(frames.prefix(4)).count == 4)
    precondition(frames == Array(repeating: Array(frames.prefix(4)), count: 5).flatMap { $0 })
    precondition(pixels(assets.idle) != frames[0])
    let duration = assets.sound(retro: true)!.duration
    let modernDuration = assets.sound(retro: false)!.duration
    precondition(abs(modernDuration - 5) < 0.00001)
    precondition(abs(duration - modernDuration) > 0.0005)
    print("OK", mode.rawValue, "retro and modern WAV durations", duration, modernDuration)
    precondition((4.8...5.1).contains(duration))
    print("OK", mode.rawValue, "idle PNG, 5 × 4 retro frames and WAV")
}
