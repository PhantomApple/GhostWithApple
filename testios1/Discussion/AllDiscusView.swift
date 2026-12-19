
import SwiftUI

struct AllDiscusView: View {

    let gameId: Int

    @EnvironmentObject private var appState: AppState

    @AppStorage("loggedInUserId")
    private var loggedInUserId: Int?

    @State private var discussions: [Discussion] = []
    @State private var isLoading = true
    @State private var errorMessage: String?

    @State private var showDiscusSheet = false
    @State private var showAlert = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""

    @State private var newNameOpis = ""
    @State private var newOpis = ""

    // Удаление
    @State private var selectedDiscussion: Discussion?
    @State private var showDeleteConfirmation = false
    @State private var isDeleting = false

    @State private var confirmingDeleteId: Int?


    // Доступ только для администратора и менеджера
    private var canManageDiscussions: Bool {
        guard let user = appState.loggedInUser else {
            return false
        }

        return user.userType == .admin ||
               user.userType == .manager
    }

    var body: some View {

        ZStack {

            // Фоновое изображение
            Image("ghost_in_garden")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            Color.black.opacity(0.65)
                .ignoresSafeArea()

            VStack(spacing: 0) {

                // Заголовок
                HStack {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Обсуждения")
                            .font(.largeTitle.bold())
                            .foregroundColor(.white)

                        Text("Общение пользователей")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.65))
                    }

                    Spacer()

                    Image(systemName: "bubble.left.and.bubble.right.fill")
                        .font(.system(size: 30))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.cyan, .blue],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 20)

                if isLoading {

                    Spacer()

                    ProgressView("Загрузка обсуждений...")
                        .tint(.cyan)
                        .foregroundColor(.white)

                    Spacer()

                } else if let errorMessage = errorMessage {

                    Spacer()

                    VStack(spacing: 14) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 35))
                            .foregroundColor(.orange)

                        Text(errorMessage)
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)

                        Button {
                            Task {
                                await fetchDiscussions()
                            }
                        } label: {
                            Label("Повторить", systemImage: "arrow.clockwise")
                        }
                        .buttonStyle(ElegantDarkButtonStyle())
                    }
                    .padding(25)

                    Spacer()

                } else if discussions.isEmpty {

                    Spacer()

                    VStack(spacing: 12) {
                        Image(systemName: "bubble.left.and.bubble.right")
                            .font(.system(size: 45))
                            .foregroundColor(.cyan.opacity(0.8))

                        Text("Пока нет обсуждений")
                            .font(.headline)
                            .foregroundColor(.white)

                        Text("Создай первую тему для общения")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.6))
                    }

                    Spacer()

                } else {

                    ScrollView {
                        LazyVStack(spacing: 14) {

                            ForEach(discussions) { discussion in

                                HStack(spacing: 10) {

                                    NavigationLink {
                                        DiscusInfoView(
                                            gameId: discussion.gameId,
                                            discussionId: discussion.id
                                        )
                                    } label: {

                                        VStack(alignment: .leading, spacing: 11) {

                                            HStack(alignment: .top) {

                                                Text(discussion.nameOpis)
                                                    .font(.headline)
                                                    .foregroundColor(.white)
                                                    .multilineTextAlignment(.leading)

                                                Spacer(minLength: 4)

                                                Image(systemName: "chevron.right")
                                                    .font(.caption.bold())
                                                    .foregroundColor(.cyan)
                                            }

                                            Text(discussion.opis)
                                                .font(.subheadline)
                                                .foregroundColor(.white.opacity(0.75))
                                                .lineLimit(3)
                                                .frame(
                                                    maxWidth: .infinity,
                                                    alignment: .leading
                                                )

                                            Divider()
                                                .overlay(Color.white.opacity(0.12))

                                            HStack(spacing: 6) {

                                                Image(systemName: "person.fill")
                                                    .foregroundColor(.cyan)

                                                Text(discussion.user?.name ?? "Пользователь")
                                                    .foregroundColor(.white.opacity(0.85))

                                                Spacer()

                                                Image(systemName: "calendar")
                                                    .foregroundColor(.cyan)

                                                Text(formatDate(from: discussion.dataCreation))
                                                    .foregroundColor(.white.opacity(0.65))
                                            }
                                            .font(.caption)
                                        }
                                        .padding(16)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(
                                            RoundedRectangle(cornerRadius: 18)
                                                .fill(.ultraThinMaterial)
                                                .environment(\.colorScheme, .dark)
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 18)
                                                .stroke(
                                                    Color.cyan.opacity(0.22),
                                                    lineWidth: 1
                                                )
                                        )
                                    }
                                    .buttonStyle(.plain)

                                    // Кнопка удаления только для admin / manager

                                    if canManageDiscussions {

                                        Button {

                                            if confirmingDeleteId == discussion.id {

                                                guard !isDeleting else { return }

                                                isDeleting = true

                                                Task { @MainActor in
                                                    await deleteDiscussion(discussion)
                                                    isDeleting = false
                                                }

                                            } else {

                                                withAnimation(.easeInOut(duration: 0.25)) {
                                                    confirmingDeleteId = discussion.id
                                                }

                                                Task {
                                                    try? await Task.sleep(for: .seconds(5))

                                                    await MainActor.run {
                                                        withAnimation(.easeInOut(duration: 0.25)) {
                                                            if confirmingDeleteId == discussion.id {
                                                                confirmingDeleteId = nil
                                                            }
                                                        }
                                                    }
                                                }
                                            }

                                        } label: {

                                            HStack(spacing: 8) {

                                                if isDeleting && confirmingDeleteId == discussion.id {

                                                    ProgressView()
                                                        .tint(.white)

                                                } else {

                                                    Image(systemName: confirmingDeleteId == discussion.id
                                                          ? "questionmark.circle.fill"
                                                          : "trash.fill")

                                                    Text(confirmingDeleteId == discussion.id
                                                         ? "Вы уверены?"
                                                         : "")
                                                }
                                            }
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(.white)
                                            .frame(
                                                minWidth: confirmingDeleteId == discussion.id ? 115 : 42,
                                                minHeight: 42
                                            )
                                            .padding(.horizontal, 8)
                                            .background {

                                                RoundedRectangle(cornerRadius: 13)
                                                    .fill(
                                                        confirmingDeleteId == discussion.id
                                                        ? Color.orange.opacity(0.25)
                                                        : Color.red.opacity(0.18)
                                                    )
                                                    .overlay {

                                                        RoundedRectangle(cornerRadius: 13)
                                                            .stroke(
                                                                confirmingDeleteId == discussion.id
                                                                ? Color.orange.opacity(0.6)
                                                                : Color.red.opacity(0.45),
                                                                lineWidth: 1
                                                            )
                                                    }
                                            }
                                        }
                                        .disabled(isDeleting)
                                        .buttonStyle(.plain)
                                        .animation(
                                            .easeInOut(duration: 0.25),
                                            value: confirmingDeleteId
                                        )
                                    }

                                }
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 15)
                    }
                    .refreshable {
                        await fetchDiscussions()
                    }
                }

                // Добавление обсуждения
                Button {
                    showDiscusSheet = true
                } label: {

                    HStack(spacing: 10) {
                        Image(systemName: "plus.bubble.fill")
                        Text("Добавить обсуждение")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .foregroundColor(.white)
                    .background(
                        LinearGradient(
                            colors: [
                                Color.cyan.opacity(0.85),
                                Color.blue.opacity(0.85)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 15))
                    .overlay(
                        RoundedRectangle(cornerRadius: 15)
                            .stroke(Color.white.opacity(0.2), lineWidth: 1)
                    )
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)

        .task {
            await fetchDiscussions()
        }

        .sheet(isPresented: $showDiscusSheet) {
            addDiscusSheet
        }

        .confirmationDialog(
            "Удалить обсуждение?",
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Удалить", role: .destructive) {
                guard let discussion = selectedDiscussion else {
                    return
                }

                Task {
                    await deleteDiscussion(discussion)
                }
            }

            Button("Отмена", role: .cancel) {
                selectedDiscussion = nil
            }
        } message: {
            Text("Обсуждение и связанные с ним комментарии будут удалены.")
        }

        .alert(alertTitle, isPresented: $showAlert) {
            Button("ОК", role: .cancel) { }
        } message: {
            Text(alertMessage)
        }
    }

    // MARK: - Добавление обсуждения

    private var addDiscusSheet: some View {

        NavigationStack {

            ZStack {

//                Color(red: 0.06, green: 0.09, blue: 0.14)
//                    .ignoresSafeArea()

                VStack(spacing: 20) {

                    VStack(alignment: .leading, spacing: 8) {
                        Label("Название обсуждения", systemImage: "text.alignleft")
                            .foregroundColor(.cyan)
                            .font(.caption.bold())

                        TextField("Например: Что думаете об игре?", text: $newNameOpis)
                            .padding(13)
                            .background(Color.white.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .foregroundColor(.white)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Label("Описание", systemImage: "text.aligncenter")
                            .foregroundColor(.cyan)
                            .font(.caption.bold())

                        TextField(
                            "Расскажите подробнее о теме...",
                            text: $newOpis,
                            axis: .vertical
                        )
                        .lineLimit(5...8)
                        .padding(13)
                        .background(Color.white.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .foregroundColor(.white)
                    }

                    Button {
                        Task {
                            await addDiscus()
                        }
                    } label: {
                        Label("Создать обсуждение", systemImage: "plus.circle.fill")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding(15)
                            .background(
                                LinearGradient(
                                    colors: [.cyan, .blue],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .foregroundColor(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }

                    Spacer()
                }
                .padding(20)
            }
            .navigationTitle("Новое обсуждение")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {

                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") {
                        showDiscusSheet = false
                    }
                    .foregroundColor(.cyan)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func addDiscus() async {

        guard let userId = loggedInUserId else {
            showMessage("Ошибка", "Пользователь не авторизован")
            return
        }

        let trimmedName = newNameOpis.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedOpis = newOpis.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedName.isEmpty, !trimmedOpis.isEmpty else {
            showMessage("Ошибка", "Название и описание не могут быть пустыми")
            return
        }

        guard trimmedOpis.count <= 500 else {
            showMessage("Ошибка", "Описание слишком длинное (максимум 500 символов)")
            return
        }

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        formatter.locale = Locale(identifier: "en_US_POSIX")

        let newDiscussion = NewDiscussion(
            nameopis: newNameOpis,
            opis: newOpis,
            datacreation: ISO8601DateFormatter().string(from: Date()),
            gameid: nil,
            userid: userId
        )

        do {
            try await SupabaseManager.shared.client
                .from("discussion")
                .insert(newDiscussion)
                .execute()

            newNameOpis = ""
            newOpis = ""
            showDiscusSheet = false

            await fetchDiscussions()

            showMessage("Успех", "Обсуждение добавлено!")

        } catch {
            print("Ошибка добавления обсуждения: \(error)")
            showMessage("Ошибка Supabase", error.localizedDescription)
        }
    }

    // MARK: - Удаление обсуждения


    private func deleteDiscussion(_ discussion: Discussion) async {

        guard canManageDiscussions else {
            showMessage("Доступ запрещён", "Недостаточно прав для удаления.")
            return
        }

        do {
            try await SupabaseManager.shared.client
                .from("discussion")
                .delete()
                .eq("discusid", value: discussion.id)
                .execute()

            discussions.removeAll {
                $0.id == discussion.id
            }

            confirmingDeleteId = nil

            showMessage("Успех", "Обсуждение удалено.")

        } catch {
            print("Ошибка удаления обсуждения: \(error)")
            confirmingDeleteId = nil
            showMessage("Ошибка удаления", error.localizedDescription)
        }
    }


    // MARK: - Загрузка обсуждений

    private func fetchDiscussions() async {

        isLoading = true
        errorMessage = nil

        do {
            let response = try await SupabaseManager.shared.client
                .from("discussion")
                .select("*, public_user_profiles(id, name)")
                .order("datacreation", ascending: false)
                .execute()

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

    // MARK: - Вспомогательные функции

    private func showMessage(_ title: String, _ message: String) {
        alertTitle = title
        alertMessage = message
        showAlert = true
    }

    private func formatDate(from string: String) -> String {

        let formats = [
            "yyyy-MM-dd'T'HH:mm:ss.SSSSSS",
            "yyyy-MM-dd'T'HH:mm:ss.SSS",
            "yyyy-MM-dd'T'HH:mm:ss",
            "yyyy-MM-dd HH:mm:ss"
        ]

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)

        for format in formats {
            formatter.dateFormat = format

            if let date = formatter.date(from: string) {
                let displayFormatter = DateFormatter()
                displayFormatter.dateFormat = "d MMMM yyyy, HH:mm"
                displayFormatter.locale = Locale(identifier: "ru_RU")
                displayFormatter.timeZone = .current

                return displayFormatter.string(from: date)
            }
        }

        return string
    }
}
