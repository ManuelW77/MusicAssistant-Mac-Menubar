import SwiftUI
import UniformTypeIdentifiers
import MAMenubarLib

/// Feedback-Formular (Text, optional Kontakt-Mail, optional Screenshot,
/// optional technische Infos). Sendet über `FeedbackClient`.
struct FeedbackView: View {
    @Environment(AppState.self) private var appState

    let captureView: () async -> NSImage?
    let onClose: () -> Void

    @State private var text = ""
    @State private var email = ""
    @State private var screenshotImage: NSImage?
    @State private var screenshotData: Data?
    @State private var includeTechInfo = true
    @State private var isCapturing = false
    @State private var attachError: String?
    @State private var state: SendState = .idle

    private enum SendState: Equatable {
        case idle, sending, success
        case failure(String)
    }

    private var trimmedText: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var trimmedEmail: String { email.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var isEmailValid: Bool { trimmedEmail.isEmpty || Self.isValidEmail(trimmedEmail) }
    private var isSending: Bool { state == .sending }
    private var canSend: Bool {
        !trimmedText.isEmpty && trimmedText.count <= FeedbackClient.maxTextLength && isEmailValid && state != .sending && state != .success
    }

    private var techInfoText: String {
        FeedbackTechnicalInfo.block(
            serverVersion: appState.serverInfo?.serverVersion,
            connectionStatus: appState.connectionStatus,
            playerType: appState.selectedPlayer?.type,
            language: .en
        )
    }

    var body: some View {
        Form {
            Section {
                TextEditor(text: $text)
                    .frame(height: 120)
                    .disabled(isSending)
                HStack {
                    Text(appState.t(.feedbackTextLabel))
                    Spacer()
                    Text("\(trimmedText.count)/\(FeedbackClient.maxTextLength)")
                        .monospacedDigit()
                        .foregroundStyle(trimmedText.count > FeedbackClient.maxTextLength ? .red : .secondary)
                }
                .font(.caption)
            }

            Section {
                TextField(appState.t(.feedbackEmailLabel), text: $email, prompt: Text("name@example.org"))
                    .disabled(isSending)
            } footer: {
                if !isEmailValid {
                    Text(appState.t(.feedbackEmailInvalid)).foregroundStyle(.red)
                } else {
                    Text(appState.t(.feedbackEmailHint))
                }
            }

            Section(appState.t(.feedbackScreenshotLabel)) {
                if let screenshotImage {
                    HStack {
                        Image(nsImage: screenshotImage)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 80)
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                        Spacer()
                        Button(appState.t(.feedbackRemoveImage), systemImage: "xmark.circle.fill") {
                            self.screenshotImage = nil
                            screenshotData = nil
                        }
                        .labelStyle(.iconOnly)
                        .buttonStyle(.borderless)
                        .help(appState.t(.feedbackRemoveImage))
                        .disabled(isSending)
                    }
                } else {
                    HStack {
                        Button(appState.t(.feedbackAttachView)) { attachAppView() }
                            .buttonStyle(.glass)
                            .disabled(isCapturing || isSending)
                        Button(appState.t(.feedbackChooseImage)) { chooseImage() }
                            .buttonStyle(.glass)
                            .disabled(isCapturing || isSending)
                        if isCapturing { ProgressView().controlSize(.small) }
                    }
                }
                if let attachError {
                    Text(attachError).font(.caption).foregroundStyle(.red)
                }
            }

            Section {
                Toggle(appState.t(.feedbackAttachTech), isOn: $includeTechInfo)
                    .disabled(isSending)
                DisclosureGroup(appState.t(.feedbackTechDetails)) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(techInfoText)
                            .font(.caption.monospaced())
                            .textSelection(.enabled)
                        Text(appState.t(.feedbackTechNote))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            Section {
                HStack {
                    Button(appState.t(.feedbackSend)) { send() }
                        .buttonStyle(.glassProminent)
                        .disabled(!canSend)
                    if isSending { ProgressView().controlSize(.small) }
                    statusLabel
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private var statusLabel: some View {
        switch state {
        case .success:
            Label(appState.t(.feedbackThanks), systemImage: "checkmark.circle.fill")
                .foregroundStyle(.green)
                .font(.caption)
        case .failure(let message):
            Label(message, systemImage: "xmark.circle.fill")
                .foregroundStyle(.red)
                .font(.caption)
                .fixedSize(horizontal: false, vertical: true)
        default:
            EmptyView()
        }
    }

    // MARK: - Screenshot

    private func attachAppView() {
        isCapturing = true
        attachError = nil
        Task {
            let image = await captureView()
            isCapturing = false
            setScreenshot(image)
        }
    }

    private func chooseImage() {
        attachError = nil
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.png, .jpeg, .heic, .tiff]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        setScreenshot(NSImage(contentsOf: url))
    }

    private func setScreenshot(_ image: NSImage?) {
        guard let image, let data = FeedbackClient.jpegData(from: image) else {
            attachError = appState.t(.feedbackAttachFailed)
            return
        }
        screenshotImage = image
        screenshotData = data
    }

    // MARK: - Senden

    private func send() {
        guard canSend else { return }
        state = .sending
        let message = FeedbackTechnicalInfo.combine(
            text: trimmedText,
            block: includeTechInfo ? techInfoText : nil
        )
        let mail = trimmedEmail.isEmpty ? nil : trimmedEmail
        let data = screenshotData
        let hasScreenshot = data != nil
        Task {
            do {
                try await FeedbackClient().send(text: message, email: mail, screenshotJPEG: data)
                state = .success
                text = ""
                email = ""
                screenshotImage = nil
                screenshotData = nil
                try? await Task.sleep(for: .milliseconds(1500))
                onClose()
            } catch let error as FeedbackError {
                state = .failure(errorMessage(error, hasScreenshot: hasScreenshot))
            } catch {
                state = .failure(appState.t(.feedbackErrorFailed))
            }
        }
    }

    private func errorMessage(_ error: FeedbackError, hasScreenshot: Bool) -> String {
        let hint = appState.t(.feedbackErrorScreenshotHint)
        switch error {
        case .notConfigured, .invalidKey:
            return appState.t(.feedbackErrorUnavailable)
        case .rateLimited:
            return appState.t(.feedbackErrorRateLimited)
        case .tooLarge:
            return appState.t(.feedbackErrorTooLarge) + (hasScreenshot ? " " + hint : "")
        case .invalid(let screenshotRelated):
            return appState.t(.feedbackErrorInvalid) + (screenshotRelated && hasScreenshot ? " " + hint : "")
        case .server, .offline:
            return appState.t(.feedbackErrorFailed)
        }
    }

    static func isValidEmail(_ value: String) -> Bool {
        value.count <= 254 && value.range(of: #"^[^@\s]+@[^@\s]+\.[^@\s]+$"#, options: .regularExpression) != nil
    }
}
