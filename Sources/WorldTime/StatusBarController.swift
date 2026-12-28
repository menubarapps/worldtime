import AppKit
import Observation
import WorldTimeKit

/// One menu bar item per clock, refreshed on each minute. Clicking any of them opens the same menu:
/// every clock with its date and offset, a time-travel slider, and the app commands.
@MainActor
final class StatusBarController: NSObject, NSMenuDelegate {
    private let settings: AppSettings
    private var statusItems: [NSStatusItem] = []
    private var timer: Timer?
    private var shareWindow: ShareWindowController?
    /// Time travel: minutes added to "now" in the open menu. Back to zero when the menu closes.
    private var shift = 0
    private var openMenu: NSMenu?
    private var rows: [(item: NSMenuItem, zone: TimeZone, clock: Clock?)] = []
    private weak var shiftLabel: NSTextField?
    private weak var slider: NSSlider?
    /// Where the times line up on the right: just past the widest row, so the menu is no wider than it needs.
    private var tabStop: CGFloat = 200
    private let nameFont = NSFont.systemFont(ofSize: 13, weight: .medium)
    private let timeFont = NSFont.monospacedDigitSystemFont(ofSize: 15, weight: .semibold)
    private let detailFont = NSFont.systemFont(ofSize: 11)

    var showSettings: (SettingsTab?) -> Void = { _ in }

    init(settings: AppSettings) {
        self.settings = settings
        super.init()
        sync()
        observeSettings()
        scheduleTick()
        let ws = NSWorkspace.shared.notificationCenter
        ws.addObserver(self, selector: #selector(clockChanged), name: NSWorkspace.didWakeNotification, object: nil)
        let nc = NotificationCenter.default
        for name in [Notification.Name.NSSystemClockDidChange, .NSSystemTimeZoneDidChange, NSLocale.currentLocaleDidChangeNotification] {
            nc.addObserver(self, selector: #selector(clockChanged), name: name, object: nil)
        }
    }

    // MARK: Menu bar items

    private func observeSettings() {
        withObservationTracking {
            _ = settings.clocks
            _ = settings.timeFormat
        } onChange: { [weak self] in
            Task { @MainActor in
                self?.sync()
                self?.observeSettings()
            }
        }
    }

    /// Keeps one status item per clock: slot n always shows clocks[n]. Existing items are never removed and
    /// recreated, because menu bar managers (Hidden Bar, Ice, Bartender) treat a recreated item as new and move
    /// it back to their hidden section. A clock switched off in Settings only hides its item (isVisible), which
    /// keeps its place; adding or removing a clock adds or removes only the last item. Each slot has a fixed
    /// autosave name, so macOS remembers where the user put it.
    private func sync() {
        let clocks = settings.clocks
        if statusItems.isEmpty {
            // A new status item goes to the left of the existing ones, so add the last slot first.
            statusItems = (0..<clocks.count).reversed().map(makeItem).reversed()
        }
        while statusItems.count < clocks.count { statusItems.append(makeItem(statusItems.count)) }
        while statusItems.count > clocks.count { NSStatusBar.system.removeStatusItem(statusItems.removeLast()) }
        for (item, clock) in zip(statusItems, clocks) where item.isVisible != clock.showsInMenuBar {
            item.isVisible = clock.showsInMenuBar
        }
        refreshTitles()
    }

    private func makeItem(_ slot: Int) -> NSStatusItem {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.autosaveName = "WorldTimeClock\(slot)"
        let menu = NSMenu()
        menu.delegate = self
        menu.autoenablesItems = false
        item.menu = menu
        return item
    }

    private func refreshTitles() {
        let now = Date()
        let font = NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        for (item, clock) in zip(statusItems, settings.clocks) where clock.showsInMenuBar {
            let title = clock.menuBarTitle(at: now, format: settings.timeFormat)
            item.button?.attributedTitle = NSAttributedString(string: title, attributes: [.font: font])
            item.button?.toolTip = "\(clock.displayName) – \(clock.timeZoneID)"
            item.button?.setAccessibilityLabel("\(clock.displayName), \(title)")
        }
    }

    @objc private func clockChanged() {
        refreshTitles()
        refreshRows()
        scheduleTick()
    }

    /// Fires just after the next minute starts, then schedules the one after.
    private func scheduleTick() {
        timer?.invalidate()
        let now = Date().timeIntervalSinceReferenceDate
        let next = Date(timeIntervalSinceReferenceDate: (now / 60).rounded(.down) * 60 + 60.05)
        let timer = Timer(fire: next, interval: 0, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.refreshTitles()
                self?.refreshRows()
                self?.scheduleTick()
            }
        }
        // .common, so it also fires while a menu is open.
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        shift = 0
        menu.removeAllItems()
        rows = []

        let header = NSMenuItem(title: "World Time", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)

        var zones: [(TimeZone, Clock?)] = settings.clocks.map { ($0.timeZone, $0) }
        // Local time as a reference, unless a clock already shows it.
        let local = TimeZone.current
        if !settings.clocks.contains(where: { $0.timeZone.secondsFromGMT() == local.secondsFromGMT() && $0.timeZoneID == local.identifier }) {
            zones.insert((local, nil), at: 0)
        }
        for (zone, clock) in zones {
            let item = NSMenuItem(title: "", action: #selector(copyTime(_:)), keyEquivalent: "")
            item.target = self
            item.toolTip = "Click to copy"
            menu.addItem(item)
            rows.append((item, zone, clock))
        }

        tabStop = rowWidth(zones)

        menu.addItem(.separator())
        let travel = NSMenuItem()
        travel.view = makeTimeTravelView()
        menu.addItem(travel)
        menu.addItem(.separator())

        menu.addItem(command("Settings…", #selector(openSettings)))
        menu.addItem(command("About World Time", #selector(openAbout)))
        menu.addItem(command("Check for Updates…", #selector(checkForUpdates)))
        menu.addItem(.separator())
        menu.addItem(command("More Menu Bar Apps…", #selector(openMoreApps)))
        menu.addItem(command("Newsletter…", #selector(openNewsletter)))
        menu.addItem(command("Share World Time…", #selector(openShare)))
        menu.addItem(.separator())
        menu.addItem(command("Quit World Time", #selector(NSApplication.terminate(_:)), target: NSApp))
        refreshRows()
    }

    func menuWillOpen(_ menu: NSMenu) { openMenu = menu }

    func menuDidClose(_ menu: NSMenu) {
        openMenu = nil
        shift = 0
    }

    private func command(_ title: String, _ action: Selector, key: String = "", target: AnyObject? = nil) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = target ?? self
        return item
    }

    private var shownDate: Date { Date().addingTimeInterval(TimeInterval(shift * 60)) }

    private func refreshRows() {
        guard !rows.isEmpty else { return }
        let date = shownDate
        for row in rows {
            row.item.attributedTitle = rowTitle(zone: row.zone, clock: row.clock, at: date)
        }
        shiftLabel?.stringValue = ClockFormat.shift(minutes: shift)
    }

    private func rowName(zone: TimeZone, clock: Clock?) -> String {
        let id = clock?.timeZoneID ?? zone.identifier
        let flag = clock?.flag ?? Zones.flag(id)
        return "\(flag)  \(clock?.displayName ?? "Local · \(Zones.city(id))")"
    }

    private func rowDetail(zone: TimeZone, clock: Clock?, at date: Date) -> String {
        let id = clock?.timeZoneID ?? zone.identifier
        let abbr = clock?.abbreviation(at: date) ?? Zones.abbreviation(id, at: date)
        var detail = "\(abbr) · \(ClockFormat.day(date, in: zone))"
        if clock != nil { detail += " · \(ClockFormat.relativeOffset(date, in: zone))" }
        switch ClockFormat.dayDifference(date, in: zone) {
        case 1...: detail += " · tomorrow"
        case ..<0: detail += " · yesterday"
        default: break
        }
        return detail
    }

    /// The widest row, measured for the longest time and day this menu can show, so moving the slider
    /// never changes the menu's width.
    private func rowWidth(_ zones: [(TimeZone, Clock?)]) -> CGFloat {
        let utc = TimeZone(identifier: "UTC")!
        // 12:58 on a Wednesday in September: the widest digits, weekday and month in most languages.
        let widest = Date(timeIntervalSince1970: 1_789_563_480)
        let time = ClockFormat.time(widest, in: utc, format: settings.timeFormat)
        let timeWidth = (time as NSString).size(withAttributes: [.font: timeFont]).width
        var width: CGFloat = 200
        for (zone, clock) in zones {
            let name = (rowName(zone: zone, clock: clock) as NSString).size(withAttributes: [.font: nameFont]).width
            let detail = rowDetail(zone: zone, clock: clock, at: Date()) + " · yesterday"
            let detailWidth = (detail as NSString).size(withAttributes: [.font: detailFont]).width
            width = max(width, name + 24 + timeWidth, detailWidth)
        }
        return ceil(width)
    }

    private func rowTitle(zone: TimeZone, clock: Clock?, at date: Date) -> NSAttributedString {
        let name = rowName(zone: zone, clock: clock)
        let time = ClockFormat.time(date, in: zone, format: settings.timeFormat)
        let detail = rowDetail(zone: zone, clock: clock, at: date)

        let para = NSMutableParagraphStyle()
        para.tabStops = [NSTextTab(textAlignment: .right, location: tabStop)]
        para.lineSpacing = 1
        let s = NSMutableAttributedString()
        s.append(NSAttributedString(string: "\(name)\t", attributes: [
            .font: nameFont, .paragraphStyle: para]))
        s.append(NSAttributedString(string: time + "\n", attributes: [
            .font: timeFont, .paragraphStyle: para]))
        s.append(NSAttributedString(string: detail, attributes: [
            .font: detailFont, .foregroundColor: NSColor.secondaryLabelColor, .paragraphStyle: para]))
        return s
    }

    /// Sized small and stretched by the menu to its width (autoresizing), so it never widens the menu.
    private func makeTimeTravelView() -> NSView {
        let w: CGFloat = 200
        let view = LayoutView(frame: NSRect(x: 0, y: 0, width: w, height: 64))
        view.autoresizingMask = [.width]
        let help = "Drag to see all your time zones up to 24 hours earlier or later. Click a time to copy it."

        let title = NSTextField(labelWithString: "Time travel")
        title.font = .systemFont(ofSize: 11, weight: .medium)
        title.textColor = .secondaryLabelColor
        title.frame = NSRect(x: 14, y: 44, width: 90, height: 14)
        title.autoresizingMask = [.maxXMargin]
        title.toolTip = help

        let value = NSTextField(labelWithString: "Now")
        value.font = .monospacedDigitSystemFont(ofSize: 11, weight: .semibold)
        value.alignment = .right
        value.frame = NSRect(x: w - 14 - 90, y: 44, width: 90, height: 14)
        value.autoresizingMask = [.minXMargin]

        let reset = NSButton(title: "Now", target: self, action: #selector(resetShift))
        reset.bezelStyle = .rounded
        reset.controlSize = .small
        reset.font = .systemFont(ofSize: 11)
        reset.frame = NSRect(x: w - 12 - 50, y: 18, width: 50, height: 22)
        reset.autoresizingMask = [.minXMargin]
        reset.toolTip = "Back to the current time"

        // ±24 hours in 15-minute steps; a tick every 6 hours.
        let slider = NSSlider(value: 0, minValue: -24 * 60, maxValue: 24 * 60, target: self, action: #selector(sliderMoved(_:)))
        slider.isContinuous = true
        slider.numberOfTickMarks = 9
        slider.controlSize = .small
        slider.frame = NSRect(x: 12, y: 18, width: reset.frame.minX - 8 - 12, height: 22)
        slider.autoresizingMask = [.width]
        slider.toolTip = help

        // Scale under the slider: −24h at the left end, now in the middle, +24h at the right end.
        func scale(_ text: String, _ alignment: NSTextAlignment, x: CGFloat, _ mask: NSView.AutoresizingMask) -> NSTextField {
            let label = NSTextField(labelWithString: text)
            label.font = .monospacedDigitSystemFont(ofSize: 9, weight: .regular)
            label.textColor = .tertiaryLabelColor
            label.alignment = alignment
            label.frame = NSRect(x: x, y: 4, width: 40, height: 12)
            label.autoresizingMask = mask
            return label
        }
        let left = scale("−24h", .left, x: slider.frame.minX + 2, [.maxXMargin])
        let middle = scale("now", .center, x: slider.frame.midX - 20, [])
        // Autoresizing can't keep a label centered under a slider with a fixed right margin; do it on layout.
        view.onLayout = { [weak slider, weak middle] in
            guard let slider, let middle else { return }
            middle.frame.origin.x = slider.frame.midX - middle.frame.width / 2
        }
        let right = scale("+24h", .right, x: slider.frame.maxX - 42, [.minXMargin])

        [title, value, slider, reset, left, middle, right].forEach(view.addSubview)
        shiftLabel = value
        self.slider = slider
        return view
    }

    @objc private func sliderMoved(_ sender: NSSlider) {
        let minutes = Int((sender.doubleValue / 15).rounded()) * 15
        guard minutes != shift else { return }
        shift = minutes
        refreshRows()
    }

    @objc private func resetShift() {
        shift = 0
        slider?.doubleValue = 0
        refreshRows()
    }

    // MARK: Actions

    /// Copies e.g. "4:00 PM CET (Bratislava), Thu, Dec 19".
    @objc private func copyTime(_ sender: NSMenuItem) {
        guard let row = rows.first(where: { $0.item === sender }) else { return }
        let date = shownDate
        let id = row.clock?.timeZoneID ?? row.zone.identifier
        let abbr = row.clock?.abbreviation(at: date) ?? Zones.abbreviation(id, at: date)
        let name = row.clock?.displayName ?? Zones.city(id)
        let text = "\(ClockFormat.time(date, in: row.zone, format: settings.timeFormat)) \(abbr) (\(name)), \(ClockFormat.day(date, in: row.zone))"
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    @objc private func openSettings() { showSettings(.general) }
    @objc private func openAbout() { showSettings(.about) }
    @objc private func checkForUpdates() { Updater.shared.checkForUpdates() }
    @objc private func openMoreApps() { NSWorkspace.shared.open(URL(string: "https://menubarapps.app")!) }
    @objc private func openNewsletter() { NSWorkspace.shared.open(URL(string: "https://menubarapps.app/newsletter")!) }
    @objc private func openShare() { showShare() }

    func showShare() {
        if shareWindow == nil { shareWindow = ShareWindowController() }
        shareWindow?.show()
    }
}

/// An NSView that runs a closure after each layout pass.
private final class LayoutView: NSView {
    var onLayout: () -> Void = {}

    override func resizeSubviews(withOldSize oldSize: NSSize) {
        super.resizeSubviews(withOldSize: oldSize)
        onLayout()
    }
}
