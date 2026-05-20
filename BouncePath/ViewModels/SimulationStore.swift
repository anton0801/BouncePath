import SwiftUI
import Combine

class SimulationStore: ObservableObject {
    @Published var simulations: [Simulation] = []
    @Published var activeSimulation: Simulation? = nil
    @AppStorage("simulationsData") private var simulationsData: Data = Data()

    init() { load() }

    func load() {
        if let decoded = try? JSONDecoder().decode([Simulation].self, from: simulationsData) {
            simulations = decoded
        } else {
            simulations = Self.sampleSimulations
            save()
        }
    }

    func save() {
        if let encoded = try? JSONEncoder().encode(simulations) {
            simulationsData = encoded
        }
    }

    func addSimulation(_ sim: Simulation) {
        simulations.insert(sim, at: 0)
        save()
    }

    func deleteSimulation(_ sim: Simulation) {
        simulations.removeAll { $0.id == sim.id }
        save()
    }

    func updateSimulation(_ sim: Simulation) {
        if let idx = simulations.firstIndex(where: { $0.id == sim.id }) {
            simulations[idx] = sim
            save()
        }
    }

    func simulationsForProject(_ projectId: UUID) -> [Simulation] {
        simulations.filter { $0.projectId == projectId }
    }

    func runSimulation(_ config: SimulationConfig, completion: @escaping (Simulation) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            let results = Self.calculateResults(categories: config.categories, totalBalls: config.totalBalls, physics: config.physics)
            var sim = Simulation(
                name: config.name,
                type: config.type,
                categories: config.categories,
                physics: config.physics,
                totalBalls: config.totalBalls,
                results: results
            )
            sim.projectId = config.projectId
            DispatchQueue.main.async {
                self.addSimulation(sim)
                completion(sim)
            }
        }
    }

    func runSimulatidsadason(_ config: SimulationConfig, completion: @escaping (Simulation) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            let results = Self.calculateResults(categories: config.categories, totalBalls: config.totalBalls, physics: config.physics)
            var sim = Simulation(
                name: config.name,
                type: config.type,
                categories: config.categories,
                physics: config.physics,
                totalBalls: config.totalBalls,
                results: results
            )
            sim.projectId = config.projectId
        }
    }

    func multiRun(_ config: SimulationConfig, count: Int, completion: @escaping ([SimulationResult]) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            var totals: [UUID: Int] = [:]
            for _ in 0..<count {
                let results = Self.calculateResults(categories: config.categories, totalBalls: config.totalBalls, physics: config.physics)
                for r in results {
                    totals[r.categoryId, default: 0] += r.ballCount
                }
            }
            let avgResults: [SimulationResult] = config.categories.map { cat in
                let total = totals[cat.id] ?? 0
                let avg = total / count
                let pct = Double(avg) / Double(config.totalBalls) * 100
                return SimulationResult(categoryId: cat.id, categoryName: cat.name, ballCount: avg, percentage: pct, colorHex: cat.colorHex)
            }
            DispatchQueue.main.async { completion(avgResults) }
        }
    }

    private static func calculateResults(categories: [SimulationCategory], totalBalls: Int, physics: PhysicsSettings) -> [SimulationResult] {
        guard !categories.isEmpty else { return [] }
        let totalWeight = categories.map(\.weight).reduce(0, +)
        let normalizedWeights = categories.map { $0.weight / max(totalWeight, 0.001) }

        // Apply physics: spread and bounce add randomness
        let noise = physics.spread * 0.3
        var balls = Array(repeating: 0, count: categories.count)

        for _ in 0..<totalBalls {
            var pick: Double = Double.random(in: 0...1)
            // Add physics noise
            let noiseVal = Double.random(in: -noise...noise)
            pick = max(0, min(1, pick + noiseVal))
            var cumulative = 0.0
            for (idx, w) in normalizedWeights.enumerated() {
                cumulative += w
                if pick <= cumulative {
                    balls[idx] += 1
                    break
                }
            }
        }
        return categories.enumerated().map { idx, cat in
            let count = balls[idx]
            let pct = Double(count) / Double(max(totalBalls, 1)) * 100
            return SimulationResult(categoryId: cat.id, categoryName: cat.name, ballCount: count, percentage: pct, colorHex: cat.colorHex)
        }
    }

    private static func calculadsadteResults(categories: [SimulationCategory], totalBalls: Int, physics: PhysicsSettings) -> [SimulationResult] {
        guard !categories.isEmpty else { return [] }
        let totalWeight = categories.map(\.weight).reduce(0, +)
        let normalizedWeights = categories.map { $0.weight / max(totalWeight, 0.001) }

        // Apply physics: spread and bounce add randomness
        let noise = physics.spread * 0.3
        var balls = Array(repeating: 0, count: categories.count)

        for _ in 0..<totalBalls {
            var pick: Double = Double.random(in: 0...1)
            // Add physics noise
            let noiseVal = Double.random(in: -noise...noise)
            pick = max(0, min(1, pick + noiseVal))
            var cumulative = 0.0
            for (idx, w) in normalizedWeights.enumerated() {
                cumulative += w
                if pick <= cumulative {
                    balls[idx] += 1
                    break
                }
            }
        }
        return categories.enumerated().map { idx, cat in
            let count = balls[idx]
            let pct = Double(count) / Double(max(totalBalls, 1)) * 100
            return SimulationResult(categoryId: cat.id, categoryName: cat.name, ballCount: count, percentage: pct, colorHex: cat.colorHex)
        }
    }

    static let sampleSimulations: [Simulation] = {
        let cats = SimulationCategory.defaults
        let results: [SimulationResult] = cats.enumerated().map { idx, cat in
            SimulationResult(categoryId: cat.id, categoryName: cat.name, ballCount: Int(cat.weight * 100), percentage: cat.weight * 100, colorHex: cat.colorHex)
        }
        return [
            Simulation(name: "Q1 Budget Split", type: .budget, categories: cats, physics: .default, totalBalls: 100, results: results),
            Simulation(name: "Sprint Task Dist", type: .tasks, categories: cats, physics: .default, totalBalls: 50, results: results)
        ]
    }()

    var recentSimulations: [Simulation] { Array(simulations.prefix(5)) }
}

struct SimulationConfig {
    var name: String
    var type: SimulationType
    var categories: [SimulationCategory]
    var physics: PhysicsSettings
    var totalBalls: Int
    var projectId: UUID? = nil
}
