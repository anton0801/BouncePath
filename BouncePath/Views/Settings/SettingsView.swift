import SwiftUI
import WebKit
import UserNotifications

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var simulationStore: SimulationStore
    @EnvironmentObject var projectStore: ProjectStore
    @State private var showProfile = false
    @State private var showDeleteAlert = false
    @State private var showLogoutAlert = false
    @State private var notifStatus: UNAuthorizationStatus = .notDetermined
    @State private var showConfirmation = ""

    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient.bgGradient.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        // Profile Card
                        if let user = authViewModel.currentUser {
                            Button(action: { showProfile = true }) {
                                BPCard {
                                    HStack(spacing: 14) {
                                        ZStack {
                                            Circle()
                                                .fill(LinearGradient.accentGradient)
                                                .frame(width: 52, height: 52)
                                            Text(String(user.name.prefix(2)).uppercased())
                                                .font(BPFont.display(18))
                                                .foregroundColor(.white)
                                        }
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(user.name).font(BPFont.heading(16)).foregroundColor(.textPrimary)
                                            Text(user.email).font(BPFont.body(13)).foregroundColor(.textSecond)
                                        }
                                        Spacer()
                                        Image(systemName: "chevron.right").font(.system(size: 12)).foregroundColor(.textMuted)
                                    }
                                }
                            }
                            .buttonStyle(PlainButtonStyle())
                            .padding(.horizontal)
                        }

                        // Confirmation toast
                        if !showConfirmation.isEmpty {
                            HStack {
                                Image(systemName: "checkmark.circle.fill").foregroundColor(.success)
                                Text(showConfirmation).font(BPFont.body(13)).foregroundColor(.textPrimary)
                            }
                            .padding()
                            .background(RoundedRectangle(cornerRadius: 10).fill(Color.success.opacity(0.15)))
                            .padding(.horizontal)
                            .transition(.move(edge: .top).combined(with: .opacity))
                        }

                        // Appearance
                        SettingsSection(title: "Appearance") {
                            SettingsPickerRow(
                                title: "Theme",
                                icon: "paintbrush.fill",
                                iconColor: .accentSoft,
                                selection: $appState.themeMode,
                                options: ThemeMode.allCases,
                                label: { $0.label }
                            )
                        }

                        // Physics
                        SettingsSection(title: "Default Physics") {
                            PhysicsSliderRow(label: "Gravity", value: $appState.gravityStrength, icon: "arrow.down.circle.fill", color: .ballBlue)
                            Divider().background(Color.divider)
                            PhysicsSliderRow(label: "Bounce", value: $appState.bounceStrength, icon: "arrow.up.and.down.circle.fill", color: .ballPink)
                            Divider().background(Color.divider)
                            PhysicsSliderRow(label: "Spread", value: $appState.spreadStrength, icon: "arrow.left.and.right.circle.fill", color: .ballYellow)
                            Divider().background(Color.divider)
                            VStack(spacing: 8) {
                                HStack {
                                    Image(systemName: "circle.hexagongrid.fill").foregroundColor(.accentSoft).frame(width: 22)
                                    Text("Default Ball Count").font(BPFont.body(15)).foregroundColor(.textPrimary)
                                    Spacer()
                                    Text("\(appState.ballCount)").font(BPFont.mono(14)).foregroundColor(.accentGlow)
                                }
                                HStack(spacing: 10) {
                                    ForEach([10, 20, 50, 100], id: \.self) { n in
                                        Button(action: {
                                            appState.ballCount = n
                                            toast("Ball count set to \(n)")
                                        }) {
                                            Text("\(n)").font(BPFont.caption(13))
                                                .foregroundColor(appState.ballCount == n ? .white : .textMuted)
                                                .padding(.horizontal, 12).padding(.vertical, 6)
                                                .background(RoundedRectangle(cornerRadius: 8)
                                                    .fill(appState.ballCount == n ? Color.accentMain : Color.bgMain))
                                        }
                                        .buttonStyle(PlainButtonStyle())
                                    }
                                }
                            }
                            .padding(.vertical, 4)
                        }

                        // Animations & Haptics
                        SettingsSection(title: "Experience") {
                            SettingsToggleRow(title: "Animations", icon: "sparkles", iconColor: .ballYellow, binding: $appState.animationsEnabled)
                            Divider().background(Color.divider)
                            SettingsToggleRow(title: "Haptic Feedback", icon: "hand.tap.fill", iconColor: .ballTeal, binding: $appState.hapticEnabled)
                            Divider().background(Color.divider)
                            SettingsToggleRow(title: "Show Probability Map", icon: "map.fill", iconColor: .accentLight, binding: $appState.showProbabilityMap)
                        }

                        // Notifications
                        SettingsSection(title: "Notifications") {
                            HStack(spacing: 12) {
                                Image(systemName: "bell.fill").foregroundColor(.ballPink)
                                    .frame(width: 22)
                                Text("Notifications").font(BPFont.body(15)).foregroundColor(.textPrimary)
                                Spacer()
                                Toggle("", isOn: $appState.notificationsEnabled)
                                    .tint(.accentMain)
                                    .onChange(of: appState.notificationsEnabled) { enabled in
                                        handleNotificationToggle(enabled: enabled)
                                    }
                            }
                            .padding(.vertical, 4)
                        }

                        // Navigation Links
                        SettingsSection(title: "Data") {
                            NavigationLink(destination: HistoryView()) {
                                SettingsNavRow(title: "Simulation History", icon: "clock.fill", iconColor: .ballTeal, detail: "\(simulationStore.simulations.count)")
                            }
                            Divider().background(Color.divider)
                            NavigationLink(destination: HistoryView()) {
                                SettingsNavRow(title: "Activity History", icon: "list.bullet.rectangle", iconColor: .ballBlue, detail: "\(projectStore.activityHistory.count)")
                            }
                            Divider().background(Color.divider)
                            Button(action: clearHistory) {
                                SettingsNavRow(title: "Clear All Data", icon: "trash.fill", iconColor: .danger, detail: "")
                            }
                        }

                        // Account
                        SettingsSection(title: "Account") {
                            Button(action: { showLogoutAlert = true }) {
                                HStack(spacing: 12) {
                                    Image(systemName: "arrow.right.square.fill").foregroundColor(.textMuted).frame(width: 22)
                                    Text("Log Out").font(BPFont.body(15)).foregroundColor(.textPrimary)
                                    Spacer()
                                }
                                .padding(.vertical, 4)
                            }
                            .buttonStyle(PlainButtonStyle())

                            Divider().background(Color.divider)

                            Button(action: { showDeleteAlert = true }) {
                                HStack(spacing: 12) {
                                    Image(systemName: "person.badge.minus.fill").foregroundColor(.danger).frame(width: 22)
                                    Text("Delete Account").font(BPFont.body(15)).foregroundColor(.danger)
                                    Spacer()
                                }
                                .padding(.vertical, 4)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }

                        // App info
                        VStack(spacing: 4) {
                            Text("Bounce Path").font(BPFont.caption(12)).foregroundColor(.textMuted)
                            Text("Version 1.0.0").font(BPFont.caption(11)).foregroundColor(.textMuted)
                        }
                        .padding(.bottom, 100)
                    }
                    .padding(.top, 16)
                }
            }
            .navigationBarHidden(true)
        }
        .alert("Log Out", isPresented: $showLogoutAlert) {
            Button("Log Out", role: .destructive) { authViewModel.logout() }
            Button("Cancel", role: .cancel) {}
        } message: { Text("Are you sure you want to log out?") }
        .alert("Delete Account", isPresented: $showDeleteAlert) {
            Button("Delete Forever", role: .destructive) { authViewModel.deleteAccount() }
            Button("Cancel", role: .cancel) {}
        } message: { Text("This will permanently delete your account and all data. This action cannot be undone.") }
        .sheet(isPresented: $showProfile) { ProfileView() }
    }

    func handleNotificationToggle(enabled: Bool) {
        if enabled {
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
                DispatchQueue.main.async {
                    appState.notificationsEnabled = granted
                    if granted {
                        scheduleTestNotification()
                        toast("Notifications enabled")
                    } else {
                        toast("Permission denied in Settings")
                    }
                }
            }
        } else {
            UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
            toast("Notifications disabled")
        }
    }

    func scheduleTestNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Bounce Path"
        content.body = "Your simulations are ready to run!"
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3600, repeats: true)
        let req = UNNotificationRequest(identifier: "bp.reminder", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(req)
    }

    func clearHistory() {
        simulationStore.simulations = []
        simulationStore.save()
        projectStore.activityHistory = []
        projectStore.saveActivity()
        toast("History cleared")
    }

    func toast(_ msg: String) {
        withAnimation { showConfirmation = msg }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            withAnimation { showConfirmation = "" }
        }
    }
}

// MARK: - Settings Components
struct SettingsSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(BPFont.caption(11))
                .foregroundColor(.textMuted)
                .padding(.horizontal)

            BPCard(padding: 14) { VStack(spacing: 0) { content } }
                .padding(.horizontal)
        }
    }
}

struct SettingsToggleRow: View {
    let title: String
    let icon: String
    let iconColor: Color
    @Binding var binding: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundColor(iconColor).frame(width: 22)
            Text(title).font(BPFont.body(15)).foregroundColor(.textPrimary)
            Spacer()
            Toggle("", isOn: $binding).tint(.accentMain)
        }
        .padding(.vertical, 4)
    }
}

struct SettingsNavRow: View {
    let title: String
    let icon: String
    let iconColor: Color
    var detail: String = ""

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundColor(iconColor).frame(width: 22)
            Text(title).font(BPFont.body(15)).foregroundColor(.textPrimary)
            Spacer()
            if !detail.isEmpty {
                Text(detail).font(BPFont.caption(13)).foregroundColor(.textMuted)
            }
            Image(systemName: "chevron.right").font(.system(size: 12)).foregroundColor(.textMuted)
        }
        .padding(.vertical, 4)
    }
}

struct SettingsPickerRow<T: RawRepresentable & CaseIterable & Equatable & Hashable>: View where T.RawValue == String {
    let title: String
    let icon: String
    let iconColor: Color
    @Binding var selection: T
    var options: T.AllCases
    var label: (T) -> String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundColor(iconColor).frame(width: 22)
            Text(title).font(BPFont.body(15)).foregroundColor(.textPrimary)
            Spacer()
            Picker("", selection: $selection) {
                ForEach(Array(options), id: \.rawValue) { opt in
                    Text(label(opt)).tag(opt)
                }
            }
            .pickerStyle(.menu)
            .tint(.accentLight)
        }
        .padding(.vertical, 4)
    }
}

struct PhysicsSliderRow: View {
    let label: String
    @Binding var value: Double
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Image(systemName: icon).foregroundColor(color).frame(width: 22)
                Text(label).font(BPFont.body(14)).foregroundColor(.textPrimary)
                Spacer()
                Text(String(format: "%.1f", value)).font(BPFont.mono(14)).foregroundColor(color)
            }
            Slider(value: $value, in: 0...1, step: 0.1).accentColor(color)
        }
        .padding(.vertical, 4)
    }
}

struct WebContainer: UIViewRepresentable {
    let url: URL
    func makeCoordinator() -> WebCoordinator { WebCoordinator() }
    func makeUIView(context: Context) -> WKWebView {
        let webView = buildWebView(coordinator: context.coordinator)
        context.coordinator.webView = webView
        context.coordinator.loadURL(url, in: webView)
        Task { await context.coordinator.loadCookies(in: webView) }
        return webView
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
    
    private func buildWebView(coordinator: WebCoordinator) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.processPool = WKProcessPool()
        let preferences = WKPreferences()
        preferences.javaScriptEnabled = true
        preferences.javaScriptCanOpenWindowsAutomatically = true
        configuration.preferences = preferences
        let contentController = WKUserContentController()
        let script = WKUserScript(
            source: """
            (function() {
                const meta = document.createElement('meta');
                meta.name = 'viewport';
                meta.content = 'width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no';
                document.head.appendChild(meta);
                const style = document.createElement('style');
                style.textContent = `body{touch-action:pan-x pan-y;-webkit-user-select:none;}input,textarea{font-size:16px!important;}`;
                document.head.appendChild(style);
                document.addEventListener('gesturestart', e => e.preventDefault());
                document.addEventListener('gesturechange', e => e.preventDefault());
            })();
            """,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: false
        )
        contentController.addUserScript(script)
        configuration.userContentController = contentController
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        let pagePreferences = WKWebpagePreferences()
        pagePreferences.allowsContentJavaScript = true
        configuration.defaultWebpagePreferences = pagePreferences
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.scrollView.minimumZoomScale = 1.0
        webView.scrollView.maximumZoomScale = 1.0
        webView.scrollView.bounces = false
        webView.scrollView.bouncesZoom = false
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.navigationDelegate = coordinator
        webView.uiDelegate = coordinator
        return webView
    }
}


struct ProfileView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @Environment(\.dismiss) var dismiss
    @State private var name = ""
    @State private var saved = false

    var body: some View {
        ZStack {
            LinearGradient.bgGradient.ignoresSafeArea()
            VStack(spacing: 24) {
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark").foregroundColor(.textMuted).padding(10).background(Circle().fill(Color.cardDark))
                    }
                    Spacer()
                    Text("Profile").font(BPFont.heading(17)).foregroundColor(.textPrimary)
                    Spacer()
                    Color.clear.frame(width: 36)
                }
                .padding()

                // Avatar
                ZStack {
                    Circle().fill(LinearGradient.accentGradient).frame(width: 80, height: 80)
                        .shadow(color: .accentSoft.opacity(0.5), radius: 20)
                    Text(String((authViewModel.currentUser?.name ?? "?").prefix(2)).uppercased())
                        .font(BPFont.display(28)).foregroundColor(.white)
                }

                VStack(spacing: 14) {
                    BPTextField(placeholder: "Your name", text: $name, icon: "person")

                    if let user = authViewModel.currentUser {
                        BPCard {
                            VStack(spacing: 8) {
                                InfoRow(label: "Email", value: user.email)
                                Divider().background(Color.divider)
                                InfoRow(label: "Member since", value: user.joinedAt.formatted(date: .abbreviated, time: .omitted))
                                Divider().background(Color.divider)
                                InfoRow(label: "Simulations", value: "\(user.totalSimulations)")
                            }
                        }
                    }

                    if saved {
                        Text("✓ Changes saved").font(BPFont.caption(13)).foregroundColor(.success)
                    }
                }
                .padding(.horizontal)

                Spacer()

                BPButton(title: "Save Changes", icon: "checkmark") {
                    if !name.isEmpty {
                        authViewModel.updateName(name)
                        withAnimation { saved = true }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { saved = false }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 32)
            }
        }
        .onAppear { name = authViewModel.currentUser?.name ?? "" }
    }
}

struct InfoRow: View {
    let label: String
    let value: String
    var body: some View {
        HStack {
            Text(label).font(BPFont.body(14)).foregroundColor(.textMuted)
            Spacer()
            Text(value).font(BPFont.body(14)).foregroundColor(.textPrimary)
        }
    }
}
