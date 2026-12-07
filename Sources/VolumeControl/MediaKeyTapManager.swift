import AppKit
import ApplicationServices
import Foundation

class MediaKeyTapManager: NSObject, MediaKeyTapDelegate {
    private var mediaKeyTap: MediaKeyTap?
    private var keyRepeatTimers: [MediaKey: Timer] = [:]

    func handle(mediaKey: MediaKey, event: KeyEvent?, modifiers: NSEvent.ModifierFlags?) {
        guard [.volumeUp, .volumeDown, .mute].contains(mediaKey) else { return }
        let isPressed = event?.keyPressed ?? true
        let isRepeat = event?.keyRepeat ?? false
        let isOption = modifiers?.contains(.option) ?? false
        let isShift = modifiers?.contains(.shift) ?? false

        guard (NSApp.delegate as? AppDelegate)?.sleepID == 0,
              (NSApp.delegate as? AppDelegate)?.reconfigureID == 0 else { return }

        if isPressed, isOption, handleOpenPrefPane(mediaKey: mediaKey) {
            return
        }

        var isSmallIncrement = isOption && isShift
        if Preferences.defaults.bool(for: .useFineScaleVolume) {
            isSmallIncrement = !isSmallIncrement
        }

        let oppositeKey: MediaKey? = {
            switch mediaKey {
            case .volumeUp: return .volumeDown
            case .volumeDown: return .volumeUp
            default: return nil
            }
        }()
        if let oppositeKey, let timer = keyRepeatTimers[oppositeKey] {
            timer.invalidate()
            keyRepeatTimers.removeValue(forKey: oppositeKey)
        }

        if mediaKey == .mute {
            if isPressed, !isRepeat {
                sendMute()
            }
            return
        }

        if isPressed {
            if isRepeat { return }
            if keyRepeatTimers[mediaKey] != nil { return }
            stepVolume(isUp: mediaKey == .volumeUp, isSmallIncrement: isSmallIncrement)
            let timer = Timer(fire: Date().addingTimeInterval(0.35), interval: 0.06, repeats: true) { [weak self] timer in
                guard let self, timer.isValid else { return }
                self.stepVolume(isUp: mediaKey == .volumeUp, isSmallIncrement: isSmallIncrement)
            }
            RunLoop.main.add(timer, forMode: .common)
            keyRepeatTimers[mediaKey] = timer
        } else {
            if let timer = keyRepeatTimers.removeValue(forKey: mediaKey) {
                timer.invalidate()
                (NSApp.delegate as? AppDelegate)?.playVolumeChangedSound()
            }
        }
    }

    private func stepVolume(isUp: Bool, isSmallIncrement: Bool) {
        guard let displays = DisplayManager.shared.getAffectedDisplays(isVolume: true), !displays.isEmpty else {
            OSDUtils.showOsdVolumeDisabled(displayID: CGMainDisplayID())
            return
        }
        for display in displays where !display.readPrefAsBool(key: .isDisabled) {
            display.stepVolume(isUp: isUp, isSmallIncrement: isSmallIncrement)
        }
    }

    private func sendMute() {
        guard let displays = DisplayManager.shared.getAffectedDisplays(isVolume: true), !displays.isEmpty else { return }
        for display in displays where !display.readPrefAsBool(key: .isDisabled) {
            display.toggleMute()
        }
        (NSApp.delegate as? AppDelegate)?.playVolumeChangedSound()
    }

    private func handleOpenPrefPane(mediaKey: MediaKey) -> Bool {
        guard [.volumeUp, .volumeDown, .mute].contains(mediaKey) else { return false }
        if let url = URL(string: "x-apple.systempreferences:com.apple.Sound-Settings.extension") {
            NSWorkspace.shared.open(url)
        }
        return true
    }

    func updateMediaKeyTap() {
        stop()
        let mode = KeyboardVolume(rawValue: Preferences.defaults.integer(forKey: PrefKey.keyboardVolume.rawValue)) ?? .media
        guard mode == .media || mode == .both else { return }
        guard checkAccessibility(prompt: false) else { return }

        let multi = MultiKeyboardVolume(rawValue: Preferences.defaults.integer(forKey: PrefKey.multiKeyboardVolume.rawValue)) ?? .audioDeviceNameMatching
        if let app = NSApp.delegate as? AppDelegate {
            if app.audioOutput.canSetVirtualMainVolume, multi != .audioDeviceNameMatching {
                return
            }
            if multi == .audioDeviceNameMatching {
                let count = DisplayManager.shared.updateAudioControlTargetDisplays(deviceName: app.audioOutput.defaultOutputDeviceName)
                if count == 0 { return }
            }
        }

        let tap = MediaKeyTap(delegate: self, on: .keyDownAndUp, for: [.volumeUp, .volumeDown, .mute], observeBuiltIn: true)
        tap.start()
        mediaKeyTap = tap
    }

    func stop() {
        mediaKeyTap?.stop()
        mediaKeyTap = nil
        keyRepeatTimers.values.forEach { $0.invalidate() }
        keyRepeatTimers.removeAll()
    }

    @discardableResult
    func checkAccessibility(prompt: Bool) -> Bool {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: prompt] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }
}
