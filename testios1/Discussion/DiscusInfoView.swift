import SwiftUI

struct DiscusInfoView: View {
    let gameId: Int?
    let discussionId: Int
    @State private var discussions: [Discussion] = []
    @State private var game: Game?
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var comment: String = ""
    @State private var messages: [DiscussionMessage] = []

    @State private var discussionTitle: String = ""
    @State private var discussionDescription: String = ""

    @AppStorage("loggedInUserId") var loggedInUserId: Int?

    var body: some View {
        ScrollView {
            if isLoading {
                ProgressView("Загрузка обсуждения...")
            } else if let errorMessage = errorMessage {
                VStack {
                    Text("Ошибка: \(errorMessage)").foregroundColor(.red)
                    Button("Повторить") {
                        Task { await fetchDiscussions() }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                }
            } else {
                VStack(alignment: .leading, spacing: 16) {
                    // Название игры
                    if let game = game {
                        HStack(spacing: 10) {
                            Image(systemName: "gamecontroller.fill")
                                .foregroundColor(.cyan)

                            Text(game.name)
                                .font(.title2.bold())
                                .foregroundColor(.primary)
                        }
                    }

                    // Карточка темы обсуждения
                    VStack(alignment: .leading, spacing: 10) {
                        Label("ТЕМА ОБСУЖДЕНИЯ", systemImage: "bubble.left.and.bubble.right.fill")
                            .font(.caption.bold())
                            .foregroundColor(.cyan)

                        Text(discussionTitle)
                            .font(.title3.bold())
                            .foregroundColor(.primary)

                        Text(discussionDescription)
                            .font(.body)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                    Divider()

                    Text("Сообщения")
                        .font(.headline)

                    ForEach(messages, id: \.id) { msg in
                        VStack(alignment: .leading) {
                            Text(msg.message)
                            Text("\(msg.user?.name ?? "Пользователь"), \(formatDate(from: msg.createdAt))")
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                        .padding(8)
                        .background(Color(.tertiarySystemBackground))
                        .cornerRadius(6)
                    }

                    HStack {
                        TextField("Добавить комментарий...", text: $comment)
                            .textFieldStyle(.roundedBorder)
                            .onSubmit { // отправка на Ввод
                                Task {
                                    if !comment.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && comment.count <= 500 {
                                        do {
                                            try await addComment()
                                        } catch {
                                            errorMessage = error.localizedDescription
                                        }
                                    } else if comment.count > 500 {
                                        errorMessage = "Сообщение слишком длинное (максимум 500 символов)"
                                    } else {
                                     //   errorMessage = "Сообщение не может быть пустым"
                                    }
                                }
                            }

                        if !comment.isEmpty {
                            Button(action: { comment = "" }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.red)
                            }
                        }

                        Button("✍️") {
                            Task {
                                if !comment.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && comment.count <= 500 {
                                    do {
                                        try await addComment()
                                    } catch {
                                        errorMessage = error.localizedDescription
                                    }
                                } else if comment.count > 500 {
                                    errorMessage = "Сообщение слишком длинное (максимум 500 символов)"
                                } else {
                                   // errorMessage = "Сообщение не может быть пустым"
                                }
                            }
                        }
                        .tint(.green)
                        .buttonStyle(.borderedProminent)
                        .bold()


                    }
                    .padding(8)
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(8)
                }

            }
        }
        .navigationTitle("Обсуждение")
        .onAppear {
            Task { await fetchDiscussions()
                await fetchMessages()}
        }
    }
    func formatDate(from string: String) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSSSS"
        formatter.timeZone = TimeZone(secondsFromGMT: 0)

        guard let date = formatter.date(from: string) else {
            return string // fallback
        }

        let displayFormatter = DateFormatter()
        displayFormatter.dateFormat = "d MMMM yyyy, HH:mm"
        displayFormatter.locale = Locale(identifier: "ru_RU")

        return displayFormatter.string(from: date)
    }



    func fetchMessages() async {
        do {
            let response = try await SupabaseManager.shared.client
                .from("discussionmessage")
                .select("messageid, discusid, message, createdat, public_user_profiles(id, name)")
                .eq("discusid", value: discussionId)
                .order("createdat", ascending: true)
                .execute()

            let decoder = JSONDecoder()

            let result = try decoder.decode(
                [DiscussionMessage].self,
                from: response.data
            )

            messages = result

        } catch {
            print("Ошибка загрузки сообщений: \(error)")
            errorMessage = "Не удалось загрузить сообщения: \(error.localizedDescription)"
        }
    }




    func fetchDiscussions() async {
        isLoading = true
        errorMessage = nil

        do {
            let response = try await SupabaseManager.shared.client
                .from("discussion")
                .select("*, public_user_profiles(id, name), games(id, name)")
                .eq("discusid", value: discussionId)
                .single()
                .execute()

            let result = try JSONDecoder().decode(
                Discussion.self,
                from: response.data
            )

            discussions = [result]
            discussionTitle = result.nameOpis
            discussionDescription = result.opis

            if let gameInfo = result.game {
                game = Game(
                    id: gameInfo.id,
                    name: gameInfo.name,
                    description: nil,
                    releaseDate: nil,
                    genreId: nil,
                    developerId: nil,
                    price: nil,
                    rating: nil,
                    thumbnailUrlId: nil,
                    thumbnailUrl: nil,
                    genre: nil,
                    developer: nil
                )
            }

        } catch {
            print("Ошибка загрузки обсуждения: \(error)")
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func addComment() async throws {
        guard let userId = loggedInUserId else {
            errorMessage = "Пользователь не авторизован"
            return
        }

        let newMessage = NewMessage(
            discusid: discussionId,
            userid: userId,
            message: comment
        )

        do{
            let _ = try await SupabaseManager.shared.client
                .from("discussionmessage")
                .insert(newMessage)
                .execute()

            comment = ""
            await fetchMessages()
        } catch {
            print("error: \(error)")
            errorMessage = "не удалось отправить сообщение: \(error)"
        }
    }
}
