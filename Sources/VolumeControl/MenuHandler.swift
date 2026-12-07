import AppKit
import CoreGraphics

class MenuHandler: NSObject {
    let menu = NSMenu()
    private var sliderHandlers: [AnyObject] = []

    var ddcDisplays: [OtherDisplay] {
        DisplayManager.shared.getDdcCapableDisplays()
    }

    var shouldShowStatusItem: Bool {
        let mode = MenuIcon(rawValue: Preferences.defaults.integer(forKey: PrefKey.menuIcon.rawValue)) ?? .show
        switch mode {
        case .hide: return false
        case .show: return true
        case .sliderOnly: return !Preferences.defaults.bool(for: .hideVolume) && !ddcDisplays.isEmpty
        case .externalOnly:
            return DisplayManager.shared.displays.contains { CGDisplayIsBuiltin($0.identifier) == 0 }
        }
    }

    func updateMenus() {
        menu.removeAllItems()
        sliderHandlers.removeAll()
        DisplayManager.shared.sortDisplaysByFriendlyName()
        let displays = ddcDisplays
        let style = MenuItemStyle(rawValue: Preferences.defaults.integer(forKey: PrefKey.menuItemStyle.rawValue)) ?? .icon
        let multi = MultiSliders(rawValue: Preferences.defaults.integer(forKey: PrefKey.multiSliders.rawValue)) ?? .relevant

        if displays.isEmpty {
            let item = NSMenuItem(
                title: L10n.t("No external display with volume control found", "未找到支持音量控制的外接显示器"),
                action: nil,
                keyEquivalent: ""
            )
            item.isEnabled = false
            menu.addItem(item)
        } else if multi == .combine {
            if style != .hide {
                menu.addItem(headerItem(title: L10n.t("All Displays", "所有显示器"), style: style))
            }
            let handler = CombinedSliderHandler(displays: displays)
            sliderHandlers.append(handler)
            let item = NSMenuItem()
            item.view = handler.view
            menu.addItem(item)
        } else {
            let showHeaders = displays.count > 1 && style != .hide
            for (index, display) in displays.enumerated() {
                if showHeaders {
                    menu.addItem(headerItem(title: display.friendlyName, style: style))
                }
                if !Preferences.defaults.bool(for: .hideVolume) {
                    let handler = SliderHandler(display: display, command: .audioSpeakerVolume)
                    display.sliderHandler = handler
                    sliderHandlers.append(handler)
                    let item = NSMenuItem()
                    item.view = handler.view
                    menu.addItem(item)
                }
                if index < displays.count - 1, multi == .separate {
                    menu.addItem(.separator())
                }
            }
        }

        menu.addItem(.separator())
        let settings = NSMenuItem(
            title: L10n.t("Settings…", "设置…"),
            action: #selector(AppDelegate.showPreferences),
            keyEquivalent: ","
        )
        settings.target = NSApp.delegate
        menu.addItem(settings)
        let quit = NSMenuItem(
            title: L10n.t("Quit VolumeControl", "退出 VolumeControl"),
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        quit.target = NSApp
        menu.addItem(quit)
    }

    private func headerItem(title: String, style: MenuItemStyle) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        if style == .icon {
            item.image = NSImage(systemSymbolName: "display", accessibilityDescription: title)
        }
        return item
    }
}
