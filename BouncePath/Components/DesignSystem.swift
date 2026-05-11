import SwiftUI

// MARK: - Color Palette
extension Color {
    // Backgrounds
    static let bgDeep       = Color(hex: "0B061A")
    static let bgDark       = Color(hex: "140A2E")
    static let bgMain       = Color(hex: "1E0F3F")
    static let bgLight      = Color(hex: "2A0F4F")
    // Cards
    static let cardDark     = Color(hex: "1A1233")
    static let cardMid      = Color(hex: "22164A")
    // Dividers
    static let divider      = Color(hex: "3A2A6A")
    // Accent Violet
    static let accentMain   = Color(hex: "7C3AED")
    static let accentSoft   = Color(hex: "8B5CF6")
    static let accentLight  = Color(hex: "A78BFA")
    static let accentGlow   = Color(hex: "C4B5FD")
    // Ball Colors
    static let ballViolet   = Color(hex: "8B5CF6")
    static let ballBlue     = Color(hex: "22D3EE")
    static let ballTeal     = Color(hex: "2DD4BF")
    static let ballYellow   = Color(hex: "FACC15")
    static let ballPink     = Color(hex: "F472B6")
    static let ballRed      = Color(hex: "FB7185")
    // Pin Colors
    static let pinNormal    = Color(hex: "6D28D9")
    static let pinActive    = Color(hex: "C084FC")
    static let pinGlow      = Color(hex: "E9D5FF")
    // Status
    static let success      = Color(hex: "22C55E")
    static let warning      = Color(hex: "FACC15")
    static let danger       = Color(hex: "EF4444")
    static let info         = Color(hex: "38BDF8")
    // Text
    static let textPrimary  = Color(hex: "F8FAFC")
    static let textSecond   = Color(hex: "CBD5F5")
    static let textMuted    = Color(hex: "64748B")

    static let allBallColors: [Color] = [.ballViolet, .ballBlue, .ballTeal, .ballYellow, .ballPink, .ballRed]
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: (a,r,g,b) = (255,(int>>8)*17,(int>>4&0xF)*17,(int&0xF)*17)
        case 6: (a,r,g,b) = (255,int>>16,int>>8&0xFF,int&0xFF)
        case 8: (a,r,g,b) = (int>>24,int>>16&0xFF,int>>8&0xFF,int&0xFF)
        default:(a,r,g,b) = (1,1,1,0)
        }
        self.init(.sRGB, red: Double(r)/255, green: Double(g)/255, blue: Double(b)/255, opacity: Double(a)/255)
    }
}

// MARK: - Gradients
extension LinearGradient {
    static let bgGradient = LinearGradient(
        colors: [.bgDeep, .bgLight],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
    static let accentGradient = LinearGradient(
        colors: [.accentMain, .accentLight],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
    static let cardGradient = LinearGradient(
        colors: [.cardDark, .cardMid],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
}

// MARK: - Typography
struct BPFont {
    static func display(_ size: CGFloat) -> Font { .system(size: size, weight: .bold, design: .rounded) }
    static func heading(_ size: CGFloat) -> Font { .system(size: size, weight: .semibold, design: .rounded) }
    static func body(_ size: CGFloat) -> Font { .system(size: size, weight: .regular, design: .rounded) }
    static func mono(_ size: CGFloat) -> Font { .system(size: size, weight: .medium, design: .monospaced) }
    static func caption(_ size: CGFloat) -> Font { .system(size: size, weight: .medium, design: .rounded) }
}

// MARK: - Reusable Components
struct BPCard<Content: View>: View {
    let content: Content
    var padding: CGFloat = 16

    init(padding: CGFloat = 16, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(LinearGradient.cardGradient)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.divider, lineWidth: 1)
                    )
            )
    }
}

struct BPButton: View {
    let title: String
    var icon: String? = nil
    var style: BPButtonStyle = .primary
    var isLoading: Bool = false
    let action: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { isPressed = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { isPressed = false }
            }
            action()
        }) {
            HStack(spacing: 8) {
                if isLoading {
                    ProgressView().tint(.white).scaleEffect(0.8)
                } else {
                    if let icon = icon {
                        Image(systemName: icon)
                    }
                    Text(title).font(BPFont.heading(16))
                }
            }
            .foregroundColor(style == .primary ? .white : .textSecond)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(
                Group {
                    if style == .primary {
                        RoundedRectangle(cornerRadius: 14).fill(LinearGradient.accentGradient)
                    } else {
                        RoundedRectangle(cornerRadius: 14).fill(Color.cardDark)
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.divider, lineWidth: 1))
                    }
                }
            )
            .scaleEffect(isPressed ? 0.96 : 1.0)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

enum BPButtonStyle { case primary, secondary }

struct GlowCircle: View {
    var color: Color = .accentSoft
    var size: CGFloat = 200
    var opacity: Double = 0.3

    var body: some View {
        Circle()
            .fill(color.opacity(opacity))
            .frame(width: size, height: size)
            .blur(radius: size * 0.4)
    }
}

struct BPTextField: View {
    let placeholder: String
    @Binding var text: String
    var icon: String? = nil

    var body: some View {
        HStack(spacing: 10) {
            if let icon = icon {
                Image(systemName: icon).foregroundColor(.accentLight).frame(width: 20)
            }
            TextField("", text: $text)
                .placeholder(when: text.isEmpty) {
                    Text(placeholder).foregroundColor(.textMuted)
                }
                .foregroundColor(.textPrimary)
                .font(BPFont.body(15))
        }
        .padding(.horizontal, 14)
        .frame(height: 50)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.cardDark)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.divider, lineWidth: 1))
        )
    }
}

extension View {
    func placeholder<Content: View>(when shouldShow: Bool, @ViewBuilder placeholder: () -> Content) -> some View {
        ZStack(alignment: .leading) {
            if shouldShow { placeholder() }
            self
        }
    }
}

struct BPBadge: View {
    let text: String
    var color: Color = .accentSoft

    var body: some View {
        Text(text)
            .font(BPFont.caption(11))
            .foregroundColor(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(RoundedRectangle(cornerRadius: 6).fill(color.opacity(0.3)))
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(color.opacity(0.5), lineWidth: 1))
    }
}

struct SectionHeader: View {
    let title: String
    var action: String? = nil
    var onAction: (() -> Void)? = nil

    var body: some View {
        HStack {
            Text(title).font(BPFont.heading(17)).foregroundColor(.textPrimary)
            Spacer()
            if let action = action {
                Button(action: { onAction?() }) {
                    Text(action).font(BPFont.caption(13)).foregroundColor(.accentLight)
                }
            }
        }
    }
}
