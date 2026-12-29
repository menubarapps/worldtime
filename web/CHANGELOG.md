# World Time changelog

Source for [changelog.html](changelog.html). After editing, run `node build-changelog.mjs`.

Format: newest release first. Each release is a `## version — YYYY-MM-DD` heading, followed by `key: value`
lines (`label`, `tone`, `icon`, `title`, `summary`), then `### Group` headings with `- **Lead.** Text.` bullets.
The newest release gets the "Latest" badge.

- `tone`: violet, sky, teal, orange, pink or aqua
- `icon` (and the optional `{icon}` at the start of a bullet): clock, globe, list, slider, copy, tag, search,
  gift, shield, refresh, arrow, zap, lock, check, apple, cursor, history, bell
- A group whose name contains "Fix" gets a Fixed badge, "Changed" or "Improved" an Improved badge,
  anything else a New badge.

## 1.1.0 — 2026-12-29

label: Time travel
tone: teal
icon: slider
title: Pick a time, keep it, share it.
summary: Pin the time you picked with the slider, and copy it for every zone in one click.

### New

- {lock} **Pin a time.** Pin keeps the time you picked when the menu closes. Unpin or Now lets it go.
- {copy} **Copy Times.** One button copies every zone on one line, with the day for each: `Fri 9 AM Los Angeles · Sat 2 AM Tokyo`.
- {globe} **Share World Time….** A window for sharing the app on social networks, by message or email. It replaces Copy Download Link to Share, and still has a button to copy the link.

### Improved

- {slider} **Quarter hours.** The Time travel slider now lands on times like 9:00 and 9:15, whatever the time is now.
- {list} **What's New in About.** Settings › About lists what changed in the version you have.

### Fixed

- {clock} **Copying a row.** Clicking a row after moving the slider copied the current time. It now copies the time shown.

## 1.0.1 — 2026-12-19

label: Sharing
tone: sky
icon: refresh
title: Tell a friend from the menu.
summary: Three new menu items, for finding more menu bar apps and passing World Time on.

### New

- {globe} **More Menu Bar Apps….** Opens the collection of small Mac apps World Time belongs to.
- {bell} **Newsletter….** Hear about new apps and releases.
- {copy} **Copy Download Link to Share.** Puts the download link on your clipboard, ready to send.

## 1.0.0 — 2026-12-19

label: First release
tone: violet
icon: globe
title: Your time zones, right in the menu bar.
summary: Up to three clocks in the menu bar, each labeled with a flag or a short time zone name. Free.

### Features

- {clock} **Up to three clocks.** Each is its own menu bar item that you can ⌘-drag into place, and menu bar managers remember where it goes.
- {tag} **Flag or time zone label.** A flag (🇺🇸 10:42), a short name (PT, ET, CET, JST, UTC…), both, or the time alone. Short names follow daylight saving time, and you can type your own label of up to five characters.
- {list} **All your zones at a glance.** Click any clock for a list with each zone's date, its offset from your time, and "tomorrow" or "yesterday" when the day differs. Your local time is listed too.
- {slider} **Time travel.** Drag the slider to see every zone up to 24 hours earlier or later, in 15-minute steps.
- {copy} **Copy a time.** Click a row to copy it, for example `4:00 PM CET (Bratislava), Thu, Dec 19`.
- {search} **Find any zone.** Search by city, country, zone name or abbreviation.
- {lock} **Hide a clock.** Keep it out of the menu bar and in the dropdown list only.

### Free and private

- {gift} **Free.** No account, trial or license key.
- {shield} **Private.** Nothing is collected. The only network request is the update check.
- {apple} **Requirements.** macOS 14 Sonoma or later, on Apple silicon and Intel. 12-hour, 24-hour or system time format, launch at login, and automatic updates.
