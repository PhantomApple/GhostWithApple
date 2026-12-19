import SwiftUI
import Storage
import PhotosUI

struct AddImageSheet: View {
    @Binding var showSheet: Bool
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var selectedImageData: Data?
    @State private var uploadMessage: String?

    @State private var nameImage = ""

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Выбор изображения")) {
                    TextField("название", text: $nameImage)
                    PhotosPicker("Выбрать из галереи", selection: $selectedPhoto, matching: .images)
                        .onChange(of: selectedPhoto) { newItem in
                            Task {
                                if let data = try? await newItem?.loadTransferable(type: Data.self) {
                                    selectedImageData = data
                                }
                            }
                        }

                    if let data = selectedImageData, let uiImage = UIImage(data: data) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFit()
                            .frame(height: 200)
                    }
                }

                if let uploadMessage = uploadMessage {
                    Text(uploadMessage)
                        .foregroundColor(.green)
                }
            }
            .navigationTitle("Добавить изображение")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Загрузить") {
                        if let data = selectedImageData {
                            Task {
                                await uploadImageAndSaveToDatabase(imageData: data)
                            }
                        }
                    }
                }

                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") {
                        showSheet = false
                    }
                }
            }
        }
    }

    func uploadImageAndSaveToDatabase(imageData: Data) async {

        let cleanName = nameImage
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "_")

        guard !cleanName.isEmpty else {
            uploadMessage = "Введите название изображения"
            return
        }

        let fileName = "\(cleanName).jpeg"
        let bucketName = "game-thumbnails"

        do {
            print("ШАГ 1: Загружаем файл")

            let options = FileOptions(
                cacheControl: "3600",
                contentType: "image/jpeg",
                upsert: true
            )

            try await SupabaseManager.shared.client.storage
                .from(bucketName)
                .upload(path: fileName, file: imageData, options: options)

            print("ШАГ 1: Успешно")
            print("ШАГ 2: Добавляем запись в images")

            let newImage = [
                "file_path": "\(bucketName)/\(fileName)"
            ]

            try await SupabaseManager.shared.client
                .from("images")
                .insert([newImage])
                .execute()

            print("ШАГ 2: Успешно")
            uploadMessage = "✅ Успешно загружено!"

        } catch {
            print("ОШИБКА ЗАГРУЗКИ: \(error)")
            uploadMessage = "❌ Ошибка: \(error.localizedDescription)"
        }
    }
}
