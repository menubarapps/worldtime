# World Time

A free macOS menu bar app that shows up to three time zones right in your menu bar.

<p align="center">
  <img src="docs/screenshot.jpg" width="471" alt="World Time in the menu bar, with its dropdown open showing Bratislava, Berlin, New York and Singapore and the time travel slider">
</p>

## Download

**[Download the latest version](https://github.com/menubarapps/worldtime/releases/latest)**: download the `WorldTime` zip, unzip it and move World Time to your Applications folder. It's signed and notarized by Apple, needs macOS 14 or later, and updates itself.

## Features

- **Up to three clocks** in the menu bar, each its own item you can ⌘-drag into place.
- **Flag or time zone label** for each clock: a flag (🇺🇸 10:42), a short time zone name (PT, ET, CET, GMT, JST, UTC…), both, or the time alone. Short names follow daylight saving time (CET becomes CEST), and you can type your own label of up to five characters.
- **Hide a clock from the menu bar** and keep it in the dropdown list only.
- **All your zones at a glance:** click any clock for a list with each zone's date, its offset from your time, and "tomorrow" or "yesterday" when the day differs. Your local time is listed too.
- **Time travel:** drag the slider to see every zone up to 24 hours earlier or later, in 15-minute steps. Handy for picking a meeting time. **Pin** keeps the time you picked when the menu closes.
- **Copy all times:** one button next to the slider copies every zone on one line, with the day for each: `Fri 9 AM Los Angeles · Sat 2 AM Tokyo`.
- **Copy a time:** click a row to copy it, for example `4:00 PM CET (Bratislava), Thu, 19 Dec`.
- **Find any zone** by city, country, zone name or abbreviation.
- 12-hour, 24-hour or system time format, launch at login, and automatic updates.

World Time is free: no account, trial or license key. It doesn't collect anything; the only network request is the update check.

## Requirements

macOS 14 Sonoma or later, on Apple silicon or Intel.

## Building

World Time is a Swift Package Manager app. Its only dependency is [Sparkle](https://sparkle-project.org) for updates, which Swift Package Manager downloads for you.

To build the app and open it:

```bash
Scripts/bundle.sh --open
```

This builds a release version and packages it as `build/WorldTime.app`, signed ad hoc, so no Apple developer account is needed. Add `--universal` for a build that runs on both Apple silicon and Intel. Copy the app to `/Applications` to keep it.

To run the tests:

```bash
swift test
```

| Path | What |
|---|---|
| `Sources/WorldTimeKit` | Time zone names, flags (from the system's tz database), short labels, search, and clock formatting. Covered by the tests. |
| `Sources/WorldTime` | The app: menu bar items and dropdown menu, settings window, About tab, updates. |
| `Resources` | `Info.plist` and the app icon (`swift Scripts/make-icon.swift` redraws it). |
| `ReleaseNotes` | One file per version, shown in the update dialog. |

Release builds check for updates once a day and install official releases, which are signed with Sparkle's key in `Info.plist`. Debug builds never update.

© 2026 Csaba Kissi.
