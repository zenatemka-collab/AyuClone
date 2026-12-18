import Foundation

struct GhostModeSettings: Codable, Equatable {
    var hideReadReceipts: Bool = true
    var hideTypingStatus: Bool = true
    var keepDeletedMessages: Bool = true
    var keepEditedHistory: Bool = true
}

struct StoredMessage: Identifiable, Codable, Equatable {
    let id: Int64
    let chatId: Int64
    let senderName: String
    var text: String
    let timestamp: TimeInterval
    var isDeleted: Bool = false
    var editHistory: [String] = []
}

struct ChatSummary: Identifiable, Equatable {
    let id: Int64
    let title: String
    let lastMessage: String
    let unreadCount: Int
}