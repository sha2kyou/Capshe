import AppKit
import Combine
import Sparkle

/// One Sparkle scheduler serves both the menu bar and Settings. Local builds
/// without a release verification key must not start an unsigned update channel.
@MainActor
final class AppUpdater: NSObject, ObservableObject, @MainActor SPUStandardUserDriverDelegate {
    static let shared = AppUpdater(bundle: .main)

    private lazy var controller = SPUStandardUpdaterController(
        startingUpdater: false, updaterDelegate: nil, userDriverDelegate: self
    )
    private weak var checkItem: NSMenuItem?
    @Published private(set) var availableVersion: String? {
        didSet { refreshCheckItem() }
    }
    @Published private(set) var canCheck = false
    @Published private(set) var automaticChecks = false
    @Published private(set) var automaticDownloads = false

    private init?(bundle: Bundle) {
        guard let key = bundle.object(forInfoDictionaryKey: "SUPublicEDKey") as? String,
              Data(base64Encoded: key)?.count == 32 else { return nil }
        super.init()
        let updater = controller.updater
        updater.publisher(for: \.canCheckForUpdates).assign(to: &$canCheck)
        updater.publisher(for: \.automaticallyChecksForUpdates).assign(to: &$automaticChecks)
        updater.publisher(for: \.automaticallyDownloadsUpdates).assign(to: &$automaticDownloads)
    }

    func start() {
        controller.startUpdater()
    }

    func addCheckItem(to menu: NSMenu) {
        // Sparkle validates the menu action as its update session changes.
        let item = menu.addItem(withTitle: L10n.checkForUpdatesMenu,
                                action: #selector(SPUStandardUpdaterController.checkForUpdates(_:)),
                                keyEquivalent: "")
        item.target = controller
        checkItem = item
        refreshCheckItem()
    }

    private func refreshCheckItem() {
        checkItem?.title = availableVersion.map(L10n.updateAvailableMenu) ?? L10n.checkForUpdatesMenu
        let symbol = availableVersion == nil ? "arrow.triangle.2.circlepath" : "arrow.down.circle.fill"
        checkItem?.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
    }

    var supportsGentleScheduledUpdateReminders: Bool { true }

    func standardUserDriverWillHandleShowingUpdate(_ handleShowingUpdate: Bool,
                                                   forUpdate update: SUAppcastItem,
                                                   state: SPUUserUpdateState) {
        if !state.userInitiated { availableVersion = update.displayVersionString }
    }

    func standardUserDriverDidReceiveUserAttention(forUpdate update: SUAppcastItem) {
        availableVersion = nil
    }

    func standardUserDriverWillFinishUpdateSession() {
        availableVersion = nil
    }

    func check() {
        guard controller.updater.canCheckForUpdates else { return }
        controller.checkForUpdates(nil)
    }

    func setAutomaticChecks(_ enabled: Bool) {
        controller.updater.automaticallyChecksForUpdates = enabled
    }

    func setAutomaticDownloads(_ enabled: Bool) {
        controller.updater.automaticallyDownloadsUpdates = enabled
    }
}
