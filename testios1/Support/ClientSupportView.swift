
import SwiftUI
import Supabase

struct ClientSupportView: View {

    let user: User

    private let client = SupabaseManager.shared.client

    @State private var requests: [SupportRequest] = []
    @State private var isLoading = false
    @State private var showCreateRequest = false
    @State private var errorMessage: String?

    private let backgroundColor = Color(red: 0.035, green: 0.055, blue: 0.075)
    private let cardColor = Color(red: 0.075, green: 0.105, blue: 0.13)
    private let accentColor = Color(red: 0.15, green: 0.85, blue: 0.82)

    var body: some View {
        ZStack {
            backgroundColor.ignoresSafeArea()

            VStack(spacing: 0) {
                header

                if isLoading && requests.isEmpty {
                    Spacer()

                    ProgressView("Загрузка обращений...")
                        .tint(accentColor)
                        .foregroundStyle(.white)

                    Spacer()
                } else if requests.isEmpty {
                    Spacer()

                    VStack(spacing: 14) {
                        Image(systemName: "headset")
                            .font(.system(size: 45))
                            .foregroundStyle(accentColor)

                        Text("У вас пока нет обращений")
                            .font(.title3.bold())
                            .foregroundStyle(.white)

                        Text("Если возникла проблема, создайте новое обращение.")
                            .font(.subheadline)
                            .foregroundStyle(.gray)
                            .multilineTextAlignment(.center)
                    }
                    .padding()

                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 14) {
                            ForEach(requests) { request in
                                requestCard(request)
                            }
                        }
                        .padding()
                    }
                    .refreshable {
                        await loadRequests()
                    }
                }
            }
        }
        .navigationTitle("Поддержка")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .sheet(isPresented: $showCreateRequest, onDismiss: {
            Task {
                await loadRequests()
            }
        }) {
            GuestSupportSheet(user: user)
        }
        .task {
            await loadRequests()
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

    private var header: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Мои обращения")
                        .font(.largeTitle.bold())
                        .foregroundStyle(.white)

                    Text("История общения со службой поддержки")
                        .font(.subheadline)
                        .foregroundStyle(.gray)
                }

                Spacer()

                Button {
                    Task {
                        await loadRequests()
                    }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(accentColor)
                        .frame(width: 44, height: 44)
                        .background(accentColor.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .disabled(isLoading)
            }

            Button {
                showCreateRequest = true
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "plus.circle.fill")
                    Text("Создать обращение")
                    Spacer()
                    Image(systemName: "arrow.right")
                }
                .font(.subheadline.bold())
                .foregroundStyle(.black)
                .padding(16)
                .frame(maxWidth: .infinity)
                .background(
                    LinearGradient(
                        colors: [.cyan, Color.blue.opacity(0.85)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 15))
            }
            .buttonStyle(.plain)
        }
        .padding()
    }

    // MARK: - Request Card

    private func requestCard(_ request: SupportRequest) -> some View {
        NavigationLink {
            SupportChatView(request: request, isStaff: false)
        } label: {
            VStack(alignment: .leading, spacing: 13) {
                HStack {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Обращение #\(request.id)")
                            .font(.headline)
                            .foregroundStyle(.white)

                        Text(formattedDate(request.createdAt))
                            .font(.caption)
                            .foregroundStyle(.gray)
                    }

                    Spacer()

                    HStack(spacing: 6) {
                        Circle()
                            .fill(statusColor(request.status))
                            .frame(width: 7, height: 7)

                        Text(statusTitle(request.status))
                            .font(.caption.bold())
                            .foregroundStyle(statusColor(request.status))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(statusColor(request.status).opacity(0.12))
                    .clipShape(Capsule())
                }

                Divider()
                    .overlay(Color.white.opacity(0.1))

                Text(request.message)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.8))
                    .lineLimit(3)
                    .frame(maxWidth: .infinity, alignment: .leading)

                HStack {
                    Label(
                        request.status == "resolved"
                            ? "Просмотр истории"
                            : "Открыть переписку",
                        systemImage: "bubble.left.and.bubble.right.fill"
                    )
                    .font(.caption.bold())
                    .foregroundStyle(accentColor)

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.caption.bold())
                        .foregroundStyle(accentColor)
                }
            }
            .padding(16)
            .background(cardColor)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay {
                RoundedRectangle(cornerRadius: 18)
                    .stroke(Color.white.opacity(0.07), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Load Requests

    @MainActor
    private func loadRequests() async {
        isLoading = true
        defer { isLoading = false }

        do {
            let response: [SupportRequest] = try await client
                .from("support_requests")
                .select()
                .eq("user_id", value: user.id)
                .order("created_at", ascending: false)
                .execute()
                .value

            requests = response
        } catch {
            errorMessage = "Не удалось загрузить обращения: \(error.localizedDescription)"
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
