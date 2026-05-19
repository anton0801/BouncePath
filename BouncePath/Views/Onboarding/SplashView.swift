import SwiftUI
import Combine
import Network

struct SplashBall: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    let color: Color
    let trailColor: Color
    let colorIdx: Int
    var trail: [CGPoint] = []
    var landed: Bool = false
    var alpha: Double = 1.0
    var glowExtra: CGFloat = 0
}

struct SplashRipple: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    var radius: CGFloat = 0
    let maxRadius: CGFloat = 30
    var alpha: Double = 0.9
    let color: Color
}

struct SplashPin {
    var x: CGFloat
    var y: CGFloat
    var pulse: CGFloat = 0
    let radius: CGFloat = 4.5
}

final class DisplayLinkProxy: NSObject {
    weak var target: BouncePathViewModel?
    init(target: BouncePathViewModel) { self.target = target }
    @objc func tick() {
        DispatchQueue.main.async {
            self.target?.tick()
        }
    }
}

struct SplashView: View {
    @StateObject private var viewModel = BouncePathViewModel()
    @State private var cancellables = Set<AnyCancellable>()
    @State private var networkMonitor = NWPathMonitor()
    
    private func setupStreams() {
        NotificationCenter.default.publisher(for: Notification.Name("ConversionDataReceived"))
            .compactMap { $0.userInfo?["conversionData"] as? [String: Any] }
            .sink { data in
                viewModel.ingestAttribution(data)
            }
            .store(in: &cancellables)
        
        NotificationCenter.default.publisher(for: Notification.Name("deeplink_values"))
            .compactMap { $0.userInfo?["deeplinksData"] as? [String: Any] }
            .sink { data in
                viewModel.ingestDeeplinks(data)
            }
            .store(in: &cancellables)
    }

    var body: some View {
        NavigationView {
            GeometryReader { geo in
                ZStack {
                    // Background gradient
                    LinearGradient(
                        stops: [
                            .init(color: Color(hex: "0B061A"), location: 0),
                            .init(color: Color(hex: "1A0A35"), location: 0.4),
                            .init(color: Color(hex: "2A0F4F"), location: 1)
                        ],
                        startPoint: .top, endPoint: .bottom
                    )
                    .ignoresSafeArea()

                    NavigationLink(
                        destination: BouncePathWebView().navigationBarHidden(true),
                        isActive: $viewModel.navigateToWeb
                    ) { EmptyView() }
                    
                    NavigationLink(
                        destination: RootView().navigationBarBackButtonHidden(true),
                        isActive: $viewModel.navigateToMain
                    ) { EmptyView() }
                    
                    // Ambient glow blobs (static, cheap)
                    Circle()
                        .fill(Color.accentSoft.opacity(0.14))
                        .frame(width: 300, height: 300)
                        .blur(radius: 90)
                        .offset(x: -90, y: -160)

                    Circle()
                        .fill(Color.ballBlue.opacity(0.10))
                        .frame(width: 220, height: 220)
                        .blur(radius: 70)
                        .offset(x: 110, y: 40)

                    Circle()
                        .fill(Color.ballPink.opacity(0.09))
                        .frame(width: 180, height: 180)
                        .blur(radius: 60)
                        .offset(x: -50, y: 220)

                    PhysicsCanvas(vm: viewModel)
                        .ignoresSafeArea()
                        .blur(radius: 7)

                    VStack(spacing: 0) {
                        Spacer()

                        // Title
                        VStack(spacing: 10) {
                            Text("Bounce Path")
                                .font(.system(size: 42, weight: .heavy, design: .rounded))
                                .foregroundColor(.textPrimary)

                            Text("Simulate your decisions")
                                .font(.system(size: 17, weight: .bold, design: .rounded))
                                .foregroundColor(.accentLight)
                                .opacity(viewModel.subtitleAlpha)
                        }
                        .opacity(viewModel.titleAlpha)
                        .animation(.easeOut(duration: 0.4), value: viewModel.titleAlpha)
                        .padding(.bottom, 32)

                        PulsingDots()
                            .opacity(viewModel.buttonAlpha)
                            .animation(.easeOut(duration: 0.4), value: viewModel.buttonAlpha)
                            .padding(.bottom, 56)
                    }
                }
                .fullScreenCover(isPresented: $viewModel.showPermissionPrompt) {
                    BouncePathConsentView(viewModel: viewModel)
                }
                .onAppear {
                    Task { @MainActor in viewModel.setup(size: geo.size) }
                    setupStreams()
                    setupNetworkMonitoring()
                    viewModel.boot()
                }
                .onDisappear { viewModel.stop() }
                .fullScreenCover(isPresented: $viewModel.showOfflineView) {
                    OfflineView()
                }
            }
        }
    }
    
    private func setupNetworkMonitoring() {
        networkMonitor.pathUpdateHandler = { path in
            Task { @MainActor in
                viewModel.networkConnectivityChanged(path.status == .satisfied)
            }
        }
        networkMonitor.start(queue: .global(qos: .background))
    }
}

struct PhysicsCanvas: View {
    @ObservedObject var vm: BouncePathViewModel

    var body: some View {
        Canvas { ctx, _ in
            drawPins(ctx: ctx)
            drawRipples(ctx: ctx)
            drawBalls(ctx: ctx)
        }
    }

    private func drawPins(ctx: GraphicsContext) {
        for pin in vm.pins {
            let r = pin.radius + pin.pulse * 5.5

            // Soft outer glow
            let glowR = r + 12
            let glowRect = CGRect(x: pin.x - glowR, y: pin.y - glowR, width: glowR*2, height: glowR*2)
            ctx.fill(Path(ellipseIn: glowRect),
                     with: .color(Color.accentSoft.opacity(Double(0.12 + pin.pulse * 0.45))))

            // Pin body
            let pinRect = CGRect(x: pin.x - r, y: pin.y - r, width: r*2, height: r*2)
            let isActive = pin.pulse > 0.08
            ctx.fill(Path(ellipseIn: pinRect),
                     with: .color(isActive ? Color(hex: "C084FC") : Color(hex: "7B3AED")))

            // Specular dot
            let hiR = r * 0.38
            let hiRect = CGRect(x: pin.x - r*0.28 - hiR, y: pin.y - r*0.35 - hiR, width: hiR*2, height: hiR*2)
            ctx.fill(Path(ellipseIn: hiRect), with: .color(Color.white.opacity(0.50)))
        }
    }

    private func drawRipples(ctx: GraphicsContext) {
        for ripple in vm.ripples {
            // Outer ring
            let outer = CGRect(x: ripple.x - ripple.radius, y: ripple.y - ripple.radius,
                               width: ripple.radius*2, height: ripple.radius*2)
            var outerCtx = ctx
            outerCtx.stroke(Path(ellipseIn: outer),
                            with: .color(ripple.color.opacity(ripple.alpha)),
                            lineWidth: 2)

            // Inner ring
            let ir = ripple.radius * 0.52
            let inner = CGRect(x: ripple.x - ir, y: ripple.y - ir, width: ir*2, height: ir*2)
            outerCtx.stroke(Path(ellipseIn: inner),
                            with: .color(ripple.color.opacity(ripple.alpha * 0.42)),
                            lineWidth: 1)
        }
    }

    private func drawBalls(ctx: GraphicsContext) {
        for ball in vm.balls {
            let alpha = ball.alpha
            guard alpha > 0 else { continue }

            // Trail — gradient fade from rear to front
            for (ti, pt) in ball.trail.enumerated() {
                let t = CGFloat(ti) / CGFloat(ball.trail.count)
                let a = t * t * 0.60 * alpha
                let r = max(9 * t * 1.4, 0.8)
                let rect = CGRect(x: pt.x - r, y: pt.y - r, width: r*2, height: r*2)
                ctx.fill(Path(ellipseIn: rect), with: .color(ball.trailColor.opacity(Double(a))))
            }

            // Wide outer glow
            let glowR = 9 + 18 + ball.glowExtra
            let glowRect = CGRect(x: ball.x - glowR, y: ball.y - glowR, width: glowR*2, height: glowR*2)
            ctx.fill(Path(ellipseIn: glowRect), with: .color(ball.color.opacity(0.18 * alpha)))

            // Mid glow
            let midR = 9 + 8 + ball.glowExtra * 0.5
            let midRect = CGRect(x: ball.x - midR, y: ball.y - midR, width: midR*2, height: midR*2)
            ctx.fill(Path(ellipseIn: midRect), with: .color(ball.color.opacity(0.35 * alpha)))

            // Core ball
            let ballRect = CGRect(x: ball.x - 9, y: ball.y - 9, width: 18, height: 18)
            ctx.fill(Path(ellipseIn: ballRect), with: .color(ball.color.opacity(alpha)))

            // Specular highlight
            let specRect = CGRect(x: ball.x - 4, y: ball.y - 5.5, width: 7, height: 5)
            ctx.fill(Path(ellipseIn: specRect), with: .color(Color.white.opacity(0.78 * alpha)))
        }
    }
}

// MARK: - Pulsing dots

struct PulsingDots: View {
    @State private var animating = false

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .fill(Color.accentLight)
                    .frame(width: 7, height: 7)
                    .scaleEffect(animating ? 1.45 : 0.75)
                    .opacity(animating ? 1.0 : 0.35)
                    .animation(
                        .easeInOut(duration: 0.75)
                        .repeatForever(autoreverses: true)
                        .delay(Double(i) * 0.22),
                        value: animating
                    )
            }
        }
        .onAppear { animating = true }
    }
}

#Preview {
    SplashView()
}
