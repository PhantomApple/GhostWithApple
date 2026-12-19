
import SwiftUI
import Foundation

enum UserType: String, Codable, CaseIterable {
    case admin
    case manager
    case client
}

struct User: Codable, Hashable, Identifiable {
    let id: Int
    let name: String
    let email: String
    let passwordHash: String?
    let registeredAt: String?
    let userType: UserType
    let isBlocked: Bool
    let isDeleted: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case email
        case passwordHash = "password_hash"
        case registeredAt = "registered_at"
        case userType = "user_type"
        case isBlocked = "is_blocked"
        case isDeleted = "is_deleted"
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: User, rhs: User) -> Bool {
        lhs.id == rhs.id
    }
}

struct UserUpdate: Encodable {
    let name: String
    let email: String
    let password_hash: String
}

struct UserSettingsUpdate: Encodable {
    let user_type: String
    let is_blocked: Bool
    let is_deleted: Bool
}

// Данные для пометки аккаунта удалённым
struct AccountDeletionUpdate: Encodable {
    let is_blocked: Bool
    let is_deleted: Bool
}

// Проверка, что Supabase действительно обновил запись
struct UpdatedUserID: Decodable {
    let id: Int
}



// MARK: - гость

 struct GuestSupportCreateResponse: Decodable {

    let sessionId: Int
    let accessCode: String
    let status: String

    enum CodingKeys: String, CodingKey {
        case sessionId = "session_id"
        case accessCode = "access_code"
        case status
    }
}

 struct GuestSupportAccessResponse: Decodable {

    let session: GuestSupportSession
    let messages: [GuestSupportMessage]
}

 struct GuestSupportSendResponse: Decodable {

    let success: Bool
//    let message: GuestSupportMessage?
}

 struct GuestSupportSession: Decodable {

    let id: Int
    let name: String?
    let email: String?
    let status: String
    let createdAt: String?

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case email
        case status
        case createdAt = "created_at"
    }
}

 struct GuestSupportMessage: Decodable, Identifiable {

    let id: Int
    let sessionId: Int
    let senderName: String?
    let senderRole: String?
    let message: String
    let sentAt: String



    enum CodingKeys: String, CodingKey {
        case id
        case sessionId = "session_id"
        case senderName = "sender_name"
        case senderRole = "sender_role"
        case message
        case sentAt = "sent_at"
    }
}



 //MARK: - support

struct SupportRequest: Decodable, Identifiable {
    let id: Int
    let name: String
    let email: String
    let message: String
    let status: String
    let createdAt: String
    let userId: Int?

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case email
        case message
        case status
        case createdAt = "created_at"
        case userId = "user_id"
    }
}


struct SupportRequestMessage: Decodable, Identifiable {
    let id: Int
    let requestId: Int
    let senderUserId: Int
    let message: String
    let createdAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case requestId = "request_id"
        case senderUserId = "sender_user_id"
        case message
        case createdAt = "created_at"
    }
}

 struct NewSupportRequestMessage: Encodable {
    let requestId: Int
    let senderUserId: Int
    let message: String

    enum CodingKeys: String, CodingKey {
        case requestId = "request_id"
        case senderUserId = "sender_user_id"
        case message
    }
}

 struct SupportRequestStatus: Decodable {
    let status: String
}
