import SwiftUI

@main
struct AyuCloneApp: App {
    @StateObject private var client = TDClientService()

    var body: some Scene {
        WindowGroup {
            TabView {
                ChatListView()
                    .tabItem { Label("Чаты", systemImage: "message") }

                DeletedArchiveView()
                    .tabItem { Label("Архив", systemImage: "trash.slash") }

                GhostSettingsView()
                    .tabItem { Label("Ghost", systemImage: "eye.slash") }
            }
            .environmentObject(client)
        }
    }
}

struct ChatListView: View {
    @EnvironmentObject private var client: TDClientService

    var body: some View {
        NavigationStack {
            List(client.chats) { chat in
                NavigationLink(chat.title) {
                    ChatDetailView(chat: chat)
                }
            }
            .navigationTitle("AyuClone")
        }
    }
}

struct ChatDetailView: View {
    @EnvironmentObject private var client: TDClientService
    let chat: ChatSummary

    var body: some View {
        let msgs = client.messagesByChat[chat.id] ?? []
        List(msgs) { msg in
            VStack(alignment: .leading, spacing: 4) {
                Text(msg.senderName).font(.caption).foregroundStyle(.secondary)
                Text(msg.text)
                if msg.isDeleted {
                    Text("Удалено (сохранено)").font(.caption2).foregroundStyle(.red)
                }
            }
            .swipeActions {
                Button("Тест удаления") {
                    client.simulateIncomingDelete(chatId: chat.id, messageId: msg.id)
                }
                .tint(.red)
            }
        }
        .navigationTitle(chat.title)
        .onAppear {
            client.markChatAsOpened(chatId: chat.id)
        }
    }
}

struct DeletedArchiveView: View {
    @EnvironmentObject private var client: TDClientService

    var body: some View {
        NavigationStack {
            List(client.deletedArchive) { msg in
                VStack(alignment: .leading, spacing: 4) {
                    Text(msg.senderName).font(.caption).foregroundStyle(.secondary)
                    Text(msg.text)
                }
            }
            .navigationTitle("Удалённые")
        }
    }
}

struct GhostSettingsView: View {
    @EnvironmentObject private var client: TDClientService

    var body: some View {
        NavigationStack {
            Form {
                Toggle("Скрывать прочтение", isOn: $client.ghostMode.hideReadReceipts)
                Toggle("Скрывать печать", isOn: $client.ghostMode.hideTypingStatus)
                Toggle("Сохранять удалённые", isOn: $client.ghostMode.keepDeletedMessages)
                Toggle("История правок", isOn: $client.ghostMode.keepEditedHistory)
                Text(client.statusText).font(.footnote).foregroundStyle(.secondary)
            }
            .navigationTitle("Ghost Mode")
        }
    }
}