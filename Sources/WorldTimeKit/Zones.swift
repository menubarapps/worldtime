import Foundation

/// Names, flags and short labels for time zones.
public enum Zones {
    /// Every time zone the system knows, plus UTC first.
    public static var all: [String] {
        ["UTC"] + TimeZone.knownTimeZoneIdentifiers.filter { $0 != "UTC" && $0 != "GMT" }
    }

    /// "America/Los_Angeles" → "Los Angeles", "America/Argentina/Buenos_Aires" → "Buenos Aires".
    public static func city(_ id: String) -> String {
        if isUTC(id) { return "UTC" }
        let last = id.split(separator: "/").last.map(String.init) ?? id
        return last.replacingOccurrences(of: "_", with: " ")
    }

    public static func isUTC(_ id: String) -> Bool {
        ["UTC", "GMT", "Etc/UTC", "Etc/GMT", "Etc/UCT", "UCT", "Universal", "Zulu", "Etc/Universal", "Etc/Zulu"].contains(id)
    }

    // MARK: Countries and flags

    /// Two-letter country code for a zone, from the system's tz database (zone.tab), or nil (UTC, Etc/…).
    public static func countryCode(_ id: String) -> String? {
        let table = countryTable
        if let cc = table[id] { return cc }
        if let canonical = aliases[id], let cc = table[canonical] { return cc }
        return nil
    }

    /// The country's flag emoji, or a globe for UTC and zones without a country.
    public static func flag(_ id: String) -> String {
        guard let cc = countryCode(id) else { return "🌐" }
        return flag(countryCode: cc)
    }

    public static func flag(countryCode cc: String) -> String {
        let base: UInt32 = 0x1F1E6 - 65 // regional indicator A minus "A"
        var s = ""
        for v in cc.uppercased().unicodeScalars {
            guard v.value >= 65, v.value <= 90, let r = Unicode.Scalar(base + v.value) else { return "🌐" }
            s.unicodeScalars.append(r)
        }
        return s
    }

    /// "Slovakia", for search and display.
    public static func countryName(_ id: String) -> String? {
        countryCode(id).flatMap { Locale(identifier: "en_US").localizedString(forRegionCode: $0) }
    }

    private static let countryTable: [String: String] = {
        var table: [String: String] = [:]
        for path in ["/usr/share/zoneinfo/zone.tab", "/usr/share/zoneinfo/zone1970.tab"] {
            guard let text = try? String(contentsOfFile: path, encoding: .utf8) else { continue }
            for line in text.split(separator: "\n") where !line.hasPrefix("#") {
                let cols = line.split(separator: "\t", omittingEmptySubsequences: false)
                guard cols.count >= 3 else { continue }
                let zone = String(cols[2])
                // zone1970.tab lists several countries ("CH,DE,LI"); zone.tab, read first, wins.
                if table[zone] == nil, let first = cols[0].split(separator: ",").first {
                    table[zone] = String(first)
                }
            }
        }
        return table
    }()

    /// Old names Foundation still lists, mapped to the names zone.tab uses.
    private static let aliases: [String: String] = [
        "Asia/Calcutta": "Asia/Kolkata", "Asia/Saigon": "Asia/Ho_Chi_Minh", "Asia/Katmandu": "Asia/Kathmandu",
        "Asia/Rangoon": "Asia/Yangon", "Europe/Kiev": "Europe/Kyiv", "America/Buenos_Aires": "America/Argentina/Buenos_Aires",
        "Atlantic/Faeroe": "Atlantic/Faroe", "Pacific/Truk": "Pacific/Chuuk", "Pacific/Ponape": "Pacific/Pohnpei",
        "America/Godthab": "America/Nuuk", "Asia/Ulan_Bator": "Asia/Ulaanbaatar", "Asia/Dacca": "Asia/Dhaka",
        "Asia/Thimbu": "Asia/Thimphu", "Asia/Macao": "Asia/Macau", "Asia/Ujung_Pandang": "Asia/Makassar",
        "Asia/Chongqing": "Asia/Shanghai", "Asia/Harbin": "Asia/Shanghai", "US/Pacific": "America/Los_Angeles",
        "US/Eastern": "America/New_York", "US/Central": "America/Chicago", "US/Mountain": "America/Denver",
    ]

    // MARK: Short names

    /// A short label such as PT, ET, CET, BST, JST or UTC+5:30, for the time of `date` (so CET turns into CEST).
    public static func abbreviation(_ id: String, at date: Date = Date()) -> String {
        if isUTC(id) { return "UTC" }
        guard let tz = TimeZone(identifier: id) else { return id }
        let dst = tz.isDaylightSavingTime(for: date)
        if let named = curated[id] { return dst ? named.daylight : named.standard }
        // US zones have generic names that don't change with daylight saving: PT, MT, CT, ET, AKT, HT.
        if let g = tz.localizedName(for: .shortGeneric, locale: Locale(identifier: "en_US")),
           g.count <= 4, g.allSatisfy({ $0.isUppercase }) {
            return g
        }
        // British English knows the European ones: GMT/BST, CET/CEST, EET/EEST, WET/WEST.
        if let s = tz.localizedName(for: dst ? .shortDaylightSaving : .shortStandard, locale: Locale(identifier: "en_GB")),
           s.count <= 5, s.allSatisfy({ $0.isUppercase }) {
            return s
        }
        return offsetLabel(tz.secondsFromGMT(for: date))
    }

    /// "UTC+9", "UTC−3", "UTC+5:30".
    public static func offsetLabel(_ seconds: Int) -> String {
        if seconds == 0 { return "UTC" }
        let sign = seconds < 0 ? "−" : "+"
        let h = abs(seconds) / 3600, m = abs(seconds) % 3600 / 60
        return m == 0 ? "UTC\(sign)\(h)" : "UTC\(sign)\(h):\(String(format: "%02d", m))"
    }

    /// Widely used names that neither locale supplies.
    private static let curated: [String: (standard: String, daylight: String)] = {
        var t: [String: (String, String)] = [
            "Asia/Tokyo": ("JST", "JST"), "Asia/Seoul": ("KST", "KST"), "Asia/Kolkata": ("IST", "IST"),
            "Asia/Calcutta": ("IST", "IST"), "Asia/Jerusalem": ("IST", "IDT"), "Asia/Tel_Aviv": ("IST", "IDT"),
            "Asia/Hong_Kong": ("HKT", "HKT"), "Asia/Shanghai": ("CST", "CST"), "Asia/Taipei": ("CST", "CST"),
            "Asia/Singapore": ("SGT", "SGT"), "Asia/Manila": ("PHT", "PHT"), "Asia/Bangkok": ("ICT", "ICT"),
            "Asia/Ho_Chi_Minh": ("ICT", "ICT"), "Asia/Saigon": ("ICT", "ICT"), "Asia/Jakarta": ("WIB", "WIB"),
            "Asia/Karachi": ("PKT", "PKT"), "Asia/Dubai": ("GST", "GST"), "Asia/Kathmandu": ("NPT", "NPT"),
            "Asia/Dhaka": ("BST", "BST"), "Europe/Moscow": ("MSK", "MSK"), "Europe/Istanbul": ("TRT", "TRT"),
            "Africa/Johannesburg": ("SAST", "SAST"), "Africa/Lagos": ("WAT", "WAT"), "Africa/Nairobi": ("EAT", "EAT"),
            "Africa/Cairo": ("EET", "EEST"), "America/Sao_Paulo": ("BRT", "BRT"), "America/Argentina/Buenos_Aires": ("ART", "ART"),
            "America/Buenos_Aires": ("ART", "ART"), "America/Mexico_City": ("CST", "CST"), "America/Bogota": ("COT", "COT"),
            "America/Lima": ("PET", "PET"), "America/Santiago": ("CLT", "CLST"), "America/Halifax": ("AT", "AT"),
            "America/St_Johns": ("NT", "NT"), "America/Phoenix": ("MST", "MST"),
            "Australia/Sydney": ("AEST", "AEDT"), "Australia/Melbourne": ("AEST", "AEDT"), "Australia/Hobart": ("AEST", "AEDT"),
            "Australia/Canberra": ("AEST", "AEDT"), "Australia/Brisbane": ("AEST", "AEST"), "Australia/Adelaide": ("ACST", "ACDT"),
            "Australia/Darwin": ("ACST", "ACST"), "Australia/Perth": ("AWST", "AWST"),
            "Pacific/Auckland": ("NZST", "NZDT"), "Pacific/Honolulu": ("HST", "HST"),
        ]
        return t.mapValues { (standard: $0.0, daylight: $0.1) }
    }()

    // MARK: Search

    /// Zones whose id, city, country or short name contains every word of `query`.
    public static func search(_ query: String, in ids: [String] = all) -> [String] {
        let words = query.lowercased().split(separator: " ").map(String.init)
        guard !words.isEmpty else { return ids }
        return ids.filter { id in
            let hay = [id, city(id), countryName(id) ?? "", abbreviation(id)].joined(separator: " ").lowercased()
            return words.allSatisfy { hay.contains($0) }
        }
    }
}
