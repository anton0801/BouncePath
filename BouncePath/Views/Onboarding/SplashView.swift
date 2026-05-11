import SwiftUI

struct SplashView: View {
    @State private var ballY: CGFloat = -60
    @State private var ballScale: CGFloat = 1.0
    @State private var glowOpacity: Double = 0
    @State private var titleOpacity: Double = 0
    @State private var subtitleOpacity: Double = 0
    @State private var pinOpacity: Double = 0
    @State private var bounceCount = 0
    @State private var ballX: CGFloat = 0

    let pinPositions: [CGPoint] = {
        var pins: [CGPoint] = []
        let cols = 7, rows = 5
        let spacing: CGFloat = 44
        for row in 0..<rows {
            let offset: CGFloat = row % 2 == 0 ? 0 : spacing / 2
            for col in 0..<cols {
                pins.append(CGPoint(
                    x: CGFloat(col) * spacing - CGFloat(cols-1) * spacing / 2 + offset,
                    y: CGFloat(row) * 50 + 60
                ))
            }
        }
        return pins
    }()

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: "0F0A1F"), Color(hex: "2A0F4F")],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            // Ambient glow
            GlowCircle(color: .accentSoft, size: 300, opacity: 0.2)
                .offset(x: -80, y: -100)
            GlowCircle(color: .ballBlue, size: 200, opacity: 0.15)
                .offset(x: 100, y: 80)

            VStack(spacing: 0) {
                Spacer()

                // Logo area with pins
                ZStack {
                    // Pins grid
                    ForEach(pinPositions.indices, id: \.self) { i in
                        Circle()
                            .fill(Color.pinActive)
                            .frame(width: 8, height: 8)
                            .offset(x: pinPositions[i].x, y: pinPositions[i].y)
                            .opacity(pinOpacity)
                            .shadow(color: .pinActive.opacity(0.8), radius: 4)
                    }

                    // Falling ball
                    Circle()
                        .fill(
                            RadialGradient(colors: [Color(hex: "C084FC"), Color(hex: "8B5CF6"), Color(hex: "4C1D95")],
                                           center: .topLeading, startRadius: 2, endRadius: 18)
                        )
                        .frame(width: 28, height: 28)
                        .shadow(color: .accentSoft.opacity(0.8), radius: 12)
                        .offset(x: ballX, y: ballY)
                        .scaleEffect(ballScale)
                }
                .frame(height: 340)

                // App Name
                VStack(spacing: 8) {
                    Text("Bounce Path")
                        .font(.system(size: 38, weight: .bold, design: .rounded))
                        .foregroundColor(.textPrimary)
                        .opacity(titleOpacity)

                    Text("Simulate your decisions")
                        .font(.system(size: 16, weight: .medium, design: .rounded))
                        .foregroundColor(.accentLight)
                        .opacity(subtitleOpacity)
                }

                Spacer()
            }
        }
        .onAppear { startAnimation() }
    }

    func startAnimation() {
        withAnimation(.easeIn(duration: 0.2)) { pinOpacity = 1 }

        // Ball drops through pins
        withAnimation(.easeIn(duration: 0.6).delay(0.3)) { ballY = 50 }
        withAnimation(.easeInOut(duration: 0.1).delay(0.9)) {
            ballScale = 0.85
            ballX = -12
        }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.5).delay(1.0)) {
            ballY = 10
            ballScale = 1.1
            ballX = 18
        }
        withAnimation(.easeInOut(duration: 0.15).delay(1.3)) {
            ballScale = 0.9
            ballX = -6
        }
        withAnimation(.spring(response: 0.25, dampingFraction: 0.6).delay(1.45)) {
            ballY = 30
            ballScale = 1.0
            ballX = 0
        }

        // Title appears
        withAnimation(.easeOut(duration: 0.6).delay(1.5)) {
            titleOpacity = 1
            glowOpacity = 1
        }
        withAnimation(.easeOut(duration: 0.5).delay(1.9)) { subtitleOpacity = 1 }
    }
}
