import AppKit
import SwiftUI

/// What changed in this version, for the About tab. Update it with every release, along with
/// ReleaseNotes/<version>.md and web/CHANGELOG.md. It's hidden when the version doesn't match the app's.
private enum WhatsNew {
    static let version = "1.1.0"
    static let items: [(symbol: String, title: String, text: String)] = [
        ("pin", "Pin a time", "Keep the time you picked with the slider when the menu closes."),
        ("doc.on.doc", "Copy Times", "Copy every zone on one line, with the day for each."),
        ("square.and.arrow.up", "Share World Time", "A new window for sharing the app."),
        ("slider.horizontal.3", "Quarter hours", "The Time travel slider now lands on times like 9:00 and 9:15."),
        ("checkmark.circle", "Fixed", "Clicking a row now copies the time shown, not the current one."),
    ]
}

/// Settings › About: icon, name, version from the bundle, a tagline, what's new, links and the copyright.
struct AboutView: View {
    private let website = URL(string: "https://menubarapps.app")!
    private let changelog = URL(string: "https://menubarapps.app/worldtime/changelog.html")!

    var body: some View {
        VStack(spacing: 0) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 88, height: 88)
            Text(Self.string("CFBundleDisplayName") ?? "World Time")
                .font(.system(size: 22, weight: .bold))
                .padding(.top, 14)
            Text("Version \(Self.string("CFBundleShortVersionString") ?? "–") (\(Self.string("CFBundleVersion") ?? "–"))")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .padding(.top, 3)
            Text("Up to three time zones in your menu bar. Free.")
                .font(.system(size: 13))
                .padding(.top, 10)
            if Self.string("CFBundleShortVersionString") == WhatsNew.version {
                whatsNew.padding(.top, 22)
            }
            HStack(spacing: 16) {
                Link("Website", destination: website)
                Link("All Changes", destination: changelog)
            }
            .font(.system(size: 12))
            .padding(.top, 18)

            Spacer(minLength: 16)
            if let copyright = Self.string("NSHumanReadableCopyright") {
                Text(copyright)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 18)
            }
        }
        .padding(.horizontal, 32)
        .padding(.top, 40)
        .frame(width: 540)
        .frame(minHeight: 400)
    }

    private var whatsNew: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("What’s New in \(WhatsNew.version)")
                .font(.system(size: 13, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
            ForEach(WhatsNew.items, id: \.title) { item in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Image(systemName: item.symbol)
                        .foregroundStyle(.tint)
                        .frame(width: 18)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(item.title).fontWeight(.medium)
                        Text(item.text)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .font(.system(size: 12))
                .accessibilityElement(children: .combine)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 10))
    }

    private static func string(_ key: String) -> String? {
        Bundle.main.object(forInfoDictionaryKey: key) as? String
    }
}
