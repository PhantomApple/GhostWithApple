
import SwiftUI

struct ContentView: View {

    @EnvironmentObject var appState: AppState
    @State private var navigationPath = NavigationPath()
    @State private var isGuestSupportPresented = false
    var body: some View {
        NavigationStack(path: $navigationPath) {
            Group {
                if let user = appState.loggedInUser {
                    switch user.userType {
                    case .admin:
                        AdminView(
                            user: user,
                            navigationPath: $navigationPath
                        )

                    case .manager:
                        ManagerView(
                            user: user,
                            navigationPath: $navigationPath
                        )

                    case .client:
                        MagazView(
                            user: user,
                            navigationPath: $navigationPath
                        )
                    }
                } else {
                    welcomeScreen
                }
            }
        }
        .id(appState.loggedInUser?.id)
        .onChange(of: appState.loggedInUser?.id) { _, _ in
            navigationPath = NavigationPath()
        }
        .sheet(isPresented: $isGuestSupportPresented) {
            GuestSupportSheet()
                .preferredColorScheme(.dark)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
    }

    private var welcomeScreen: some View {
        ZStack {
            // Фоновое изображение
            Image("ghost_background")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
                .overlay {
                    Color.black.opacity(0.55)
                        .ignoresSafeArea()
                }

            // Декоративное свечение
            Circle()
                .fill(Color.cyan.opacity(0.13))
                .frame(width: 280, height: 280)
                .blur(radius: 90)
                .offset(x: -130, y: -220)

            Circle()
                .fill(Color.blue.opacity(0.13))
                .frame(width: 250, height: 250)
                .blur(radius: 90)
                .offset(x: 150, y: 180)

            VStack(spacing: 0) {

                Spacer()

                // Центральная карточка
                VStack(spacing: 24) {

                    // Логотип
//                    ZStack {
//                        Circle()
//                            .fill(
//                                LinearGradient(
//                                    colors: [
//                                        Color.cyan.opacity(0.3),
//                                        Color.blue.opacity(0.15)
//                                    ],
//                                    startPoint: .topLeading,
//                                    endPoint: .bottomTrailing
//                                )
//                            )
//                            .frame(width: 112, height: 112)
//
//                        Circle()
//                            .stroke(
//                                Color.cyan.opacity(0.6),
//                                lineWidth: 1.5
//                            )
//                            .frame(width: 112, height: 112)
//
//                        Image("ghost_avatar")
//                            .resizable()
//                            .scaledToFit()
//                            .frame(width: 88, height: 88)
//                            .clipShape(Circle())
//                    }
//                    .shadow(color: .cyan.opacity(0.3), radius: 18)

                    VStack(spacing: 12) {
                        Text("GhostWithApple")
                            .font(.system(size: 30, weight: .bold))
                            .foregroundStyle(.white)
                            .tracking(1)

                        Text("Добро пожаловать!")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.cyan)
                            .tracking(2)

                        Text("Твоя игровая вселенная начинается здесь")
                            .font(.system(size: 13))
                            .foregroundStyle(.white.opacity(0.6))
                            .multilineTextAlignment(.center)
                    }

                    Rectangle()
                        .fill(Color.white.opacity(0.12))
                        .frame(height: 1)

                    // Кнопки авторизации и регистрации
                    VStack(spacing: 14) {

                        NavigationLink {
                            AvtorizView()
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "person.fill")
                                    .font(.system(size: 17))

                                Text("Авторизация")
                                    .font(.system(size: 16, weight: .semibold))

                                Spacer()

                                Image(systemName: "arrow.right")
                                    .font(.system(size: 14, weight: .semibold))
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 20)
                            .frame(maxWidth: .infinity, minHeight: 58)
                            .background {
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(
                                        LinearGradient(
                                            colors: [
                                                Color.cyan.opacity(0.35),
                                                Color.blue.opacity(0.25)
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
                        }
                        .buttonStyle(ElegantDarkButtonStyle())

                        NavigationLink {
                            RegistrationView()
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "person.badge.plus")
                                    .font(.system(size: 17))

                                Text("Регистрация")
                                    .font(.system(size: 16, weight: .semibold))

                                Spacer()

                                Image(systemName: "arrow.right")
                                    .font(.system(size: 14, weight: .semibold))
                            }
                            .foregroundStyle(.white.opacity(0.9))
                            .padding(.horizontal, 20)
                            .frame(maxWidth: .infinity, minHeight: 58)
                            .background {
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(Color.white.opacity(0.06))
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(
                                                Color.white.opacity(0.18),
                                                lineWidth: 1
                                            )
                                    }
                            }
                        }
                        .buttonStyle(ElegantDarkButtonStyle())

                        Button {
                            isGuestSupportPresented = true
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "headset")
                                    .font(.system(size: 17))

                                Text("Связаться с поддержкой")
                                    .font(.system(size: 16, weight: .semibold))

                                Spacer()

                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 14, weight: .semibold))
                            }
                            .foregroundStyle(.cyan)
                            .padding(.horizontal, 20)
                            .frame(maxWidth: .infinity, minHeight: 58)
                            .background {
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(Color.cyan.opacity(0.09))
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(
                                                Color.cyan.opacity(0.35),
                                                lineWidth: 1
                                            )
                                    }
                            }
                        }
                        .buttonStyle(ElegantDarkButtonStyle())

                    }
                }
                .padding(28)
                .frame(maxWidth: 390)
                .background {
                    RoundedRectangle(cornerRadius: 28)
                        .fill(.ultraThinMaterial)
                        .environment(\.colorScheme, .dark)
                        .overlay {
                            RoundedRectangle(cornerRadius: 28)
                                .fill(Color.black.opacity(0.2))
                        }
                        .overlay {
                            RoundedRectangle(cornerRadius: 28)
                                .stroke(
                                    Color.white.opacity(0.16),
                                    lineWidth: 1
                                )
                        }
                }
                .shadow(color: .cyan.opacity(0.12), radius: 25, y: 10)
                .padding(.horizontal, 22)

                Spacer()

                // Подпись внизу
                Text("github.com/PhantomApple")
                    .font(.system(size: 10, weight: .medium))
                    .tracking(2)
                    .foregroundStyle(.white.opacity(0.4))
                    .padding(.bottom, 22)
            }
            .padding(.top, 20)
        }
        .preferredColorScheme(.dark)
    }
}

#Preview {
    ContentView()
        .environmentObject(AppState())
}
