
import SwiftUI

struct ProfileView: View {

    let user: User

    @Binding var navigationPath: NavigationPath

    @AppStorage("loggedInUserId")
    private var loggedInUserId: Int?

    @EnvironmentObject var appState: AppState

    @State private var chatSessions: [ChatSessionItem] = []
    @State private var isLoadingChats = true
    @State private var chatError: String?


    @State private var discussions: [Discussion] = []
    @State private var isLoadingDiscussions = true
    @State private var discussionError: String?


    @State private var showLogoutConfirmation = false
    @State private var isLoggingOut = false

    @State private var name = ""
    @State private var email = ""
    @State private var password = ""

    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var successMessage: String?

    @State private var showConfirmation = false
    @State private var showDeleteConfirmation = false

    init(user: User, navigationPath: Binding<NavigationPath>) {
        self.user = user
        self._navigationPath = navigationPath

        _email = State(initialValue: user.email)
        _name = State(initialValue: user.name)
        _password = State(initialValue: user.passwordHash ?? "не указано")
    }

    var body: some View {
        ZStack {
            Image("ghost_in_garden")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
                .overlay(Color.black.opacity(0.65))

            if appState.loggedInUser == nil {
                ProgressView("Загрузка...")
                    .tint(.cyan)
                    .foregroundStyle(.white)
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 22) {

                        //проверка и кнопка выхода
                        if user.userType == .client {
                            Button {
                                if showLogoutConfirmation {
                                    guard !isLoggingOut else { return }

                                    isLoggingOut = true

                                    Task { @MainActor in
                                        await appState.logout()
                                        isLoggingOut = false
                                    }
                                } else {
                                    withAnimation(.easeInOut(duration: 0.25)) {
                                        showLogoutConfirmation = true
                                    }

                                    Task {
                                        try? await Task.sleep(for: .seconds(5))

                                        await MainActor.run {
                                            withAnimation(.easeInOut(duration: 0.25)) {
                                                showLogoutConfirmation = false
                                            }
                                        }
                                    }
                                }
                            } label: {
                                HStack(spacing: 10) {
                                    if isLoggingOut {
                                        ProgressView()
                                            .tint(.white)
                                    } else {
                                        Image(systemName: showLogoutConfirmation
                                              ? "questionmark.circle.fill"
                                              : "rectangle.portrait.and.arrow.right")

                                        Text(showLogoutConfirmation
                                             ? "Вы уверены?"
                                             : "Выйти из аккаунта")
                                    }
                                }
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity, minHeight: 55)
                                .background {
                                    RoundedRectangle(cornerRadius: 16)
                                        .fill(
                                            showLogoutConfirmation
                                            ? Color.orange.opacity(0.25)
                                            : Color.red.opacity(0.22)
                                        )
                                        .overlay {
                                            RoundedRectangle(cornerRadius: 16)
                                                .stroke(
                                                    showLogoutConfirmation
                                                    ? Color.orange.opacity(0.6)
                                                    : Color.red.opacity(0.5),
                                                    lineWidth: 1
                                                )
                                        }
                                }
                            }
                            .disabled(isLoggingOut)
                            .buttonStyle(.plain)
                            .animation(.easeInOut(duration: 0.25), value: showLogoutConfirmation)
                        }

                        // Заголовок профиля
                        headerSection

                        // Поддержка
                        supportSection

                        // Данные пользователя
                        profileFields

                        // Сообщения
                        if let error = errorMessage {
                            messageView(
                                text: error,
                                icon: "exclamationmark.circle.fill",
                                color: .red
                            )
                        }

                        if let success = successMessage {
                            messageView(
                                text: success,
                                icon: "checkmark.circle.fill",
                                color: .green
                            )
                        }

                        // Кнопки действий
                        actionsSection

                        // Чаты
                        chatsSection

                        //все обсуждения
                        allDiscussionsButton


                        // Обсуждения
                        discussionsSection
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 20)
                    .padding(.bottom, 35)
                }
            }
        }
        .navigationTitle("Профиль")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .tint(.cyan)

        .onAppear {
            if let currentUser = appState.loggedInUser {
                name = currentUser.name
                email = currentUser.email
                password = currentUser.passwordHash ?? "не указано"
            }

            Task {
                await fetchChatBuy()
                await fetchDiscussions()
            }
        }

        .confirmationDialog(
            "Сохранить изменения профиля?",
            isPresented: $showConfirmation,
            titleVisibility: .visible
        ) {
            Button("Сохранить") {
                Task {
                    await updateUser()
                }
            }

            Button("Отмена", role: .cancel) {}
        }

        .confirmationDialog(
            "Вы действительно хотите удалить аккаунт?",
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Удалить аккаунт", role: .destructive) {
                Task {
                    await deleteUser()
                }
            }

            Button("Отмена", role: .cancel) {}
        }
    }

    // MARK: - Заголовок


    private var headerSection: some View {
        HStack(spacing: 18) {

            // Аватарка слева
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
                    .frame(width: 50, height: 50)

                Image("ghostIcon")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 86, height: 86)
                    .clipShape(Circle())
            }
            .overlay {
                Circle()
                    .stroke(Color.cyan.opacity(0.65), lineWidth: 2)
            }
            .shadow(color: .cyan.opacity(0.35), radius: 12)

            // Приветствие справа
            VStack( spacing: 8) {
                Text("Привет!")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(.white)

                Text(appState.loggedInUser?.name ?? "User")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)

                //                Text("Рады видеть тебя снова")
                //                    .font(.system(size: 12))
                //                    .foregroundStyle(.white.opacity(0.6))
            }

            Spacer(minLength: 0)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        //        .background(.ultraThinMaterial)
        //        .background(Color.black.opacity(0.25))
        //        .clipShape(RoundedRectangle(cornerRadius: 22))
        //        .overlay {
        //            RoundedRectangle(cornerRadius: 22)
        //                .stroke(Color.white.opacity(0.13), lineWidth: 1)
        //        }
        //        .shadow(color: .cyan.opacity(0.12), radius: 12, y: 5)
    }


    // MARK: - Поля профиля

    private var profileFields: some View {
        VStack(alignment: .leading, spacing: 18) {
            sectionTitle("Личные данные", icon: "person.text.rectangle")

            VStack(alignment: .leading, spacing: 8) {
                fieldLabel("Имя", icon: "person")

                TextField("Введите имя", text: $name)
                    .textContentType(.name)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .profileTextField()
            }

            VStack(alignment: .leading, spacing: 8) {
                fieldLabel("Электронная почта", icon: "envelope")

                TextField("Введите почту", text: $email)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .profileTextField()
            }

            VStack(alignment: .leading, spacing: 8) {
                fieldLabel("Пароль", icon: "lock")

                SecureField("Введите пароль", text: $password)
                    .textContentType(.newPassword)
                    .profileTextField()
            }
        }
        .elegantCard()
    }

    // MARK: - Кнопки

    private var actionsSection: some View {
        VStack(spacing: 12) {
            Button {
                errorMessage = nil
                successMessage = nil
                showConfirmation = true
            } label: {
                HStack(spacing: 10) {
                    if isLoading {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "checkmark.circle.fill")
                    }

                    Text(isLoading ? "Сохранение..." : "Сохранить изменения")
                }
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .background(
                    LinearGradient(
                        colors: [
                            Color.cyan.opacity(0.8),
                            Color.blue.opacity(0.8)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    in: RoundedRectangle(cornerRadius: 16)
                )
                .shadow(color: .cyan.opacity(0.2), radius: 10)
            }
            .disabled(isLoading)

            Button {
                showDeleteConfirmation = true
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "trash.fill")
                    Text("Удалить аккаунт")
                }
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.red.opacity(0.9))
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(
                    Color.red.opacity(0.12),
                    in: RoundedRectangle(cornerRadius: 16)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.red.opacity(0.35), lineWidth: 1)
                }
            }
            .disabled(isLoading)
        }
    }

    // MARK: - Чаты

    private var chatsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                sectionTitle("Мои чаты", icon: "message.fill")

                Spacer()

                Text("\(chatSessions.count)")
                    .font(.caption.bold())
                    .foregroundStyle(.cyan)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(Color.cyan.opacity(0.15), in: Capsule())
            }

            if isLoadingChats {
                HStack {
                    ProgressView()
                        .tint(.cyan)

                    Text("Загрузка чатов...")
                        .foregroundStyle(.white.opacity(0.7))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 25)

            } else if let chatError = chatError {
                messageView(
                    text: chatError,
                    icon: "exclamationmark.circle.fill",
                    color: .red
                )

            } else if chatSessions.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "bubble.left.and.bubble.right")
                        .font(.system(size: 35))
                        .foregroundStyle(.cyan.opacity(0.7))

                    Text("У вас пока нет чатов")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.65))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 25)

            } else {
                VStack(spacing: 10) {
                    ForEach(chatSessions) { session in
                        NavigationLink(
                            destination: ChatBuy(
                                sessionId: session.id,
                                gameName: session.game.name
                            )
                        ) {
                            HStack(spacing: 13) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color.cyan.opacity(0.15))
                                        .frame(width: 45, height: 45)

                                    Image(systemName: "gamecontroller.fill")
                                        .foregroundStyle(.cyan)
                                        .font(.system(size: 19))
                                }

                                VStack(alignment: .leading, spacing: 5) {
                                    Text(session.game.name)
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(.white)

                                    Text("Чат №\(session.id)")
                                        .font(.caption)
                                        .foregroundStyle(.white.opacity(0.5))
                                }

                                Spacer()

                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(.cyan)
                            }
                            .padding(13)
                            .background(Color.white.opacity(0.06))
                            .clipShape(RoundedRectangle(cornerRadius: 15))
                            .overlay {
                                RoundedRectangle(cornerRadius: 15)
                                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .elegantCard()
    }



    // MARK: - Все обсуждения

    private var allDiscussionsButton: some View {
        NavigationLink {
            AllDiscusView(gameId: 0)
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 13)
                        .fill(Color.cyan.opacity(0.15))
                        .frame(width: 48, height: 48)

                    Image(systemName: "bubble.left.and.bubble.right.fill")
                        .font(.system(size: 21))
                        .foregroundStyle(.cyan)
                }

                VStack(alignment: .leading, spacing: 5) {
                    Text("Все обсуждения")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)

                    Text("Просмотреть обсуждения всех пользователей")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.cyan)
            }
            .padding(14)
            .background(.ultraThinMaterial)
            .background(Color.black.opacity(0.25))
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay {
                RoundedRectangle(cornerRadius: 18)
                    .stroke(Color.cyan.opacity(0.25), lineWidth: 1)
            }
            .shadow(color: .cyan.opacity(0.1), radius: 10)
        }
        .buttonStyle(.plain)
    }




    // MARK: - Мои обсуждения

    private var discussionsSection: some View {
        VStack(alignment: .leading, spacing: 16) {

            HStack {
                sectionTitle("Мои обсуждения", icon: "bubble.left.and.bubble.right.fill")

                Spacer()

                Text("\(discussions.count)")
                    .font(.caption.bold())
                    .foregroundColor(.cyan)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.cyan.opacity(0.12))
                    .clipShape(Capsule())
            }

            if isLoadingDiscussions {
                HStack {
                    Spacer()
                    ProgressView("Загрузка обсуждений...")
                        .tint(.cyan)
                        .foregroundColor(.white)
                    Spacer()
                }
                .padding(.vertical, 12)

            } else if let error = discussionError {
                Text(error)
                    .font(.subheadline)
                    .foregroundColor(.red)
                    .padding(.vertical, 8)

            } else if discussions.isEmpty {
                HStack(spacing: 12) {
                    Image(systemName: "bubble.left")
                        .font(.title2)
                        .foregroundColor(.cyan)

                    Text("Вы пока не участвовали в обсуждениях")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.6))
                }
                .padding(.vertical, 8)

            } else {
                VStack(spacing: 10) {
                    ForEach(discussions) { discussion in
                        NavigationLink {
                            DiscusInfoView(
                                gameId: discussion.gameId,
                                discussionId: discussion.id
                            )
                        } label: {
                            HStack(spacing: 13) {

                                Image(systemName: "bubble.left.and.bubble.right.fill")
                                    .font(.title2)
                                    .foregroundColor(.cyan)
                                    .frame(width: 45, height: 45)
                                    .background(Color.cyan.opacity(0.12))
                                    .clipShape(RoundedRectangle(cornerRadius: 13))

                                VStack(alignment: .leading, spacing: 5) {
                                    Text(discussion.nameOpis)
                                        .font(.subheadline.bold())
                                        .foregroundColor(.white)
                                        .lineLimit(2)

                                    Text("Автор: \(discussion.user?.name ?? "Пользователь")")
                                        .font(.caption)
                                        .foregroundColor(.white.opacity(0.55))
                                }

                                Spacer()

                                Image(systemName: "chevron.right")
                                    .font(.caption.bold())
                                    .foregroundColor(.cyan)
                            }
                            .padding(13)
                            .background(Color.white.opacity(0.06))
                            .clipShape(RoundedRectangle(cornerRadius: 15))
                            .overlay {
                                RoundedRectangle(cornerRadius: 15)
                                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .elegantCard()
    }




    // MARK: - Вспомогательные элементы

    private func sectionTitle(_ title: String, icon: String) -> some View {
        HStack(spacing: 9) {
            Image(systemName: icon)
                .foregroundStyle(.cyan)

            Text(title)
                .font(.system(size: 19, weight: .bold))
                .foregroundStyle(.white)
        }
    }

    private func fieldLabel(_ title: String, icon: String) -> some View {
        HStack(spacing: 7) {
            Image(systemName: icon)
                .foregroundStyle(.cyan)
                .font(.caption)

            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.white.opacity(0.8))
        }
    }

    private func messageView(
        text: String,
        icon: String,
        color: Color
    ) -> some View {
        HStack(spacing: 9) {
            Image(systemName: icon)
            Text(text)
                .font(.subheadline)
        }
        .foregroundStyle(color)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(13)
        .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 13))
    }

    // MARK: - Загрузка чатов

    func fetchChatBuy() async {
        guard let userId = loggedInUserId else {
            isLoadingChats = false
            return
        }

        do {
            let response = try await SupabaseManager.shared.client
                .from("chat_sessions")
                .select("id, games(id, name)")
                .eq("user_id", value: userId)
                .execute()

            let result = try JSONDecoder().decode(
                [ChatSessionItem].self,
                from: response.data
            )

            chatSessions = result

        } catch {
            chatError = "Ошибка загрузки чатов: \(error.localizedDescription)"
        }

        isLoadingChats = false
    }


    // MARK: - Загрузка обсуждений
    struct DiscussionId: Decodable {
        let id: Int

        enum CodingKeys: String, CodingKey {
            case id = "discusid"
        }
    }
    func fetchDiscussions() async {
        guard let userId = loggedInUserId else {
            isLoadingDiscussions = false
            return
        }

        do {
            // 1. Получаем обсуждения, созданные пользователем
            let ownResponse = try await SupabaseManager.shared.client
                .from("discussion")
                .select("discusid")
                .eq("userid", value: userId)
                .execute()

            let ownIds = try JSONDecoder().decode(
                [DiscussionId].self,
                from: ownResponse.data
            )

            // 2. Получаем ID обсуждений, в которых пользователь комментировал
            let messageResponse = try await SupabaseManager.shared.client
                .from("discussionmessage")
                .select("discusid")
                .eq("userid", value: userId)
                .execute()

            let messageIds = try JSONDecoder().decode(
                [DiscussionId].self,
                from: messageResponse.data
            )

            // 3. Объединяем ID и удаляем дубликаты
            let allIds = Array(
                Set(ownIds.map { $0.id } + messageIds.map { $0.id })
            )

            guard !allIds.isEmpty else {
                discussions = []
                isLoadingDiscussions = false
                return
            }

            // 4. Загружаем сами обсуждения
            let response = try await SupabaseManager.shared.client
                .from("discussion")
                .select("*, public_user_profiles(id, name)")
                .in("discusid", values: allIds)
                .order("datacreation", ascending: false)
                .execute()

            let result = try JSONDecoder().decode(
                [Discussion].self,
                from: response.data
            )

            discussions = result

        } catch {
            discussionError = "Ошибка загрузки обсуждений: \(error.localizedDescription)"
        }

        isLoadingDiscussions = false
    }


    // MARK: - Обновление профиля

    func updateUser() async {
        guard let currentUser = appState.loggedInUser else { return }

        if name.trimmingCharacters(in: .whitespaces).isEmpty {
            errorMessage = "Введите имя"
            return
        }

        if email.isEmpty ||
            !email.contains("@") ||
            !email.contains(".") ||
            email.contains(" ") {
            errorMessage = "Введите действительный адрес электронной почты"
            return
        }

        if password.isEmpty || password.count < 6 {
            errorMessage = "Пароль должен содержать не менее 6 символов"
            return
        }

        isLoading = true
        errorMessage = nil
        successMessage = nil

        do {
            let updateData = UserUpdate(
                name: name,
                email: email,
                password_hash: password
            )

            try await SupabaseManager.shared.client
                .from("users")
                .update(updateData)
                .eq("id", value: currentUser.id)
                .execute()

            appState.loggedInUser = User(
                id: currentUser.id,
                name: name,
                email: email,
                passwordHash: password,
                registeredAt: currentUser.registeredAt,
                userType: currentUser.userType,
                isBlocked: currentUser.isBlocked,
                isDeleted: currentUser.isDeleted
            )

            successMessage = "Данные профиля успешно обновлены"

        } catch {
            errorMessage = "Не удалось обновить данные: \(error.localizedDescription)"
        }

        isLoading = false
    }

    // MARK: - Удаление аккаунта
    func deleteUser() async {
        guard let userId = loggedInUserId else { return }

        isLoading = true
        errorMessage = nil

        do {
            try await SupabaseManager.shared.client
                .from("users")
                .update([
                    "is_blocked": true,
                    "is_deleted": true
                ])
                .eq("id", value: userId)
                .execute()

            // Выход из аккаунта только после успешного обновления
            navigationPath = NavigationPath()
            await appState.logout()

        } catch {
            errorMessage = "Не удалось удалить аккаунт: \(error.localizedDescription)"
        }

        isLoading = false
    }
    // MARK: - Поддержка

    private var supportSection: some View {
        NavigationLink {
            ClientSupportView(user: user)
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 13)
                        .fill(Color.cyan.opacity(0.15))
                        .frame(width: 48, height: 48)

                    Image(systemName: "headset")
                        .font(.system(size: 21))
                        .foregroundStyle(.cyan)
                }

                VStack(alignment: .leading, spacing: 5) {
                    Text("Поддержка")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)

                    Text("Обращения и связь с командой")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.cyan)
            }
            .padding(14)
            .background(.ultraThinMaterial)
            .background(Color.black.opacity(0.25))
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay {
                RoundedRectangle(cornerRadius: 18)
                    .stroke(Color.cyan.opacity(0.25), lineWidth: 1)
            }
            .shadow(color: .cyan.opacity(0.1), radius: 10)
        }
        .buttonStyle(.plain)
    }

}
// MARK: - Elegant Dark стили

private struct ElegantCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(18)
            .background(.ultraThinMaterial)
            .background(Color.black.opacity(0.25))
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .overlay {
                RoundedRectangle(cornerRadius: 22)
                    .stroke(Color.white.opacity(0.13), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.2), radius: 12, y: 5)
    }
}

private extension View {
    func elegantCard() -> some View {
        modifier(ElegantCardModifier())
    }

    func profileTextField() -> some View {
        self
            .font(.system(size: 15))
            .foregroundStyle(.white)
            .tint(.cyan)
            .padding(15)
            .background(Color.white.opacity(0.07))
            .clipShape(RoundedRectangle(cornerRadius: 13))
            .overlay {
                RoundedRectangle(cornerRadius: 13)
                    .stroke(Color.cyan.opacity(0.2), lineWidth: 1)
            }
    }

}
