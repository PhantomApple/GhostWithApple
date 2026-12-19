
import SwiftUI

struct NewsDetailView: View {
    let news: News

    var body: some View {
        ZStack {
            Image("ghost_in_garden")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            Color.black.opacity(0.68)
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {

                    newsImage

                    VStack(alignment: .leading, spacing: 15) {

                        Text(news.nameNews ?? "Без названия")
                            .font(.title2.bold())
                            .foregroundColor(.white)
                            .fixedSize(horizontal: false, vertical: true)

                        if let dateString = news.dataCreation {
                            Label(
                                formatDate(from: dateString),
                                systemImage: "calendar"
                            )
                            .font(.caption)
                            .foregroundColor(.cyan)
                        }

                        Divider()
                            .overlay(Color.white.opacity(0.15))

                        Text(news.newsText ?? "Текст новости отсутствует")
                            .font(.body)
                            .foregroundColor(.white.opacity(0.85))
                            .lineSpacing(6)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.ultraThinMaterial)
                    .background(Color.black.opacity(0.25))
                    .clipShape(RoundedRectangle(cornerRadius: 23))
                    .overlay {
                        RoundedRectangle(cornerRadius: 23)
                            .stroke(Color.white.opacity(0.12), lineWidth: 1)
                    }
                }
                .frame(maxWidth: 650)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
                .padding(.top, 15)
                .padding(.bottom, 30)
            }
        }
        .navigationTitle("Новость")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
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
        .clipShape(RoundedRectangle(cornerRadius: 23))
        .overlay {
            RoundedRectangle(cornerRadius: 23)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        }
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
