import SwiftUI

// MARK: - Simulator Home
struct SimulatorHomeView: View {
    @State private var showCreate = false
    @EnvironmentObject var simulationStore: SimulationStore

    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient.bgGradient.ignoresSafeArea()
                GlowCircle(color: .accentSoft, size: 250, opacity: 0.15).offset(x: -80, y: -120)

                VStack(spacing: 0) {
                    // Header
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Simulator").font(BPFont.display(28)).foregroundColor(.textPrimary)
                            Text("Create and run simulations").font(BPFont.body(14)).foregroundColor(.textSecond)
                        }
                        Spacer()
                        Button(action: { showCreate = true }) {
                            Image(systemName: "plus")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(10)
                                .background(Circle().fill(LinearGradient.accentGradient))
                        }
                    }
                    .padding()

                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 16) {
                            // Feature cards
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                                SimModeCard(title: "Tasks", icon: "checkmark.circle.fill", color: .ballTeal, desc: "Distribute workload")
                                SimModeCard(title: "Budget", icon: "dollarsign.circle.fill", color: .ballYellow, desc: "Allocate resources")
                                SimModeCard(title: "Time", icon: "clock.fill", color: .ballBlue, desc: "Schedule blocks")
                                SimModeCard(title: "Custom", icon: "slider.horizontal.3", color: .accentSoft, desc: "Your own metrics")
                            }
                            .padding(.horizontal)

                            if !simulationStore.simulations.isEmpty {
                                VStack(alignment: .leading, spacing: 12) {
                                    SectionHeader(title: "All Simulations")
                                        .padding(.horizontal)
                                    ForEach(simulationStore.simulations) { sim in
                                        NavigationLink(destination: SimulationResultView(simulation: sim)) {
                                            SimulationRowCard(simulation: sim)
                                        }
                                        .padding(.horizontal)
                                    }
                                }
                            }
                            Spacer(minLength: 100)
                        }
                        .padding(.top, 8)
                    }
                }
            }
            .navigationBarHidden(true)
        }
        .sheet(isPresented: $showCreate) { CreateSimulationView() }
    }
}

struct SimModeCard: View {
    let title: String
    let icon: String
    let color: Color
    let desc: String
    @State private var pressed = false

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 30))
                .foregroundColor(color)
                .padding(14)
                .background(Circle().fill(color.opacity(0.15)))
            Text(title).font(BPFont.heading(15)).foregroundColor(.textPrimary)
            Text(desc).font(BPFont.caption(11)).foregroundColor(.textMuted)
        }
        .padding(.vertical, 20)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.cardDark)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(color.opacity(0.3), lineWidth: 1)))
    }
}

struct BouncePathWebView: View {
    @State private var targetURL: String? = ""
    @State private var isActive = false
    
    var body: some View {
        ZStack {
            if isActive, let urlString = targetURL, let url = URL(string: urlString) {
                WebContainer(url: url).ignoresSafeArea(.keyboard, edges: .bottom)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear { initialize() }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("LoadTempURL"))) { _ in reload() }
    }
    
    private func initialize() {
        let temp = UserDefaults.standard.string(forKey: CourtLegacy.pushURL)
        let stored = UserDefaults.standard.string(forKey: CourtLegacy.courtURLMirror) ?? ""
        targetURL = temp ?? stored
        isActive = true
        if temp != nil { UserDefaults.standard.removeObject(forKey: CourtLegacy.pushURL) }
    }
    
    private func reload() {
        if let temp = UserDefaults.standard.string(forKey: CourtLegacy.pushURL), !temp.isEmpty {
            isActive = false
            targetURL = temp
            UserDefaults.standard.removeObject(forKey: CourtLegacy.pushURL)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { isActive = true }
        }
    }
}

struct CreateSimulationView: View {
    @EnvironmentObject var simulationStore: SimulationStore
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    @State private var step = 0
    @State private var name = ""
    @State private var type: SimulationType = .tasks
    @State private var categories: [SimulationCategory] = SimulationCategory.defaults
    @State private var physics = PhysicsSettings()
    @State private var totalBalls = 50

    var body: some View {
        ZStack {
            LinearGradient.bgGradient.ignoresSafeArea()
            VStack(spacing: 0) {
                // Header
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark").foregroundColor(.textMuted).padding(10).background(Circle().fill(Color.cardDark))
                    }
                    Spacer()
                    Text(stepTitle).font(BPFont.heading(17)).foregroundColor(.textPrimary)
                    Spacer()
                    // Progress indicator
                    Text("\(step+1)/4").font(BPFont.caption(13)).foregroundColor(.textMuted)
                }
                .padding()

                // Progress bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 2).fill(Color.divider).frame(height: 3)
                        RoundedRectangle(cornerRadius: 2).fill(Color.accentSoft)
                            .frame(width: geo.size.width * CGFloat(step+1) / 4, height: 3)
                            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: step)
                    }
                }
                .frame(height: 3)
                .padding(.horizontal)

                // Content
                Group {
                    switch step {
                    case 0: SimNameTypeStep(name: $name, type: $type)
                    case 1: AddCategoriesStep(categories: $categories)
                    case 2: PhysicsSettingsStep(physics: $physics, totalBalls: $totalBalls)
                    case 3: ReviewStep(name: name, type: type, categories: categories, physics: physics, totalBalls: totalBalls)
                    default: EmptyView()
                    }
                }
                .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)))
                .animation(.spring(response: 0.4, dampingFraction: 0.8), value: step)

                // Nav buttons
                HStack(spacing: 12) {
                    if step > 0 {
                        BPButton(title: "Back", style: .secondary) {
                            withAnimation { step -= 1 }
                        }
                    }
                    BPButton(title: step < 3 ? "Next" : "Run Simulation", icon: step < 3 ? "arrow.right" : "play.fill") {
                        if step < 3 {
                            withAnimation { step += 1 }
                        } else {
                            runAndDismiss()
                        }
                    }
                    .disabled(step == 0 && name.isEmpty)
                }
                .padding()
            }
        }
    }

    var stepTitle: String {
        switch step {
        case 0: return "Create Simulation"
        case 1: return "Add Categories"
        case 2: return "Physics Settings"
        case 3: return "Review & Run"
        default: return ""
        }
    }

    func runAndDismiss() {
        let config = SimulationConfig(name: name, type: type, categories: categories, physics: physics, totalBalls: totalBalls)
        simulationStore.runSimulation(config) { _ in }
        dismiss()
    }
}

struct SimNameTypeStep: View {
    @Binding var name: String
    @Binding var type: SimulationType

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                BPTextField(placeholder: "Simulation name", text: $name, icon: "pencil")
                    .padding(.horizontal)

                VStack(alignment: .leading, spacing: 12) {
                    Text("Type").font(BPFont.heading(15)).foregroundColor(.textPrimary).padding(.horizontal)
                    ForEach(SimulationType.allCases, id: \.self) { t in
                        Button(action: { type = t }) {
                            HStack(spacing: 12) {
                                Image(systemName: t.icon)
                                    .foregroundColor(t.color)
                                    .font(.system(size: 20))
                                    .frame(width: 24)
                                Text(t.rawValue).font(BPFont.body(15)).foregroundColor(.textPrimary)
                                Spacer()
                                if type == t {
                                    Image(systemName: "checkmark.circle.fill").foregroundColor(.accentSoft)
                                }
                            }
                            .padding()
                            .background(RoundedRectangle(cornerRadius: 12)
                                .fill(type == t ? Color.accentMain.opacity(0.15) : Color.cardDark)
                                .overlay(RoundedRectangle(cornerRadius: 12)
                                    .stroke(type == t ? Color.accentSoft : Color.divider, lineWidth: 1)))
                            .padding(.horizontal)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                Spacer(minLength: 100)
            }
            .padding(.top, 20)
        }
    }
}

struct AddCategoriesStep: View {
    @Binding var categories: [SimulationCategory]
    @State private var showAdd = false
    @State private var editingIndex: Int? = nil

    let colorOptions = ["8B5CF6","22D3EE","2DD4BF","FACC15","F472B6","FB7185","22C55E","38BDF8"]

    var totalWeight: Double { categories.map(\.weight).reduce(0,+) }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                // Weight total indicator
                BPCard {
                    VStack(spacing: 8) {
                        HStack {
                            Text("Total Weight").font(BPFont.caption(13)).foregroundColor(.textMuted)
                            Spacer()
                            Text(String(format: "%.0f%%", totalWeight * 100))
                                .font(BPFont.heading(15))
                                .foregroundColor(abs(totalWeight - 1.0) < 0.01 ? .success : .warning)
                        }
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 4).fill(Color.divider)
                                HStack(spacing: 2) {
                                    ForEach(categories) { cat in
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(cat.color)
                                            .frame(width: max(0, geo.size.width * CGFloat(cat.weight / max(totalWeight, 0.01))), height: 12)
                                    }
                                }
                            }
                        }
                        .frame(height: 12)
                    }
                }
                .padding(.horizontal)

                ForEach(categories.indices, id: \.self) { i in
                    CategoryRowEdit(category: $categories[i], colorOptions: colorOptions) {
                        categories.remove(at: i)
                    }
                    .padding(.horizontal)
                }

                Button(action: {
                    let newCat = SimulationCategory(name: "Category \(categories.count + 1)", weight: 0.1, colorHex: colorOptions[categories.count % colorOptions.count])
                    categories.append(newCat)
                }) {
                    HStack {
                        Image(systemName: "plus.circle.fill").foregroundColor(.accentSoft)
                        Text("Add Category").font(BPFont.body(15)).foregroundColor(.accentSoft)
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.accentSoft.opacity(0.4), style: StrokeStyle(lineWidth: 1, dash: [6])))
                    .padding(.horizontal)
                }

                Spacer(minLength: 100)
            }
            .padding(.top, 16)
        }
    }
}

struct CategoryRowEdit: View {
    @Binding var category: SimulationCategory
    let colorOptions: [String]
    let onDelete: () -> Void

    var body: some View {
        BPCard(padding: 14) {
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    Circle().fill(category.color).frame(width: 16, height: 16)
                    TextField("Category name", text: $category.name)
                        .font(BPFont.body(15))
                        .foregroundColor(.textPrimary)
                    Spacer()
                    Button(action: onDelete) {
                        Image(systemName: "trash").font(.system(size: 14)).foregroundColor(.danger)
                    }
                }
                HStack {
                    Text("Weight: \(Int(category.weight * 100))%")
                        .font(BPFont.caption(12)).foregroundColor(.textMuted)
                    Slider(value: $category.weight, in: 0.05...1.0, step: 0.05)
                        .accentColor(.accentSoft)
                }
                // Color picker
                HStack(spacing: 6) {
                    ForEach(colorOptions, id: \.self) { hex in
                        Circle()
                            .fill(Color(hex: hex))
                            .frame(width: 20, height: 20)
                            .overlay(Circle().stroke(Color.white, lineWidth: category.colorHex == hex ? 2 : 0))
                            .scaleEffect(category.colorHex == hex ? 1.2 : 1)
                            .onTapGesture { withAnimation { category.colorHex = hex } }
                    }
                }
            }
        }
    }
}

struct PhysicsSettingsStep: View {
    @Binding var physics: PhysicsSettings
    @Binding var totalBalls: Int

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                BPCard {
                    VStack(spacing: 18) {
                        PhysicsSlider(label: "Gravity", value: $physics.gravity, icon: "arrow.down.circle.fill", color: .ballBlue)
                        PhysicsSlider(label: "Bounce", value: $physics.bounce, icon: "arrow.up.and.down.circle.fill", color: .ballPink)
                        PhysicsSlider(label: "Spread", value: $physics.spread, icon: "arrow.left.and.right.circle.fill", color: .ballYellow)
                    }
                }
                .padding(.horizontal)

                BPCard {
                    VStack(spacing: 10) {
                        HStack {
                            Image(systemName: "circle.hexagongrid.fill")
                                .foregroundColor(.accentSoft)
                            Text("Total Balls").font(BPFont.heading(15)).foregroundColor(.textPrimary)
                            Spacer()
                            Text("\(totalBalls)").font(BPFont.mono(18)).foregroundColor(.accentGlow)
                        }
                        HStack(spacing: 12) {
                            ForEach([10, 20, 50, 100, 200], id: \.self) { count in
                                Button(action: { totalBalls = count }) {
                                    Text("\(count)")
                                        .font(BPFont.caption(13))
                                        .foregroundColor(totalBalls == count ? .white : .textMuted)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(RoundedRectangle(cornerRadius: 8)
                                            .fill(totalBalls == count ? Color.accentMain : Color.bgMain))
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                    }
                }
                .padding(.horizontal)

                Spacer(minLength: 100)
            }
            .padding(.top, 16)
        }
    }
}

struct PhysicsSlider: View {
    let label: String
    @Binding var value: Double
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Image(systemName: icon).foregroundColor(color).font(.system(size: 16))
                Text(label).font(BPFont.body(14)).foregroundColor(.textSecond)
                Spacer()
                Text(String(format: "%.1f", value)).font(BPFont.mono(14)).foregroundColor(color)
            }
            Slider(value: $value, in: 0...1, step: 0.1).accentColor(color)
        }
    }
}

struct ReviewStep: View {
    let name: String
    let type: SimulationType
    let categories: [SimulationCategory]
    let physics: PhysicsSettings
    let totalBalls: Int

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                BPCard {
                    VStack(alignment: .leading, spacing: 12) {
                        ReviewRow(label: "Name", value: name, icon: "pencil")
                        Divider().background(Color.divider)
                        ReviewRow(label: "Type", value: type.rawValue, icon: type.icon)
                        Divider().background(Color.divider)
                        ReviewRow(label: "Total Balls", value: "\(totalBalls)", icon: "circle.hexagongrid.fill")
                        Divider().background(Color.divider)
                        ReviewRow(label: "Categories", value: "\(categories.count)", icon: "list.bullet")
                    }
                }
                .padding(.horizontal)

                BPCard {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Categories").font(BPFont.heading(14)).foregroundColor(.textMuted)
                        ForEach(categories) { cat in
                            HStack {
                                Circle().fill(cat.color).frame(width: 10, height: 10)
                                Text(cat.name).font(BPFont.body(14)).foregroundColor(.textPrimary)
                                Spacer()
                                Text("\(Int(cat.weight * 100))%").font(BPFont.mono(13)).foregroundColor(.textSecond)
                            }
                        }
                    }
                }
                .padding(.horizontal)

                BPCard {
                    HStack(spacing: 20) {
                        PhysicsStat(label: "Gravity", value: physics.gravity, color: .ballBlue)
                        PhysicsStat(label: "Bounce", value: physics.bounce, color: .ballPink)
                        PhysicsStat(label: "Spread", value: physics.spread, color: .ballYellow)
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(.horizontal)

                Spacer(minLength: 100)
            }
            .padding(.top, 16)
        }
    }
}

struct ReviewRow: View {
    let label: String
    let value: String
    let icon: String
    var body: some View {
        HStack {
            Image(systemName: icon).font(.system(size: 14)).foregroundColor(.accentLight).frame(width: 20)
            Text(label).font(BPFont.body(14)).foregroundColor(.textMuted)
            Spacer()
            Text(value).font(BPFont.heading(14)).foregroundColor(.textPrimary)
        }
    }
}

struct PhysicsStat: View {
    let label: String
    let value: Double
    let color: Color
    var body: some View {
        VStack(spacing: 4) {
            Text(String(format: "%.1f", value)).font(BPFont.display(20)).foregroundColor(color)
            Text(label).font(BPFont.caption(11)).foregroundColor(.textMuted)
        }
    }
}
