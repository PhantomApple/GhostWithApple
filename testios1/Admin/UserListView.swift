
import SwiftUI

struct UserListView: View {

    @State private var users: [User] = []
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var search = ""

//    @State private var userToDelete: User?
//    @State private var showDeleteConfirmation = false
//    @State private var isDeleting = false

    private var filteredUsers: [User] {
        guard !search.isEmpty else { return users }

        return users.filter {
            $0.name.localizedCaseInsensitiveContains(search) ||
            $0.email.localizedCaseInsensitiveContains(search)
        }
    }

    var body: some View {
        ZStack {

            // Фон
            Image("ghost_in_garden")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
                .overlay(Color.black.opacity(0.65))

            VStack(spacing: 16) {

                headerSection

                searchSection

                if isLoading {
                    Spacer()

                    ProgressView("Загрузка пользователей...")
                        .tint(.cyan)
                        .foregroundStyle(.white)

                    Spacer()

                } else if let error = errorMessage {

                    Spacer()

                    VStack(spacing: 14) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 35))
                            .foregroundStyle(.orange)

                        Text(error)
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)

                        Button {
                            Task {
                                await fetchUsers()
                            }
                        } label: {
                            Label("Повторить", systemImage: "arrow.clockwise")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 22)
                                .padding(.vertical, 12)
                                .background(Color.cyan.opacity(0.25))
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(25)
                    .elegantUserCard()

                    Spacer()

                } else if filteredUsers.isEmpty {

                    Spacer()

                    VStack(spacing: 12) {
                        Image(systemName: "person.2.fill")
                            .font(.system(size: 42))
                            .foregroundStyle(.cyan.opacity(0.7))

                        Text(search.isEmpty
                             ? "Пользователей пока нет"
                             : "Ничего не найдено")
                            .font(.headline)
                            .foregroundStyle(.white)

                        Text(search.isEmpty
                             ? "Здесь будут отображаться пользователи"
                             : "Попробуйте изменить поисковый запрос")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.55))
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(25)
                    .elegantUserCard()

                    Spacer()

                } else {

                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 12) {
                            ForEach(filteredUsers) { user in
                                userCard(user)
                            }
                        }
                        .padding(.bottom, 25)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
        }
        .navigationTitle("Пользователи")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .tint(.cyan)
        .task {
            await fetchUsers()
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

                Image(systemName: "person.3.fill")
                    .font(.system(size: 25))
                    .foregroundStyle(.cyan)
                    .shadow(color: .cyan.opacity(0.7), radius: 8)
            }
            .overlay {
                Circle()
                    .stroke(Color.cyan.opacity(0.5), lineWidth: 1)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text("Пользователи")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)

                Text("Управление аккаунтами")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.6))
            }

            Spacer()

            VStack(spacing: 3) {
                Text("\(users.count)")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.cyan)

                Text("аккаунтов")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .elegantUserCard()
    }

    // MARK: - Поиск

    private var searchSection: some View {
        HStack(spacing: 10) {

            Image(systemName: "magnifyingglass")
                .foregroundStyle(.cyan)

            TextField("Поиск по имени или почте...", text: $search)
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
                .buttonStyle(.plain)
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

    // MARK: - Карточка пользователя
    private func userCard(_ user: User) -> some View {
        UserCardView(
            user: user,
            onUpdate: {
                Task {
                    await fetchUsers()
                }
            }
        )
    }

    // MARK: - Загрузка пользователей

    @MainActor
    private func fetchUsers() async {

        isLoading = true
        errorMessage = nil

        do {
            let response = try await SupabaseManager.shared.client
                .from("users")
                .select()
                .execute()

            let fetchedUsers = try JSONDecoder().decode(
                [User].self,
                from: response.data
            )

            users = fetchedUsers
            isLoading = false

        } catch {
            errorMessage = error.localizedDescription
            isLoading = false
            print("Ошибка загрузки пользователей: \(error)")
        }
    }
}

// MARK: - Elegant Dark

private struct ElegantUserCardModifier: ViewModifier {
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
    func elegantUserCard() -> some View {
        modifier(ElegantUserCardModifier())
    }
}
