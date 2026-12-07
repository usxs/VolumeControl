import AppKit
import Foundation

class KeyboardShortcutsManager {
    static let volumeUp = KeyboardShortcuts.Name("volumeUp")
    static let volumeDown = KeyboardShortcuts.Name("volumeDown")
    static let mute = KeyboardShortcuts.Name("mute")

    private var repeatTimer: Timer?

    init() {
        KeyboardShortcuts.onKeyDown(for: Self.volumeUp) { [weak self] in self?.volume(isUp: true, isPressed: true) }
        KeyboardShortcuts.onKeyUp(for: Self.volumeUp) { [weak self] in self?.volume(isUp: true, isPressed: false) }
        KeyboardShortcuts.onKeyDown(for: Self.volumeDown) { [weak self] in self?.volume(isUp: false, isPressed: true) }
        KeyboardShortcuts.onKeyUp(for: Self.volumeDown) { [weak self] in self?.volume(isUp: false, isPressed: false) }
        KeyboardShortcuts.onKeyDown(for: Self.mute) { [weak self] in self?.mutePressed() }
    }

    func updateRegistrations() {
        let mode = KeyboardVolume(rawValue: Preferences.defaults.integer(forKey: PrefKey.keyboardVolume.rawValue)) ?? .media
        if mode == .custom || mode == .both {
            KeyboardShortcuts.enable(Self.volumeUp)
            KeyboardShortcuts.enable(Self.volumeDown)
            KeyboardShortcuts.enable(Self.mute)
        } else {
            KeyboardShortcuts.disable(Self.volumeUp)
            KeyboardShortcuts.disable(Self.volumeDown)
            KeyboardShortcuts.disable(Self.mute)
        }
    }

    func volume(isUp: Bool, isPressed: Bool) {
        if isPressed {
            guard repeatTimer == nil else { return }
            stepVolume(isUp: isUp)
            let timer = Timer(fire: Date().addingTimeInterval(0.35), interval: 0.06, repeats: true) { [weak self] timer in
                guard let self, timer.isValid else { return }
                self.stepVolume(isUp: isUp)
            }
            RunLoop.main.add(timer, forMode: .common)
            repeatTimer = timer
        } else {
            repeatTimer?.invalidate()
            repeatTimer = nil
            (NSApp.delegate as? AppDelegate)?.playVolumeChangedSound()
        }
    }

    private func stepVolume(isUp: Bool) {
        let fine = Preferences.defaults.bool(for: .useFineScaleVolume)
        guard let displays = DisplayManager.shared.getAffectedDisplays(isVolume: true), !displays.isEmpty else { return }
        for display in displays where !display.readPrefAsBool(key: .isDisabled) {
            display.stepVolume(isUp: isUp, isSmallIncrement: fine)
        }
    }

    private func mutePressed() {
        guard let displays = DisplayManager.shared.getAffectedDisplays(isVolume: true), !displays.isEmpty else { return }
        for display in displays where !display.readPrefAsBool(key: .isDisabled) {
            display.toggleMute()
        }
        (NSApp.delegate as? AppDelegate)?.playVolumeChangedSound()
    }
}
