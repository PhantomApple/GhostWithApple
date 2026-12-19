
import Foundation
import SwiftUI

@MainActor
final class AppState: ObservableObject {

    @Published var loggedInUser: User? = nil

    @AppStorage("loggedInUserId")
    var loggedInUserId: Int?

    func logout() async {
        do {
            try await SupabaseManager.shared.client.auth.signOut()
        } catch {
            print("Ошибка выхода из аккаунта: \(error)")
        }

        loggedInUser = nil
        loggedInUserId = nil
    }

    func login(user: User) {
        loggedInUser = user
        loggedInUserId = user.id
    }
}
