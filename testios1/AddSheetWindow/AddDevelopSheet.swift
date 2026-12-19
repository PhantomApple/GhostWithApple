import SwiftUI

struct AddDevelopSheet: View {
    @Binding var showSheet: Bool
    @State private var errorMessage: String?

    @State private var developName = ""
    @State private var webUrl = ""

    @State private var developers: [Developer] = []

    @State private var showAlert = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""


    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Инфо об разработчике")) {

                   TextField("Название", text: $developName)
                    TextField("Сайт разработчика", text: $webUrl)
                       .keyboardType(.URL)
                       .textInputAutocapitalization(.never)
                       .autocorrectionDisabled()
                }
            }
            .navigationTitle("Добавить")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Сохранить") {
                        Task {
                            await addDevelop()
                        }
                    }
                    .disabled(developName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") {
                        showSheet = false
                    }
                }

            }
            .alert(isPresented: $showAlert) {
                  Alert(
                      title: Text(alertTitle),
                      message: Text(alertMessage),
                      dismissButton: .default(Text("ОК")) {
                          if alertTitle == "Успех" {
                              showSheet = false
                          }
                      }
                  )
              }
          }
      }
    func addDevelop() async {

    let name = developName.trimmingCharacters(in: .whitespacesAndNewlines)
         let website = webUrl.trimmingCharacters(in: .whitespacesAndNewlines)

    guard !name.isEmpty else {
               alertTitle = "Ошибка"
               alertMessage = "Введите название разработчика."
               showAlert = true
               return
           }

    let newDevelop = NewDeveloper(
             developerName: name,
             developerWeb: website
         )


    do {
            try await SupabaseManager.shared.client
                .from("developers")
                .insert(newDevelop)
                .execute()

            alertTitle = "Успех"
            alertMessage = "Разработчик успешно добавлен!"
            showAlert = true

        } catch {
            print("Ошибка добавления разработчика: \(error)")

            alertTitle = "Ошибка Supabase"
            alertMessage = error.localizedDescription
            showAlert = true
        }
    }
}
