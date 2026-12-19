import SwiftUI
import Storage
import PhotosUI

struct ElegantDarkButtonStyle: ButtonStyle {

    var accent: Color = Color(red: 0.20, green: 0.48, blue: 0.95)

    func makeBody(configuration: Configuration) -> some View {

        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 76)
            .padding(.horizontal, 8)
            .background {

                RoundedRectangle(cornerRadius: 18)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.07, green: 0.14, blue: 0.27),
                                Color(red: 0.035, green: 0.08, blue: 0.17)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(
                                accent.opacity(
                                    configuration.isPressed ? 0.75 : 0.42
                                ),
                                lineWidth: 1
                            )
                    }
                    .shadow(
                        color: accent.opacity(
                            configuration.isPressed ? 0.25 : 0.12
                        ),
                        radius: configuration.isPressed ? 8 : 5,
                        y: 3
                    )
            }
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(
                .easeOut(duration: 0.2),
                value: configuration.isPressed
            )
    }
}
