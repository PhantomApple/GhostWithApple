
import SwiftUI

struct GameCardView: View {

    let game: Game

    var body: some View {

        VStack(alignment: .leading, spacing: 11) {

            // Изображение и название
            ZStack(alignment: .bottomLeading) {

                gameImage

                LinearGradient(
                    colors: [.clear, .black.opacity(0.85)],
                    startPoint: .center,
                    endPoint: .bottom
                )

                Text(game.name)
                    .font(.headline.bold())
                    .foregroundColor(.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .padding(13)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 165)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: 17))

            // Описание
            Text(game.description ?? "Описание отсутствует")
                .font(.caption)
                .foregroundColor(.white.opacity(0.7))
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: 34, alignment: .top)

            Spacer(minLength: 0)

            // Цена и рейтинг
            HStack(spacing: 4) {

                HStack(spacing: 4) {
                    Image(systemName: "rublesign.circle.fill")
                        .foregroundColor(.cyan)

                    Text(game.price.map {
                        String(format: "%.2f ₽", $0)
                    } ?? "Бесплатно")
                    .foregroundColor(.cyan)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                }
                .layoutPriority(1)
                .frame(maxWidth: .infinity, alignment: .leading)

                HStack(spacing: 4) {
                    Image(systemName: "star.fill")
                        .foregroundColor(.yellow)

                    Text("\(game.rating.map { String($0) } ?? "—")/10")
                        .foregroundColor(.yellow)
                        .lineLimit(1)
                        .fixedSize()
                }
                .layoutPriority(2)
            }
            .font(.caption.weight(.semibold))
            .frame(maxWidth: .infinity)
        }
        .padding(13)
        .frame(maxWidth: .infinity)
        .frame(height: 290)
    }

    // MARK: - Изображение

    private var gameImage: some View {

        GeometryReader { geometry in

            if let urlString = game.thumbnailUrl,
               let url = URL(string: urlString) {

                AsyncImage(url: url) { phase in

                    switch phase {

                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(
                                width: geometry.size.width,
                                height: geometry.size.height
                            )
                            .clipped()

                    case .empty:
                        imagePlaceholder

                    case .failure:
                        imagePlaceholder

                    @unknown default:
                        imagePlaceholder
                    }
                }

            } else {
                imagePlaceholder
            }
        }
        .frame(height: 165)
        .clipped()
    }

    // MARK: - Заглушка

    private var imagePlaceholder: some View {

        ZStack {
            Color.white.opacity(0.08)

            Image(systemName: "gamecontroller.fill")
                .font(.system(size: 42))
                .foregroundColor(.cyan.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
        .frame(height: 165)
    }
}
