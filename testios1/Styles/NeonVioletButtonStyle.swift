import SwiftUI
import Storage
import PhotosUI

 struct NeonVioletButtonStyle: ButtonStyle {

    func makeBody(configuration: Configuration) -> some View {

        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 55)
            .background {

                RoundedRectangle(cornerRadius: 16)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.30, green: 0.13, blue: 0.52),
                                Color(red: 0.20, green: 0.08, blue: 0.38),
                                Color(red: 0.35, green: 0.12, blue: 0.48)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(
                                Color.purple.opacity(
                                    configuration.isPressed ? 0.85 : 0.55
                                ),
                                lineWidth: 1
                            )
                    }
                    .shadow(
                        color: Color.purple.opacity(
                            configuration.isPressed ? 0.28 : 0.16
                        ),
                        radius: configuration.isPressed ? 7 : 5,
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
