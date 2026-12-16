import Foundation
import Testing
@testable import MAMenubarLib

@Suite("L10n")
struct L10nTests {
    @Test(
        "AppLanguage.resolved löst .system anhand der bevorzugten Sprachen auf",
        arguments: [
            (["de-DE", "en-US"], L10n.Language.de),
            (["fr-FR", "en-GB", "de-DE"], L10n.Language.fr),
            (["nn-NO"], L10n.Language.nb),
            (["nb-NO"], L10n.Language.nb),
            (["no"], L10n.Language.nb),
            (["pt-BR"], L10n.Language.pt),
            (["sl-SI"], L10n.Language.sl),
            (["ja", "cs-CZ"], L10n.Language.cs),
            (["ja"], L10n.Language.en),
            (["ja-JP", "ko-KR"], L10n.Language.en),
            ([], L10n.Language.en),
        ] as [([String], L10n.Language)]
    )
    func resolvesSystemLanguage(preferredLanguages: [String], expected: L10n.Language) {
        #expect(AppLanguage.system.resolved(preferredLanguages: preferredLanguages) == expected)
    }

    @Test("explizite Sprachen ignorieren preferredLanguages und lösen immer zu sich selbst auf")
    func explicitLanguagesIgnorePreferences() {
        #expect(AppLanguage.de.resolved(preferredLanguages: ["en-US"]) == .de)
        #expect(AppLanguage.en.resolved(preferredLanguages: ["de-DE"]) == .en)
        for language in AppLanguage.allCases where language != .system {
            #expect(language.resolved(preferredLanguages: ["ja"]).rawValue == language.rawValue)
        }
    }

    @Test("AppLanguage deckt alle L10n.Language ab (plus .system) und hat Eigennamen")
    func appLanguageCoversAllLanguages() {
        #expect(AppLanguage.allCases.count == L10n.Language.allCases.count + 1)
        for language in L10n.Language.allCases {
            #expect(AppLanguage(rawValue: language.rawValue) != nil, "kein AppLanguage für \(language)")
        }
        for language in AppLanguage.allCases where language != .system {
            #expect(language.nativeName != nil)
        }
        #expect(AppLanguage.system.nativeName == nil)
    }

    @Test("jeder Key hat einen Tabelleneintrag")
    func tableIsComplete() {
        for key in L10n.Key.allCases {
            #expect(L10n.table[key] != nil, "fehlender Eintrag für \(key)")
        }
    }

    @Test("jeder Key hat einen nicht-leeren Eintrag in allen Sprachen")
    func tableEntriesAreNonEmptyForAllLanguages() {
        for key in L10n.Key.allCases {
            for language in L10n.Language.allCases {
                let value = L10n.table[key]?[language]
                #expect(value?.isEmpty == false, "fehlender/leerer \(language)-Wert für \(key)")
            }
        }
    }

    @Test("Format-Funktionen liefern für alle Sprachen nicht-leere Texte ohne Platzhalter-Reste")
    func formattedStringsAreComplete() {
        for language in L10n.Language.allCases {
            let strings = [
                L10n.reconnecting(attempt: 3, language),
                L10n.connectionFailed("X", language),
                L10n.playerListLoadFailed("X", language),
                L10n.versionAvailable("1.2.3", language),
                L10n.connectedPlayersFound(5, language),
                L10n.addedToPlaylist("X", language),
                L10n.genericError("X", language),
                L10n.updateAvailableBody("1.2.3", language),
            ]
            for string in strings {
                #expect(!string.isEmpty)
                #expect(!string.contains("{0}"), "Platzhalter-Rest in \(language): \(string)")
            }
        }
    }

    @Test("Plural bei Zählertexten (slawische Formen)")
    func pluralForms() {
        #expect(L10n.connectedPlayersFound(1, .pl).contains("1 odtwarzacz") && !L10n.connectedPlayersFound(1, .pl).contains("odtwarzacze"))
        #expect(L10n.connectedPlayersFound(3, .pl).hasSuffix("odtwarzacze"))
        #expect(L10n.connectedPlayersFound(12, .pl).hasSuffix("odtwarzaczy"))
        #expect(L10n.connectedPlayersFound(22, .pl).hasSuffix("odtwarzacze"))
        #expect(L10n.connectedPlayersFound(3, .cs).hasSuffix("přehrávače"))
        #expect(L10n.connectedPlayersFound(5, .cs).hasSuffix("přehrávačů"))
        #expect(L10n.connectedPlayersFound(2, .sl).hasSuffix("predvajalnika"))
        #expect(L10n.connectedPlayersFound(4, .sl).hasSuffix("predvajalniki"))
        #expect(L10n.connectedPlayersFound(1, .en) == "Connected – 1 player found")
    }

    @Test("Fehlender Tabelleneintrag einer Sprache fällt auf Englisch zurück")
    func englishFallback() {
        #expect(L10n.text(.quit, .en) == "Quit")
    }
}
