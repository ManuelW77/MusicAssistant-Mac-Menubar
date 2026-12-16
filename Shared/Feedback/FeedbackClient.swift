import Foundation
import AppKit

public enum FeedbackError: Error, Equatable, Sendable {
    case notConfigured
    case invalidKey                        // 401
    case tooLarge                          // 413
    case invalid(screenshotRelated: Bool)  // 422
    case rateLimited(retryAfter: Int)      // 429
    case server                            // 5xx / sonstiges
    case offline
}

/// Ein Formularfeld der multipart-Anfrage.
public struct FeedbackField: Equatable, Sendable {
    public let name: String
    public let value: String
    public init(_ name: String, _ value: String) {
        self.name = name
        self.value = value
    }
}

/// Sendet Feedback per `POST {baseURL}/api/v1/messages` (multipart/form-data)
/// an den App-Kontakt-Server. Vertrag: app-kontakt/INTEGRATION.md.
public struct FeedbackClient: Sendable {
    public static let maxTextLength = 5000

    private let config: FeedbackConfig
    private let session: URLSession
    private let defaults: UserDefaults

    public init(config: FeedbackConfig = .default, session: URLSession = .shared, defaults: UserDefaults = .standard) {
        self.config = config
        self.session = session
        self.defaults = defaults
    }

    public var isConfigured: Bool { !config.appKey.isEmpty }

    // MARK: - Senden

    /// Höchstens ein automatischer Wiederholversuch, nur bei offline/5xx.
    public func send(text: String, email: String?, screenshotJPEG: Data?) async throws {
        guard isConfigured else { throw FeedbackError.notConfigured }
        let boundary = "Boundary-\(UUID().uuidString)"
        var fields = [FeedbackField("app_key", config.appKey), FeedbackField("text", text)]
        fields.append(FeedbackField("install_id", Self.installID(defaults: defaults)))
        if let email { fields.append(FeedbackField("contact_email", email)) }
        fields += Self.metadataFields()
        let body = Self.buildBody(fields: fields, screenshotJPEG: screenshotJPEG, boundary: boundary)

        var request = URLRequest(url: config.baseURL.appendingPathComponent("api/v1/messages"))
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.httpBody = body

        do {
            try await perform(request)
        } catch let error as FeedbackError where error == .offline || error == .server {
            try await Task.sleep(for: .seconds(2))
            try await perform(request)
        }
    }

    private func perform(_ request: URLRequest) async throws {
        let data: Data, response: URLResponse
        do { (data, response) = try await session.data(for: request) }
        catch { throw FeedbackError.offline }
        guard let http = response as? HTTPURLResponse else { throw FeedbackError.server }
        if let error = Self.mapStatus(http.statusCode, body: data, retryAfterHeader: http.value(forHTTPHeaderField: "Retry-After")) {
            throw error
        }
    }

    // MARK: - Testbare Hilfsfunktionen

    /// Statuscode → Fehler; `nil` bei Erfolg (201).
    public static func mapStatus(_ status: Int, body: Data, retryAfterHeader: String?) -> FeedbackError? {
        switch status {
        case 201: return nil
        case 401: return .invalidKey
        case 413: return .tooLarge
        case 422:
            let code = (try? JSONSerialization.jsonObject(with: body) as? [String: Any])?["error"] as? String
            return .invalid(screenshotRelated: code?.hasPrefix("screenshot_") == true)
        case 429: return .rateLimited(retryAfter: Int(retryAfterHeader ?? "") ?? 600)
        default: return .server
        }
    }

    /// Baut den multipart-Body. Felder mit leerem Wert werden weggelassen.
    public static func buildBody(fields: [FeedbackField], screenshotJPEG: Data?, boundary: String) -> Data {
        var body = Data()
        func append(_ string: String) { body.append(Data(string.utf8)) }
        for field in fields where !field.value.isEmpty {
            append("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(field.name)\"\r\n\r\n\(field.value)\r\n")
        }
        if let screenshotJPEG {
            append("--\(boundary)\r\nContent-Disposition: form-data; name=\"screenshot\"; filename=\"screenshot.jpg\"\r\nContent-Type: image/jpeg\r\n\r\n")
            body.append(screenshotJPEG)
            append("\r\n")
        }
        append("--\(boundary)--\r\n")
        return body
    }

    /// Zufällige UUID, einmal erzeugt und lokal gespeichert.
    public static func installID(defaults: UserDefaults = .standard) -> String {
        let key = "feedbackInstallID"
        if let existing = defaults.string(forKey: key), !existing.isEmpty { return existing }
        let new = UUID().uuidString
        defaults.set(new, forKey: key)
        return new
    }

    /// Automatisch befüllte Metadaten (Pflicht: platform, app_name, bundle_id, app_version, build).
    public static func metadataFields(bundle: Bundle = .main) -> [FeedbackField] {
        let info = bundle.infoDictionary
        func nonEmpty(_ value: String?, fallback: String) -> String {
            guard let value, !value.isEmpty else { return fallback }
            return value
        }
        return [
            FeedbackField("platform", "macos"),
            FeedbackField("app_name", "MA Menubar"),
            FeedbackField("bundle_id", String(nonEmpty(bundle.bundleIdentifier, fallback: "unknown").prefix(128))),
            FeedbackField("app_version", String(nonEmpty(info?["CFBundleShortVersionString"] as? String, fallback: "0").prefix(32))),
            FeedbackField("build", String(nonEmpty(info?["CFBundleVersion"] as? String, fallback: "0").prefix(32))),
            FeedbackField("os_version", String("macOS \(ProcessInfo.processInfo.operatingSystemVersionString)".prefix(64))),
            FeedbackField("device_model", String(deviceModel().prefix(128))),
            FeedbackField("locale", String(Locale.current.identifier.replacingOccurrences(of: "_", with: "-").prefix(32))),
        ]
    }

    static func deviceModel() -> String {
        var size = 0
        guard sysctlbyname("hw.model", nil, &size, nil, 0) == 0, size > 0 else { return "" }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname("hw.model", &buffer, &size, nil, 0) == 0 else { return "" }
        return String(cString: buffer)
    }

    // MARK: - Bild

    /// JPEG (Faktor 0.8), längste Kante höchstens `maxEdge` px.
    public static func jpegData(from image: NSImage, maxEdge: CGFloat = 1600) -> Data? {
        guard let rep = image.representations.max(by: { $0.pixelsWide < $1.pixelsWide }) else { return nil }
        let pixelW = CGFloat(rep.pixelsWide > 0 ? rep.pixelsWide : Int(image.size.width))
        let pixelH = CGFloat(rep.pixelsHigh > 0 ? rep.pixelsHigh : Int(image.size.height))
        guard pixelW > 0, pixelH > 0 else { return nil }
        let scale = min(1, maxEdge / max(pixelW, pixelH))
        let w = max(1, Int((pixelW * scale).rounded())), h = max(1, Int((pixelH * scale).rounded()))
        guard let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ), let context = NSGraphicsContext(bitmapImageRep: bitmap) else { return nil }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        // JPEG hat keinen Alphakanal: auf Weiß aufsetzen statt Schwarz.
        NSColor.white.setFill()
        NSRect(x: 0, y: 0, width: w, height: h).fill()
        image.draw(in: NSRect(x: 0, y: 0, width: w, height: h), from: .zero, operation: .sourceOver, fraction: 1)
        NSGraphicsContext.restoreGraphicsState()
        return bitmap.representation(using: .jpeg, properties: [.compressionFactor: 0.8])
    }
}

/// Technische Infos, die nur mit Zustimmung an den Text angehängt werden.
/// Enthält NIE Server-URL, Token oder Player-Namen.
public enum FeedbackTechnicalInfo {
    public static func block(serverVersion: String?, connectionStatus: ConnectionStatus, playerType: String?, language: L10n.Language) -> String {
        let unknown = language == .de ? "unbekannt" : "unknown"
        let status: String
        switch connectionStatus {
        case .disconnected: status = "disconnected"
        case .connecting: status = "connecting"
        case .connected: status = "connected"
        case .reconnecting: status = "reconnecting"
        case .error: status = "error"
        }
        return """
        --
        MA server version: \(serverVersion ?? unknown)
        Connection: \(status)
        Selected player type: \(playerType ?? unknown)
        """
    }

    /// Hängt den Block an den Text; kürzt den Nutzertext, falls die Gesamtlänge 5000 überschreitet.
    public static func combine(text: String, block: String?) -> String {
        guard let block else { return text }
        let suffix = "\n\n" + block
        let limit = FeedbackClient.maxTextLength
        if text.count + suffix.count <= limit { return text + suffix }
        return String(text.prefix(max(0, limit - suffix.count))) + suffix
    }
}
