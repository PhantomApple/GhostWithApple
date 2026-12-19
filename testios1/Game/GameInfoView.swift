import SwiftUI

struct GameInfoView: View {
    let gameId: Int

    @State private var game: Game?
    @State private var isLoading = true
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {

            if isLoading {
                ProgressView("Загрузка игры...")
            } else if let error = errorMessage {
                VStack {
                    Text("Ошибка: \(error)").foregroundColor(.red)
                    Button("Повторить") {
                        Task { await fetchGame() }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                }
            } else if let game = game {
                VStack(spacing: 16) {
                    if let imageUrl = game.thumbnailUrl, let url = URL(string: imageUrl) {
                        AsyncImage(url: url) { image in
                            image.resizable().aspectRatio(contentMode: .fit)
                        } placeholder: {
                            ProgressView()
                        }
                        .frame(maxWidth: .infinity)
                        .cornerRadius(10)
                    }

                    Text(game.name)
                        .font(.largeTitle)
                        .bold()
                    if let dateString = game.releaseDate {
                        Text("Дата выхода: \(formatDate(from: dateString))")
                            .font(.headline/*.caption*/)

                    }


                    HStack{
                        if let genre = game.genre {
                            Text("Жанр: \(genre.genreName)")
                        }
                        Spacer()
                        Text("Рейтинг: \(game.rating.map { String($0) } ?? "N/A")/10")
                    }
                    .font(.headline/*.caption*/)


                    if let developer = game.developer {
                        Text("Разработчик: \(developer.developerName)")
                        Text("веб-сайт: \(developer.developerWeb)")
                            .foregroundColor(.blue)
                    }

                    HStack {
                        HStack{
                            Text("Цена: \(game.price != nil ? String(game.price!) : "Бесплатно")")

                        }

                        .padding(8)
                        //.background(Color(.secondarySystemBackground))
                        .cornerRadius(8)
                        Spacer()

                        HStack {
                            Text("добавить в")
                            NavigationLink("🛒 Корзину", destination: ChatBuyLauncher(gameId: game.id, gameName: game.name))
                                .tint(.green)
                                .buttonStyle(.borderedProminent)
                                .bold()
                                .foregroundColor(.white)
                                .background(
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color(.systemBackground))
                                        .shadow(radius: 2)
                                )
                        }

                        .padding(8)
                        .background(Color(.secondarySystemBackground))
                        .cornerRadius(8)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color(.systemBackground))
                                .shadow(radius: 2)
                        )
                    }
                    .font(.headline/*.caption*/)


                    Text(game.description ?? "Описание недоступно")
                        .font(.body)
                        .multilineTextAlignment(.leading)

                    Spacer()

                    HStack {
                        Text("просмотреть ")
                        NavigationLink("📣 Обсуждения", destination: DiscusView(gameId: game.id))
                            .tint(.blue)
                            .buttonStyle(.borderedProminent)
                            .bold()
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color(.systemBackground))
                                    .shadow(radius: 2)
                            )

                    }
                    .padding(8)
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(8)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color(.systemBackground))
                            .shadow(radius: 2)
                    )
                    Spacer()
                }

                .padding()
            }
        }
        .navigationTitle("Инфо об игре")
        .onAppear {
            Task { await fetchGame() }
        }
    }

    func formatDate(from string: String) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd" // или как приходит
        if let date = formatter.date(from: string) {
            formatter.dateStyle = .long
            return formatter.string(from: date)
        }
        return string
    }

    func fetchGame() async {
        isLoading = true
        errorMessage = nil

        do {
            let response = try await SupabaseManager.shared.client
                .from("games")
                .select("""
                    *,
                    genres ( genre_id, genre_name ),
                    developers ( developer_id, developer_name, website_url)
                """)

                .eq("id", value: gameId)
                .single()
                .execute()

            let jsonString = String(data: response.data, encoding: .utf8) ?? "Unable to convert data to string"
            //print("Game JSON: (jsonString)")

            let decoder = JSONDecoder()
            var game = try decoder.decode(Game.self, from: response.data)

            if let thumbId = game.thumbnailUrlId {
                let imageResponse = try await SupabaseManager.shared.client
                    .from("images")
                    .select()
                    .eq("id", value: thumbId)
                    .single()
                    .execute()

                let imageJsonString = String(data: imageResponse.data, encoding: .utf8) ?? "Unable to convert data to string"
               // print("Image JSON: (imageJsonString)")

                let image = try decoder.decode(ImageData.self, from: imageResponse.data)
                let cleanedPath = image.filePath.replacingOccurrences(of: "game-thumbnails/", with: "")
                let publicURL = try SupabaseManager.shared.client.storage
                    .from("game-thumbnails")
                    .getPublicURL(path: cleanedPath)
                game.thumbnailUrl = publicURL.absoluteString

            }


            self.game = game
        } catch {
            print("Fetch erroe: \(error)")
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }
}
