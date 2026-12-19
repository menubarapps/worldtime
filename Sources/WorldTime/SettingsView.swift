import AppKit
import Observation
import ServiceManagement
import SwiftUI
import WorldTimeKit

enum SettingsTab: String, CaseIterable {
    case general, about

    var title: String {
        switch self {
        case .general: "General"
        case .about: "About"
        }
    }

    var symbol: String {
        switch self {
        case .general: "gearshape"
        case .about: "info.circle"
        }
    }
}

/// The Settings window: toolbar tabs with icons, like Finder's and the system apps' settings.
/// Each tab sets its own size and the window resizes to it.
@MainActor
final class SettingsWindowController: NSWindowController {
    private let tabs = SettingsTabController()

    init(settings: AppSettings) {
        tabs.tabStyle = .toolbar
        // Keep "World Time Settings" in the title bar, as Finder does, instead of the tab's name.
        tabs.canPropagateSelectedChildViewControllerTitle = false
        for tab in SettingsTab.allCases {
            let host: NSViewController
            switch tab {
            case .general:
                host = Self.host(GeneralSettings().environment(settings).frame(width: 540, height: 600))
            case .about:
                host = Self.host(AboutView())
            }
            host.title = tab.title
            let item = NSTabViewItem(viewController: host)
            item.label = tab.title
            item.image = NSImage(systemSymbolName: tab.symbol, accessibilityDescription: tab.title)
            tabs.addTabViewItem(item)
        }
        let window = NSWindow(contentViewController: tabs)
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.toolbarStyle = .preference
        // The toolbar otherwise draws its own, lighter material; transparent, it shows the same window
        // background as the tabs below it. The line keeps the toolbar visually separate, as in Finder.
        window.titlebarAppearsTransparent = true
        window.titlebarSeparatorStyle = .line
        // White in Light Mode, like Finder's settings; the standard window background in Dark Mode.
        window.backgroundColor = NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? .windowBackgroundColor : .white
        }
        window.isReleasedWhenClosed = false
        window.isRestorable = false
        window.title = "World Time Settings"
        super.init(window: window)
        window.center()
    }

    required init?(coder: NSCoder) { fatalError() }

    /// A tab whose size is its SwiftUI content's, so the window resizes when switching tabs.
    private static func host(_ view: some View) -> NSViewController {
        let host = NSHostingController(rootView: view)
        host.sizingOptions = .preferredContentSize
        return host
    }

    func show(_ tab: SettingsTab?) {
        NSApp.activate(ignoringOtherApps: true)
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
        // No blinking cursor in the first text field when the window opens.
        // SwiftUI focuses the first field a moment after the window appears, so clear it after that.
        for delay in [0.0, 0.15, 0.4] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in self?.window?.makeFirstResponder(nil) }
        }
        // After showing: the toolbar restores the last-used tab when the window first appears.
        if let tab, let i = SettingsTab.allCases.firstIndex(of: tab) { tabs.selectedTabViewItemIndex = i }
    }
}

private final class SettingsTabController: NSTabViewController {}

private struct GeneralSettings: View {
    @Environment(AppSettings.self) private var settings
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var autoUpdate = Updater.shared.automaticallyChecks
    @State private var loginError: String?

    var body: some View {
        @Bindable var settings = settings
        Form {
            Section {
                ForEach($settings.clocks) { $clock in
                    ClockEditor(clock: $clock,
                                index: settings.clocks.firstIndex { $0.id == clock.id } ?? 0,
                                count: settings.clocks.count,
                                move: { move(clock.id, by: $0) },
                                remove: {
                                    // Next turn, so no text field is still bound to the removed clock.
                                    let id = clock.id
                                    DispatchQueue.main.async { settings.clocks.removeAll { $0.id == id } }
                                })
                }
                Button {
                    settings.addClock()
                } label: {
                    Label("Add Clock", systemImage: "plus")
                }
                .disabled(!settings.canAddClock)
            } header: {
                Text("Menu bar clocks")
            } footer: {
                Text("Up to \(Clock.maxCount) clocks, left to right. Click any of them to see all your time zones and move through time.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section("Time") {
                Picker("Time format", selection: $settings.timeFormat) {
                    Text("System setting (\(ClockFormat.time(Date(), in: .current, format: .system)))").tag(TimeFormat.system)
                    Text("12-hour").tag(TimeFormat.twelveHour)
                    Text("24-hour").tag(TimeFormat.twentyFourHour)
                }
            }

            Section("App") {
                Toggle("Launch at login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, on in setLaunchAtLogin(on) }
                if let loginError {
                    Text(loginError).font(.caption).foregroundStyle(.red)
                }
                Toggle("Check for updates automatically", isOn: $autoUpdate)
                    .onChange(of: autoUpdate) { _, on in Updater.shared.automaticallyChecks = on }
                    .disabled(!Updater.shared.isEnabled)
                Button("Check for Updates…") { Updater.shared.checkForUpdates() }
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
    }

    private func move(_ id: UUID, by offset: Int) {
        guard let i = settings.clocks.firstIndex(where: { $0.id == id }) else { return }
        let j = i + offset
        guard settings.clocks.indices.contains(j) else { return }
        settings.clocks.swapAt(i, j)
    }

    private func setLaunchAtLogin(_ on: Bool) {
        guard on != (SMAppService.mainApp.status == .enabled) else { return }
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            loginError = nil
        } catch {
            loginError = "Couldn't change launch at login: \(error.localizedDescription)"
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }
}

/// One clock: its time zone, what the menu bar shows in front of the time, and an optional name.
private struct ClockEditor: View {
    @Binding var clock: Clock
    let index: Int
    let count: Int
    let move: (Int) -> Void
    let remove: () -> Void
    @Environment(AppSettings.self) private var settings
    @State private var picking = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Text(clock.flag).font(.system(size: 26))
                VStack(alignment: .leading, spacing: 1) {
                    Text(Zones.city(clock.timeZoneID)).font(.headline)
                    Text([clock.timeZoneID, Zones.countryName(clock.timeZoneID)].compactMap { $0 }.joined(separator: " · "))
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button("Change…") { picking = true }
                    .popover(isPresented: $picking, arrowEdge: .bottom) {
                        ZonePicker(selection: clock.timeZoneID) { id in
                            if id != clock.timeZoneID {
                                clock.timeZoneID = id
                                clock.customAbbreviation = ""
                                clock.name = ""
                            }
                            picking = false
                        }
                    }
                Menu {
                    Button("Move Left") { move(-1) }.disabled(index == 0)
                    Button("Move Right") { move(1) }.disabled(index == count - 1)
                    Divider()
                    Button("Remove Clock", role: .destructive) { remove() }.disabled(count == 1)
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
            }

            Toggle(isOn: $clock.showsInMenuBar) {
                Text("Show in menu bar")
                if !clock.showsInMenuBar {
                    Text("Listed only when you open the menu.")
                } else if !settings.canHide(clock) {
                    Text("At least one clock stays in the menu bar.")
                }
            }
            .toggleStyle(.switch)
            .disabled(!settings.canHide(clock))

            if clock.showsInMenuBar {
                Picker("Show", selection: $clock.label) {
                    Text("Flag").tag(ClockLabel.flag)
                    Text("Time zone").tag(ClockLabel.abbreviation)
                    Text("Both").tag(ClockLabel.both)
                    Text("Time only").tag(ClockLabel.none)
                }
                .pickerStyle(.segmented)
            }

            // Boxed, left-aligned fields: in a right-aligned borderless field the cursor blinks after the
            // placeholder, which looks like text to delete.
            if clock.showsInMenuBar && (clock.label == .abbreviation || clock.label == .both) {
                LabeledContent("Time zone label") {
                    field($clock.customAbbreviation, "Automatic (\(Zones.abbreviation(clock.timeZoneID)))")
                        .onChange(of: clock.customAbbreviation) { _, new in
                            if new.count > 5 { clock.customAbbreviation = String(new.prefix(5)) }
                        }
                }
            }
            LabeledContent("Name in menu") {
                field($clock.name, "Default (\(Zones.city(clock.timeZoneID)))")
            }

            if clock.showsInMenuBar {
                HStack {
                    Text("Menu bar").font(.caption).foregroundStyle(.secondary)
                    Text(clock.menuBarTitle(at: Date(), format: settings.timeFormat))
                        .font(.system(size: 13).monospacedDigit())
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(.quaternary, in: RoundedRectangle(cornerRadius: 5))
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func field(_ text: Binding<String>, _ placeholder: String) -> some View {
        TextField("", text: text, prompt: Text(placeholder))
            .labelsHidden()
            .textFieldStyle(.roundedBorder)
            .multilineTextAlignment(.leading)
            .frame(width: 200)
    }
}

/// Searchable list of every time zone: by city, country, zone id or short name.
private struct ZonePicker: View {
    let selection: String
    let choose: (String) -> Void
    @State private var query = ""

    private var results: [String] { Zones.search(query) }

    var body: some View {
        VStack(spacing: 0) {
            TextField("Search city, country or zone", text: $query)
                .textFieldStyle(.roundedBorder)
                .padding(10)
            List(results, id: \.self) { id in
                Button { choose(id) } label: {
                    HStack(spacing: 8) {
                        Text(Zones.flag(id))
                        VStack(alignment: .leading, spacing: 0) {
                            Text(Zones.city(id))
                            Text([Zones.countryName(id), id].compactMap { $0 }.joined(separator: " · "))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(Zones.abbreviation(id)).font(.caption).foregroundStyle(.secondary)
                        if id == selection { Image(systemName: "checkmark").foregroundStyle(.tint) }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .listStyle(.plain)
        }
        .frame(width: 360, height: 400)
    }
}
