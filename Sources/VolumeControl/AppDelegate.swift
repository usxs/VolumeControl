import AppKit
import ApplicationServices
import AVFoundation
import CoreGraphics
import ServiceManagement

private func displayReconfigurationCallback(display _: CGDirectDisplayID, flags _: CGDisplayChangeSummaryFlags, userInfo: UnsafeMutableRawPointer?) {
    guard let userInfo else { return }
    let app = Unmanaged<AppDelegate>.fromOpaque(userInfo).takeUnretainedValue()
    app.displayReconfigured()
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem!
    let menuHandler = MenuHandler()
    let mediaKeyTapManager = MediaKeyTapManager()
    let keyboardShortcutsManager = KeyboardShortcutsManager()
    let audioOutput = AudioOutput.shared

    private var preferencesWindowController: PreferencesWindowController?
    private var onboardingWindowController: OnboardingWindowController?
    private var audioPlayer: AVAudioPlayer?
    private var reconfigureWorkItem: DispatchWorkItem?
    private(set) var sleepID = 0
    private(set) var reconfigureID = 0

    func applicationDidFinishLaunching(_ notification: Notification) {
        Preferences.registerDefaults()

        setupStatusItem()
        subscribeEventListeners()
        configure()
        audioOutput.onChange = { [weak self] in
            self?.audioDeviceChanged()
        }
        audioOutput.start()
        updateMenusAndKeys()

        CGDisplayRegisterReconfigurationCallback(displayReconfigurationCallback, Unmanaged.passUnretained(self).toOpaque())

        if !Preferences.defaults.bool(for: .appAlreadyLaunched) {
            Preferences.defaults.set(true, for: .appAlreadyLaunched)
            showOnboarding()
        } else if needsAccessibilityPermission {
            showOnboarding()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        CGDisplayRemoveReconfigurationCallback(displayReconfigurationCallback, Unmanaged.passUnretained(self).toOpaque())
        mediaKeyTapManager.stop()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { showPreferences() }
        return true
    }

    private var needsAccessibilityPermission: Bool {
        let mode = KeyboardVolume(rawValue: Preferences.defaults.integer(forKey: PrefKey.keyboardVolume.rawValue)) ?? .media
        guard mode == .media || mode == .both else { return false }
        return !AXIsProcessTrusted()
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.behavior = .removalAllowed
        statusItem.button?.image = NSImage(systemSymbolName: "speaker.wave.2.fill", accessibilityDescription: "VolumeControl")
        statusItem.button?.image?.isTemplate = true
        statusItem.menu = menuHandler.menu
    }

    private func subscribeEventListeners() {
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(self, selector: #selector(workspaceWillSleep), name: NSWorkspace.willSleepNotification, object: nil)
        center.addObserver(self, selector: #selector(workspaceDidWake), name: NSWorkspace.didWakeNotification, object: nil)
        center.addObserver(self, selector: #selector(workspaceDidWake), name: NSWorkspace.screensDidWakeNotification, object: nil)
    }

    @objc private func workspaceWillSleep() {
        sleepID += 1
        mediaKeyTapManager.stop()
    }

    @objc private func workspaceDidWake() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            guard let self else { return }
            self.sleepID = 0
            self.updateMenusAndKeys()
        }
    }

    func displayReconfigured() {
        reconfigureID += 1
        reconfigureWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.configure()
            self?.reconfigureID = 0
        }
        reconfigureWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: work)
    }

    func configure() {
        DisplayManager.shared.configureDisplays()
        DisplayManager.shared.setupOtherDisplays()
        updateAudioTargets()
        updateMenusAndKeys()
    }

    private func audioDeviceChanged() {
        updateAudioTargets()
        updateMenusAndKeys()
    }

    private func updateAudioTargets() {
        let mode = MultiKeyboardVolume(rawValue: Preferences.defaults.integer(forKey: PrefKey.multiKeyboardVolume.rawValue)) ?? .audioDeviceNameMatching
        if mode == .audioDeviceNameMatching {
            DisplayManager.shared.updateAudioControlTargetDisplays(deviceName: audioOutput.defaultOutputDeviceName)
        }
    }

    func updateMenusAndKeys() {
        menuHandler.updateMenus()
        updateStatusItemVisibility()
        keyboardShortcutsManager.updateRegistrations()
        mediaKeyTapManager.updateMediaKeyTap()
    }

    private func updateStatusItemVisibility() {
        statusItem.isVisible = menuHandler.shouldShowStatusItem
    }

    @objc func showPreferences() {
        if preferencesWindowController == nil {
            preferencesWindowController = PreferencesWindowController()
        }
        preferencesWindowController?.refresh()
        preferencesWindowController?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func showOnboarding() {
        if onboardingWindowController == nil {
            onboardingWindowController = OnboardingWindowController()
        }
        onboardingWindowController?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func settingsReset() {
        Preferences.reset()
        DisplayManager.shared.configureDisplays()
        DisplayManager.shared.setupOtherDisplays()
        updateAudioTargets()
        updateMenusAndKeys()
        preferencesWindowController?.refresh()
    }

    func playVolumeChangedSound() {
        let path = "/System/Library/LoginPlugins/BezelServices.loginPlugin/Contents/Resources/volume.aiff"
        guard FileManager.default.fileExists(atPath: path) else { return }
        audioPlayer = try? AVAudioPlayer(contentsOf: URL(fileURLWithPath: path))
        audioPlayer?.play()
    }

    func setStartAtLogin(_ enabled: Bool) throws {
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }

    var startAtLoginEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }
}
