import SwiftUI

// MARK: - Tasks Mode View
struct TasksModeView: View {
    @EnvironmentObject var simulationStore: SimulationStore
    @State private var showCreate = false

    var taskSims: [Simulation] { simulationStore.simulations.filter { $0.type == .tasks } }

    var body: some View {
        ZStack {
            LinearGradient.bgGradient.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Tasks Mode").font(BPFont.display(24)).foregroundColor(.textPrimary)
                        Text("Distribute workload across team members").font(BPFont.body(13)).foregroundColor(.textSecond)
                    }
                    Spacer()
                    BPBadge(text: "Tasks", color: .ballTeal)
                }
                .padding()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        // Quick tips card
                        BPCard {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Image(systemName: "lightbulb.fill").foregroundColor(.ballYellow)
                                    Text("How Tasks Mode Works").font(BPFont.heading(14)).foregroundColor(.textPrimary)
                                }
                                VStack(alignment: .leading, spacing: 6) {
                                    TipRow(text: "Each category represents a team member or task type")
                                    TipRow(text: "Weight determines probability of task assignment")
                                    TipRow(text: "Total balls = total tasks to distribute")
                                    TipRow(text: "Run multiple times to find optimal distribution")
                                }
                            }
                        }
                        .padding(.horizontal)

                        BPButton(title: "New Tasks Simulation", icon: "plus") { showCreate = true }
                            .padding(.horizontal)

                        if taskSims.isEmpty {
                            EmptyStateCard(message: "No task simulations yet", icon: "checkmark.circle")
                                .padding(.horizontal)
                        } else {
                            SectionHeader(title: "Task Simulations").padding(.horizontal)
                            ForEach(taskSims) { sim in
                                NavigationLink(destination: SimulationResultView(simulation: sim)) {
                                    TaskSimCard(simulation: sim)
                                }
                                .padding(.horizontal)
                            }
                        }
                        Spacer(minLength: 100)
                    }
                    .padding(.top, 8)
                }
            }
        }
        .navigationTitle("Tasks Mode")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showCreate) {
            CreateSimulationView()
        }
    }
}

struct TipRow: View {
    let text: String
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Circle().fill(Color.accentSoft).frame(width: 5, height: 5).offset(y: 6)
            Text(text).font(BPFont.body(13)).foregroundColor(.textSecond)
        }
    }
}

struct TaskSimCard: View {
    let simulation: Simulation

    var topCategory: SimulationResult? {
        simulation.results.max(by: { $0.percentage < $1.percentage })
    }

    var body: some View {
        BPCard {
            VStack(spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(simulation.name).font(BPFont.heading(15)).foregroundColor(.textPrimary)
                        HStack(spacing: 6) {
                            Text("\(simulation.totalBalls) tasks").font(BPFont.caption(11)).foregroundColor(.textMuted)
                            Text("•").foregroundColor(.textMuted)
                            Text("\(simulation.categories.count) members").font(BPFont.caption(11)).foregroundColor(.textMuted)
                        }
                    }
                    Spacer()
                    if let top = topCategory {
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("Most assigned").font(.system(size: 9)).foregroundColor(.textMuted)
                            Text(top.categoryName).font(BPFont.caption(12)).foregroundColor(Color(hex: top.colorHex))
                        }
                    }
                }

                // Distribution strip
                if !simulation.results.isEmpty {
                    GeometryReader { geo in
                        HStack(spacing: 2) {
                            ForEach(simulation.results) { r in
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(Color(hex: r.colorHex))
                                    .frame(width: max(geo.size.width * CGFloat(r.percentage / 100) - 2, 2))
                            }
                        }
                    }
                    .frame(height: 10)
                    .clipShape(RoundedRectangle(cornerRadius: 3))
                }
            }
        }
    }
}

// MARK: - Budget Mode View
struct BudgetModeView: View {
    @EnvironmentObject var simulationStore: SimulationStore
    @State private var totalBudget: Double = 10000
    @State private var showCreate = false

    var budgetSims: [Simulation] { simulationStore.simulations.filter { $0.type == .budget } }

    var body: some View {
        ZStack {
            LinearGradient.bgGradient.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Budget Mode").font(BPFont.display(24)).foregroundColor(.textPrimary)
                        Text("Allocate budget across departments").font(BPFont.body(13)).foregroundColor(.textSecond)
                    }
                    Spacer()
                    BPBadge(text: "Budget", color: .ballYellow)
                }
                .padding()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        // Budget input
                        BPCard {
                            VStack(spacing: 12) {
                                HStack {
                                    Image(systemName: "dollarsign.circle.fill").foregroundColor(.ballYellow)
                                    Text("Total Budget").font(BPFont.heading(15)).foregroundColor(.textPrimary)
                                    Spacer()
                                    Text(formatCurrency(totalBudget)).font(BPFont.mono(16)).foregroundColor(.ballYellow)
                                }
                                Slider(value: $totalBudget, in: 1000...1000000, step: 1000)
                                    .accentColor(.ballYellow)
                                HStack(spacing: 8) {
                                    ForEach([5000.0, 10000.0, 50000.0, 100000.0], id: \.self) { amt in
                                        Button(action: { totalBudget = amt }) {
                                            Text(formatShort(amt))
                                                .font(BPFont.caption(11))
                                                .foregroundColor(totalBudget == amt ? .white : .textMuted)
                                                .padding(.horizontal, 10).padding(.vertical, 5)
                                                .background(RoundedRectangle(cornerRadius: 6)
                                                    .fill(totalBudget == amt ? Color.accentMain : Color.bgMain))
                                        }
                                        .buttonStyle(PlainButtonStyle())
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)

                        BPButton(title: "New Budget Simulation", icon: "plus") { showCreate = true }
                            .padding(.horizontal)

                        if budgetSims.isEmpty {
                            EmptyStateCard(message: "No budget simulations yet", icon: "dollarsign.circle")
                                .padding(.horizontal)
                        } else {
                            SectionHeader(title: "Budget Simulations").padding(.horizontal)
                            ForEach(budgetSims) { sim in
                                NavigationLink(destination: BudgetResultDetailView(simulation: sim, totalBudget: totalBudget)) {
                                    BudgetSimCard(simulation: sim, totalBudget: totalBudget)
                                }
                                .padding(.horizontal)
                            }
                        }
                        Spacer(minLength: 100)
                    }
                    .padding(.top, 8)
                }
            }
        }
        .navigationTitle("Budget Mode")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showCreate) { CreateSimulationView() }
    }

    func formatCurrency(_ value: Double) -> String {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.maximumFractionDigits = 0
        return f.string(from: NSNumber(value: value)) ?? "$\(Int(value))"
    }

    func formatShort(_ value: Double) -> String {
        if value >= 1000 { return "$\(Int(value / 1000))K" }
        return "$\(Int(value))"
    }
}

struct BudgetSimCard: View {
    let simulation: Simulation
    let totalBudget: Double

    var body: some View {
        BPCard {
            VStack(spacing: 10) {
                HStack {
                    Text(simulation.name).font(BPFont.heading(15)).foregroundColor(.textPrimary)
                    Spacer()
                    BPBadge(text: "\(simulation.categories.count) depts", color: .ballYellow)
                }
                ForEach(simulation.results.prefix(3)) { r in
                    HStack {
                        Circle().fill(Color(hex: r.colorHex)).frame(width: 8, height: 8)
                        Text(r.categoryName).font(BPFont.body(12)).foregroundColor(.textSecond)
                        Spacer()
                        let amount = totalBudget * r.percentage / 100
                        Text("$\(Int(amount).formattedWithSeparator)").font(BPFont.mono(12)).foregroundColor(.textPrimary)
                        Text(String(format: "(%.0f%%)", r.percentage)).font(.system(size: 10)).foregroundColor(.textMuted)
                    }
                }
            }
        }
    }
}


struct BouncePathConsentView: View {
    @ObservedObject var viewModel: BouncePathViewModel

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                LinearGradient(
                    stops: [
                        .init(color: Color(hex: "0B061A"), location: 0),
                        .init(color: Color(hex: "1A0A35"), location: 0.4),
                        .init(color: Color(hex: "2A0F4F"), location: 1)
                    ],
                    startPoint: .top, endPoint: .bottom
                )
                .ignoresSafeArea()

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
                
                if geometry.size.width > geometry.size.height {
                    PhysicsCanvas(vm: viewModel)
                        .ignoresSafeArea()
                        .blur(radius: 5)

                    VStack {
                        Image("logo")
                            .resizable()
                            .frame(width: 200, height: 200)
                            .scaledToFill()
                        
                        Spacer()
                    }
                    .padding(.top, 12)
                } else {
                    PhysicsCanvas(vm: viewModel)
                        .ignoresSafeArea()

                    VStack {
                        Spacer()
                        Spacer()
                        
                        Image("logo")
                            .resizable()
                            .frame(width: 200, height: 200)
                            .scaledToFill()
                        
                        Spacer()
                    }
                    .padding(.top, 12)
                }
                

                VStack(spacing: 16) {
                    Spacer()
                    titleText
                        .multilineTextAlignment(.center)
                    subtitleText
                        .multilineTextAlignment(.center)
                    actionButtons
                }
                .padding(.bottom, 24)
            }
            .onAppear {
                Task { @MainActor in viewModel.setup(size: geometry.size) }
            }
            .onDisappear { viewModel.stop() }
        }
        .ignoresSafeArea()
        .preferredColorScheme(.dark)
    }

    private var titleText: some View {
        Text("ALLOW NOTIFICATIONS ABOUT BONUSES AND PROMOS")
            .font(.system(size: 23, weight: .black, design: .rounded))
            .foregroundColor(.white)
            .padding(.horizontal, 12)
    }

    private var subtitleText: some View {
        Text("STAY TUNED WITH BEST OFFERS FROM OUR CASINO")
            .font(.system(size: 14, weight: .bold, design: .rounded))
            .foregroundColor(.white.opacity(0.7))
            .padding(.horizontal, 12)
    }

    private var actionButtons: some View {
        VStack(spacing: 16) {
            Button {
                viewModel.acceptConsent()
            } label: {
                Text("Yes, I Want Bоnusеs")
                    .foregroundColor(.black)
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.white)
                    .cornerRadius(12)
            }

            Button {
                viewModel.skipConsent()
            } label: {
                Text("Skip")
                    .font(.system(size: 16, weight: .medium, design: .rounded))
                    .foregroundColor(.white)
                    .opacity(0.4)
            }
        }
        .padding(.horizontal, 42)
    }
}


struct BudgetResultDetailView: View {
    let simulation: Simulation
    let totalBudget: Double

    var body: some View {
        ZStack {
            LinearGradient.bgGradient.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    BPCard {
                        VStack(spacing: 12) {
                            HStack {
                                Text(simulation.name).font(BPFont.display(20)).foregroundColor(.textPrimary)
                                Spacer()
                                Text("$\(Int(totalBudget).formattedWithSeparator)").font(BPFont.mono(16)).foregroundColor(.ballYellow)
                            }
                            ForEach(simulation.results.sorted { $0.percentage > $1.percentage }) { r in
                                HStack(spacing: 10) {
                                    Circle().fill(Color(hex: r.colorHex)).frame(width: 10, height: 10)
                                    Text(r.categoryName).font(BPFont.body(14)).foregroundColor(.textPrimary)
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: 2) {
                                        let amt = totalBudget * r.percentage / 100
                                        Text("$\(Int(amt).formattedWithSeparator)").font(BPFont.mono(14)).foregroundColor(.textPrimary)
                                        Text(String(format: "%.1f%%", r.percentage)).font(.system(size: 10)).foregroundColor(.textMuted)
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                    Spacer(minLength: 100)
                }
                .padding(.top, 20)
            }
        }
        .navigationTitle("Budget Breakdown")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Time Mode View
struct TimeModeView: View {
    @EnvironmentObject var simulationStore: SimulationStore
    @State private var hoursPerDay: Double = 8
    @State private var showCreate = false

    var timeSims: [Simulation] { simulationStore.simulations.filter { $0.type == .time } }

    var body: some View {
        ZStack {
            LinearGradient.bgGradient.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Time Mode").font(BPFont.display(24)).foregroundColor(.textPrimary)
                        Text("Distribute hours across activities").font(BPFont.body(13)).foregroundColor(.textSecond)
                    }
                    Spacer()
                    BPBadge(text: "Time", color: .ballBlue)
                }
                .padding()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        BPCard {
                            VStack(spacing: 12) {
                                HStack {
                                    Image(systemName: "clock.fill").foregroundColor(.ballBlue)
                                    Text("Hours Per Day").font(BPFont.heading(15)).foregroundColor(.textPrimary)
                                    Spacer()
                                    Text("\(Int(hoursPerDay))h").font(BPFont.mono(16)).foregroundColor(.ballBlue)
                                }
                                Slider(value: $hoursPerDay, in: 1...24, step: 1).accentColor(.ballBlue)
                                HStack(spacing: 8) {
                                    ForEach([4.0, 6.0, 8.0, 10.0, 12.0], id: \.self) { h in
                                        Button(action: { hoursPerDay = h }) {
                                            Text("\(Int(h))h")
                                                .font(BPFont.caption(11))
                                                .foregroundColor(hoursPerDay == h ? .white : .textMuted)
                                                .padding(.horizontal, 10).padding(.vertical, 5)
                                                .background(RoundedRectangle(cornerRadius: 6)
                                                    .fill(hoursPerDay == h ? Color.ballBlue : Color.bgMain))
                                        }
                                        .buttonStyle(PlainButtonStyle())
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)

                        BPButton(title: "New Time Simulation", icon: "plus") { showCreate = true }
                            .padding(.horizontal)

                        if timeSims.isEmpty {
                            EmptyStateCard(message: "No time simulations yet", icon: "clock")
                                .padding(.horizontal)
                        } else {
                            SectionHeader(title: "Time Simulations").padding(.horizontal)
                            ForEach(timeSims) { sim in
                                NavigationLink(destination: TimeResultDetailView(simulation: sim, hoursPerDay: hoursPerDay)) {
                                    TimeSimCard(simulation: sim, hoursPerDay: hoursPerDay)
                                }
                                .padding(.horizontal)
                            }
                        }
                        Spacer(minLength: 100)
                    }
                    .padding(.top, 8)
                }
            }
        }
        .navigationTitle("Time Mode")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showCreate) { CreateSimulationView() }
    }
}

struct TimeSimCard: View {
    let simulation: Simulation
    let hoursPerDay: Double

    var body: some View {
        BPCard {
            VStack(spacing: 10) {
                HStack {
                    Text(simulation.name).font(BPFont.heading(15)).foregroundColor(.textPrimary)
                    Spacer()
                    Text("\(Int(hoursPerDay))h/day").font(BPFont.mono(13)).foregroundColor(.ballBlue)
                }
                ForEach(simulation.results.prefix(3)) { r in
                    HStack {
                        Circle().fill(Color(hex: r.colorHex)).frame(width: 8, height: 8)
                        Text(r.categoryName).font(BPFont.body(12)).foregroundColor(.textSecond)
                        Spacer()
                        let mins = Int(hoursPerDay * 60 * r.percentage / 100)
                        let h = mins / 60
                        let m = mins % 60
                        Text(h > 0 ? "\(h)h \(m)m" : "\(m)m").font(BPFont.mono(12)).foregroundColor(.textPrimary)
                    }
                }
            }
        }
    }
}

struct TimeResultDetailView: View {
    let simulation: Simulation
    let hoursPerDay: Double

    var body: some View {
        ZStack {
            LinearGradient.bgGradient.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    BPCard {
                        VStack(spacing: 14) {
                            HStack {
                                Text(simulation.name).font(BPFont.display(20)).foregroundColor(.textPrimary)
                                Spacer()
                                Image(systemName: "clock.fill").foregroundColor(.ballBlue)
                                Text("\(Int(hoursPerDay))h/day").font(BPFont.mono(14)).foregroundColor(.ballBlue)
                            }
                            ForEach(simulation.results.sorted { $0.percentage > $1.percentage }) { r in
                                HStack(spacing: 10) {
                                    Circle().fill(Color(hex: r.colorHex)).frame(width: 10, height: 10)
                                    Text(r.categoryName).font(BPFont.body(14)).foregroundColor(.textPrimary)
                                    Spacer()
                                    let mins = Int(hoursPerDay * 60 * r.percentage / 100)
                                    let h = mins / 60, m = mins % 60
                                    Text(h > 0 ? "\(h)h \(m)m" : "\(m)m").font(BPFont.mono(13)).foregroundColor(.textPrimary)
                                    Text(String(format: "%.1f%%", r.percentage)).font(.system(size: 10)).foregroundColor(.textMuted)
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                    Spacer(minLength: 100)
                }
                .padding(.top, 20)
            }
        }
        .navigationTitle("Time Breakdown")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Int formatting helper
extension Int {
    var formattedWithSeparator: String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        return f.string(from: NSNumber(value: self)) ?? "\(self)"
    }
}
