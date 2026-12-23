import SwiftUI

struct ContentView: View {
    @EnvironmentObject var state: AppState
    @State private var showSettings = false
    @FocusState private var inputFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider().opacity(0.3)
            transcript
            Divider().opacity(0.3)
            inputBar
        }
        .frame(minWidth: 380, minHeight: 440)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(.white.opacity(0.12), lineWidth: 1)
        )
        .sheet(isPresented: $showSettings) {
            SettingsView().environmentObject(state)
        }
        .onAppear { inputFocused = true }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "eye.slash.fill").foregroundStyle(.secondary)
            Text("Veil").font(.headline)
            Spacer()
            Text(state.provider.rawValue)
                .font(.caption).foregroundStyle(.secondary)
            Button { showSettings = true } label: {
                Image(systemName: "gearshape.fill")
            }.buttonStyle(.plain)
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
    }

    private var transcript: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    if state.messages.isEmpty {
                        Text("Press ⌘⇧Space anywhere, type a question, and I'll read your screen to answer it.")
                            .font(.callout).foregroundStyle(.secondary)
                            .padding(.top, 24)
                    }
                    ForEach(state.messages) { msg in
                        MessageRow(message: msg).id(msg.id)
                    }
                    if state.isWorking {
                        HStack(spacing: 6) {
                            ProgressView().controlSize(.small)
                            Text("Reading screen…").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .onChange(of: state.messages.count) {
                if let last = state.messages.last {
                    withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }
        }
    }

    private var inputBar: some View {
        HStack(spacing: 8) {
            TextField("Ask about what's on screen…", text: $state.question, axis: .vertical)
                .textFieldStyle(.plain)
                .lineLimit(1...4)
                .focused($inputFocused)
                .onSubmit { state.captureAndAsk() }
            Button {
                state.captureAndAsk()
            } label: {
                Image(systemName: "arrow.up.circle.fill").font(.title2)
            }
            .buttonStyle(.plain)
            .disabled(state.isWorking || state.question.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
    }
}

struct MessageRow: View {
    let message: ChatMessage

    var body: some View {
        HStack {
            if message.role == .user { Spacer(minLength: 32) }
            Text(message.text)
                .textSelection(.enabled)
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(background)
                .foregroundStyle(message.role == .error ? .red : .primary)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            if message.role != .user { Spacer(minLength: 32) }
        }
    }

    private var background: some ShapeStyle {
        switch message.role {
        case .user:      return AnyShapeStyle(.blue.opacity(0.25))
        case .assistant: return AnyShapeStyle(.white.opacity(0.08))
        case .error:     return AnyShapeStyle(.red.opacity(0.12))
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Settings").font(.title2.bold())

            Picker("Model provider", selection: Binding(
                get: { state.provider },
                set: { state.provider = $0 }
            )) {
                ForEach(AIProvider.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 6) {
                Text("Claude (Anthropic) API key").font(.caption).foregroundStyle(.secondary)
                SecureField("sk-ant-…", text: $state.claudeKey)
                    .textFieldStyle(.roundedBorder)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("OpenAI API key").font(.caption).foregroundStyle(.secondary)
                SecureField("sk-…", text: $state.openAIKey)
                    .textFieldStyle(.roundedBorder)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("Gemini API key").font(.caption).foregroundStyle(.secondary)
                SecureField("AIza…", text: $state.geminiKey)
                    .textFieldStyle(.roundedBorder)
            }

            Text("Keys are stored in your macOS Keychain. Global hotkey: ⌘⇧Space toggles the window.")
                .font(.caption).foregroundStyle(.secondary)

            HStack {
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 380)
    }
}
