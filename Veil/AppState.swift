import SwiftUI
import Combine

/// Shared observable state: settings + a running transcript.
///
/// API keys are persisted in the Keychain (see `KeychainStore`), never
/// in UserDefaults or a committed file. The non-secret provider choice
/// stays in UserDefaults via @AppStorage.
@MainActor
final class AppState: ObservableObject {

    @AppStorage("provider") var providerRaw: String = AIProvider.claude.rawValue

    @Published var claudeKey: String { didSet { KeychainStore.set(claudeKey, for: "claudeKey") } }
    @Published var openAIKey: String { didSet { KeychainStore.set(openAIKey, for: "openAIKey") } }
    @Published var geminiKey: String { didSet { KeychainStore.set(geminiKey, for: "geminiKey") } }

    @Published var question: String = ""
    @Published var messages: [ChatMessage] = []
    @Published var isWorking: Bool = false

    init() {
        // Direct assignment in init does not fire didSet, so loading from
        // the Keychain here won't trigger a redundant write-back.
        claudeKey = KeychainStore.get("claudeKey")
        openAIKey = KeychainStore.get("openAIKey")
        geminiKey = KeychainStore.get("geminiKey")
    }

    var provider: AIProvider {
        get { AIProvider(rawValue: providerRaw) ?? .openAI }
        set { providerRaw = newValue.rawValue }
    }

    var activeKey: String {
        switch provider {
        case .claude: return claudeKey
        case .openAI: return openAIKey
        case .gemini: return geminiKey
        }
    }

    func captureAndAsk() {
        let q = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return }
        question = ""
        messages.append(ChatMessage(role: .user, text: q))
        isWorking = true

        Task {
            do {
                let image = try await ScreenCaptureService.captureActiveDisplay()
                guard let jpeg = ScreenCaptureService.jpegData(from: image) else {
                    throw AIError.badResponse("Failed to encode the screenshot.")
                }
                let service = AIService(provider: provider, apiKey: activeKey)
                let answer = try await service.ask(question: q, imageJPEG: jpeg)
                messages.append(ChatMessage(role: .assistant, text: answer))
            } catch {
                messages.append(ChatMessage(role: .error, text: error.localizedDescription))
            }
            isWorking = false
        }
    }
}

struct ChatMessage: Identifiable {
    enum Role { case user, assistant, error }
    let id = UUID()
    let role: Role
    let text: String
}
