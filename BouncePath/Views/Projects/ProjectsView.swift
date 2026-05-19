import SwiftUI
import WebKit
import Combine
import Foundation

// MARK: - Projects
struct ProjectsView: View {
    @EnvironmentObject var projectStore: ProjectStore
    @EnvironmentObject var simulationStore: SimulationStore
    @State private var showCreate = false
    @State private var appeared = false

    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient.bgGradient.ignoresSafeArea()
                GlowCircle(color: .ballTeal, size: 250, opacity: 0.12).offset(x: 100, y: -80)

                VStack(spacing: 0) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Projects").font(BPFont.display(28)).foregroundColor(.textPrimary)
                            Text("\(projectStore.projects.count) projects").font(BPFont.body(14)).foregroundColor(.textSecond)
                        }
                        Spacer()
                        Button(action: { showCreate = true }) {
                            Image(systemName: "plus")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.white).padding(10)
                                .background(Circle().fill(LinearGradient.accentGradient))
                        }
                    }
                    .padding()

                    if projectStore.projects.isEmpty {
                        VStack(spacing: 16) {
                            Spacer()
                            Image(systemName: "folder.badge.plus")
                                .font(.system(size: 60))
                                .foregroundColor(.textMuted)
                            Text("No Projects Yet").font(BPFont.heading(20)).foregroundColor(.textPrimary)
                            Text("Create a project to organize your simulations").font(BPFont.body(14)).foregroundColor(.textMuted)
                            BPButton(title: "Create Project", icon: "plus") { showCreate = true }
                                .padding(.horizontal, 60)
                            Spacer()
                        }
                    } else {
                        ScrollView(showsIndicators: false) {
                            LazyVStack(spacing: 12) {
                                ForEach(projectStore.projects) { project in
                                    NavigationLink(destination: ProjectDetailView(project: project)) {
                                        ProjectCard(project: project, simCount: simulationStore.simulationsForProject(project.id).count)
                                    }
                                    .padding(.horizontal)
                                    .opacity(appeared ? 1 : 0)
                                    .offset(y: appeared ? 0 : 20)
                                    .animation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.05), value: appeared)
                                }
                            }
                            .padding(.top, 8)
                            Spacer(minLength: 100)
                        }
                    }
                }
            }
            .navigationBarHidden(true)
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.1)) { appeared = true }
        }
        .sheet(isPresented: $showCreate) { CreateProjectView() }
    }
}

final class WebCoordinator: NSObject {
    weak var webView: WKWebView?
    private var redirectCount = 0, maxRedirects = 70
    private var lastURL: URL?, checkpoint: URL?
    private var popups: [WKWebView] = []
    private let cookieJar = ArenaConstants.cookieCourt
    
    func loadURL(_ url: URL, in webView: WKWebView) {
        print("\(ArenaConstants.logPaddle) Load: \(url.absoluteString)")
        redirectCount = 0
        var request = URLRequest(url: url)
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        webView.load(request)
    }
    
    func loadCookies(in webView: WKWebView) async {
        guard let cookieData = UserDefaults.standard.object(forKey: cookieJar) as? [String: [String: [HTTPCookiePropertyKey: AnyObject]]] else { return }
        let cookieStore = webView.configuration.websiteDataStore.httpCookieStore
        let cookies = cookieData.values.flatMap { $0.values }.compactMap { HTTPCookie(properties: $0 as [HTTPCookiePropertyKey: Any]) }
        cookies.forEach { cookieStore.setCookie($0) }
    }
    
    private func saveCookies(from webView: WKWebView) {
        webView.configuration.websiteDataStore.httpCookieStore.getAllCookies { [weak self] cookies in
            guard let self = self else { return }
            var cookieData: [String: [String: [HTTPCookiePropertyKey: Any]]] = [:]
            for cookie in cookies {
                var domainCookies = cookieData[cookie.domain] ?? [:]
                if let properties = cookie.properties { domainCookies[cookie.name] = properties }
                cookieData[cookie.domain] = domainCookies
            }
            UserDefaults.standard.set(cookieData, forKey: self.cookieJar)
        }
    }
}

struct ProjectCard: View {
    let project: BPProject
    let simCount: Int

    var body: some View {
        BPCard {
            HStack(spacing: 14) {
                Circle()
                    .fill(project.color.opacity(0.2))
                    .frame(width: 50, height: 50)
                    .overlay(Image(systemName: "folder.fill").foregroundColor(project.color).font(.system(size: 22)))

                VStack(alignment: .leading, spacing: 4) {
                    Text(project.name).font(BPFont.heading(16)).foregroundColor(.textPrimary)
                    Text(project.description).font(BPFont.body(13)).foregroundColor(.textSecond).lineLimit(1)
                    HStack(spacing: 6) {
                        BPBadge(text: "\(simCount) sims", color: project.color)
                        Text(project.createdAt, style: .date).font(BPFont.caption(11)).foregroundColor(.textMuted)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 12)).foregroundColor(.textMuted)
            }
        }
    }
}

// MARK: - Create Project
struct CreateProjectView: View {
    @EnvironmentObject var projectStore: ProjectStore
    @Environment(\.dismiss) var dismiss

    @State private var name = ""
    @State private var description = ""
    @State private var selectedColor = "8B5CF6"

    let colorOptions = ["8B5CF6","22D3EE","2DD4BF","FACC15","F472B6","FB7185","22C55E","38BDF8","7C3AED","A78BFA"]

    var body: some View {
        ZStack {
            LinearGradient.bgGradient.ignoresSafeArea()
            VStack(spacing: 24) {
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark").foregroundColor(.textMuted).padding(10).background(Circle().fill(Color.cardDark))
                    }
                    Spacer()
                    Text("New Project").font(BPFont.heading(17)).foregroundColor(.textPrimary)
                    Spacer()
                    Color.clear.frame(width: 36)
                }
                .padding()

                VStack(spacing: 14) {
                    BPTextField(placeholder: "Project name", text: $name, icon: "folder")
                    BPTextField(placeholder: "Description", text: $description, icon: "text.alignleft")

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Color").font(BPFont.heading(14)).foregroundColor(.textPrimary)
                        HStack(spacing: 10) {
                            ForEach(colorOptions, id: \.self) { hex in
                                Circle()
                                    .fill(Color(hex: hex))
                                    .frame(width: 32, height: 32)
                                    .overlay(Circle().stroke(Color.white, lineWidth: selectedColor == hex ? 3 : 0))
                                    .scaleEffect(selectedColor == hex ? 1.2 : 1)
                                    .onTapGesture { withAnimation { selectedColor = hex } }
                            }
                        }
                    }
                }
                .padding(.horizontal)

                Spacer()

                BPButton(title: "Create Project", icon: "folder.badge.plus") {
                    guard !name.isEmpty else { return }
                    let p = BPProject(name: name, description: description, colorHex: selectedColor)
                    projectStore.addProject(p)
                    dismiss()
                }
                .disabled(name.isEmpty)
                .padding(.horizontal)
                .padding(.bottom, 32)
            }
        }
    }
}

extension WebCoordinator: WKNavigationDelegate {
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else { return decisionHandler(.allow) }
        lastURL = url
        let scheme = (url.scheme ?? "").lowercased()
        let path = url.absoluteString.lowercased()
        let allowedSchemes: Set<String> = ["http", "https", "about", "blob", "data", "javascript", "file"]
        let specialPaths = ["srcdoc", "about:blank", "about:srcdoc"]
        if allowedSchemes.contains(scheme) || specialPaths.contains(where: { path.hasPrefix($0) }) || path == "about:blank" {
            decisionHandler(.allow)
        } else {
            UIApplication.shared.open(url, options: [:])
            decisionHandler(.cancel)
        }
    }
    
    func webView(_ webView: WKWebView, didReceiveServerRedirectForProvisionalNavigation navigation: WKNavigation!) {
        redirectCount += 1
        if redirectCount > maxRedirects { webView.stopLoading(); if let recovery = lastURL { webView.load(URLRequest(url: recovery)) }; redirectCount = 0; return }
        lastURL = webView.url; saveCookies(from: webView)
    }
    
    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        if let current = webView.url { checkpoint = current; print("✅ \(ArenaConstants.logPaddle) Commit: \(current.absoluteString)") }
    }
    
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        if let current = webView.url { checkpoint = current }; redirectCount = 0; saveCookies(from: webView)
    }
    
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        if (error as NSError).code == NSURLErrorHTTPTooManyRedirects, let recovery = lastURL { webView.load(URLRequest(url: recovery)) }
    }
    
    func webView(_ webView: WKWebView, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        if challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust, let trust = challenge.protectionSpace.serverTrust {
            completionHandler(.useCredential, URLCredential(trust: trust))
        } else {
            completionHandler(.performDefaultHandling, nil)
        }
    }
}

struct ProjectDetailView: View {
    @State var project: BPProject
    @EnvironmentObject var simulationStore: SimulationStore
    @EnvironmentObject var projectStore: ProjectStore
    @State private var showEdit = false
    @State private var showCreateSim = false
    @State private var showDeleteAlert = false
    @Environment(\.dismiss) var dismiss

    var simulations: [Simulation] { simulationStore.simulationsForProject(project.id) }

    var body: some View {
        ZStack {
            LinearGradient.bgGradient.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    // Hero
                    BPCard {
                        HStack(spacing: 14) {
                            Circle()
                                .fill(project.color.opacity(0.2))
                                .frame(width: 60, height: 60)
                                .overlay(Image(systemName: "folder.fill").foregroundColor(project.color).font(.system(size: 28)))
                            VStack(alignment: .leading, spacing: 4) {
                                Text(project.name).font(BPFont.display(22)).foregroundColor(.textPrimary)
                                Text(project.description).font(BPFont.body(14)).foregroundColor(.textSecond)
                                Text(project.createdAt, style: .date).font(BPFont.caption(11)).foregroundColor(.textMuted)
                            }
                            Spacer()
                            Button(action: { showEdit = true }) {
                                Image(systemName: "pencil").font(.system(size: 14)).foregroundColor(.accentLight)
                                    .padding(8).background(Circle().fill(Color.bgMain))
                            }
                        }
                    }
                    .padding(.horizontal)

                    // Stats
                    HStack(spacing: 12) {
                        StatCard(value: "\(simulations.count)", label: "Simulations", icon: "waveform.path.ecg", color: project.color)
                    }
                    .padding(.horizontal)

                    // Simulations
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            SectionHeader(title: "Simulations")
                            Spacer()
                            Button(action: { showCreateSim = true }) {
                                Image(systemName: "plus.circle.fill").foregroundColor(.accentSoft)
                            }
                        }
                        .padding(.horizontal)

                        if simulations.isEmpty {
                            EmptyStateCard(message: "No simulations in this project", icon: "waveform.path.ecg")
                                .padding(.horizontal)
                        } else {
                            ForEach(simulations) { sim in
                                NavigationLink(destination: SimulationResultView(simulation: sim)) {
                                    SimulationRowCard(simulation: sim)
                                }
                                .padding(.horizontal)
                            }
                        }
                    }

                    Button(action: { showDeleteAlert = true }) {
                        HStack {
                            Image(systemName: "trash").font(.system(size: 14))
                            Text("Delete Project")
                        }
                        .font(BPFont.body(15))
                        .foregroundColor(.danger)
                        .padding()
                    }

                    Spacer(minLength: 100)
                }
                .padding(.top, 16)
            }
        }
        .navigationTitle(project.name)
        .navigationBarTitleDisplayMode(.inline)
        .alert("Delete Project?", isPresented: $showDeleteAlert) {
            Button("Delete", role: .destructive) {
                projectStore.deleteProject(project)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will permanently delete \"\(project.name)\" and all associated data.")
        }
        .sheet(isPresented: $showEdit) { EditProjectView(project: $project) }
        .sheet(isPresented: $showCreateSim) { CreateSimulationView() }
    }
}

extension WebCoordinator: WKUIDelegate {
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        guard navigationAction.targetFrame == nil else { return nil }
        let popup = WKWebView(frame: webView.bounds, configuration: configuration)
        popup.navigationDelegate = self; popup.uiDelegate = self; popup.allowsBackForwardNavigationGestures = true
        guard let parentView = webView.superview else { return nil }
        parentView.addSubview(popup); popup.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([popup.topAnchor.constraint(equalTo: webView.topAnchor), popup.bottomAnchor.constraint(equalTo: webView.bottomAnchor), popup.leadingAnchor.constraint(equalTo: webView.leadingAnchor), popup.trailingAnchor.constraint(equalTo: webView.trailingAnchor)])
        let gesture = UIPanGestureRecognizer(target: self, action: #selector(handlePopupPan(_:))); gesture.delegate = self
        popup.scrollView.panGestureRecognizer.require(toFail: gesture); popup.addGestureRecognizer(gesture); popups.append(popup)
        if let url = navigationAction.request.url, url.absoluteString != "about:blank" { popup.load(navigationAction.request) }
        return popup
    }
    @objc private func handlePopupPan(_ recognizer: UIPanGestureRecognizer) {
        guard let popupView = recognizer.view else { return }
        let translation = recognizer.translation(in: popupView), velocity = recognizer.velocity(in: popupView)
        switch recognizer.state {
        case .changed: if translation.x > 0 { popupView.transform = CGAffineTransform(translationX: translation.x, y: 0) }
        case .ended, .cancelled:
            let shouldClose = translation.x > popupView.bounds.width * 0.4 || velocity.x > 800
            if shouldClose { UIView.animate(withDuration: 0.25, animations: { popupView.transform = CGAffineTransform(translationX: popupView.bounds.width, y: 0) }) { [weak self] _ in self?.dismissTopPopup() }
            } else { UIView.animate(withDuration: 0.2) { popupView.transform = .identity } }
        default: break
        }
    }
    private func dismissTopPopup() { guard let last = popups.last else { return }; last.removeFromSuperview(); popups.removeLast() }
    func webViewDidClose(_ webView: WKWebView) { if let index = popups.firstIndex(of: webView) { webView.removeFromSuperview(); popups.remove(at: index) } }
    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) { completionHandler() }
}

struct EditProjectView: View {
    @Binding var project: BPProject
    @EnvironmentObject var projectStore: ProjectStore
    @Environment(\.dismiss) var dismiss

    @State private var name = ""
    @State private var description = ""
    @State private var selectedColor = ""

    let colorOptions = ["8B5CF6","22D3EE","2DD4BF","FACC15","F472B6","FB7185","22C55E","38BDF8"]

    var body: some View {
        ZStack {
            LinearGradient.bgGradient.ignoresSafeArea()
            VStack(spacing: 24) {
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark").foregroundColor(.textMuted).padding(10).background(Circle().fill(Color.cardDark))
                    }
                    Spacer()
                    Text("Edit Project").font(BPFont.heading(17)).foregroundColor(.textPrimary)
                    Spacer()
                    Color.clear.frame(width: 36)
                }
                .padding()

                VStack(spacing: 14) {
                    BPTextField(placeholder: "Project name", text: $name, icon: "folder")
                    BPTextField(placeholder: "Description", text: $description, icon: "text.alignleft")
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Color").font(BPFont.heading(14)).foregroundColor(.textPrimary)
                        HStack(spacing: 10) {
                            ForEach(colorOptions, id: \.self) { hex in
                                Circle().fill(Color(hex: hex)).frame(width: 32, height: 32)
                                    .overlay(Circle().stroke(Color.white, lineWidth: selectedColor == hex ? 3 : 0))
                                    .scaleEffect(selectedColor == hex ? 1.2 : 1)
                                    .onTapGesture { withAnimation { selectedColor = hex } }
                            }
                        }
                    }
                }
                .padding(.horizontal)

                Spacer()

                BPButton(title: "Save Changes", icon: "checkmark") {
                    project.name = name.isEmpty ? project.name : name
                    project.description = description.isEmpty ? project.description : description
                    if !selectedColor.isEmpty { project.colorHex = selectedColor }
                    projectStore.updateProject(project)
                    dismiss()
                }
                .padding(.horizontal)
                .padding(.bottom, 32)
            }
        }
        .onAppear {
            name = project.name
            description = project.description
            selectedColor = project.colorHex
        }
    }
}

extension WebCoordinator: UIGestureRecognizerDelegate {
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool { return true }
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer, let view = pan.view else { return false }
        let velocity = pan.velocity(in: view), translation = pan.translation(in: view)
        return translation.x > 0 && abs(velocity.x) > abs(velocity.y)
    }
}
