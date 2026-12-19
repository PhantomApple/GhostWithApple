
import SwiftUI

private struct UpdateGame: Encodable {
    let name: String
    let description: String
    let release_date: String
    let genre_id: Int
    let developer_id: Int
    let price: Double
    let rating: Double
    let thumbnail_url_id: Int?
}

struct EditGameSheet: View {
    @Environment(\.dismiss) private var dismiss

    let game: Game
    let onSaved: () -> Void

    @State private var name: String
    @State private var gameDescription: String
    @State private var releaseDate: String
    @State private var price: String
    @State private var rating: String

    @State private var genres: [Genre] = []
    @State private var developers: [Developer] = []
    @State private var images: [ImageData] = []

    @State private var selectedGenreId: Int?
    @State private var selectedDeveloperId: Int?
    @State private var selectedImageId: Int?
    @State private var selectedImageURL: URL?

    @State private var isSaving = false
    @State private var showAlert = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""

    init(game: Game, onSaved: @escaping () -> Void) {
        self.game = game
        self.onSaved = onSaved

        _name = State(initialValue: game.name)
        _gameDescription = State(initialValue: game.description ?? "")
        _releaseDate = State(initialValue: game.releaseDate ?? "")
        _price = State(initialValue: game.price.map { String($0) } ?? "")
        _rating = State(initialValue: game.rating.map { String($0) } ?? "")

        _selectedGenreId = State(initialValue: game.genreId)
        _selectedDeveloperId = State(initialValue: game.developerId)
        _selectedImageId = State(initialValue: game.thumbnailUrlId)
    }

    var body: some View {
        NavigationView {
            Form {
                Section("Информация об игре") {
                    TextField("Название", text: $name)

                    TextField("Описание", text: $gameDescription, axis: .vertical)
                        .lineLimit(4...8)

                    TextField("Дата релиза", text: $releaseDate)

                    TextField("Цена", text: $price)
                        .keyboardType(.decimalPad)

                    TextField("Рейтинг", text: $rating)
                        .keyboardType(.decimalPad)
                }

                Section("Категории") {
                    Picker("Жанр", selection: $selectedGenreId) {
                        Text("Выберите жанр").tag(Int?.none)

                        ForEach(genres) { genre in
                            Text(genre.genreName)
                                .tag(Optional(genre.id))
                        }
                    }

                    Picker("Разработчик", selection: $selectedDeveloperId) {
                        Text("Выберите разработчика").tag(Int?.none)

                        ForEach(developers) { developer in
                            Text(developer.developerName)
                                .tag(Optional(developer.id))
                        }
                    }
                }

                Section("Обложка игры") {
                    Picker("Изображение", selection: $selectedImageId) {
                        Text("Без изменений / не выбрано")
                            .tag(Int?.none)

                        ForEach(images) { image in
                            Text(image.filePath)
                                .tag(Optional(image.id))
                        }
                    }
                    .onChange(of: selectedImageId) { newValue in
                        updateImagePreview(id: newValue)
                    }

                    if let imageURL = selectedImageURL {
                        AsyncImage(url: imageURL) { image in
                            image
                                .resizable()
                                .scaledToFit()
                                .frame(maxWidth: .infinity)
                                .frame(height: 200)
                        } placeholder: {
                            ProgressView()
                                .frame(maxWidth: .infinity)
                                .frame(height: 200)
                        }
                    }
                }
            }
            .navigationTitle("Редактировать игру")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        Task {
                            await updateGame()
                        }
                    } label: {
                        if isSaving {
                            ProgressView()
                        } else {
                            Text("Сохранить")
                        }
                    }
                    .disabled(isSaving)
                }
            }
            .alert(alertTitle, isPresented: $showAlert) {
                Button("ОК") {}
            } message: {
                Text(alertMessage)
            }
        }
        .task {
            await loadData()
        }
        .preferredColorScheme(.dark)
    }

    @MainActor
    private func loadData() async {
        do {
            async let genreResponse = SupabaseManager.shared.client
                .from("genres")
                .select()
                .execute()

            async let developerResponse = SupabaseManager.shared.client
                .from("developers")
                .select()
                .execute()

            async let imageResponse = SupabaseManager.shared.client
                .from("images")
                .select()
                .execute()

            let (genreResult, developerResult, imageResult) =
                try await (genreResponse, developerResponse, imageResponse)

            genres = try JSONDecoder().decode(
                [Genre].self,
                from: genreResult.data
            )

            developers = try JSONDecoder().decode(
                [Developer].self,
                from: developerResult.data
            )

            images = try JSONDecoder().decode(
                [ImageData].self,
                from: imageResult.data
            )

            updateImagePreview(id: selectedImageId)

        } catch {
            print("Ошибка загрузки данных редактирования: \(error)")
            alertTitle = "Ошибка"
            alertMessage = error.localizedDescription
            showAlert = true
        }
    }

    private func updateImagePreview(id: Int?) {
        guard let id,
              let selected = images.first(where: { $0.id == id }) else {
            selectedImageURL = nil
            return
        }

        let cleanedPath = selected.filePath.replacingOccurrences(
            of: "game-thumbnails/",
            with: ""
        )

        do {
            selectedImageURL = try SupabaseManager.shared.client.storage
                .from("game-thumbnails")
                .getPublicURL(path: cleanedPath)
        } catch {
            print("Ошибка получения изображения: \(error)")
            selectedImageURL = nil
        }
    }

    @MainActor
    private func updateGame() async {
        let normalizedPrice = price.replacingOccurrences(of: ",", with: ".")
        let normalizedRating = rating.replacingOccurrences(of: ",", with: ".")

        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              let priceValue = Double(normalizedPrice),
              let ratingValue = Double(normalizedRating),
              let genreId = selectedGenreId,
              let developerId = selectedDeveloperId else {

            alertTitle = "Проверьте данные"
            alertMessage = "Заполните название, цену, рейтинг, жанр и разработчика."
            showAlert = true
            return
        }

        guard priceValue >= 0,
              (0...10).contains(ratingValue) else {
            alertTitle = "Некорректные данные"
            alertMessage = "Цена не может быть отрицательной, рейтинг должен быть от 0 до 10."
            showAlert = true
            return
        }

        let updatedGame = UpdateGame(
            name: name,
            description: gameDescription,
            release_date: releaseDate,
            genre_id: genreId,
            developer_id: developerId,
            price: priceValue,
            rating: ratingValue,
            thumbnail_url_id: selectedImageId
        )

        isSaving = true
        defer { isSaving = false }

        do {
            try await SupabaseManager.shared.client
                .from("games")
                .update(updatedGame)
                .eq("id", value: game.id)
                .execute()

            onSaved()
            dismiss()

        } catch {
            alertTitle = "Ошибка сохранения"
            alertMessage = error.localizedDescription
            showAlert = true
        }
    }
}
