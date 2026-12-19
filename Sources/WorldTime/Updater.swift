import AppKit
import Sparkle

/// App updates through Sparkle. The feed (SUFeedURL) and signing key (SUPublicEDKey) are in Info.plist.
/// Debug builds never update, so a release can't replace a copy you're working on.
@MainActor
final class Updater: NSObject, @preconcurrency SPUStandardUserDriverDelegate {
    static let shared = Updater()

    #if DEBUG
    let isEnabled = false
    #else
    let isEnabled = true
    #endif

    private var controller: SPUStandardUpdaterController!

    private override init() {
        super.init()
        controller = SPUStandardUpdaterController(startingUpdater: isEnabled, updaterDelegate: nil, userDriverDelegate: self)
    }

    var automaticallyChecks: Bool {
        get { controller.updater.automaticallyChecksForUpdates }
        set { controller.updater.automaticallyChecksForUpdates = newValue }
    }

    func checkForUpdates() {
        NSApp.activate(ignoringOtherApps: true)
        guard isEnabled else {
            let alert = NSAlert()
            alert.messageText = "Updates are off in development builds"
            alert.informativeText = "This is a Debug build, so it never installs releases. Rebuild it to get the latest code."
            alert.runModal()
            return
        }
        controller.checkForUpdates(nil)
    }

    // A menu bar app has no Dock icon, so bring it forward when Sparkle shows a scheduled update.
    var supportsGentleScheduledUpdateReminders: Bool { true }

    func standardUserDriverWillHandleShowingUpdate(_ handleShowingUpdate: Bool, forUpdate update: SUAppcastItem,
                                                   state: SPUUserUpdateState) {
        if !state.userInitiated { NSApp.activate(ignoringOtherApps: true) }
    }
}
