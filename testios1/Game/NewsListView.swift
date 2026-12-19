
import SwiftUI

struct NewsListView: View {
    @EnvironmentObject private var appState: AppState

    @State private var news: [News] = []
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var searchText = ""

    private var filteredNews: [News] {
        guard !searchText.isEmpty else { return news }

        return news.filter {
            $0.nameNews?.localizedCaseInsensitiveContains(searchText) ?? false
        }
    }

    //для редактирования
    @State private var selectedNews: News?

    private var canEditContent: Bool {
        let role = appState.loggedInUser?.userType
        return role == .admin || role == .manager
    }
    //
    @State private var confirmingDeleteId: Int?
    @State private var isDeleting = false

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
                    } else if filteredNews.isEmpty {
                        emptyView
                    } else {
                        LazyVStack(spacing: 16) {
                            ForEach(filteredNews, id: \.id) { item in
                                HStack(spacing: 10) {

                                    NavigationLink {
                                        NewsDetailView(news: item)
                                    } label: {
                                        NewsCardView(news: item)
                                    }
                                    .buttonStyle(.plain)
                                    .frame(maxWidth: .infinity)

                                    if canEditContent {
                                        VStack(spacing: 8) {

                                            // Редактирование новости
                                            Button {
                                                selectedNews = item
                                            } label: {
                                                Image(systemName: "pencil")

                                                    .fixedSize()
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
                                            .disabled(isDeleting)

                                            // Удаление новости с подтверждением
                                            Button {

                                                if confirmingDeleteId == item.id {

                                                    guard !isDeleting else { return }

                                                    isDeleting = true

                                                    Task { @MainActor in
                                                        await deleteNews(item)

                                                        isDeleting = false

                                                        withAnimation(.easeInOut(duration: 0.25)) {
                                                            confirmingDeleteId = nil
                                                        }
                                                    }

                                                } else {

                                                    withAnimation(.easeInOut(duration: 0.25)) {
                                                        confirmingDeleteId = item.id
                                                    }

                                                    Task {
                                                        try? await Task.sleep(for: .seconds(5))

                                                        await MainActor.run {
                                                            withAnimation(.easeInOut(duration: 0.25)) {
                                                                if confirmingDeleteId == item.id {
                                                                    confirmingDeleteId = nil
                                                                }
                                                            }
                                                        }
                                                    }
                                                }

                                            }

                                            label: {
                                                HStack(spacing: 8) {

                                                    if isDeleting && confirmingDeleteId == item.id {
                                                        ProgressView()
                                                            .tint(.white)
                                                    } else {
                                                        Image(
                                                            systemName: confirmingDeleteId == item.id
                                                            ? "questionmark.circle.fill"
                                                            : "trash.fill"
                                                        )


                                                        if confirmingDeleteId == item.id {
                                                            Text("Вы уверены?")
                                                        }
                                                    }
                                                }
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundStyle(.white)
                                                .frame(
                                                    minWidth: confirmingDeleteId == item.id ? 115 : 46,
                                                    minHeight: 46
                                                )

                                                .background {
                                                    RoundedRectangle(cornerRadius: 13)
                                                        .fill(
                                                            confirmingDeleteId == item.id
                                                            ? Color.orange.opacity(0.25)
                                                            : Color.red.opacity(0.18)
                                                        )
                                                        .overlay {
                                                            RoundedRectangle(cornerRadius: 13)
                                                                .stroke(
                                                                    confirmingDeleteId == item.id
                                                                    ? Color.orange.opacity(0.6)
                                                                    : Color.red.opacity(0.45),
                                                                    lineWidth: 1
                                                                )
                                                        }
                                                }
                                            }
                                            .disabled(isDeleting)
                                            .buttonStyle(.plain)
                                            .animation(
                                                .easeInOut(duration: 0.25),
                                                value: confirmingDeleteId
                                            )
                                        }
                                    }
                                }
                            }

                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 20)
                .padding(.bottom, 30)
            }
        }
        .navigationTitle("Новости")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $selectedNews) { item in
            EditNewsSheet(news: item) {
                Task {
                    await fetchNews()
                }
            }
        }
        .task {
            await fetchNews()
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

                Image(systemName: "newspaper.fill")
                    .font(.system(size: 25, weight: .semibold))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text("Новости")
                    .font(.title2.bold())
                    .foregroundColor(.white)

                Text("Последние события и обновления")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.65))

                // Количество новостей скрыто для клиентов
                if appState.loggedInUser?.userType != .client {
                    Text("Всего новостей: \(news.count)")
                        .font(.caption2.weight(.medium))
                        .foregroundColor(.cyan)
                }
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

            TextField("Поиск новостей...", text: $searchText)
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

            Text("Загрузка новостей...")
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

            Text("Не удалось загрузить новости")
                .font(.headline)
                .foregroundColor(.white)

            Text(error)
                .font(.caption)
                .foregroundColor(.white.opacity(0.65))
                .multilineTextAlignment(.center)

            Button {
                Task { await fetchNews() }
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
            Image(systemName: "newspaper")
                .font(.system(size: 40))
                .foregroundColor(.cyan.opacity(0.8))

            Text(searchText.isEmpty ? "Новостей пока нет" : "Ничего не найдено")
                .font(.headline)
                .foregroundColor(.white)

            Text(searchText.isEmpty
                 ? "Здесь появятся последние новости"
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
    private func fetchNews() async {
        isLoading = true
        errorMessage = nil

        do {
            let response = try await SupabaseManager.shared.client
                .from("news")
                .select()
                .order("datacreation", ascending: false)
                .execute()

            let decoder = JSONDecoder()
            var fetchedNews = try decoder.decode([News].self, from: response.data)

            let imageIds = fetchedNews.compactMap { $0.thumbnailUrlId }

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

                for index in fetchedNews.indices {
                    if let thumbnailId = fetchedNews[index].thumbnailUrlId,
                       let filePath = imagePaths[thumbnailId] {

                        let cleanedPath = filePath.replacingOccurrences(
                            of: "game-thumbnails/",
                            with: ""
                        )

                        do {
                            let publicURL = try SupabaseManager.shared.client.storage
                                .from("game-thumbnails")
                                .getPublicURL(path: cleanedPath)

                            fetchedNews[index].thumbnailUrl = publicURL.absoluteString
                        } catch {
                            print("Ошибка URL новости: \(error)")
                        }
                    }
                }
            }

            news = fetchedNews
            isLoading = false

        } catch {
            print("Ошибка загрузки новостей: \(error)")
            errorMessage = error.localizedDescription
            isLoading = false
        }
    }


@MainActor
private func deleteNews(_ item: News) async {

    do {
        try await SupabaseManager.shared.client
            .from("news")
            .delete()
            .eq("newsid", value: item.id)
            .execute()

        news.removeAll { $0.id == item.id }

        print("Новость успешно удалена: \(item.id)")

    } catch {
        print("Ошибка удаления новости: \(error)")
        errorMessage = error.localizedDescription
    }
}

}

#Preview {
    NavigationStack {
        NewsListView()
            .environmentObject(AppState())
    }
}
