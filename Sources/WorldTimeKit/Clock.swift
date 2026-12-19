import Foundation

/// What a clock shows in front of its time in the menu bar.
public enum ClockLabel: String, Codable, CaseIterable, Sendable {
    case flag, abbreviation, both, none
}

public enum TimeFormat: String, Codable, CaseIterable, Sendable {
    case system, twelveHour, twentyFourHour
}

/// One menu bar clock.
public struct Clock: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var timeZoneID: String
    public var label: ClockLabel
    /// Replaces the automatic short name (PT, CET…). Empty means automatic.
    public var customAbbreviation: String
    /// Replaces the city name in the menu. Empty means the city.
    public var name: String
    /// False keeps the clock out of the menu bar; it still shows in the dropdown list.
    public var showsInMenuBar: Bool

    public static let maxCount = 3

    public init(id: UUID = UUID(), timeZoneID: String, label: ClockLabel = .flag,
                customAbbreviation: String = "", name: String = "", showsInMenuBar: Bool = true) {
        self.id = id
        self.timeZoneID = timeZoneID
        self.label = label
        self.customAbbreviation = customAbbreviation
        self.name = name
        self.showsInMenuBar = showsInMenuBar
    }

    private enum CodingKeys: String, CodingKey {
        case id, timeZoneID, label, customAbbreviation, name, showsInMenuBar
    }

    /// Clocks saved before a field existed get its default.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        timeZoneID = try c.decode(String.self, forKey: .timeZoneID)
        label = try c.decodeIfPresent(ClockLabel.self, forKey: .label) ?? .flag
        customAbbreviation = try c.decodeIfPresent(String.self, forKey: .customAbbreviation) ?? ""
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        showsInMenuBar = try c.decodeIfPresent(Bool.self, forKey: .showsInMenuBar) ?? true
    }

    public var timeZone: TimeZone { TimeZone(identifier: timeZoneID) ?? .current }
    public var flag: String { Zones.flag(timeZoneID) }
    public var displayName: String {
        let n = name.trimmingCharacters(in: .whitespaces)
        return n.isEmpty ? Zones.city(timeZoneID) : n
    }

    public func abbreviation(at date: Date = Date()) -> String {
        let custom = customAbbreviation.trimmingCharacters(in: .whitespaces)
        return custom.isEmpty ? Zones.abbreviation(timeZoneID, at: date) : custom
    }

    /// The menu bar text: "🇺🇸 10:42 AM", "PT 10:42", "🇺🇸 PT 10:42" or "10:42".
    public func menuBarTitle(at date: Date, format: TimeFormat) -> String {
        let time = ClockFormat.time(date, in: timeZone, format: format)
        switch label {
        case .flag: return "\(flag) \(time)"
        case .abbreviation: return "\(abbreviation(at: date)) \(time)"
        case .both: return "\(flag) \(abbreviation(at: date)) \(time)"
        case .none: return time
        }
    }
}

public enum ClockFormat {
    public static func time(_ date: Date, in zone: TimeZone, format: TimeFormat, locale: Locale = .current) -> String {
        let f = DateFormatter()
        f.locale = locale
        f.timeZone = zone
        let template: String
        switch format {
        case .system: template = "jmm"
        case .twelveHour: template = "hmma"
        case .twentyFourHour: template = "HHmm"
        }
        f.setLocalizedDateFormatFromTemplate(template)
        return f.string(from: date)
    }

    /// "Thu, Dec 19".
    public static func day(_ date: Date, in zone: TimeZone, locale: Locale = .current) -> String {
        let f = DateFormatter()
        f.locale = locale
        f.timeZone = zone
        f.setLocalizedDateFormatFromTemplate("EEEMMMd")
        return f.string(from: date)
    }

    /// Calendar days between the local date and the date in `zone`: −1, 0 or +1.
    public static func dayDifference(_ date: Date, in zone: TimeZone, from local: TimeZone = .current) -> Int {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = local
        let here = cal.dateComponents([.year, .month, .day], from: date)
        cal.timeZone = zone
        let there = cal.dateComponents([.year, .month, .day], from: date)
        cal.timeZone = TimeZone(identifier: "UTC")!
        guard let a = cal.date(from: here), let b = cal.date(from: there) else { return 0 }
        return cal.dateComponents([.day], from: a, to: b).day ?? 0
    }

    /// The zone's offset from local time: "+9h", "−6h", "+5:30h", or "same time".
    public static func relativeOffset(_ date: Date, in zone: TimeZone, from local: TimeZone = .current) -> String {
        let diff = zone.secondsFromGMT(for: date) - local.secondsFromGMT(for: date)
        if diff == 0 { return "same time" }
        let sign = diff < 0 ? "−" : "+"
        let h = abs(diff) / 3600, m = abs(diff) % 3600 / 60
        return m == 0 ? "\(sign)\(h)h" : "\(sign)\(h):\(String(format: "%02d", m))h"
    }

    /// The time-travel label: "Now", "+3h", "−1h 30m".
    public static func shift(minutes: Int) -> String {
        if minutes == 0 { return "Now" }
        let sign = minutes < 0 ? "−" : "+"
        let h = abs(minutes) / 60, m = abs(minutes) % 60
        switch (h, m) {
        case (0, _): return "\(sign)\(m)m"
        case (_, 0): return "\(sign)\(h)h"
        default: return "\(sign)\(h)h \(m)m"
        }
    }
}
