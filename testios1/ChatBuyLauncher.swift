import SwiftUI

struct ChatBuyLauncher: View {
    let gameId: Int
    let gameName: String

    @AppStorage("loggedInUserId") private var loggedInUserId: Int?
    @State private var sessionId: Int?
    @State private var isLoading = true
    @State private var errorMessage: String?

    var body: some View {
        Group {
            if let sessionId = sessionId {
                ChatBuy(sessionId: sessionId, gameName: gameName)
            } else if let errorMessage = errorMessage {
                Text("Ошибка: \(errorMessage)")
            } else {
                ProgressView("Открытие чата...")
            }
        }
        .onAppear {
            Task { await findOrCreateSession() }
        }
    }

    func findOrCreateSession() async {
        guard let userId = loggedInUserId else {
            errorMessage = "Пользователь не авторизован"
            return
        }

        do {
            // Попробовать найти существующую сессию
            let response = try await SupabaseManager.shared.client
                .from("chat_sessions")
                .select("id")
                .eq("user_id", value: userId)
                .eq("game_id", value: gameId)
                .limit(1)
                .execute()

            let result = try JSONDecoder().decode([[String: Int]].self, from: response.data)

            if let existing = result.first?["id"] {
                self.sessionId = existing
            } else {
                // Если нет — создать
                let insert = [
                    "game_id": gameId,
                    "user_id": userId
                ]
                let insertResponse = try await SupabaseManager.shared.client
                    .from("chat_sessions")
                    .insert(insert)
                    .select("id")
                    .single()
                    .execute()

                let created = try JSONDecoder().decode([String: Int].self, from: insertResponse.data)
                self.sessionId = created["id"]
            }
        } catch {
            errorMessage = "Ошибка загрузки/создания сессии: \(error.localizedDescription)"
        }

        isLoading = false
    }
}
