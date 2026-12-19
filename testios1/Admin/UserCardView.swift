
import SwiftUI
import Foundation
import Supabase

struct UserCardView: View {
    let user: User
    let onUpdate: () -> Void

    @State private var showEditSheet = false
    @State private var selectedUserType: UserType
    @State private var isBlocked: Bool
    @State private var isSaving = false
    @State private var errorMessage: String?

    //для истории
    @State private var purchaseChats: [AdminPurchaseChat] = []
    @State private var purchaseMessages: [AdminPurchaseMessage] = []

    @State private var discussions: [AdminDiscussion] = []
    @State private var discussionMessages: [AdminDiscussionMessage] = []

    @State private var supportRequests: [AdminSupportRequest] = []
    @State private var supportMessages: [AdminSupportMessage] = []

    @State private var isLoadingHistory = false
    @State private var historyError: String?


    init(user: User, onUpdate: @escaping () -> Void) {
        self.user = user
        self.onUpdate = onUpdate
        _selectedUserType = State(initialValue: user.userType)
        _isBlocked = State(initialValue: user.isBlocked)
    }

    var body: some View {
        HStack(spacing: 13) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.cyan.opacity(0.25),
                                Color.blue.opacity(0.15)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 48, height: 48)

                Image(systemName: user.isBlocked ? "person.crop.circle.badge.xmark" : "person.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(user.isBlocked ? .red : .cyan)
            }
            .overlay {
                Circle()
                    .stroke(
                        user.isBlocked ? Color.red.opacity(0.4) : Color.cyan.opacity(0.3),
                        lineWidth: 1
                    )
            }

            VStack(alignment: .leading, spacing: 5) {
                Text(user.name)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)

                Text(user.email)
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.55))
                    .lineLimit(1)

                HStack(spacing: 6) {
                    Text(user.userType.rawValue.uppercased())
                        .foregroundStyle(.cyan)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(Color.cyan.opacity(0.12))
                        .clipShape(Capsule())

                    if user.isBlocked {
                        Text("ЗАБЛОКИРОВАН")
                            .foregroundStyle(.red)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(Color.red.opacity(0.12))
                            .clipShape(Capsule())
                    }
                }
                .font(.system(size: 9, weight: .bold))
                .tracking(0.5)
            }

            Spacer(minLength: 0)

            Button {
                selectedUserType = user.userType
                isBlocked = user.isBlocked
                errorMessage = nil
                showEditSheet = true
            } label: {
                Image(systemName: "pencil")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.cyan)
                    .frame(width: 40, height: 40)
                    .background(Color.cyan.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
        }
        .padding(15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial)
        .background(Color.black.opacity(0.25))
        .clipShape(RoundedRectangle(cornerRadius: 19))
        .overlay {
            RoundedRectangle(cornerRadius: 19)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        }
        .shadow(color: .cyan.opacity(0.07), radius: 10, y: 4)
        .sheet(isPresented: $showEditSheet) {
            editSheet
                .preferredColorScheme(.dark)
                .task { await loadUserHistory() }
        }
    }

    private var editSheet: some View {
        NavigationStack {
            Form {
                Section("Информация о пользователе") {
                    LabeledContent("Имя", value: user.name)
                    LabeledContent("Почта", value: user.email)

                    LabeledContent(
                        "Регистрация",
                        value: user.registeredAt?.formattedUserDate()
                            ?? "Дата не указана"
                    )
                }

                Section("Роль пользователя") {
                    Picker("Тип пользователя", selection: $selectedUserType) {
                        ForEach(UserType.allCases, id: \.self) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Доступ к приложению") {
                    Toggle(isOn: $isBlocked) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(isBlocked ? "Аккаунт заблокирован" : "Аккаунт активен")
                                .font(.body)

                            Text(
                                isBlocked
                                ? "Пользователь не сможет войти в приложение"
                                : "Пользователь может пользоваться приложением"
                            )
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                    }
                    .tint(.red)
                }


                historySection


                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.black)
            .navigationTitle("Настройки пользователя")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") {
                        showEditSheet = false
                    }
                    .disabled(isSaving)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") {
                        Task {
                            await saveUserSettings()
                            await loadUserHistory()

                        }
                    }
                    .disabled(
                        isSaving ||
                        (selectedUserType == user.userType &&
                         isBlocked == user.isBlocked)
                    )
                }
            }
        }
    }

    private var historySection: some View {
        Section {
            if isLoadingHistory {
                HStack {
                    ProgressView()
                    Text("Загрузка истории переписок...")
                        .foregroundStyle(.secondary)
                }
            } else {
                if let historyError {
                    Text(historyError)
                        .foregroundStyle(.red)
                }

                DisclosureGroup {
                    if purchaseChats.isEmpty {
                        Text("Покупательских чатов нет")
                            .foregroundStyle(.secondary)
                    }

                    ForEach(purchaseChats) { chat in
                        DisclosureGroup {
                            let messages = purchaseMessages.filter {
                                $0.sessionId == chat.id
                            }

                            if messages.isEmpty {
                                Text("Сообщений пока нет")
                                    .foregroundStyle(.secondary)
                            }

                            ForEach(messages) { message in
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(message.senderId == user.id
                                         ? user.name
                                         : "Сотрудник")
                                    .font(.caption.bold())
                                    .foregroundStyle(.cyan)

                                    Text(message.message)
                                        .font(.subheadline)

                                    Text(message.sentAt)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.vertical, 5)
                            }
                        }
                        label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(chat.game?.name ?? "Игра")
                                        .font(.subheadline.weight(.semibold))

                                    Text("Чат №\(chat.id)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        NavigationLink(
                            destination: ChatBuy(
                                sessionId: chat.id,
                                gameName: chat.game?.name ?? "Игра"
                            ),
                            label: {
                                Label("Открыть чат", systemImage: "bubble.left.and.bubble.right")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.cyan)
                            }
                        )
                    }

                } label: {
                    historyLabel(
                        "Покупки",
                        count: purchaseChats.count,
                        icon: "cart.fill"
                    )
                }

                DisclosureGroup {
                    if discussions.isEmpty {
                        Text("Обсуждений нет")
                            .foregroundStyle(.secondary)
                    }

                    ForEach(discussions) { discussion in
                        DisclosureGroup {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(discussion.description)
                                    .font(.subheadline)

                                let comments = discussionMessages.filter {
                                    $0.discussionId == discussion.id
                                }

                                ForEach(comments) { comment in
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(comment.senderId == user.id
                                             ? user.name
                                             : "Участник")
                                            .font(.caption.bold())
                                            .foregroundStyle(.cyan)

                                        Text(comment.message)
                                            .font(.subheadline)

                                        Text(comment.createdAt)
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                    .padding(.vertical, 5)
                                }
                                // Обсуждения
                                NavigationLink {
                                    DiscusInfoView(gameId: nil, discussionId: discussion.id)
                                } label: {
                                    Label("Открыть обсуждение", systemImage: "text.bubble")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.cyan)
                                }
                            }
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(discussion.title)
                                    .font(.subheadline.weight(.semibold))

                                Text("Тема №\(discussion.id)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                } label: {
                    historyLabel(
                        "Обсуждения",
                        count: discussions.count,
                        icon: "text.bubble.fill"
                    )
                }

                DisclosureGroup {
                    if supportRequests.isEmpty {
                        Text("Обращений нет")
                            .foregroundStyle(.secondary)
                    }

                    ForEach(supportRequests) { request in
                        DisclosureGroup {
                            VStack(alignment: .leading, spacing: 10) {
                                Text(request.message)
                                    .font(.subheadline)

                                ForEach(
                                    supportMessages.filter {
                                        $0.requestId == request.id
                                    }
                                ) { message in
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(message.senderId == user.id
                                             ? user.name
                                             : "Поддержка")
                                            .font(.caption.bold())
                                            .foregroundStyle(.cyan)

                                        Text(message.message)
                                            .font(.subheadline)

                                        Text(message.createdAt)
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                    .padding(.vertical, 5)
                                }
                            }
                            NavigationLink {
                               SupportChatView(
                                   request: SupportRequest(
                                       id: request.id,
                                       name: request.name,
                                       email: request.email,
                                       message: request.message,
                                       status: request.status,
                                       createdAt: request.createdAt,
                                       userId: request.userId
                                   ),
                                   isStaff: true
                               )
                           } label: {
                               Label("Открыть обращение", systemImage: "headphones")
                                   .font(.subheadline.weight(.semibold))
                                   .foregroundStyle(.cyan)
                           }
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Обращение №\(request.id)")
                                    .font(.subheadline.weight(.semibold))

                                Text(request.status)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                } label: {
                    historyLabel(
                        "Поддержка",
                        count: supportRequests.count,
                        icon: "headphones"
                    )
                }
            }

            Button {
                Task {
                    await loadUserHistory()
                }
            } label: {
                Label("Обновить историю", systemImage: "arrow.clockwise")
                    .foregroundStyle(.cyan)
            }
            .disabled(isLoadingHistory)

        } header: {
            Text("История переписок")
        }
    }

    private func historyLabel(
        _ title: String,
        count: Int,
        icon: String
    ) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(.cyan)
                .frame(width: 25)

            Text(title)

            Spacer()

            Text("\(count)")
                .font(.caption.bold())
                .foregroundStyle(.cyan)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Color.cyan.opacity(0.12))
                .clipShape(Capsule())
        }

    }

    @MainActor
    private func loadUserHistory() async {
        guard !isLoadingHistory else { return }

        isLoadingHistory = true
        historyError = nil

        defer {
            isLoadingHistory = false
        }

        do {
            let client = SupabaseManager.shared.client

            // MARK: Покупки

            purchaseChats = try await client
                .from("chat_sessions")
                .select("id, game_id, games(id, name)")
                .eq("user_id", value: user.id)
                .order("created_at", ascending: false)
                .execute()
                .value

            if !purchaseChats.isEmpty {
                let ids = purchaseChats.map { $0.id }

                purchaseMessages = try await client
                    .from("chat_messages")
                    .select("id, session_id, sender_id, message, sent_at")
                    .in("session_id", values: ids)
                    .order("sent_at", ascending: true)
                    .execute()
                    .value
            } else {
                purchaseMessages = []
            }

            // MARK: Обсуждения

            discussions = try await client
                .from("discussion")
                .select("discusid, nameopis, opis, userid, datacreation")
                .eq("userid", value: user.id)
                .order("datacreation", ascending: false)
                .execute()
                .value

            if !discussions.isEmpty {
                let ids = discussions.map { $0.id }

                discussionMessages = try await client
                    .from("discussionmessage")
                    .select("messageid, discusid, userid, message, createdat")
                    .in("discusid", values: ids)
                    .order("createdat", ascending: true)
                    .execute()
                    .value
            } else {
                discussionMessages = []
            }

            // MARK: Поддержка

            supportRequests = try await client
                .from("support_requests")
                .select("id, name, email, message, status, created_at, user_id")
                .eq("user_id", value: user.id)
                .order("created_at", ascending: false)
                .execute()
                .value

            if !supportRequests.isEmpty {
                let ids = supportRequests.map { $0.id }

                supportMessages = try await client
                    .from("support_request_messages")
                    .select("id, request_id, sender_user_id, message, created_at")
                    .in("request_id", values: ids)
                    .order("created_at", ascending: true)
                    .execute()
                    .value
            } else {
                supportMessages = []
            }

        } catch {
            historyError = "Не удалось загрузить историю: \(error.localizedDescription)"
            print("Ошибка загрузки истории пользователя: \(error)")
        }
    }


    @MainActor
    private func saveUserSettings() async {
        guard !isSaving else { return }

        isSaving = true
        errorMessage = nil

        do {
            let update = UserSettingsUpdate(
                user_type: selectedUserType.rawValue,
                is_blocked: isBlocked,
                is_deleted: user.isDeleted
            )

            try await SupabaseManager.shared.client
                .from("users")
                .update(update)
                .eq("id", value: user.id)
                .execute()

            print("Настройки пользователя успешно обновлены!")

            onUpdate()
            showEditSheet = false

        } catch {
            errorMessage = "Не удалось сохранить настройки: \(error.localizedDescription)"
            print("Ошибка обновления пользователя: \(error)")
        }

        isSaving = false
    }

}

extension String {
    func formattedUserDate() -> String {
        let formats = [
            "yyyy-MM-dd'T'HH:mm:ss.SSSSSS",
            "yyyy-MM-dd'T'HH:mm:ss.SSSSS",
            "yyyy-MM-dd'T'HH:mm:ss.SSS",
            "yyyy-MM-dd'T'HH:mm:ss"
        ]

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current

        var date: Date?

        for format in formats {
            formatter.dateFormat = format
            if let parsedDate = formatter.date(from: self) {
                date = parsedDate
                break
            }
        }

        if date == nil {
            let isoFormatter = ISO8601DateFormatter()
            isoFormatter.formatOptions = [
                .withInternetDateTime,
                .withFractionalSeconds
            ]

            date = isoFormatter.date(from: self)
                ?? ISO8601DateFormatter().date(from: self)
        }

        guard let date else { return self }

        let outputFormatter = DateFormatter()
        outputFormatter.locale = Locale(identifier: "ru_RU")
        outputFormatter.timeZone = TimeZone.current
        outputFormatter.dateFormat = "d MMMM yyyy 'в' HH:mm"

        return outputFormatter.string(from: date)
    }
}
