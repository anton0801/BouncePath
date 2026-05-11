import SwiftUI

struct AnalyticsView: View {
    @EnvironmentObject var simulationStore: SimulationStore
    @EnvironmentObject var projectStore: ProjectStore
    @State private var selectedTab = 0
    @State private var appeared = false

    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient.bgGradient.ignoresSafeArea()
                GlowCircle(color: .ballPink, size: 200, opacity: 0.12).offset(x: 100, y: -100)

                VStack(spacing: 0) {
                    HStack {
                        Text("Analytics").font(BPFont.display(28)).foregroundColor(.textPrimary)
                        Spacer()
                        NavigationLink(destination: NotificationsView()) {
                            ZStack(alignment: .topTrailing) {
                                Image(systemName: "bell.fill").font(.system(size: 20)).foregroundColor(.textSecond)
                                    .padding(10).background(Circle().fill(Color.cardDark))
                                if projectStore.unreadCount > 0 {
                                    Circle().fill(Color.danger).frame(width: 10, height: 10).offset(x: 2, y: -2)
                                }
                            }
                        }
                    }
                    .padding()

                    // Segmented
                    HStack(spacing: 4) {
                        ForEach(["Stats", "Probability", "Compare"].indices, id: \.self) { i in
                            let labels = ["Stats", "Probability", "Compare"]
                            Button(action: { withAnimation { selectedTab = i } }) {
                                Text(labels[i])
                                    .font(BPFont.caption(13))
                                    .foregroundColor(selectedTab == i ? .white : .textMuted)
                                    .padding(.vertical, 8)
                                    .frame(maxWidth: .infinity)
                                    .background(RoundedRectangle(cornerRadius: 8)
                                        .fill(selectedTab == i ? Color.accentMain : Color.clear))
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding(4)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.cardDark))
                    .padding(.horizontal)
                    .padding(.bottom, 8)

                    ScrollView(showsIndicators: false) {
                        Group {
                            switch selectedTab {
                            case 0: VisualStatsContent(simulations: simulationStore.simulations, appeared: appeared)
                            case 1: ProbabilityMapContent(simulations: simulationStore.simulations)
                            case 2: ScenarioComparisonContent(simulations: simulationStore.simulations)
                            default: EmptyView()
                            }
                        }
                        .transition(.opacity)
                        .animation(.easeInOut(duration: 0.3), value: selectedTab)

                        Spacer(minLength: 100)
                    }
                }
            }
            .navigationBarHidden(true)
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.1)) { appeared = true }
        }
    }
}

struct VisualStatsContent: View {
    let simulations: [Simulation]
    let appeared: Bool

    var typeDistribution: [(SimulationType, Int)] {
        SimulationType.allCases.map { t in (t, simulations.filter { $0.type == t }.count) }
    }

    var body: some View {
        VStack(spacing: 16) {
            if simulations.isEmpty {
                EmptyStateCard(message: "Run some simulations to see stats", icon: "chart.bar.fill")
                    .padding(.horizontal)
            } else {
                // Total summary
                BPCard {
                    VStack(spacing: 12) {
                        Text("Overview").font(BPFont.heading(16)).foregroundColor(.textPrimary)
                        HStack {
                            VStack(spacing: 4) {
                                Text("\(simulations.count)").font(BPFont.display(32)).foregroundColor(.accentSoft)
                                Text("Total Runs").font(BPFont.caption(12)).foregroundColor(.textMuted)
                            }
                            Spacer()
                            VStack(spacing: 4) {
                                Text("\(simulations.map(\.totalBalls).reduce(0,+))").font(BPFont.display(32)).foregroundColor(.ballTeal)
                                Text("Total Balls").font(BPFont.caption(12)).foregroundColor(.textMuted)
                            }
                            Spacer()
                            VStack(spacing: 4) {
                                let avgBalls = simulations.isEmpty ? 0 : simulations.map(\.totalBalls).reduce(0,+) / simulations.count
                                Text("\(avgBalls)").font(BPFont.display(32)).foregroundColor(.ballYellow)
                                Text("Avg Balls").font(BPFont.caption(12)).foregroundColor(.textMuted)
                            }
                        }
                    }
                }
                .padding(.horizontal)

                // Type distribution
                BPCard {
                    VStack(spacing: 14) {
                        Text("By Type").font(BPFont.heading(15)).foregroundColor(.textPrimary)
                        ForEach(typeDistribution, id: \.0.rawValue) { (type, count) in
                            HStack {
                                Image(systemName: type.icon).foregroundColor(type.color).font(.system(size: 14)).frame(width: 20)
                                Text(type.rawValue).font(BPFont.body(14)).foregroundColor(.textSecond)
                                Spacer()
                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        RoundedRectangle(cornerRadius: 3).fill(Color.divider)
                                        if !simulations.isEmpty {
                                            RoundedRectangle(cornerRadius: 3).fill(type.color)
                                                .frame(width: appeared ? geo.size.width * CGFloat(count) / CGFloat(simulations.count) : 0)
                                                .animation(.spring(response: 0.8, dampingFraction: 0.8), value: appeared)
                                        }
                                    }
                                }
                                .frame(width: 100, height: 8)
                                Text("\(count)").font(BPFont.mono(13)).foregroundColor(.textPrimary).frame(width: 24, alignment: .trailing)
                            }
                        }
                    }
                }
                .padding(.horizontal)

                // Recent results chart
                if let latest = simulations.first, !latest.results.isEmpty {
                    BPCard {
                        VStack(spacing: 14) {
                            Text("Latest: \(latest.name)").font(BPFont.heading(15)).foregroundColor(.textPrimary)
                            MiniDonutChart(results: latest.results)
                                .frame(height: 160)
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
        .padding(.top, 8)
    }
}

struct MiniDonutChart: View {
    let results: [SimulationResult]
    @State private var appeared = false

    var body: some View {
        HStack(spacing: 20) {
            ZStack {
                ForEach(donutSegments(results: results).indices, id: \.self) { i in
                    let seg = donutSegments(results: results)[i]
                    Circle()
                        .trim(from: 0, to: appeared ? seg.end - seg.start : 0)
                        .stroke(Color(hex: results[i % results.count].colorHex), lineWidth: 24)
                        .rotationEffect(.degrees(-90 + seg.start * 360))
                        .animation(.spring(response: 0.8, dampingFraction: 0.8).delay(Double(i) * 0.1), value: appeared)
                }
                Text(String(format: "%.0f", results.map(\.percentage).max() ?? 0) + "%")
                    .font(BPFont.display(18)).foregroundColor(.textPrimary)
            }
            .frame(width: 100, height: 100)

            VStack(alignment: .leading, spacing: 6) {
                ForEach(results) { r in
                    HStack(spacing: 6) {
                        Circle().fill(Color(hex: r.colorHex)).frame(width: 8, height: 8)
                        Text(r.categoryName).font(BPFont.body(12)).foregroundColor(.textSecond).lineLimit(1)
                        Spacer()
                        Text(String(format: "%.0f%%", r.percentage)).font(BPFont.mono(12)).foregroundColor(.textPrimary)
                    }
                }
            }
        }
        .onAppear { withAnimation { appeared = true } }
    }

    struct Segment { let start: Double; let end: Double }

    func donutSegments(results: [SimulationResult]) -> [Segment] {
        let total = results.map(\.percentage).reduce(0, +)
        var current = 0.0
        return results.map { r in
            let start = current / max(total, 1)
            let end = (current + r.percentage) / max(total, 1)
            current += r.percentage
            return Segment(start: start, end: end)
        }
    }
}

struct ProbabilityMapContent: View {
    let simulations: [Simulation]

    var body: some View {
        VStack(spacing: 16) {
            if simulations.isEmpty {
                EmptyStateCard(message: "Run simulations to see probability map", icon: "map.fill")
                    .padding(.horizontal)
            } else {
                Text("Probability Map").font(BPFont.heading(18)).foregroundColor(.textPrimary).padding(.horizontal)

                ForEach(simulations.prefix(3)) { sim in
                    if !sim.results.isEmpty {
                        BPCard {
                            VStack(spacing: 12) {
                                HStack {
                                    Text(sim.name).font(BPFont.heading(15)).foregroundColor(.textPrimary)
                                    Spacer()
                                    BPBadge(text: sim.type.rawValue, color: sim.type.color)
                                }
                                HeatMapRow(results: sim.results)
                            }
                        }
                        .padding(.horizontal)
                    }
                }

                // Smart Suggestions
                BPCard {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "lightbulb.fill").foregroundColor(.ballYellow)
                            Text("Smart Suggestions").font(BPFont.heading(15)).foregroundColor(.textPrimary)
                        }
                        ForEach(generateSuggestions(from: simulations), id: \.self) { suggestion in
                            HStack(alignment: .top, spacing: 8) {
                                Circle().fill(Color.accentSoft).frame(width: 6, height: 6).offset(y: 5)
                                Text(suggestion).font(BPFont.body(13)).foregroundColor(.textSecond)
                            }
                        }
                    }
                }
                .padding(.horizontal)
            }
        }
        .padding(.top, 8)
    }

    func generateSuggestions(from sims: [Simulation]) -> [String] {
        guard !sims.isEmpty else { return [] }
        var suggestions: [String] = []
        if let mostRun = sims.sorted(by: { $0.totalBalls > $1.totalBalls }).first {
            suggestions.append("'\(mostRun.name)' uses the most balls (\(mostRun.totalBalls)) — consider optimizing category weights.")
        }
        if sims.count > 1 {
            suggestions.append("You have \(sims.count) simulations. Use Scenario Comparison to identify patterns.")
        }
        suggestions.append("Try running multi-simulations (100 runs) for more statistically reliable distributions.")
        return suggestions
    }
}

struct HeatMapRow: View {
    let results: [SimulationResult]

    var body: some View {
        GeometryReader { geo in
            HStack(spacing: 2) {
                ForEach(results) { r in
                    let w = geo.size.width * CGFloat(r.percentage / 100)
                    VStack(spacing: 2) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color(hex: r.colorHex).opacity(0.3 + r.percentage / 100 * 0.7))
                            .frame(width: max(w - 2, 4), height: 36)
                            .overlay(
                                Text(String(format: "%.0f%%", r.percentage))
                                    .font(.system(size: 8, weight: .bold))
                                    .foregroundColor(.white)
                                    .opacity(w > 30 ? 1 : 0)
                            )
                    }
                }
            }
        }
        .frame(height: 40)
    }
}

struct ScenarioComparisonContent: View {
    let simulations: [Simulation]
    @State private var selectedA: UUID? = nil
    @State private var selectedB: UUID? = nil

    var simA: Simulation? { simulations.first { $0.id == selectedA } }
    var simB: Simulation? { simulations.first { $0.id == selectedB } }

    var body: some View {
        VStack(spacing: 16) {
            Text("Compare Scenarios").font(BPFont.heading(18)).foregroundColor(.textPrimary).padding(.horizontal)

            if simulations.count < 2 {
                EmptyStateCard(message: "Need at least 2 simulations to compare", icon: "arrow.triangle.branch")
                    .padding(.horizontal)
            } else {
                HStack(spacing: 12) {
                    ScenarioPickerCard(label: "Scenario A", selected: $selectedA, simulations: simulations)
                    ScenarioPickerCard(label: "Scenario B", selected: $selectedB, simulations: simulations)
                }
                .padding(.horizontal)

                if let a = simA, let b = simB {
                    ComparisonChart(simA: a, simB: b)
                        .padding(.horizontal)
                }
            }
        }
        .padding(.top, 8)
        .onAppear {
            if simulations.count >= 2 {
                selectedA = simulations[0].id
                selectedB = simulations[1].id
            }
        }
    }
}

struct ScenarioPickerCard: View {
    let label: String
    @Binding var selected: UUID?
    let simulations: [Simulation]

    var body: some View {
        BPCard(padding: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text(label).font(BPFont.caption(11)).foregroundColor(.textMuted)
                Menu {
                    ForEach(simulations) { sim in
                        Button(action: { selected = sim.id }) {
                            HStack {
                                Text(sim.name)
                                if selected == sim.id { Image(systemName: "checkmark") }
                            }
                        }
                    }
                } label: {
                    HStack {
                        Text(simulations.first { $0.id == selected }?.name ?? "Select")
                            .font(BPFont.body(13))
                            .foregroundColor(.textPrimary)
                            .lineLimit(1)
                        Spacer()
                        Image(systemName: "chevron.down").font(.system(size: 11)).foregroundColor(.textMuted)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
}

struct ComparisonChart: View {
    let simA: Simulation
    let simB: Simulation

    var body: some View {
        BPCard {
            VStack(spacing: 14) {
                HStack {
                    Circle().fill(Color.accentSoft).frame(width: 10, height: 10)
                    Text(simA.name).font(BPFont.caption(12)).foregroundColor(.textSecond).lineLimit(1)
                    Spacer()
                    Circle().fill(Color.ballTeal).frame(width: 10, height: 10)
                    Text(simB.name).font(BPFont.caption(12)).foregroundColor(.textSecond).lineLimit(1)
                }

                ForEach(simA.results.indices, id: \.self) { i in
                    if i < simB.results.count {
                        let rA = simA.results[i]
                        let rB = simB.results[i]
                        VStack(spacing: 4) {
                            Text(rA.categoryName).font(BPFont.caption(11)).foregroundColor(.textMuted)
                            GeometryReader { geo in
                                HStack(spacing: 2) {
                                    RoundedRectangle(cornerRadius: 3).fill(Color.accentSoft.opacity(0.7))
                                        .frame(width: geo.size.width * 0.5 * CGFloat(rA.percentage / 100))
                                    Spacer()
                                    RoundedRectangle(cornerRadius: 3).fill(Color.ballTeal.opacity(0.7))
                                        .frame(width: geo.size.width * 0.5 * CGFloat(rB.percentage / 100))
                                }
                            }
                            .frame(height: 12)
                            HStack {
                                Text(String(format: "%.1f%%", rA.percentage)).font(BPFont.mono(10)).foregroundColor(.accentSoft)
                                Spacer()
                                Text(String(format: "%.1f%%", rB.percentage)).font(BPFont.mono(10)).foregroundColor(.ballTeal)
                            }
                        }
                    }
                }
            }
        }
    }
}
