<h1 align="center">Kurant</h1>

<p align="center">
  A little lighthouse in your Mac’s menu bar that chimes on the hour.
</p>

<p align="center">
  <a href="https://github.com/sajimon/kurant/releases/download/v1.4/Kurant-1.4-8-arm64.dmg"><strong>Download Kurant 1.4 for Apple silicon</strong></a>
  · <a href="#watch-and-listen">Watch with sound (24 s)</a>
  · <a href="https://github.com/sajimon/kurant/releases/tag/v1.4">Release notes and checksum</a>
</p>

<p align="center">
  <img src="assets/previews/kurant.png" width="640" alt="Kurant’s disk image. A pixel-art afternoon fades into a moonlit sea above the Kurant and Applications icons.">
</p>

## Remember the lighthouse?

From my Windows 95 days, I remembered a tiny lighthouse beside the clock and the sound of a bell every hour.

I found them again in **NC Scheduler**, a utility that came with Norton Commander 2.01 for Windows. The lighthouse was tucked away in a strip of 32 × 32 pixel images. The day and night chimes were still there, too.

I wanted that little reminder of time passing on my Mac. That’s how Kurant started. Every hour, the lighthouse comes to life for five seconds, then settles back into the menu bar.

## Watch and listen

**Unmute the player** to hear all four chimes. Retro day and night start at 0:00 and 0:06. The modern versions start at 0:12 and 0:18.

https://github.com/user-attachments/assets/8f9d45df-ed2b-40aa-9f7f-f0b3c13201a2

The left side shows the menu bar icon recorded on a Mac and the two menu settings. The close-up on the right follows the same frames. Audio comes from Kurant 1.4, with levels adjusted for comparison.

## Two ways to visit the coast

| Retro mode on · default | Retro mode off |
| :---: | :---: |
| <img src="assets/previews/retro-day.gif" width="96" alt="Pixel lighthouse with seagulls by day"> <img src="assets/previews/retro-night.gif" width="96" alt="Pixel lighthouse with stars at night"> | <img src="assets/previews/modern.png" width="196" alt="The modern lighthouse by day and by night"> |
| The original four-frame animation and the two chimes from NC Scheduler. | A smoother Retina animation and three strikes of the ship’s bell aboard the icebreaker *Kuna*. |

Day starts at **06:00** and night at **18:00**, local time. In the modern version, you’ll hear gulls and water lapping during the day. At night, the gulls fall silent and a softer bell rings over the waves.

## Try it now

1. Open the downloaded DMG, drag **Kurant** into **Applications**, then eject the disk image.
2. Open **Kurant** from Applications. Look for the lighthouse in the menu bar. There’s no Dock icon or window at startup.
3. Click the lighthouse and choose **Test chime**. You’ll get the current day or night signal without changing the hourly schedule.

**Sound** and **Retro mode** are both on the first time you open Kurant. You can change them independently, and Kurant remembers both settings. Turn off **Sound** for a silent animation in either style. With **Reduce Motion** enabled in macOS, a small gold dot appears for five seconds instead.

Kurant stays quiet while your Mac is locked, the main display is asleep, or another user is active. It skips missed chimes when you return.

**Requirements** · macOS 13 Ventura or later on a Mac with Apple silicon. The menu is available in English and Polish. The app and disk image are signed with Developer ID and notarized by Apple.

## Build from source

Kurant is a Swift 6 app built with AppKit and ImageIO. Start with the [menu bar app](src/main.swift), [clock and playback logic](src/Kurant.swift) or [modern lighthouse renderer](src/modern/Lighthouse.swift).

Install the Xcode Command Line Tools with Swift 6, then run these commands in Terminal using zsh or bash. Both the [retro](assets/retro) and [modern](assets/modern) media are included, so the build works offline after cloning.

```sh
git clone https://github.com/sajimon/kurant.git
cd kurant
app="$PWD/.build/Kurant.app/Contents"
mkdir -p "$app"/{MacOS,Resources}
cp assets/{retro,modern}/* assets/SOURCES.md LICENSE "$app/Resources/"
cp -R src/{en,pl}.lproj "$app/Resources/"
cp src/Info.plist "$app/"
swiftc -swift-version 6 -module-cache-path .build/modules -O src/*.swift -o "$app/MacOS/Kurant"
codesign --force --sign - .build/Kurant.app
```

Run `open .build/Kurant.app` to try it. This build uses an ad hoc signature and keeps its preferences separate from the official release. No developer account is required.

### Run the tests

After building, run the [test suite](tests/main.swift) from the repository root. It checks scheduling, wake and daylight saving time, sound settings, both languages, animation frames and all four recordings without opening the app or playing audio.

```sh
codesign --verify --strict .build/Kurant.app
swiftc -swift-version 6 -module-cache-path .build/modules src/Kurant.swift src/modern/Lighthouse.swift tests/main.swift -o .build/kurant-tests
.build/kurant-tests "$PWD/.build/Kurant.app"
```

## License and media credits

The [MIT License](LICENSE) covers Kurant’s original source code and tests. **All artwork, icons, animations, audio and video are excluded**, including the media in this README and the app. See [media credits](assets/SOURCES.md) for recording details.

The retro lighthouse graphics and the day and night chimes come from NC Scheduler in Norton Commander for Windows. Kurant grants no permission to reuse or redistribute these assets.

The modern chime uses [the bell of the icebreaker *Kuna*](https://commons.wikimedia.org/wiki/File:WWS_IcebreakerKunashipsbell.ogg), recorded by Monika Widzicka for Work With Sounds / Museum of Municipal Engineering ([CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)). The recording was edited into three strikes, equalized and mixed with coastal field recordings.

The [daytime shoreline](https://freesound.org/people/selcukartut/sounds/546565/) by selcukartut, [seagull](https://freesound.org/people/AlienXXX/sounds/798340/) by AlienXXX and [ocean waves](https://freesound.org/people/SamsterBirdies/sounds/578524/) by SamsterBirdies were released under [CC0](https://creativecommons.org/publicdomain/zero/1.0/).
