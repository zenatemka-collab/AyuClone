import Foundation
import SQLite3

final class VaultStorage {
    private var db: OpaquePointer?
    private let queue = DispatchQueue(label: "com.ayuclone.vault", qos: .utility)

    init(filename: String = "ayu_vault.sqlite") {
        openDatabase(filename: filename)
        createTable()
    }

    deinit {
        if let db {
            sqlite3_close(db)
        }
    }

    private func openDatabase(filename: String) {
        let fm = FileManager.default
        let baseURL = fm.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let dbURL = baseURL.appendingPathComponent(filename)
        sqlite3_open(dbURL.path, &db)
    }

    private func createTable() {
        let sql = """
        CREATE TABLE IF NOT EXISTS messages (
            id INTEGER PRIMARY KEY,
            chat_id INTEGER NOT NULL,
            sender_name TEXT NOT NULL,
            text TEXT NOT NULL,
            timestamp REAL NOT NULL,
            is_deleted INTEGER NOT NULL DEFAULT 0
        );
        """
        queue.sync {
            sqlite3_exec(db, sql, nil, nil, nil)
        }
    }

    func upsert(_ message: StoredMessage) {
        queue.async { [weak self] in
            guard let self, let db = self.db else { return }
            let sql = """
            INSERT OR REPLACE INTO messages (id, chat_id, sender_name, text, timestamp, is_deleted)
            VALUES (?, ?, ?, ?, ?, ?);
            """
            var stmt: OpaquePointer?
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return }
            defer { sqlite3_finalize(stmt) }

            sqlite3_bind_int64(stmt, 1, message.id)
            sqlite3_bind_int64(stmt, 2, message.chatId)
            sqlite3_bind_text(stmt, 3, (message.senderName as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 4, (message.text as NSString).utf8String, -1, nil)
            sqlite3_bind_double(stmt, 5, message.timestamp)
            sqlite3_bind_int(stmt, 6, message.isDeleted ? 1 : 0)
            sqlite3_step(stmt)
        }
    }

    func markDeleted(messageIds: [Int64]) {
        queue.async { [weak self] in
            guard let self, let db = self.db else { return }
            for id in messageIds {
                let sql = "UPDATE messages SET is_deleted = 1 WHERE id = ?;"
                var stmt: OpaquePointer?
                if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
                    sqlite3_bind_int64(stmt, 1, id)
                    sqlite3_step(stmt)
                    sqlite3_finalize(stmt)
                }
            }
        }
    }

    func fetchDeletedMessages() -> [StoredMessage] {
        queue.sync {
            guard let db else { return [] }
            let sql = "SELECT id, chat_id, sender_name, text, timestamp, is_deleted FROM messages WHERE is_deleted = 1 ORDER BY timestamp DESC;"
            var stmt: OpaquePointer?
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return [] }
            defer { sqlite3_finalize(stmt) }

            var items: [StoredMessage] = []
            while sqlite3_step(stmt) == SQLITE_ROW {
                let id = sqlite3_column_int64(stmt, 0)
                let chatId = sqlite3_column_int64(stmt, 1)
                let sender = String(cString: sqlite3_column_text(stmt, 2))
                let text = String(cString: sqlite3_column_text(stmt, 3))
                let ts = sqlite3_column_double(stmt, 4)
                let deleted = sqlite3_column_int(stmt, 5) != 0
                items.append(StoredMessage(id: id, chatId: chatId, senderName: sender, text: text, timestamp: ts, isDeleted: deleted))
            }
            return items
        }
    }
}