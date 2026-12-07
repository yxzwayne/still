import AppKit
import SwiftUI
import StillCore

enum GallerySample {
    static var question: Message { Message(role: .user, text: "How would you recover a half-written checkpoint?") }
    static var answer: Message {
        Message(role: .assistant, text: markdown, model: "Inkling 2 Mini", reasoning: reasoning)
    }

    static let markdown = """
    ## Recovering a checkpoint

    Start from the last **verified checkpoint**. Keep the interrupted file until recovery is confirmed.

    - **Validate** the checksum before opening the snapshot.
    - **Replay** complete records in order.

    > A timestamp alone does not make a checkpoint durable.

    1. Read the manifest.
    2. Record what you recovered.

    Use `--dry-run` first.

    ```sh
    still-check restore --dry-run ./checkpoint.json
    ```
    """

    static let reasoning = """
    A checkpoint can be visible before all of its data is durable. The recovery plan must not use freshness as the only signal.

    First separate evidence for the payload from evidence for the manifest. If a checksum is present, compare it before opening the snapshot. If the current checkpoint is partial, fall back to the previous verified snapshot. Then replay only complete records, in order.

    Keep this reasoning separate from the answer so the copy action returns only the recovery plan. This text is intentionally long enough to exercise the preview and its full reasoning sheet.
    """
}

struct ComponentLibrary: View {
    @State private var action = "Try a control."
    @State private var draft = ChatSpecimen.draft.makeStore()
    @State private var empty = ChatSpecimen.empty.makeStore()
    @State private var running = ChatSpecimen.streaming.makeStore()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                section("Foundations", detail: "The same type, tint, surfaces and geometry used in Still.") {
                    HStack(alignment: .top, spacing: 30) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("What’s on your mind?")
                                .font(.system(size: 28, weight: .medium, design: .serif))
                            Text("Conversation").font(.title2.weight(.semibold))
                            Text("Primary · body and controls").font(StillTypography.minimum)
                            Text("Secondary · model and status").foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 12)
                        HStack(spacing: 14) {
                            swatch("Canvas", color: StillPalette.canvas)
                            swatch("Accent", color: StillPalette.accent)
                            swatch("Selected", color: StillPalette.selection)
                            swatch("Warning", color: StillPalette.warning)
                        }
                    }
                }

                section("Controls", detail: "Hover, press, tab to focus, or copy. Selected and disabled states stay visible.") {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 10) {
                            feedback("Rest")
                            feedback("Hover", hovered: true)
                            feedback("Pressed", pressed: true)
                            feedback("Selected", selected: true)
                            feedback("Disabled", disabled: true)
                            feedback("Selected + disabled", selected: true, disabled: true)
                        }
                        HStack(spacing: 16) {
                            Button { action = "Icon pressed." } label: {
                                Image(systemName: "square.and.pencil")
                                    .frame(width: InteractionMetrics.controlSize, height: InteractionMetrics.controlSize)
                            }
                            .buttonStyle(HoverButtonStyle(shape: Circle()))
                            .accessibilityLabel("Sample icon button")
                            Button("Capsule") { action = "Capsule pressed." }
                                .padding(.vertical, 5)
                                .buttonStyle(HoverButtonStyle(shape: Capsule()))
                            Button("Selected") { action = "Selected pressed." }
                                .padding(.vertical, 5)
                                .buttonStyle(HoverButtonStyle(shape: Capsule(), isSelected: true))
                            Button("Disabled") {}
                                .padding(.vertical, 5)
                                .buttonStyle(HoverButtonStyle(shape: Capsule()))
                                .disabled(true)
                            CopyButton(text: "Sample text", title: "Copy sample text")
                            Text(action).foregroundStyle(.secondary)
                            Spacer(minLength: 0)
                        }
                    }
                }

                section("Sidebar rows", detail: "Default, selected, generating, long titles and the matched excerpt.") {
                    VStack(spacing: 4) {
                        sidebarRow("Field notes")
                        sidebarRow("Selected conversation", selected: true)
                        sidebarRow("Replying in this conversation", generating: true)
                        sidebarRow("A long conversation title that intentionally exceeds the width of the sidebar")
                        sidebarRow("Release notes", search: "checkpoint")
                    }
                    .frame(width: 255)
                }

                section("Composer", detail: "Edit the native text view, try the model popover, and compare disabled Send, Send and Stop.") {
                    VStack(alignment: .leading, spacing: 16) {
                        composer("Empty", store: empty)
                        composer("Multiline", store: draft)
                        composer("Replying", store: running)
                    }
                }

                section("Messages and Markdown", detail: "User bubble, streamed and completed answers, retry and regenerate, and copyable formatting.") {
                    VStack(alignment: .leading, spacing: 16) {
                        example("User") { message(GallerySample.question) }
                        Divider()
                        example("Complete · copy and regenerate") { message(GallerySample.answer, retry: true) }
                        Divider()
                        example("Waiting for answer") {
                            message(Message(role: .assistant, text: "", status: .streaming, model: "Inkling 2 Mini"),
                                    phase: "Connecting…")
                        }
                        Divider()
                        example("Streaming · partial Markdown") {
                            message(Message(role: .assistant, text: "**Recovery:** check the manifest", status: .streaming,
                                            model: "Gemma 4 12B", reasoning: GallerySample.reasoning))
                        }
                        Divider()
                        example("Stopped · partial answer and retry") {
                            message(annotated(.stopped, "Keep the previous snapshot.", "Stopped"), retry: true)
                        }
                        Divider()
                        example("Failed · retry without answer") {
                            message(annotated(.failed, "", "The sample server refused the connection."), retry: true)
                        }
                        Divider()
                        example("Output limit · complete with note") {
                            message(annotated(.complete, "Start from the last verified snapshot.", "Reply reached the output limit."),
                                    retry: true)
                        }
                    }
                }

                section("Reasoning", detail: "Short text stays inline. Expand the longer example and open the full sheet.") {
                    HStack(alignment: .top, spacing: 24) {
                        example("Short") {
                            ReasoningDisclosure(reasoning: "Check the checksum before replaying records.", onToggle: {})
                        }
                        example("Long") {
                            ReasoningDisclosure(reasoning: GallerySample.reasoning, onToggle: {})
                        }
                    }
                }
            }
            .frame(maxWidth: 860)
            .padding(28)
            .frame(maxWidth: .infinity)
        }
        .background(StillPalette.canvas)
    }

    private func section<Content: View>(_ heading: String, detail: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(heading).font(.title3.weight(.semibold)).accessibilityAddTraits(.isHeader)
                Text(detail).foregroundStyle(.secondary)
            }
            content()
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.primary.opacity(0.025), in: RoundedRectangle(cornerRadius: 12))
                .overlay {
                    RoundedRectangle(cornerRadius: 12).strokeBorder(.primary.opacity(0.09)).allowsHitTesting(false)
                }
        }
    }

    private func example<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).fontWeight(.medium).foregroundStyle(.secondary)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func swatch(_ name: String, color: Color) -> some View {
        VStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 8)
                .fill(color)
                .frame(width: 48, height: 30)
                .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(.primary.opacity(0.12)) }
                .accessibilityHidden(true)
            Text(name).foregroundStyle(.secondary)
        }
    }

    private func feedback(_ label: String, hovered: Bool = false, pressed: Bool = false,
                          selected: Bool = false, disabled: Bool = false) -> some View {
        Text(label)
            .lineLimit(1)
            .padding(.horizontal, 9)
            .frame(minHeight: InteractionMetrics.controlSize)
            .background {
                InteractionFill(shape: Capsule(), tint: .primary, isPressed: pressed, isSelected: selected,
                                isHovered: hovered, feedbackAnimation: nil)
            }
            .disabled(disabled)
    }

    private func sidebarRow(_ title: String, selected: Bool = false, generating: Bool = false, search: String = "") -> some View {
        var conversation = Conversation()
        conversation.title = title
        conversation.messages = [Message(role: .user, text: "Use the last verified checkpoint for this release.")]
        return Button { action = title } label: {
            SidebarRow(chat: conversation, search: search, generating: generating)
        }
        .buttonStyle(HoverButtonStyle(shape: Capsule()))
        .modifier(ChatGlass(shape: Capsule(), tint: StillPalette.selection, isVisible: selected))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func composer(_ label: String, store: ChatStore) -> some View {
        example(label) { ChatComposer(store: store) }
    }

    private func message(_ message: Message, phase: String = "", retry: Bool = false) -> some View {
        MessageView(message: message, phase: phase, retry: { action = "Sample retry." }, canRetry: retry,
                    timing: nil, onReasoningToggle: {})
            .environment(\.retryModelName, "Inkling 2 Mini")
    }

    private func annotated(_ status: MessageStatus, _ text: String, _ note: String) -> Message {
        var message = Message(role: .assistant, text: text, status: status, model: "Gemma 4 12B")
        message.note = note
        return message
    }
}
