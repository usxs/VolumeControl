import AppKit
import ApplicationServices

final class OnboardingWindowController: NSWindowController {
    private let statusLabel = NSTextField(wrappingLabelWithString: "")

    init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 520, height: 430),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = L10n.t("Welcome to VolumeControl", "欢迎使用 VolumeControl")
        window.isReleasedWhenClosed = false
        super.init(window: window)
        buildContent()
        window.center()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func showWindow(_ sender: Any?) {
        refreshStatus()
        super.showWindow(sender)
        window?.center()
        window?.makeKeyAndOrderFront(sender)
    }

    private func buildContent() {
        guard let content = window?.contentView else { return }
        let icon = NSImageView(image: NSImage(named: NSImage.applicationIconName) ?? NSImage(size: NSSize(width: 96, height: 96)))
        icon.imageScaling = .scaleProportionallyUpOrDown
        icon.translatesAutoresizingMaskIntoConstraints = false
        icon.widthAnchor.constraint(equalToConstant: 88).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 88).isActive = true

        let title = NSTextField(labelWithString: "VolumeControl")
        title.font = .systemFont(ofSize: 24, weight: .semibold)

        let subtitle = NSTextField(wrappingLabelWithString: L10n.t(
            "Control the volume of external displays from the menu bar, media keys, and keyboard shortcuts.",
            "从菜单栏、媒体键和键盘快捷键控制外接显示器音量。"
        ))
        subtitle.font = .systemFont(ofSize: 13)
        subtitle.textColor = .secondaryLabelColor
        subtitle.preferredMaxLayoutWidth = 420

        let steps = NSTextField(wrappingLabelWithString: L10n.t("""
        1. Grant Accessibility access to use the volume media keys.
        2. Choose how volume keys behave in Settings › Keyboard.
        3. The menu bar icon shows a volume symbol. Click it to adjust each display.

        Displays must support DDC/CI. Built-in displays and audio devices without DDC volume are not controlled by VolumeControl.
        """, """
        1. 授予“辅助功能”权限以使用音量媒体键。
        2. 在“设置 › 键盘”中选择音量键的行为。
        3. 菜单栏图标会显示音量符号。点击即可调节每台显示器。

        显示器需要支持 DDC/CI。内置显示器和没有 DDC 音量的音频设备不受 VolumeControl 控制。
        """))
        steps.preferredMaxLayoutWidth = 420
        steps.font = .systemFont(ofSize: 12)

        statusLabel.font = .systemFont(ofSize: 12, weight: .medium)
        statusLabel.preferredMaxLayoutWidth = 420

        let permission = NSButton(
            title: L10n.t("Grant Accessibility Access…", "授予“辅助功能”权限…"),
            target: self,
            action: #selector(requestAccessibility)
        )
        let settings = NSButton(
            title: L10n.t("Open Settings…", "打开设置…"),
            target: self,
            action: #selector(openSettings)
        )
        let done = NSButton(
            title: L10n.t("Done", "完成"),
            target: self,
            action: #selector(closeOnboarding)
        )
        done.keyEquivalent = "\r"

        let buttons = NSStackView(views: [permission, settings, done])
        buttons.orientation = .horizontal
        buttons.spacing = 10
        buttons.alignment = .centerY

        let stack = NSStackView(views: [icon, title, subtitle, steps, statusLabel, buttons])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 40),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -40),
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 32),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: content.bottomAnchor, constant: -28),
        ])
    }

    private func refreshStatus() {
        if AXIsProcessTrusted() {
            statusLabel.stringValue = L10n.t("Accessibility access is granted.", "已获得“辅助功能”权限。")
            statusLabel.textColor = .systemGreen
        } else {
            statusLabel.stringValue = L10n.t(
                "Accessibility access is not granted. Media keys will not work until it is enabled.",
                "尚未获得“辅助功能”权限。启用前媒体键将无法使用。"
            )
            statusLabel.textColor = .systemOrange
        }
    }

    @objc private func requestAccessibility() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        AXIsProcessTrustedWithOptions(options)
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
        refreshStatus()
    }

    @objc private func openSettings() {
        (NSApp.delegate as? AppDelegate)?.showPreferences()
        close()
    }

    @objc private func closeOnboarding() {
        close()
    }
}
