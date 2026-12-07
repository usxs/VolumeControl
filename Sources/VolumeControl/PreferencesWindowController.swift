import AppKit
import ServiceManagement

final class PreferencesWindowController: NSWindowController {
    private let general = GeneralPrefsViewController()
    private let menuPrefs = MenuPrefsViewController()
    private let keyboard = KeyboardPrefsViewController()
    private let displays = DisplaysPrefsViewController()
    private let about = AboutPrefsViewController()

    private let sidebar = NSVisualEffectView()
    private let paneContainer = NSView()
    private var sidebarItems: [SidebarItemView] = []
    private var panes: [PreferencesViewController] = []
    private var currentPane: PreferencesViewController?
    private var selectedIndex = 0

    init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 760, height: 560),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = L10n.t("VolumeControl Settings", "VolumeControl 设置")
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 720, height: 500)
        window.tabbingMode = .disallowed
        window.center()
        super.init(window: window)
        panes = [general, menuPrefs, keyboard, displays, about]
        buildLayout()
        selectPane(0)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func buildLayout() {
        guard let content = window?.contentView else { return }

        sidebar.material = .sidebar
        sidebar.blendingMode = .withinWindow
        sidebar.state = .active
        sidebar.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(sidebar)

        paneContainer.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(paneContainer)

        NSLayoutConstraint.activate([
            sidebar.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            sidebar.topAnchor.constraint(equalTo: content.topAnchor),
            sidebar.bottomAnchor.constraint(equalTo: content.bottomAnchor),
            sidebar.widthAnchor.constraint(equalToConstant: 200),
            paneContainer.leadingAnchor.constraint(equalTo: sidebar.trailingAnchor),
            paneContainer.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            paneContainer.topAnchor.constraint(equalTo: content.topAnchor),
            paneContainer.bottomAnchor.constraint(equalTo: content.bottomAnchor),
        ])

        buildSidebar()
    }

    private func buildSidebar() {
        let icon = NSImageView(image: NSImage(named: NSImage.applicationIconName) ?? NSImage())
        icon.imageScaling = .scaleProportionallyUpOrDown
        icon.translatesAutoresizingMaskIntoConstraints = false

        let name = NSTextField(labelWithString: "VolumeControl")
        name.font = .systemFont(ofSize: 14, weight: .semibold)
        name.textColor = .labelColor

        let subtitle = NSTextField(labelWithString: L10n.t("Display volume", "显示器音量"))
        subtitle.font = .systemFont(ofSize: 11)
        subtitle.textColor = .secondaryLabelColor

        let labels = NSStackView(views: [name, subtitle])
        labels.orientation = .vertical
        labels.alignment = .leading
        labels.spacing = 1

        let header = NSStackView(views: [icon, labels])
        header.orientation = .horizontal
        header.alignment = .centerY
        header.spacing = 10

        let items: [(String, String)] = [
            (L10n.t("General", "通用"), "gearshape"),
            (L10n.t("Menu", "菜单栏"), "menubar.rectangle"),
            (L10n.t("Keyboard", "键盘"), "keyboard"),
            (L10n.t("Displays", "显示器"), "display.2"),
            (L10n.t("About", "关于"), "info.circle"),
        ]

        let itemStack = NSStackView()
        itemStack.orientation = .vertical
        itemStack.alignment = .leading
        itemStack.spacing = 3

        for (index, item) in items.enumerated() {
            let row = SidebarItemView(title: item.0, symbol: item.1)
            row.onClick = { [weak self] in self?.selectPane(index) }
            itemStack.addArrangedSubview(row)
            row.widthAnchor.constraint(equalTo: itemStack.widthAnchor).isActive = true
            sidebarItems.append(row)
        }

        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let versionLabel = NSTextField(labelWithString: L10n.t("Version \(version)", "版本 \(version)"))
        versionLabel.font = .systemFont(ofSize: 10)
        versionLabel.textColor = .tertiaryLabelColor
        versionLabel.translatesAutoresizingMaskIntoConstraints = false
        sidebar.addSubview(versionLabel)

        let stack = NSStackView(views: [header, itemStack])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 24
        stack.translatesAutoresizingMaskIntoConstraints = false
        sidebar.addSubview(stack)

        NSLayoutConstraint.activate([
            icon.widthAnchor.constraint(equalToConstant: 40),
            icon.heightAnchor.constraint(equalToConstant: 40),
            stack.leadingAnchor.constraint(equalTo: sidebar.leadingAnchor, constant: 14),
            stack.trailingAnchor.constraint(equalTo: sidebar.trailingAnchor, constant: -14),
            stack.topAnchor.constraint(equalTo: sidebar.topAnchor, constant: 24),
            itemStack.widthAnchor.constraint(equalTo: stack.widthAnchor),
            versionLabel.leadingAnchor.constraint(equalTo: sidebar.leadingAnchor, constant: 24),
            versionLabel.bottomAnchor.constraint(equalTo: sidebar.bottomAnchor, constant: -16),
        ])
    }

    private func selectPane(_ index: Int) {
        guard panes.indices.contains(index) else { return }
        selectedIndex = index
        for (itemIndex, item) in sidebarItems.enumerated() {
            item.isSelected = itemIndex == index
        }

        currentPane?.view.removeFromSuperview()
        let pane = panes[index]
        let paneView = pane.view
        paneView.translatesAutoresizingMaskIntoConstraints = false
        paneContainer.addSubview(paneView)
        NSLayoutConstraint.activate([
            paneView.leadingAnchor.constraint(equalTo: paneContainer.leadingAnchor),
            paneView.trailingAnchor.constraint(equalTo: paneContainer.trailingAnchor),
            paneView.topAnchor.constraint(equalTo: paneContainer.topAnchor),
            paneView.bottomAnchor.constraint(equalTo: paneContainer.bottomAnchor),
        ])
        currentPane = pane
    }

    func refresh() {
        for pane in panes {
            pane.reload()
        }
    }
}

final class GeneralPrefsViewController: PreferencesViewController {
    override func buildForm() {
        form.addSection(L10n.t("Startup", "启动"))
        let login = checkbox(
            L10n.t("Start VolumeControl at login", "登录时启动 VolumeControl"),
            action: #selector(loginChanged(_:))
        )
        login.state = (NSApp.delegate as? AppDelegate)?.startAtLoginEnabled == true ? .on : .off
        form.addRow(L10n.t("Open at login", "登录时打开"), control: login)

        let startup = popup(
            titles: [
                L10n.t("Do nothing", "不操作"),
                L10n.t("Restore saved volume", "恢复保存的音量"),
                L10n.t("Read volume from display", "从显示器读取音量"),
            ],
            tags: [StartupAction.doNothing.rawValue, StartupAction.write.rawValue, StartupAction.read.rawValue],
            action: #selector(startupChanged(_:))
        )
        select(startup, tag: Preferences.defaults.integer(forKey: PrefKey.startupAction.rawValue))
        form.addRow(
            L10n.t("On launch", "启动时"),
            control: startup,
            description: L10n.t(
                "Choose how display volume is initialized when VolumeControl starts.",
                "选择 VolumeControl 启动时如何初始化显示器音量。"
            )
        )

        form.addSection(L10n.t("Accessibility", "辅助功能"))
        form.addNote(L10n.t(
            "Media keys require Accessibility permission. Keyboard shortcuts do not. You can grant access in System Settings › Privacy & Security › Accessibility.",
            "媒体键需要“辅助功能”权限；键盘快捷键不需要。可以在“系统设置 › 隐私与安全性 › 辅助功能”中授权。"
        ))
        let permission = NSButton(
            title: L10n.t("Open Accessibility Settings…", "打开辅助功能设置…"),
            target: self,
            action: #selector(openAccessibility)
        )
        form.addRow(L10n.t("Media keys", "媒体键"), control: permission)

        form.addSection(L10n.t("Reset", "重置"))
        let reset = NSButton(
            title: L10n.t("Reset All Settings…", "重置所有设置…"),
            target: self,
            action: #selector(resetSettings)
        )
        form.addRow(
            "",
            control: reset,
            description: L10n.t(
                "Restores default settings. Display-specific preferences are removed.",
                "恢复默认设置，并移除显示器专属偏好。"
            )
        )
    }

    @objc private func loginChanged(_ sender: NSButton) {
        guard let app = NSApp.delegate as? AppDelegate else { return }
        do {
            try app.setStartAtLogin(sender.state == .on)
        } catch {
            sender.state = sender.state == .on ? .off : .on
            let alert = NSAlert()
            alert.messageText = L10n.t("Could not change login item", "无法更改登录项")
            alert.informativeText = error.localizedDescription
            alert.runModal()
        }
    }

    @objc private func startupChanged(_ sender: NSPopUpButton) {
        Preferences.defaults.set(sender.selectedTag(), for: .startupAction)
    }

    @objc private func openAccessibility() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }

    @objc private func resetSettings() {
        let alert = NSAlert()
        alert.messageText = L10n.t("Reset all settings?", "重置所有设置？")
        alert.informativeText = L10n.t(
            "This removes all VolumeControl preferences, including per-display settings.",
            "这会移除所有 VolumeControl 偏好，包括每台显示器的设置。"
        )
        alert.addButton(withTitle: L10n.t("Reset", "重置"))
        alert.addButton(withTitle: L10n.t("Cancel", "取消"))
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        (NSApp.delegate as? AppDelegate)?.settingsReset()
        reload()
    }
}

final class MenuPrefsViewController: PreferencesViewController {
    override func buildForm() {
        form.addSection(L10n.t("Menu Bar", "菜单栏"))
        let icon = popup(
            titles: [
                L10n.t("Always show", "始终显示"),
                L10n.t("Only with external display", "仅连接外接显示器时"),
                L10n.t("Hide icon", "隐藏图标"),
                L10n.t("Show sliders only", "仅显示滑块"),
            ],
            tags: [MenuIcon.show.rawValue, MenuIcon.externalOnly.rawValue, MenuIcon.hide.rawValue, MenuIcon.sliderOnly.rawValue],
            action: #selector(iconChanged(_:))
        )
        select(icon, tag: Preferences.defaults.integer(forKey: PrefKey.menuIcon.rawValue))
        form.addRow(
            L10n.t("Menu bar icon", "菜单栏图标"),
            control: icon,
            description: L10n.t(
                "The icon shows a volume symbol. Choose when it is visible.",
                "图标显示音量符号。选择其显示时机。"
            )
        )

        let style = popup(
            titles: [
                L10n.t("Display icons", "显示图标"),
                L10n.t("Text only", "仅文字"),
                L10n.t("Hide display names", "隐藏显示器名称"),
            ],
            tags: [MenuItemStyle.icon.rawValue, MenuItemStyle.text.rawValue, MenuItemStyle.hide.rawValue],
            action: #selector(styleChanged(_:))
        )
        select(style, tag: Preferences.defaults.integer(forKey: PrefKey.menuItemStyle.rawValue))
        form.addRow(L10n.t("Display labels", "显示器标签"), control: style)

        let sliders = popup(
            titles: [
                L10n.t("Separate sliders", "独立滑块"),
                L10n.t("Relevant displays", "相关显示器"),
                L10n.t("Combined slider", "合并滑块"),
            ],
            tags: [MultiSliders.separate.rawValue, MultiSliders.relevant.rawValue, MultiSliders.combine.rawValue],
            action: #selector(slidersChanged(_:))
        )
        select(sliders, tag: Preferences.defaults.integer(forKey: PrefKey.multiSliders.rawValue))
        form.addRow(
            L10n.t("Multiple displays", "多显示器"),
            control: sliders,
            description: L10n.t(
                "Choose how sliders for several displays are arranged.",
                "选择多台显示器滑块的排列方式。"
            )
        )

        let show = checkbox(
            L10n.t("Show volume sliders in the menu", "在菜单中显示音量滑块"),
            action: #selector(showVolumeChanged(_:))
        )
        show.state = Preferences.defaults.bool(for: .hideVolume) ? .off : .on
        form.addRow(L10n.t("Volume sliders", "音量滑块"), control: show)

        form.addSection(L10n.t("Slider", "滑块"))
        let percent = checkbox(
            L10n.t("Show percentage next to sliders", "在滑块旁显示百分比"),
            action: #selector(percentChanged(_:))
        )
        percent.state = Preferences.defaults.bool(for: .enableSliderPercent) ? .on : .off
        form.addRow(L10n.t("Percentage", "百分比"), control: percent)
    }

    private func refreshMenus() {
        (NSApp.delegate as? AppDelegate)?.updateMenusAndKeys()
    }

    @objc private func iconChanged(_ sender: NSPopUpButton) {
        Preferences.defaults.set(sender.selectedTag(), for: .menuIcon)
        refreshMenus()
    }

    @objc private func styleChanged(_ sender: NSPopUpButton) {
        Preferences.defaults.set(sender.selectedTag(), for: .menuItemStyle)
        refreshMenus()
    }

    @objc private func slidersChanged(_ sender: NSPopUpButton) {
        Preferences.defaults.set(sender.selectedTag(), for: .multiSliders)
        refreshMenus()
    }

    @objc private func showVolumeChanged(_ sender: NSButton) {
        Preferences.defaults.set(sender.state != .on, for: .hideVolume)
        refreshMenus()
    }

    @objc private func percentChanged(_ sender: NSButton) {
        Preferences.defaults.set(sender.state == .on, for: .enableSliderPercent)
        refreshMenus()
    }
}

final class KeyboardPrefsViewController: PreferencesViewController {
    private let volumeMode = NSPopUpButton()
    private let multiMode = NSPopUpButton()
    private let fine = NSButton()
    private let upRecorder = KeyboardShortcuts.RecorderCocoa(for: KeyboardShortcutsManager.volumeUp)
    private let downRecorder = KeyboardShortcuts.RecorderCocoa(for: KeyboardShortcutsManager.volumeDown)
    private let muteRecorder = KeyboardShortcuts.RecorderCocoa(for: KeyboardShortcutsManager.mute)

    override func buildForm() {
        form.addSection(L10n.t("Media Keys", "媒体键"))
        volumeMode.removeAllItems()
        for (title, tag) in [
            (L10n.t("Use media keys", "使用媒体键"), KeyboardVolume.media.rawValue),
            (L10n.t("Use custom shortcuts", "使用自定义快捷键"), KeyboardVolume.custom.rawValue),
            (L10n.t("Use both", "同时使用"), KeyboardVolume.both.rawValue),
            (L10n.t("Disable volume keys", "停用音量键"), KeyboardVolume.disabled.rawValue),
        ] {
            let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
            item.tag = tag
            volumeMode.menu?.addItem(item)
        }
        volumeMode.target = self
        volumeMode.action = #selector(volumeModeChanged(_:))
        volumeMode.widthAnchor.constraint(equalToConstant: 260).isActive = true
        select(volumeMode, tag: Preferences.defaults.integer(forKey: PrefKey.keyboardVolume.rawValue))
        form.addRow(
            L10n.t("Volume keys", "音量键"),
            control: volumeMode,
            description: L10n.t(
                "Media keys are handled only when macOS does not control the current output volume.",
                "仅当 macOS 未控制当前输出音量时，才由 VolumeControl 处理媒体键。"
            )
        )

        let custom = NSStackView(views: [upRecorder, downRecorder, muteRecorder])
        custom.orientation = .vertical
        custom.alignment = .leading
        custom.spacing = 6
        form.addRow(
            L10n.t("Custom shortcuts", "自定义快捷键"),
            control: custom,
            description: L10n.t(
                "Increase, decrease, and mute. Shortcuts work without Accessibility permission.",
                "增大、减小和静音。快捷键无需“辅助功能”权限。"
            )
        )

        form.addSection(L10n.t("Multiple Displays", "多显示器"))
        multiMode.removeAllItems()
        for (title, tag) in [
            (L10n.t("Display under the mouse", "鼠标所在显示器"), MultiKeyboardVolume.mouse.rawValue),
            (L10n.t("All displays", "所有显示器"), MultiKeyboardVolume.allScreens.rawValue),
            (L10n.t("Displays matching the audio output", "与音频输出匹配的显示器"), MultiKeyboardVolume.audioDeviceNameMatching.rawValue),
        ] {
            let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
            item.tag = tag
            multiMode.menu?.addItem(item)
        }
        multiMode.target = self
        multiMode.action = #selector(multiModeChanged(_:))
        multiMode.widthAnchor.constraint(equalToConstant: 260).isActive = true
        select(multiMode, tag: Preferences.defaults.integer(forKey: PrefKey.multiKeyboardVolume.rawValue))
        form.addRow(L10n.t("Adjust", "调节"), control: multiMode)

        fine.title = L10n.t("Use fine volume steps (1%)", "使用 1% 精细音量步进")
        fine.setButtonType(.switch)
        fine.target = self
        fine.action = #selector(fineChanged(_:))
        fine.state = Preferences.defaults.bool(for: .useFineScaleVolume) ? .on : .off
        form.addRow(L10n.t("Fine steps", "精细调节"), control: fine)
    }

    @objc private func volumeModeChanged(_ sender: NSPopUpButton) {
        Preferences.defaults.set(sender.selectedTag(), for: .keyboardVolume)
        (NSApp.delegate as? AppDelegate)?.updateMenusAndKeys()
    }

    @objc private func multiModeChanged(_ sender: NSPopUpButton) {
        Preferences.defaults.set(sender.selectedTag(), for: .multiKeyboardVolume)
        (NSApp.delegate as? AppDelegate)?.updateMenusAndKeys()
    }

    @objc private func fineChanged(_ sender: NSButton) {
        Preferences.defaults.set(sender.state == .on, for: .useFineScaleVolume)
    }
}

final class DisplaysPrefsViewController: PreferencesViewController, NSTextFieldDelegate {
    private var expanded: Bool {
        Preferences.defaults.bool(for: .showAdvancedSettings)
    }

    override func buildForm() {
        let displays = DisplayManager.shared.getOtherDisplays().filter { $0.isDdcAvailable }
        form.addSection(L10n.t("Displays", "显示器"))
        if displays.isEmpty {
            form.addNote(L10n.t(
                "No external display with DDC/CI volume control was found. Connect a display that supports DDC/CI, then reopen Settings.",
                "未找到支持 DDC/CI 音量控制的外接显示器。请连接支持 DDC/CI 的显示器，然后重新打开设置。"
            ))
            return
        }

        let advanced = checkbox(L10n.t("Show advanced settings", "显示高级设置"), action: #selector(toggleAdvanced(_:)))
        advanced.state = expanded ? .on : .off
        let advancedRow = NSStackView(views: [advanced])
        advancedRow.orientation = .horizontal
        advancedRow.alignment = .centerY
        form.addWide(advancedRow)

        for display in displays {
            addDisplay(display)
        }
    }

    func controlTextDidEndEditing(_ obj: Notification) {
        guard let field = obj.object as? NSTextField else { return }
        switch field.identifier?.rawValue {
        case "displayName": nameChanged(field)
        case "pollingCount": pollingCountChanged(field)
        case "audioName": audioNameChanged(field)
        case "minDDC": minChanged(field)
        case "maxDDC": maxChanged(field)
        case "curveDDC": curveChanged(field)
        case "remapDDC": remapChanged(field)
        default: break
        }
    }

    private func addDisplay(_ display: OtherDisplay) {
        form.addSection(display.friendlyName)
        form.addNote(L10n.t("DDC/CI volume control is available on this display.", "此显示器支持 DDC/CI 音量控制。"))

        let tag = Int(display.identifier)

        let enabled = checkbox(L10n.t("Enable volume control for this display", "启用此显示器的音量控制"), action: #selector(enabledChanged(_:)))
        enabled.tag = tag
        enabled.state = display.readPrefAsBool(key: .isDisabled) ? .off : .on
        form.addRow(L10n.t("Enabled", "启用"), control: enabled)

        let name = NSTextField(string: display.friendlyName)
        name.tag = tag
        name.target = self
        name.action = #selector(nameChanged(_:))
        name.delegate = self
        name.identifier = NSUserInterfaceItemIdentifier("displayName")
        name.widthAnchor.constraint(equalToConstant: 260).isActive = true
        form.addRow(L10n.t("Display name", "显示器名称"), control: name)

        let hideOSD = checkbox(L10n.t("Disable the macOS volume overlay", "禁用 macOS 音量浮层"), action: #selector(hideOSDChanged(_:)))
        hideOSD.tag = tag
        hideOSD.state = display.readPrefAsBool(key: .hideOsd) ? .on : .off
        form.addRow(L10n.t("Volume overlay", "音量浮层"), control: hideOSD)

        let polling = popup(
            titles: [
                L10n.t("None", "无"),
                L10n.t("Minimal", "最少"),
                L10n.t("Normal", "正常"),
                L10n.t("Heavy", "频繁"),
                L10n.t("Custom", "自定义"),
            ],
            tags: [PollingMode.none.rawValue, PollingMode.minimal.rawValue, PollingMode.normal.rawValue, PollingMode.heavy.rawValue, PollingMode.custom.rawValue],
            action: #selector(pollingChanged(_:))
        )
        polling.tag = tag
        select(polling, tag: display.readPrefAsInt(key: .pollingMode))
        form.addRow(
            L10n.t("DDC polling", "DDC 轮询"),
            control: polling,
            description: L10n.t(
                "Polling detects volume changes made with the display's own buttons or remote.",
                "轮询可检测通过显示器按键或遥控器所做的音量更改。"
            )
        )

        let mute = checkbox(L10n.t("Enable mute and unmute", "启用静音和取消静音"), action: #selector(muteChanged(_:)))
        mute.tag = tag
        mute.state = display.readPrefAsBool(key: .enableMuteUnmute) ? .on : .off
        form.addRow(
            L10n.t("Mute", "静音"),
            control: mute,
            description: L10n.t(
                "Uses DDC mute when the display supports it. Muting sets volume to 0.",
                "显示器支持时使用 DDC 静音。静音会将音量设为 0。"
            )
        )

        let audio = NSTextField(string: display.readPrefAsString(key: .audioDeviceNameOverride) ?? "")
        audio.tag = tag
        audio.target = self
        audio.action = #selector(audioNameChanged(_:))
        audio.delegate = self
        audio.placeholderString = AudioOutput.shared.defaultOutputDeviceName
        audio.identifier = NSUserInterfaceItemIdentifier("audioName")
        audio.widthAnchor.constraint(equalToConstant: 260).isActive = true
        form.addRow(
            L10n.t("Audio device match", "音频设备匹配"),
            control: audio,
            description: L10n.t(
                "Optional. Match media keys to the display whose name resembles this audio output.",
                "可选。将媒体键匹配到名称与此音频输出相似的显示器。"
            )
        )

        if expanded {
            addAdvanced(display, tag: tag)
        }

        let reset = NSButton(title: L10n.t("Reset Display Settings…", "重置显示器设置…"), target: self, action: #selector(resetDisplay(_:)))
        reset.tag = tag
        form.addRow("", control: reset)
    }

    private func addAdvanced(_ display: OtherDisplay, tag: Int) {
        if display.pollingMode == .custom {
            let count = NSTextField(string: String(display.pollingCount))
            count.tag = tag
            count.target = self
            count.action = #selector(pollingCountChanged(_:))
            count.delegate = self
            count.identifier = NSUserInterfaceItemIdentifier("pollingCount")
            count.widthAnchor.constraint(equalToConstant: 80).isActive = true
            form.addRow(
                L10n.t("Polling count", "轮询次数"),
                control: count,
                description: L10n.t("Number of polling attempts (0–20).", "轮询次数（0–20）。")
            )
        }

        let minOverride = NSTextField(string: String(display.readPrefAsInt(key: .minDDCOverride, for: .audioSpeakerVolume)))
        minOverride.tag = tag
        minOverride.target = self
        minOverride.action = #selector(minChanged(_:))
        minOverride.delegate = self
        minOverride.identifier = NSUserInterfaceItemIdentifier("minDDC")
        minOverride.widthAnchor.constraint(equalToConstant: 100).isActive = true
        form.addRow(
            L10n.t("Minimum DDC value", "最小 DDC 值"),
            control: minOverride,
            description: L10n.t("0 uses the automatically detected minimum.", "0 表示使用自动检测的最小值。")
        )

        let maxOverride = NSTextField(string: String(display.readPrefAsInt(key: .maxDDCOverride, for: .audioSpeakerVolume)))
        maxOverride.tag = tag
        maxOverride.target = self
        maxOverride.action = #selector(maxChanged(_:))
        maxOverride.delegate = self
        maxOverride.identifier = NSUserInterfaceItemIdentifier("maxDDC")
        maxOverride.widthAnchor.constraint(equalToConstant: 100).isActive = true
        form.addRow(
            L10n.t("Maximum DDC value", "最大 DDC 值"),
            control: maxOverride,
            description: L10n.t("0 uses the automatically detected maximum.", "0 表示使用自动检测的最大值。")
        )

        let curve = NSTextField(string: String(display.readPrefAsInt(key: .curveDDC, for: .audioSpeakerVolume)))
        curve.tag = tag
        curve.target = self
        curve.action = #selector(curveChanged(_:))
        curve.delegate = self
        curve.identifier = NSUserInterfaceItemIdentifier("curveDDC")
        curve.widthAnchor.constraint(equalToConstant: 100).isActive = true
        form.addRow(
            L10n.t("Volume curve", "音量曲线"),
            control: curve,
            description: L10n.t("0 is linear. 1–9 apply a perceptual curve.", "0 为线性，1–9 应用感知曲线。")
        )

        let invert = checkbox(L10n.t("Invert DDC values", "反转 DDC 值"), action: #selector(invertChanged(_:)))
        invert.tag = tag
        invert.state = display.readPrefAsBool(key: .invertDDC, for: .audioSpeakerVolume) ? .on : .off
        form.addRow(L10n.t("Invert", "反转"), control: invert)

        let remap = NSTextField(string: display.readPrefAsString(key: .remapDDC, for: .audioSpeakerVolume) ?? "")
        remap.tag = tag
        remap.target = self
        remap.action = #selector(remapChanged(_:))
        remap.delegate = self
        remap.placeholderString = "e.g. 0x10,0x11"
        remap.identifier = NSUserInterfaceItemIdentifier("remapDDC")
        remap.widthAnchor.constraint(equalToConstant: 260).isActive = true
        form.addRow(
            L10n.t("Remap command", "重映射命令"),
            control: remap,
            description: L10n.t(
                "Optional comma-separated hexadecimal DDC commands.",
                "可选的逗号分隔十六进制 DDC 命令。"
            )
        )
    }

    private func display(for tag: Int) -> OtherDisplay? {
        DisplayManager.shared.getByDisplayID(CGDirectDisplayID(tag)) as? OtherDisplay
    }

    private func refreshMenus() {
        (NSApp.delegate as? AppDelegate)?.updateMenusAndKeys()
    }

    @objc private func toggleAdvanced(_ sender: NSButton) {
        Preferences.defaults.set(sender.state == .on, for: .showAdvancedSettings)
        reload()
    }

    @objc private func enabledChanged(_ sender: NSButton) {
        guard let display = display(for: sender.tag) else { return }
        display.savePref(sender.state != .on, key: .isDisabled)
        refreshMenus()
    }

    @objc private func nameChanged(_ sender: NSTextField) {
        guard let display = display(for: sender.tag) else { return }
        let name = sender.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty {
            display.removePref(key: .friendlyName)
        } else {
            display.savePref(name, key: .friendlyName)
        }
        refreshMenus()
    }

    @objc private func hideOSDChanged(_ sender: NSButton) {
        guard let display = display(for: sender.tag) else { return }
        display.savePref(sender.state == .on, key: .hideOsd)
    }

    @objc private func pollingChanged(_ sender: NSPopUpButton) {
        guard let display = display(for: sender.tag) else { return }
        display.savePref(sender.selectedTag(), key: .pollingMode)
    }

    @objc private func pollingCountChanged(_ sender: NSTextField) {
        guard let display = display(for: sender.tag) else { return }
        display.savePref(max(0, min(20, sender.integerValue)), key: .pollingCount)
    }

    @objc private func muteChanged(_ sender: NSButton) {
        guard let display = display(for: sender.tag) else { return }
        display.savePref(sender.state == .on, key: .enableMuteUnmute)
        if sender.state == .on { display.setupMuteUnMute() }
    }

    @objc private func audioNameChanged(_ sender: NSTextField) {
        guard let display = display(for: sender.tag) else { return }
        let value = sender.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.isEmpty {
            display.removePref(key: .audioDeviceNameOverride)
        } else {
            display.savePref(value, key: .audioDeviceNameOverride)
        }
        refreshMenus()
    }

    @objc private func minChanged(_ sender: NSTextField) {
        guard let display = display(for: sender.tag) else { return }
        display.savePref(max(0, sender.integerValue), key: .minDDCOverride, for: .audioSpeakerVolume)
    }

    @objc private func maxChanged(_ sender: NSTextField) {
        guard let display = display(for: sender.tag) else { return }
        display.savePref(max(0, sender.integerValue), key: .maxDDCOverride, for: .audioSpeakerVolume)
    }

    @objc private func curveChanged(_ sender: NSTextField) {
        guard let display = display(for: sender.tag) else { return }
        display.savePref(max(0, min(9, sender.integerValue)), key: .curveDDC, for: .audioSpeakerVolume)
    }

    @objc private func invertChanged(_ sender: NSButton) {
        guard let display = display(for: sender.tag) else { return }
        display.savePref(sender.state == .on, key: .invertDDC, for: .audioSpeakerVolume)
    }

    @objc private func remapChanged(_ sender: NSTextField) {
        guard let display = display(for: sender.tag) else { return }
        display.savePref(sender.stringValue, key: .remapDDC, for: .audioSpeakerVolume)
    }

    @objc private func resetDisplay(_ sender: NSButton) {
        guard let display = display(for: sender.tag) else { return }
        let alert = NSAlert()
        alert.messageText = L10n.t("Reset settings for \(display.friendlyName)?", "重置“\(display.friendlyName)”的设置？")
        alert.informativeText = L10n.t(
            "Volume and DDC preferences for this display will be removed.",
            "将移除此显示器的音量和 DDC 偏好。"
        )
        alert.addButton(withTitle: L10n.t("Reset", "重置"))
        alert.addButton(withTitle: L10n.t("Cancel", "取消"))
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        for key in [PrefKey.friendlyName, .isDisabled, .forceSw, .hideOsd, .pollingMode, .pollingCount, .enableMuteUnmute, .audioDeviceNameOverride] {
            display.removePref(key: key)
        }
        for key in [PrefKey.value, .isTouched, .unavailableDDC, .minDDCOverride, .maxDDCOverride, .curveDDC, .invertDDC, .remapDDC] {
            display.removePref(key: key, for: .audioSpeakerVolume)
        }
        DisplayManager.shared.setupOtherDisplays()
        refreshMenus()
        reload()
    }
}

final class AboutPrefsViewController: PreferencesViewController {
    override func buildForm() {
        let icon = NSImageView(image: NSImage(named: NSImage.applicationIconName) ?? NSImage())
        icon.imageScaling = .scaleProportionallyUpOrDown
        icon.translatesAutoresizingMaskIntoConstraints = false
        icon.widthAnchor.constraint(equalToConstant: 96).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 96).isActive = true

        let title = NSTextField(labelWithString: "VolumeControl")
        title.font = .systemFont(ofSize: 22, weight: .semibold)
        title.alignment = .center

        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let versionLabel = NSTextField(labelWithString: L10n.t("Version \(version)", "版本 \(version)"))
        versionLabel.textColor = .secondaryLabelColor
        versionLabel.alignment = .center

        let intro = NSTextField(wrappingLabelWithString: L10n.t(
            "A focused menu bar utility for external display volume over DDC/CI. It is a volume-only fork of MonitorControl; thanks to MonitorControl and its contributors for the original project and DDC/OSD work.",
            "一款专注通过 DDC/CI 调节外接显示器音量的菜单栏工具，也是 MonitorControl 的纯音量分支。感谢 MonitorControl 及其贡献者提供的原始项目、DDC 与 OSD 实现。"
        ))
        intro.font = .systemFont(ofSize: 12)
        intro.textColor = .labelColor
        intro.alignment = .center
        intro.preferredMaxLayoutWidth = 420

        let github = NSButton(title: L10n.t("Open Project Page", "打开项目主页"), target: self, action: #selector(openProject))

        let credits = NSTextField(wrappingLabelWithString: L10n.t(
            "Media key handling is based on MediaKeyTap (MIT). Keyboard shortcut recording is based on the KeyboardShortcuts replacement from BetterDisplay.",
            "媒体键处理基于 MediaKeyTap（MIT）。快捷键录制基于 BetterDisplay 的 KeyboardShortcuts 替代实现。"
        ))
        credits.font = .systemFont(ofSize: 10)
        credits.textColor = .tertiaryLabelColor
        credits.alignment = .center
        credits.preferredMaxLayoutWidth = 420

        let content = NSStackView(views: [icon, title, versionLabel, intro, github, credits])
        content.orientation = .vertical
        content.alignment = .centerX
        content.spacing = 12
        content.translatesAutoresizingMaskIntoConstraints = false
        content.setCustomSpacing(20, after: versionLabel)
        content.setCustomSpacing(18, after: intro)
        form.addWide(content)
    }

    @objc private func openProject() {
        NSWorkspace.shared.open(URL(string: "https://github.com/usxs/VolumeControl")!)
    }
}
