import AppKit
import SwiftUI

enum StillTypography {
    static let minimum = Font.system(size: 13)
}

@main struct StillApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var store = ChatStore()

    init() { UITiming.startLaunch() }

    var body: some Scene {
        Window("Still", id: "main") {
            ChatWindow(store: store)
                .font(StillTypography.minimum)
                .focusedSceneValue(\.chatCommandStore, store)
                .onAppear { delegate.store = store }
                .frame(minWidth: 700, minHeight: 500)
        }
        .defaultSize(width: 1040, height: 760)
        .windowToolbarStyle(.unified)
        .commands { ChatCommands() }
        Window("Design System", id: "design-system") {
            DesignSystemView()
        }
        .defaultSize(width: 1060, height: 780)
        .windowToolbarStyle(.unified)
        Settings {
            BackendSettingsView(store: store)
                .font(StillTypography.minimum)
        }
    }
}

extension FocusedValues {
    @Entry var chatCommandStore: ChatStore?
}

private struct ChatCommands: Commands {
    @FocusedValue(\.chatCommandStore) private var store

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("New Chat") { store?.newChat() }
                .keyboardShortcut("n").disabled(store?.isRestored != true)
        }
        CommandMenu("Chat") {
            Button("Choose Model…") { store?.chooserEvent = UUID() }
                .keyboardShortcut("m", modifiers: [.command, .shift]).disabled(store?.isRestored != true)
            Button("Stop Reply") { store?.stop() }
                .keyboardShortcut(".", modifiers: .command).disabled(store?.replyingHere != true)
            Button(store.map { "\($0.retryLabel) with \($0.nextSettings.label)" } ?? "Retry Reply") { store?.retry() }
                .keyboardShortcut("r", modifiers: [.command, .shift]).disabled(store?.canRetry != true)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    var store: ChatStore?
    func applicationWillTerminate(_ notification: Notification) { store?.shutdown() }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
