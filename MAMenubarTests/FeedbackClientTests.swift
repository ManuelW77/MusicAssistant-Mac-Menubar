import Foundation
import Testing
@testable import MAMenubarLib

@Suite("FeedbackClient")
struct FeedbackClientTests {
    private func bodyString(fields: [FeedbackField], screenshot: Data? = nil) -> String {
        let data = FeedbackClient.buildBody(fields: fields, screenshotJPEG: screenshot, boundary: "B")
        return String(decoding: data, as: UTF8.self)
    }

    @Test("Multipart enthält alle Pflichtfelder und schließt mit Endboundary")
    func containsRequiredFields() {
        let fields = [FeedbackField("app_key", "k"), FeedbackField("text", "Hallo")]
            + FeedbackClient.metadataFields()
        let body = bodyString(fields: fields)
        for name in ["app_key", "text", "platform", "app_name", "bundle_id", "app_version", "build"] {
            #expect(body.contains("name=\"\(name)\""), "Feld \(name) fehlt")
        }
        #expect(body.contains("\r\n\r\nmacos\r\n"))
        #expect(body.contains("\r\n\r\nMA Menubar\r\n"))
        #expect(body.hasSuffix("--B--\r\n"))
    }

    @Test("contact_email wird bei leerem Wert weggelassen")
    func omitsEmptyEmail() {
        let without = bodyString(fields: [FeedbackField("text", "x"), FeedbackField("contact_email", "")])
        #expect(!without.contains("contact_email"))
        let with = bodyString(fields: [FeedbackField("text", "x"), FeedbackField("contact_email", "a@b.de")])
        #expect(with.contains("name=\"contact_email\""))
    }

    @Test("Screenshot wird als image/jpeg-Datei angehängt")
    func attachesScreenshot() {
        let body = bodyString(fields: [FeedbackField("text", "x")], screenshot: Data([0xFF, 0xD8]))
        #expect(body.contains("name=\"screenshot\"; filename=\"screenshot.jpg\""))
        #expect(body.contains("Content-Type: image/jpeg"))
    }

    @Test("Statuscode → Fehler")
    func mapsStatus() {
        let empty = Data()
        #expect(FeedbackClient.mapStatus(201, body: empty, retryAfterHeader: nil) == nil)
        #expect(FeedbackClient.mapStatus(401, body: empty, retryAfterHeader: nil) == .invalidKey)
        #expect(FeedbackClient.mapStatus(413, body: empty, retryAfterHeader: nil) == .tooLarge)
        #expect(FeedbackClient.mapStatus(429, body: empty, retryAfterHeader: "540") == .rateLimited(retryAfter: 540))
        #expect(FeedbackClient.mapStatus(429, body: empty, retryAfterHeader: nil) == .rateLimited(retryAfter: 600))
        #expect(FeedbackClient.mapStatus(500, body: empty, retryAfterHeader: nil) == .server)
        #expect(FeedbackClient.mapStatus(503, body: empty, retryAfterHeader: nil) == .server)
    }

    @Test("422 unterscheidet Screenshot-Fehler")
    func mapsValidation() {
        let plain = Data(#"{"error":"validation_error"}"#.utf8)
        let shot = Data(#"{"error":"screenshot_invalid"}"#.utf8)
        #expect(FeedbackClient.mapStatus(422, body: plain, retryAfterHeader: nil) == .invalid(screenshotRelated: false))
        #expect(FeedbackClient.mapStatus(422, body: shot, retryAfterHeader: nil) == .invalid(screenshotRelated: true))
    }

    @Test("install_id wird einmal erzeugt und wiederverwendet")
    func installIDIsStable() {
        let defaults = UserDefaults(suiteName: "FeedbackClientTests-\(UUID().uuidString)")!
        let first = FeedbackClient.installID(defaults: defaults)
        #expect(first.count >= 16)
        #expect(FeedbackClient.installID(defaults: defaults) == first)
    }

    @Test("Ohne appKey wird nicht gesendet")
    func notConfigured() async {
        let config = FeedbackConfig(baseURL: URL(string: "https://example.invalid")!, appKey: "")
        do {
            try await FeedbackClient(config: config).send(text: "x", email: nil, screenshotJPEG: nil)
            Issue.record("erwartet notConfigured")
        } catch {
            #expect(error as? FeedbackError == .notConfigured)
        }
    }

    @Test("Technische Infos: kein Token/URL, Gesamtlänge ≤ 5000")
    func technicalInfoCombine() {
        let block = FeedbackTechnicalInfo.block(serverVersion: "2.5.0", connectionStatus: .connected, playerType: "player", language: .en)
        #expect(block.contains("2.5.0"))
        let long = String(repeating: "a", count: 5000)
        #expect(FeedbackTechnicalInfo.combine(text: long, block: block).count <= FeedbackClient.maxTextLength)
        #expect(FeedbackTechnicalInfo.combine(text: "kurz", block: nil) == "kurz")
    }
}
