import Foundation

struct Game: Identifiable, Decodable {
    let id: Int
    let name: String
    let description: String?
    let releaseDate: String?
    let genreId: Int?
    let developerId: Int?
    let price: Double?
    let rating: Int?
    let thumbnailUrlId: Int?
    var thumbnailUrl: String?

    let genre: Genre?
    let developer: Developer?

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case description
        case releaseDate = "release_date"
        case genreId = "genre_id"
        case developerId = "developer_id"
        case price
        case rating
        case thumbnailUrlId = "thumbnail_url_id"
        case thumbnailUrl
        case genre = "genres"
        case developer = "developers"
    }
}

struct News: Identifiable, Decodable, Encodable {

    let id: Int?
    let nameNews: String?
    let newsText: String?
    let thumbnailUrlId: Int?
    var thumbnailUrl: String?
    let dataCreation: String?

    enum CodingKeys: String, CodingKey {
        case id = "newsid"
        case nameNews = "namenews"
        case newsText = "news"
        case thumbnailUrlId = "thumbnail_url_id"
        case thumbnailUrl
        case dataCreation = "datacreation"
    }
}


struct Genre: Identifiable, Decodable {
    let id: Int
    let genreName: String

    enum CodingKeys: String, CodingKey {
        case id = "genre_id"
        case genreName = "genre_name"
    }
}

struct Developer: Identifiable, Decodable {
    let id: Int
    let developerName: String
    let developerWeb: String

    enum CodingKeys: String, CodingKey {
        case id = "developer_id"
        case developerName = "developer_name"
        case developerWeb = "website_url"
    }
}
struct NewDeveloper: Encodable {
    let developerName: String
    let developerWeb: String

    enum CodingKeys: String, CodingKey {
        case developerName = "developer_name"
        case developerWeb = "website_url"
    }
}

struct ImageData: Codable, Identifiable {
    let id: Int
    let filePath: String

    enum CodingKeys: String, CodingKey {
        case id
        case filePath = "file_path"
    }
}


struct NewGame: Encodable {
    let name: String
    let description: String
    let release_date: String
    let genre_id: Int
    let developer_id: Int
    let price: Double
    let rating: Double
    let thumbnail_url_id: Int?
}


struct Discussion: Identifiable, Decodable {
    let id: Int
    let gameId: Int?
    let nameOpis: String
    let opis: String
    let dataCreation: String
    let user: UserInfo?
    let game: GameInfo?

    struct UserInfo: Decodable {
        let id: Int
        let name: String
    }

    struct GameInfo: Decodable {
        let id: Int
        let name: String
    }

    enum CodingKeys: String, CodingKey {
        case id = "discusid"
        case gameId = "gameid"
        case nameOpis = "nameopis"
        case opis
        case dataCreation = "datacreation"
        case user = "public_user_profiles"
        case game = "games"
    }
}

struct NewDiscussion: Encodable {
    let nameopis: String
    let opis: String
    let datacreation: String
    let gameid: Int?
    let userid: Int
}



struct DiscussionMessage: Identifiable, Decodable {
    let id: Int
    let discusId: Int
    let message: String
    let createdAt: String
    let user: UserInfo?

    struct UserInfo: Decodable {
        let id: Int
        let name: String
    }

    enum CodingKeys: String, CodingKey {
        case id = "messageid"
        case discusId = "discusid"
        case message
        case createdAt = "createdat"
        case user = "public_user_profiles"
    }
}


struct NewMessage: Encodable {
    let discusid: Int
    let userid: Int
    let message: String
}


struct ChatMessage: Decodable, Identifiable, Equatable {
    let id: Int
    let sessionId: Int
    let senderId: Int
    let message: String
    let sentAt: Date
    let user: ChatUser?

    static func == (lhs: ChatMessage, rhs: ChatMessage) -> Bool {
        lhs.id == rhs.id &&
        lhs.message == rhs.message &&
        lhs.sentAt == rhs.sentAt
    }

    enum CodingKeys: String, CodingKey {
        case id, message
        case sessionId = "session_id"
        case senderId = "sender_id"
        case sentAt = "sent_at"
        case user = "users"
    }
}

struct ChatUser: Decodable {
    let id: Int
    let name: String
    let email: String?
}


struct NewChatMessage: Encodable {
    let sessionId: Int
    let senderId: Int
    let message: String

    enum CodingKeys: String, CodingKey {
        case sessionId = "session_id"
        case senderId = "sender_id"
        case message
    }
}


//отображение чатов в профиле
struct ChatSessionItem: Identifiable, Decodable {
    let id: Int
    let game: GameInfo
    let user: ChatUser?

    var lastMessageDate: String? // ← добавили

    struct GameInfo: Decodable {
        let id: Int
        let name: String
    }

    enum CodingKeys: String, CodingKey {
        case id
        case game = "games"
        case user = "users"
    }
}
