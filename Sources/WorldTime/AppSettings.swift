import Foundation
import Observation
import WorldTimeKit

/// The user's clocks and display options, saved in UserDefaults.
@MainActor
@Observable
final class AppSettings {
    private let defaults: UserDefaults

    /// One to three clocks, in menu bar order.
    var clocks: [Clock] {
        didSet {
            let valid = Self.valid(clocks)
            if valid != clocks { clocks = valid }
            if let data = try? JSONEncoder().encode(clocks) { defaults.set(data, forKey: "clocks") }
        }
    }

    var timeFormat: TimeFormat {
        didSet { defaults.set(timeFormat.rawValue, forKey: "timeFormat") }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: "clocks"),
           let saved = try? JSONDecoder().decode([Clock].self, from: data), !saved.isEmpty {
            clocks = Self.valid(saved)
        } else {
            clocks = Self.firstRunClocks
        }
        timeFormat = defaults.string(forKey: "timeFormat").flatMap(TimeFormat.init) ?? .system
    }

    /// One to three clocks, at least one of them in the menu bar, or the menu and Settings can't be reached.
    private static func valid(_ clocks: [Clock]) -> [Clock] {
        var c = clocks.isEmpty ? [defaultClock] : Array(clocks.prefix(Clock.maxCount))
        if !c.contains(where: \.showsInMenuBar) { c[0].showsInMenuBar = true }
        return c
    }

    var canAddClock: Bool { clocks.count < Clock.maxCount }

    /// False for the only clock left in the menu bar.
    func canHide(_ clock: Clock) -> Bool {
        !clock.showsInMenuBar || clocks.contains { $0.id != clock.id && $0.showsInMenuBar }
    }

    func addClock() {
        guard canAddClock else { return }
        let used = Set(clocks.map(\.timeZoneID))
        let next = ["UTC", "America/New_York", "Europe/London", "Asia/Tokyo", "America/Los_Angeles"]
            .first { !used.contains($0) } ?? "UTC"
        clocks.append(Clock(timeZoneID: next))
    }

    private static var defaultClock: Clock { Clock(timeZoneID: "UTC", label: .abbreviation) }

    /// First launch: UTC, plus New York (or London on a Mac in the US). The user edits them in Settings.
    private static var firstRunClocks: [Clock] {
        let inUS = Zones.countryCode(TimeZone.current.identifier) == "US"
        return [Clock(timeZoneID: "UTC", label: .abbreviation),
                Clock(timeZoneID: inUS ? "Europe/London" : "America/New_York")]
    }
}
