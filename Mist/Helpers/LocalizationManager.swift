//
//  LocalizationManager.swift
//  Mist
//
//  Created by WorkBuddy on 24/12/2026.
//

import Foundation
import SwiftUI

/// Languages supported by Mist.
enum AppLanguage: String, CaseIterable, Identifiable {
    /// Follow the preferred languages reported by macOS.
    case system = "system"
    /// Force English.
    case english = "en"
    /// Force Simplified Chinese.
    case simplifiedChinese = "zh-Hans"

    var id: String {
        rawValue
    }

    /// The localized name shown in settings.
    var displayName: String {
        switch self {
        case .system:
            return L10n.string("Automatic (System Language)")
        case .english:
            return "English"
        case .simplifiedChinese:
            return "简体中文"
        }
    }

    /// The resolved `.lproj` folder name.
    var lprojName: String {
        switch self {
        case .system:
            return LocalizationManager.systemLprojName()
        case .english, .simplifiedChinese:
            return rawValue
        }
    }
}

/// Thread-safe storage for the active localization bundle, readable from any actor.
private final class LocalizationStore: @unchecked Sendable {
    static let shared: LocalizationStore = .init()
    private let lock: NSLock = .init()
    private var currentBundle: Bundle = .main

    func update(_ bundle: Bundle) {
        lock.lock()
        currentBundle = bundle
        lock.unlock()
    }

    func localized(_ key: String) -> String {
        lock.lock()
        let activeBundle: Bundle = currentBundle
        lock.unlock()

        let value: String = activeBundle.localizedString(forKey: key, value: nil, table: nil)

        if value != key {
            return value
        }

        if
            let englishPath: String = Bundle.main.path(forResource: "en", ofType: "lproj"),
            let englishBundle: Bundle = Bundle(path: englishPath) {
            let englishValue: String = englishBundle.localizedString(forKey: key, value: nil, table: nil)

            if englishValue != key {
                return englishValue
            }
        }

        return key
    }
}

/// Manages UI localization, automatic system language detection and runtime refresh.
@MainActor
final class LocalizationManager: ObservableObject {
    /// Shared localization controller used by the app.
    static let shared: LocalizationManager = .init()

    /// The user selected language, persisted in user defaults.
    @AppStorage("appLanguage")
    var language: AppLanguage = .system {
        didSet {
            refresh()
        }
    }

    /// The currently active resource bundle.
    @Published private(set) var bundle: Bundle = .main
    /// Incremented whenever the active language changes, to rebuild SwiftUI views.
    @Published private(set) var revision: UUID = .init()

    private init() {
        refresh()
        NotificationCenter.default.addObserver(
            forName: NSLocale.currentLocaleDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.refresh()
            }
        }
    }

    /// Preferred languages reported by macOS, with the explicit `AppleLanguages` override first.
    nonisolated static func preferredSystemLanguages() -> [String] {
        var languages: [String] = Locale.preferredLanguages

        if let override: [String] = UserDefaults.standard.array(forKey: "AppleLanguages") as? [String] {
            languages = override + languages.filter { !override.contains($0) }
        }

        return languages
    }

    /// Resolves the supported `.lproj` name from the preferred system languages.
    nonisolated static func systemLprojName() -> String {
        for language in preferredSystemLanguages() {
            let identifier: String = language.lowercased()

            if identifier.hasPrefix("zh") {
                return "zh-Hans"
            }

            if identifier.hasPrefix("en") {
                return "en"
            }
        }

        return "en"
    }

    /// Reloads the resource bundle and notifies SwiftUI to refresh.
    func refresh() {
        let name: String = language.lprojName
        let path: String? = Bundle.main.path(forResource: name, ofType: "lproj")
        let resolved: Bundle = path.flatMap { Bundle(path: $0) } ?? .main
        bundle = resolved
        LocalizationStore.shared.update(resolved)
        revision = .init()
    }
}

/// Convenience accessor for localized strings used across views, models and helpers.
nonisolated enum L10n {
    /// Looks up `key` in the active localization and formats it with `arguments` when provided.
    static func string(_ key: String, _ arguments: CVarArg...) -> String {
        let format: String = LocalizationStore.shared.localized(key)

        guard !arguments.isEmpty else {
            return format
        }

        return substituteArguments(in: format, with: arguments)
    }

    /// Replaces `%@` placeholders without invoking Foundation's Objective-C format interpreter.
    ///
    /// `String(format:arguments:)` treats every `%@` argument as an Objective-C object pointer.
    /// Passing a numeric `CVarArg` (for example `Int` or `UInt64`) therefore crashes with
    /// `EXC_BAD_ACCESS` when Foundation calls `respondsToSelector:` on the integer value.
    /// Formatting arguments as strings here keeps all localized templates safe for numeric callers.
    private static func substituteArguments(in format: String, with arguments: [CVarArg]) -> String {
        var result: String = ""
        var argumentIndex: Int = 0
        var index: String.Index = format.startIndex

        while index < format.endIndex {
            let character: Character = format[index]

            if
                character == "%",
                let nextIndex: String.Index = format.index(index, offsetBy: 1, limitedBy: format.endIndex) {
                let nextCharacter: Character = format[nextIndex]

                if nextCharacter == "%" {
                    result.append("%")
                    index = format.index(after: nextIndex)
                    continue
                }

                if nextCharacter == "@" {
                    if argumentIndex < arguments.count {
                        result.append(String(describing: arguments[argumentIndex]))
                        argumentIndex += 1
                    } else {
                        result.append("%@")
                    }

                    index = format.index(after: nextIndex)
                    continue
                }
            }

            result.append(character)
            index = format.index(after: index)
        }

        return result
    }
}
