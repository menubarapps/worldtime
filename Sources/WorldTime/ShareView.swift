import AppKit
import SwiftUI

/// The "Share World Time…" window: one button per social network, each opening that network's share page in
/// the browser with the text and link filled in, plus the link itself with a Copy button.
@MainActor
final class ShareWindowController: NSWindowController, NSWindowDelegate {
    static let link = URL(string: "https://menubarapps.app/worldtime/")!
    static let message = "World Time: up to three time zones in your Mac's menu bar. Free."

    init() {
        let host = NSHostingController(rootView: ShareView())
        host.sizingOptions = [.preferredContentSize]
        let window = NSWindow(contentViewController: host)
        window.styleMask = [.titled, .closable]
        window.title = "Share World Time"
        window.titlebarAppearsTransparent = true
        window.isReleasedWhenClosed = false
        super.init(window: window)
        window.delegate = self
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func show() {
        if window?.isVisible != true { window?.center() }
        NSApp.activate()
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
    }
}

/// A social network and how to build its share URL.
private struct ShareTarget: Identifiable {
    let name: String
    let color: Color
    let glyph: Glyph
    let url: (_ text: String, _ link: String) -> String

    var id: String { name }

    enum Glyph {
        case path(String, scale: CGFloat = 0.5)
        case symbol(String)
        case text(String)
    }

    static let all: [ShareTarget] = [
        .init(name: "X", color: Color(hex: 0x000000), glyph: .path(BrandGlyph.x, scale: 0.44)) {
            "https://x.com/intent/post?text=\($0)&url=\($1)"
        },
        .init(name: "Facebook", color: Color(hex: 0x0866FF), glyph: .path(BrandGlyph.facebook, scale: 0.56)) {
            "https://www.facebook.com/sharer/sharer.php?u=\($1)&quote=\($0)"
        },
        .init(name: "LinkedIn", color: Color(hex: 0x0A66C2), glyph: .path(BrandGlyph.linkedIn, scale: 0.48)) { _, link in
            "https://www.linkedin.com/sharing/share-offsite/?url=\(link)"
        },
        .init(name: "Reddit", color: Color(hex: 0xFF4500), glyph: .path(BrandGlyph.reddit, scale: 0.56)) {
            "https://www.reddit.com/submit?url=\($1)&title=\($0)"
        },
        .init(name: "Threads", color: Color(hex: 0x000000), glyph: .path(BrandGlyph.threads, scale: 0.5)) {
            "https://www.threads.net/intent/post?text=\($0)%20\($1)"
        },
        .init(name: "Bluesky", color: Color(hex: 0x1185FE), glyph: .path(BrandGlyph.bluesky, scale: 0.52)) {
            "https://bsky.app/intent/compose?text=\($0)%20\($1)"
        },
        .init(name: "Mastodon", color: Color(hex: 0x6364FF), glyph: .path(BrandGlyph.mastodon, scale: 0.5)) {
            "https://mastodonshare.com/?text=\($0)&url=\($1)"
        },
        .init(name: "WhatsApp", color: Color(hex: 0x25D366), glyph: .path(BrandGlyph.whatsApp, scale: 0.52)) {
            "https://wa.me/?text=\($0)%20\($1)"
        },
        .init(name: "Telegram", color: Color(hex: 0x26A5E4), glyph: .path(BrandGlyph.telegram, scale: 0.56)) {
            "https://t.me/share/url?url=\($1)&text=\($0)"
        },
        .init(name: "Hacker News", color: Color(hex: 0xFF6600), glyph: .text("Y")) {
            "https://news.ycombinator.com/submitlink?u=\($1)&t=\($0)"
        },
        .init(name: "Email", color: Color(hex: 0x8E8E93), glyph: .symbol("envelope.fill")) {
            "mailto:?subject=\($0)&body=\($1)"
        },
    ]
}

struct ShareView: View {
    @State private var copied = false
    @State private var copyReset: Task<Void, Never>?

    private let columns = Array(repeating: GridItem(.fixed(68), spacing: 8), count: 6)

    var body: some View {
        VStack(spacing: 0) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 64, height: 64)
            Text("Share World Time")
                .font(.system(size: 18, weight: .bold))
                .padding(.top, 8)
            Text("Know someone who juggles time zones? Send them the link.")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .padding(.top, 3)

            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(ShareTarget.all) { target in
                    ShareButton(name: target.name, action: { open(target) }) {
                        Tile(color: target.color, glyph: target.glyph)
                    }
                }
                ShareButton(name: "More", action: showSystemPicker) {
                    Tile(color: Color(hex: 0x5AC8FA), glyph: .symbol("square.and.arrow.up"))
                }
                .background(PickerAnchor())
            }
            .padding(.top, 22)

            HStack(spacing: 8) {
                Text(ShareWindowController.link.absoluteString)
                    .font(.system(size: 12, design: .monospaced))
                    .textSelection(.enabled)
                    .lineLimit(1)
                    .padding(.horizontal, 10)
                    .frame(maxWidth: .infinity, minHeight: 28, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color(nsColor: .textBackgroundColor)))
                    .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color(nsColor: .separatorColor)))
                Button(action: copyLink) {
                    Label(copied ? "Copied" : "Copy Link", systemImage: copied ? "checkmark" : "doc.on.doc")
                        .frame(minWidth: 96)
                }
                .controlSize(.large)
                .keyboardShortcut("c", modifiers: [.command, .shift])
            }
            .padding(.top, 24)
        }
        .padding(.horizontal, 28)
        .padding(.top, 20)
        .padding(.bottom, 24)
        .frame(width: 520)
    }

    private func open(_ target: ShareTarget) {
        let text = Self.encode(ShareWindowController.message)
        let link = Self.encode(ShareWindowController.link.absoluteString)
        guard let url = URL(string: target.url(text, link)) else { return }
        NSWorkspace.shared.open(url)
    }

    private func copyLink() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(ShareWindowController.link.absoluteString, forType: .string)
        copied = true
        copyReset?.cancel()
        copyReset = Task {
            try? await Task.sleep(for: .seconds(2))
            if !Task.isCancelled { copied = false }
        }
    }

    /// The system share sheet, for Messages, AirDrop, Notes and the rest.
    private func showSystemPicker() {
        guard let anchor = PickerAnchor.view else { return }
        let picker = NSSharingServicePicker(items: [ShareWindowController.message, ShareWindowController.link])
        picker.show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .minY)
    }

    /// Percent-encodes for a query value: everything but unreserved characters, so "&", "=" and "+" survive.
    private static func encode(_ s: String) -> String {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        return s.addingPercentEncoding(withAllowedCharacters: allowed) ?? s
    }
}

/// A tile with the network's name under it, raised a little on hover.
private struct ShareButton<Icon: View>: View {
    let name: String
    let action: () -> Void
    @ViewBuilder let icon: () -> Icon
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                icon()
                    .scaleEffect(hovering ? 1.06 : 1)
                    .shadow(color: .black.opacity(hovering ? 0.22 : 0.1), radius: hovering ? 5 : 2, y: hovering ? 3 : 1)
                Text(name)
                    .font(.system(size: 11))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .fixedSize()
            }
            .frame(width: 68)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { h in withAnimation(.easeOut(duration: 0.12)) { hovering = h } }
        .help("Share on \(name)")
        .accessibilityLabel(name == "More" ? "More sharing options" : "Share on \(name)")
    }
}

private struct Tile: View {
    let color: Color
    let glyph: ShareTarget.Glyph
    private let size: CGFloat = 50

    var body: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(color.gradient)
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.white.opacity(0.12)))
            .frame(width: size, height: size)
            .overlay { content }
    }

    @ViewBuilder private var content: some View {
        switch glyph {
        case let .path(d, scale):
            if let image = Self.image(d) {
                Image(nsImage: image).resizable().interpolation(.high).frame(width: size * scale, height: size * scale)
            }
        case let .symbol(name):
            Image(systemName: name).font(.system(size: 22, weight: .semibold)).foregroundStyle(.white)
        case let .text(s):
            Text(s).font(.system(size: 26, weight: .bold)).foregroundStyle(.white)
        }
    }

    @MainActor private static var cache: [String: NSImage] = [:]

    @MainActor private static func image(_ d: String) -> NSImage? {
        if let cached = cache[d] { return cached }
        let svg = ##"<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path fill="#ffffff" d="\##(d)"/></svg>"##
        let image = NSImage(data: Data(svg.utf8))
        cache[d] = image
        return image
    }
}

/// Gives the "More" button an AppKit view to anchor the system share picker to.
private struct PickerAnchor: NSViewRepresentable {
    @MainActor static weak var view: NSView?

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        Self.view = view
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}

private extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255)
    }
}
