
import SwiftUI
import Supabase
import UIKit


private struct NewSupportRequest: Encodable {
    let name: String
    let email: String
    let message: String
    let userId: Int?

    enum CodingKeys: String, CodingKey {
        case name
        case email
        case message
        case userId = "user_id"
    }
}

struct GuestSupportSheet: View {

    // MARK: - Supabase

    private let client = SupabaseManager.shared.client
    let user: User?
    init(user: User? = nil) {
        self.user = user
    }
    // MARK: - Form

    @State private var name = ""
    @State private var email = ""
    @State private var initialMessage = ""

    // MARK: - State

    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var successMessage: String?

    @Environment(\.dismiss) private var dismiss

    // MARK: - Body

    var body: some View {

        ZStack {

            Color(red: 0.035, green: 0.045, blue: 0.075)
                .ignoresSafeArea()

            Circle()
                .fill(Color.cyan.opacity(0.12))
                .frame(width: 250, height: 250)
                .blur(radius: 90)
                .offset(x: 150, y: -300)

            VStack(spacing: 0) {

                header

                ScrollView {
                    formView
                        .padding(22)
                }
            }
        }
        .preferredColorScheme(.dark)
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
        .alert(
            "Готово",
            isPresented: Binding(
                get: { successMessage != nil },
                set: { if !$0 { successMessage = nil } }
            )
        ) {
            Button("OK") {
                successMessage = nil
                dismiss()
            }
        } message: {
            Text(successMessage ?? "")
        }
        .onAppear {
            if let user {
                name = user.name
                email = user.email
            }
        }
    }

    // MARK: - Header

    private var header: some View {

        HStack {

            Button {
                dismiss()
            } label: {

                Image(systemName: "chevron.left")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.cyan)
                    .frame(width: 42, height: 42)
                    .background(Color.white.opacity(0.07))
                    .clipShape(Circle())
            }

            Spacer()

            VStack(spacing: 3) {

                Text("GhostWithApple")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)

                Text("СЛУЖБА ПОДДЕРЖКИ")
                    .font(.system(size: 9, weight: .semibold))
                    .tracking(2)
                    .foregroundStyle(.cyan)
            }

            Spacer()

            Image(systemName: "headset")
                .font(.system(size: 19))
                .foregroundStyle(.cyan)
                .frame(width: 42, height: 42)
                .background(Color.cyan.opacity(0.1))
                .clipShape(Circle())
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 14)
    }

    // MARK: - Form

    private var formView: some View {

        VStack(alignment: .leading, spacing: 20) {

            Image(systemName: "message.and.waveform")
                .font(.system(size: 52))
                .foregroundStyle(.cyan)
                .frame(maxWidth: .infinity)
                .padding(.top, 12)

            VStack(spacing: 9) {

                Text("Чем можем помочь?")
                    .font(.system(size: 25, weight: .bold))
                    .foregroundStyle(.white)

                Text(
                    "Опишите свою проблему, и наша команда поддержки свяжется с вами по электронной почте."
                )
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .lineSpacing(4)
            }

            inputField(
                title: "Ваше имя",
                placeholder: "Введите имя",
                text: $name,
                icon: "person"
            )

            inputField(
                title: "Email",
                placeholder: "example@email.com",
                text: $email,
                icon: "envelope",
                keyboard: .emailAddress
            )

            VStack(alignment: .leading, spacing: 9) {

                Text("Описание проблемы")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.8))

                TextEditor(text: $initialMessage)
                    .scrollContentBackground(.hidden)
                    .foregroundStyle(.white)
                    .frame(minHeight: 150)
                    .padding(10)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay {
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color.white.opacity(0.12))
                    }
            }

            Button {
                Task {
                    await createRequest()
                }
            } label: {

                loadingButtonLabel("Отправить обращение")
            }
            .buttonStyle(ElegantDarkButtonStyle())
            .disabled(isLoading || !canCreateRequest)
            .opacity(canCreateRequest ? 1 : 0.5)

            Text(
                "Обращение можно отправить даже без авторизации в приложении."
            )
            .font(.system(size: 11))
            .foregroundStyle(.white.opacity(0.4))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Validation

    private var canCreateRequest: Bool {

        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        isValidEmail(email) &&
        !initialMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func isValidEmail(_ value: String) -> Bool {

        let email = value.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        return email.range(
            of: #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#,
            options: .regularExpression
        ) != nil
    }

    // MARK: - Supabase: Create Request

    @MainActor
    private func createRequest() async {

        guard canCreateRequest, !isLoading else { return }

        isLoading = true
        defer { isLoading = false }

        let request = NewSupportRequest(
            name: name.trimmingCharacters(
                in: .whitespacesAndNewlines
            ),
            email: email.trimmingCharacters(
                in: .whitespacesAndNewlines
            ),
            message: initialMessage.trimmingCharacters(
                in: .whitespacesAndNewlines
            ),
            userId: user?.id
        )

        do {

            try await client
                .from("support_requests")
                .insert(request)
                .execute()

            successMessage =
                "Ваше обращение успешно отправлено. Наша команда поддержки свяжется с вами по электронной почте."

        } catch {

            print("SUPPORT REQUEST ERROR: \(error)")
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Input Field

    private func inputField(
        title: String,
        placeholder: String,
        text: Binding<String>,
        icon: String,
        keyboard: UIKeyboardType = .default
    ) -> some View {

        VStack(alignment: .leading, spacing: 9) {

            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white.opacity(0.8))

            HStack(spacing: 11) {

                Image(systemName: icon)
                    .foregroundStyle(.cyan)
                    .frame(width: 20)

                TextField(placeholder, text: text)
                    .foregroundStyle(.white)
                    .keyboardType(keyboard)
                    .textInputAutocapitalization(
                        keyboard == .emailAddress ? .never : .sentences
                    )
                    .autocorrectionDisabled(keyboard == .emailAddress)
            }
            .padding(15)
            .background(Color.white.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay {
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color.white.opacity(0.12))
            }
        }
    }

    // MARK: - Button

    private func loadingButtonLabel(
        _ title: String
    ) -> some View {

        HStack {

            Spacer()

            if isLoading {

                ProgressView()
                    .tint(.black)

            } else {

                Text(title)
                    .font(.system(size: 15, weight: .semibold))
            }

            Spacer()
        }
        .foregroundStyle(.black)
        .padding(17)
        .background(
            LinearGradient(
                colors: [.cyan, Color.blue.opacity(0.85)],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 15))
    }
}
