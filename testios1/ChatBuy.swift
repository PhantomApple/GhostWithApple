import SwiftUI

struct ChatBuy: View {
    let sessionId: Int
    let gameName: String

    @State private var messages: [ChatMessage] = []
    @State private var newMessage: String = ""
    @State private var errorMessage: String?
    @State private var isLoading = true

    @AppStorage("loggedInUserId") var loggedInUserId: Int?
    @State private var timer: Timer?

    var body: some View {
        VStack(spacing: 0) {
            // Верхняя часть: сообщения
            ScrollViewReader { scrollView in
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(gameName)
                            .font(.title2)
                            .bold()

                        if let error = errorMessage {
                            Text("Ошибка: \(error)")
                                .foregroundColor(.red)
                        }

                        ForEach(messages, id: \.id) { msg in
                            VStack(alignment: .leading) {
                                Text(msg.message)
                                Text("\(msg.user?.name ?? "Пользователь"), \(msg.sentAt.formattedChatDate())")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            }
                            .padding(8)
                            .background(Color(.tertiarySystemBackground))
                            .cornerRadius(6)
                        }
                    }
                    .padding()
                }
                .onChange(of: messages.count) { _ in
                    if let lastId = messages.last?.id {
                        withAnimation {
                            scrollView.scrollTo(lastId, anchor: .bottom)
                        }
                    }
                }
            }

            Divider()

            // Нижняя часть: ввод сообщения
            HStack {
                TextField("Сообщение...", text: $newMessage)
                    .textFieldStyle(.roundedBorder)
                    .frame(minHeight: 40)

                if !newMessage.isEmpty {
                    Button(action: { newMessage = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.red)
                    }
                }

                Button("✍️") {
                    Task { await sendMessage() }
                }
                .tint(.green)
                .buttonStyle(.borderedProminent)
            }
            .padding()
            .background(Color(.systemGray6))
        }
        .navigationTitle("Чат покупки")
        .onAppear {
            Task { await fetchMessages() }
            timer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { _ in
                Task { await fetchMessages() }
            }
        }
        .onDisappear {
            timer?.invalidate()
            timer = nil
        }
    }

    func fetchMessages() async {
        do {
            let response = try await SupabaseManager.shared.client
                .from("chat_messages")
                .select("id, session_id, sender_id, message, sent_at, users (id, name)")
                .eq("session_id", value: sessionId)
                .order("sent_at", ascending: true)
                .execute()

            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .custom { decoder in
                let container = try decoder.singleValueContainer()
                let dateString = try container.decode(String.self)

                let formatter = DateFormatter()
                formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSSSS"
                formatter.timeZone = TimeZone(secondsFromGMT: 0)

                if let date = formatter.date(from: dateString) {
                    return date
                }
                throw DecodingError.dataCorruptedError(
                    in: container,
                    debugDescription: "Invalid date format: \(dateString)"
                )
            }

            let fetched = try decoder.decode([ChatMessage].self, from: response.data)
            if fetched != messages {
                messages = fetched
            }
        } catch {
            errorMessage = "Ошибка загрузки: \(error.localizedDescription)"
        }

        isLoading = false
    }

    func sendMessage() async {
        guard let userId = loggedInUserId else {
            errorMessage = "Пользователь не авторизован"
            return
        }

        guard !newMessage.trimmingCharacters(in: .whitespaces).isEmpty else { return }

        let new = NewChatMessage(sessionId: sessionId, senderId: userId, message: newMessage)

        do {
            try await SupabaseManager.shared.client
                .from("chat_messages")
                .insert(new)
                .execute()

            newMessage = ""
            await fetchMessages()
        } catch {
            errorMessage = "Не удалось отправить сообщение: \(error.localizedDescription)"
        }
    }
}

extension Date {
    func formattedChatDate() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "d MMMM yyyy 'в' HH:mm"
        return formatter.string(from: self)
    }
}
