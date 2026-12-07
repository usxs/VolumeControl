import AppKit
import CoreGraphics
import Foundation
import PrivateAPI

class DisplayManager {
    static let shared = DisplayManager()

    var displays: [Display] = []
    var audioControlTargetDisplays: [OtherDisplay] = []
    let globalDDCQueue = DispatchQueue(label: "com.volumecontrol.ddc", qos: .userInitiated)

    private init() {}

    func configureDisplays() {
        displays.removeAll()
        let screenNames = Dictionary(uniqueKeysWithValues: NSScreen.screens.compactMap { screen -> (CGDirectDisplayID, String)? in
            guard let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID else { return nil }
            return (id, screen.localizedName)
        })

        var displayCount: UInt32 = 0
        guard CGGetOnlineDisplayList(0, nil, &displayCount) == .success, displayCount > 0 else { return }
        var displayIDs = [CGDirectDisplayID](repeating: 0, count: Int(displayCount))
        guard CGGetOnlineDisplayList(displayCount, &displayIDs, &displayCount) == .success else { return }

        for displayID in displayIDs.prefix(Int(displayCount)) {
            let name = screenNames[displayID] ?? getDisplayNameByID(displayID) ?? "Display \(displayID)"
            let display = OtherDisplay(
                identifier: displayID,
                name: name,
                vendor: Int64(CGDisplayVendorNumber(displayID)),
                model: Int64(CGDisplayModelNumber(displayID)),
                serial: Int64(CGDisplaySerialNumber(displayID)),
                isVirtual: CGDisplayIsBuiltin(displayID) == 0 && !NSScreen.screens.contains(where: { ($0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID) == displayID }),
                isDummy: false
            )
            displays.append(display)
        }

        addDisplayCounterSuffixes()
        updateArm64AVServices()
    }

    func addDisplayCounterSuffixes() {
        var nameCounts: [String: Int] = [:]
        for display in displays {
            let count = nameCounts[display.name, default: 0]
            nameCounts[display.name] = count + 1
            if count > 0 {
                display.name += " (\(count))"
            }
        }
    }

    func updateArm64AVServices() {
        guard Arm64DDC.isArm64 else { return }
        let displayIDs = displays.map(\.identifier)
        let matches = Arm64DDC.getServiceMatches(displayIDs: displayIDs)
        for match in matches {
            guard let display = displays.first(where: { $0.identifier == match.displayID }) as? OtherDisplay else { continue }
            display.arm64avService = match.service
            display.useArm64DDC = true
            display.isDiscouraged = match.discouraged
        }
    }

    func setupOtherDisplays() {
        for display in getOtherDisplays() where display.isDdcAvailable {
            display.setup()
        }
    }

    func restoreOtherDisplays() {
        for display in getOtherDisplays() where display.isDdcAvailable {
            display.restoreDDCSettingsToDisplay(command: .audioSpeakerVolume)
        }
    }

    func getOtherDisplays() -> [OtherDisplay] {
        displays.compactMap { $0 as? OtherDisplay }
    }

    func getDdcCapableDisplays() -> [OtherDisplay] {
        getOtherDisplays().filter { $0.isDdcAvailable && !$0.readPrefAsBool(key: .isDisabled) }
    }

    func getAllDisplays() -> [Display] {
        displays
    }

    func getByDisplayID(_ displayID: CGDirectDisplayID) -> Display? {
        displays.first { $0.identifier == displayID }
    }

    func getCurrentDisplay(byFocus: Bool = false) -> Display? {
        if byFocus, let screen = NSApp.keyWindow?.screen ?? NSScreen.main,
           let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID {
            return getByDisplayID(id)
        }
        let mouseLocation = NSEvent.mouseLocation
        if let screen = NSScreen.screens.first(where: { NSMouseInRect(mouseLocation, $0.frame, false) }),
           let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID {
            return getByDisplayID(id)
        }
        return getByDisplayID(CGMainDisplayID())
    }

    func getAffectedDisplays(isVolume: Bool) -> [OtherDisplay]? {
        let mode = MultiKeyboardVolume(rawValue: Preferences.defaults.integer(forKey: PrefKey.multiKeyboardVolume.rawValue)) ?? .audioDeviceNameMatching
        switch mode {
        case .allScreens:
            return getDdcCapableDisplays()
        case .mouse:
            guard let current = getCurrentDisplay() as? OtherDisplay, current.isDdcAvailable,
                  !current.readPrefAsBool(key: .isDisabled) else { return nil }
            return [current]
        case .audioDeviceNameMatching:
            return audioControlTargetDisplays.filter { !$0.readPrefAsBool(key: .isDisabled) }
        }
    }

    @discardableResult
    func updateAudioControlTargetDisplays(deviceName: String) -> Int {
        audioControlTargetDisplays.removeAll()
        guard !deviceName.isEmpty else { return 0 }
        let normalizedDevice = normalizedName(deviceName)
        for display in getOtherDisplays() {
            let override = display.readPrefAsString(key: .audioDeviceNameOverride) ?? ""
            let compareName = override.isEmpty ? display.name : override
            if normalizedName(compareName) == normalizedDevice {
                audioControlTargetDisplays.append(display)
            }
        }
        return audioControlTargetDisplays.count
    }

    func normalizedName(_ name: String) -> String {
        name.lowercased().filter { $0.isLetter || $0.isNumber }
    }

    func sortDisplaysByFriendlyName() {
        displays.sort { $0.friendlyName.localizedStandardCompare($1.friendlyName) == .orderedAscending }
    }

    func getDisplayNameByID(_ displayID: CGDirectDisplayID) -> String? {
        NSScreen.screens.first { screen in
            (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID) == displayID
        }?.localizedName
    }
}
