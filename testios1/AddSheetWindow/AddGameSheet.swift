import SwiftUI

struct AddGameSheet: View {
    @Binding var showSheet: Bool
    @State private var errorMessage: String?

    // переменные для добавления игры
    @State private var newName = ""
    @State private var newDescription = ""
    @State private var newReleaseDate = ""
    @State private var newGenre = ""
    @State private var newDeveloper = ""
    @State private var newPrice = ""
    @State private var newRating = ""
    @State private var newThubnail = ""

    //массивы для загрузки из бд
    @State private var genres: [Genre] = []
    @State private var developers: [Developer] = []
    @State private var images: [ImageData] = []

    @State private var selectedGenreId: Int?
    @State private var selectedDeveloperId: Int?

    @State private var selectedImageId: Int?
    @State private var selectedImageURL: URL?
    @State private var showAlert = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""

    var body: some View {
        NavigationView {
            Form {

                Section(header: Text("Инфо об игре")){
                    TextField("название", text: $newName)
                    TextField("описание", text: $newDescription)
                    TextField("дата релиза", text: $newReleaseDate)

                    Picker("Жанр", selection: $selectedGenreId) {
                        Text("выбери").tag(Int?.none)
                        ForEach(genres) { genre in
                            Text(genre.genreName).tag(Optional(genre.id))
                        }
                    }
                    Picker("Разработчик", selection: $selectedDeveloperId) {
                        Text("выбери").tag(Int?.none)
                        ForEach(developers) { developer in
                            Text(developer.developerName).tag(Optional(developer.id))
                        }
                    }
                    TextField("цена", text: $newPrice)
                        .keyboardType(.decimalPad)
                    TextField("рейтинг", text: $newRating)
                        .keyboardType(.numberPad)
                    // TextField("url", text: $newThubnail)

                    Picker("Изображение", selection: $selectedImageId) {
                        Text("Выбери изображение").tag(Int?.none)
                        ForEach(images) { image in
                            Text(image.filePath).tag(Optional(image.id))
                        }
                    }
                    .onChange(of: selectedImageId) { newValue in
                        if let selectedId = newValue,
                           let selected = images.first(where: { $0.id == selectedId }) {
                            let cleanedPath = selected.filePath.replacingOccurrences(of: "game-thumbnails/", with: "")
                            do {
                                let url = try SupabaseManager.shared.client.storage
                                    .from("game-thumbnails")
                                    .getPublicURL(path: cleanedPath)
                                selectedImageURL = url
                                print("URL выбранного изображения: \(url.absoluteString)")
                            } catch {
                                print("Ошибка получения URL: \(error)")
                            }
                        } else {
                            selectedImageURL = nil
                        }
                    }
                    if let imageURL = selectedImageURL {
                        AsyncImage(url: imageURL) { image in
                            image
                                .resizable()
                                .scaledToFit()
                                .frame(height: 200)
                        } placeholder: {
                            ProgressView()
                        }
                    }
                }
            }
            .navigationTitle("Добавить")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Сохранить") {
                        Task {
                            await addGame()
                        }
                    }
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") {
                        showSheet = false
                    }

                }
            }
            .alert(isPresented: $showAlert) {
                Alert(title: Text(alertTitle), message: Text(alertMessage), dismissButton: .default(Text("ОК")))
            }
        }
        .task {
            //            if let id = loggedInUserId {
            //                print("Logged in user ID from AppStorage: \(id)")
            //            } else {
            //                print("Нет loggedInUserId в AppStorage")
            //            }
            await fetchGenres()
            await fetchDevelopers()
            await fetchImages()

        }
    }

    func addGame() async {
        print("🔄 Начало добавления игры...")

        guard let price = Double(newPrice),
              let rating = Double(newRating),
              let genreId = selectedGenreId,
              let developerId = selectedDeveloperId,
              let thumbnailId = selectedImageId else {
            print("❌ Ошибка: Неверные данные.")
            alertTitle = "Ошибка"
            alertMessage = "Проверь правильность введённых данных: цена, рейтинг, жанр, разработчик и изображение."
            showAlert = true
            return
        }

        let newGame = NewGame(
            name: newName,
            description: newDescription,
            release_date: newReleaseDate,
            genre_id: genreId,
            developer_id: developerId,
            price: price,
            rating: rating,
            thumbnail_url_id: thumbnailId
        )

        do {
            print("📦 Отправка данных в Supabase...")
            let result = try await SupabaseManager.shared.client
                .from("games")
                .insert([newGame])
                .execute()

            alertTitle = "Успех"
            alertMessage = "Игра успешно добавлена!"
            showAlert = true
            showSheet = false

        } catch {
            alertTitle = "Ошибка Supabase"
            alertMessage = error.localizedDescription
            showAlert = true
        }
    }


    func fetchGenres() async {
        do {
            let response = try await SupabaseManager.shared.client
                .from("genres")
                .select()
                .execute()

            let decoder = JSONDecoder()
            genres = try decoder.decode([Genre].self, from: response.data)
        } catch {
            print("Ошибка загрузки жанров: \(error.localizedDescription)")
        }
    }

    func fetchDevelopers() async {
        do {
            let response = try await SupabaseManager.shared.client
                .from("developers")
                .select()
                .execute()

            let decoder = JSONDecoder()
            developers = try decoder.decode([Developer].self, from: response.data)
        } catch {
            print("Ошибка загрузки разработчиков: \(error.localizedDescription)")
        }
    }
    func fetchImages() async {
        do {
            let response = try await SupabaseManager.shared.client
                .from("images")
                .select()
                .execute()
            images = try JSONDecoder().decode([ImageData].self, from: response.data)
        } catch {
            print("Ошибка загрузки изображений: \(error)")
        }
    }
}
