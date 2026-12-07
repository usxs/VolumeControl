import AppKit
import Foundation
import os.log
import PrivateAPI

class OtherDisplay: Display {
    var ddc: IntelDDC?
    var arm64avService: IOAVService?
    var useArm64DDC = false
    var isDiscouraged = false
    var sliderHandler: SliderHandler?

    private var writeDDCQueue: [Command: UInt16] = [:]
    private let ddcLock = NSLock()

    override init(identifier: CGDirectDisplayID, name: String, vendor: Int64?, model: Int64?, serial: Int64?, isVirtual: Bool, isDummy: Bool) {
        super.init(identifier: identifier, name: name, vendor: vendor, model: model, serial: serial, isVirtual: isVirtual, isDummy: isDummy)
        if !isVirtual && !isDummy && !Arm64DDC.isArm64 {
            ddc = IntelDDC(for: identifier)
        }
    }

    var pollingCount: Int {
        switch PollingMode(rawValue: readPrefAsInt(key: .pollingMode)) ?? .normal {
        case .none: return 0
        case .minimal: return 1
        case .normal: return 5
        case .heavy: return 20
        case .custom: return max(0, readPrefAsInt(key: .pollingCount))
        }
    }

    var pollingMode: PollingMode {
        get { PollingMode(rawValue: readPrefAsInt(key: .pollingMode)) ?? .normal }
        set { savePref(newValue.rawValue, key: .pollingMode) }
    }

    var isDdcAvailable: Bool {
        arm64avService != nil || ddc != nil
    }

    var isSw: Bool {
        readPrefAsBool(key: .forceSw) || !isDdcAvailable
    }

    var isMuted: Bool {
        readPrefAsBool(key: .value, for: .audioMuteScreenBlank)
    }

    var volume: Float {
        readPrefAsFloat(key: .value, for: .audioSpeakerVolume)
    }

    var maxDDCVolume: Int {
        let override = readPrefAsInt(key: .maxDDCOverride, for: .audioSpeakerVolume)
        if override > 0 { return override }
        let saved = readPrefAsInt(key: .maxDDC, for: .audioSpeakerVolume)
        return saved > 0 ? saved : 100
    }

    func setup() {
        setupCurrentAndMaxValues(command: .audioSpeakerVolume, firstrun: true)
        setupMuteUnMute()
        restoreDDCSettingsToDisplay(command: .audioSpeakerVolume)
    }

    func processCurrentDDCValue(isReadFromDisplay: Bool, command: Command, firstrun: Bool, currentDDCValue: UInt16) {
        guard command == .audioSpeakerVolume else { return }
        let maxValue = maxDDCVolume
        guard maxValue > 0 else { return }
        let value = convDDCToValue(currentDDCValue, command: command, maxValue: UInt16(clamping: maxValue))
        savePref(value, key: .value, for: command)
        if firstrun {
            sliderHandler?.setValue(value)
        }
    }

    func getDDCValueFromPrefs(command: Command) -> UInt16 {
        convValueToDDC(readPrefAsFloat(key: .value, for: command), command: command, maxValue: UInt16(clamping: maxDDCVolume))
    }

    func restoreDDCSettingsToDisplay(command: Command) {
        guard command == .audioSpeakerVolume else { return }
        guard isDdcAvailable, readPrefAsBool(key: .isTouched, for: command) else { return }
        guard !readPrefAsBool(key: .unavailableDDC, for: command) else { return }

        let startupAction = StartupAction(rawValue: Preferences.defaults.integer(forKey: PrefKey.startupAction.rawValue)) ?? .write
        if startupAction == .write {
            writeDDCValues([command: getDDCValueFromPrefs(command: command)])
        }
        if readPrefAsBool(key: .enableMuteUnmute), isMuted {
            writeDDCValues([.audioMuteScreenBlank: 1])
        }
    }

    func setupCurrentAndMaxValues(command: Command, firstrun: Bool) {
        guard command == .audioSpeakerVolume else { return }
        guard isDdcAvailable else { return }

        var maxValue: UInt16 = 100
        var currentValue: UInt16?
        let startupAction = StartupAction(rawValue: Preferences.defaults.integer(forKey: PrefKey.startupAction.rawValue)) ?? .write

        if startupAction == .read, pollingCount > 0, let read = readDDCValues(command: command) {
            currentValue = read.current
            maxValue = max(1, read.max)
            savePref(Int(maxValue), key: .maxDDC, for: command)
        } else {
            let savedMax = readPrefAsInt(key: .maxDDC, for: command)
            if savedMax > 0 { maxValue = UInt16(clamping: savedMax) }
        }

        let override = readPrefAsInt(key: .maxDDCOverride, for: command)
        if override > 0 { maxValue = UInt16(clamping: override) }
        if readPrefAsInt(key: .maxDDC, for: command) == 0 {
            savePref(Int(maxValue), key: .maxDDC, for: command)
        }

        if let currentValue {
            processCurrentDDCValue(isReadFromDisplay: true, command: command, firstrun: firstrun, currentDDCValue: currentValue)
        } else if !prefExists(key: .value, for: command) {
            savePref(Float(currentValue ?? maxValue / 8) / Float(maxValue), key: .value, for: command)
        }
    }

    func setupMuteUnMute() {
        guard readPrefAsBool(key: .enableMuteUnmute), isDdcAvailable else { return }
        let startupAction = StartupAction(rawValue: Preferences.defaults.integer(forKey: PrefKey.startupAction.rawValue)) ?? .write
        if startupAction == .read, pollingCount > 0, let read = readDDCValues(command: .audioMuteScreenBlank) {
            savePref(read.current > 0, key: .value, for: .audioMuteScreenBlank)
        }
    }

    func setupSliderCurrentValue(command: Command) -> Float {
        guard command == .audioSpeakerVolume else { return 0 }
        if isMuted, readPrefAsBool(key: .enableMuteUnmute) { return 0 }
        return readPrefAsFloat(key: .value, for: command)
    }

    func stepVolume(isUp: Bool, isSmallIncrement: Bool) {
        guard !readPrefAsBool(key: .unavailableDDC, for: .audioSpeakerVolume) else {
            OSDUtils.showOsdVolumeDisabled(displayID: identifier)
            return
        }
        guard isDdcAvailable else { return }

        var newValue = calcNewValue(isUp: isUp, isSmallIncrement: isSmallIncrement)
        let enableMute = readPrefAsBool(key: .enableMuteUnmute)
        newValue = max(0, min(1, newValue))

        if enableMute {
            if newValue == 0, !isMuted {
                writeDDCValues([.audioMuteScreenBlank: 1])
                savePref(true, key: .value, for: .audioMuteScreenBlank)
            } else if newValue > 0, isMuted {
                writeDDCValues([.audioMuteScreenBlank: 2])
                savePref(false, key: .value, for: .audioMuteScreenBlank)
            }
        }

        if !isMuted || !enableMute {
            let ddcValue = convValueToDDC(newValue, command: .audioSpeakerVolume, maxValue: UInt16(clamping: maxDDCVolume))
            writeDDCValues([.audioSpeakerVolume: ddcValue])
        }

        savePref(newValue, key: .value, for: .audioSpeakerVolume)
        savePref(true, key: .isTouched, for: .audioSpeakerVolume)
        if !readPrefAsBool(key: .hideOsd) {
            OSDUtils.showOsd(displayID: identifier, command: .audioSpeakerVolume, value: newValue, maxValue: 1)
        }
        sliderHandler?.setValue(newValue)
    }

    func setVolume(_ value: Float, updateSlider: Bool = true) {
        guard isDdcAvailable else { return }
        guard !readPrefAsBool(key: .unavailableDDC, for: .audioSpeakerVolume) else {
            OSDUtils.showOsdVolumeDisabled(displayID: identifier)
            return
        }
        let newValue = max(0, min(1, value))
        let enableMute = readPrefAsBool(key: .enableMuteUnmute)
        if enableMute {
            if newValue == 0, !isMuted {
                writeDDCValues([.audioMuteScreenBlank: 1])
                savePref(true, key: .value, for: .audioMuteScreenBlank)
            } else if newValue > 0, isMuted {
                writeDDCValues([.audioMuteScreenBlank: 2])
                savePref(false, key: .value, for: .audioMuteScreenBlank)
            }
        }
        if newValue > 0 || !enableMute {
            writeDDCValues([.audioSpeakerVolume: convValueToDDC(newValue, command: .audioSpeakerVolume, maxValue: UInt16(clamping: maxDDCVolume))])
        }
        savePref(newValue, key: .value, for: .audioSpeakerVolume)
        savePref(true, key: .isTouched, for: .audioSpeakerVolume)
        if updateSlider {
            sliderHandler?.setValue(newValue)
        }
    }

    func toggleMute(fromVolumeSlider: Bool = false) {
        guard isDdcAvailable else { return }
        guard !readPrefAsBool(key: .unavailableDDC, for: .audioSpeakerVolume) else {
            OSDUtils.showOsdVolumeDisabled(displayID: identifier)
            return
        }
        let enableMute = readPrefAsBool(key: .enableMuteUnmute)
        let wasMuted = enableMute && isMuted
        var newVolume = readPrefAsFloat(key: .value, for: .audioSpeakerVolume)
        if wasMuted {
            writeDDCValues([.audioMuteScreenBlank: 2])
            savePref(false, key: .value, for: .audioMuteScreenBlank)
            if newVolume == 0 { newVolume = 1.0 / 16.0 }
        } else {
            if enableMute {
                writeDDCValues([.audioMuteScreenBlank: 1])
                savePref(true, key: .value, for: .audioMuteScreenBlank)
            }
            newVolume = 0
        }

        savePref(newVolume, key: .value, for: .audioSpeakerVolume)
        savePref(true, key: .isTouched, for: .audioSpeakerVolume)
        if !enableMute || wasMuted {
            writeDDCValues([.audioSpeakerVolume: convValueToDDC(newVolume, command: .audioSpeakerVolume, maxValue: UInt16(clamping: maxDDCVolume))])
        }
        if !readPrefAsBool(key: .hideOsd) {
            OSDUtils.showOsd(displayID: identifier, command: .audioSpeakerVolume, value: newVolume, maxValue: 1, muted: enableMute && !wasMuted)
        }
        if !fromVolumeSlider {
            sliderHandler?.setValue(newVolume)
        }
    }

    func calcNewValue(isUp: Bool, isSmallIncrement: Bool) -> Float {
        let current = readPrefAsFloat(key: .value, for: .audioSpeakerVolume)
        let step: Float = isSmallIncrement ? 0.01 : 1.0 / Float(OSDUtils.chicletCount)
        var value = current + (isUp ? step : -step)
        if value < step / 2 { value = 0 }
        if value > 1 - step / 2 { value = 1 }
        return max(0, min(1, value))
    }

    func writeDDCValues(_ values: [Command: UInt16]) {
        guard isDdcAvailable else { return }
        ddcLock.lock()
        for (command, value) in values {
            writeDDCQueue[command] = value
        }
        let queued = writeDDCQueue
        writeDDCQueue.removeAll()
        ddcLock.unlock()

        DisplayManager.shared.globalDDCQueue.async { [weak self] in
            guard let self else { return }
            for (command, value) in queued {
                _ = self.writeDDC(command: command, value: value)
            }
        }
    }

    private func writeDDC(command: Command, value: UInt16) -> Bool {
        if let service = arm64avService {
            return Arm64DDC.write(service: service, command: command.rawValue, value: value, writeSleepTime: 10_000, numOfWriteCycles: 1, numOfRetryAttemps: 3, retrySleepTime: 20_000)
        }
        if let ddc {
            return ddc.write(command: command.rawValue, value: value, writeSleepTime: 10_000, numofWriteCycles: 1)
        }
        return false
    }

    func readDDCValues(command: Command) -> (current: UInt16, max: UInt16)? {
        if let service = arm64avService {
            return Arm64DDC.read(service: service, command: command.rawValue, writeSleepTime: 10_000, numOfWriteCycles: 1, readSleepTime: 50_000, numOfRetryAttemps: 3, retrySleepTime: 20_000)
        }
        if let ddc {
            return ddc.read(command: command.rawValue, tries: 2, writeSleepTime: 10_000)
        }
        return nil
    }

    func getRemapControlCodes(command: Command) -> [UInt8] {
        guard let remap = readPrefAsString(key: .remapDDC, for: command)?._trimmedNonEmpty else { return [] }
        var codes: [UInt8] = []
        for part in remap.split(separator: ",") {
            let text = part.trimmingCharacters(in: .whitespacesAndNewlines)
            let value = text.hasPrefix("0x") ? UInt8(text.dropFirst(2), radix: 16) : UInt8(text)
            if let value { codes.append(value) }
        }
        return codes
    }

    func getCurveMultiplier() -> Float {
        switch readPrefAsInt(key: .curveDDC, for: .audioSpeakerVolume) {
        case 1: return 0.6
        case 2: return 0.7
        case 3: return 0.8
        case 4: return 0.9
        case 6: return 1.3
        case 7: return 1.5
        case 8: return 1.7
        case 9: return 1.88
        default: return 1
        }
    }

    func convValueToDDC(_ value: Float, command: Command, maxValue: UInt16) -> UInt16 {
        guard maxValue > 0 else { return 0 }
        let invert = readPrefAsBool(key: .invertDDC, for: command)
        var normalized = max(0, min(1, value))
        if invert { normalized = 1 - normalized }
        let multiplier = getCurveMultiplier()
        if multiplier != 1 { normalized = pow(normalized, multiplier) }
        var minDDC = readPrefAsInt(key: .minDDCOverride, for: command)
        minDDC = max(0, min(Int(maxValue) - 1, minDDC))
        var ddcValue = UInt16((normalized * Float(Int(maxValue) - minDDC)).rounded()) + UInt16(minDDC)
        if command == .audioSpeakerVolume, ddcValue == 0, value > 0 { ddcValue = 1 }
        return ddcValue
    }

    func convDDCToValue(_ value: UInt16, command: Command, maxValue: UInt16) -> Float {
        guard maxValue > 0 else { return 0 }
        var minDDC = readPrefAsInt(key: .minDDCOverride, for: command)
        minDDC = max(0, min(Int(maxValue) - 1, minDDC))
        var normalized = (Float(value) - Float(minDDC)) / Float(max(1, Int(maxValue) - minDDC))
        normalized = max(0, min(1, normalized))
        let multiplier = getCurveMultiplier()
        if multiplier != 1 { normalized = pow(normalized, 1 / multiplier) }
        if readPrefAsBool(key: .invertDDC, for: command) { normalized = 1 - normalized }
        return normalized
    }
}

private extension String {
    var _trimmedNonEmpty: String? {
        let value = trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }
}
