import SwiftUI

struct AddNewsSheet: View {
    @Binding var showSheet: Bool
    @State private var newNameNews = ""
    @State private var newNewsText = ""
    @State private var selectedImageId: Int?
    @State private var selectedImageURL: URL?
    @State private var showAlert = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""
    @State private var images: [ImageData] = []

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Инфо о новости")) {
                    TextField("Название", text: $newNameNews)
                    TextField("Текст новости", text: $newNewsText)

                    Picker("Изображение", selection: $selectedImageId) {
                        Text("Выбери изображение").tag(Int?.none)
                        ForEach(images) { image in
                            Text(image.filePath).tag(Optional(image.id))
                        }
                    }
                    .onChange(of: selectedImageId) { newValue in
                        if let selectedId = newValue,
                           let selected = images.first(where: { $0.id == selectedId }) {
                            let cleanedPath = selected.filePath.replacingOccurrences(of: "game-thumbnails/", with: "")
                            do {
                                selectedImageURL = try SupabaseManager.shared.client.storage
                                    .from("game-thumbnails")
                                    .getPublicURL(path: cleanedPath)
                            } catch {
                                print("Ошибка получения URL: \(error)")
                            }
                        } else {
                            selectedImageURL = nil
                        }
                    }

                    if let imageURL = selectedImageURL {
                        AsyncImage(url: imageURL) { image in
                            image.resizable().scaledToFit().frame(height: 200)
                        } placeholder: {
                            ProgressView()
                        }
                    }
                }
            }
            .navigationTitle("Добавить новость")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") {
                        Task { await addNews() }
                    }
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { showSheet = false }
                }
            }
            .alert(isPresented: $showAlert) {
                Alert(title: Text(alertTitle), message: Text(alertMessage), dismissButton: .default(Text("ОК")))
            }
        }
        .task {
            await fetchImages()
        }
    }

    private func fetchImages() async {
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

    private func addNews() async {
        guard let thumbnailId = selectedImageId else {
            alertTitle = "Ошибка"
            alertMessage = "Выбери изображение для новости."
            showAlert = true
            return
        }

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        let currentDate = formatter.string(from: Date())

        let newsItem = News(
            id: nil,
            nameNews: newNameNews,
            newsText: newNewsText,
            thumbnailUrlId: thumbnailId,
            thumbnailUrl: nil,
            dataCreation: currentDate
        )

        do {
            _ = try await SupabaseManager.shared.client
                .from("news")
                .insert([newsItem])
                .execute()

            alertTitle = "Успех"
            alertMessage = "Новость успешно добавлена!"
            showAlert = true
            showSheet = false
        } catch {
            alertTitle = "Ошибка Supabase"
            alertMessage = error.localizedDescription
            showAlert = true
        }
    }


}
