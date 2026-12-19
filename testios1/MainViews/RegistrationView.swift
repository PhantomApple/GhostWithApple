
import SwiftUI
import Supabase

// MARK: - Модель нового пользователя

struct NewUser: Encodable {
    let name: String
    let email: String
    let user_type: String
    let auth_user_id: UUID
}

struct RegistrationView: View {

    @State private var name = ""
    @State private var email = ""
    @State private var password = ""

    @State private var errorMessage: String?
    @State private var successMessage: String?

    @State private var isPasswordVisible = false
    @State private var isLoading = false
    @State private var isRegistered = false

    var body: some View {
        ZStack {

            // Фоновое изображение
            Image("ghost_in_picnik")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
                .overlay {
                    Color.black.opacity(0.58)
                        .ignoresSafeArea()
                }

            // Декоративное свечение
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

                    Spacer(minLength: 45)

                    // Основная карточка
                    VStack(spacing: 22) {

                        // Иконка приложения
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

                            Text("Присоединяйся!")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.cyan)
                                .tracking(1.5)

                            Text("Создай свой аккаунт")
                                .font(.system(size: 13))
                                .foregroundStyle(.white.opacity(0.55))
                        }

                        Rectangle()
                            .fill(Color.white.opacity(0.12))
                            .frame(height: 1)

                        // Поле имени
                        VStack(alignment: .leading, spacing: 9) {
                            fieldTitle("ИМЯ ПОЛЬЗОВАТЕЛЯ")

                            HStack(spacing: 12) {
                                Image(systemName: "person.fill")
                                    .foregroundStyle(.cyan)
                                    .frame(width: 20)

                                TextField("Введите ваш никнейм", text: $name)
                                    .textContentType(.nickname)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                                    .foregroundStyle(.white)
                            }
                            .modifier(ElegantInputModifier())
                        }

                        // Поле Email
                        VStack(alignment: .leading, spacing: 9) {
                            fieldTitle("EMAIL")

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
                            .modifier(ElegantInputModifier())
                        }

                        // Поле пароля
                        VStack(alignment: .leading, spacing: 9) {
                            fieldTitle("PASSWORD")

                            HStack(spacing: 12) {
                                Image(systemName: "lock.fill")
                                    .foregroundStyle(.cyan)
                                    .frame(width: 20)

                                Group {
                                    if isPasswordVisible {
                                        TextField(
                                            "Придумайте пароль",
                                            text: $password
                                        )
                                    } else {
                                        SecureField(
                                            "Придумайте пароль",
                                            text: $password
                                        )
                                    }
                                }
                                .textContentType(.newPassword)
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
                            .modifier(ElegantInputModifier())

                            Text("Минимум 6 символов")
                                .font(.system(size: 11))
                                .foregroundStyle(.white.opacity(0.4))
                        }

                        // Сообщение об ошибке
                        if let error = errorMessage {
                            HStack(spacing: 8) {
                                Image(systemName: "exclamationmark.circle.fill")

                                Text(error)
                                    .font(.system(size: 12))
                            }
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(Color.red.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }

                        // Сообщение об успехе
                        if let success = successMessage {
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark.circle.fill")

                                Text(success)
                                    .font(.system(size: 12))
                            }
                            .foregroundStyle(.green)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(Color.green.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }

                        // Кнопка регистрации
                        Button {
                            Task {
                                await registerUser()
                            }
                        } label: {
                            HStack(spacing: 10) {
                                if isLoading {
                                    ProgressView()
                                        .tint(.white)
                                } else {
                                    Image(systemName: "person.badge.plus")
                                    Text("Создать аккаунт")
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

                    Spacer(minLength: 40)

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
        .navigationDestination(isPresented: $isRegistered) {
            AvtorizView()
        }
    }

    // MARK: - Заголовок поля

    private func fieldTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 11, weight: .bold))
            .tracking(1.5)
            .foregroundStyle(.cyan.opacity(0.9))
    }

    // MARK: - Регистрация

    @MainActor
    private func registerUser() async {

        errorMessage = nil
        successMessage = nil

        let cleanName = name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        let cleanEmail = email.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !cleanName.isEmpty else {
            errorMessage = "Введите ваш никнейм"
            return
        }

        guard !cleanEmail.isEmpty,
              cleanEmail.contains("@"),
              cleanEmail.contains("."),
              !cleanEmail.contains(" ") else {
            errorMessage = "Введите действительный адрес электронной почты"
            return
        }

        guard password.count >= 6 else {
            errorMessage = "Пароль должен содержать не менее 6 символов"
            return
        }

        guard !isLoading else { return }

        isLoading = true
        defer { isLoading = false }

        do {
            let client = SupabaseManager.shared.client

            // 1. Создаём пользователя в Supabase Auth
            let response = try await client.auth.signUp(
                email: cleanEmail,
                password: password
            )

            // 2. Создаём профиль в public.users
            let newUser = NewUser(
                name: cleanName,
                email: cleanEmail,
                user_type: "client",
                auth_user_id: response.user.id
            )

            try await client
                .from("users")
                .insert(newUser)
                .execute()

            // 3. Успешная регистрация
            successMessage = "Регистрация успешна!"

            name = ""
            email = ""
            password = ""

            try? await Task.sleep(for: .milliseconds(700))

            isRegistered = true

        } catch {
            print("Ошибка регистрации: \(error)")
            errorMessage = "Ошибка: \(error.localizedDescription)"
        }
    }
}

// MARK: - Стиль полей ввода

struct ElegantInputModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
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
}

#Preview {
    NavigationStack {
        RegistrationView()
    }
}
