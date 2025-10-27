//
//  AICoachView.swift
//  MindUnplugged-DigitalDetox
//

import SwiftUI

struct AICoachView: View {
    // tabs for the screen
    enum Tab: String, CaseIterable, Identifiable {
        case journal = "Journal"
        case chat = "Chat"
        var id: String { rawValue }
    }

    let initialTab: Tab
    @State private var tab: Tab
    @StateObject private var chatVM = ChatbotViewModel()   // chat data/logic
    @StateObject private var journalVM = JournalViewModel()// journal data/logic

    init(initialTab: Tab = .journal) {
        self.initialTab = initialTab
        _tab = State(initialValue: initialTab)
    }

    var body: some View {
        VStack(spacing: 0) {

            // header + icon
            VStack(spacing: 8) {
                Image(systemName: "leaf.circle.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 72, height: 72)
                    .foregroundStyle(.teal) // only teal here

                Text("AI Coach")
                    .font(.title).bold()
                    .foregroundStyle(.primary)

                Text("Reflect or chat — your supportive AI.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 2)

            // segmented control for Journal/Chat
            Picker("", selection: $tab) {
                Text("Journal").tag(Tab.journal)
                Text("Chat").tag(Tab.chat)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.top, 6)
            .padding(.bottom, 10)

            Divider()

            // switch panes with animation
            ZStack {
                if tab == .journal {
                    JournalPane(vm: journalVM)
                        .transition(.opacity.combined(with: .move(edge: .trailing)))
                }
                if tab == .chat {
                    ChatPane(vm: chatVM)
                        .transition(.opacity.combined(with: .move(edge: .leading)))
                }
            }
            .animation(.easeInOut(duration: 0.2), value: tab)
        }
        .navigationBarTitleDisplayMode(.inline)
        .navigationTitle("")
        .toolbar { ToolbarItem(placement: .principal) { EmptyView() } }
    }
}

private struct JournalPane: View {
    @ObservedObject var vm: JournalViewModel
    @FocusState private var isFocused: Bool

    private let brand: Color = .black

    // color/emoji for detected sentiment
    private var sentimentColor: Color {
        switch vm.detectedLabel.lowercased() {
        case "positive": return .green
        case "negative": return .pink
        default:         return .indigo
        }
    }
    private var sentimentEmoji: String {
        switch vm.detectedLabel.lowercased() {
        case "positive": return "🙂"
        case "negative": return "🙁"
        default:         return "😐"
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                // small spacer under tabs
                Spacer(minLength: 0).frame(height: 2)

                // quick prompt chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(vm.promptChips, id: \.self) { chip in
                            Button {
                                vm.insertPrompt(chip) // drop text into editor
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "sparkles")
                                    Text(chip)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Capsule().fill(Color(.tertiarySystemFill)))
                                .foregroundStyle(.primary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                }

                // sentiment + char count row
                HStack {
                    HStack(spacing: 8) {
                        Text(sentimentEmoji).font(.title3)
                        Text(vm.detectedLabel.isEmpty ? "Neutral" : vm.detectedLabel)
                            .font(.subheadline).bold()
                            .foregroundStyle(sentimentColor)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(sentimentColor.opacity(0.10)))

                    Spacer()

                    Text("\(vm.charCount)/\(vm.maxChars)")
                        .font(.footnote)
                        .foregroundStyle(vm.charCount > vm.maxChars ? .red : .secondary)
                }
                .padding(.horizontal)

                // journal editor + placeholder
                ZStack(alignment: .topLeading) {
                    if vm.text.isEmpty {
                        Text("Start typing or tap a prompt above…")
                            .foregroundStyle(.secondary)
                            .padding(.top, 12)
                            .padding(.leading, 8)
                    }
                    TextEditor(text: $vm.text)
                        .focused($isFocused)
                        .frame(minHeight: 220)
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color(.secondarySystemBackground))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(brand.opacity(0.25), lineWidth: 1)
                        )
                        .onChange(of: vm.text) { _, v in
                            if v.count > vm.maxChars { vm.text = String(v.prefix(vm.maxChars)) } // limit chars
                        }
                }
                .padding(.horizontal)

                // ask AI / clear buttons
                HStack(spacing: 12) {
                    Button {
                        Task { await vm.runAI() } // analyze the entry
                    } label: {
                        if vm.isAnalyzing { ProgressView() }
                        else { Label("Ask AI", systemImage: "wand.and.stars") }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(brand)
                    .disabled(vm.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    Button {
                        vm.text = ""
                        vm.clearAI() // wipe AI results
                    } label: {
                        Label("Clear", systemImage: "eraser")
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.horizontal)

                if vm.isAnalyzing {
                    ProgressView("Analyzing entry…").padding()
                }

                // AI output cards
                if !vm.aiSummary.isEmpty
                    || !vm.aiReframe.isEmpty
                    || !vm.aiSteps.isEmpty
                    || !vm.aiKeywords.isEmpty {

                    VStack(spacing: 12) {
                        InfoCard(title: "AI Summary", icon: "text.page", titleTint: sentimentColor) {
                            Text(vm.aiSummary)
                        }
                        InfoCard(title: "Themes detected", icon: "number", titleTint: brand) {
                            TagsGrid(tags: vm.aiKeywords, tint: brand)
                        }
                        InfoCard(title: "Reframe", icon: "arrow.triangle.2.circlepath", titleTint: brand) {
                            Text(vm.aiReframe)
                        }
                        InfoCard(title: "Tiny actions (pick one)", icon: "checkmark.circle", titleTint: brand) {
                            VStack(alignment: .leading, spacing: 6) {
                                ForEach(vm.aiSteps, id: \.self) { step in
                                    HStack(alignment: .top, spacing: 8) {
                                        Image(systemName: "smallcircle.filled.circle")
                                        Text(step)
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }

                // errors / saved state
                if let err = vm.errorMessage {
                    Text(err).foregroundStyle(.red).font(.footnote).padding(.horizontal)
                }

                if vm.saveSucceeded {
                    Label("Entry saved.", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green).padding(.horizontal)
                }

                // save button
                Button {
                    Task { await vm.save() }
                } label: {
                    if vm.isSaving { ProgressView() } else { Text("Save Entry") }
                }
                .buttonStyle(.borderedProminent)
                .tint(brand)
                .padding(.horizontal)
                .disabled(vm.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || vm.isSaving)

                Spacer(minLength: 10)
            }
            .padding(.bottom, 12)
        }
        .onAppear { isFocused = true } // auto focus editor
    }
}


private struct ChatPane: View {
    @ObservedObject var vm: ChatbotViewModel
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0).frame(height: 2)

            // quick preset prompts
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(vm.presets, id: \.self) { p in
                        Button { Task { await vm.send(text: p) } } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "sparkles")
                                Text(p)
                            }
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .background(Capsule().fill(Color(.tertiarySystemFill)))
                            .foregroundStyle(.primary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
            }

            Divider()

            // messages list + autoscroll
            ScrollViewReader { proxy in
                GeometryReader { geo in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 12) {
                            ForEach(vm.messages) { m in
                                if m.role != .system {
                                    messageBubble(m, containerWidth: geo.size.width)
                                        .id(m.id)
                                }
                            }
                            if vm.isTyping { typingBubble }
                        }
                        .padding(.horizontal).padding(.vertical, 10)
                    }
                    .onChange(of: vm.messages.count) { _, _ in
                        if let last = vm.messages.last?.id {
                            withAnimation { proxy.scrollTo(last, anchor: .bottom) } // jump to bottom
                        }
                    }
                }
            }

            if let err = vm.errorMessage {
                Text(err).font(.footnote).foregroundStyle(.red).padding(.horizontal)
            }

            // input + send
            HStack(spacing: 10) {
                TextField("Type a message…", text: $vm.input, axis: .vertical)
                    .textFieldStyle(.roundedBorder)
                    .focused($focused)
                    .lineLimit(1...4)

                Button {
                    Task { await vm.send() } // send text from field
                } label: {
                    Image(systemName: "paperplane.fill")
                        .padding(10)
                        .background(
                            Circle().fill(
                                vm.input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                ? Color.gray.opacity(0.25)
                                : .black
                            )
                        )
                        .foregroundStyle(.white)
                }
                .disabled(vm.input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.horizontal)
            .padding(.top, 6)
            .padding(.bottom, 10)
        }
        .onAppear { focused = true } // focus the text field
    }

    // one chat bubble
    @ViewBuilder
    private func messageBubble(_ m: ChatMessage, containerWidth: CGFloat) -> some View {
        let isUser = m.role == .user
        HStack(alignment: .top, spacing: 8) {
            if !isUser {
                Image(systemName: "leaf.circle.fill")
                    .foregroundStyle(.black) // bot icon
                    .font(.system(size: 20))
            } else {
                Spacer(minLength: 0)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(attributed(m.text))
                    .textSelection(.enabled)
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(isUser ? Color.accentColor.opacity(0.18)
                                         : Color(.secondarySystemBackground))
                    )

                // copy / regenerate
                HStack(spacing: 12) {
                    Button { UIPasteboard.general.string = m.text } label: {
                        Label("Copy", systemImage: "doc.on.doc")
                    }
                    .font(.caption)
                    .tint(.secondary)

                    if !isUser {
                        Button { Task { await vm.regenerate() } } label: {
                            Label("Regenerate", systemImage: "arrow.clockwise")
                        }
                        .font(.caption)
                        .tint(.secondary)
                    }
                }
                .padding(.leading, 4)
            }
            .frame(maxWidth: min(containerWidth * 0.74, 520), alignment: .leading)

            if isUser {
                Image(systemName: "person.circle.fill")
                    .foregroundStyle(.blue) // user icon
                    .font(.system(size: 20))
            } else {
                Spacer(minLength: 0)
            }
        }
        .animation(.default, value: vm.messages.count)
    }

    // typing indicator bubble
    private var typingBubble: some View {
        HStack(spacing: 8) {
            Image(systemName: "leaf.circle.fill").foregroundStyle(.black)
            HStack(spacing: 6) {
                Circle().frame(width: 6, height: 6)
                Circle().frame(width: 6, height: 6)
                Circle().frame(width: 6, height: 6)
            }
            .foregroundStyle(.secondary)
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 14).fill(Color(.secondarySystemBackground)))
            Spacer()
        }
        .padding(.horizontal, 4)
    }

    // render markdown-lite safely
    private func attributed(_ text: String) -> AttributedString {
        (try? AttributedString(
            markdown: text,
            options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        )) ?? AttributedString(text)
    }
}

// simple info card
private struct InfoCard<Content: View>: View {
    let title: String
    let icon: String
    let titleTint: Color
    @ViewBuilder var content: Content

    var body: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 10) {
                Label(title, systemImage: icon)
                    .font(.headline)
                    .foregroundStyle(titleTint)
                content
                    .foregroundStyle(.primary)
            }
        }
        .groupBoxStyle(.automatic)
    }
}

// hashtag-style tag grid
private struct TagsGrid: View {
    let tags: [String]
    let tint: Color

    var body: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 90), spacing: 8)],
            alignment: .leading,
            spacing: 8
        ) {
            ForEach(tags, id: \.self) { tag in
                Text("#\(tag)")
                    .font(.footnote)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(tint.opacity(0.12)))
                    .overlay(Capsule().stroke(tint.opacity(0.3), lineWidth: 1))
            }
        }
    }
}

