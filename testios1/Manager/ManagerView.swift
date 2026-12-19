
import SwiftUI


private struct SupportRequestCountItem: Decodable { //для счетчика
    let id: Int
}


struct ManagerView: View {

    let user: User

    @EnvironmentObject var appState: AppState
    @Binding var navigationPath: NavigationPath

    @AppStorage("loggedInUserId") private var loggedInUserId: Int?

    @State private var isLoggingOut = false

    @State private var showLogoutConfirmation = false

    @State private var showAddGameSheet = false
    @State private var showAddNewsSheet = false
    @State private var showAddImageSheet = false
    @State private var showAddDevelopSheet = false

    @State private var errorMessage: String?
    @State private var showAlert = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""

    @State private var newSupportCount = 0

    // Две колонки кнопок
    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var body: some View {

        ZStack {

            // Фоновое изображение
            GeometryReader { geometry in
                Image("ghost_in_bench")
                    .resizable()
                    .scaledToFill()
                    .frame(
                        width: geometry.size.width,
                        height: geometry.size.height
                    )
                    .clipped()
                    .overlay(Color.black.opacity(0.7))
            }
            .ignoresSafeArea()

            ScrollView(showsIndicators: false) {

                VStack(spacing: 24) {

                    // Заголовок
                    VStack(spacing: 10) {

//                        Image(systemName: "person.crop.rectangle.fill")
//                            .font(.system(size: 36))
//                            .foregroundStyle(
//                                LinearGradient(
//                                    colors: [
//                                        .cyan,
//                                        .teal
//                                    ],
//                                    startPoint: .topLeading,
//                                    endPoint: .bottomTrailing
//                                )
//                            )
//                            .padding(16)
//                            .background {
//                                Circle()
//                                    .fill(Color.cyan.opacity(0.12))
//                                    .overlay {
//                                        Circle()
//                                            .stroke(
//                                                Color.cyan.opacity(0.35),
//                                                lineWidth: 1
//                                            )
//                                    }
//                            }

//                        Text("Добро пожаловать")
//                            .font(.system(size: 15, weight: .medium))
//                            .foregroundStyle(.white.opacity(0.7))
//
//                        Text(user.name)
//                            .font(.system(size: 27, weight: .bold))
//                            .foregroundStyle(.white)
//
//                        Text("MANAGER PANEL")
//                            .font(.system(size: 11, weight: .bold))
//                            .tracking(3)
//                            .foregroundStyle(.cyan)
//                    }
//                    .frame(maxWidth: .infinity)
//                    .padding(.top, 25)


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
                    // Кнопки панели
                    LazyVGrid(columns: columns, spacing: 14) {

                        NavigationLink(
                            destination: ProfileView(
                                user: user,
                                navigationPath: $navigationPath
                            )
                        ) {
                            Label(
                                "Профиль",
                                systemImage: "person.fill"
                            )
                        }

                        NavigationLink(destination: GameListView()) {
                            Label(
                                "Игры",
                                systemImage: "gamecontroller.fill"
                            )
                        }

                        NavigationLink(destination: NewsListView()) {
                            Label(
                                "Новости",
                                systemImage: "newspaper.fill"
                            )
                        }

                        NavigationLink(
                            destination: ChatsBuy(
                                user: user,
                                navigationPath: $navigationPath
                            )
                        ) {
                            Label(
                                "Чаты",
                                systemImage: "bubble.left.and.bubble.right.fill"
                            )
                        }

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


                        Button {
                            showAddGameSheet = true
                        } label: {
                            Label(
                                "Добавить игру",
                                systemImage: "plus.rectangle.fill"
                            )
                        }
                        .sheet(isPresented: $showAddGameSheet) {
                            AddGameSheet(
                                showSheet: $showAddGameSheet
                            )
                        }

                        Button {
                            showAddDevelopSheet = true
                        } label: {
                            Label("Добавить разработчика",
                                  systemImage: "person.badge.plus"
                            )
                        }
                        .sheet(isPresented: $showAddDevelopSheet) {
                            AddDevelopSheet(
                                showSheet: $showAddDevelopSheet
                            )
                        }



                        Button {
                            showAddNewsSheet = true
                        } label: {
                            Label(
                                "Добавить новость",
                                systemImage: "doc.badge.plus"
                            )
                        }
                        .sheet(isPresented: $showAddNewsSheet) {
                            AddNewsSheet(
                                showSheet: $showAddNewsSheet
                            )
                        }

                        Button {
                            showAddImageSheet = true
                        } label: {
                            Label(
                                "Добавить изображение",
                                systemImage: "photo.badge.plus"
                            )
                        }
                        .sheet(isPresented: $showAddImageSheet) {
                            AddImageSheet(
                                showSheet: $showAddImageSheet
                            )
                        }
                    }
                    .buttonStyle(ElegantDarkButtonStyle())

                    // Кнопка выхода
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

                    Spacer(minLength: 20)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 25)
            }
        }
        .navigationTitle("Панель менеджера")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbarColorScheme(.dark, for: .navigationBar)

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
