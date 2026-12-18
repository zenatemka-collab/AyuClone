import Foundation

enum TDUpdateEvent {
    case chatsLoaded([ChatSummary])
    case messageReceived(StoredMessage)
    case messageEdited(chatId: Int64, messageId: Int64, newText: String)
    case messagesDeleted(chatId: Int64, messageIds: [Int64])
}

struct TDRequestBuilder {
    static func getChatsRequest(limit: Int = 20) -> [String: Any] {
        ["@type": "getChats", "limit": limit]
    }

    static func viewMessagesRequest(chatId: Int64, messageIds: [Int64], forceRead: Bool) -> [String: Any] {
        [
            "@type": "viewMessages",
            "chat_id": chatId,
            "message_ids": messageIds,
            "force_read": forceRead
        ]
    }
}
