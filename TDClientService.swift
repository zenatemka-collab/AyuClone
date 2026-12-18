import Foundation
import Combine

@MainActor
final class TDClientService: ObservableObject {
    @Published var chats: [ChatSummary] = []
    @Published var messagesByChat: [Int64: [StoredMessage]] = [:]
    @Published var deletedArchive: [StoredMessage] = []
    @Published var ghostMode = GhostModeSettings()
    @Published var statusText = "Локальный режим (без TDLib)"

    private let vault = VaultStorage()

    init() {
        loadDemoData()
        deletedArchive = vault.fetchDeletedMessages()
    }

    func loadDemoData() {
        let sampleChats = [
            ChatSummary(id: 101, title: "Избранное", lastMessage: "Тест анти-удаления", unreadCount: 0),
            ChatSummary(id: 102, title: "Команда", lastMessage: "Проверь сборку в GitHub Actions", unreadCount: 2)
        ]
        chats = sampleChats

        let initialMessages = [
            StoredMessage(id: 1, chatId: 101, senderName: "Вы", text: "Тест анти-удаления", timestamp: Date().timeIntervalSince1970 - 300),
            StoredMessage(id: 2, chatId: 102, senderName: "Алексей", text: "Проверь сборку в GitHub Actions", timestamp: Date().timeIntervalSince1970 - 120)
        ]
        messagesByChat[101] = [initialMessages[0]]
        messagesByChat[102] = [initialMessages[1]]
        initialMessages.forEach { vault.upsert($0) }
    }

    func markChatAsOpened(chatId: Int64) {
        if ghostMode.hideReadReceipts {
            statusText = "Ghost Mode: статус прочтения скрыт"
            return
        }
        let ids = (messagesByChat[chatId] ?? []).map(\.id)
        _ = TDRequestBuilder.viewMessagesRequest(chatId: chatId, messageIds: ids, forceRead: true)
        statusText = "Отправлено viewMessages"
    }

    func simulateIncomingDelete(chatId: Int64, messageId: Int64) {
        guard var chatMessages = messagesByChat[chatId],
              let index = chatMessages.firstIndex(where: { $0.id == messageId }) else { return }

        if ghostMode.keepDeletedMessages {
            chatMessages[index].isDeleted = true
            messagesByChat[chatId] = chatMessages
            vault.upsert(chatMessages[index])
            deletedArchive = vault.fetchDeletedMessages()
            statusText = "Сообщение сохранено в архиве удалённых"
        } else {
            chatMessages.remove(at: index)
            messagesByChat[chatId] = chatMessages
            vault.markDeleted(messageIds: [messageId])
        }
    }
}