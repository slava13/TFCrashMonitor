import SwiftUI

struct OnboardingLaunchAnimationView: View {
    @State private var iconScale: CGFloat = 0.3
    @State private var iconOpacity: Double = 0
    @State private var glowRadius: CGFloat = 10
    @State private var ring1Active = false
    @State private var ring2Active = false
    @State private var ring3Active = false
    @State private var textOpacity: Double = 0
    @State private var textOffset: CGFloat = 18
    @State private var subtextOpacity: Double = 0

    private let accentOrange = Color(red: 0.93, green: 0.66, blue: 0.39)
    private let primaryText  = Color(red: 0.96, green: 0.97, blue: 0.99)
    private let mutedText    = Color(red: 0.60, green: 0.65, blue: 0.74)

    var body: some View {
        ZStack {
            // Expanding pulse rings
            ring(scale: ring1Active ? 5.5 : 0.4,
                 opacity: ring1Active ? 0 : 0.55,
                 color: accentOrange)

            ring(scale: ring2Active ? 5.5 : 0.4,
                 opacity: ring2Active ? 0 : 0.40,
                 color: Color(red: 0.24, green: 0.76, blue: 0.82))

            ring(scale: ring3Active ? 5.5 : 0.4,
                 opacity: ring3Active ? 0 : 0.28,
                 color: accentOrange)

            // Glow behind icon
            Circle()
                .fill(accentOrange.opacity(0.22))
                .frame(width: 130, height: 130)
                .blur(radius: glowRadius)

            // App icon
            VStack(spacing: 22) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 100, height: 100)
                    .shadow(color: accentOrange.opacity(0.5), radius: 28, x: 0, y: 10)
                    .scaleEffect(iconScale)
                    .opacity(iconOpacity)

                VStack(spacing: 8) {
                    Text("You're all set!")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(primaryText)
                        .opacity(textOpacity)
                        .offset(y: textOffset)

                    Text("CrashMonitor is now watching your app from the menu bar.")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(mutedText)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 320)
                        .opacity(subtextOpacity)
                        .offset(y: textOffset)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear { runSequence() }
    }

    // MARK: - Helpers

    private func ring(scale: CGFloat, opacity: Double, color: Color) -> some View {
        Circle()
            .stroke(color, lineWidth: 1.2)
            .frame(width: 110, height: 110)
            .scaleEffect(scale)
            .opacity(opacity)
    }

    private func runSequence() {
        // Icon springs in
        withAnimation(.spring(response: 0.55, dampingFraction: 0.68)) {
            iconScale = 1.0
            iconOpacity = 1.0
            glowRadius = 38
        }

        // Ring 1
        withAnimation(.easeOut(duration: 1.6).delay(0.05)) {
            ring1Active = true
        }

        // Ring 2
        withAnimation(.easeOut(duration: 1.6).delay(0.28)) {
            ring2Active = true
        }

        // Ring 3
        withAnimation(.easeOut(duration: 1.6).delay(0.50)) {
            ring3Active = true
        }

        // "You're all set!" label
        withAnimation(.spring(response: 0.5, dampingFraction: 0.75).delay(0.55)) {
            textOpacity = 1.0
            textOffset = 0
        }

        // Sub-text fades in slightly after
        withAnimation(.easeOut(duration: 0.4).delay(0.80)) {
            subtextOpacity = 1.0
        }
    }
}
