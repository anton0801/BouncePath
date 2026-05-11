import SwiftUI

// MARK: - Onboarding Flow
struct OnboardingFlowView: View {
    @EnvironmentObject var appState: AppState
    @State private var currentPage = 0

    let pages: [OnboardingPage] = [
        OnboardingPage(
            title: "Drop and Simulate",
            subtitle: "Watch physics-driven balls distribute your resources across categories in real time.",
            icon: "waveform.path.ecg",
            accentColor: Color(hex: "8B5CF6"),
            ballColor: Color(hex: "8B5CF6")
        ),
        OnboardingPage(
            title: "Distribute Resources Visually",
            subtitle: "Assign weights to tasks, budgets, or time blocks — then simulate hundreds of outcomes.",
            icon: "chart.pie.fill",
            accentColor: Color(hex: "22D3EE"),
            ballColor: Color(hex: "22D3EE")
        ),
        OnboardingPage(
            title: "See Multiple Outcomes",
            subtitle: "Run 10, 50, or 100 simulations at once and discover the probability of each scenario.",
            icon: "arrow.triangle.branch",
            accentColor: Color(hex: "F472B6"),
            ballColor: Color(hex: "F472B6")
        )
    ]

    var body: some View {
        ZStack {
            LinearGradient.bgGradient.ignoresSafeArea()

            VStack(spacing: 0) {
                // Skip button
                HStack {
                    Spacer()
                    Button("Skip") {
                        finishOnboarding()
                    }
                    .font(BPFont.body(15))
                    .foregroundColor(.textMuted)
                    .padding()
                }

                // Pages
                TabView(selection: $currentPage) {
                    ForEach(pages.indices, id: \.self) { idx in
                        OnboardingPageView(page: pages[idx])
                            .tag(idx)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.spring(response: 0.5, dampingFraction: 0.8), value: currentPage)

                // Dots + Next
                VStack(spacing: 24) {
                    HStack(spacing: 8) {
                        ForEach(pages.indices, id: \.self) { i in
                            Capsule()
                                .fill(i == currentPage ? Color.accentSoft : Color.divider)
                                .frame(width: i == currentPage ? 24 : 8, height: 8)
                                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: currentPage)
                        }
                    }

                    BPButton(
                        title: currentPage < pages.count - 1 ? "Next" : "Get Started",
                        icon: currentPage < pages.count - 1 ? "arrow.right" : "checkmark"
                    ) {
                        if currentPage < pages.count - 1 {
                            withAnimation { currentPage += 1 }
                        } else {
                            finishOnboarding()
                        }
                    }
                    .padding(.horizontal, 40)
                }
                .padding(.bottom, 48)
            }
        }
    }

    func finishOnboarding() {
        withAnimation { appState.hasCompletedOnboarding = true }
    }
}

struct OnboardingPage {
    let title: String
    let subtitle: String
    let icon: String
    let accentColor: Color
    let ballColor: Color
}

struct OnboardingPageView: View {
    let page: OnboardingPage
    @State private var ballOffset: CGFloat = -200
    @State private var appeared = false
    @State private var pinsAppeared = false

    let pins: [(CGFloat, CGFloat)] = [
        (-60, 20), (0, 20), (60, 20),
        (-90, 70), (-30, 70), (30, 70), (90, 70),
        (-60, 120), (0, 120), (60, 120)
    ]

    var body: some View {
        VStack(spacing: 32) {
            // Illustration area
            ZStack {
                // Glow bg
                Circle()
                    .fill(page.accentColor.opacity(0.15))
                    .frame(width: 280, height: 280)
                    .blur(radius: 40)

                // Pins
                ForEach(pins.indices, id: \.self) { i in
                    Circle()
                        .fill(Color.pinActive)
                        .frame(width: 10, height: 10)
                        .offset(x: pins[i].0, y: pins[i].1 + 30)
                        .shadow(color: Color.pinActive.opacity(0.9), radius: 4)
                        .opacity(pinsAppeared ? 1 : 0)
                        .scaleEffect(pinsAppeared ? 1 : 0.3)
                        .animation(.spring(response: 0.4, dampingFraction: 0.6).delay(Double(i) * 0.05), value: pinsAppeared)
                }

                // Animated ball
                Circle()
                    .fill(RadialGradient(
                        colors: [page.ballColor.opacity(0.9), page.ballColor, page.ballColor.opacity(0.5)],
                        center: .topLeading, startRadius: 2, endRadius: 20
                    ))
                    .frame(width: 36, height: 36)
                    .shadow(color: page.ballColor.opacity(0.8), radius: 16)
                    .offset(y: ballOffset)

                // Icon
                Image(systemName: page.icon)
                    .font(.system(size: 64, weight: .light))
                    .foregroundColor(page.accentColor.opacity(0.3))
                    .offset(y: 160)
            }
            .frame(height: 320)

            // Text
            VStack(spacing: 12) {
                Text(page.title)
                    .font(BPFont.display(30))
                    .foregroundColor(.textPrimary)
                    .multilineTextAlignment(.center)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 20)

                Text(page.subtitle)
                    .font(BPFont.body(16))
                    .foregroundColor(.textSecond)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 32)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 20)
            }
            .animation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.2), value: appeared)
        }
        .padding(.horizontal, 24)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { pinsAppeared = true }
            withAnimation(.easeIn(duration: 0.5).delay(0.2)) { ballOffset = 60 }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.5).delay(0.7)) { ballOffset = 20 }
            appeared = true
        }
        .onDisappear {
            ballOffset = -200
            appeared = false
            pinsAppeared = false
        }
    }
}

// MARK: - Welcome View
struct WelcomeView: View {
    @State private var showLogin = false
    @State private var showRegister = false
    @State private var animIn = false
    @EnvironmentObject var authViewModel: AuthViewModel

    var body: some View {
        ZStack {
            LinearGradient.bgGradient.ignoresSafeArea()

            GlowCircle(color: .accentSoft, size: 400, opacity: 0.2).offset(x: -100, y: -200)
            GlowCircle(color: .ballBlue, size: 300, opacity: 0.15).offset(x: 150, y: 200)

            VStack(spacing: 0) {
                Spacer()

                // Logo
                VStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(LinearGradient.accentGradient)
                            .frame(width: 80, height: 80)
                            .shadow(color: .accentSoft.opacity(0.6), radius: 20)
                        Image(systemName: "circle.hexagongrid.fill")
                            .font(.system(size: 36, weight: .bold))
                            .foregroundColor(.white)
                    }
                    .scaleEffect(animIn ? 1 : 0.5)
                    .opacity(animIn ? 1 : 0)

                    Text("Bounce Path")
                        .font(BPFont.display(36))
                        .foregroundColor(.textPrimary)
                        .opacity(animIn ? 1 : 0)
                        .offset(y: animIn ? 0 : 20)

                    Text("Simulate decisions, visualize outcomes")
                        .font(BPFont.body(16))
                        .foregroundColor(.textSecond)
                        .opacity(animIn ? 1 : 0)
                        .offset(y: animIn ? 0 : 20)
                }
                .animation(.spring(response: 0.6, dampingFraction: 0.8), value: animIn)

                Spacer()

                // Buttons
                VStack(spacing: 12) {
                    BPButton(title: "Get Started", icon: "arrow.right") {
                        showRegister = true
                    }

                    BPButton(title: "Log In", style: .secondary) {
                        showLogin = true
                    }

                    // Demo button - clearly visible
                    Button(action: { authViewModel.loginDemo() }) {
                        HStack(spacing: 8) {
                            Image(systemName: "play.circle.fill")
                            Text("Try Demo Account")
                        }
                        .font(BPFont.caption(14))
                        .foregroundColor(.accentLight)
                        .padding(.vertical, 10)
                    }
                    .disabled(authViewModel.isLoading)
                    .overlay {
                        if authViewModel.isLoading {
                            ProgressView().tint(.accentLight)
                        }
                    }
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 48)
                .opacity(animIn ? 1 : 0)
                .animation(.easeOut(duration: 0.5).delay(0.4), value: animIn)
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { animIn = true }
        }
        .sheet(isPresented: $showLogin) { LoginView() }
        .sheet(isPresented: $showRegister) { RegisterView() }
    }
}

// MARK: - Login View
struct LoginView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @Environment(\.dismiss) var dismiss
    @State private var email = ""
    @State private var password = ""

    var body: some View {
        ZStack {
            LinearGradient.bgGradient.ignoresSafeArea()
            VStack(spacing: 24) {
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.textMuted)
                            .padding(10)
                            .background(Circle().fill(Color.cardDark))
                    }
                    Spacer()
                }
                .padding(.horizontal)

                VStack(spacing: 8) {
                    Text("Welcome Back").font(BPFont.display(28)).foregroundColor(.textPrimary)
                    Text("Sign in to your account").font(BPFont.body(15)).foregroundColor(.textSecond)
                }

                VStack(spacing: 14) {
                    BPTextField(placeholder: "Email", text: $email, icon: "envelope")
                    SecureTextField(placeholder: "Password", text: $password)

                    if let error = authViewModel.errorMessage {
                        Text(error).font(BPFont.caption(13)).foregroundColor(.danger).multilineTextAlignment(.center)
                    }
                }
                .padding(.horizontal, 24)

                BPButton(title: "Sign In", isLoading: authViewModel.isLoading) {
                    authViewModel.login(email: email, password: password)
                }
                .padding(.horizontal, 24)

                // Demo hint
                BPCard {
                    VStack(spacing: 6) {
                        Text("Demo Credentials").font(BPFont.caption(12)).foregroundColor(.textMuted)
                        Text("demo@bouncepath.app").font(BPFont.mono(13)).foregroundColor(.accentLight)
                        Text("demo123").font(BPFont.mono(13)).foregroundColor(.accentLight)
                        Button("Use Demo Account") {
                            email = "demo@bouncepath.app"
                            password = "demo123"
                            authViewModel.login(email: email, password: password)
                        }
                        .font(BPFont.caption(13))
                        .foregroundColor(.ballTeal)
                        .padding(.top, 4)
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 24)

                Spacer()
            }
            .padding(.top, 16)
        }
        .onChange(of: authViewModel.isAuthenticated) { val in
            if val { dismiss() }
        }
    }
}

// MARK: - Register View
struct RegisterView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @Environment(\.dismiss) var dismiss
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""

    var body: some View {
        ZStack {
            LinearGradient.bgGradient.ignoresSafeArea()
            VStack(spacing: 24) {
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark").font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.textMuted).padding(10).background(Circle().fill(Color.cardDark))
                    }
                    Spacer()
                }
                .padding(.horizontal)

                VStack(spacing: 8) {
                    Text("Create Account").font(BPFont.display(28)).foregroundColor(.textPrimary)
                    Text("Start simulating decisions").font(BPFont.body(15)).foregroundColor(.textSecond)
                }

                VStack(spacing: 14) {
                    BPTextField(placeholder: "Your Name", text: $name, icon: "person")
                    BPTextField(placeholder: "Email", text: $email, icon: "envelope")
                    SecureTextField(placeholder: "Password (min 6 chars)", text: $password)

                    if let error = authViewModel.errorMessage {
                        Text(error).font(BPFont.caption(13)).foregroundColor(.danger).multilineTextAlignment(.center)
                    }
                }
                .padding(.horizontal, 24)

                BPButton(title: "Create Account", icon: "person.crop.circle.badge.plus", isLoading: authViewModel.isLoading) {
                    authViewModel.register(name: name, email: email, password: password)
                }
                .padding(.horizontal, 24)

                Button("Try Demo Account instead") {
                    authViewModel.loginDemo()
                }
                .font(BPFont.caption(14)).foregroundColor(.accentLight)

                Spacer()
            }
            .padding(.top, 16)
        }
        .onChange(of: authViewModel.isAuthenticated) { val in
            if val { dismiss() }
        }
    }
}

struct SecureTextField: View {
    let placeholder: String
    @Binding var text: String
    @State private var isVisible = false

    var body: some View {
        HStack {
            Image(systemName: "lock").foregroundColor(.accentLight).frame(width: 20)
            if isVisible {
                TextField("", text: $text)
                    .placeholder(when: text.isEmpty) { Text(placeholder).foregroundColor(.textMuted) }
                    .foregroundColor(.textPrimary)
            } else {
                SecureField("", text: $text)
                    .placeholder(when: text.isEmpty) { Text(placeholder).foregroundColor(.textMuted) }
                    .foregroundColor(.textPrimary)
            }
            Button(action: { isVisible.toggle() }) {
                Image(systemName: isVisible ? "eye.slash" : "eye").foregroundColor(.textMuted).font(.system(size: 14))
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 50)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.cardDark)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.divider, lineWidth: 1)))
    }
}
