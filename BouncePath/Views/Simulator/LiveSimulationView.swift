import SwiftUI

// MARK: - Live Plinko Simulator
struct LiveSimulationView: View {
    let simulation: Simulation
    @EnvironmentObject var simulationStore: SimulationStore
    @Environment(\.dismiss) var dismiss

    @State private var balls: [SimBall] = []
    @State private var pins: [Pin] = []
    @State private var categoryBuckets: [Int] = []
    @State private var isRunning = false
    @State private var timer: Timer? = nil
    @State private var showResults = false
    @State private var frame: CGRect = .zero

    let ballRadius: CGFloat = 7
    let pinRadius: CGFloat = 5

    var boardWidth: CGFloat { frame.width }
    var boardHeight: CGFloat { frame.height * 0.65 }

    var body: some View {
        ZStack {
            LinearGradient.bgGradient.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                HStack {
                    Button(action: {
                        stopSimulation()
                        dismiss()
                    }) {
                        Image(systemName: "xmark").foregroundColor(.textMuted).padding(10).background(Circle().fill(Color.cardDark))
                    }
                    Spacer()
                    Text("Live Simulation").font(BPFont.heading(17)).foregroundColor(.textPrimary)
                    Spacer()
                    BPBadge(text: isRunning ? "Running" : "Paused", color: isRunning ? .success : .textMuted)
                }
                .padding()

                // Simulation Board
                GeometryReader { geo in
                    ZStack {
                        // Background glow
                        RoundedRectangle(cornerRadius: 20)
                            .fill(Color.bgDark)
                            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.divider, lineWidth: 1))

                        // Pins
                        ForEach(pins.indices, id: \.self) { i in
                            Circle()
                                .fill(pins[i].isActive ? Color.pinActive : Color.pinNormal)
                                .frame(width: pinRadius * 2, height: pinRadius * 2)
                                .shadow(color: pins[i].isActive ? Color.pinActive.opacity(0.8) : .clear, radius: 4)
                                .position(pins[i].position)
                        }

                        // Category zones at bottom
                        HStack(spacing: 2) {
                            ForEach(simulation.categories.indices, id: \.self) { i in
                                let cat = simulation.categories[i]
                                VStack {
                                    Spacer()
                                    ZStack {
                                        Rectangle()
                                            .fill(cat.color.opacity(0.2))
                                            .overlay(Rectangle().stroke(cat.color.opacity(0.4), lineWidth: 1))
                                        VStack(spacing: 2) {
                                            Text("\(categoryBuckets.indices.contains(i) ? categoryBuckets[i] : 0)")
                                                .font(BPFont.mono(14))
                                                .foregroundColor(cat.color)
                                            Text(cat.name)
                                                .font(.system(size: 8, weight: .medium, design: .rounded))
                                                .foregroundColor(.textMuted)
                                                .lineLimit(1)
                                        }
                                    }
                                    .frame(height: boardHeight * 0.22)
                                }
                            }
                        }
                        .padding(.horizontal, 4)
                        .padding(.bottom, 4)

                        // Balls
                        ForEach(balls) { ball in
                            Circle()
                                .fill(RadialGradient(
                                    colors: [ball.color.opacity(0.9), ball.color],
                                    center: .topLeading, startRadius: 1, endRadius: ballRadius * 2
                                ))
                                .frame(width: ballRadius * 2, height: ballRadius * 2)
                                .shadow(color: ball.color.opacity(0.7), radius: 6)
                                .position(ball.position)
                        }
                    }
                    .onAppear {
                        frame = geo.frame(in: .local)
                        setupBoard(size: geo.size)
                    }
                }
                .frame(height: UIScreen.main.bounds.height * 0.48)
                .padding(.horizontal, 16)

                Spacer()

                // Controls
                VStack(spacing: 12) {
                    HStack(spacing: 12) {
                        BPButton(title: isRunning ? "Pause" : "Start", icon: isRunning ? "pause.fill" : "play.fill") {
                            if isRunning { pauseSimulation() } else { startSimulation() }
                        }
                        BPButton(title: "Reset", icon: "arrow.counterclockwise", style: .secondary) {
                            resetSimulation()
                        }
                    }

                    if balls.allSatisfy(\.landed) && !balls.isEmpty {
                        BPButton(title: "View Results", icon: "chart.bar.fill") {
                            showResults = true
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 102)
            }
        }
        .onDisappear { stopSimulation() }
        .sheet(isPresented: $showResults) {
            SimulationResultView(simulation: buildResultSimulation())
        }
    }

    func setupBoard(size: CGSize) {
        let w = size.width
        let h = size.height * 0.65
        pins = []
        let rows = 8
        let cols = 9
        let spacingX = w / CGFloat(cols + 1)
        let spacingY = (h * 0.7) / CGFloat(rows + 1)

        for row in 0..<rows {
            let offset = row % 2 == 0 ? spacingX / 2 : 0
            for col in 0..<cols {
                if row % 2 == 0 && col == cols - 1 { continue }
                let x = spacingX * CGFloat(col + 1) + offset
                let y = spacingY * CGFloat(row + 1) + 30
                if x > 4 && x < w - 4 {
                    pins.append(Pin(position: CGPoint(x: x, y: y)))
                }
            }
        }
        categoryBuckets = Array(repeating: 0, count: simulation.categories.count)
    }

    func startSimulation() {
        isRunning = true
        let totalBalls = simulation.totalBalls
        var launched = 0

        timer = Timer.scheduledTimer(withTimeInterval: 0.12, repeats: true) { t in
            guard launched < totalBalls else {
                t.invalidate()
                return
            }
            spawnBall()
            launched += 1
        }

        Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { t in
            if !isRunning && balls.allSatisfy(\.landed) { t.invalidate(); return }
            updatePhysics()
        }
    }

    func pauseSimulation() { isRunning = false; timer?.invalidate() }
    func stopSimulation() { isRunning = false; timer?.invalidate() }

    func resetSimulation() {
        stopSimulation()
        balls = []
        categoryBuckets = Array(repeating: 0, count: simulation.categories.count)
        for i in pins.indices { pins[i].isActive = false }
    }

    func spawnBall() {
        guard frame != .zero else { return }
        let w = frame.width
        let catIdx = weightedRandom(weights: simulation.categories.map(\.weight))
        let colors = Color.allBallColors
        let spawnX = CGFloat.random(in: w * 0.2...w * 0.8)
        let ball = SimBall(
            position: CGPoint(x: spawnX, y: 10),
            velocity: CGVector(dx: Double.random(in: -1...1) * Double(simulation.physics.spread) * 2, dy: 2),
            color: colors[catIdx % colors.count],
            categoryIndex: catIdx
        )
        balls.append(ball)
    }

    func updatePhysics() {
        let gravity = simulation.physics.gravity * 0.6
        let bounce = simulation.physics.bounce
        let boardH = frame.height * 0.65
        let boardW = frame.width
        let bucketH = boardH * 0.22
        let landingY = boardH - bucketH - ballRadius

        for i in balls.indices {
            guard !balls[i].landed else { continue }
            balls[i].velocity.dy += gravity
            balls[i].velocity.dx *= 0.98
            balls[i].position.x += balls[i].velocity.dx
            balls[i].position.y += balls[i].velocity.dy

            // Wall bounce
            if balls[i].position.x < ballRadius {
                balls[i].position.x = ballRadius
                balls[i].velocity.dx = abs(balls[i].velocity.dx) * bounce
            }
            if balls[i].position.x > boardW - ballRadius {
                balls[i].position.x = boardW - ballRadius
                balls[i].velocity.dx = -abs(balls[i].velocity.dx) * bounce
            }

            // Pin collisions
            for pi in pins.indices {
                let dist = distance(balls[i].position, pins[pi].position)
                if dist < ballRadius + pinRadius {
                    let dx = balls[i].position.x - pins[pi].position.x
                    let dy = balls[i].position.y - pins[pi].position.y
                    let len = max(dist, 0.1)
                    balls[i].velocity.dx = (dx / len) * 3 * bounce + Double.random(in: -0.5...0.5)
                    balls[i].velocity.dy = abs(dy / len) * 2.0 * bounce
                    pins[pi].isActive = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        if pi < pins.count { pins[pi].isActive = false }
                    }
                }
            }

            // Landing
            if balls[i].position.y >= landingY {
                balls[i].position.y = landingY
                balls[i].landed = true
                balls[i].velocity = .zero

                // Assign to bucket based on x position
                let bucketWidth = boardW / CGFloat(simulation.categories.count)
                let bucketIdx = max(0, min(simulation.categories.count - 1, Int(balls[i].position.x / bucketWidth)))
                if bucketIdx < categoryBuckets.count {
                    categoryBuckets[bucketIdx] += 1
                }
            }
        }
    }

    func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        sqrt(pow(a.x - b.x, 2) + pow(a.y - b.y, 2))
    }

    func weightedRandom(weights: [Double]) -> Int {
        let total = weights.reduce(0, +)
        var r = Double.random(in: 0...total)
        for (i, w) in weights.enumerated() {
            r -= w
            if r <= 0 { return i }
        }
        return weights.count - 1
    }

    func buildResultSimulation() -> Simulation {
        let results: [SimulationResult] = simulation.categories.enumerated().map { i, cat in
            let count = i < categoryBuckets.count ? categoryBuckets[i] : 0
            let pct = Double(count) / Double(max(balls.count, 1)) * 100
            return SimulationResult(categoryId: cat.id, categoryName: cat.name, ballCount: count, percentage: pct, colorHex: cat.colorHex)
        }
        var sim = simulation
        sim.results = results
        return sim
    }
}

struct OfflineView: View {
    @EnvironmentObject var viewModel: BouncePathViewModel
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.ignoresSafeArea()
                
                LinearGradient(
                    stops: [
                        .init(color: Color(hex: "0B061A"), location: 0),
                        .init(color: Color(hex: "1A0A35"), location: 0.4),
                        .init(color: Color(hex: "2A0F4F"), location: 1)
                    ],
                    startPoint: .top, endPoint: .bottom
                )
                .ignoresSafeArea()
                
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
                
                Image("locked")
                    .resizable()
                    .frame(width: 250, height: 220)
            }
        }
        .ignoresSafeArea()
    }
}


// MARK: - Simulation Result View
struct SimulationResultView: View {
    let simulation: Simulation
    @State private var showMultiRun = false
    @State private var appeared = false
    @EnvironmentObject var simulationStore: SimulationStore

    var body: some View {
        ZStack {
            LinearGradient.bgGradient.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    // Header
                    VStack(spacing: 8) {
                        HStack {
                            Image(systemName: simulation.type.icon)
                                .font(.system(size: 28))
                                .foregroundColor(simulation.type.color)
                                .padding(14)
                                .background(Circle().fill(simulation.type.color.opacity(0.15)))
                            VStack(alignment: .leading, spacing: 4) {
                                Text(simulation.name).font(BPFont.display(22)).foregroundColor(.textPrimary)
                                BPBadge(text: simulation.type.rawValue, color: simulation.type.color)
                            }
                            Spacer()
                        }
                    }
                    .padding(.horizontal)

                    // Distribution donut/bars
                    BPCard {
                        VStack(spacing: 16) {
                            Text("Distribution").font(BPFont.heading(16)).foregroundColor(.textPrimary)

                            // Stacked bar
                            GeometryReader { geo in
                                HStack(spacing: 2) {
                                    ForEach(simulation.results) { r in
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(Color(hex: r.colorHex))
                                            .frame(width: geo.size.width * CGFloat(r.percentage / 100))
                                    }
                                }
                            }
                            .frame(height: 20)
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                            .animation(.spring(response: 0.6, dampingFraction: 0.8), value: appeared)

                            // Legend
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                                ForEach(simulation.results) { r in
                                    ResultLegendItem(result: r)
                                        .opacity(appeared ? 1 : 0)
                                        .offset(y: appeared ? 0 : 10)
                                }
                            }
                        }
                    }
                    .padding(.horizontal)

                    // Stats
                    HStack(spacing: 12) {
                        StatCard(value: "\(simulation.totalBalls)", label: "Total Balls", icon: "circle.hexagongrid.fill", color: .accentSoft)
                        StatCard(value: "\(simulation.results.count)", label: "Categories", icon: "list.bullet", color: .ballTeal)
                    }
                    .padding(.horizontal)

                    // Per-category bars
                    BPCard {
                        VStack(spacing: 14) {
                            Text("Per Category").font(BPFont.heading(16)).foregroundColor(.textPrimary)
                            ForEach(simulation.results.sorted { $0.percentage > $1.percentage }) { r in
                                CategoryBarRow(result: r, appeared: appeared)
                            }
                        }
                    }
                    .padding(.horizontal)

                    // Actions
                    VStack(spacing: 12) {
                        NavigationLink(destination: LiveSimulationView(simulation: simulation)) {
                            HStack {
                                Image(systemName: "play.fill")
                                Text("Run Live Again")
                            }
                            .font(BPFont.heading(16))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(RoundedRectangle(cornerRadius: 14).fill(LinearGradient.accentGradient))
                        }

                        Button(action: { showMultiRun = true }) {
                            HStack {
                                Image(systemName: "repeat")
                                Text("Multi Run (10/50/100)")
                            }
                            .font(BPFont.heading(15))
                            .foregroundColor(.accentSoft)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Color.cardDark)
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.accentSoft.opacity(0.4), lineWidth: 1)))
                        }
                    }
                    .padding(.horizontal)

                    Spacer(minLength: 100)
                }
                .padding(.top, 20)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.2)) { appeared = true }
        }
        .sheet(isPresented: $showMultiRun) {
            MultiRunView(simulation: simulation)
        }
        .navigationBarTitleDisplayMode(.inline)
        .navigationTitle("Results")
    }
}

struct ResultLegendItem: View {
    let result: SimulationResult
    var body: some View {
        HStack(spacing: 8) {
            Circle().fill(Color(hex: result.colorHex)).frame(width: 10, height: 10)
            Text(result.categoryName).font(BPFont.body(13)).foregroundColor(.textSecond).lineLimit(1)
            Spacer()
            Text(String(format: "%.1f%%", result.percentage)).font(BPFont.mono(13)).foregroundColor(.textPrimary)
        }
    }
}

struct CategoryBarRow: View {
    let result: SimulationResult
    let appeared: Bool
    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Circle().fill(Color(hex: result.colorHex)).frame(width: 8, height: 8)
                Text(result.categoryName).font(BPFont.body(14)).foregroundColor(.textSecond)
                Spacer()
                Text("\(result.ballCount) balls").font(BPFont.mono(12)).foregroundColor(.textMuted)
                Text(String(format: "%.1f%%", result.percentage)).font(BPFont.mono(13)).foregroundColor(.textPrimary)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4).fill(Color.divider)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(hex: result.colorHex))
                        .frame(width: appeared ? geo.size.width * CGFloat(result.percentage / 100) : 0)
                        .animation(.spring(response: 0.8, dampingFraction: 0.8).delay(0.1), value: appeared)
                }
            }
            .frame(height: 8)
        }
    }
}

// MARK: - Multi Run View
struct MultiRunView: View {
    let simulation: Simulation
    @EnvironmentObject var simulationStore: SimulationStore
    @Environment(\.dismiss) var dismiss

    @State private var selectedCount = 10
    @State private var isRunning = false
    @State private var results: [SimulationResult] = []
    @State private var appeared = false

    let counts = [10, 50, 100]

    var body: some View {
        ZStack {
            LinearGradient.bgGradient.ignoresSafeArea()
            VStack(spacing: 20) {
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark").foregroundColor(.textMuted).padding(10).background(Circle().fill(Color.cardDark))
                    }
                    Spacer()
                    Text("Multi Run").font(BPFont.heading(17)).foregroundColor(.textPrimary)
                    Spacer()
                    Color.clear.frame(width: 36)
                }
                .padding()

                // Count selector
                HStack(spacing: 12) {
                    ForEach(counts, id: \.self) { count in
                        Button(action: { selectedCount = count }) {
                            VStack(spacing: 4) {
                                Text("\(count)").font(BPFont.display(24))
                                    .foregroundColor(selectedCount == count ? .white : .textMuted)
                                Text("runs").font(BPFont.caption(11)).foregroundColor(.textMuted)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(RoundedRectangle(cornerRadius: 12)
                                .fill(selectedCount == count ? Color.accentMain : Color.cardDark)
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(selectedCount == count ? Color.accentSoft : Color.divider, lineWidth: 1)))
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                .padding(.horizontal)

                if isRunning {
                    VStack(spacing: 12) {
                        ProgressView().tint(.accentSoft).scaleEffect(1.5)
                        Text("Running \(selectedCount) simulations...")
                            .font(BPFont.body(14)).foregroundColor(.textMuted)
                    }
                    .padding()
                } else if !results.isEmpty {
                    BPCard {
                        VStack(spacing: 14) {
                            Text("Average Result across \(selectedCount) runs")
                                .font(BPFont.heading(14)).foregroundColor(.textMuted)
                            ForEach(results.sorted { $0.percentage > $1.percentage }) { r in
                                CategoryBarRow(result: r, appeared: appeared)
                            }
                        }
                    }
                    .padding(.horizontal)
                }

                Spacer()

                BPButton(title: "Run \(selectedCount) Simulations", icon: "play.fill", isLoading: isRunning) {
                    runMulti()
                }
                .padding(.horizontal)
                .padding(.bottom, 32)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.2)) { appeared = true }
        }
    }

    func runMulti() {
        isRunning = true
        appeared = false
        let config = SimulationConfig(
            name: simulation.name,
            type: simulation.type,
            categories: simulation.categories,
            physics: simulation.physics,
            totalBalls: simulation.totalBalls
        )
        simulationStore.multiRun(config, count: selectedCount) { res in
            results = res
            isRunning = false
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.2)) { appeared = true }
        }
    }
}
