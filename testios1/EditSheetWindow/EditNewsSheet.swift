
import SwiftUI

private struct UpdateNews: Encodable {
    let namenews: String
    let news: String
    let thumbnail_url_id: Int?
}

struct EditNewsSheet: View {
    @Environment(\.dismiss) private var dismiss

    let news: News
    let onSaved: () -> Void

    @State private var name: String
    @State private var newsText: String
    @State private var selectedImageId: Int?

    @State private var images: [ImageData] = []
    @State private var selectedImageURL: URL?

    @State private var isSaving = false
    @State private var showAlert = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""

    init(news: News, onSaved: @escaping () -> Void) {
        self.news = news
        self.onSaved = onSaved

        _name = State(initialValue: news.nameNews ?? "")
        _newsText = State(initialValue: news.newsText ?? "")
        _selectedImageId = State(initialValue: news.thumbnailUrlId)
    }

    var body: some View {
        NavigationView {
            Form {
                Section("Информация о новости") {
                    TextField("Название", text: $name)

                    TextField("Текст новости", text: $newsText, axis: .vertical)
                        .lineLimit(5...12)
                }

                Section("Изображение") {
                    Picker("Обложка", selection: $selectedImageId) {
                        Text("Без изображения").tag(Int?.none)

                        ForEach(images) { image in
                            Text(image.filePath)
                                .tag(Optional(image.id))
                        }
                    }
                    .onChange(of: selectedImageId) { newValue in
                        updateImagePreview(id: newValue)
                    }

                    if let imageURL = selectedImageURL {
                        AsyncImage(url: imageURL) { image in
                            image
                                .resizable()
                                .scaledToFit()
                                .frame(maxWidth: .infinity)
                                .frame(height: 200)
                        } placeholder: {
                            ProgressView()
                                .frame(maxWidth: .infinity)
                                .frame(height: 200)
                        }
                    }
                }

                if let date = news.dataCreation {
                    Section("Дата публикации") {
                        Text(date)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Редактировать новость")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        Task {
                            await updateNews()
                        }
                    } label: {
                        if isSaving {
                            ProgressView()
                        } else {
                            Text("Сохранить")
                        }
                    }
                    .disabled(isSaving)
                }
            }
            .alert(alertTitle, isPresented: $showAlert) {
                Button("ОК") {}
            } message: {
                Text(alertMessage)
            }
        }
        .task {
            await fetchImages()
        }
        .preferredColorScheme(.dark)
    }

    @MainActor
    private func fetchImages() async {
        do {
            let response = try await SupabaseManager.shared.client
                .from("images")
                .select()
                .execute()

            images = try JSONDecoder().decode(
                [ImageData].self,
                from: response.data
            )

            updateImagePreview(id: selectedImageId)

        } catch {
            alertTitle = "Ошибка загрузки"
            alertMessage = error.localizedDescription
            showAlert = true
        }
    }

    private func updateImagePreview(id: Int?) {
        guard let id,
              let selected = images.first(where: { $0.id == id }) else {
            selectedImageURL = nil
            return
        }

        let cleanedPath = selected.filePath.replacingOccurrences(
            of: "game-thumbnails/",
            with: ""
        )

        do {
            selectedImageURL = try SupabaseManager.shared.client.storage
                .from("game-thumbnails")
                .getPublicURL(path: cleanedPath)
        } catch {
            print("Ошибка получения URL новости: \(error)")
            selectedImageURL = nil
        }
    }

    @MainActor
    private func updateNews() async {
        guard let newsId = news.id else {
            alertTitle = "Ошибка"
            alertMessage = "Не удалось определить ID новости."
            showAlert = true
            return
        }

        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !newsText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            alertTitle = "Проверьте данные"
            alertMessage = "Название и текст новости не должны быть пустыми."
            showAlert = true
            return
        }

        let updatedNews = UpdateNews(
            namenews: name,
            news: newsText,
            thumbnail_url_id: selectedImageId
        )

        isSaving = true
        defer { isSaving = false }

        do {
            try await SupabaseManager.shared.client
                .from("news")
                .update(updatedNews)
                .eq("newsid", value: newsId)
                .execute()

            onSaved()
            dismiss()

        } catch {
            alertTitle = "Ошибка сохранения"
            alertMessage = error.localizedDescription
            showAlert = true
        }
    }
}
