import SwiftUI
import Storage
import PhotosUI

private struct SupportRequestCountItem: Decodable { //для счетчика
    let id: Int
}

struct AdminView: View {
    @State private var isLoggingOut = false

    let user: User
    @Binding var navigationPath: NavigationPath
    @AppStorage("loggedInUserId") private var loggedInUserId: Int?
    @EnvironmentObject var appState: AppState

    @State private var showLogoutConfirmation = false

    @State private var showAddGameSheet = false // всплывающее окно игр
    @State private var showAddNewsSheet = false // всплывающее окно новостей
    @State private var showAddImageSheet = false //всплывающее окно для добавления фото
    @State private var showAddDevelopSheet = false //всплывающее окно для добавления фото

    @State private var errorMessage: String?
    //добавление фото из устройства
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var selectedImageData: Data?

    @State private var showAlert = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""

    @State private var selectedImageURL: URL?
    @State private var images: [ImageData] = []
    @State private var selectedImageId: Int?


    @State private var newSupportCount = 0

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


    func uploadThumbnail() async throws -> Int? {
        guard let imageData = selectedImageData else {
            print("⚠️ Нет данных изображения")
            return nil
        }

        let fileName = UUID().uuidString + ".jpg"
        print("📤 Пытаемся загрузить файл: \(fileName)")

        do {
            let uploadResult = try await SupabaseManager.shared.client
                .storage
                .from("game-thumbnails")
                .upload(fileName, data: imageData, options: FileOptions(contentType: "image/jpeg"))

            print("🖼️ Файл загружен: \(uploadResult)")

            let imageRecord = ["file_path": "game-thumbnails/\(fileName)"]
            let response = try await SupabaseManager.shared.client
                .from("images")
                .insert([imageRecord])
                .select()
                .single()
                .execute()

            print("📥 Ответ от вставки в images: \(String(data: response.data, encoding: .utf8) ?? "нет данных")")

            struct InsertedImage: Decodable { let id: Int }
            let image = try JSONDecoder().decode(InsertedImage.self, from: response.data)
            return image.id

        } catch {
            print("❌ Ошибка загрузки изображения: \(error.localizedDescription)")
            throw error
        }
    }



    var body: some View {
        ZStack {
            // Твоя оригинальная фоновая картинка
            Image("ghost_in_garden")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
                .overlay(Color.black.opacity(0.62))

            ScrollView {
                VStack(spacing: 25) {

                    // Заголовок панели
                    VStack(spacing: 10) {
//
//                        Image(systemName: "sparkles")
//                            .font(.system(size: 30))
//                            .foregroundStyle(
//                                LinearGradient(
//                                    colors: [.cyan, .teal],
//                                    startPoint: .top,
//                                    endPoint: .bottom
//                                )
//                            )
//                            .shadow(color: .cyan.opacity(0.5), radius: 12)
//
//                        Text("ADMIN PANEL")
//                            .font(.system(size: 24, weight: .bold))
//                            .tracking(3)
//                            .foregroundStyle(.white)
//

                        Text("Welcome, \(user.name)")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(.white.opacity(0.85))

                        Text("\(user.userType.rawValue.capitalized) panel")
                            .font(.system(size: 18, weight: .semibold))
                            .tracking(2)
                            .foregroundStyle(.cyan)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 7)
                            .background(.white.opacity(0.08))
                            .clipShape(Capsule())
                    }
                    .padding(.top, 25)

                    // Заголовок разделов
                    HStack {
                        Text("УПРАВЛЕНИЕ")
                            .font(.system(size: 12, weight: .bold))
                            .tracking(2)
                            .foregroundStyle(.white.opacity(0.65))

                        Spacer()

                        Rectangle()
                            .fill(.cyan.opacity(0.35))
                            .frame(width: 65, height: 1)
                    }
                    .padding(.top, 10)

                    // Две колонки кнопок
                    LazyVGrid(
                        columns: [
                            GridItem(.flexible(), spacing: 13),
                            GridItem(.flexible(), spacing: 13)
                        ],
                        spacing: 15
                    ) {

                        NavigationLink(
                            destination: ProfileView(
                                user: user,
                                navigationPath: $navigationPath
                            )
                        ) {
                            Label("Профиль", systemImage: "person.crop.circle")
                        }
                        .buttonStyle(ElegantDarkButtonStyle())

                        NavigationLink(destination: UserListView()) {
                            Label("Пользователи", systemImage: "person.2.fill")
                        }
                        .buttonStyle(ElegantDarkButtonStyle())

                        NavigationLink(destination: GameListView()) {
                            Label("Игры", systemImage: "gamecontroller.fill")
                        }
                        .buttonStyle(ElegantDarkButtonStyle())

                        NavigationLink(destination: NewsListView()) {
                            Label("Новости", systemImage: "newspaper.fill")
                        }
                        .buttonStyle(ElegantDarkButtonStyle())


                        NavigationLink(destination: SupportRequestsView()) {
                            ZStack(alignment: .topTrailing) {
                                Label("Поддержка", systemImage: "headset")
                                    .frame(maxWidth: .infinity)

                                if newSupportCount > 0 {
                                    Text(newSupportCount > 99 ? "99+" : "\(newSupportCount)")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 4)
                                        .background(
                                            Capsule()
                                                .fill(Color.orange.gradient)
                                        )
                                        .overlay {
                                            Capsule()
                                                .stroke(Color.white.opacity(0.25), lineWidth: 1)
                                        }
                                        .shadow(color: .orange.opacity(0.45), radius: 6)
                                        .offset(x: 7, y: -9)
                                }
                            }
                        }
                        .buttonStyle(ElegantDarkButtonStyle())


                        NavigationLink(
                            destination: ChatsBuy(
                                user: user,
                                navigationPath: $navigationPath
                            )
                        ) {
                            Label("Чаты", systemImage: "message.fill")
                        }
                        .buttonStyle(ElegantDarkButtonStyle())

                        Button {
                            showAddGameSheet = true
                        } label: {
                            Label("Добавить игру", systemImage: "plus.circle.fill")
                        }
                        .buttonStyle(ElegantDarkButtonStyle(accent: .teal))
                        .sheet(isPresented: $showAddGameSheet) {
                            AddGameSheet(showSheet: $showAddGameSheet)
                        }

                        Button {
                            showAddDevelopSheet = true
                        } label: {
                            Label("Добавить разработчика", systemImage: "person.badge.plus")
                        }
                        .buttonStyle(ElegantDarkButtonStyle(accent: .teal))
                        .sheet(isPresented: $showAddDevelopSheet) {
                            AddDevelopSheet(showSheet: $showAddDevelopSheet)
                        }

                        Button {
                            showAddNewsSheet = true
                        } label: {
                            Label("Добавить новость", systemImage: "doc.badge.plus")
                        }
                        .buttonStyle(ElegantDarkButtonStyle(accent: .teal))
                        .sheet(isPresented: $showAddNewsSheet) {
                            AddNewsSheet(showSheet: $showAddNewsSheet)
                        }

                        Button {
                            showAddImageSheet = true
                        } label: {
                            Label("Добавить изображение", systemImage: "photo.badge.plus")
                        }
                        .buttonStyle(ElegantDarkButtonStyle(accent: .teal))
                        .sheet(isPresented: $showAddImageSheet) {
                            AddImageSheet(showSheet: $showAddImageSheet)
                        }
                    }

                    // Выход из аккаунта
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


                    Text("github.com/PhantomApple")
                        .font(.system(size: 10, weight: .medium))
                        .tracking(2)
                        .foregroundStyle(.white.opacity(0.35))
                        .padding(.top, 5)
                        .padding(.bottom, 20)
                }
                .padding(.horizontal, 20)
            }
        }
        .preferredColorScheme(.dark)
        .navigationBarBackButtonHidden(true)
        .alert(isPresented: $showAlert) {
            Alert(
                title: Text(alertTitle),
                message: Text(alertMessage),
                dismissButton: .default(Text("ОК"))
            )

        }

        .task {
            while !Task.isCancelled {
                await fetchNewSupportCount()

                do {
                    try await Task.sleep(for: .seconds(30))
                } catch {
                    break
                }
            }
        }

    }

    //MARK: - колво обращений
    @MainActor
    private func fetchNewSupportCount() async {
        do {
            let response: [SupportRequestCountItem] = try await SupabaseManager.shared.client
                .from("support_requests")
                .select("id")
                .eq("status", value: "new")
                .execute()
                .value

            newSupportCount = response.count

        } catch {
            print("Ошибка подсчёта новых обращений: \(error.localizedDescription)")
        }
    }

}
//#Preview {
//    AdminView(
//        user: User(id: 1, name: "John", email: "john@example.com", passwordHash: "hashed_john123", registeredAt: "2025-04-20T14:37:00.547593+00:00", userType: .client),
//        navigationPath: .constant(NavigationPath())
//    )
//}
