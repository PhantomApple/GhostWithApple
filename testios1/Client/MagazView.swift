import SwiftUI
import SwiftUI

struct MagazView: View {
    let user: User
    @State private var search: String = ""
    @State private var searchNews: String = ""
    @Binding var navigationPath: NavigationPath
    @AppStorage("loggedInUserId") private var loggedInUserId: Int?
    @State private var games: [Game] = [] // Список игр
    @State private var news: [News] = [] // Список новостей

    @State private var isLoading = true // Индикатор загрузки
    @State private var errorMessage: String? // Сообщение об ошибке
    @EnvironmentObject var appState: AppState


    @State private var selectedFilter: Int = 0 // 0 – без сортировки, 1 – по возрастанию, 2 – по убыванию
    @State private var selectedView: Int = 0 // 0 – games, 1 – news
    @State private var selectedFilterNews: Int = 0 //  – новые, 1 – старые


    var filteredGames: [Game] {
        var result: [Game] = games

        if !search.isEmpty {
            result = result.filter {
                $0.name.localizedCaseInsensitiveContains(search)
            }
        }

        switch selectedFilter {
        case 1:
            result.sort { (first: Game, second: Game) in
                (first.price ?? 0) < (second.price ?? 0)
            }
        case 2:
            result.sort { (first: Game, second: Game) in
                (first.price ?? 0) > (second.price ?? 0)
            }
        default:
            break
        }

        return result
    }

    private var filteredNews: [News] {
        var result: [News] = news

        if !searchNews.isEmpty {
            result = result.filter {
                ($0.nameNews ?? "").localizedCaseInsensitiveContains(searchNews)
            }
        }

        switch selectedFilterNews {
        case 1:
            result.sort { (first: News, second: News) in
                (first.id ?? 0) > (second.id ?? 0)
            }
        case 2:
            result.sort { (first: News, second: News) in
                (first.id ?? 0) < (second.id ?? 0)
            }
        default:
            break
        }

        return result
    }



    var body: some View {
        if appState.loggedInUser == nil {
            ZStack {
                Image("ghost_in_ bath")
                    .resizable()
                // .scaledToFill()
                    .edgesIgnoringSafeArea(.all)
                    .overlay(Color.black.opacity(0.5))

                ProgressView("Нажми на Back...")
                    .font(.largeTitle)
                    .fontWeight(.bold)
            }
        } else {
            VStack {
                VStack(spacing: 20) {

                    HStack{

                        NavigationLink("Профиль", destination: ProfileView(user: user, navigationPath: $navigationPath))
                            .tint(.blue)

                        Picker("Категория", selection: $selectedView) {
                            Text("Игры").tag(0)
                            Text("Новости").tag(1)
                        }
                        .pickerStyle(.segmented)
                        .onChange(of: selectedView) { newValue in
                            Task {
                                isLoading = true
                                if newValue == 0 {
                                    await fetchGames()
                                } else {
                                    await fetchNews()
                                }
                            }
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .bold()

                    if selectedView == 0 {
//                        Text("👑 Привет, \(user.name)!")
//                            .font(.largeTitle)
//                            .bold()
                        HStack {

                            TextField("Поиск...", text: $search)
                                .textContentType(.none)
                                .autocapitalization(.none)
                                .autocorrectionDisabled(true)
                                .padding()
                                .background(Color(.secondarySystemBackground))
                                .cornerRadius(8)

                            Picker("Фильтр", selection: $selectedFilter) {
                                Text("-").tag(0)
                                Text("дешевле").tag(1)
                                Text("дороже").tag(2)

                            }
                            .pickerStyle(.segmented)
                        }
                    } else {
                        HStack {

                            TextField("Поиск...", text: $searchNews)
                                .textContentType(.none)
                                .autocapitalization(.none)
                                .autocorrectionDisabled(true)
                                .padding()
                                .background(Color(.secondarySystemBackground))
                                .cornerRadius(8)

                            Picker("Фильтр", selection: $selectedFilterNews) {
                                Text("старые").tag(0)
                                Text("новые").tag(1)
                            }

                            .pickerStyle(.segmented)
                        }
                    }
                }
                .padding()

                ScrollView { // Прокручиваемый список
                    if isLoading {
                        ProgressView("Загрузка...")
                    } else if let error = errorMessage {
                        VStack {
                            Text("Ошибка: \(error)")
                                .foregroundColor(.red)
                            Button("Повторить") {
                                Task {
                                    await fetchGames()
                                    await fetchNews()
                                }
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    } else {
                        LazyVStack(spacing: 10) { // Лениво загружаемый вертикальный список карточек
                            if selectedView == 0 {
                                ForEach(filteredGames) { game in
                                    NavigationLink(destination: GameInfoView(gameId: game.id)) {
                                        GameCardView(game: game)
                                            .padding()


                                    }
                                    .buttonStyle(.plain)
                                }
                            } else {
                                ForEach(filteredNews) { item in
                                    NavigationLink(destination: NewsCardView(news: item)) {
                                        NewsCardView(news: item)
                                        .padding()

                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                        }
                    }
                }
            }
            .navigationTitle("Игры") // всегда должен быть 1
            .navigationBarBackButtonHidden(true)
            .toolbar(.hidden, for: .navigationBar)
            .onAppear { // При появлении экрана загружаем данные
                Task {
                    await fetchGames()
                }
            }
        }
    }
    func fetchGames() async {
        do {
            // Запрашиваем игры из Supabase
            let response = try await SupabaseManager.shared.client
                .from("games")
                .select()
                .execute()

            // Для отладки: выводим JSON
            let jsonString = String(data: response.data, encoding: .utf8) ?? "Unable to convert data to string"
            print("Games JSON: \(jsonString)")

            // Декодируем JSON в массив Game
            let decoder = JSONDecoder()
            var games = try decoder.decode([Game].self, from: response.data)

            // Получаем все ID изображений
            let imageIds = games.compactMap { $0.thumbnailUrlId }
            print("Image IDs: \(imageIds)")

            if !imageIds.isEmpty {
                // Запрашиваем пути к изображениям одним запросом
                let imageResponse = try await SupabaseManager.shared.client
                    .from("images")
                    .select()
                    .in("id", values: imageIds)
                    .execute()

                // Для отладки: выводим JSON
                let imageJsonString = String(data: imageResponse.data, encoding: .utf8) ?? "Unable to convert data to string"
                print("Images JSON: \(imageJsonString)")

                // Декодируем JSON в массив ImageData
                let images = try decoder.decode([ImageData].self, from: imageResponse.data)

                // Создаём словарь для быстрого доступа к путям по ID
                let imagePaths = Dictionary(uniqueKeysWithValues: images.map {
                    ($0.id, $0.filePath) }
                )
                print("Image Paths: \(imagePaths)")


                // Обновляем URL для каждого изображения
                for index in games.indices {
                    if let thumbnailId = games[index].thumbnailUrlId,
                       let filePath = imagePaths[thumbnailId] {
                        do {
                            let cleanedPath = filePath.replacingOccurrences(of: "game-thumbnails/", with: "")
                            let publicURL = try SupabaseManager.shared.client.storage
                                .from("game-thumbnails")
                                .getPublicURL(path: cleanedPath)

                            games[index].thumbnailUrl = publicURL.absoluteString
                            print("Game \(games[index].name) URL: \(publicURL.absoluteString)")
                        } catch {
                            print("Error generating URL for game \(games[index].name): \(error)")
                        }
                    } else {
                        print("No thumbnail URL for game \(games[index].name)")
                    }
                }
            } else {
                print("No image IDs found for games")
            }

            self.games = games // Сохраняем игры
            self.isLoading = false // Отключаем индикатор загрузки
        } catch {
            print("Supabase error: \(error)")
            errorMessage = error.localizedDescription // Показываем ошибку
            isLoading = false
        }

    }

    func fetchNews() async {
        do {
            // Запрашиваем игры из Supabase
            let response = try await SupabaseManager.shared.client
                .from("news")
                .select()
                .execute()
            let jsonString = String(data: response.data, encoding: .utf8) ?? "Unable to convert data to string"
            print("Games JSON: \(jsonString)")
            let decoder = JSONDecoder()
            var news = try decoder.decode([News].self, from: response.data)
            let imageIds = news.compactMap { $0.thumbnailUrlId }
            print("Image IDs: \(imageIds)")

            if !imageIds.isEmpty {
                // Запрашиваем пути к изображениям одним запросом
                let imageResponse = try await SupabaseManager.shared.client
                    .from("images")
                    .select()
                    .in("id", values: imageIds)
                    .execute()

                // Для отладки: выводим JSON
                let imageJsonString = String(data: imageResponse.data, encoding: .utf8) ?? "Unable to convert data to string"
                print("Images JSON: \(imageJsonString)")
                let jsonString = String(data: response.data, encoding: .utf8) ?? "Unable to convert data to string"
                print("News raw JSON: \(jsonString)")

                // Декодируем JSON в массив ImageData
                let images = try decoder.decode([ImageData].self, from: imageResponse.data)

                // Создаём словарь для быстрого доступа к путям по ID
                let imagePaths = Dictionary(uniqueKeysWithValues: images.map {
                    ($0.id, $0.filePath) }
                )
                print("Image Paths: \(imagePaths)")

                for index in news.indices {
                    if let thumbnailId = news[index].thumbnailUrlId,
                       let filePath = imagePaths[thumbnailId] {
                        do {
                            let cleanedPath = filePath.replacingOccurrences(of: "game-thumbnails/", with: "")
                            let publicURL = try SupabaseManager.shared.client.storage
                                .from("game-thumbnails")
                                .getPublicURL(path: cleanedPath)

                            news[index].thumbnailUrl = publicURL.absoluteString
                            print("News \(news[index].nameNews) URL: \(publicURL.absoluteString)")
                        } catch {
                            print("Error generating URL for news \(news[index].nameNews): \(error)")
                        }
                    } else {
                        print("No thumbnail URL for news \(news[index].nameNews)")
                    }
                }
            } else {
                print("No image IDs found for games")
            }

            self.news = news // Сохраняем игры
            self.isLoading = false // Отключаем индикатор загрузки
        } catch {
            print("Supabase error: \(error)")
            errorMessage = error.localizedDescription // Показываем ошибку
            isLoading = false
        }

    }

}

//#Preview {
//    MagazView(
//        user: User(id: 1, name: "John", email: "john@example.com", passwordHash: "hashed_john123", registeredAt: "2025-04-20T14:37:00.547593+00:00", userType: .client),
//        navigationPath: .constant(NavigationPath())
//    )
//}
