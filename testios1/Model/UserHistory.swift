struct AdminPurchaseChat: Decodable, Identifiable {
    let id: Int
    let game: GameInfo?

    struct GameInfo: Decodable {
        let id: Int
        let name: String
    }

    enum CodingKeys: String, CodingKey {
        case id
        case game = "games"
    }
}

 struct AdminPurchaseMessage: Decodable, Identifiable {
    let id: Int
    let sessionId: Int
    let senderId: Int
    let message: String
    let sentAt: String

    enum CodingKeys: String, CodingKey {
        case id, message
        case sessionId = "session_id"
        case senderId = "sender_id"
        case sentAt = "sent_at"
    }
}

 struct AdminDiscussion: Decodable, Identifiable {
    let id: Int
    let title: String
    let description: String
    let userId: Int
    let createdAt: String

    enum CodingKeys: String, CodingKey {
        case id = "discusid"
        case title = "nameopis"
        case description = "opis"
        case userId = "userid"
        case createdAt = "datacreation"
    }
}

 struct AdminDiscussionMessage: Decodable, Identifiable {
    let id: Int
    let discussionId: Int
    let senderId: Int
    let message: String
    let createdAt: String

    enum CodingKeys: String, CodingKey {
        case id = "messageid"
        case discussionId = "discusid"
        case senderId = "userid"
        case message
        case createdAt = "createdat"
    }
}

struct AdminSupportRequest: Decodable, Identifiable {
    let id: Int
    let name: String
    let email: String
    let message: String
    let status: String
    let createdAt: String
    let userId: Int?

    enum CodingKeys: String, CodingKey {
        case id, name, email, message, status
        case createdAt = "created_at"
        case userId = "user_id"
    }
}

 struct AdminSupportMessage: Decodable, Identifiable {
    let id: Int
    let requestId: Int
    let senderId: Int
    let message: String
    let createdAt: String

    enum CodingKeys: String, CodingKey {
        case id, message
        case requestId = "request_id"
        case senderId = "sender_user_id"
        case createdAt = "created_at"
    }
}
