import SwiftUI

struct MainView: View {
    @EnvironmentObject var appState: AppState
    @AppStorage("loggedInUserId") private var loggedInUserId: Int?

    @State private var user: User?

    var body: some View {
        ZStack {
            if loggedInUserId == nil {
                ContentView()
            } else if let user = user {
                if user.userType == .admin {
                    AdminView(user: user, navigationPath: .constant(NavigationPath()))
                } else {
                    MagazView(user: user, navigationPath: .constant(NavigationPath()))
                }
            } else {
                ProgressView("Загрузка пользователя...")
            }
        }
        .onAppear {
            Task {
                await loadUser()
            }
        }
    }

    func loadUser() async {
        guard let userId = loggedInUserId else { return }
        do {
            let response = try await SupabaseManager.shared.client
                .from("users")
                .select()
                .eq("id", value: userId)
                .single()
                .execute()

            let decoder = JSONDecoder()
            self.user = try decoder.decode(User.self, from: response.data)
        } catch {
            print("Ошибка загрузки пользователя: \(error)")
            await appState.logout()
        }
    }
}
