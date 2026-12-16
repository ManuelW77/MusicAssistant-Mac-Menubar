import Foundation

/// Persistierbare Sprachwahl des Nutzers. `.system` wird nie direkt zur
/// Textauflösung verwendet, sondern über `resolved(preferredLanguages:)` in
/// eine konkrete `L10n.Language` übersetzt. RawValues sind in UserDefaults
/// gespeichert und dürfen sich nicht ändern.
@frozen
public enum AppLanguage: String, CaseIterable, Sendable {
    case system
    case de
    case en
    case cs, da, es, fi, fr, hr, it, nb, nl, pl, pt, sk, sl, sv
}

public extension AppLanguage {
    /// `preferredLanguages` ist injizierbar (Default `Locale.preferredLanguages`),
    /// damit die Fallback-Logik ohne System-Locale-Mocking testbar ist.
    func resolved(preferredLanguages: [String] = Locale.preferredLanguages) -> L10n.Language {
        switch self {
        case .de: return .de
        case .en: return .en
        case .cs: return .cs
        case .da: return .da
        case .es: return .es
        case .fi: return .fi
        case .fr: return .fr
        case .hr: return .hr
        case .it: return .it
        case .nb: return .nb
        case .nl: return .nl
        case .pl: return .pl
        case .pt: return .pt
        case .sk: return .sk
        case .sl: return .sl
        case .sv: return .sv
        case .system:
            for preference in preferredLanguages {
                guard let code = Locale(identifier: preference).language.languageCode?.identifier else { continue }
                if let language = Self.languageForCode(code) { return language }
            }
            return .en
        }
    }

    /// Ordnet einen ISO-639-Sprachcode einer unterstützten Sprache zu
    /// (Norwegisch: "no"/"nn"/"nb" → Bokmål). Unbekannte Codes → `nil`.
    private static func languageForCode(_ code: String) -> L10n.Language? {
        switch code {
        case "no", "nn": return .nb
        default: return L10n.Language(rawValue: code)
        }
    }

    /// Eigenname der Sprache für die Auswahl in den Einstellungen;
    /// `nil` für `.system` (wird übersetzt angezeigt).
    var nativeName: String? {
        switch self {
        case .system: return nil
        case .de: return "Deutsch"
        case .en: return "English"
        case .cs: return "Čeština"
        case .da: return "Dansk"
        case .es: return "Español"
        case .fi: return "Suomi"
        case .fr: return "Français"
        case .hr: return "Hrvatski"
        case .it: return "Italiano"
        case .nb: return "Norsk bokmål"
        case .nl: return "Nederlands"
        case .pl: return "Polski"
        case .pt: return "Português"
        case .sk: return "Slovenčina"
        case .sl: return "Slovenščina"
        case .sv: return "Svenska"
        }
    }
}
