import Foundation

/// Minimal in-app localization. The app follows the system language at launch.
enum L10n {
    static var isChinese: Bool {
        Locale.preferredLanguages.first?.lowercased().hasPrefix("zh") == true
    }

    static func t(_ english: String, _ chinese: String) -> String {
        isChinese ? chinese : english
    }
}
