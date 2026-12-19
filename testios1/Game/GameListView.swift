
import SwiftUI

struct GameListView: View {
    @State private var games: [Game] = []
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var searchText = ""


    //для редактирования
    @EnvironmentObject private var appState: AppState

    @State private var selectedGame: Game?

    private var canEditContent: Bool {
        let role = appState.loggedInUser?.userType
        return role == .admin || role == .manager
    }
    //


    private var filteredGames: [Game] {
        guard !searchText.isEmpty else { return games }

        return games.filter {
            $0.name.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        ZStack {
            Image("ghost_in_garden")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            Color.black.opacity(0.65)
                .ignoresSafeArea()

            Circle()
                .fill(Color.cyan.opacity(0.15))
                .frame(width: 220, height: 220)
                .blur(radius: 90)
                .offset(x: 150, y: -300)

            Circle()
                .fill(Color.blue.opacity(0.15))
                .frame(width: 250, height: 250)
                .blur(radius: 100)
                .offset(x: -150, y: 300)

            ScrollView {
                VStack(spacing: 20) {
                    header

                    searchField

                    if isLoading {
                        loadingView
                    } else if let error = errorMessage {
                        errorView(error)
                    } else if filteredGames.isEmpty {
                        emptyView
                    } else {
                        LazyVStack(spacing: 16) {




                            ForEach(filteredGames) { game in

                                HStack(spacing: 10) {

                                    NavigationLink {
                                        GameInfoView(gameId: game.id)
                                    } label: {

                                        GameCardView(game: game)
                                            .frame(maxWidth: .infinity)
                                            .background(.ultraThinMaterial)
                                            .background(Color.black.opacity(0.25))
                                            .clipShape(RoundedRectangle(cornerRadius: 22))
                                            .overlay {
                                                RoundedRectangle(cornerRadius: 22)
                                                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
                                            }
                                            .contentShape(RoundedRectangle(cornerRadius: 22))
                                    }
                                    .buttonStyle(.plain)
                                    .frame(maxWidth: .infinity)

                                    // Кнопка редактирования
                                    Group {
                                        if canEditContent {
                                            Button {
                                                selectedGame = game
                                            } label: {
                                                Image(systemName: "pencil")
                                                    .font(.system(size: 17, weight: .semibold))
                                                    .foregroundStyle(.cyan)
                                                    .frame(width: 46, height: 46)
                                                    .background(Color.cyan.opacity(0.13))
                                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                                                    .overlay {
                                                        RoundedRectangle(cornerRadius: 14)
                                                            .stroke(Color.cyan.opacity(0.3), lineWidth: 1)
                                                    }
                                            }
                                            .buttonStyle(.plain)
                                        } else {
                                            Color.clear
                                                .frame(width: 46, height: 46)
                                        }
                                    }
                                    .frame(width: 46)
                                }
                                .frame(maxWidth: .infinity)
                            }



                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 20)
                .padding(.bottom, 30)
            }
        }
        .navigationTitle("Игры")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $selectedGame) { game in
            EditGameSheet(game: game) {
                Task {
                    await fetchGames()
                }
            }
        }
        .task {
            await fetchGames()
        }
    }

    private var header: some View {
        HStack(spacing: 15) {
            ZStack {
                RoundedRectangle(cornerRadius: 17)
                    .fill(
                        LinearGradient(
                            colors: [.cyan.opacity(0.8), .blue.opacity(0.7)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 58, height: 58)

                Image(systemName: "gamecontroller.fill")
                    .font(.system(size: 25, weight: .semibold))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text("Каталог игр")
                    .font(.title2.bold())
                    .foregroundColor(.white)

                Text("Исследуйте игровую коллекцию")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.65))

                Text("Всего игр: \(games.count)")
                    .font(.caption2.weight(.medium))
                    .foregroundColor(.cyan)
            }

            Spacer()
        }
        .padding(17)
        .background(.ultraThinMaterial)
        .background(Color.black.opacity(0.25))
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay {
            RoundedRectangle(cornerRadius: 24)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        }
    }

    private var searchField: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.cyan)

            TextField("Поиск игр...", text: $searchText)
                .foregroundColor(.white)
                .tint(.cyan)

            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.white.opacity(0.6))
                }
            }
        }
        .padding(15)
        .background(.ultraThinMaterial)
        .background(Color.black.opacity(0.25))
        .clipShape(RoundedRectangle(cornerRadius: 17))
        .overlay {
            RoundedRectangle(cornerRadius: 17)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        }
    }

    private var loadingView: some View {
        VStack(spacing: 14) {
            ProgressView()
                .tint(.cyan)
                .scaleEffect(1.3)

            Text("Загрузка игр...")
                .foregroundColor(.white.opacity(0.7))
        }
        .frame(maxWidth: .infinity)
        .padding(35)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 22))
    }

    private func errorView(_ error: String) -> some View {
        VStack(spacing: 15) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 35))
                .foregroundColor(.orange)

            Text("Не удалось загрузить игры")
                .font(.headline)
                .foregroundColor(.white)

            Text(error)
                .font(.caption)
                .foregroundColor(.white.opacity(0.65))
                .multilineTextAlignment(.center)

            Button {
                Task { await fetchGames() }
            } label: {
                Label("Повторить", systemImage: "arrow.clockwise")
                    .font(.subheadline.bold())
                    .foregroundColor(.white)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 12)
                    .background(
                        LinearGradient(
                            colors: [.cyan, .blue],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .clipShape(Capsule())
            }
        }
        .frame(maxWidth: .infinity)
        .padding(25)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 22))
    }

    private var emptyView: some View {
        VStack(spacing: 12) {
            Image(systemName: "gamecontroller")
                .font(.system(size: 40))
                .foregroundColor(.cyan.opacity(0.8))

            Text(searchText.isEmpty ? "Игр пока нет" : "Ничего не найдено")
                .font(.headline)
                .foregroundColor(.white)

            Text(searchText.isEmpty
                 ? "Здесь появится игровая коллекция"
                 : "Попробуйте изменить поисковый запрос")
                .font(.caption)
                .foregroundColor(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
        .padding(35)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 22))
    }

    @MainActor
    private func fetchGames() async {
        isLoading = true
        errorMessage = nil

        do {
            let response = try await SupabaseManager.shared.client
                .from("games")
                .select()
                .execute()

            let decoder = JSONDecoder()
            var fetchedGames = try decoder.decode([Game].self, from: response.data)

            let imageIds = fetchedGames.compactMap { $0.thumbnailUrlId }

            if !imageIds.isEmpty {
                let imageResponse = try await SupabaseManager.shared.client
                    .from("images")
                    .select()
                    .in("id", values: imageIds)
                    .execute()

                let images = try decoder.decode([ImageData].self, from: imageResponse.data)

                let imagePaths = Dictionary(
                    uniqueKeysWithValues: images.map { ($0.id, $0.filePath) }
                )

                for index in fetchedGames.indices {
                    if let thumbnailId = fetchedGames[index].thumbnailUrlId,
                       let filePath = imagePaths[thumbnailId] {

                        let cleanedPath = filePath.replacingOccurrences(
                            of: "game-thumbnails/",
                            with: ""
                        )

                        do {
                            let publicURL = try SupabaseManager.shared.client.storage
                                .from("game-thumbnails")
                                .getPublicURL(path: cleanedPath)

                            fetchedGames[index].thumbnailUrl = publicURL.absoluteString
                        } catch {
                            print("Ошибка URL игры: \(error)")
                        }
                    }
                }
            }

            games = fetchedGames
            isLoading = false

        } catch {
            print("Ошибка загрузки игр: \(error)")
            errorMessage = error.localizedDescription
            isLoading = false
        }
    }
}
