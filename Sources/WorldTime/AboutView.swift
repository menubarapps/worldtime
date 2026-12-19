import AppKit
import SwiftUI

/// Settings › About: icon, name, version from the bundle, a tagline, a link and the copyright.
struct AboutView: View {
    private let website = URL(string: "https://menubarapps.app")!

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
            Link("Website", destination: website)
                .font(.system(size: 12))
                .padding(.top, 16)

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
        .frame(width: 540, height: 400)
    }

    private static func string(_ key: String) -> String? {
        Bundle.main.object(forInfoDictionaryKey: key) as? String
    }
}
