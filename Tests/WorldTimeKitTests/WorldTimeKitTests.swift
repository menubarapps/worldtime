import Foundation
import Testing
@testable import WorldTimeKit

// 2026-01-15 12:00 UTC (winter) and 2026-07-15 12:00 UTC (summer).
let winter = Date(timeIntervalSince1970: 1_768_478_400)
let summer = Date(timeIntervalSince1970: 1_784_116_800)

@Test func abbreviations() {
    #expect(Zones.abbreviation("UTC") == "UTC")
    #expect(Zones.abbreviation("America/Los_Angeles", at: winter) == "PT")
    #expect(Zones.abbreviation("America/New_York", at: summer) == "ET")
    #expect(Zones.abbreviation("Europe/London", at: winter) == "GMT")
    #expect(Zones.abbreviation("Europe/London", at: summer) == "BST")
    #expect(Zones.abbreviation("Europe/Bratislava", at: winter) == "CET")
    #expect(Zones.abbreviation("Europe/Bratislava", at: summer) == "CEST")
    #expect(Zones.abbreviation("Asia/Tokyo") == "JST")
    #expect(Zones.abbreviation("Australia/Sydney", at: winter) == "AEDT")
    #expect(Zones.abbreviation("Asia/Kabul") == "UTC+4:30")
}

@Test func flags() {
    #expect(Zones.flag("America/Los_Angeles") == "🇺🇸")
    #expect(Zones.flag("Europe/Bratislava") == "🇸🇰")
    #expect(Zones.flag("Asia/Calcutta") == "🇮🇳")
    #expect(Zones.flag("UTC") == "🌐")
}

@Test func cities() {
    #expect(Zones.city("America/Argentina/Buenos_Aires") == "Buenos Aires")
    #expect(Zones.search("slovakia").contains("Europe/Bratislava"))
    #expect(Zones.search("los ang").first == "America/Los_Angeles")
}

@Test func titles() {
    let en = Locale(identifier: "en_US")
    let la = TimeZone(identifier: "America/Los_Angeles")!
    #expect(ClockFormat.time(winter, in: la, format: .twentyFourHour, locale: en) == "04:00")
    #expect(ClockFormat.time(winter, in: la, format: .twelveHour, locale: en).replacingOccurrences(of: "\u{202F}", with: " ") == "4:00 AM")
    let clock = Clock(timeZoneID: "America/Los_Angeles", label: .abbreviation, customAbbreviation: "SF")
    #expect(clock.menuBarTitle(at: winter, format: .twentyFourHour).hasPrefix("SF "))
}

@Test func offsets() {
    let tokyo = TimeZone(identifier: "Asia/Tokyo")!, la = TimeZone(identifier: "America/Los_Angeles")!
    // 12:00 UTC is 04:00 in LA and 21:00 in Tokyo on the same day.
    #expect(ClockFormat.dayDifference(winter, in: tokyo, from: la) == 0)
    // 23:00 in LA is the next day in Tokyo.
    #expect(ClockFormat.dayDifference(winter.addingTimeInterval(19 * 3600), in: tokyo, from: la) == 1)
    #expect(ClockFormat.relativeOffset(winter, in: tokyo, from: la) == "+17h")
    #expect(ClockFormat.shift(minutes: -90) == "−1h 30m")
}

@Test func decodesClocksSavedBeforeVisibility() throws {
    let old = #"[{"id":"11111111-1111-1111-1111-111111111111","timeZoneID":"UTC","label":"abbreviation","customAbbreviation":"","name":""}]"#
    let clocks = try JSONDecoder().decode([Clock].self, from: Data(old.utf8))
    #expect(clocks.first?.showsInMenuBar == true)
    var hidden = clocks[0]
    hidden.showsInMenuBar = false
    let again = try JSONDecoder().decode(Clock.self, from: JSONEncoder().encode(hidden))
    #expect(again.showsInMenuBar == false)
}
