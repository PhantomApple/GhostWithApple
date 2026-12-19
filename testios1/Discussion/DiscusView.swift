import SwiftUI

struct DiscusView: View {
    let gameId: Int
    @AppStorage("loggedInUserId") private var loggedInUserId: Int?

    @State private var discussions: [Discussion] = []
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var showDiscusSheet = false // всплывающее окно

    @State private var showAlert = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""

    // переменные для добавления обсуждения
    @State private var newNameOpis = ""
    @State private var newOpis = ""
    @State private var newDataCreation = ""


    var body: some View {

        VStack {
            if isLoading {
                ProgressView("Загрузка обсуждений...")
            } else if let errorMessage = errorMessage {
                Text("Ошибка: \(errorMessage)")
            } else {

                List(discussions) { discussion in
                    NavigationLink(
                        destination: DiscusInfoView(
                            gameId: discussion.gameId ?? gameId,
                            discussionId: discussion.id
                        )
                    ) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(discussion.nameOpis)
                                .font(.headline)
                            Text(discussion.opis)
                                .font(.body)
                            Text("Автор: \(discussion.user?.name ?? "Пользователь") | Дата: \(formatDate(from: discussion.dataCreation))")

                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                        .padding(.vertical, 4)
                    }

                }
                Button("Добавить обсуждение") {
                    showDiscusSheet = true
                }
                .tint(.green)
                .buttonStyle(.borderedProminent)
                .padding()

            }

        }
        .sheet(isPresented: $showDiscusSheet) {
            addDiscusSheet
        }



        .navigationTitle("Обсуждения")
        .onAppear {
            Task {
                await fetchDiscussions()
            }
        }
        .alert(isPresented: $showAlert) {
            Alert(title: Text(alertTitle), message: Text(alertMessage), dismissButton: .default(Text("ОК")))
        }
    }


    var addDiscusSheet: some View {
        NavigationView {
            Form {
                Section(header: Text("Инфо об обсуждении")){
                    TextField("Название", text: $newNameOpis)
                    TextField("описание", text: $newOpis)
                }
            }
            .navigationTitle("Добавить")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Сохранить") {
                        Task {

                            await addDiscus()
                        }
                    }
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") {
                        showDiscusSheet = false
                    }
                }
            }
        }
    }
    func addDiscus() async {
        print("🔄 Начало добавления обсуждения...")

        guard let userId = loggedInUserId else {
            alertTitle = "Ошибка"
            alertMessage = "Пользователь не авторизован"
            showAlert = true
            return
        }

        // Формат текущей даты
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        let currentDate = formatter.string(from: Date())

        let newDiscus = NewDiscussion (
            nameopis: newNameOpis,
            opis: newOpis,
            datacreation: currentDate,
            gameid: gameId,
            userid: userId
        )

        // Проверка на пустые поля и длину
        let trimmedNameOpis = newNameOpis.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedOpis = newOpis.trimmingCharacters(in: .whitespacesAndNewlines)

        if trimmedNameOpis.isEmpty || trimmedOpis.isEmpty {
            alertTitle = "Ошибка"
            alertMessage = "Название и описание не могут быть пустыми"
            showAlert = true
            return
        }

        if trimmedOpis.count > 500 {
            alertTitle = "Ошибка"
            alertMessage = "Описание слишком длинное (максимум 500 символов)"
            showAlert = true
            return
        }

        do {
            try await SupabaseManager.shared.client
                .from("discussion")
                .insert(newDiscus)
                .execute()

            alertTitle = "Успех"
            alertMessage = "Обсуждение добавлено!"
            showAlert = true
            showDiscusSheet = false

            // Очистка полей
            newNameOpis = ""
            newOpis = ""

            await fetchDiscussions() // Обновление списка
        } catch {
            print("❌ Ошибка добавления: \(error.localizedDescription)")
            alertTitle = "Ошибка Supabase"
            alertMessage = error.localizedDescription
            showAlert = true
        }
    }
    func formatDate(from string: String) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSSSS"
        formatter.timeZone = TimeZone(secondsFromGMT: 0)

        guard let date = formatter.date(from: string) else {
            return string // fallback
        }

        let displayFormatter = DateFormatter()
        displayFormatter.dateFormat = "d MMMM yyyy, HH:mm"
        displayFormatter.locale = Locale(identifier: "ru_RU")

        return displayFormatter.string(from: date)
    }



    func fetchDiscussions() async {
        isLoading = true
        errorMessage = nil

        do {
            let response = try await SupabaseManager.shared.client
                .from("discussion")
                .select("*, public_user_profiles(id, name)") //обращение к представлению
                .eq("gameid", value: gameId)
                .execute()

            let jsonString = String(data: response.data, encoding: .utf8) ?? "N/A"
            print("Discussion JSON: \(jsonString)")

            let decoder = JSONDecoder()

            let result = try decoder.decode(
                [Discussion].self,
                from: response.data
            )

            discussions = result

        } catch {
            print("Ошибка загрузки обсуждений: \(error)")
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

}
