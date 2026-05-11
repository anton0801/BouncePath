import SwiftUI
import Combine

class AuthViewModel: ObservableObject {
    @Published var isAuthenticated = false
    @Published var currentUser: BPUser? = nil
    @Published var isLoading = false
    @Published var errorMessage: String? = nil

    @AppStorage("savedUserData") private var savedUserData: Data = Data()
    
    init() {
        if !isAuthenticated {
            isAuthenticated = true
            currentUser = BPUser(
                name: "User",
                email: "user@bouncepath.app",
                avatarColorHex: "7C3AED",
                totalSimulations: 12,
                totalProjects: 3
            )
        }
    }

    func loginDemo() {
        isLoading = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            let demoUser = BPUser(
                name: "Demo User",
                email: "demo@bouncepath.app",
                avatarColorHex: "7C3AED",
                totalSimulations: 12,
                totalProjects: 3
            )
            self.currentUser = demoUser
            self.isAuthenticated = true
            self.isLoading = false
        }
    }

    func login(email: String, password: String) {
        guard !email.isEmpty, !password.isEmpty else {
            errorMessage = "Please fill in all fields"
            return
        }
        guard email.contains("@") else {
            errorMessage = "Invalid email address"
            return
        }
        isLoading = true
        errorMessage = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            if email == "demo@bouncepath.app" && password == "demo123" {
                let user = BPUser(name: "Demo User", email: email, avatarColorHex: "7C3AED", totalSimulations: 12, totalProjects: 3)
                self.currentUser = user
                self.isAuthenticated = true
            } else {
                self.errorMessage = "Invalid credentials. Use demo@bouncepath.app / demo123"
            }
            self.isLoading = false
        }
    }

    func register(name: String, email: String, password: String) {
        guard !name.isEmpty, !email.isEmpty, !password.isEmpty else {
            errorMessage = "Please fill in all fields"
            return
        }
        guard password.count >= 6 else {
            errorMessage = "Password must be at least 6 characters"
            return
        }
        isLoading = true
        errorMessage = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            let user = BPUser(name: name, email: email, avatarColorHex: "7C3AED")
            self.currentUser = user
            self.isAuthenticated = true
            self.isLoading = false
        }
    }

    func logout() {
        withAnimation {
            isAuthenticated = false
            currentUser = nil
        }
    }

    func deleteAccount() {
        isLoading = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.isAuthenticated = false
            self.currentUser = nil
            self.isLoading = false
        }
    }

    func updateName(_ name: String) {
        currentUser?.name = name
    }
}
