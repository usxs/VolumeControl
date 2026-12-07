import Foundation

enum Command: UInt8, Hashable, CaseIterable {
    case audioSpeakerVolume = 0x62
    case audioMuteScreenBlank = 0x8D

    var displayName: String {
        switch self {
        case .audioSpeakerVolume: return "Volume"
        case .audioMuteScreenBlank: return "Mute"
        }
    }
}

enum PrefKey: String {
    case appAlreadyLaunched
    case buildNumber
    case menuIcon
    case menuItemStyle
    case keyboardVolume
    case hideVolume
    case enableSliderPercent
    case startupAction
    case showAdvancedSettings
    case multiKeyboardVolume
    case useFineScaleVolume
    case multiSliders
    case enableMuteUnmute
    case hideOsd
    case longerDelay
    case pollingMode
    case pollingCount
    case audioDeviceNameOverride
    case isDisabled
    case forceSw
    case friendlyName
    case value
    case isTouched
    case maxDDC
    case minDDCOverride
    case maxDDCOverride
    case curveDDC
    case unavailableDDC
    case invertDDC
    case remapDDC
}

enum StartupAction: Int {
    case doNothing = 0
    case write = 1
    case read = 2
}

enum MultiKeyboardVolume: Int {
    case mouse = 0
    case allScreens = 1
    case audioDeviceNameMatching = 2
}

enum MultiSliders: Int {
    case separate = 0
    case relevant = 1
    case combine = 2
}

enum PollingMode: Int {
    case none = -2
    case minimal = -1
    case normal = 0
    case heavy = 1
    case custom = 2
}

enum MenuIcon: Int {
    case show = 0
    case sliderOnly = 1
    case hide = 2
    case externalOnly = 3
}

enum MenuItemStyle: Int {
    case icon = 0
    case text = 1
    case hide = 2
}

enum KeyboardVolume: Int {
    case media = 0
    case custom = 1
    case both = 2
    case disabled = 3
}

extension UserDefaults {
    func bool(for key: PrefKey) -> Bool {
        bool(forKey: key.rawValue)
    }

    func integer(for key: PrefKey) -> Int {
        integer(forKey: key.rawValue)
    }

    func string(for key: PrefKey) -> String? {
        string(forKey: key.rawValue)
    }

    func set(_ value: Any?, for key: PrefKey) {
        set(value, forKey: key.rawValue)
    }
}

enum Preferences {
    static var defaults: UserDefaults { .standard }

    static func registerDefaults() {
        defaults.register(defaults: [
            PrefKey.menuIcon.rawValue: MenuIcon.show.rawValue,
            PrefKey.menuItemStyle.rawValue: MenuItemStyle.icon.rawValue,
            PrefKey.keyboardVolume.rawValue: KeyboardVolume.media.rawValue,
            PrefKey.multiKeyboardVolume.rawValue: MultiKeyboardVolume.audioDeviceNameMatching.rawValue,
            PrefKey.multiSliders.rawValue: MultiSliders.relevant.rawValue,
            PrefKey.startupAction.rawValue: StartupAction.write.rawValue,
            PrefKey.pollingMode.rawValue: PollingMode.normal.rawValue,
            PrefKey.pollingCount.rawValue: 5,
            PrefKey.enableSliderPercent.rawValue: true,
            PrefKey.useFineScaleVolume.rawValue: false,
        ])
    }

    static func reset() {
        guard let domain = Bundle.main.bundleIdentifier else { return }
        defaults.removePersistentDomain(forName: domain)
        defaults.synchronize()
        registerDefaults()
    }
}
