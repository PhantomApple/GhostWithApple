
import SwiftUI
import Supabase

struct SupportChatView: View {

    let request: SupportRequest
    let isStaff: Bool

    private let client = SupabaseManager.shared.client

    @AppStorage("loggedInUserId")
    private var loggedInUserId = 0

    @State private var messages: [SupportRequestMessage] = []
    @State private var currentStatus: String
    @State private var messageText = ""
    @State private var isLoading = false
    @State private var isSending = false
    @State private var errorMessage: String?

    private let backgroundColor = Color(red: 0.035, green: 0.055, blue: 0.075)
    private let cardColor = Color(red: 0.075, green: 0.105, blue: 0.13)
    private let accentColor = Color(red: 0.15, green: 0.85, blue: 0.82)

    init(request: SupportRequest, isStaff: Bool) {
        self.request = request
        self.isStaff = isStaff
        _currentStatus = State(initialValue: request.status)
    }

    private var canSend: Bool {
        currentStatus != "resolved" &&
        loggedInUserId > 0 &&
        !isSending
    }

    var body: some View {
        ZStack {
            backgroundColor.ignoresSafeArea()

            VStack(spacing: 0) {
                chatHeader

                if isLoading && messages.isEmpty {
                    Spacer()

                    ProgressView("Загрузка переписки...")
                        .tint(accentColor)
                        .foregroundStyle(.white)

                    Spacer()
                } else if messages.isEmpty {
                    Spacer()

                    VStack(spacing: 12) {
                        Image(systemName: "bubble.left.and.bubble.right")
                            .font(.system(size: 42))
                            .foregroundStyle(accentColor)

                        Text("Пока нет сообщений")
                            .font(.headline)
                            .foregroundStyle(.white)

                        Text("Начните переписку, отправив сообщение.")
                            .font(.subheadline)
                            .foregroundStyle(.gray)
                            .multilineTextAlignment(.center)
                    }
                    .padding()

                    Spacer()
                } else {
                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(spacing: 14) {
                                ForEach(messages) { message in
                                    messageBubble(message)
                                        .id(message.id)
                                }
                            }
                            .padding()
                        }
                        .onChange(of: messages.count) { _, _ in
                            guard let lastMessage = messages.last else { return }

                            withAnimation {
                                proxy.scrollTo(lastMessage.id, anchor: .bottom)
                            }
                        }
                        .refreshable {
                            await refreshChat()
                        }
                    }
                }

                if currentStatus == "resolved" {
                    closedChatNotice
                } else {
                    messageInput
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await refreshChat()

            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: .seconds(5))
                } catch {
                    break
                }

                await refreshChat()
            }
        }
        .alert(
            "Ошибка",
            isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) {
                errorMessage = nil
            }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    // MARK: - Header

    private var chatHeader: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(isStaff ? request.name : "Поддержка")
                        .font(.title2.bold())
                        .foregroundStyle(.white)

                    Text("Обращение #\(request.id)")
                        .font(.caption)
                        .foregroundStyle(.gray)
                }

                Spacer()

                HStack(spacing: 6) {
                    Circle()
                        .fill(statusColor(currentStatus))
                        .frame(width: 7, height: 7)

                    Text(statusTitle(currentStatus))
                        .font(.caption.bold())
                        .foregroundStyle(statusColor(currentStatus))
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 8)
                .background(statusColor(currentStatus).opacity(0.12))
                .clipShape(Capsule())
            }

            Text(request.message)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.7))
                .lineLimit(3)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding()
        .background(cardColor)
    }

    // MARK: - Message Bubble

    private func messageBubble(
        _ message: SupportRequestMessage
    ) -> some View {
        let isMine = message.senderUserId == loggedInUserId

        let senderTitle: String = {
            if isMine {
                return "Вы"
            }

            if isStaff {
                return message.senderUserId == request.userId
                    ? "Клиент"
                    : "Поддержка"
            }

            return "Поддержка"
        }()

        return HStack {
            if isMine {
                Spacer(minLength: 45)
            }

            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text(senderTitle)
                        .font(.caption.bold())
                        .foregroundStyle(isMine ? accentColor : .white.opacity(0.65))

                    Spacer()

                    Text(formattedDate(message.createdAt))
                        .font(.system(size: 10))
                        .foregroundStyle(.gray)
                }

                Text(message.message)
                    .font(.body)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
            }
            .padding(13)
            .background(
                isMine
                    ? accentColor.opacity(0.14)
                    : cardColor
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay {
                RoundedRectangle(cornerRadius: 16)
                    .stroke(
                        isMine
                            ? accentColor.opacity(0.25)
                            : Color.white.opacity(0.06),
                        lineWidth: 1
                    )
            }

            if !isMine {
                Spacer(minLength: 45)
            }
        }
    }

    // MARK: - Input

    private var messageInput: some View {
        HStack(spacing: 10) {
            TextField("Введите сообщение...", text: $messageText, axis: .vertical)
                .lineLimit(1...4)
                .padding(12)
                .foregroundStyle(.white)
                .background(cardColor)
                .clipShape(RoundedRectangle(cornerRadius: 14))

            Button {
                Task {
                    await sendMessage()
                }
            } label: {
                Group {
                    if isSending {
                        ProgressView()
                            .tint(.black)
                    } else {
                        Image(systemName: "arrow.up")
                            .font(.system(size: 17, weight: .bold))
                    }
                }
                .foregroundStyle(.black)
                .frame(width: 46, height: 46)
                .background(accentColor)
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .disabled(!canSend || messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .opacity(canSend ? 1 : 0.5)
        }
        .padding()
        .background(backgroundColor)
    }

    // MARK: - Closed Notice

    private var closedChatNotice: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)

            Text("Обращение завершено. Отправка сообщений недоступна.")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.75))
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(cardColor)
    }

    // MARK: - Refresh

    @MainActor
    private func refreshChat() async {
        do {
            let statusResult: SupportRequestStatus = try await client
                .from("support_requests")
                .select("status")
                .eq("id", value: request.id)
                .single()
                .execute()
                .value

            currentStatus = statusResult.status

            let response: [SupportRequestMessage] = try await client
                .from("support_request_messages")
                .select()
                .eq("request_id", value: request.id)
                .order("created_at", ascending: true)
                .execute()
                .value

            messages = response
            isLoading = false

        } catch {
            isLoading = false
            errorMessage = "Не удалось обновить переписку: \(error.localizedDescription)"
        }
    }

    // MARK: - Send Message

    @MainActor
    private func sendMessage() async {
        let trimmedMessage = messageText.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !trimmedMessage.isEmpty,
              canSend else {
            return
        }

        isSending = true
        defer { isSending = false }

        do {
            let newMessage = NewSupportRequestMessage(
                requestId: request.id,
                senderUserId: loggedInUserId,
                message: trimmedMessage
            )

            try await client
                .from("support_request_messages")
                .insert(newMessage)
                .execute()

            messageText = ""
            await refreshChat()

        } catch {
            errorMessage = "Не удалось отправить сообщение: \(error.localizedDescription)"
        }
    }

    // MARK: - Helpers

    private func statusTitle(_ status: String) -> String {
        switch status {
        case "new":
            return "Новое"
        case "in_progress":
            return "В работе"
        case "resolved":
            return "Решено"
        default:
            return status
        }
    }

    private func statusColor(_ status: String) -> Color {
        switch status {
        case "new":
            return .orange
        case "in_progress":
            return .cyan
        case "resolved":
            return .green
        default:
            return .gray
        }
    }

    private func formattedDate(_ value: String) -> String {
        let fractionalFormatter = ISO8601DateFormatter()
        fractionalFormatter.formatOptions = [
            .withInternetDateTime,
            .withFractionalSeconds
        ]

        let standardFormatter = ISO8601DateFormatter()

        let date = fractionalFormatter.date(from: value)
            ?? standardFormatter.date(from: value)

        guard let date else { return value }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateStyle = .medium
        formatter.timeStyle = .short

        return formatter.string(from: date)
    }
}
