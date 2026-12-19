
import SwiftUI
import PostgREST

struct ChatsBuy: View {

    let user: User

    @Binding var navigationPath: NavigationPath

    @State private var search = ""

    @AppStorage("loggedInUserId")
    private var loggedInUserId: Int?

    @EnvironmentObject var appState: AppState

    @State private var chatSessions: [ChatSessionItem] = []
    @State private var isLoadingChats = true
    @State private var chatError: String?

    @State private var selectedFilter = 0

    // MARK: - Поиск и сортировка

    var filteredChats: [ChatSessionItem] {
        var result = chatSessions

        if !search.isEmpty {
            result = result.filter {
                $0.game.name.localizedCaseInsensitiveContains(search) ||
                ($0.user?.name.localizedCaseInsensitiveContains(search) ?? false) ||
                ($0.user?.email?.localizedCaseInsensitiveContains(search) ?? false) ||
                ($0.lastMessageDate?.formattedChatDate().localizedCaseInsensitiveContains(search) ?? false)
            }
        }

        switch selectedFilter {
        case 1:
            result.sort { $0.id < $1.id }

        case 2:
            result.sort {
                guard let date1 = $0.lastMessageDate?.toDate(),
                      let date2 = $1.lastMessageDate?.toDate() else {
                    return $0.lastMessageDate != nil
                }
                return date1 > date2
            }

        default:
            result.sort { $0.id > $1.id }
        }

        return result
    }

    // MARK: - Основной интерфейс

    var body: some View {
        ZStack {
            Image("ghost_in_garden")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
                .overlay(Color.black.opacity(0.65))

            VStack(spacing: 16) {

                headerSection

                searchSection

                filterSection

                if isLoadingChats {
                    Spacer()

                    ProgressView("Загрузка чатов...")
                        .tint(.cyan)
                        .foregroundStyle(.white)

                    Spacer()

                } else if let chatError = chatError {
                    Spacer()

                    VStack(spacing: 12) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 35))
                            .foregroundStyle(.orange)

                        Text(chatError)
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                    }
                    .padding(25)
                    .elegantChatCard()

                    Spacer()

                } else if filteredChats.isEmpty {
                    Spacer()

                    VStack(spacing: 12) {
                        Image(systemName: "bubble.left.and.bubble.right.fill")
                            .font(.system(size: 42))
                            .foregroundStyle(.cyan.opacity(0.7))

                        Text(search.isEmpty ? "Чатов пока нет" : "Ничего не найдено")
                            .font(.headline)
                            .foregroundStyle(.white)

                        Text(search.isEmpty
                             ? "Здесь будут отображаться диалоги покупателей"
                             : "Попробуйте изменить поисковый запрос")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.55))
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(25)
                    .elegantChatCard()

                    Spacer()

                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 12) {
                            ForEach(filteredChats) { session in
                                chatCard(session)
                            }
                        }
                        .padding(.bottom, 25)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
        }
        .navigationTitle("Чаты покупки")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .tint(.cyan)
        .onAppear {
            Task {
                await fetchChatBuy()

                if !chatSessions.isEmpty {
                    await fetchLastMessages(
                        for: chatSessions.map { $0.id }
                    )
                }
            }
        }
    }

    // MARK: - Заголовок

    private var headerSection: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.cyan.opacity(0.35),
                                Color.blue.opacity(0.2)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 58, height: 58)

                Image(systemName: "message.fill")
                    .font(.system(size: 25))
                    .foregroundStyle(.cyan)
                    .shadow(color: .cyan.opacity(0.7), radius: 8)
            }
            .overlay {
                Circle()
                    .stroke(Color.cyan.opacity(0.5), lineWidth: 1)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text("Центр сообщений")
                    .font(.system(size: 21, weight: .bold))
                    .foregroundStyle(.white)

                Text("Управление диалогами покупателей")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.6))
            }

            Spacer()

            VStack(spacing: 3) {
                Text("\(chatSessions.count)")
                    .font(.system(size: 21, weight: .bold))
                    .foregroundStyle(.cyan)

                Text("чатов")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .elegantChatCard()
    }

    // MARK: - Поиск

    private var searchSection: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.cyan)

            TextField("Поиск по игре, имени или почте...", text: $search)
                .font(.system(size: 14))
                .foregroundStyle(.white)
                .tint(.cyan)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

            if !search.isEmpty {
                Button {
                    search = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.white.opacity(0.5))
                }
            }
        }
        .padding(15)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 15))
        .overlay {
            RoundedRectangle(cornerRadius: 15)
                .stroke(Color.white.opacity(0.13), lineWidth: 1)
        }
    }

    // MARK: - Фильтр

    private var filterSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text("СОРТИРОВКА")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.5))

                Spacer()

                Text("Найдено: \(filteredChats.count)")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.cyan)
            }

            Picker("Фильтр", selection: $selectedFilter) {
                Text("Новые").tag(0)
                Text("Старые").tag(1)
                Text("По дате").tag(2)
            }
            .pickerStyle(.segmented)
        }
    }

    // MARK: - Карточка чата

    private func chatCard(_ session: ChatSessionItem) -> some View {
        NavigationLink(
            destination: ChatBuy(
                sessionId: session.id,
                gameName: session.game.name
            )
        ) {
            VStack(alignment: .leading, spacing: 14) {

                // Игра и номер чата
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 13)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color.cyan.opacity(0.25),
                                        Color.blue.opacity(0.15)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 48, height: 48)

                        Image(systemName: "gamecontroller.fill")
                            .font(.system(size: 21))
                            .foregroundStyle(.cyan)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(session.game.name)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(2)

                        Text("Чат №\(session.id)")
                            .font(.system(size: 11))
                            .foregroundStyle(.white.opacity(0.5))
                    }

                    Spacer()

                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.cyan)
                        .padding(10)
                        .background(Color.cyan.opacity(0.12), in: Circle())
                }

                Divider()
                    .overlay(Color.white.opacity(0.1))

                // Информация о пользователе
                HStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(Color.cyan.opacity(0.15))
                            .frame(width: 37, height: 37)

                        Image(systemName: "person.fill")
                            .foregroundStyle(.cyan)
                            .font(.system(size: 15))
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text(session.user?.name ?? "Пользователь")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white)

                        Text(session.user?.email ?? "Почта не указана")
                            .font(.system(size: 11))
                            .foregroundStyle(.white.opacity(0.5))
                            .lineLimit(1)
                    }

                    Spacer()
                }

                // Дата последнего сообщения
                if let date = session.lastMessageDate {
                    HStack(spacing: 6) {
                        Image(systemName: "clock")
                            .foregroundStyle(.cyan)

                        Text(date.formattedChatDate())
                            .foregroundStyle(.white.opacity(0.65))
                    }
                    .font(.system(size: 11))
                } else {
                    HStack(spacing: 6) {
                        Image(systemName: "bubble.left")
                            .foregroundStyle(.cyan)

                        Text("Сообщений пока нет")
                            .foregroundStyle(.white.opacity(0.5))
                    }
                    .font(.system(size: 11))
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.ultraThinMaterial)
            .background(Color.black.opacity(0.25))
            .clipShape(RoundedRectangle(cornerRadius: 19))
            .overlay {
                RoundedRectangle(cornerRadius: 19)
                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
            }
            .shadow(color: .cyan.opacity(0.08), radius: 10, y: 4)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Загрузка последних сообщений

    func fetchLastMessages(for sessionIds: [Int]) async {
        guard !sessionIds.isEmpty else { return }

        do {
            let response = try await SupabaseManager.shared.client
                .from("chat_messages")
                .select("session_id, sent_at")
                .in("session_id", value: sessionIds)
                .order("sent_at", ascending: false)
                .limit(1000)
                .execute()

            struct LastMessage: Decodable {
                let session_id: Int
                let sent_at: String
            }

            let messages = try JSONDecoder().decode(
                [LastMessage].self,
                from: response.data
            )

            var sessionDates: [Int: String] = [:]

            for message in messages {
                if sessionDates[message.session_id] == nil {
                    sessionDates[message.session_id] = message.sent_at
                }
            }

            for index in chatSessions.indices {
                let sessionId = chatSessions[index].id

                if let date = sessionDates[sessionId] {
                    chatSessions[index].lastMessageDate = date
                }
            }

        } catch {
            print("Ошибка получения последних сообщений: \(error)")
        }
    }

    // MARK: - Загрузка чатов

    func fetchChatBuy() async {
        guard let userId = loggedInUserId else {
            isLoadingChats = false
            return
        }

        do {
            let query = SupabaseManager.shared.client
                .from("chat_sessions")
                .select("id, game_id, games(id, name), user_id, users:user_id(id, name, email)")

            let response: PostgrestResponse = user.userType == .admin || user.userType == .manager
                ? try await query.execute()
                : try await query.eq("user_id", value: userId).execute()

            let result = try JSONDecoder().decode(
                [ChatSessionItem].self,
                from: response.data
            )

            chatSessions = result

        } catch {
            chatError = "Ошибка загрузки чатов: \(error.localizedDescription)"
            print("Ошибка загрузки чатов: \(error)")
        }

        isLoadingChats = false
    }
}

// MARK: - Форматирование дат

extension String {

    func toDate() -> Date? {
        let formats = [
            "yyyy-MM-dd'T'HH:mm:ss.SSSSSS",
            "yyyy-MM-dd'T'HH:mm:ss.SSSSS",
            "yyyy-MM-dd'T'HH:mm:ss.SSS",
            "yyyy-MM-dd'T'HH:mm:ss"
        ]

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)

        for format in formats {
            formatter.dateFormat = format

            if let date = formatter.date(from: self) {
                return date
            }
        }

        return nil
    }

    func formattedChatDate() -> String {
        guard let date = toDate() else {
            return self
        }

        let outputFormatter = DateFormatter()
        outputFormatter.locale = Locale(identifier: "ru_RU")
        outputFormatter.dateFormat = "d MMMM yyyy 'в' HH:mm"

        return outputFormatter.string(from: date)
    }
}

// MARK: - Elegant Dark

private struct ElegantChatCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(.ultraThinMaterial)
            .background(Color.black.opacity(0.25))
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay {
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color.white.opacity(0.13), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.2), radius: 10, y: 4)
    }
}

private extension View {
    func elegantChatCard() -> some View {
        modifier(ElegantChatCardModifier())
    }
}
