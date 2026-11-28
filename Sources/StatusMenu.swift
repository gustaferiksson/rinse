import AppKit
import SwiftUI

@MainActor @Observable
final class MenuHighlight {
    var item: NSUserInterfaceItemIdentifier?
}

@MainActor
final class StatusMenu: NSObject, NSMenuDelegate {
    static let width: CGFloat = 300
    static let badgeSize: CGFloat = 26
    static let enabledItem = NSUserInterfaceItemIdentifier("enabled")

    let menu = NSMenu()
    let highlight = MenuHighlight()
    private let settings: AppSettings
    private let updater: AppUpdater
    private var statusItem: NSStatusItem?

    init(settings: AppSettings, updater: AppUpdater) {
        self.settings = settings
        self.updater = updater
        super.init()
        menu.delegate = self
        menu.autoenablesItems = false
        menu.minimumWidth = Self.width
    }

    func install() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.menu = menu
        statusItem = item
        Task { [settings] in
            for await isEnabled in Observations({ settings.isEnabled }) {
                let image = NSImage(systemSymbolName: isEnabled ? "drop.fill" : "drop", accessibilityDescription: "Rinse")
                image?.isTemplate = true
                item.button?.image = image
            }
        }
        Task { [settings] in
            for await showsIcon in Observations({ settings.showMenuBarIcon }) {
                item.isVisible = showsIcon
            }
        }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        settings.reloadIsEnabled()
        var items = [enabledItem()]
        items.append(.separator())
        if let staged = updater.staged {
            items.append(actionItem("Install Rinse \(staged.version) and Relaunch", #selector(installUpdate)))
        }
        if NSEvent.modifierFlags.contains(.option) {
            let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
            let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
            let info = NSMenuItem(title: "Rinse \(version) (\(build))", action: nil, keyEquivalent: "")
            info.isEnabled = false
            items += [info, .separator()]
        }
        items += [
            actionItem("Rinse Settings…", #selector(openSettings), key: ","),
            actionItem("Quit Rinse", #selector(NSApplication.terminate(_:)), key: "q", target: NSApp),
        ]
        menu.items = items
    }

    func menu(_ menu: NSMenu, willHighlight item: NSMenuItem?) {
        highlight.item = item?.identifier
    }

    func menuDidClose(_ menu: NSMenu) {
        highlight.item = nil
    }

    private func enabledItem() -> NSMenuItem {
        let view = MenuRowHostingView(rootView: EnabledRow(settings: settings, highlight: highlight))
        view.setFrameSize(view.fittingSize)
        let item = NSMenuItem(title: "Clear Formatting", action: #selector(toggleEnabled), keyEquivalent: "")
        item.view = view
        item.identifier = Self.enabledItem
        item.target = self
        return item
    }

    private func actionItem(_ title: String, _ action: Selector, key: String = "", target: AnyObject? = nil) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = target ?? self
        // macOS assigns symbols to items like Settings… and Quit, and 27 shows only some of them; Wi-Fi's menu shows none.
        if #available(macOS 27, *) { item.preferredImageVisibility = .hidden }
        return item
    }

    @objc private func toggleEnabled() {
        settings.isEnabled.toggle()
    }

    @objc private func installUpdate() {
        updater.installAndRelaunch()
    }

    @objc private func openSettings() {
        showSettingsWindow()
    }
}

// Custom menu item views get mouse events but no action; sending it here matches a standard item's click.
private final class MenuRowHostingView<Content: View>: NSHostingView<Content> {
    override func hitTest(_ point: NSPoint) -> NSView? {
        frame.contains(point) ? self : nil
    }

    override func mouseUp(with event: NSEvent) {
        guard let item = enclosingMenuItem, item.isEnabled, let action = item.action else { return }
        NSApp.sendAction(action, to: item.target, from: item)
    }
}
