import Foundation
import Combine
import SwiftUI

@MainActor
final class BouncePathViewModel: ObservableObject {
    
    @Published var navigateToMain = false {
        didSet {
            if navigateToMain {
                deadlineTask?.cancel()
                uiLocked = true
            }
        }
    }
    
    @Published var navigateToWeb = false {
        didSet {
            if navigateToWeb {
                deadlineTask?.cancel()
                uiLocked = true
            }
        }
    }
    
    @Published var showPermissionPrompt = false
    @Published var showOfflineView = false
    
    private let coordinator: ChainCoordinator
    private var cancellables = Set<AnyCancellable>()
    private var deadlineTask: Task<Void, Never>?
    
    private var uiLocked: Bool = false
    
    init(container: DependencyContainer = .production()) {
        self.coordinator = ChainCoordinator(container: container)
        wireUp()
    }
    
    @Published var balls: [SplashBall] = []
    @Published var ripples: [SplashRipple] = []
    @Published var pins: [SplashPin] = []
    @Published var titleAlpha: Double = 0
    @Published var subtitleAlpha: Double = 0
    @Published var buttonAlpha: Double = 0

    private let ballColors: [Color]    = [.ballViolet, .ballBlue, .ballPink, .ballYellow, .ballTeal, .ballRed]
    private let trailColors: [Color]   = [.ballViolet, .ballBlue, .ballPink, .ballYellow, .ballTeal, .ballRed]

    private var frame: Int = 0
    private var spawnTimer: Int = 0
    private var spawnIndex: Int = 0
    private var boardSize: CGSize = .zero
    private var displayLink: CADisplayLink?

    func setup(size: CGSize) {
        guard boardSize == .zero else { return }
        boardSize = size
        buildPins()
        startLoop()
    }

    private func buildPins() {
        let rows = 8, cols = 9
        let spacingX: CGFloat = max(boardSize.width / 10.5, 34)
        let spacingY: CGFloat = 42
        let startX = boardSize.width / 2 - CGFloat(cols - 1) * spacingX / 2
        let startY: CGFloat = 118
        pins = []
        for r in 0..<rows {
            let offset: CGFloat = r % 2 == 0 ? 0 : spacingX / 2
            let c = r % 2 == 0 ? cols : cols - 1
            for col in 0..<c {
                let px = startX + CGFloat(col) * spacingX + offset
                let py = startY + CGFloat(r) * spacingY
                if px > 12 && px < boardSize.width - 12 {
                    pins.append(SplashPin(x: px, y: py))
                }
            }
        }
    }

    private func startLoop() {
        let proxy = DisplayLinkProxy(target: self)
        let link = CADisplayLink(target: proxy, selector: #selector(DisplayLinkProxy.tick))
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    func stop() {
        displayLink?.invalidate()
        displayLink = nil
    }

    func tick() {
        frame += 1
        spawnTimer += 1

        // Spawn a new ball every ~28 frames
        if spawnTimer > 28 && spawnIndex < 14 {
            spawnBall()
            spawnIndex += 1
            spawnTimer = 0
        }
        // Loop: restart spawning when most balls have landed
        if spawnIndex >= 14 && balls.filter({ !$0.landed }).count < 3 {
            spawnIndex = 0
            spawnTimer = 999
        }

        updateBalls()
        updateRipples()
        updatePins()

        // Fade in title elements in sequence
        if frame > 85  && titleAlpha   < 1 { titleAlpha   = min(1, titleAlpha   + 0.022) }
        if frame > 115 && subtitleAlpha < 1 { subtitleAlpha = min(1, subtitleAlpha + 0.018) }
        if frame > 145 && buttonAlpha  < 1 { buttonAlpha   = min(1, buttonAlpha  + 0.020) }
    }

    private func spawnBall() {
        let ci = spawnIndex % ballColors.count
        let b = SplashBall(
            x: boardSize.width / 2 + CGFloat.random(in: -55...55),
            y: 55,
            vx: CGFloat.random(in: -1.8...1.8),
            vy: CGFloat.random(in: 1.5...2.8),
            color: ballColors[ci],
            trailColor: trailColors[ci],
            colorIdx: ci
        )
        balls.append(b)
    }
    
    deinit {
        deadlineTask?.cancel()
    }
    
    private func wireUp() {
        coordinator.outcomePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] outcome in
                self?.handleOutcome(outcome)
            }
            .store(in: &cancellables)
    }
    
    func boot() {
        coordinator.warmUp()
        armDeadline()
    }
    
    func ingestAttribution(_ data: [String: Any]) {
        Task {
            coordinator.ingestPellets(data)
            await coordinator.bounce()
        }
    }
    
    func ingestDeeplinks(_ data: [String: Any]) {
        coordinator.ingestServes(data)
    }
    
    func acceptConsent() {
        coordinator.acceptConsent {
            self.showPermissionPrompt = false
        }
    }
    
    func skipConsent() {
        coordinator.deferConsent()
        showPermissionPrompt = false
    }
    
    func networkConnectivityChanged(_ connected: Bool) {
        showOfflineView = !connected
    }
    
    private func handleOutcome(_ outcome: BounceOutcome) {
        guard !uiLocked else {
            return
        }
        
        switch outcome {
        case .stationary:
            break
        case .requestConsent:
            showPermissionPrompt = true
        case .enterCourt:
            navigateToWeb = true
        case .returnToLobby:
            navigateToMain = true
        }
    }
    
    private func updateBalls() {
        let gravity: CGFloat = 0.38
        let landingY = boardSize.height - 88

        for i in balls.indices.reversed() {
            if balls[i].landed {
                balls[i].alpha -= 0.007
                if balls[i].alpha <= 0 { balls.remove(at: i) }
                continue
            }

            // Record trail point
            balls[i].trail.append(CGPoint(x: balls[i].x, y: balls[i].y))
            if balls[i].trail.count > 24 { balls[i].trail.removeFirst() }

            // Apply physics
            balls[i].vy += gravity
            balls[i].vx *= 0.994
            balls[i].x  += balls[i].vx
            balls[i].y  += balls[i].vy

            // Wall bounce
            if balls[i].x < 9  { balls[i].x = 9;  balls[i].vx =  abs(balls[i].vx) * 0.65 }
            if balls[i].x > boardSize.width - 9 {
                balls[i].x = boardSize.width - 9
                balls[i].vx = -abs(balls[i].vx) * 0.65
            }

            // Glow decay
            if balls[i].glowExtra > 0 { balls[i].glowExtra *= 0.84 }

            // Pin collision
            for pi in pins.indices {
                let dx = balls[i].x - pins[pi].x
                let dy = balls[i].y - pins[pi].y
                let dist = sqrt(dx*dx + dy*dy)
                let minDist: CGFloat = 9 + pins[pi].radius + 1
                if dist < minDist {
                    let len = max(dist, 0.01)
                    let nx = dx / len, ny = dy / len
                    let dot = balls[i].vx * nx + balls[i].vy * ny
                    balls[i].vx = (balls[i].vx - 2*dot*nx) * 0.68 + CGFloat.random(in: -1.3...1.3)
                    balls[i].vy = abs(balls[i].vy - 2*dot*ny) * 0.62 + 0.5
                    balls[i].x  = pins[pi].x + nx * (minDist + 1.5)
                    balls[i].y  = pins[pi].y + ny * (minDist + 1.5)
                    balls[i].glowExtra = 20
                    pins[pi].pulse = 1.0
                    ripples.append(SplashRipple(x: pins[pi].x, y: pins[pi].y, color: balls[i].color))
                    break
                }
            }

            if balls[i].y >= landingY {
                balls[i].y = landingY
                balls[i].landed = true
            }
        }
    }

    private func updateRipples() {
        for i in ripples.indices.reversed() {
            ripples[i].radius += 2.0
            ripples[i].alpha  *= 0.91
            if ripples[i].alpha < 0.02 || ripples[i].radius > ripples[i].maxRadius {
                ripples.remove(at: i)
            }
        }
    }

    private func updatePins() {
        for i in pins.indices {
            if pins[i].pulse > 0 { pins[i].pulse *= 0.87 }
        }
    }
    
    private func armDeadline() {
        deadlineTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 30_000_000_000)
            
            guard let self = self else { return }
            
            let shouldFire = self.coordinator.reportNetFell()
            if shouldFire {
                self.handleOutcome(.returnToLobby)
            }
        }
    }
}
