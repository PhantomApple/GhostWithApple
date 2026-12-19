
import SwiftUI

struct NewsCardView: View {
    let news: News

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {

            // Большое изображение
            newsImage

            // Заголовок
            Text(news.nameNews ?? "Без названия")
                .font(.title3.bold())
                .foregroundColor(.white)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)

            // Дата публикации
            if let dateString = news.dataCreation {
                Label(formatDate(from: dateString), systemImage: "calendar")
                    .font(.caption)
                    .foregroundColor(.cyan)
            }

            Divider()
                .overlay(Color.white.opacity(0.15))

            // Полный текст новости
            Text(news.newsText ?? "Текст новости отсутствует")
                .font(.body)
                .foregroundColor(.white.opacity(0.85))
                .lineSpacing(5)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack {
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.caption.bold())
                    .foregroundColor(.cyan.opacity(0.8))
            }
        }
        .padding(16)
        .frame(maxWidth: 650)
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial)
        .background(Color.black.opacity(0.25))
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay {
            RoundedRectangle(cornerRadius: 22)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        }
    }

    private var newsImage: some View {
        Group {
            if let urlString = news.thumbnailUrl,
               let url = URL(string: urlString) {

                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFit()

                    default:
                        imagePlaceholder
                    }
                }
            } else {
                imagePlaceholder
            }
        }
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 17))
    }

    private var imagePlaceholder: some View {
        ZStack {
            Color.white.opacity(0.08)

            Image(systemName: "newspaper.fill")
                .font(.system(size: 48))
                .foregroundColor(.cyan.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
        .frame(height: 220)
    }

    private func formatDate(from string: String) -> String {
        guard let date = parseDate(string) else {
            return string
        }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.timeZone = .current
        formatter.dateFormat = "d MMMM yyyy 'г. в' HH:mm"

        return formatter.string(from: date)
    }

    private func parseDate(_ string: String) -> Date? {
        let isoFormatter = ISO8601DateFormatter()

        isoFormatter.formatOptions = [
            .withInternetDateTime,
            .withFractionalSeconds
        ]

        if let date = isoFormatter.date(from: string) {
            return date
        }

        isoFormatter.formatOptions = [.withInternetDateTime]

        if let date = isoFormatter.date(from: string) {
            return date
        }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current

        let formats = [
            "yyyy-MM-dd'T'HH:mm:ss.SSSSSS",
            "yyyy-MM-dd'T'HH:mm:ss.SSSSS",
            "yyyy-MM-dd'T'HH:mm:ss.SSS",
            "yyyy-MM-dd'T'HH:mm:ss"
        ]

        for format in formats {
            formatter.dateFormat = format

            if let date = formatter.date(from: string) {
                return date
            }
        }

        return nil
    }
}
