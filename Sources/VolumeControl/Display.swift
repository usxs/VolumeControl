import CoreGraphics
import Foundation

class Display: Equatable {
    let identifier: CGDirectDisplayID
    let prefsId: String
    var name: String
    let vendor: Int64?
    let model: Int64?
    let serial: Int64?
    let isVirtual: Bool
    let isDummy: Bool

    init(identifier: CGDirectDisplayID, name: String, vendor: Int64?, model: Int64?, serial: Int64?, isVirtual: Bool = false, isDummy: Bool = false) {
        self.identifier = identifier
        self.name = name
        self.vendor = vendor
        self.model = model
        self.serial = serial
        self.isVirtual = isVirtual
        self.isDummy = isDummy
        let compactName = name.filter { !$0.isWhitespace }
        let suffix = isVirtual ? String(serial ?? 9999) : String(identifier)
        self.prefsId = "(\(compactName)\(vendor ?? 0)\(model ?? 0)@\(suffix))"
    }

    static func == (lhs: Display, rhs: Display) -> Bool {
        lhs.identifier == rhs.identifier && lhs.prefsId == rhs.prefsId
    }

    var friendlyName: String {
        get { readPrefAsString(key: .friendlyName).flatMap { $0.isEmpty ? nil : $0 } ?? name }
        set { savePref(newValue, key: .friendlyName) }
    }

    func isBuiltIn() -> Bool {
        CGDisplayIsBuiltin(identifier) != 0
    }

    private func prefKey(_ key: PrefKey, for command: Command?) -> String {
        let commandSuffix = command.map { String(format: "%02X", $0.rawValue) } ?? ""
        return key.rawValue + commandSuffix + prefsId
    }

    func prefExists(key: PrefKey = .value, for command: Command? = nil) -> Bool {
        Preferences.defaults.object(forKey: prefKey(key, for: command)) != nil
    }

    func removePref(key: PrefKey = .value, for command: Command? = nil) {
        Preferences.defaults.removeObject(forKey: prefKey(key, for: command))
    }

    func savePref<T>(_ value: T, key: PrefKey = .value, for command: Command? = nil) {
        Preferences.defaults.set(value, forKey: prefKey(key, for: command))
    }

    func readPrefAsFloat(key: PrefKey = .value, for command: Command? = nil) -> Float {
        Preferences.defaults.float(forKey: prefKey(key, for: command))
    }

    func readPrefAsInt(key: PrefKey = .value, for command: Command? = nil) -> Int {
        Preferences.defaults.integer(forKey: prefKey(key, for: command))
    }

    func readPrefAsBool(key: PrefKey = .value, for command: Command? = nil) -> Bool {
        Preferences.defaults.bool(forKey: prefKey(key, for: command))
    }

    func readPrefAsString(key: PrefKey = .value, for command: Command? = nil) -> String? {
        Preferences.defaults.string(forKey: prefKey(key, for: command))
    }
}
