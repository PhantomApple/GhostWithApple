
import SwiftUI
import Supabase

struct AvtorizView: View {

    @State private var email = ""
    @State private var password = ""
    @State private var errorMessage: String?
    @State private var isPasswordVisible = false
    @State private var isLoading = false

    @EnvironmentObject var appState: AppState

    var body: some View {
        ZStack {
            // Фон
            Image("ghost_in_picnik")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
                .overlay {
                    Color.black.opacity(0.58)
                        .ignoresSafeArea()
                }

            // Мягкое свечение
            Circle()
                .fill(Color.cyan.opacity(0.15))
                .frame(width: 260, height: 260)
                .blur(radius: 90)
                .offset(x: -130, y: -250)

            Circle()
                .fill(Color.blue.opacity(0.15))
                .frame(width: 250, height: 250)
                .blur(radius: 90)
                .offset(x: 140, y: 220)

            ScrollView {
                VStack(spacing: 0) {

                    Spacer(minLength: 65)

                    // Карточка авторизации
                    VStack(spacing: 24) {

                        // Иконка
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
                                .frame(width: 90, height: 90)

                            Circle()
                                .stroke(
                                    Color.cyan.opacity(0.65),
                                    lineWidth: 1.5
                                )
                                .frame(width: 90, height: 90)

                            Image(systemName: "gamecontroller.fill")
                                .font(.system(size: 38))
                                .foregroundStyle(.cyan)
                        }
                        .shadow(color: .cyan.opacity(0.35), radius: 16)

                        VStack(spacing: 9) {
                            Text("GhostWithApple")
                                .font(.system(size: 27, weight: .bold))
                                .foregroundStyle(.white)

                            Text("С возвращением!")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.cyan)
                                .tracking(1.5)

                            Text("Войдите в свой аккаунт")
                                .font(.system(size: 13))
                                .foregroundStyle(.white.opacity(0.55))
                        }

                        Rectangle()
                            .fill(Color.white.opacity(0.12))
                            .frame(height: 1)

                        // Поле Email
                        VStack(alignment: .leading, spacing: 9) {
                            Text("EMAIL")
                                .font(.system(size: 11, weight: .bold))
                                .tracking(1.5)
                                .foregroundStyle(.cyan.opacity(0.9))

                            HStack(spacing: 12) {
                                Image(systemName: "envelope.fill")
                                    .foregroundStyle(.cyan)
                                    .frame(width: 20)

                                TextField("Введите email", text: $email)
                                    .textContentType(.emailAddress)
                                    .keyboardType(.emailAddress)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                                    .foregroundStyle(.white)
                            }
                            .padding(16)
                            .background(Color.white.opacity(0.07))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .overlay {
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(
                                        Color.white.opacity(0.15),
                                        lineWidth: 1
                                    )
                            }
                        }

                        // Поле Password
                        VStack(alignment: .leading, spacing: 9) {
                            Text("PASSWORD")
                                .font(.system(size: 11, weight: .bold))
                                .tracking(1.5)
                                .foregroundStyle(.cyan.opacity(0.9))

                            HStack(spacing: 12) {
                                Image(systemName: "lock.fill")
                                    .foregroundStyle(.cyan)
                                    .frame(width: 20)

                                Group {
                                    if isPasswordVisible {
                                        TextField(
                                            "Введите пароль",
                                            text: $password
                                        )
                                    } else {
                                        SecureField(
                                            "Введите пароль",
                                            text: $password
                                        )
                                    }
                                }
                                .textContentType(.password)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .foregroundStyle(.white)

                                Button {
                                    isPasswordVisible.toggle()
                                } label: {
                                    Image(
                                        systemName: isPasswordVisible
                                        ? "eye.slash.fill"
                                        : "eye.fill"
                                    )
                                    .foregroundStyle(.white.opacity(0.55))
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(16)
                            .background(Color.white.opacity(0.07))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .overlay {
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(
                                        Color.white.opacity(0.15),
                                        lineWidth: 1
                                    )
                            }
                        }

                        // Ошибка
                        if let error = errorMessage {
                            HStack(spacing: 8) {
                                Image(systemName: "exclamationmark.circle.fill")

                                Text(error)
                                    .font(.system(size: 12))
                            }
                            .foregroundStyle(.red.opacity(0.95))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(Color.red.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }

                        // Кнопка входа
                        Button {
                            Task {
                                await loginUser()
                            }
                        } label: {
                            HStack(spacing: 10) {
                                if isLoading {
                                    ProgressView()
                                        .tint(.white)
                                } else {
                                    Image(systemName: "arrow.right.to.line")
                                    Text("Войти в аккаунт")
                                }
                            }
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 58)
                            .background {
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(
                                        LinearGradient(
                                            colors: [
                                                Color.cyan.opacity(0.8),
                                                Color.blue.opacity(0.75)
                                            ],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(
                                                Color.cyan.opacity(0.5),
                                                lineWidth: 1
                                            )
                                    }
                            }
                            .shadow(
                                color: .cyan.opacity(0.22),
                                radius: 12,
                                y: 5
                            )
                        }
                        .buttonStyle(ElegantDarkButtonStyle())
                        .disabled(isLoading)
                    }
                    .padding(25)
                    .frame(maxWidth: 390)
                    .background {
                        RoundedRectangle(cornerRadius: 26)
                            .fill(.ultraThinMaterial)
                            .environment(\.colorScheme, .dark)
                            .overlay {
                                RoundedRectangle(cornerRadius: 26)
                                    .fill(Color.black.opacity(0.22))
                            }
                            .overlay {
                                RoundedRectangle(cornerRadius: 26)
                                    .stroke(
                                        Color.white.opacity(0.16),
                                        lineWidth: 1
                                    )
                            }
                    }
                    .shadow(
                        color: .cyan.opacity(0.12),
                        radius: 25,
                        y: 10
                    )
                    .padding(.horizontal, 22)

                    Spacer(minLength: 50)

                    Text("github.com/PhantomApple")
                        .font(.system(size: 10, weight: .medium))
                        .tracking(2)
                        .foregroundStyle(.white.opacity(0.4))
                        .padding(.bottom, 22)
                }
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
        }
        .preferredColorScheme(.dark)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await checkIfUserIsLoggedIn()
        }
    }

    // MARK: - Авторизация

    @MainActor
    private func loginUser() async {

        errorMessage = nil

        guard !email.isEmpty,
              email.contains("@"),
              email.contains(".") else {
            errorMessage = "Введите корректный email"
            return
        }

        guard password.count >= 6 else {
            errorMessage = "Пароль должен содержать минимум 6 символов"
            return
        }

        guard !isLoading else { return }

        isLoading = true
        defer { isLoading = false }

        do {
            let session = try await SupabaseManager.shared.client.auth
                .signIn(
                    email: email.trimmingCharacters(
                        in: .whitespacesAndNewlines
                    ),
                    password: password
                )

            let user = try await getUserProfile(
                authUserID: session.user.id
            )

            if user.isDeleted {
                try? await SupabaseManager.shared.client.auth.signOut()
                errorMessage = "Аккаунт удалён. Для восстановления обратитесь к менеджеру."
                return
            }

            if user.isBlocked {
                try? await SupabaseManager.shared.client.auth.signOut()
                errorMessage = "Ваш аккаунт заблокирован. Обратитесь к администратору."
                return
            }



            appState.login(user: user)

            email = ""
            password = ""

        } catch {
            print("Login error: \(error)")
            errorMessage = "Не удалось войти: \(error.localizedDescription)"
        }
    }

    // MARK: - Получение профиля

    private func getUserProfile(authUserID: UUID) async throws -> User {

        let response = try await SupabaseManager.shared.client
            .from("users")
            .select()
            .eq("auth_user_id", value: authUserID.uuidString)
            .execute()

        let users = try JSONDecoder().decode(
            [User].self,
            from: response.data
        )

        guard let user = users.first else {
            throw NSError(
                domain: "UserProfile",
                code: 404,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Профиль пользователя не найден"
                ]
            )
        }

        return user
    }

    // MARK: - Восстановление сессии

    @MainActor
    private func checkIfUserIsLoggedIn() async {
        do {
            let session = try await SupabaseManager.shared.client.auth.session

            let user = try await getUserProfile(
                authUserID: session.user.id
            )

            if user.isDeleted {
                try? await SupabaseManager.shared.client.auth.signOut()
                errorMessage = "Аккаунт удалён. Для восстановления обратитесь к менеджеру."
                return
            }

            if user.isBlocked {
                try? await SupabaseManager.shared.client.auth.signOut()
                errorMessage = "Ваш аккаунт заблокирован. Обратитесь к администратору."
                return
            }




            appState.login(user: user)

        } catch {
            print("Session restoration: \(error.localizedDescription)")
        }
    }
}
#Preview {
    NavigationStack {
        AvtorizView()
            .environmentObject(AppState())
    }
}
