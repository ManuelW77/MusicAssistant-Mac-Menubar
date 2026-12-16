import Foundation

/// Konfiguration für das Feedback-Formular (App-Kontakt-Server).
///
/// `appKey` ist kein Geheimnis im engeren Sinn (er steckt in der App und darf
/// ins Repo), nur ein Missbrauchsschutz pro Plattform. Er wird per „Schritt 0“
/// aus `app-kontakt/INTEGRATION.md` geholt (app_name „MA Menubar“, platform
/// `macos`). Solange er leer ist, sendet `FeedbackClient` nichts und liefert
/// `FeedbackError.notConfigured`.
public struct FeedbackConfig: Sendable {
    public var baseURL: URL
    public var appKey: String

    public init(baseURL: URL, appKey: String) {
        self.baseURL = baseURL
        self.appKey = appKey
    }

    public static let `default` = FeedbackConfig(
        baseURL: URL(string: "https://kontakt.manuelw.de")!,
        appKey: "mYfqVLSofxvKwOWYc9sB3ftSWcd2zQCjLFSqLUswIPc" // App-Kontakt, App „MA Menubar“, Label macOS (key_id 5)
    )
}
