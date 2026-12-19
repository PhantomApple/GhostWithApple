
import SwiftUI
import Supabase

struct SupportRequestsView: View {

    private let client = SupabaseManager.shared.client

    @State private var requests: [SupportRequest] = []
    @State private var isLoading = false
    @State private var updatingID: Int?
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
                        Image(systemName: "tray")
                            .font(.system(size: 45))
                            .foregroundStyle(accentColor)

                        Text("Обращений пока нет")
                            .font(.title3.bold())
                            .foregroundStyle(.white)

                        Text("Новые обращения появятся здесь.")
                            .font(.subheadline)
                            .foregroundStyle(.gray)
                    }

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
        HStack {
            VStack(alignment: .leading, spacing: 5) {
                Text("Поддержка")
                    .font(.largeTitle.bold())
                    .foregroundStyle(.white)

                Text("Обращения пользователей")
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
                    .frame(width: 46, height: 46)
                    .background(accentColor.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .disabled(isLoading)
        }
        .padding()
    }

    // MARK: - Request Card

    private func requestCard(_ request: SupportRequest) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(request.name)
                        .font(.headline)
                        .foregroundStyle(.white)

                    Label(request.email, systemImage: "envelope")
                        .font(.caption)
                        .foregroundStyle(.gray)
                        .textSelection(.enabled)
                }

                Spacer()

                statusMenu(for: request)
            }

            Divider()
                .overlay(Color.white.opacity(0.1))

            Text(request.message)
                .font(.body)
                .foregroundStyle(.white.opacity(0.9))
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)

            HStack {
                Label(
                    formattedDate(request.createdAt),
                    systemImage: "calendar"
                )
                .font(.caption2)
                .foregroundStyle(.gray)

                Spacer()

                Text("#\(request.id)")
                    .font(.caption2.monospaced())
                    .foregroundStyle(.gray.opacity(0.7))
            }

            Divider()
                .overlay(Color.white.opacity(0.1))

            NavigationLink {
                SupportChatView(request: request, isStaff: true)
            } label: {
                HStack(spacing: 9) {
                    Image(systemName: "bubble.left.and.bubble.right.fill")

                    Text("Открыть переписку")

                    Spacer()

                    Image(systemName: "arrow.right")
                        .font(.caption.bold())
                }
                .font(.subheadline.bold())
                .foregroundStyle(accentColor)
                .padding(.vertical, 5)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(cardColor)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay {
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.white.opacity(0.07), lineWidth: 1)
        }
    }

    // MARK: - Status Menu

    private func statusMenu(for request: SupportRequest) -> some View {
        Menu {
            Button {
                Task {
                    await updateStatus(request, to: "new")
                }
            } label: {
                Label("Новое", systemImage: "circle")
            }

            Button {
                Task {
                    await updateStatus(request, to: "in_progress")
                }
            } label: {
                Label("В работе", systemImage: "clock")
            }

            Button {
                Task {
                    await updateStatus(request, to: "resolved")
                }
            } label: {
                Label("Решено", systemImage: "checkmark.circle")
            }
        } label: {
            HStack(spacing: 6) {
                if updatingID == request.id {
                    ProgressView()
                        .tint(.white)
                        .scaleEffect(0.7)
                } else {
                    Circle()
                        .fill(statusColor(request.status))
                        .frame(width: 7, height: 7)
                }

                Text(statusTitle(request.status))
                    .font(.caption.bold())

                Image(systemName: "chevron.down")
                    .font(.system(size: 9, weight: .bold))
            }
            .foregroundStyle(statusColor(request.status))
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(statusColor(request.status).opacity(0.12))
            .clipShape(Capsule())
        }
        .disabled(updatingID != nil)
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
                .order("created_at", ascending: false)
                .execute()
                .value

            requests = response
        } catch {
            errorMessage = "Не удалось загрузить обращения: \(error.localizedDescription)"
        }
    }

    // MARK: - Update Status

    @MainActor
    private func updateStatus(
        _ request: SupportRequest,
        to newStatus: String
    ) async {
        guard request.status != newStatus else { return }

        updatingID = request.id
        defer { updatingID = nil }

        do {
            try await client
                .from("support_requests")
                .update(["status": newStatus])
                .eq("id", value: request.id)
                .execute()

            await loadRequests()
        } catch {
            errorMessage = "Не удалось изменить статус: \(error.localizedDescription)"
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
