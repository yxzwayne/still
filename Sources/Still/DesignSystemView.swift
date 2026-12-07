import AppKit
import SwiftUI
import StillCore

/// A developer gallery, not a separate set of controls or a second theme.
struct DesignSystemView: View {
    private enum Page: String, CaseIterable, Identifiable {
        case components = "Components"
        case chat = "Chat states"
        case settings = "Settings"
        var id: Self { self }
    }

    private enum Appearance: String, CaseIterable, Identifiable {
        case system = "System", light = "Light", dark = "Dark"
        var id: Self { self }
        var scheme: ColorScheme? {
            switch self { case .system: nil; case .light: .light; case .dark: .dark }
        }
    }

    @State private var page = Page.components
    @State private var appearance = Appearance.system
    @State private var chat = ChatSpecimen.conversation
    @State private var settings = SettingsSpecimen.ready
    @State private var revision = 0

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Design System").font(.title2.weight(.semibold)).accessibilityAddTraits(.isHeader)
                    Text("Live controls · sample data only").foregroundStyle(.secondary)
                }
                Spacer(minLength: 14)
                Picker("Section", selection: $page) {
                    ForEach(Page.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                Picker("Appearance", selection: $appearance) {
                    ForEach(Appearance.allCases) { Text($0.rawValue).tag($0) }
                }
                .labelsHidden()
                .fixedSize()
                Button("Reset", systemImage: "arrow.counterclockwise") { revision += 1 }
                    .help("Reset sample interactions")
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 14)

            Divider()

            switch page {
            case .components:
                ComponentLibrary().id(revision)
            case .chat:
                specimenPicker("Chat state", selection: $chat, description: chat.hint)
                ChatSpecimenView(specimen: chat) {
                    settings = .ready
                    page = .settings
                }
                .id("\(chat.rawValue)-\(revision)")
            case .settings:
                specimenPicker("Settings state", selection: $settings, description: settings.hint)
                ScrollView {
                    SettingsSpecimenView(specimen: settings)
                        .id("\(settings.rawValue)-\(revision)")
                        .frame(maxWidth: .infinity)
                        .padding(16)
                }
            }
        }
        .font(StillTypography.minimum)
        .tint(StillPalette.accent)
        .preferredColorScheme(appearance.scheme)
        .frame(minWidth: 800, minHeight: 600)
    }

    private func specimenPicker<T>(_ title: String, selection: Binding<T>, description: String) -> some View
    where T: CaseIterable & Hashable & RawRepresentable, T.RawValue == String {
        HStack(spacing: 12) {
            Picker(title, selection: selection) {
                ForEach(Array(T.allCases), id: \.self) { Text($0.rawValue).tag($0) }
            }
            .fixedSize()
            Text(description).foregroundStyle(.secondary)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 8)
        .background(.bar)
    }
}

enum ChatSpecimen: String, CaseIterable {
    case opening = "Opening chats", empty = "Empty chat", conversation = "Conversation"
    case draft = "Multiline draft", tooLong = "Draft too large", needsServer = "Server not configured"
    case starting = "Starting model", connecting = "Connecting to server", reasoning = "Reasoning"
    case streaming = "Streaming answer", paused = "Reply in another chat", stopped = "Stopped reply"
    case failed = "Failed reply", limited = "Output limit", retrying = "Regenerating"
    case search = "Search matches", titleMatch = "Search by title", noMatches = "Search without matches"
    case storage = "Chats not saving", readFailure = "Chats could not open", longChat = "Long transcript"

    var searchQuery: String? {
        switch self {
        case .search: "checkpoint"
        case .titleMatch: "Release notes"
        case .noMatches: "no such thing"
        default: nil
        }
    }

    var hint: String {
        switch self {
        case .opening: "Opening UI and disabled sidebar; draft input is still available."
        case .empty: "New chat welcome, empty composer and disabled Send."
        case .conversation: "Use Chat actions or right-click a chat for the rename and delete dialogs."
        case .draft: "Edit the AppKit composer, change models or send a sample reply."
        case .tooLong: "The UTF-8 byte limit disables Send."
        case .needsServer: "Open the gallery’s example Settings from the setup prompt."
        case .starting, .connecting, .reasoning, .streaming: "Inspect the live row and Stop button without starting a model."
        case .paused: "Jump to the running reply using the composer notice or sidebar."
        case .stopped, .failed, .limited, .retrying: "Inspect reply actions, status notes, and retry behavior."
        case .search, .titleMatch, .noMatches: "The search field, sidebar excerpts and in-chat navigation are live."
        case .storage, .readFailure: "The recovery banner is simulated; Retry clears the sample issue."
        case .longChat: "Scroll away from the end to see Jump to latest."
        }
    }

    func makeStore() -> ChatStore {
        let store = ChatStore(showcase: true)
        var state = SavedState()
        state.settings.model = "sample-model"
        state.settings.displayName = "Studio model"
        var primary = Conversation()
        primary.title = "Field notes"
        primary.route = .inkling
        primary.messages = [GallerySample.question, GallerySample.answer]
        var secondary = Conversation()
        secondary.title = "Release notes"
        secondary.route = .gemma
        secondary.messages = [Message(role: .user, text: "What belongs in the changelog?"),
                              Message(role: .assistant, text: "Mention the checkpoint recovery fix.", model: "Gemma 4 12B")]
        secondary.updatedAt = .distantPast
        var phase = "Connecting…"
        var busyID: UUID?
        var notice: String?
        var issue: String?

        switch self {
        case .opening:
            store.seedShowcase(state, restored: false)
            return store
        case .empty, .draft, .tooLong, .needsServer, .readFailure:
            primary.title = "New chat"
            primary.messages = []
            if self == .draft {
                primary.draft = "Could you summarize the tradeoffs?\nI’m especially interested in the failure cases."
            } else if self == .tooLong {
                primary.draft = String(repeating: "…", count: 16_001)
            } else if self == .needsServer {
                primary.route = .compatible
                state.settings.model = ""
            } else if self == .readFailure {
                issue = "Your saved chats could not be opened. The sample file is unreadable."
            }
        case .starting, .connecting, .reasoning, .streaming, .paused, .retrying:
            var live = Message(role: .assistant, text: "", status: .streaming, model: "Inkling 2 Mini")
            if self == .starting { phase = "Starting Inkling 2 Mini…" }
            if self == .connecting { primary.route = .compatible; live.model = "Studio model" }
            if self == .reasoning || self == .streaming || self == .paused || self == .retrying {
                live.reasoning = GallerySample.reasoning
                phase = "Reasoning…"
            }
            if self == .streaming || self == .paused || self == .retrying {
                live.text = "## What to keep\n\nStart with the last verified checkpoint. Then recover"
            }
            if self == .paused {
                live.model = "Gemma 4 12B"
                secondary.messages = [secondary.messages[0], live]
                busyID = secondary.id
                primary.draft = "This draft stays in its own chat."
            } else {
                if self != .retrying { primary.messages.removeLast() }
                primary.messages.append(live)
                busyID = primary.id
            }
        case .stopped, .failed, .limited:
            let status: MessageStatus = self == .stopped ? .stopped : self == .failed ? .failed : .complete
            var answer = Message(role: .assistant, text: self == .failed ? "" : "The last checkpoint is intact.",
                                 status: status, model: "Gemma 4 12B")
            answer.note = switch self {
            case .stopped: "Stopped"
            case .failed: "The sample server refused the connection."
            default: "Reply reached the output limit."
            }
            primary.messages = [GallerySample.question, answer]
            if self == .failed { notice = answer.note }
        case .storage:
            issue = "Could not save your chats: the sample volume is read-only."
        case .longChat:
            primary.messages = (1...6).flatMap { index in
                [Message(role: .user, text: "What happened at checkpoint \(index)?"),
                 Message(role: .assistant, text: GallerySample.markdown, model: "Inkling 2 Mini")]
            }
        case .conversation, .search, .titleMatch, .noMatches:
            break
        }
        state.conversations = self == .empty || self == .readFailure ? [primary] : [primary, secondary]
        state.selectedID = self == .titleMatch ? secondary.id : primary.id
        store.seedShowcase(state, error: notice, storageIssue: issue, busyConversation: busyID, phase: phase, replacing: self == .retrying)
        return store
    }
}

private struct ChatSpecimenView: View {
    let specimen: ChatSpecimen
    let openSettings: () -> Void
    @State private var store: ChatStore

    init(specimen: ChatSpecimen, openSettings: @escaping () -> Void) {
        self.specimen = specimen
        self.openSettings = openSettings
        _store = State(initialValue: specimen.makeStore())
    }

    var body: some View {
        ChatWindow(store: store, openShowcaseSettings: openSettings, initialShowcaseSearch: specimen.searchQuery)
            .focusedSceneValue(\.chatCommandStore, store)
    }
}

enum SettingsSpecimen: String, CaseIterable {
    case ready = "Default", configured = "Server configured", checking = "Checking connection"
    case connected = "Connected", unknownModel = "Model ID not found", refused = "Connection failed"
    case runtimeReady = "Model loaded", saving = "Saving", saveError = "Settings validation error"
    case readOnly = "Read-only storage"

    var connectionStatus: String {
        switch self {
        case .connected: "Connected · model found"
        case .unknownModel: "Connected · check the model ID"
        case .refused: "The server did not accept the connection."
        default: ""
        }
    }

    var hint: String { "Uses the real Settings form. Test, Save and Unload are simulated." }

    func makeStore() -> ChatStore {
        let store = ChatStore(showcase: true)
        var state = SavedState()
        if [.configured, .checking, .connected, .unknownModel, .refused, .saveError].contains(self) {
            state.settings.mode = .compatible
            state.settings.displayName = "Studio model"
            state.settings.model = self == .saveError ? "" : "sample-model"
        }
        store.seedShowcase(state, storageIssue: self == .readOnly ? "Sample storage issue" : nil)
        return store
    }
}

private struct SettingsSpecimenView: View {
    let specimen: SettingsSpecimen
    @State private var store: ChatStore

    init(specimen: SettingsSpecimen) {
        self.specimen = specimen
        _store = State(initialValue: specimen.makeStore())
    }

    var body: some View {
        BackendSettingsView(store: store, showcaseState: specimen)
            .background(.background, in: RoundedRectangle(cornerRadius: 12))
            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(.quaternary) }
    }
}
